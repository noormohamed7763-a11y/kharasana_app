// Removed unused import: import 'dart:convert';
import 'package:http/http.dart'
    as http; // Assuming this is how it's used based on dependency error

import 'package:kharasana_app/services/tracking_service.dart';
import 'package:kharasana_app/services/background_tracking_service.dart';

class OrderApiService {
  final String baseUrl;
  final TrackingService _trackingService;

  OrderApiService(this.baseUrl, this._trackingService);

  /// دالة لبدء الرحلة، تقوم بتحديث الحالة في الـ API ثم بدء التتبع اللحظي
  Future<bool> startDelivery(int orderId, String token) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/Orders/$orderId/start-delivery'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        // بدء الخدمة في الخلفية لضمان استمرارية التتبع
        await initializeBackgroundService(
          orderId,
          Uri.parse(baseUrl).resolve('/trackingHub').toString(),
        );
        return true;
      }
      return false;
    } catch (e) {
      // Log error internally
      return false;
    }
  }

  /// دالة لإنهاء الرحلة، توقف التتبع ثم تُحدث الحالة
  Future<bool> deliverOrder(int orderId, String token) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/Orders/$orderId/deliver'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        // إيقاف التتبع عند التسليم
        await _trackingService.stopTracking();
        return true;
      }
      return false;
    } catch (e) {
      // Log error internally
      return false;
    }
  }
}
