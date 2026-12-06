import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_response.dart';
import '../models/create_order_dto.dart';
import '../models/order_details_dto.dart';
import '../models/order_summary_dto.dart';
import '../../../../features/orders/data/models/add_payment_dto.dart';
import '../../../client/data/models/client_statement_dto.dart';

class OrdersRemoteDataSource {
  OrdersRemoteDataSource(this._dio);
  final Dio _dio;

  Future<int> createOrder(CreateOrderDto dto, {String? idempotencyKey}) async {
    final response = await _dio.post(
      ApiEndpoints.orders,
      data: dto.toJson(),
      options: idempotencyKey != null
          ? Options(
              headers: {'Idempotency-Key': idempotencyKey},
              extra: {'idempotencyKey': idempotencyKey},
            )
          : null,
    );
    final apiResponse = ApiResponse<CreateOrderResponseDto>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => CreateOrderResponseDto.fromJson(json as Map<String, dynamic>),
    );

    if (!apiResponse.success) {
      throw apiFailure(apiResponse, ApiEndpoints.orders);
    }

    if (apiResponse.data == null) {
      throw const ParseFailure('تعذر قراءة رقم الطلب المنشأ من الخادم.');
    }

    return apiResponse.data!.orderId;
  }

  Future<PagedResult<OrderSummaryDto>> getOrders({
    required int pageNumber,
    int pageSize = 20,
    String? search,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.orders,
      queryParameters: {
        'PageNumber': pageNumber,
        'PageSize': pageSize,
        if (search != null && search.isNotEmpty) 'Search': search,
      },
    );
    final apiResponse = ApiResponse<PagedResult<OrderSummaryDto>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => PagedResult<OrderSummaryDto>.fromJson(
        json as Map<String, dynamic>,
        (item) => OrderSummaryDto.fromJson(item),
      ),
    );
    if (!apiResponse.success) {
      throw apiFailure(apiResponse, ApiEndpoints.orders);
    }
    if (apiResponse.data == null) {
      throw const ParseFailure('تعذر قراءة قائمة الطلبات من الخادم.');
    }
    return apiResponse.data!;
  }

  Future<OrderDetailsDto> getOrderById(int id) async {
    final response = await _dio.get(ApiEndpoints.orderById(id));
    final apiResponse = ApiResponse<OrderDetailsDto>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => OrderDetailsDto.fromJson(json as Map<String, dynamic>),
    );
    if (!apiResponse.success) {
      throw apiFailure(apiResponse, ApiEndpoints.orderById(id));
    }
    if (apiResponse.data == null) {
      throw const ParseFailure('تعذر قراءة تفاصيل الطلب من الخادم.');
    }
    return apiResponse.data!;
  }

  Future<void> startDelivery(int orderId) async {
    final response = await _dio.put(ApiEndpoints.startDelivery(orderId));
    if (response.data is Map<String, dynamic>) {
      final apiResponse = ApiResponse<dynamic>.fromJson(
        response.data as Map<String, dynamic>,
        (json) => json,
      );
      if (!apiResponse.success) {
        throw apiFailure(apiResponse, ApiEndpoints.startDelivery(orderId));
      }
    }
  }

  Future<void> deliverOrder(
    int orderId, {
    double? actualDeliveredQuantity,
    String? deliveryNotes,
  }) async {
    final hasBody = actualDeliveredQuantity != null ||
        (deliveryNotes != null && deliveryNotes.trim().isNotEmpty);
    final response = await _dio.put(
      ApiEndpoints.deliverOrder(orderId),
      data: hasBody
          ? {
              if (actualDeliveredQuantity != null)
                'actualDeliveredQuantity': actualDeliveredQuantity,
              if (deliveryNotes != null && deliveryNotes.trim().isNotEmpty)
                'deliveryNotes': deliveryNotes.trim(),
            }
          : null,
    );
    if (response.data is Map<String, dynamic>) {
      final apiResponse = ApiResponse<dynamic>.fromJson(
        response.data as Map<String, dynamic>,
        (json) => json,
      );
      if (!apiResponse.success) {
        throw apiFailure(apiResponse, ApiEndpoints.deliverOrder(orderId));
      }
    }
  }

  Future<void> cancelOrder(int orderId) async {
    final path = ApiEndpoints.cancelOrder(orderId);
    final response = await _dio.put(path);
    if (response.data is Map<String, dynamic>) {
      final apiResponse = ApiResponse<dynamic>.fromJson(
        response.data as Map<String, dynamic>,
        (json) => json,
      );
      if (!apiResponse.success) {
        throw apiFailure(apiResponse, path);
      }
    }
  }

  Future<void> markQuoteViewed(int orderId) async {
    final path = ApiEndpoints.orderQuoteViewed(orderId);
    await _dio.post(path);
  }

  Future<void> approveQuote(
    int orderId, {
    required int quoteVersion,
    required double expectedUnitPrice,
    String? idempotencyKey,
  }) async {
    final path = ApiEndpoints.orderQuoteApprove(orderId);
    final response = await _dio.post(
      path,
      data: {
        'quoteVersion': quoteVersion,
        'expectedUnitPrice': expectedUnitPrice,
      },
      options: idempotencyKey != null
          ? Options(
              headers: {'Idempotency-Key': idempotencyKey},
              extra: {'idempotencyKey': idempotencyKey},
            )
          : null,
    );
    if (response.data is Map<String, dynamic>) {
      final apiResponse = ApiResponse<dynamic>.fromJson(
        response.data as Map<String, dynamic>,
        (json) => json,
      );
      if (!apiResponse.success) {
        throw apiFailure(apiResponse, path);
      }
    }
  }

  Future<void> rejectQuote(int orderId, {String? reason}) async {
    final path = ApiEndpoints.orderQuoteReject(orderId);
    final response = await _dio.post(
      path,
      data: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
    if (response.data is Map<String, dynamic>) {
      final apiResponse = ApiResponse<dynamic>.fromJson(
        response.data as Map<String, dynamic>,
        (json) => json,
      );
      if (!apiResponse.success) {
        throw apiFailure(apiResponse, path);
      }
    }
  }

  Future<String> uploadPaymentReceipt(int orderId, String filePath) async {
    final path = ApiEndpoints.paymentReceipt(orderId);
    final fileName = filePath.split(RegExp(r'[/\\]')).last;
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
    });
    final response = await _dio.post(path, data: formData);
    if (response.data is Map<String, dynamic>) {
      final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
        response.data as Map<String, dynamic>,
        (json) => Map<String, dynamic>.from(json as Map),
      );
      if (!apiResponse.success) {
        throw apiFailure(apiResponse, path);
      }
      final url = apiResponse.data?['url'] as String?;
      if (url != null && url.isNotEmpty) {
        return url;
      }
    }
    throw const ParseFailure('تعذر قراءة رابط صورة الإيصال من الخادم.');
  }

  Future<ApiResponse<ClientStatementDto>> getClientStatement(int userId) async {
    final path = '${ApiEndpoints.orders}/customers/$userId/statement';
    final response = await _dio.get(path);
    final apiResponse = ApiResponse<ClientStatementDto>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => ClientStatementDto.fromJson(json as Map<String, dynamic>),
    );
    if (!apiResponse.success) {
      throw apiFailure(apiResponse, path);
    }
    if (apiResponse.data == null) {
      throw const ParseFailure('تعذر قراءة كشف الحساب من الخادم.');
    }
    return apiResponse;
  }

  Future<void> addPayment(
    int orderId,
    AddPaymentDto dto, {
    String? idempotencyKey,
  }) async {
    final path = '${ApiEndpoints.orderById(orderId)}/payments';
    final response = await _dio.post(
      path,
      data: dto.toJson(),
      options: idempotencyKey != null
          ? Options(
              headers: {'Idempotency-Key': idempotencyKey},
              extra: {'idempotencyKey': idempotencyKey},
            )
          : null,
    );

    if (response.data is Map<String, dynamic>) {
      final apiResponse = ApiResponse<dynamic>.fromJson(
        response.data as Map<String, dynamic>,
        (json) => json,
      );
      if (!apiResponse.success) {
        throw apiFailure(apiResponse, path);
      }
    }
  }
}
