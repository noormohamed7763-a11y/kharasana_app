import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../core/utils/app_logger.dart';

class NotificationService {
  FirebaseMessaging? _messaging;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<String>? _tokenRefreshSubscription;

  void Function(int orderId)? onOrderNotificationTapped;
  Future<void> Function(String token)? onTokenAvailable;

  Future<void> initialize({
    void Function(int orderId)? onOrderTapped,
    Future<void> Function(String token)? onTokenSync,
  }) async {
    onOrderNotificationTapped = onOrderTapped;
    onTokenAvailable = onTokenSync;

    try {
      if (Firebase.apps.isEmpty) {
        AppLogger.warning(
          'NotificationService',
          'Firebase غير مهيأ، سيتم تخطي تهيئة التنبيهات مع الاحتفاظ بآلية العمل الآمنة.',
        );
        return;
      }

      _messaging = FirebaseMessaging.instance;

      // 1. طلب إذن الإشعارات
      final settings = await _messaging!.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        AppLogger.info(
            'NotificationService', 'تم منح إذن التنبيهات من المستخدم');
      } else if (settings.authorizationStatus == AuthorizationStatus.denied) {
        AppLogger.warning(
          'NotificationService',
          'تم رفض إذن التنبيهات من قبل المستخدم؛ لن يستقبل التطبيق تنبيهات مرئية في الخلفية.',
        );
      }

      // 2. الحصول على رمز الجهاز (Token) وإرساله للخادم
      final token = await _messaging!.getToken();
      if (token != null) {
        AppLogger.info('NotificationService', 'تم الحصول على رمز FCM بنجاح');
        await _syncTokenSafely(token);
      }

      // 3. الاستماع لتحديثات الرمز (Token Refresh)
      await _tokenRefreshSubscription?.cancel();
      _tokenRefreshSubscription = _messaging!.onTokenRefresh.listen((newToken) {
        AppLogger.info('NotificationService', 'تم تحديث رمز FCM للجهاز');
        _syncTokenSafely(newToken);
      });

      // 4. الاستماع للتنبيهات أثناء فتح التطبيق (Foreground)
      await _foregroundSubscription?.cancel();
      _foregroundSubscription =
          FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        AppLogger.info(
          'NotificationService',
          'تنبيه أثناء فتح التطبيق: ${message.notification?.title}',
        );
      });

      // 5. الاستماع للنقر على التنبيه من الخلفية (Background -> Open)
      await _openedSubscription?.cancel();
      _openedSubscription =
          FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _handleMessageNavigation(message);
      });

      // 6. التعامل مع بدء التشغيل من حالة الإغلاق التام (Terminated)
      final initialMessage = await _messaging!.getInitialMessage();
      if (initialMessage != null) {
        _handleMessageNavigation(initialMessage);
      }
    } catch (e, st) {
      AppLogger.error(
        'NotificationService',
        e,
        st,
        'فشل في تهيئة NotificationService',
      );
    }
  }

  void _handleMessageNavigation(RemoteMessage message) {
    AppLogger.info('NotificationService', 'توجيه المستخدم من التنبيه');
    final rawOrderId = message.data['orderId'] ?? message.data['order_id'];
    if (rawOrderId != null) {
      final orderId = int.tryParse(rawOrderId.toString());
      if (orderId != null && onOrderNotificationTapped != null) {
        onOrderNotificationTapped!(orderId);
      }
    }
  }

  Future<void> _syncTokenSafely(String token) async {
    if (onTokenAvailable == null) return;
    try {
      await onTokenAvailable!(token);
    } catch (e, st) {
      AppLogger.error(
          'NotificationService', e, st, 'تعذّر مزامنة رمز FCM مع الخادم');
    }
  }

  Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _tokenRefreshSubscription?.cancel();
  }
}
