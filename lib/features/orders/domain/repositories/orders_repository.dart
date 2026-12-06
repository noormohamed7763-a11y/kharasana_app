import '../../../../core/network/api_response.dart';
import '../../../../core/utils/result.dart';
import '../../data/models/create_order_dto.dart';
import '../../data/models/order_details_dto.dart';
import '../../data/models/order_summary_dto.dart';
import '../../data/models/add_payment_dto.dart';
import '../../../client/data/models/client_statement_dto.dart';

abstract class OrdersRepository {
  Future<Result<int>> createOrder(CreateOrderDto dto, {String? idempotencyKey});

  Future<Result<PagedResult<OrderSummaryDto>>> getOrders({
    required int pageNumber,
    String? search,
  });

  Future<Result<OrderDetailsDto>> getOrderById(int id);

  // ---- إجراءات السائق ----

  /// السائق يبدأ التوصيل: Approved → OnTheWay
  Future<Result<void>> startDelivery(int orderId);

  /// السائق يؤكّد التسليم: OnTheWay → Delivered
  Future<Result<void>> deliverOrder(
    int orderId, {
    double? actualDeliveredQuantity,
    String? deliveryNotes,
  });

  /// العميل يُلغي طلباً ما زال قيد الانتظار قبل اعتماده من المصنع
  Future<Result<void>> cancelOrder(int orderId);

  /// تسجيل اطلاع العميل على عرض سعر الخرسانة المخصصة (إيصال قراءة فقط)
  Future<Result<void>> markQuoteViewed(int orderId);

  /// الموافقة الصريحة للعميل على عرض سعر المصنع (مع قفل السعر QuoteVersion + ExpectedUnitPrice)
  Future<Result<void>> approveQuote(
    int orderId, {
    required int quoteVersion,
    required double expectedUnitPrice,
    String? idempotencyKey,
  });

  /// رفض العميل لعرض السعر (يُغلق الطلب لديه مع إمكانية إعادة فتحه من المصنع بعرض جديد)
  Future<Result<void>> rejectQuote(int orderId, {String? reason});

  /// يسترجع كشف حساب العميل
  Future<Result<ClientStatementDto>> getClientStatement(int userId);

  /// يرفع صورة إيصال الحوالة (اختياري) ويعيد رابطها النسبي
  Future<Result<String>> uploadPaymentReceipt(int orderId, String filePath);

  /// يسجل دفعة مالية للطلب
  Future<Result<void>> addPayment(int orderId, AddPaymentDto dto,
      {String? idempotencyKey});
}
