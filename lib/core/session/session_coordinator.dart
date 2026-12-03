import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../storage/secure_storage_service.dart';
import '../utils/app_logger.dart';
import '../../features/authentication/presentation/providers/auth_controller.dart';
import '../../features/driver/presentation/providers/driver_status_controller.dart';
import '../../features/orders/presentation/providers/orders_list_controller.dart';
import '../../services/background_tracking_service.dart';
import '../providers/core_providers.dart';

/// منسق الجلسة المركزي لضمان إغلاق كافة الاتصالات والموارد والذاكرة المؤقتة
/// عند تسجيل الخروج أو عند فشل تجديد التوكن (401).
class SessionCoordinator {
  final SecureStorageService _secureStorage;
  final Ref _ref;

  SessionCoordinator(this._secureStorage, this._ref);

  Future<void> terminateSession({bool notifyAuth = true}) async {
    AppLogger.info(
        'SessionCoordinator', 'بدء إنهاء الجلسة وإيقاف جميع الخدمات');

    // 1. إيقاف التتبع في الخلفية
    try {
      stopBackgroundTracking();
    } catch (e, st) {
      AppLogger.error(
          'SessionCoordinator', e, st, 'تعذر إيقاف background tracking');
    }

    // 2. إيقاف تتبع وبث موقع السائق وSignalR
    try {
      await _ref.read(trackingServiceProvider).stopTracking();
    } catch (e, st) {
      AppLogger.error(
          'SessionCoordinator', e, st, 'تعذر إيقاف trackingService');
    }

    // 3. فصل SignalR للعميل ومسح الحالة
    try {
      await _ref.read(clientTrackingServiceProvider.notifier).disconnect();
    } catch (e, st) {
      AppLogger.error(
          'SessionCoordinator', e, st, 'تعذر فصل clientTrackingService');
    }

    // 4. مسح الذاكرة المؤقتة للطلبات الخاصة بالمستخدم في Hive
    try {
      final userId = await _secureStorage.readUserId();
      if (userId != null) {
        await _ref.read(ordersLocalDataSourceProvider).clearCache(userId);
      }
    } catch (e, st) {
      AppLogger.error(
          'SessionCoordinator', e, st, 'تعذر مسح الذاكرة المؤقتة للطلبات');
    }

    // 5. مسح التخزين الآمن للجلسة
    try {
      await _secureStorage.clearSession();
    } catch (e, st) {
      AppLogger.error('SessionCoordinator', e, st, 'تعذر مسح SecureStorage');
    }

    // 6. إبطال المزودات التي تحتوي على بيانات المستخدم
    if (_ref.exists(driverStatusControllerProvider)) {
      _ref.invalidate(driverStatusControllerProvider);
    }
    if (_ref.exists(sessionUserProvider)) {
      _ref.invalidate(sessionUserProvider);
    }
    if (_ref.exists(ordersListControllerProvider)) {
      _ref.invalidate(ordersListControllerProvider);
    }

    // 7. إشعار حالة المصادقة AuthState
    if (notifyAuth) {
      try {
        _ref.read(authControllerProvider.notifier).notifySessionExpired();
      } catch (e, st) {
        AppLogger.error(
            'SessionCoordinator', e, st, 'تعذر إشعار AuthController');
      }
    }

    AppLogger.info('SessionCoordinator', 'اكتمل إنهاء الجلسة بنجاح');
  }
}

final sessionCoordinatorProvider = Provider<SessionCoordinator>((ref) {
  final secureStorage = ref.watch(secureStorageProvider);
  return SessionCoordinator(secureStorage, ref);
});
