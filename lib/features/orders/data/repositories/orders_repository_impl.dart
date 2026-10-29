import 'package:dio/dio.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/utils/result.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/repositories/orders_repository.dart';
import '../datasources/orders_remote_data_source.dart';
import '../datasources/orders_local_data_source.dart';
import '../models/create_order_dto.dart';
import '../models/order_details_dto.dart';
import '../models/add_payment_dto.dart';
import '../../../client/data/models/client_statement_dto.dart';
import '../models/order_summary_dto.dart';

class OrdersRepositoryImpl implements OrdersRepository {
  OrdersRepositoryImpl(this._remote, this._local);
  final OrdersRemoteDataSource _remote;
  final OrdersLocalDataSource _local;

  @override
  Future<Result<int>> createOrder(CreateOrderDto dto) async {
    try {
      final orderId = await _remote.createOrder(dto);
      return Success(orderId);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } catch (e, st) {
      AppLogger.error(
          'OrdersRepository', e, st, 'فشل غير متوقع أثناء إنشاء الطلب');
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<PagedResult<OrderSummaryDto>>> getOrders({
    required int pageNumber,
    String? search,
  }) async {
    try {
      // 1. محاولة الجلب من الشبكة
      final result = await _remote.getOrders(
        pageNumber: pageNumber,
        search: search,
      );

      // 2. تحديث التخزين المحلي في حال النجاح
      if (pageNumber == 1 && search == null) {
        await _local.cacheOrders(result.items);
      }
      return Success(result);
    } on DioException catch (e) {
      // 3. في حال فشل الشبكة، حاول الجلب من التخزين المحلي
      if (pageNumber == 1 && search == null) {
        final cached = await _local.getCachedOrders();
        if (cached != null) {
          return Success(PagedResult(
            items: cached,
            pageNumber: 1,
            pageSize: cached.length,
            totalCount: cached.length,
            totalPages: 1,
          ));
        }
      }
      return Error(mapDioError(e));
    } catch (e, st) {
      AppLogger.error(
          'OrdersRepository', e, st, 'فشل غير متوقع أثناء جلب الطلبات');
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<OrderDetailsDto>> getOrderById(int id) async {
    try {
      final result = await _remote.getOrderById(id);
      await _local.cacheOrderDetails(result);
      return Success(result);
    } on DioException catch (e) {
      final cached = await _local.getCachedOrderDetails(id);
      if (cached != null) {
        return Success(cached);
      }
      return Error(mapDioError(e));
    } catch (e, st) {
      final cached = await _local.getCachedOrderDetails(id);
      if (cached != null) {
        return Success(cached);
      }
      AppLogger.error('OrdersRepository', e, st,
          'فشل غير متوقع أثناء جلب تفاصيل الطلب #$id');
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> startDelivery(int orderId) async {
    try {
      await _remote.startDelivery(orderId);
      return const Success(null);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } catch (e, st) {
      AppLogger.error('OrdersRepository', e, st,
          'فشل غير متوقع أثناء بدء التوصيل #$orderId');
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> deliverOrder(int orderId) async {
    try {
      await _remote.deliverOrder(orderId);
      return const Success(null);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } catch (e, st) {
      AppLogger.error('OrdersRepository', e, st,
          'فشل غير متوقع أثناء تأكيد التسليم #$orderId');
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> addPayment(int orderId, AddPaymentDto dto) async {
    try {
      await _remote.addPayment(orderId, dto);
      return const Success(null);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } catch (e, st) {
      AppLogger.error('OrdersRepository', e, st,
          'فشل غير متوقع أثناء إضافة الدفعة للطلب #$orderId');
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<ClientStatementDto>> getClientStatement(int userId) async {
    try {
      final apiResponse = await _remote.getClientStatement(userId);
      return Success(apiResponse.data!);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } catch (e, st) {
      AppLogger.error('OrdersRepository', e, st,
          'فشل غير متوقع أثناء جلب كشف حساب العميل #$userId');
      return const Error(UnknownFailure());
    }
  }
}
