import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/order_summary_dto.dart';
import '../models/order_details_dto.dart';

class OrdersLocalDataSource {
  OrdersLocalDataSource([Box? box]) : _box = box;

  final Box? _box;

  Box get _effectiveBox => _box ?? Hive.box('orders');

  Future<void> cacheOrders(List<OrderSummaryDto> orders) async {
    final data = orders.map((o) => jsonEncode(o.toJson())).toList();
    await _effectiveBox.put('orders_list', data);
  }

  Future<List<OrderSummaryDto>?> getCachedOrders() async {
    final data = _effectiveBox.get('orders_list') as List<dynamic>?;
    if (data == null) return null;
    return data.map((json) => OrderSummaryDto.fromJson(jsonDecode(json))).toList();
  }

  Future<void> cacheOrderDetails(OrderDetailsDto order) async {
    await _effectiveBox.put('order_details_${order.orderId}', jsonEncode(order.toJson()));
  }

  Future<OrderDetailsDto?> getCachedOrderDetails(int id) async {
    final raw = _effectiveBox.get('order_details_$id') as String?;
    if (raw == null) return null;
    return OrderDetailsDto.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }
}
