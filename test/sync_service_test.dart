import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/errors/failure.dart';
import 'package:kharasana_app/core/network/api_response.dart';
import 'package:kharasana_app/core/services/sync_service.dart';
import 'package:kharasana_app/core/utils/api_enums.dart';
import 'package:kharasana_app/core/utils/result.dart';
import 'package:kharasana_app/features/orders/data/datasources/pending_actions_data_source.dart';
import 'package:kharasana_app/features/orders/data/models/add_payment_dto.dart';
import 'package:kharasana_app/features/orders/data/models/create_order_dto.dart';
import 'package:kharasana_app/features/orders/data/models/order_details_dto.dart';
import 'package:kharasana_app/features/orders/data/models/order_summary_dto.dart';
import 'package:kharasana_app/features/orders/data/models/pending_action_dto.dart';
import 'package:kharasana_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:kharasana_app/features/client/data/models/client_statement_dto.dart';

class _FakePendingActions extends PendingActionsDataSource {
  _FakePendingActions(this.actions);

  final List<PendingActionDto> actions;

  @override
  Future<List<PendingActionDto>> getPendingActions() async => List.of(actions);

  @override
  Future<void> removePendingAction(String id) async {
    actions.removeWhere((action) => action.id == id);
  }

  @override
  Future<void> updatePendingAction(PendingActionDto updatedAction) async {
    final index = actions.indexWhere((action) => action.id == updatedAction.id);
    if (index >= 0) actions[index] = updatedAction;
  }
}

class _FakeOrdersRepository implements OrdersRepository {
  _FakeOrdersRepository(this.result);

  Result<int> result;
  int createCalls = 0;
  String? receivedIdempotencyKey;
  Completer<void>? requestStarted;
  Completer<Result<int>>? pendingResult;

  @override
  Future<Result<int>> createOrder(
    CreateOrderDto dto, {
    String? idempotencyKey,
  }) async {
    createCalls++;
    receivedIdempotencyKey = idempotencyKey;
    requestStarted?.complete();
    if (pendingResult != null) return pendingResult!.future;
    return result;
  }

  @override
  Future<Result<PagedResult<OrderSummaryDto>>> getOrders({
    required int pageNumber,
    String? search,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<OrderDetailsDto>> getOrderById(int id) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> startDelivery(int orderId) => throw UnimplementedError();

  @override
  Future<Result<void>> deliverOrder(
    int orderId, {
    double? actualDeliveredQuantity,
    String? deliveryNotes,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<String>> uploadPaymentReceipt(int orderId, String filePath) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> cancelOrder(int orderId) => throw UnimplementedError();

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

CreateOrderDto _orderDto() => CreateOrderDto(
      clientId: 7,
      factoryId: 3,
      concreteTypeId: 5,
      slabType: SlabType.foundation,
      quantity: 12,
      needPump: false,
      transportMethod: TransportMethod.factoryTransport,
    );

PendingActionDto _pendingCreateOrder(
        {String id = 'stable-key', int userId = 7}) =>
    PendingActionDto(
      id: id,
      actionType: 'create_order',
      userId: userId,
      payload: _orderDto().toJson(),
      createdAt: DateTime.utc(2026, 11, 5),
    );

void main() {
  const connected = [ConnectivityResult.wifi];

  test('successful sync reuses the saved idempotency key and removes action',
      () async {
    final pending = _FakePendingActions([_pendingCreateOrder()]);
    final repository = _FakeOrdersRepository(const Success(42));
    final service = SyncService(
      repository,
      pending,
      checkConnectivity: () async => connected,
      readCurrentUserId: () async => 7,
    );

    await service.sync();

    expect(repository.receivedIdempotencyKey, 'stable-key');
    expect(repository.createCalls, 1);
    expect(pending.actions, isEmpty);
  });

  test('retryable failure remains queued and unblocked', () async {
    final action = _pendingCreateOrder();
    final pending = _FakePendingActions([action]);
    final repository = _FakeOrdersRepository(const Error(NetworkFailure()));
    final service = SyncService(
      repository,
      pending,
      checkConnectivity: () async => connected,
      readCurrentUserId: () async => 7,
    );

    await service.sync();

    expect(pending.actions, hasLength(1));
    expect(pending.actions.single.isBlocked, isFalse);
    expect(pending.actions.single.failureMessage, isNotNull);
  });

  test('non-retryable failure is persisted as blocked', () async {
    final pending = _FakePendingActions([_pendingCreateOrder()]);
    final repository = _FakeOrdersRepository(
        const Error(ValidationFailure('بيانات غير صالحة')));
    final service = SyncService(
      repository,
      pending,
      checkConnectivity: () async => connected,
      readCurrentUserId: () async => 7,
    );

    await service.sync();

    expect(pending.actions, hasLength(1));
    expect(pending.actions.single.isBlocked, isTrue);
    expect(pending.actions.single.failureMessage, 'بيانات غير صالحة');
  });

  test('simultaneous sync calls do not submit the same action twice', () async {
    final pending = _FakePendingActions([_pendingCreateOrder()]);
    final repository = _FakeOrdersRepository(const Success(42))
      ..requestStarted = Completer<void>()
      ..pendingResult = Completer<Result<int>>();
    final service = SyncService(
      repository,
      pending,
      checkConnectivity: () async => connected,
      readCurrentUserId: () async => 7,
    );

    final firstSync = service.sync();
    await repository.requestStarted!.future;
    await service.sync();
    repository.pendingResult!.complete(const Success(42));
    await firstSync;

    expect(repository.createCalls, 1);
    expect(pending.actions, isEmpty);
  });

  test('offline connectivity leaves queued actions untouched', () async {
    final pending = _FakePendingActions([_pendingCreateOrder()]);
    final repository = _FakeOrdersRepository(const Success(42));
    final service = SyncService(
      repository,
      pending,
      checkConnectivity: () async => [ConnectivityResult.none],
      readCurrentUserId: () async => 7,
    );

    await service.sync();

    expect(repository.createCalls, 0);
    expect(pending.actions, hasLength(1));
  });

  test('queued actions are never sent under a different user session',
      () async {
    final pending = _FakePendingActions([_pendingCreateOrder(userId: 7)]);
    final repository = _FakeOrdersRepository(const Success(42));
    final service = SyncService(
      repository,
      pending,
      checkConnectivity: () async => connected,
      readCurrentUserId: () async => 9,
    );

    await service.sync();

    expect(repository.createCalls, 0);
    expect(pending.actions, hasLength(1));
    expect(pending.actions.single.isBlocked, isFalse);
  });
}
