import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/utils/app_logger.dart';
import '../models/order_summary_dto.dart';
import '../models/order_details_dto.dart';

/// غلاف البيانات المخزنة محلياً متضمناً بيانات التعريف الوصفية (Metadata)
class CacheMetadata<T> {
  final int userId;
  final DateTime fetchedAt;
  final int schemaVersion;
  final bool isStale;
  final String? resourceVersion;
  final T data;

  const CacheMetadata({
    required this.userId,
    required this.fetchedAt,
    this.schemaVersion = currentSchemaVersion,
    this.isStale = false,
    this.resourceVersion,
    required this.data,
  });

  static const int currentSchemaVersion = 2;

  Map<String, dynamic> toJson(Object? Function(T value) toJsonT) => {
        'userId': userId,
        'fetchedAt': fetchedAt.toIso8601String(),
        'schemaVersion': schemaVersion,
        'isStale': isStale,
        if (resourceVersion != null) 'resourceVersion': resourceVersion,
        'data': toJsonT(data),
      };

  factory CacheMetadata.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic raw) fromJsonT,
  ) {
    return CacheMetadata<T>(
      userId: json['userId'] as int? ?? 0,
      fetchedAt: DateTime.tryParse(json['fetchedAt'] as String? ?? '') ??
          DateTime.now(),
      schemaVersion: json['schemaVersion'] as int? ?? 1,
      isStale: json['isStale'] as bool? ?? false,
      resourceVersion: json['resourceVersion'] as String?,
      data: fromJsonT(json['data']),
    );
  }

  CacheMetadata<T> asStale() {
    return CacheMetadata<T>(
      userId: userId,
      fetchedAt: fetchedAt,
      schemaVersion: schemaVersion,
      isStale: true,
      resourceVersion: resourceVersion,
      data: data,
    );
  }
}

class OrdersLocalDataSource {
  OrdersLocalDataSource([Box? box]) : _box = box;

  final Box? _box;

  Box get _effectiveBox => _box ?? Hive.box('orders');

  static const int currentSchemaVersion = 2;

  // ============================================================
  // تخزين وجلب قائمة الطلبات
  // ============================================================

  Future<void> cacheOrders(
    int userId,
    List<OrderSummaryDto> orders, {
    String? resourceVersion,
  }) async {
    final metadata = CacheMetadata<List<OrderSummaryDto>>(
      userId: userId,
      fetchedAt: DateTime.now(),
      schemaVersion: currentSchemaVersion,
      resourceVersion: resourceVersion,
      data: orders,
    );
    await _effectiveBox.put(
      'user_${userId}_orders_list',
      jsonEncode(
        metadata.toJson((list) => list.map((o) => o.toJson()).toList()),
      ),
    );
  }

  Future<CacheMetadata<List<OrderSummaryDto>>?> getCachedOrders(
    int userId,
  ) async {
    final raw = _effectiveBox.get('user_${userId}_orders_list');
    if (raw == null) return null;

    try {
      if (raw is String) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic> &&
            decoded.containsKey('schemaVersion') &&
            decoded.containsKey('data')) {
          final cached = CacheMetadata<List<OrderSummaryDto>>.fromJson(
            decoded,
            (items) => (items as List<dynamic>)
                .map((e) => OrderSummaryDto.fromJson(e as Map<String, dynamic>))
                .toList(),
          );
          // التحقق من مطابقة المستخدم لضمان العزل
          if (cached.userId != userId) return null;
          return cached;
        }
      } else if (raw is List) {
        // ترحيل آمن من النمط القديم v1 (مصفوفة سلاسل JSON مباشرة)
        final legacyItems = raw
            .map((json) =>
                OrderSummaryDto.fromJson(jsonDecode(json as String)))
            .toList();
        final migrated = CacheMetadata<List<OrderSummaryDto>>(
          userId: userId,
          fetchedAt: DateTime.now(),
          schemaVersion: currentSchemaVersion,
          data: legacyItems,
        );
        await cacheOrders(userId, legacyItems);
        return migrated;
      }
    } catch (e) {
      AppLogger.warning(
        'OrdersLocalDataSource',
        'تلف بيانات تخزين الطلبات المؤقتة للمستخدم $userId: $e',
      );
      await invalidateOrders(userId);
    }
    return null;
  }

  // ============================================================
  // تخزين وجلب تفاصيل الطلب
  // ============================================================

  Future<void> cacheOrderDetails(
    int userId,
    OrderDetailsDto order, {
    String? resourceVersion,
  }) async {
    final metadata = CacheMetadata<OrderDetailsDto>(
      userId: userId,
      fetchedAt: DateTime.now(),
      schemaVersion: currentSchemaVersion,
      resourceVersion: resourceVersion,
      data: order,
    );
    await _effectiveBox.put(
      'user_${userId}_order_details_${order.orderId}',
      jsonEncode(metadata.toJson((item) => item.toJson())),
    );
  }

  Future<CacheMetadata<OrderDetailsDto>?> getCachedOrderDetails(
    int userId,
    int id,
  ) async {
    final raw = _effectiveBox.get('user_${userId}_order_details_$id');
    if (raw == null) return null;

    try {
      if (raw is String) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic> &&
            decoded.containsKey('schemaVersion') &&
            decoded.containsKey('data')) {
          final cached = CacheMetadata<OrderDetailsDto>.fromJson(
            decoded,
            (item) => OrderDetailsDto.fromJson(item as Map<String, dynamic>),
          );
          if (cached.userId != userId) return null;
          return cached;
        } else if (decoded is Map<String, dynamic>) {
          // ترحيل النمط القديم
          final legacyOrder = OrderDetailsDto.fromJson(decoded);
          final migrated = CacheMetadata<OrderDetailsDto>(
            userId: userId,
            fetchedAt: DateTime.now(),
            schemaVersion: currentSchemaVersion,
            data: legacyOrder,
          );
          await cacheOrderDetails(userId, legacyOrder);
          return migrated;
        }
      }
    } catch (e) {
      AppLogger.warning(
        'OrdersLocalDataSource',
        'تلف تفاصيل الطلب المؤقتة #$id للمستخدم $userId: $e',
      );
      await invalidateOrderDetails(userId, id);
    }
    return null;
  }

  // ============================================================
  // إبطال ومسح الذاكرة المؤقتة (Invalidation & Clear)
  // ============================================================

  Future<void> invalidateOrders(int userId) async {
    await _effectiveBox.delete('user_${userId}_orders_list');
  }

  Future<void> invalidateOrderDetails(int userId, int orderId) async {
    await _effectiveBox.delete('user_${userId}_order_details_$orderId');
  }

  Future<void> clearCache(int userId) async {
    final prefix = 'user_${userId}_';
    final keysToDelete = _effectiveBox.keys
        .where((key) => key.toString().startsWith(prefix))
        .toList();
    for (final key in keysToDelete) {
      await _effectiveBox.delete(key);
    }
  }

  Future<void> clearAll() async {
    await _effectiveBox.clear();
  }
}
