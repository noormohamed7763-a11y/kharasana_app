import 'package:flutter/foundation.dart';

class AppConstants {
  AppConstants._();

  // ============================================================
  // App
  // ============================================================

  static const String appName = 'خرسانة';
  static const int defaultPageSize = 20;
  static const String currencySymbol = 'ر.ي';
  static const String yemenPhonePrefix = '+967';

  // ============================================================
  // API
  // ============================================================

  static const String _defaultApiBaseUrl =
      'https://kharasana-api.runasp.net/api/v1';

  /// API root, including the version prefix (for example `/api/v1`).
  static String get apiBaseUrl {
    const configuredUrl = String.fromEnvironment('API_BASE_URL');
    final value = configuredUrl.trim().isEmpty
        ? _defaultApiBaseUrl
        : configuredUrl.trim();
    final sanitized = value.replaceFirst(RegExp(r'/+$'), '');

    if (kReleaseMode) {
      if (sanitized.isEmpty ||
          sanitized.contains('localhost') ||
          sanitized.contains('127.0.0.1')) {
        throw StateError(
          'لا يُسمح باستخدام رابط فارغ أو محلي في وضع الإنتاج: $sanitized',
        );
      }
    }

    return sanitized;
  }

  /// SignalR is mapped at the server root, outside the versioned API path.
  static String get trackingHubUrl =>
      Uri.parse(apiBaseUrl).resolve('/trackingHub').toString();

  static String get baseUrlDev => apiBaseUrl;

  // ============================================================
  // Debug Mode
  // ============================================================

  static bool get isDebugMode {
    var debugMode = false;

    assert(() {
      debugMode = true;
      return true;
    }());

    return debugMode;
  }
}
