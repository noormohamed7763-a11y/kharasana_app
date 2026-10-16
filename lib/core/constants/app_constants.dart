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

  /// Base URL for the API.
  static String get baseUrlDev {
    return 'https://kharasana-api.runasp.net/api/v1';
  }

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
