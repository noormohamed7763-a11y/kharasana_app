import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/errors/failure.dart';
import 'package:kharasana_app/core/network/api_response.dart';
import 'package:kharasana_app/core/utils/api_enums.dart';
import 'package:kharasana_app/core/utils/result.dart';
import 'package:kharasana_app/core/storage/secure_storage_service.dart';
import 'package:kharasana_app/features/orders/data/datasources/orders_local_data_source.dart';
import 'package:kharasana_app/features/orders/data/datasources/orders_remote_data_source.dart';
import 'package:kharasana_app/features/orders/data/repositories/orders_repository_impl.dart';
import 'package:kharasana_app/features/orders/data/models/create_order_dto.dart';
import 'package:kharasana_app/features/orders/data/models/order_details_dto.dart';
import 'package:kharasana_app/features/orders/data/models/order_summary_dto.dart';

/// مصدر مزيف يُرمي ما نحدده بدل الشبكة الفعلية.
class _ThrowingRemote extends OrdersRemoteDataSource {
  _ThrowingRemote({this.toThrow}) : super(Dio());

  final Object? toThrow;

  @override
  Future<int> createOrder(CreateOrderDto dto, {String? idempotencyKey}) async {
    if (toThrow != null) throw toThrow!;
    return 42;
  }

  @override
  Future<PagedResult<OrderSummaryDto>> getOrders({
    required int pageNumber,
    int pageSize = 20,
    String? search,
  }) async {
    if (toThrow != null) throw toThrow!;
    return PagedResult<OrderSummaryDto>(
      items: [],
      pageNumber: 1,
      pageSize: 20,
      totalCount: 0,
      totalPages: 1,
    );
  }

  @override
  Future<OrderDetailsDto> getOrderById(int id) async {
    if (toThrow != null) throw toThrow!;
    return OrderDetailsDto(
      orderId: id,
      orderNumber: 'ORD-001',
      clientId: 1,
      clientName: 'عميل',
      clientPhone: null,
      factoryId: 1,
      factoryName: 'مصنع',
      concreteTypeId: 1,
      concreteTypeName: 'C25',
      slabType: SlabType.foundation,
      quantity: 10,
      needPump: false,
      transportMethod: TransportMethod.factoryTransport,
      status: OrderStatus.newOrder,
      notes: null,
    );
  }

  @override
  Future<void> startDelivery(int orderId) async {
    if (toThrow != null) throw toThrow!;
  }

  @override
  Future<void> deliverOrder(
    int orderId, {
    double? actualDeliveredQuantity,
    String? deliveryNotes,
  }) async {
    if (toThrow != null) throw toThrow!;
  }
}

/// مخزن محلي وهمي للاختبارات — يتجاوز العمليات بدون Hive.
class _FakeLocal extends OrdersLocalDataSource {
  final Map<int, List<OrderSummaryDto>> cachedOrdersByUser = {};
  final Map<String, OrderDetailsDto> cachedDetailsByUserAndOrder = {};

  @override
  Future<void> cacheOrders(
    int userId,
    List<OrderSummaryDto> orders, {
    String? resourceVersion,
  }) async {
    cachedOrdersByUser[userId] = orders;
  }

  @override
  Future<CacheMetadata<List<OrderSummaryDto>>?> getCachedOrders(
      int userId) async {
    final list = cachedOrdersByUser[userId];
    if (list == null) return null;
    return CacheMetadata(userId: userId, fetchedAt: DateTime.now(), data: list);
  }

  @override
  Future<void> cacheOrderDetails(
    int userId,
    OrderDetailsDto order, {
    String? resourceVersion,
  }) async {
    cachedDetailsByUserAndOrder['${userId}_${order.orderId}'] = order;
  }

  @override
  Future<CacheMetadata<OrderDetailsDto>?> getCachedOrderDetails(
    int userId,
    int id,
  ) async {
    final item = cachedDetailsByUserAndOrder['${userId}_$id'];
    if (item == null) return null;
    return CacheMetadata(userId: userId, fetchedAt: DateTime.now(), data: item);
  }

  @override
  Future<void> invalidateOrders(int userId) async {
    cachedOrdersByUser.remove(userId);
  }

  @override
  Future<void> invalidateOrderDetails(int userId, int orderId) async {
    cachedDetailsByUserAndOrder.remove('${userId}_$orderId');
  }

  @override
  Future<void> clearCache(int userId) async {
    cachedOrdersByUser.remove(userId);
    cachedDetailsByUserAndOrder
        .removeWhere((k, _) => k.startsWith('${userId}_'));
  }
}

class _FakeStorage extends SecureStorageService {
  _FakeStorage(this.userId) : super(const FlutterSecureStorage());

  final int userId;

  @override
  Future<int?> readUserId() async => userId;
}

OrderSummaryDto _cachedOrder(int id) => OrderSummaryDto(
      orderId: id,
      orderNumber: 'ORD-$id',
      clientName: 'عميل $id',
      factoryName: 'مصنع',
      concreteTypeName: 'C25',
      quantity: 10,
      transportMethod: TransportMethod.factoryTransport,
      status: OrderStatus.newOrder,
      createdAt: DateTime.utc(2026),
    );

OrderDetailsDto _cachedOrderDetails(int id) => OrderDetailsDto(
      orderId: id,
      orderNumber: 'ORD-$id',
      clientId: 1,
      clientName: 'عميل',
      clientPhone: null,
      factoryId: 1,
      factoryName: 'مصنع',
      concreteTypeId: 1,
      concreteTypeName: 'C25',
      slabType: SlabType.foundation,
      quantity: 10,
      needPump: false,
      transportMethod: TransportMethod.factoryTransport,
      status: OrderStatus.newOrder,
      notes: null,
    );

DioException _networkError() => DioException(
      requestOptions: RequestOptions(path: '/Orders'),
      type: DioExceptionType.connectionError,
    );

void main() {
  group('OrdersRepositoryImpl — مسارات النجاح', () {
    test('createOrder يُرجع Success مع الـ orderId', () async {
      final repo = OrdersRepositoryImpl(_ThrowingRemote(), _FakeLocal());
      final result = await repo.createOrder(
        CreateOrderDto(
          clientId: 1,
          factoryId: 1,
          concreteTypeId: 1,
          slabType: SlabType.foundation,
          quantity: 10,
          needPump: false,
          transportMethod: TransportMethod.factoryTransport,
        ),
      );

      expect(result, isA<Success<int>>());
      expect((result as Success<int>).data, 42);
    });

    test('getOrderById يُرجع Success مع تفاصيل الطلب', () async {
      final repo = OrdersRepositoryImpl(_ThrowingRemote(), _FakeLocal());
      final result = await repo.getOrderById(1);

      expect(result, isA<Success<OrderDetailsDto>>());
      expect((result as Success).data.orderId, 1);
    });

    test('startDelivery و deliverOrder يُرجعان Success', () async {
      final repo = OrdersRepositoryImpl(_ThrowingRemote(), _FakeLocal());

      expect(await repo.startDelivery(1), isA<Success>());
      expect(await repo.deliverOrder(1), isA<Success>());
    });
  });

  group('OrdersRepositoryImpl — مسارات الفشل', () {
    test('DioException يُحوّل إلى Failure عبر mapDioError', () async {
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/api/orders'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/orders'),
          data: {'message': 'غير مصرح لك'},
          statusCode: 403,
        ),
        type: DioExceptionType.badResponse,
      );

      final repo = OrdersRepositoryImpl(
        _ThrowingRemote(toThrow: dioError),
        _FakeLocal(),
      );
      final result = await repo.createOrder(
        CreateOrderDto(
          clientId: 1,
          factoryId: 1,
          concreteTypeId: 1,
          slabType: SlabType.foundation,
          quantity: 10,
          needPump: false,
          transportMethod: TransportMethod.factoryTransport,
        ),
      );

      expect(result, isA<Error<int>>());
      expect((result as Error<int>).failure, isA<ForbiddenFailure>());
    });

    test('خطأ غير متوقع يُحوّل إلى UnknownFailure', () async {
      // الخطأ غير DioException (مثل TypeError من صياغة JSON)
      // يجب أن يُعاد كـ UnknownFailure وليس ينتشر كاستثناء.
      final repo = OrdersRepositoryImpl(
        _ThrowingRemote(toThrow: TypeError()),
        _FakeLocal(),
      );
      final result = await repo.getOrders(pageNumber: 1);

      expect(result, isA<Error>());
      expect((result as Error).failure, isA<UnknownFailure>());
    });
  });

  group('OrdersRepositoryImpl — عزل التخزين المحلي حسب المستخدم', () {
    test('قائمة الطلبات غير متاحة من cache مستخدم آخر', () async {
      final local = _FakeLocal()..cachedOrdersByUser[1] = [_cachedOrder(101)];
      final userOne = OrdersRepositoryImpl(
        _ThrowingRemote(toThrow: _networkError()),
        local,
        _FakeStorage(1),
      );
      final userTwo = OrdersRepositoryImpl(
        _ThrowingRemote(toThrow: _networkError()),
        local,
        _FakeStorage(2),
      );

      final userOneResult = await userOne.getOrders(pageNumber: 1);
      final userTwoResult = await userTwo.getOrders(pageNumber: 1);

      expect(userOneResult, isA<Success<PagedResult<OrderSummaryDto>>>());
      expect(
        (userOneResult as Success<PagedResult<OrderSummaryDto>>)
            .data
            .items
            .single
            .orderId,
        101,
      );
      expect(userTwoResult, isA<Error<PagedResult<OrderSummaryDto>>>());
    });

    test('تفاصيل الطلب غير متاحة من cache مستخدم آخر', () async {
      final local = _FakeLocal()
        ..cachedDetailsByUserAndOrder['1_101'] = _cachedOrderDetails(101);
      final userOne = OrdersRepositoryImpl(
        _ThrowingRemote(toThrow: _networkError()),
        local,
        _FakeStorage(1),
      );
      final userTwo = OrdersRepositoryImpl(
        _ThrowingRemote(toThrow: _networkError()),
        local,
        _FakeStorage(2),
      );

      final userOneResult = await userOne.getOrderById(101);
      final userTwoResult = await userTwo.getOrderById(101);

      expect(userOneResult, isA<Success<OrderDetailsDto>>());
      expect(userTwoResult, isA<Error<OrderDetailsDto>>());
    });
  });
}
