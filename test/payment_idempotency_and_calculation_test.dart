import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/errors/failure.dart';
import 'package:kharasana_app/core/providers/core_providers.dart';
import 'package:kharasana_app/core/utils/api_enums.dart';
import 'package:kharasana_app/core/utils/result.dart';
import 'package:kharasana_app/features/orders/data/models/add_payment_dto.dart';
import 'package:kharasana_app/features/orders/data/models/order_details_dto.dart';
import 'package:kharasana_app/features/orders/data/models/order_summary_dto.dart';
import 'package:kharasana_app/features/client/data/models/client_statement_dto.dart';
import 'package:kharasana_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:kharasana_app/features/orders/presentation/providers/add_payment_controller.dart';
import 'package:kharasana_app/features/orders/data/models/create_order_dto.dart';
import 'package:kharasana_app/core/network/api_response.dart';

class _MockPaymentRepo implements OrdersRepository {
  final List<String?> recordedIdempotencyKeys = [];
  bool failNextCall = false;

  @override
  Future<Result<void>> addPayment(
    int orderId,
    AddPaymentDto dto, {
    String? idempotencyKey,
  }) async {
    recordedIdempotencyKeys.add(idempotencyKey);
    if (failNextCall) {
      failNextCall = false;
      return const Error(NetworkFailure());
    }
    return const Success(null);
  }

  @override
  Future<Result<OrderDetailsDto>> getOrderById(int id) async =>
      throw UnimplementedError();

  @override
  Future<Result<int>> createOrder(CreateOrderDto dto,
          {String? idempotencyKey}) async =>
      throw UnimplementedError();

  @override
  Future<Result<PagedResult<OrderSummaryDto>>> getOrders({
    required int pageNumber,
    String? search,
  }) async =>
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

void main() {
  test('استبعاد الدفعات المرفوضة من حساب PaidAmount وRemainingAmount', () {
    final payments = [
      OrderPaymentDto(
        id: 1,
        orderId: 10,
        paymentDate: DateTime.now(),
        amount: 20000.0,
        paymentMethod: PaymentMethod.bankTransfer,
        paymentMethodDisplay: 'تحويل بنكي',
        verificationStatus: 'Verified', // معتمدة
      ),
      OrderPaymentDto(
        id: 2,
        orderId: 10,
        paymentDate: DateTime.now(),
        amount: 15000.0,
        paymentMethod: PaymentMethod.cash,
        paymentMethodDisplay: 'نقدي',
        verificationStatus: 'Rejected', // مرفوضة (يجب استبعادها تماماً)
        verificationNotes: 'إشعار غير مطابق',
      ),
      OrderPaymentDto(
        id: 3,
        orderId: 10,
        paymentDate: DateTime.now(),
        amount: 10000.0,
        paymentMethod: PaymentMethod.cash,
        paymentMethodDisplay: 'نقدي',
        verificationStatus: 'Pending', // قيد المراجعة (تُحتسب للمشتري مؤقتاً)
      ),
    ];

    final order = OrderDetailsDto(
      orderId: 10,
      orderNumber: 'ORD-10',
      clientId: 1,
      clientName: 'عميل',
      clientPhone: '777000000',
      factoryId: 1,
      factoryName: 'مصنع الأمل',
      concreteTypeId: 1,
      concreteTypeName: 'C25',
      slabType: SlabType.roof,
      quantity: 10,
      needPump: false,
      unitPrice: 10000,
      totalPrice: 100000,
      netAmount: 100000,
      transportMethod: TransportMethod.factoryTransport,
      status: OrderStatus.onTheWay,
      payments: payments,
    );

    // الإجمالي: 100,000
    // المدفوع المعتمد (20,000) + قيد المراجعة (10,000) = 30,000 (مع استبعاد 15,000 المرفوضة)
    expect(order.paidAmount, 30000.0);
    // المتبقي: 100,000 - 30,000 = 70,000
    expect(order.remainingAmount, 70000.0);
  });

  test(
      'AddPaymentController يولد Idempotency-Key ويحافظ عليه أثناء إعادة المحاولة',
      () async {
    final mockRepo = _MockPaymentRepo();
    mockRepo.failNextCall = true; // المحاولة الأولى ستفشل

    final container = ProviderContainer(
      overrides: [
        ordersRepositoryProvider.overrideWithValue(mockRepo),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(addPaymentControllerProvider.notifier);
    final paymentDto = AddPaymentDto(
      amount: 50000,
      paymentMethod: PaymentMethod.bankTransfer,
      referenceNo: 'REF-12345',
    );

    // 1. المحاولة الأولى (ستفشل)
    final firstResult = await controller.addPayment(10, paymentDto);
    expect(firstResult, isFalse);
    expect(mockRepo.recordedIdempotencyKeys.length, 1);
    final firstKey = mockRepo.recordedIdempotencyKeys.first;
    expect(firstKey, isNotNull);
    expect(firstKey!.isNotEmpty, isTrue);

    // 2. إعادة المحاولة لنفس العملية (يجب أن تستخدم نفس المفتاح تماماً)
    final retryResult = await controller.addPayment(10, paymentDto);
    expect(retryResult, isTrue);
    expect(mockRepo.recordedIdempotencyKeys.length, 2);
    final retryKey = mockRepo.recordedIdempotencyKeys[1];
    expect(retryKey, equals(firstKey)); // تطابق تام للمفتاح لمنع التكرار البنكي
  });

  test('استبعاد الدفعة المرفوضة عندما يرسلها الباكند كرقم صحيح (3 = Rejected)',
      () {
    final json = {
      'id': 5,
      'orderId': 1,
      'paymentDate': '2026-11-27T00:00:00Z',
      'amount': 250000,
      'paymentMethod': 2,
      'paymentMethodDisplay': 'حوالة كريمي',
      'verificationStatus': 3, // Rejected in C# enum
    };
    final payment = OrderPaymentDto.fromJson(json);
    expect(payment.isRejected, isTrue);
    expect(payment.verificationStatus, 'Rejected');

    final order = OrderDetailsDto(
      orderId: 1,
      orderNumber: 'ORD-2026-001',
      clientId: 1,
      clientName: 'عميل',
      clientPhone: '777123456',
      factoryId: 1,
      factoryName: 'مصنع',
      concreteTypeId: 1,
      concreteTypeName: 'C25',
      slabType: SlabType.roof,
      quantity: 10,
      needPump: false,
      unitPrice: 50000,
      totalPrice: 500000,
      netAmount: 500000,
      transportMethod: TransportMethod.factoryTransport,
      status: OrderStatus.approved,
      payments: [payment],
    );
    expect(order.paidAmount, 0.0);
    expect(order.remainingAmount, 500000.0);
  });
}
