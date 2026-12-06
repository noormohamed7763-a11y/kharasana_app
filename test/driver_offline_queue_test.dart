import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/errors/failure.dart';
import 'package:kharasana_app/core/network/api_response.dart';
import 'package:kharasana_app/core/services/sync_service.dart';
import 'package:kharasana_app/core/utils/api_enums.dart';
import 'package:kharasana_app/core/utils/result.dart';
import 'package:kharasana_app/features/client/data/models/client_statement_dto.dart';
import 'package:kharasana_app/features/orders/data/datasources/pending_actions_data_source.dart';
import 'package:kharasana_app/features/orders/data/models/add_payment_dto.dart';
import 'package:kharasana_app/features/orders/data/models/create_order_dto.dart';
import 'package:kharasana_app/features/orders/data/models/order_details_dto.dart';
import 'package:kharasana_app/features/orders/data/models/order_summary_dto.dart';
import 'package:kharasana_app/features/orders/data/models/pending_action_dto.dart';
import 'package:kharasana_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:kharasana_app/features/trips/data/models/create_trip_dto.dart';
import 'package:kharasana_app/features/trips/data/models/create_trips_batch_dto.dart';
import 'package:kharasana_app/features/trips/data/models/trip_dto.dart';
import 'package:kharasana_app/features/trips/data/models/update_trip_status_dto.dart';
import 'package:kharasana_app/features/trips/domain/repositories/trips_repository.dart';

class _MemPendingActions extends PendingActionsDataSource {
  _MemPendingActions(this.actions);
  final List<PendingActionDto> actions;

  @override
  Future<List<PendingActionDto>> getPendingActions() async => List.of(actions);

  @override
  Future<void> removePendingAction(String id) async {
    actions.removeWhere((a) => a.id == id);
  }

  @override
  Future<void> updatePendingAction(PendingActionDto updatedAction) async {
    final i = actions.indexWhere((a) => a.id == updatedAction.id);
    if (i >= 0) actions[i] = updatedAction;
  }
}

class _FakeDriverOrdersRepo implements OrdersRepository {
  Result<void> startResult = const Success(null);
  Result<void> deliverResult = const Success(null);
  final List<int> startedOrders = [];
  final List<int> deliveredOrders = [];

  @override
  Future<Result<void>> startDelivery(int orderId) async {
    startedOrders.add(orderId);
    return startResult;
  }

  @override
  Future<Result<void>> deliverOrder(
    int orderId, {
    double? actualDeliveredQuantity,
    String? deliveryNotes,
  }) async {
    deliveredOrders.add(orderId);
    return deliverResult;
  }

  @override
  Future<Result<String>> uploadPaymentReceipt(int orderId, String filePath) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> cancelOrder(int orderId) => throw UnimplementedError();

  @override
  Future<Result<int>> createOrder(CreateOrderDto dto,
          {String? idempotencyKey}) =>
      throw UnimplementedError();

  @override
  Future<Result<PagedResult<OrderSummaryDto>>> getOrders(
          {required int pageNumber, String? search}) =>
      throw UnimplementedError();

  @override
  Future<Result<OrderDetailsDto>> getOrderById(int id) =>
      throw UnimplementedError();

  @override
  Future<Result<ClientStatementDto>> getClientStatement(int userId) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> addPayment(int orderId, AddPaymentDto dto,
          {String? idempotencyKey}) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> markQuoteViewed(int orderId) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> approveQuote(
    int orderId, {
    required int quoteVersion,
    required double expectedUnitPrice,
    String? idempotencyKey,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> rejectQuote(int orderId, {String? reason}) =>
      throw UnimplementedError();
}

class _FakeTripsRepo implements TripsRepository {
  Result<void> updateResult = const Success(null);
  final List<(int, TripStatus, String?)> updates = [];

  @override
  Future<Result<void>> updateStatus(int tripId, UpdateTripStatusDto dto) async {
    updates.add((tripId, dto.status, dto.notes));
    return updateResult;
  }

  @override
  Future<Result<TripDto>> create(int orderId, CreateTripDto dto) =>
      throw UnimplementedError();

  @override
  Future<Result<List<TripDto>>> createBatch(
          int orderId, CreateTripsBatchDto dto) =>
      throw UnimplementedError();

  @override
  Future<Result<List<TripDto>>> getByOrder(int orderId) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> softDelete(int tripId) => throw UnimplementedError();
}

void main() {
  const wifi = [ConnectivityResult.wifi];

  group('Driver Offline Queue Sync', () {
    test(
        'syncs start_delivery, update_trip_status, and deliver_order in order and clears queue',
        () async {
      final pending = _MemPendingActions([
        PendingActionDto(
          id: 'drv-1',
          actionType: 'start_delivery',
          userId: 50,
          payload: const {'orderId': 101},
          createdAt: DateTime.utc(2026, 11, 26),
        ),
        PendingActionDto(
          id: 'drv-2',
          actionType: 'update_trip_status',
          userId: 50,
          payload: const {'tripId': 77, 'status': 3, 'notes': 'وصلت للموقع'},
          createdAt: DateTime.utc(2026, 11, 26),
        ),
        PendingActionDto(
          id: 'drv-3',
          actionType: 'deliver_order',
          userId: 50,
          payload: const {'orderId': 101},
          createdAt: DateTime.utc(2026, 11, 26),
        ),
      ]);

      final ordersRepo = _FakeDriverOrdersRepo();
      final tripsRepo = _FakeTripsRepo();

      final service = SyncService(
        ordersRepo,
        pending,
        tripsRepository: tripsRepo,
        checkConnectivity: () async => wifi,
        readCurrentUserId: () async => 50,
      );

      await service.sync();

      expect(ordersRepo.startedOrders, [101]);
      expect(tripsRepo.updates, hasLength(1));
      expect(tripsRepo.updates.single.$1, 77);
      expect(tripsRepo.updates.single.$2, TripStatus.atSite);
      expect(tripsRepo.updates.single.$3, 'وصلت للموقع');
      expect(ordersRepo.deliveredOrders, [101]);
      expect(pending.actions, isEmpty);
    });

    test('keeps driver action queued and unblocked on transient NetworkFailure',
        () async {
      final pending = _MemPendingActions([
        PendingActionDto(
          id: 'drv-net',
          actionType: 'deliver_order',
          userId: 50,
          payload: const {'orderId': 202},
          createdAt: DateTime.utc(2026, 11, 26),
        ),
      ]);

      final ordersRepo = _FakeDriverOrdersRepo()
        ..deliverResult = const Error(NetworkFailure());

      final service = SyncService(
        ordersRepo,
        pending,
        checkConnectivity: () async => wifi,
        readCurrentUserId: () async => 50,
      );

      await service.sync();

      expect(pending.actions, hasLength(1));
      expect(pending.actions.single.isBlocked, isFalse);
      expect(pending.actions.single.retryCount, 1);
    });

    test('blocks driver action on non-retryable ValidationFailure', () async {
      final pending = _MemPendingActions([
        PendingActionDto(
          id: 'drv-val',
          actionType: 'update_trip_status',
          userId: 50,
          payload: const {'tripId': 88, 'status': 4},
          createdAt: DateTime.utc(2026, 11, 26),
        ),
      ]);

      final tripsRepo = _FakeTripsRepo()
        ..updateResult =
            const Error(ValidationFailure('انتقال غير صالح للرحلة'));

      final service = SyncService(
        _FakeDriverOrdersRepo(),
        pending,
        tripsRepository: tripsRepo,
        checkConnectivity: () async => wifi,
        readCurrentUserId: () async => 50,
      );

      await service.sync();

      expect(pending.actions, hasLength(1));
      expect(pending.actions.single.isBlocked, isTrue);
      expect(pending.actions.single.failureMessage, 'انتقال غير صالح للرحلة');
    });
  });
}
