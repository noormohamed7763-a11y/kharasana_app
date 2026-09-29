import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/network/api_response.dart';

void main() {
  group('ApiResponse.fromJson', () {
    test('يرجع البيانات ونجاحاً عندما يرسلها الخادم', () {
      final response = ApiResponse.fromJson(
        {
          'success': true,
          'message': 'تم جلب البيانات',
          'data': {'id': 1, 'name': 'اختبار'},
        },
        (json) => json,
      );

      expect(response.success, isTrue);
      expect(response.message, 'تم جلب البيانات');
      expect(response.data, {'id': 1, 'name': 'اختبار'});
    });

    test('success=false يحتفظ برسالة الخادر وdata null عند غيابها', () {
      final response = ApiResponse.fromJson(
        {
          'success': false,
          'message': 'الكمية المطلوبة غير صحيقة',
          'data': null,
        },
        (json) => json,
      );

      expect(response.success, isFalse);
      expect(response.message, 'الكمية المطلوبة غير صحيقة');
      expect(response.data, isNull);
    });

    test('مفتاح success المفقود يُفترض false', () {
      final response = ApiResponse.fromJson(
        {'message': 'معلومة فقط'},
        (json) => json,
      );

      expect(response.success, isFalse);
      expect(response.data, isNull);
    });

    test('مفتاح message المفقود يُفترض سلسلة فارغة', () {
      final response = ApiResponse.fromJson(
        {
          'success': true,
          'data': null,
        },
        (json) => json,
      );

      expect(response.message, isEmpty);
      expect(response.success, isTrue);
    });

    test('data الموجود يُمرّر إلى fromJsonT كما هو', () {
      final response = ApiResponse.fromJson(
        {
          'success': true,
          'message': '',
          'data': [1, 2, 3],
        },
        (json) => (json as List).map((e) => e as int).toList(),
      );

      expect(response.data, [1, 2, 3]);
    });
  });

  group('PagedResult.fromJson', () {
    test('يحلّل صفحة ببيانات كاملة ويحسب hasNextPage', () {
      final result = PagedResult.fromJson(
        {
          'items': [
            {'orderId': 1},
            {'orderId': 2},
          ],
          'pageNumber': 1,
          'pageSize': 20,
          'totalCount': 100,
          'totalPages': 5,
        },
        (json) => json,
      );

      expect(result.items, hasLength(2));
      expect(result.pageNumber, 1);
      expect(result.pageSize, 20);
      expect(result.totalCount, 100);
      expect(result.totalPages, 5);
      expect(result.hasNextPage, isTrue);
    });

    test('الصفحة الأخيرة لا ترسل بعدها', () {
      final result = PagedResult.fromJson(
        {
          'items': [],
          'pageNumber': 5,
          'pageSize': 20,
          'totalCount': 100,
          'totalPages': 5,
        },
        (json) => json,
      );

      expect(result.hasNextPage, isFalse);
      expect(result.isEmpty, isTrue);
    });

    test('حقول ترقيم الصفحات المفقودة تأخذ القيم الافتراضية', () {
      final result = PagedResult.fromJson(
        {
          'items': [
            {'orderId': 1}
          ]
        },
        (json) => json,
      );

      expect(result.pageNumber, 1);
      expect(result.pageSize, 20);
      expect(result.totalCount, 0);
      expect(result.totalPages, 1);
      expect(result.hasNextPage, isFalse);
    });

    test('items المفقودة يُفترض قائمة فارغة', () {
      final result = PagedResult.fromJson(
        {
          'pageNumber': 1,
          'pageSize': 20,
          'totalCount': 0,
          'totalPages': 1,
        },
        (json) => json,
      );

      expect(result.items, isEmpty);
    });
  });
}
