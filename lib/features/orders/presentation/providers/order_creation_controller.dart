import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/utils/result.dart';
import '../../data/datasources/pending_actions_data_source.dart';
import '../../data/models/create_order_dto.dart';
import '../../data/models/pending_action_dto.dart';
import '../../domain/repositories/orders_repository.dart';
import 'order_draft.dart';

sealed class OrderSubmissionState {
  const OrderSubmissionState();
}

class SubmissionIdle extends OrderSubmissionState {
  const SubmissionIdle();
}

class SubmissionInProgress extends OrderSubmissionState {
  const SubmissionInProgress();
}

class SubmissionSuccess extends OrderSubmissionState {
  final int orderId;
  const SubmissionSuccess(this.orderId);
}

class SubmissionQueued extends OrderSubmissionState {
  const SubmissionQueued();
}

class SubmissionFailed extends OrderSubmissionState {
  final String message;
  const SubmissionFailed(this.message);
}

class OrderCreationController extends StateNotifier<OrderDraft> {
  OrderCreationController(
    this._repository,
    this._secureStorage,
    this._pendingActions, {
    int? initialFactoryId,
  }) : super(OrderDraft(factoryId: initialFactoryId)) {
    _loadDraft();
  }

  final OrdersRepository _repository;
  final SecureStorageService _secureStorage;
  final PendingActionsDataSource _pendingActions;
  Timer? _debounce;
  final _box = Hive.box('drafts');

  void _loadDraft() {
    final saved = _box.get('order_draft');
    if (saved != null) {
      state = OrderDraft.fromJson(Map<String, dynamic>.from(saved));
    }
  }

  void updateDraft(OrderDraft Function(OrderDraft) updater) {
    state = updater(state);

    // الحفظ التلقائي مع Debounce (400ms)
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _box.put('order_draft', state.toJson());
    });
  }

  /// اختيار المصنع. يُصفّر نوع الخرسانة المختار لأن الأنواع تخصّ
  /// مصنعاً واحداً — إبقاء نوع من مصنع سابق يُنتج طلباً غير صالح.
  void selectFactory({required int factoryId, required String factoryName}) {
    if (state.factoryId == factoryId) return;
    state = state.copyWith(
      factoryId: factoryId,
      factoryName: factoryName,
      clearConcreteType: true,
    );
  }

  void selectConcreteType({
    required int concreteTypeId,
    required String name,
    required double unitPrice,
  }) {
    state = state.copyWith(
      concreteTypeId: concreteTypeId,
      concreteTypeName: name,
      concreteUnitPrice: unitPrice,
    );
  }

  Future<OrderSubmissionState> submit() async {
    if (!state.isReadyToSubmit) {
      return const SubmissionFailed('يرجى إكمال جميع البيانات المطلوبة.');
    }

    final clientId = await _secureStorage.readUserId();
    if (clientId == null) {
      return const SubmissionFailed('تعذر التحقق من هويتك، يرجى تسجيل الدخول مرة أخرى.');
    }

    final dto = CreateOrderDto(
      clientId: clientId,
      factoryId: state.factoryId!,
      concreteTypeId: state.concreteTypeId!,
      projectName: state.projectName,
      projectOwnerName: state.projectOwnerName,
      siteArea: state.siteArea,
      siteDescription: state.siteDescription,
      landmarks: state.landmarks,
      supervisorName: state.supervisorName,
      supervisorPhone: state.supervisorPhone,
      cementType: state.cementType,
      aggregateSize: state.aggregateSize,
      admixture: state.admixture,
      slabType: state.slabType,
      quantity: state.quantity!,
      needPump: state.needPump,
      floorNumber: state.needPump ? state.floorNumber : null,
      pouringDate: state.pouringDate,
      transportMethod: state.transportMethod,
      latitude: state.latitude,
      longitude: state.longitude,
      notes: state.notes,
    );

    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.none)) {
      // حفظ العملية محلياً
      await _pendingActions.addPendingAction(PendingActionDto(
        id: const Uuid().v4(),
        actionType: 'create_order',
        payload: dto.toJson(),
        createdAt: DateTime.now(),
      ));
      return const SubmissionQueued();
    }

    final result = await _repository.createOrder(dto);
    if (result is Success) {
      await _box.delete('order_draft'); // مسح المسودة بعد النجاح
      state = const OrderDraft(); // إعادة تهيئة الحالة
    }
    return switch (result) {
      Success(data: final orderId) => SubmissionSuccess(orderId),
      Error(failure: final failure) => SubmissionFailed(failure.messageAr),
    };
  }
}

final pendingActionsDataSourceProvider = Provider((ref) => PendingActionsDataSource());

final orderCreationControllerProvider = StateNotifierProvider.autoDispose
    .family<OrderCreationController, OrderDraft, int?>((ref, initialFactoryId) {
  return OrderCreationController(
    ref.watch(ordersRepositoryProvider),
    ref.watch(secureStorageProvider),
    ref.watch(pendingActionsDataSourceProvider),
    initialFactoryId: initialFactoryId,
  );
});