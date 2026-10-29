import 'package:firebase_messaging/firebase_messaging.dart';
import '../../core/utils/app_logger.dart';

class NotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  Future<void> initialize() async {
    // 1. طلب الإذن (للـ iOS والـ Android 13+)
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      AppLogger.info('NotificationService', 'تم منح إذن التنبيهات');
    }

    // 2. الحصول على رمز الجهاز (Token) — لإرساله للخادم لاحقاً
    String? token = await _messaging.getToken();
    AppLogger.info('NotificationService', 'FCM Token: $token');

    // 3. الاستماع للتنبيهات أثناء فتح التطبيق
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      AppLogger.info('NotificationService', 'تم استلام تنبيه: ${message.notification?.title}');
    });
  }
}
