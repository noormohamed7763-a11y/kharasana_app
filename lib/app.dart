import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/providers/core_providers.dart';
import 'core/providers/connectivity_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/connectivity_banner_widget.dart';
import 'core/services/sync_service.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return buildRouter(storage);
});

class KharasanaApp extends ConsumerWidget {
  const KharasanaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // استدعاء المزامنة تلقائياً عند عودة الاتصال
    ref.listen(connectivityProvider, (previous, next) {
      final wasDisconnected = previous?.value?.contains(ConnectivityResult.none) ?? false;
      final isConnected = next.value != null && !next.value!.contains(ConnectivityResult.none);

      if (wasDisconnected && isConnected) {
        ref.read(syncServiceProvider).sync();
      }
    });

    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'خرسانة',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      builder: (context, child) => Column(
        children: [
          const ConnectivityBannerWidget(),
          Expanded(child: child!),
        ],
      ),
      locale: const Locale('ar', 'YE'),
      supportedLocales: const [Locale('ar', 'YE')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // لا builder يفرض Directionality.rtl.
      //
      // كان هناك واحد، وكان زائداً: MaterialApp يشتقّ اتجاه النصّ من اللغة
      // عبر GlobalWidgetsLocalizations، و'ar' تُعيد rtl. وكان يحمل خللاً
      // صامتاً أيضاً: تحويل child الفارغ إلى SizedBox.shrink() يُعطي شاشة
      // بيضاء بلا أي أثر تشخيصي إن فشل بناء المسار.
    );
  }
}