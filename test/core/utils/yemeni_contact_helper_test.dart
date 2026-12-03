import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/utils/yemeni_contact_helper.dart';

void main() {
  group('YemeniContactHelper.normalizeForWhatsApp', () {
    test('normalizes 9-digit local Yemeni mobile numbers', () {
      expect(
        YemeniContactHelper.normalizeForWhatsApp('777123456'),
        '967777123456',
      );
    });

    test('normalizes 10-digit leading-zero local Yemeni numbers', () {
      expect(
        YemeniContactHelper.normalizeForWhatsApp('0777 123 456'),
        '967777123456',
      );
    });

    test('normalizes +967 077... and 00967... formats', () {
      expect(
        YemeniContactHelper.normalizeForWhatsApp('+967 0777 123 456'),
        '967777123456',
      );
      expect(
        YemeniContactHelper.normalizeForWhatsApp('00967777123456'),
        '967777123456',
      );
    });

    test('converts Arabic-Indic digits to Latin digits', () {
      expect(
        YemeniContactHelper.normalizeForWhatsApp('٧٧٧١٢٣٤٥٦'),
        '967777123456',
      );
    });

    test('builds valid wa.me URI with optional Arabic greeting', () {
      final uri = YemeniContactHelper.buildWhatsAppUri(
        '777123456',
        message: 'السلام عليكم مصنع صنعاء',
      );
      expect(uri, isNotNull);
      expect(uri!.host, 'wa.me');
      expect(uri.path, '/967777123456');
      expect(uri.queryParameters['text'], 'السلام عليكم مصنع صنعاء');
    });
  });
}
