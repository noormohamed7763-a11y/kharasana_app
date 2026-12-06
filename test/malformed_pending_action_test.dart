import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/errors/failure.dart';
import 'package:kharasana_app/core/services/sync_service.dart';
import 'package:kharasana_app/core/utils/result.dart';
import 'package:kharasana_app/features/orders/data/datasources/pending_actions_data_source.dart';
import 'package:kharasana_app/features/orders/data/models/create_order_dto.dart';
import 'package:kharasana_app/features/orders/data/models/order_details_dto.dart';
import 'package:kharasana_app/features/orders/data/models/order_summary_dto.dart';
import 'package:kharasana_app/features/orders/data/models/pending_action_dto.dart';
import 'package:kharasana_app/features/orders/data/models/add_payment_dto.dart';
import 'package:kharasana_app/features/client/data/models/client_statement_dto.dart';
import 'package:kharasana_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:kharasana_app/core/network/api_response.dart';

class _MockRepo implements OrdersRepository {
  int attempts = 0;
  String? lastIdempotencyKey;
  bool shouldFailWithRetryable = true;

  @override
  Future<Result<int>> createOrder(
    CreateOrderDto dto, {
    String? idempotencyKey,
  }) async {
    attempts++;
    lastIdempotencyKey = idempotencyKey;

    if (shouldFailWithRetryable) {
      return const Error(NetworkFailure());
    }
    return const Success(1234);
  }

  @override
  Future<Result<PagedResult<OrderSummaryDto>>> getOrders({
    required int pageNumber,
    String? search,
  }) async =>
      throw UnimplementedError();

  @override
  Future<Result<OrderDetailsDto>> getOrderById(int id) async =>
      throw UnimplementedError();

  @override
  Future<Result<void>> startDelivery(int orderId) async =>
      throw UnimplementedError();

  @override
  Future<Result<void>> deliverOrder(
    int orderId, {
    double? actualDeliveredQuantity,
    String? deliveryNotes,
  }) async =>
      throw UnimplementedError();

  @override
  Future<Result<String>> uploadPaymentReceipt(
    int orderId,
    String filePath,
  ) async =>
      throw UnimplementedError();

  @override
  Future<Result<void>> cancelOrder(int orderId) async =>
      throw UnimplementedError();

  @override
  Future<Result<void>> addPayment(
    int orderId,
    AddPaymentDto dto, {
    String? idempotencyKey,
  }) async =>
      throw UnimplementedError();

  @override
  Future<Result<ClientStatementDto>> getClientStatement(int userId) async =>
      throw UnimplementedError();

  @override
  Future<Result<void>> markQuoteViewed(int orderId) async =>
      throw UnimplementedError();

  @override
  Future<Result<void>> approveQuote(
    int orderId, {
    required int quoteVersion,
    required double expectedUnitPrice,
    String? idempotencyKey,
  }) async =>
      throw UnimplementedError();

  @override
  Future<Result<void>> rejectQuote(int orderId, {String? reason}) async =>
      throw UnimplementedError();
}

class _MockDataSource extends PendingActionsDataSource {
  final Map<String, PendingActionDto> actions = {};

  @override
  Future<void> addPendingAction(PendingActionDto action) async {
    actions[action.id] = action;
  }

  @override
  Future<List<PendingActionDto>> getPendingActions() async {
    return actions.values.toList();
  }

  @override
  Future<void> removePendingAction(String id) async {
    actions.remove(id);
  }

  @override
  Future<void> updatePendingAction(PendingActionDto updatedAction) async {
    actions[updatedAction.id] = updatedAction;
  }
}

void main() {
  test('العمليات التالفة لا تُحذف بصمت: تُنقل إلى حالة blocked مع سبب تشخيصي',
      () async {
    final ds = _MockDataSource();

    // إضافة عملية معلقة برقم مستخدم مفقود وغير مدعومة
    final corruptAction = PendingActionDto(
      id: 'corrupt_1',
      actionType: 'unsupported_type',
      userId: null,
      payload: {'bad': 'data'},
      createdAt: DateTime.now(),
    );
    await ds.addPendingAction(corruptAction);

    final repo = _MockRepo();
    final syncService = SyncService(
      repo,
      ds,
      checkConnectivity: () async => [ConnectivityResult.wifi],
      readCurrentUserId: () async => 55,
    );

    await syncService.sync();

    final remaining = await ds.getPendingActions();
    expect(remaining.length, 1);
    expect(remaining.first.isBlocked, isTrue);
    expect(remaining.first.failureMessage, isNotNull);
  });

  test('إعادة المحاولة تحافظ على ثبات idempotency key مع زيادة عداد المحاولات',
      () async {
    final ds = _MockDataSource();
    final pending = PendingActionDto(
      id: 'fixed-uuid-key-999',
      actionType: 'create_order',
      userId: 55,
      payload: {
        'clientId': 55,
        'factoryId': 1,
        'concreteTypeId': 2,
        'quantity': 10,
        'needPump': false,
        'transportMethod': 1,
        'slabType': 1,
      },
      createdAt: DateTime.now(),
      retryCount: 0,
    );
    await ds.addPendingAction(pending);

    final repo = _MockRepo();
    repo.shouldFailWithRetryable = true;

    final syncService = SyncService(
      repo,
      ds,
      checkConnectivity: () async => [ConnectivityResult.wifi],
      readCurrentUserId: () async => 55,
    );

    // المحاولة الأولى
    await syncService.sync();

    expect(repo.lastIdempotencyKey, 'fixed-uuid-key-999');
    var updated = (await ds.getPendingActions()).first;
    expect(updated.retryCount, 1);
    expect(updated.id, 'fixed-uuid-key-999'); // المفتاح ثابت لم يتغير
    expect(
        updated.isBlocked, isFalse); // لا يزال غير محظور لأنه خطأ قابل للمحاولة

    // محاكاة وصول عداد المحاولات إلى الحد الأقصى (5)
    await ds.updatePendingAction(updated.copyWith(
      retryCount: 4,
      lastAttemptAt: DateTime.now().subtract(const Duration(minutes: 2)),
    ));
    await syncService.sync();

    updated = (await ds.getPendingActions()).first;
    expect(updated.retryCount, 5);
    expect(updated.isBlocked, isTrue); // تم حظره بعد استنفاد الـ 5 محاولات
  });
}
