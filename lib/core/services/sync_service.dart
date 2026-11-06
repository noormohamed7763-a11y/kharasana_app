import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../utils/app_logger.dart';
import '../../features/orders/data/datasources/pending_actions_data_source.dart';
import '../../features/orders/domain/repositories/orders_repository.dart';
import '../../features/orders/data/models/create_order_dto.dart';
import '../../core/utils/result.dart';
import '../../features/orders/presentation/providers/order_creation_controller.dart';
import '../../core/providers/core_providers.dart';

class SyncService {
  final OrdersRepository _repository;
  final PendingActionsDataSource _pendingActions;
  final Future<List<ConnectivityResult>> Function() _checkConnectivity;
  final Future<int?> Function() _readCurrentUserId;
  bool _isSyncing = false;

  SyncService(
    this._repository,
    this._pendingActions, {
    Future<List<ConnectivityResult>> Function()? checkConnectivity,
    Future<int?> Function()? readCurrentUserId,
  })  : _checkConnectivity = checkConnectivity ?? Connectivity().checkConnectivity,
        _readCurrentUserId = readCurrentUserId ?? _noCurrentUser;

  static Future<int?> _noCurrentUser() async => null;

  Future<void> sync() async {
    if (_isSyncing) return;
    _isSyncing = true;

    try {
      final connectivityResult = await _checkConnectivity();
      if (connectivityResult.contains(ConnectivityResult.none)) return;
      final currentUserId = await _readCurrentUserId();
      if (currentUserId == null) return;

      final actions = await _pendingActions.getPendingActions();
      for (final action in actions) {
        if (action.isBlocked) continue;

        final ownerUserId = action.userId;
        if (ownerUserId == null) {
          await _pendingActions.updatePendingAction(action.copyWith(
            failureMessage: 'تعذّر تحديد مالك العملية؛ أوقفنا مزامنتها لحماية الحساب.',
            isBlocked: true,
          ));
          continue;
        }
        if (ownerUserId != currentUserId) continue;

        if (action.actionType != 'create_order') {
          await _pendingActions.updatePendingAction(action.copyWith(
            failureMessage: 'نوع العملية غير مدعوم للمزامنة.',
            isBlocked: true,
          ));
          continue;
        }

        try {
          final dto = CreateOrderDto.fromJson(action.payload);
          final result = await _repository.createOrder(dto, idempotencyKey: action.id);

          switch (result) {
            case Success():
              await _pendingActions.removePendingAction(action.id);
            case Error(failure: final failure):
              await _pendingActions.updatePendingAction(action.copyWith(
                failureMessage: failure.messageAr,
                isBlocked: !failure.isRetryable,
              ));
          }
        } catch (error, stackTrace) {
          AppLogger.error(
            'SyncService',
            error,
            stackTrace,
            'تعذّرت مزامنة العملية المعلقة ${action.id}',
          );
          await _pendingActions.updatePendingAction(action.copyWith(
            failureMessage: 'تعذّرت قراءة العملية المعلقة؛ أوقفنا إعادة المحاولة التلقائية.',
            isBlocked: true,
          ));
        }
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        'SyncService',
        error,
        stackTrace,
        'تعذّر بدء مزامنة العمليات المعلقة',
      );
    } finally {
      _isSyncing = false;
    }
  }
}

final syncServiceProvider = Provider((ref) => SyncService(
      ref.watch(ordersRepositoryProvider),
      ref.watch(pendingActionsDataSourceProvider),
  readCurrentUserId: ref.watch(secureStorageProvider).readUserId,
    ));
