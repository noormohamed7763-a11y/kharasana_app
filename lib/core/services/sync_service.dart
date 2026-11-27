import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../utils/app_logger.dart';
import '../../features/orders/data/datasources/pending_actions_data_source.dart';
import '../../features/orders/domain/repositories/orders_repository.dart';
import '../../features/orders/data/models/create_order_dto.dart';
import '../../features/trips/data/models/update_trip_status_dto.dart';
import '../../features/trips/domain/repositories/trips_repository.dart';
import '../../core/utils/api_enums.dart';
import '../../core/utils/result.dart';
import '../../features/orders/presentation/providers/order_creation_controller.dart';
import '../../core/providers/core_providers.dart';

class SyncService {
  final OrdersRepository _repository;
  final PendingActionsDataSource _pendingActions;
  final TripsRepository? _tripsRepository;
  final Future<List<ConnectivityResult>> Function() _checkConnectivity;
  final Future<int?> Function() _readCurrentUserId;
  bool _isSyncing = false;

  static const int maxRetries = 5;

  SyncService(
    this._repository,
    this._pendingActions, {
    TripsRepository? tripsRepository,
    Future<List<ConnectivityResult>> Function()? checkConnectivity,
    Future<int?> Function()? readCurrentUserId,
  })  : _tripsRepository = tripsRepository,
        _checkConnectivity =
            checkConnectivity ?? Connectivity().checkConnectivity,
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
      final now = DateTime.now();

      for (final action in actions) {
        if (action.isBlocked) continue;

        final ownerUserId = action.userId;
        if (ownerUserId == null) {
          await _pendingActions.updatePendingAction(action.copyWith(
            failureMessage:
                'تعذّر تحديد مالك العملية؛ أوقفنا مزامنتها لحماية الحساب.',
            isBlocked: true,
          ));
          continue;
        }
        if (ownerUserId != currentUserId) continue;

        const supportedActions = {
          'create_order',
          'start_delivery',
          'deliver_order',
          'update_trip_status',
        };
        if (!supportedActions.contains(action.actionType)) {
          await _pendingActions.updatePendingAction(action.copyWith(
            failureMessage: 'نوع العملية غير مدعوم للمزامنة.',
            isBlocked: true,
          ));
          continue;
        }

        // تطبيق خوارزمية Exponential Backoff قبل إعادة المحاولة
        if (action.lastAttemptAt != null && action.retryCount > 0) {
          final backoffSeconds = (1 << action.retryCount).clamp(1, 60);
          if (now.difference(action.lastAttemptAt!).inSeconds <
              backoffSeconds) {
            continue;
          }
        }

        if (action.retryCount >= maxRetries) {
          await _pendingActions.updatePendingAction(action.copyWith(
            failureMessage:
                'تجاوزت العملية الحد الأقصى لمحاولات المزامنة ($maxRetries).',
            isBlocked: true,
          ));
          continue;
        }

        try {
          late final Result<dynamic> result;
          switch (action.actionType) {
            case 'create_order':
              final dto = CreateOrderDto.fromJson(action.payload);
              result = await _repository.createOrder(
                dto,
                idempotencyKey: action.id,
              );
            case 'start_delivery':
              final orderId = action.payload['orderId'] as int;
              result = await _repository.startDelivery(orderId);
            case 'deliver_order':
              final orderId = action.payload['orderId'] as int;
              final actualQty =
                  (action.payload['actualDeliveredQuantity'] as num?)
                      ?.toDouble();
              final deliveryNotes = action.payload['deliveryNotes'] as String?;
              result = await _repository.deliverOrder(
                orderId,
                actualDeliveredQuantity: actualQty,
                deliveryNotes: deliveryNotes,
              );
            case 'update_trip_status':
              final tripsRepo = _tripsRepository;
              if (tripsRepo == null) {
                throw StateError(
                    'TripsRepository غير مهيأ لمزامنة حالة الرحلة.');
              }
              final tripId = action.payload['tripId'] as int;
              final status = TripStatus.fromApiValue(action.payload['status']);
              final notes = action.payload['notes'] as String?;
              result = await tripsRepo.updateStatus(
                tripId,
                UpdateTripStatusDto(status: status, notes: notes),
              );
          }

          switch (result) {
            case Success():
              await _pendingActions.removePendingAction(action.id);
            case Error(failure: final failure):
              final nextRetry = action.retryCount + 1;
              final isFatal = !failure.isRetryable || nextRetry >= maxRetries;
              await _pendingActions.updatePendingAction(action.copyWith(
                failureMessage: isFatal && nextRetry >= maxRetries
                    ? 'فشلت المزامنة بعد $maxRetries محاولات: ${failure.messageAr}'
                    : failure.messageAr,
                isBlocked: isFatal,
                retryCount: nextRetry,
                lastAttemptAt: DateTime.now(),
              ));
          }
        } catch (error, stackTrace) {
          AppLogger.error(
            'SyncService',
            error,
            stackTrace,
            'تعذّرت مزامنة العملية المعلقة ${action.id}',
          );
          final nextRetry = action.retryCount + 1;
          await _pendingActions.updatePendingAction(action.copyWith(
            failureMessage:
                'تعذّرت قراءة العملية المعلقة؛ تم نقلها للحالة المحظورة للتشخيص.',
            isBlocked: true,
            retryCount: nextRetry,
            lastAttemptAt: DateTime.now(),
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
      tripsRepository: ref.watch(tripsRepositoryProvider),
      readCurrentUserId: ref.watch(secureStorageProvider).readUserId,
    ));
