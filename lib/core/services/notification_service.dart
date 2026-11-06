import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../core/utils/app_logger.dart';

class NotificationService {
  FirebaseMessaging? _messaging;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;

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
      final token = await _messaging!.getToken();
      AppLogger.info(
        'NotificationService',
        token == null ? 'لم يصدر Firebase رمزاً لهذا الجهاز.' : 'تم تسجيل رمز Firebase للجهاز.',
      );

      // 3. الاستماع للتنبيهات أثناء فتح التطبيق
      await _foregroundSubscription?.cancel();
      _foregroundSubscription = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        AppLogger.info('NotificationService', 'تم استلام تنبيه: ${message.notification?.title}');
      });

      await _openedSubscription?.cancel();
      _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        AppLogger.info(
          'NotificationService',
          'فتح المستخدم التطبيق من تنبيه Firebase (${message.data.keys.length} حقول بيانات).',
        );
      });

      final initialMessage = await _messaging!.getInitialMessage();
      if (initialMessage != null) {
        AppLogger.info(
          'NotificationService',
          'بدأ التطبيق من تنبيه Firebase (${initialMessage.data.keys.length} حقول بيانات).',
        );
      }
    } catch (e, st) {
      AppLogger.error('NotificationService', e, st, 'فشل في تهيئة NotificationService');
    }
  }
}
