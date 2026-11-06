import '../../../../core/utils/api_enums.dart';

class OrderSummaryDto {
  final int orderId;
  final String orderNumber;
  final String clientName;
  final String? clientPhone;
  final String? driverName;
  final int? driverId;
  final String factoryName;
  final String concreteTypeName;
  final double quantity;

  /// السعر الإجمالي — `null` عندما لم يُسعَّر الطلب بعد من قِبل المصنع.
  /// الخادم يُرجع `"totalPrice": null` في هذه الحالة.
  final double? totalPrice;
  final double? totalDiscountAmount;
  final double? netAmount;
  final TransportMethod transportMethod;
  final OrderStatus status;
  final DateTime? pouringDate;
  final DateTime? createdAt;
  final double? latitude;
  final double? longitude;

  OrderSummaryDto({
    required this.orderId,
    required this.orderNumber,
    required this.clientName,
    this.clientPhone,
    this.driverName,
    this.driverId,
    required this.factoryName,
    required this.concreteTypeName,
    required this.quantity,
    this.totalPrice,
    this.totalDiscountAmount,
    this.netAmount,
    required this.transportMethod,
    required this.status,
    this.pouringDate,
    required this.createdAt,
    this.latitude,
    this.longitude,
  });

  factory OrderSummaryDto.fromJson(Map<String, dynamic> json) {
    return OrderSummaryDto(
      orderId: json['orderId'] as int,
      orderNumber: json['orderNumber'] as String,
      clientName: json['clientName'] as String,
      clientPhone: json['clientPhone'] as String?,
      driverName: json['driverName'] as String?,
      driverId: json['driverId'] as int?,
      factoryName: json['factoryName'] as String,
      concreteTypeName: json['concreteTypeName'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      totalPrice: (json['totalPrice'] as num?)?.toDouble(),
      totalDiscountAmount: (json['totalDiscountAmount'] as num?)?.toDouble(),
      netAmount: (json['netAmount'] as num?)?.toDouble(),
      transportMethod:
          TransportMethod.fromApiValue(json['transportMethod'] as int),
      status: OrderStatus.fromApiValue(json['status']),
      pouringDate: json['pouringDate'] != null
          ? DateTime.tryParse(json['pouringDate'] as String)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'orderNumber': orderNumber,
      'clientName': clientName,
      'clientPhone': clientPhone,
      'driverName': driverName,
      'driverId': driverId,
      'factoryName': factoryName,
      'concreteTypeName': concreteTypeName,
      'quantity': quantity,
      'totalPrice': totalPrice,
      'totalDiscountAmount': totalDiscountAmount,
      'netAmount': netAmount,
      'transportMethod': transportMethod.toApiValue(),
      'status': status.toApiValue(),
      'pouringDate': pouringDate?.toIso8601String(),
      'createdAt': createdAt?.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}
