import 'package:flutter/foundation.dart'; // ✅ إضافة الاستيراد
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app.dart';
import 'core/widgets/sync_initializer.dart';
import 'core/services/notification_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. تهيئة Hive
  await Hive.initFlutter();
  await Hive.openBox('orders');
  await Hive.openBox('pending_actions');
  await Hive.openBox('drafts');

  // 2. تهيئة Firebase (فقط إذا لم نكن في بيئة الويب)
  // ملاحظة (AUD-04): مزامنة رمز FCM مع الخادم وإرسال الإشعارات الفورية مؤجلان
  // لإصدار لاحق؛ تُبقى التهيئة هنا آمنة ومعزولة دون تعارض عند غياب google-services.json.
  if (!kIsWeb) {
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await Firebase.initializeApp();
      await NotificationService().initialize();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('🔥 Firebase initialization failed: $e');
      }
    }
  } else if (kDebugMode) {
    debugPrint('🌐 Running on Web, skipping Firebase initialization.');
  }

  runApp(const ProviderScope(child: SyncInitializer(child: KharasanaApp())));
}
