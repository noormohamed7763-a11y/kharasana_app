import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/utils/api_enums.dart';

void main() {
  group('OrderStatus.fromApiValue — القيم النصية', () {
    test('تحلّل كلّ القيم المعرّفة بالخادم', () {
      expect(OrderStatus.fromApiValue('New'), OrderStatus.newOrder);
      expect(OrderStatus.fromApiValue('Pending'), OrderStatus.pending);
      expect(OrderStatus.fromApiValue('Approved'), OrderStatus.approved);
      expect(OrderStatus.fromApiValue('Rejected'), OrderStatus.rejected);
      expect(OrderStatus.fromApiValue('Cancelled'), OrderStatus.cancelled);
      expect(OrderStatus.fromApiValue('OnTheWay'), OrderStatus.onTheWay);
      expect(OrderStatus.fromApiValue('Delivered'), OrderStatus.delivered);
      expect(OrderStatus.fromApiValue('Closed'), OrderStatus.closed);
      expect(OrderStatus.fromApiValue('Scheduled'), OrderStatus.scheduled);
      expect(OrderStatus.fromApiValue('AwaitingFactoryQuote'),
          OrderStatus.awaitingFactoryQuote);
      expect(OrderStatus.fromApiValue('AwaitingClientApproval'),
          OrderStatus.awaitingClientApproval);
      expect(OrderStatus.fromApiValue('ClientRejectedQuote'),
          OrderStatus.clientRejectedQuote);
      expect(
          OrderStatus.fromApiValue('QuoteExpired'), OrderStatus.quoteExpired);
    });

    test('نص غير معروف يرمي ArgumentError وليس قيمة افتراضية', () {
      // إن أرسل الخادم حالة جديدة غير متوقعة، يجب أن يُرمى
      // لا يُعاد هميشة newOrder مباشرة — كان ذلك يعرض طلباتاً
      // بحالة غير صحيحة للسائق.
      expect(
        () => OrderStatus.fromApiValue('Invalid'),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('OrderStatus.fromApiValue — القيم الرقمية', () {
    test('تحلّل الفهارس الصحيحة وفقاً لترتيب التعداد', () {
      for (int i = 0; i < OrderStatus.values.length; i++) {
        expect(OrderStatus.fromApiValue(i), OrderStatus.values[i]);
      }
    });

    test('رقم خارج المدى يرمي ArgumentError وليس RangeError', () {
      // DriverStatus._restore و UserDto._at يتحقّقان من الحدود يدوياً،
      // لكن OrderStatus.fromApiValue يُرمي ArgumentError مُصمماً
      // (ليس RangeError الذي يرميه values[] بلا فحص).
      expect(
        () => OrderStatus.fromApiValue(99),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('لا يقبل رقماً كنص من غير المعروف', () {
      expect(
        () => OrderStatus.fromApiValue('999'),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('OrderStatus round-trip', () {
    test('toApiValue يُعيد النصوص المعتمدة، وfromApiValue يستعيدها', () {
      for (final status in OrderStatus.values) {
        expect(OrderStatus.fromApiValue(status.toApiValue()), status);
      }
    });
  });
}
