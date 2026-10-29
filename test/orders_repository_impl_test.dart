import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/errors/failure.dart';
import 'package:kharasana_app/core/network/api_response.dart';
import 'package:kharasana_app/core/utils/api_enums.dart';
import 'package:kharasana_app/core/utils/result.dart';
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
  Future<int> createOrder(CreateOrderDto dto) async {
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
  Future<void> deliverOrder(int orderId) async {
    if (toThrow != null) throw toThrow!;
  }
}

/// مخزن محلي وهمي للاختبارات — يتجاوز العمليات بدون Hive.
class _FakeLocal extends OrdersLocalDataSource {
  @override
  Future<void> cacheOrders(List<OrderSummaryDto> orders) async {}

  @override
  Future<List<OrderSummaryDto>?> getCachedOrders() async => null;

  @override
  Future<void> cacheOrderDetails(OrderDetailsDto order) async {}

  @override
  Future<OrderDetailsDto?> getCachedOrderDetails(int id) async => null;
}

void main() {
  group('OrdersRepositoryImpl — مسارات النجاح', () {
    test('createOrder يُرجع Success مع الـ orderId', () async {
      final repo = OrdersRepositoryImpl(_ThrowingRemote(), _FakeLocal());
      final result = await repo.createOrder(CreateOrderDto(
        clientId: 1,
        factoryId: 1,
        concreteTypeId: 1,
        slabType: SlabType.foundation,
        quantity: 10,
        needPump: false,
        transportMethod: TransportMethod.factoryTransport,
      ));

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

      final repo = OrdersRepositoryImpl(_ThrowingRemote(toThrow: dioError), _FakeLocal());
      final result = await repo.createOrder(CreateOrderDto(
        clientId: 1,
        factoryId: 1,
        concreteTypeId: 1,
        slabType: SlabType.foundation,
        quantity: 10,
        needPump: false,
        transportMethod: TransportMethod.factoryTransport,
      ));

      expect(result, isA<Error<int>>());
      expect((result as Error<int>).failure, isA<ForbiddenFailure>());
    });

    test('خطأ غير متوقع يُحوّل إلى UnknownFailure', () async {
      // الخطأ غير DioException (مثل TypeError من صياغة JSON)
      // يجب أن يُعاد كـ UnknownFailure وليس ينتشر كاستثناء.
      final repo = OrdersRepositoryImpl(_ThrowingRemote(toThrow: TypeError()), _FakeLocal());
      final result = await repo.getOrders(pageNumber: 1);

      expect(result, isA<Error>());
      expect((result as Error).failure, isA<UnknownFailure>());
    });
  });
}
