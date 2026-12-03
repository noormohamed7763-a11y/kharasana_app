import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/theme/app_theme.dart';
import 'package:kharasana_app/core/widgets/app_button.dart';
import 'package:kharasana_app/core/widgets/empty_state.dart';
import 'package:kharasana_app/core/widgets/error_state.dart';
import 'package:kharasana_app/features/orders/presentation/screens/add_payment_screen.dart';

Widget _createTestHost({
  required Widget child,
  double width = 360,
  double height = 800,
  double textScale = 1.0,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: Size(width, height),
      textScaler: TextScaler.linear(textScale),
    ),
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  group('اختبارات الواجهة وتجربة المستخدم (UI & Accessibility Hardening)', () {
    testWidgets(
        'ErrorStateView يعرض رسالة الخطأ وزر إعادة المحاولة مع دعم RTL وتكبير الخط 1.5',
        (tester) async {
      var retryClicked = false;

      await tester.pumpWidget(
        _createTestHost(
          textScale: 1.5,
          child: ErrorStateView(
            message: 'تعذر الاتصال بالخادم، يرجى المحاولة لاحقاً',
            onRetry: () => retryClicked = true,
          ),
        ),
      );

      expect(find.text('تعذر الاتصال بالخادم، يرجى المحاولة لاحقاً'),
          findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);

      await tester.tap(find.text('إعادة المحاولة'));
      expect(retryClicked, isTrue);
    });

    testWidgets(
        'EmptyState يعرض الأيقونة والعنوان والزر دون أي تجاوز في شاشة ضيقة (320dp)',
        (tester) async {
      var actionClicked = false;

      await tester.pumpWidget(
        _createTestHost(
          width: 320,
          textScale: 1.3,
          child: EmptyState(
            title: 'لا توجد طلبات سابقة',
            message: 'ابدأ بإنشاء طلب خرسانة جديد ومتابعة شحناتك خطوة بخطوة',
            actionLabel: 'طلب خرسانة جديد',
            onAction: () => actionClicked = true,
          ),
        ),
      );

      expect(find.text('لا توجد طلبات سابقة'), findsOneWidget);
      expect(find.text('طلب خرسانة جديد'), findsOneWidget);

      // التأكد من عدم وجود أي خطأ تجاوز بصري (A RenderFlex overflowed...)
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('طلب خرسانة جديد'));
      expect(actionClicked, isTrue);
    });

    testWidgets('PrimaryButton يتجاوب مع حالة التحميل ويعطل النقر المزدوج',
        (tester) async {
      var clickCount = 0;

      await tester.pumpWidget(
        _createTestHost(
          child: PrimaryButton(
            label: 'تأكيد الحجز',
            isLoading: true,
            onPressed: () => clickCount++,
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(PrimaryButton));
      expect(clickCount, 0); // لم يُنفذ لأن الزر في حالة Loading
    });

    testWidgets(
        'AddPaymentScreen تتجاوب عبر شاشات 320dp و 412dp مع تكبير نص 1.4',
        (tester) async {
      for (final width in [320.0, 360.0, 412.0]) {
        await tester.pumpWidget(
          ProviderScope(
            child: _createTestHost(
              width: width,
              textScale: 1.4,
              child: const AddPaymentScreen(orderId: 77),
            ),
          ),
        );

        expect(find.text('تسجيل دفعة للطلب #77'), findsOneWidget);
        expect(find.text('المبلغ المدفوع (ر.ي)'), findsOneWidget);
        expect(find.text('طريقة الدفع'), findsOneWidget);
        expect(find.text('تأكيد وإرسال الدفعة'), findsOneWidget);

        // لا يوجد تجاوز في أي من مقاسات الشاشة الثلاثة
        expect(tester.takeException(), isNull);
      }
    });
  });
}
