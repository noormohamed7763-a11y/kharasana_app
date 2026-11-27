import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/utils/arabic_search.dart';

void main() {
  group('Arabic Search Normalization', () {
    test('normalizes hamza, ta marbuta, and alef maqsura for Yemeni names', () {
      expect(arabicContains('مصنع الأمان للخرسانة الجاهزة', 'الامان'), isTrue);
      expect(arabicContains('مصنع الأمان للخرسانة الجاهزة', 'خرسانه'), isTrue);
      expect(arabicContains('صنعاء - شارع الخمسين', 'صنعاء'), isTrue);
      expect(arabicContains('مصنع الهُدى', 'الهدي'), isTrue);
      expect(arabicContains('مصنع البركة', 'صنعاء'), isFalse);
    });

    test('empty query always matches', () {
      expect(arabicContains('أي مصنع', ''), isTrue);
      expect(arabicContains(null, '   '), isTrue);
    });
  });
}
