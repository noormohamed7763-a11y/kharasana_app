import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/errors/failure.dart';
import 'package:kharasana_app/core/network/api_response.dart';
import 'package:kharasana_app/core/storage/secure_storage_service.dart';
import 'package:kharasana_app/core/utils/api_enums.dart';
import 'package:kharasana_app/core/utils/result.dart';
import 'package:kharasana_app/features/orders/data/datasources/orders_local_data_source.dart';
import 'package:kharasana_app/features/orders/data/datasources/orders_remote_data_source.dart';
import 'package:kharasana_app/features/orders/data/models/add_payment_dto.dart';
import 'package:kharasana_app/features/orders/data/models/create_order_dto.dart';
import 'package:kharasana_app/features/orders/data/models/order_details_dto.dart';
import 'package:kharasana_app/features/orders/data/models/order_summary_dto.dart';
import 'package:kharasana_app/features/orders/data/repositories/orders_repository_impl.dart';

class _FakeRemote extends OrdersRemoteDataSource {
  _FakeRemote() : super(Dio());

  DioException? errorToThrow;
  int createOrderCallCount = 0;
  int addPaymentCallCount = 0;
  int deliverOrderCallCount = 0;

  @override
  Future<PagedResult<OrderSummaryDto>> getOrders({
    required int pageNumber,
    int pageSize = 20,
    String? search,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    return PagedResult(
      items: [],
      pageNumber: 1,
      pageSize: 20,
      totalCount: 0,
      totalPages: 1,
    );
  }

  @override
  Future<OrderDetailsDto> getOrderById(int id) async {
    if (errorToThrow != null) throw errorToThrow!;
    return _testOrderDetails(id);
  }

  @override
  Future<int> createOrder(CreateOrderDto dto, {String? idempotencyKey}) async {
    if (errorToThrow != null) throw errorToThrow!;
    createOrderCallCount++;
    return 99;
  }

  @override
  Future<void> addPayment(
    int orderId,
    AddPaymentDto dto, {
    String? idempotencyKey,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    addPaymentCallCount++;
  }

  @override
  Future<void> deliverOrder(
    int orderId, {
    double? actualDeliveredQuantity,
    String? deliveryNotes,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    deliverOrderCallCount++;
  }
}

class _MemoryLocal extends OrdersLocalDataSource {
  final Map<int, CacheMetadata<List<OrderSummaryDto>>> ordersCache = {};
  final Map<String, CacheMetadata<OrderDetailsDto>> detailsCache = {};
  int invalidateOrdersCalls = 0;
  int invalidateDetailsCalls = 0;

  @override
  Future<void> cacheOrders(
    int userId,
    List<OrderSummaryDto> orders, {
    String? resourceVersion,
  }) async {
    ordersCache[userId] = CacheMetadata(
      userId: userId,
      fetchedAt: DateTime.now(),
      data: orders,
    );
  }

  @override
  Future<CacheMetadata<List<OrderSummaryDto>>?> getCachedOrders(
    int userId,
  ) async =>
      ordersCache[userId];

  @override
  Future<void> cacheOrderDetails(
    int userId,
    OrderDetailsDto order, {
    String? resourceVersion,
  }) async {
    detailsCache['${userId}_${order.orderId}'] = CacheMetadata(
      userId: userId,
      fetchedAt: DateTime.now(),
      data: order,
    );
  }

  @override
  Future<CacheMetadata<OrderDetailsDto>?> getCachedOrderDetails(
    int userId,
    int id,
  ) async =>
      detailsCache['${userId}_$id'];

  @override
  Future<void> invalidateOrders(int userId) async {
    invalidateOrdersCalls++;
    ordersCache.remove(userId);
  }

  @override
  Future<void> invalidateOrderDetails(int userId, int orderId) async {
    invalidateDetailsCalls++;
    detailsCache.remove('${userId}_$orderId');
  }
}

class _FixedStorage extends SecureStorageService {
  _FixedStorage(this.userId) : super(const FlutterSecureStorage());
  final int userId;

  @override
  Future<int?> readUserId() async => userId;
}

OrderDetailsDto _testOrderDetails(int id) => OrderDetailsDto(
      orderId: id,
      orderNumber: 'ORD-$id',
      clientId: 10,
      clientName: 'عميل',
      clientPhone: '777000000',
      factoryId: 1,
      factoryName: 'مصنع الأمل',
      concreteTypeId: 2,
      concreteTypeName: 'C30',
      slabType: SlabType.roof,
      quantity: 15,
      needPump: true,
      transportMethod: TransportMethod.factoryTransport,
      status: OrderStatus.onTheWay,
    );

void main() {
  late _FakeRemote remote;
  late _MemoryLocal local;
  late _FixedStorage storage;
  late OrdersRepositoryImpl repository;

  setUp(() async {
    remote = _FakeRemote();
    local = _MemoryLocal();
    storage = _FixedStorage(10);
    repository = OrdersRepositoryImpl(remote, local, storage);

    // تجهيز بيانات مخزنة مسبقاً للمستخدم 10
    await local.cacheOrders(10, [
      OrderSummaryDto(
        orderId: 101,
        orderNumber: 'ORD-101',
        clientName: 'عميل',
        factoryName: 'مصنع الأمل',
        concreteTypeName: 'C30',
        quantity: 15,
        transportMethod: TransportMethod.factoryTransport,
        status: OrderStatus.newOrder,
        createdAt: DateTime.now(),
      )
    ]);
    await local.cacheOrderDetails(10, _testOrderDetails(101));
  });

  DioException createDioException({
    required int statusCode,
    required DioExceptionType type,
  }) {
    return DioException(
      requestOptions: RequestOptions(path: '/test'),
      response: Response(
        requestOptions: RequestOptions(path: '/test'),
        statusCode: statusCode,
        data: {'message': 'Error $statusCode'},
      ),
      type: type,
    );
  }

  test(
      'لا يُعرض Cache أبداً عند خطأ 401 Unauthorized ويرجع Error(UnauthorizedFailure)',
      () async {
    remote.errorToThrow = createDioException(
      statusCode: 401,
      type: DioExceptionType.badResponse,
    );

    final ordersResult = await repository.getOrders(pageNumber: 1);
    expect(ordersResult, isA<Error<PagedResult<OrderSummaryDto>>>());
    final failure = (ordersResult as Error).failure;
    expect(failure, isA<UnauthorizedFailure>());

    final detailsResult = await repository.getOrderById(101);
    expect(detailsResult, isA<Error<OrderDetailsDto>>());
    expect((detailsResult as Error).failure, isA<UnauthorizedFailure>());
  });

  test('لا يُعرض Cache عند خطأ 403 Forbidden', () async {
    remote.errorToThrow = createDioException(
      statusCode: 403,
      type: DioExceptionType.badResponse,
    );

    final result = await repository.getOrders(pageNumber: 1);
    expect(result, isA<Error<PagedResult<OrderSummaryDto>>>());
    expect((result as Error).failure, isA<ForbiddenFailure>());
  });

  test('لا يُعرض Cache عند خطأ 404 NotFound', () async {
    remote.errorToThrow = createDioException(
      statusCode: 404,
      type: DioExceptionType.badResponse,
    );

    final result = await repository.getOrderById(101);
    expect(result, isA<Error<OrderDetailsDto>>());
    expect((result as Error).failure, isA<NotFoundFailure>());
  });

  test(
      'يُعرض Cache فقط عند انقطاع الشبكة (Connection Error) موسوماً بـ isStale=true',
      () async {
    remote.errorToThrow = DioException(
      requestOptions: RequestOptions(path: '/orders'),
      type: DioExceptionType.connectionError,
      error: 'Network unreachable',
    );

    final result = await repository.getOrders(pageNumber: 1);
    expect(result, isA<Success<PagedResult<OrderSummaryDto>>>());
    final paged = (result as Success<PagedResult<OrderSummaryDto>>).data;
    expect(paged.items.length, 1);
    expect(paged.isStale, isTrue); // مؤكد: وسم البيانات بأنها قديمة

    final detailsResult = await repository.getOrderById(101);
    expect(detailsResult, isA<Success<OrderDetailsDto>>());
    final details = (detailsResult as Success<OrderDetailsDto>).data;
    expect(details.orderId, 101);
    expect(details.isStale, isTrue);
  });

  test(
      'إبطال الـ Cache المحلي بعد العمليات: createOrder, addPayment, deliverOrder',
      () async {
    // 1. بعد إنشاء طلب
    await repository.createOrder(
      CreateOrderDto(
        clientId: 10,
        factoryId: 1,
        concreteTypeId: 2,
        quantity: 10,
        needPump: false,
        transportMethod: TransportMethod.factoryTransport,
        slabType: SlabType.foundation,
      ),
    );
    expect(local.invalidateOrdersCalls, 1);

    // 2. بعد إضافة دفعة
    await repository.addPayment(
      101,
      AddPaymentDto(
        amount: 5000,
        paymentMethod: PaymentMethod.bankTransfer,
      ),
    );
    expect(local.invalidateDetailsCalls, 1);
    expect(local.invalidateOrdersCalls, 2);

    // 3. بعد تأكيد التسليم
    await repository.deliverOrder(101);
    expect(local.invalidateDetailsCalls, 2);
    expect(local.invalidateOrdersCalls, 3);
  });
}
