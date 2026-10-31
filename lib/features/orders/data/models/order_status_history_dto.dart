import '../../../../core/utils/api_enums.dart';

class OrderStatusHistoryDto {
  final int id;
  final int orderId;
  final OrderStatus previousStatus;
  final OrderStatus newStatus;
  final int changedByUserId;
  final DateTime changedAt;
  final String? reason;

  OrderStatusHistoryDto({
    required this.id,
    required this.orderId,
    required this.previousStatus,
    required this.newStatus,
    required this.changedByUserId,
    required this.changedAt,
    this.reason,
  });

  factory OrderStatusHistoryDto.fromJson(Map<String, dynamic> json) {
    return OrderStatusHistoryDto(
      id: json['id'] as int,
      orderId: json['orderId'] as int,
      previousStatus: OrderStatus.fromApiValue(json['previousStatus']),
      newStatus: OrderStatus.fromApiValue(json['newStatus']),
      changedByUserId: json['changedByUserId'] as int,
      changedAt: DateTime.parse(json['changedAt'] as String),
      reason: json['reason'] as String?,
    );
  }
}
