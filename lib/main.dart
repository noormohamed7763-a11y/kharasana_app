import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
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

  // 2. تهيئة Firebase
  // await Firebase.initializeApp();
  // await FirebaseMessaging.instance.requestPermission();
  // final String? token = await FirebaseMessaging.instance.getToken();
  // debugPrint('========================================');
  // debugPrint('🔥 FCM TOKEN: $token');
  // debugPrint('========================================');

  runApp(const ProviderScope(child: SyncInitializer(child: KharasanaApp())));
}
