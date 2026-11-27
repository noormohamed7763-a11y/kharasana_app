import 'package:flutter/foundation.dart';

class AppConstants {
  AppConstants._();

  // ============================================================
  // App & Environment (dev / prod via --dart-define)
  // ============================================================

  static const String appName = 'خرسانة';
  static const int defaultPageSize = 20;
  static const String currencySymbol = 'ر.ي';
  static const String yemenPhonePrefix = '+967';

  /// بيئة التشغيل الحالية: `dev` أو `prod` (تُمرَّر عبر `--dart-define=APP_ENV=prod`).
  static const String appEnv =
      String.fromEnvironment('APP_ENV', defaultValue: 'dev');

  static bool get isProduction => appEnv.toLowerCase() == 'prod';

  // ============================================================
  // API — بدون عناوين إنتاج مكتوبة داخل الكود
  // ============================================================

  static const String _devEmulatorFallbackUrl = 'http://10.0.2.2:5000/api/v1';

  /// API root, including the version prefix (for example `/api/v1`).
  /// يُمرَّر في الإنتاج عبر `--dart-define=API_BASE_URL=...` أو `--dart-define-from-file=env/prod.json`.
  static String get apiBaseUrl {
    const configuredUrl = String.fromEnvironment('API_BASE_URL');
    final trimmed = configuredUrl.trim();

    if (kReleaseMode || isProduction) {
      final sanitized = trimmed.replaceFirst(RegExp(r'/+$'), '');
      if (sanitized.isEmpty ||
          sanitized.contains('localhost') ||
          sanitized.contains('127.0.0.1') ||
          sanitized.contains('10.0.2.2')) {
        throw StateError(
          'يجب تمرير رابط إنتاج حقيقي عبر API_BASE_URL في وضع الإنتاج: "$sanitized"',
        );
      }
      return sanitized;
    }

    final value = trimmed.isEmpty ? _devEmulatorFallbackUrl : trimmed;
    return value.replaceFirst(RegExp(r'/+$'), '');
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
