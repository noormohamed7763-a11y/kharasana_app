import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../core/utils/app_logger.dart';

class NotificationService {
  FirebaseMessaging? _messaging;

  Future<void> initialize() async {
    try {
      // التحقق من تهيئة Firebase
      if (Firebase.apps.isEmpty) {
        AppLogger.warning('NotificationService', 'Firebase غير مهيأ، سيتم تخطي تهيئة التنبيهات');
        return;
      }

      _messaging = FirebaseMessaging.instance;

      // 1. طلب الإذن (للـ iOS والـ Android 13+)
      NotificationSettings settings = await _messaging!.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        AppLogger.info('NotificationService', 'تم منح إذن التنبيهات');
      }

      // 2. الحصول على رمز الجهاز (Token) — لإرساله للخادم لاحقاً
      String? token = await _messaging!.getToken();
      AppLogger.info('NotificationService', 'FCM Token: $token');

      // 3. الاستماع للتنبيهات أثناء فتح التطبيق
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        AppLogger.info('NotificationService', 'تم استلام تنبيه: ${message.notification?.title}');
      });
    } catch (e, st) {
      AppLogger.error('NotificationService', e, st, 'فشل في تهيئة NotificationService');
    }
  }
}
