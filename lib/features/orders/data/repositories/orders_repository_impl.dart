import 'package:dio/dio.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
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
  OrdersRepositoryImpl(this._remote, this._local, [this._secureStorage]);
  final OrdersRemoteDataSource _remote;
  final OrdersLocalDataSource _local;
  final SecureStorageService? _secureStorage;

  Future<int?> _readCacheUserId() async {
    try {
      return await _secureStorage?.readUserId();
    } catch (e, st) {
      AppLogger.error(
        'OrdersRepository',
        e,
        st,
        'تعذّرت قراءة هوية المستخدم لعزل بيانات الطلبات المحلية',
      );
      return null;
    }
  }

  bool _isNetworkOrTimeout(DioException e) {
    return e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout;
  }

  @override
  Future<Result<int>> createOrder(
    CreateOrderDto dto, {
    String? idempotencyKey,
  }) async {
    final userId = await _readCacheUserId();
    try {
      final orderId = await _remote.createOrder(
        dto,
        idempotencyKey: idempotencyKey,
      );
      // إبطال التخزين المؤقت بعد إنشاء طلب جديد لضمان تحديث القائمة فوراً
      if (userId != null) {
        await _local.invalidateOrders(userId);
      }
      return Success(orderId);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
        'OrdersRepository',
        e,
        st,
        'فشل غير متوقع أثناء إنشاء الطلب',
      );
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<PagedResult<OrderSummaryDto>>> getOrders({
    required int pageNumber,
    String? search,
  }) async {
    final userId = await _readCacheUserId();
    try {
      // 1. محاولة الجلب من الشبكة
      final result = await _remote.getOrders(
        pageNumber: pageNumber,
        search: search,
      );

      // 2. تحديث التخزين المحلي في حال النجاح (الصفحة الأولى وبلا بحث)
      if (pageNumber == 1 && search == null && userId != null) {
        await _local.cacheOrders(userId, result.items);
      }
      return Success(result);
    } on DioException catch (e) {
      // لا يُعرض الـ Cache عند 401 أو 403 أو 404 أو أخطاء الخادم، فقط عند انقطاع الشبكة أو انتهاء المهلة
      if (_isNetworkOrTimeout(e) &&
          pageNumber == 1 &&
          search == null &&
          userId != null) {
        final cached = await _local.getCachedOrders(userId);
        if (cached != null) {
          return Success(
            PagedResult(
              items: cached.data,
              pageNumber: 1,
              pageSize: cached.data.length,
              totalCount: cached.data.length,
              totalPages: 1,
              isStale: true,
            ),
          );
        }
      }
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
        'OrdersRepository',
        e,
        st,
        'فشل غير متوقع أثناء جلب الطلبات',
      );
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<OrderDetailsDto>> getOrderById(int id) async {
    final userId = await _readCacheUserId();
    try {
      final result = await _remote.getOrderById(id);
      if (userId != null) {
        await _local.cacheOrderDetails(userId, result);
      }
      return Success(result);
    } on DioException catch (e) {
      // الـ Cache مسموح به فقط عند تعثر الاتصال الشبكي أو الـ Timeout
      if (_isNetworkOrTimeout(e) && userId != null) {
        final cached = await _local.getCachedOrderDetails(userId, id);
        if (cached != null) {
          return Success(cached.data.copyWith(isStale: true));
        }
      }
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
        'OrdersRepository',
        e,
        st,
        'فشل غير متوقع أثناء جلب تفاصيل الطلب #$id',
      );
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> startDelivery(int orderId) async {
    final userId = await _readCacheUserId();
    try {
      await _remote.startDelivery(orderId);
      if (userId != null) {
        await _local.invalidateOrderDetails(userId, orderId);
        await _local.invalidateOrders(userId);
      }
      return const Success(null);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
        'OrdersRepository',
        e,
        st,
        'فشل غير متوقع أثناء بدء التوصيل #$orderId',
      );
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> deliverOrder(
    int orderId, {
    double? actualDeliveredQuantity,
    String? deliveryNotes,
  }) async {
    final userId = await _readCacheUserId();
    try {
      await _remote.deliverOrder(
        orderId,
        actualDeliveredQuantity: actualDeliveredQuantity,
        deliveryNotes: deliveryNotes,
      );
      if (userId != null) {
        await _local.invalidateOrderDetails(userId, orderId);
        await _local.invalidateOrders(userId);
      }
      return const Success(null);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
        'OrdersRepository',
        e,
        st,
        'فشل غير متوقع أثناء تأكيد التسليم #$orderId',
      );
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> cancelOrder(int orderId) async {
    final userId = await _readCacheUserId();
    try {
      await _remote.cancelOrder(orderId);
      if (userId != null) {
        await _local.invalidateOrderDetails(userId, orderId);
        await _local.invalidateOrders(userId);
      }
      return const Success(null);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
        'OrdersRepository',
        e,
        st,
        'فشل غير متوقع أثناء إلغاء الطلب #$orderId',
      );
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> markQuoteViewed(int orderId) async {
    try {
      await _remote.markQuoteViewed(orderId);
      return const Success(null);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (_) {
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> approveQuote(
    int orderId, {
    required int quoteVersion,
    required double expectedUnitPrice,
    String? idempotencyKey,
  }) async {
    final userId = await _readCacheUserId();
    try {
      await _remote.approveQuote(
        orderId,
        quoteVersion: quoteVersion,
        expectedUnitPrice: expectedUnitPrice,
        idempotencyKey: idempotencyKey,
      );
      if (userId != null) {
        await _local.invalidateOrderDetails(userId, orderId);
        await _local.invalidateOrders(userId);
      }
      return const Success(null);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
        'OrdersRepository',
        e,
        st,
        'فشل غير متوقع أثناء الموافقة على عرض سعر الطلب #$orderId',
      );
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> rejectQuote(int orderId, {String? reason}) async {
    final userId = await _readCacheUserId();
    try {
      await _remote.rejectQuote(orderId, reason: reason);
      if (userId != null) {
        await _local.invalidateOrderDetails(userId, orderId);
        await _local.invalidateOrders(userId);
      }
      return const Success(null);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
        'OrdersRepository',
        e,
        st,
        'فشل غير متوقع أثناء رفض عرض سعر الطلب #$orderId',
      );
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<String>> uploadPaymentReceipt(
    int orderId,
    String filePath,
  ) async {
    try {
      final url = await _remote.uploadPaymentReceipt(orderId, filePath);
      return Success(url);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
        'OrdersRepository',
        e,
        st,
        'فشل غير متوقع أثناء رفع صورة إيصال الطلب #$orderId',
      );
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> addPayment(
    int orderId,
    AddPaymentDto dto, {
    String? idempotencyKey,
  }) async {
    final userId = await _readCacheUserId();
    try {
      await _remote.addPayment(
        orderId,
        dto,
        idempotencyKey: idempotencyKey,
      );
      // إبطال التخزين المؤقت بعد نجاح الدفعة لتحديث الرصيد والمدفوعات
      if (userId != null) {
        await _local.invalidateOrderDetails(userId, orderId);
        await _local.invalidateOrders(userId);
      }
      return const Success(null);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
        'OrdersRepository',
        e,
        st,
        'فشل غير متوقع أثناء إضافة الدفعة للطلب #$orderId',
      );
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
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
        'OrdersRepository',
        e,
        st,
        'فشل غير متوقع أثناء جلب كشف حساب العميل #$userId',
      );
      return const Error(UnknownFailure());
    }
  }
}
