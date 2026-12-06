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
  })  : _initialFactoryId = initialFactoryId,
        super(OrderDraft(factoryId: initialFactoryId)) {
    _draftLoadFuture = _loadDraft();
  }

  final OrdersRepository _repository;
  final SecureStorageService _secureStorage;
  final PendingActionsDataSource _pendingActions;
  final int? _initialFactoryId;
  late final Future<int?> _userIdFuture = _secureStorage.readUserId();
  late final Future<void> _draftLoadFuture;
  Timer? _debounce;
  final _box = Hive.box('drafts');
  String? _draftKey;
  bool _hasLocalEdits = false;

  Future<void> _loadDraft() async {
    final userId = await _userIdFuture;
    if (userId == null || !mounted) return;

    _draftKey = 'order_draft_$userId';
    // The old unscoped key could expose one user's draft to another account.
    await _box.delete('order_draft');
    final saved = _box.get(_draftKey);
    if (saved != null && !_hasLocalEdits && mounted) {
      final restored = OrderDraft.fromJson(Map<String, dynamic>.from(saved));
      // الحفاظ على المصنع المختار من «اطلب الآن» أو «إعادة الطلب» وعدم استبداله بمسوّدة قديمة
      if (_initialFactoryId != null &&
          restored.factoryId != _initialFactoryId) {
        state = restored.copyWith(
          factoryId: _initialFactoryId,
          clearConcreteType: true,
        );
      } else {
        state = restored;
      }
    }
  }

  void updateDraft(OrderDraft Function(OrderDraft) updater) {
    _hasLocalEdits = true;
    state = updater(state);

    // الحفظ التلقائي مع Debounce (400ms)
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      await _draftLoadFuture;
      if (!mounted) return;
      final key = _draftKey;
      if (key != null) await _box.put(key, state.toJson());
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
      clearCustomConcrete: true,
    );
  }

  void toggleCustomConcreteType(bool enabled) {
    if (enabled) {
      state = state.copyWith(
        clearConcreteType: true,
        isCustomConcreteType: true,
      );
    } else {
      state = state.copyWith(
        clearCustomConcrete: true,
      );
    }
  }

  Future<OrderSubmissionState> submit() async {
    await _draftLoadFuture;
    if (!state.isReadyToSubmit) {
      return const SubmissionFailed('يرجى إكمال جميع البيانات المطلوبة.');
    }

    final clientId = await _secureStorage.readUserId();
    if (clientId == null) {
      return const SubmissionFailed(
          'تعذر التحقق من هويتك، يرجى تسجيل الدخول مرة أخرى.');
    }

    final dto = CreateOrderDto(
      clientId: clientId,
      factoryId: state.factoryId!,
      concreteTypeId: state.isCustomConcreteType ? 0 : state.concreteTypeId!,
      isCustomConcreteType: state.isCustomConcreteType,
      customConcreteName:
          state.isCustomConcreteType ? state.customConcreteName : null,
      customStrength: state.isCustomConcreteType
          ? int.tryParse(state.customStrength?.trim() ?? '')
          : null,
      customConcreteDescription:
          state.isCustomConcreteType ? state.customConcreteDescription : null,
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
      isCreditSale: state.isCreditSale,
      creditDueDate: state.isCreditSale ? state.creditDueDate : null,
    );

    // ✅ توليد مفتاح Idempotency مرة واحدة واستخدامه في كلا الحالتين
    final idempotencyKey = const Uuid().v4();

    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.none)) {
      await _queueOrder(dto, idempotencyKey);
      return const SubmissionQueued();
    }

    final result =
        await _repository.createOrder(dto, idempotencyKey: idempotencyKey);
    if (result is Success) {
      final draftKey = _draftKey;
      if (draftKey != null) await _box.delete(draftKey);
      state = const OrderDraft(); // إعادة تهيئة الحالة
    }
    if (result case Error(failure: final failure) when failure.isRetryable) {
      await _queueOrder(dto, idempotencyKey);
      return const SubmissionQueued();
    }
    return switch (result) {
      Success(data: final orderId) => SubmissionSuccess(orderId),
      Error(failure: final failure) => SubmissionFailed(failure.messageAr),
    };
  }

  Future<void> _queueOrder(CreateOrderDto dto, String idempotencyKey) async {
    await _pendingActions.addPendingAction(PendingActionDto(
      id: idempotencyKey,
      actionType: 'create_order',
      userId: dto.clientId,
      payload: dto.toJson(),
      createdAt: DateTime.now(),
    ));
    final draftKey = _draftKey;
    if (draftKey != null) await _box.delete(draftKey);
    state = const OrderDraft();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

final pendingActionsDataSourceProvider =
    Provider((ref) => PendingActionsDataSource());

final orderCreationControllerProvider = StateNotifierProvider.autoDispose
    .family<OrderCreationController, OrderDraft, int?>((ref, initialFactoryId) {
  return OrderCreationController(
    ref.watch(ordersRepositoryProvider),
    ref.watch(secureStorageProvider),
    ref.watch(pendingActionsDataSourceProvider),
    initialFactoryId: initialFactoryId,
  );
});
