import 'package:flutter/foundation.dart'; // ✅ إضافة الاستيراد
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
// ... استيراد firebase_messaging اختياري ...
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app.dart';
import 'core/widgets/sync_initializer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. تهيئة Hive
  await Hive.initFlutter();
  await Hive.openBox('orders');
  await Hive.openBox('pending_actions');

  // 2. تهيئة Firebase (فقط إذا لم نكن في بيئة الويب)
  if (!kIsWeb) {
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('🔥 Firebase initialization failed: $e');
    }
  } else {
    debugPrint('🌐 Running on Web, skipping Firebase initialization.');
  }

  runApp(const ProviderScope(child: SyncInitializer(child: KharasanaApp())));
}
