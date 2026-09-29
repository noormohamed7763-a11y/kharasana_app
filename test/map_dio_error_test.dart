import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/errors/failure.dart';
import 'package:kharasana_app/core/network/dio_client.dart';

/// يبني [DioException] كما يفعله `apiFailure` في الإنتاج: response
/// مع statusCode و data خطأ، وtype = badResponse.
DioException _badResponse(int statusCode, Map<String, dynamic> data) {
  final opts = RequestOptions(path: '/api/test');
  return DioException(
    requestOptions: opts,
    response: Response(
      requestOptions: opts,
      data: data,
      statusCode: statusCode,
    ),
    type: DioExceptionType.badResponse,
  );
}

void main() {
  group('mapDioError — رموز الحالة HTTP', () {
    test('400 مع رسالة يُعيدها كـ ValidationFailure', () {
      final failure = mapDioError(
        _badResponse(400, {'message': 'الكمية المطلوبة غير صحيحة'}),
      );

      expect(failure, isA<ValidationFailure>());
      expect(failure.messageAr, 'الكمية المطلوبة غير صحيحة');
    });

    test('400 مع أخطاء حقول تُدمجها', () {
      final failure = mapDioError(
        _badResponse(400, {
          'errors': {
            'quantity': ['مطلوب'],
            'factoryId': ['الصنع غير موجود'],
          },
        }),
      ) as ValidationFailure;

      expect(failure, isA<ValidationFailure>());
      expect(failure.fieldErrors, isNotNull);
      expect(failure.fieldErrors!['quantity'], ['مطلوب']);
    });

    test('400 بدون بيانات يُعيد رسالة افتراضية', () {
      final opts = RequestOptions(path: '/api/test');
      final failure = mapDioError(
        DioException(
          requestOptions: opts,
          response: Response(requestOptions: opts, statusCode: 400, data: null),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(failure, isA<ValidationFailure>());
      expect(failure.messageAr, 'البيانات المدخلة غير صحيحة.');
    });

    test('401 يُعيد UnauthorizedFailure', () {
      final failure =
          mapDioError(_badResponse(401, {'message': 'انتهت الصلاحية'}));

      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.messageAr, const UnauthorizedFailure().messageAr);
    });

    test('403 يُعيد ForbiddenFailure', () {
      final failure = mapDioError(_badResponse(403, {'message': 'غير مسموح'}));

      expect(failure, isA<ForbiddenFailure>());
      expect(failure.messageAr, const ForbiddenFailure().messageAr);
    });

    test('404 يُعيد NotFoundFailure', () {
      final failure = mapDioError(_badResponse(404, {'message': 'غير موجود'}));

      expect(failure, isA<NotFoundFailure>());
      expect(failure.messageAr, const NotFoundFailure().messageAr);
    });

    test('409 يحفظ رسالة الخادم بدلاً التلقائية', () {
      // مرة كانت 409 تُعالج كخطأ عام لا تحفظ فيها رسالة الخادم.
      // الآن تُحفظ رسالة الخادم الفعلية (مثل «البريد مسجل») لعرضها للمستخدم.
      final failure = mapDioError(
        _badResponse(409, {'message': 'البريد الإلكتروني مسجل بالفعل.'}),
      );

      expect(failure, isA<ValidationFailure>());
      expect(failure.messageAr, 'البريد الإلكتروني مسجل بالفعل.');
    });

    test('409 بدون رسالة يُعيد الرسالة الاحتياطية', () {
      final opts = RequestOptions(path: '/api/test');
      final failure = mapDioError(
        DioException(
          requestOptions: opts,
          response: Response(requestOptions: opts, statusCode: 409, data: null),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(failure, isA<ValidationFailure>());
      expect(failure.messageAr, 'البريد الإلكتروني أو رقم الهاتف مسجل بالفعل.');
    });

    test('500 يُعيد ServerFailure', () {
      final failure = mapDioError(_badResponse(500, {}));

      expect(failure, isA<ServerFailure>());
      expect(failure.messageAr, const ServerFailure().messageAr);
    });
  });

  group('mapDioError — أنواع الاتصال', () {
    test('connectionTimeout يُعيد TimeoutFailure', () {
      final failure = mapDioError(
        DioException(
          requestOptions: RequestOptions(path: '/api/test'),
          type: DioExceptionType.connectionTimeout,
        ),
      );

      expect(failure, isA<TimeoutFailure>());
      expect(failure.messageAr, const TimeoutFailure().messageAr);
    });

    test('receiveTimeout يُعيد TimeoutFailure', () {
      final failure = mapDioError(
        DioException(
          requestOptions: RequestOptions(path: '/api/test'),
          type: DioExceptionType.receiveTimeout,
        ),
      );

      expect(failure, isA<TimeoutFailure>());
    });

    test('sendTimeout يُعيد TimeoutFailure', () {
      final failure = mapDioError(
        DioException(
          requestOptions: RequestOptions(path: '/api/test'),
          type: DioExceptionType.sendTimeout,
        ),
      );

      expect(failure, isA<TimeoutFailure>());
    });

    test('connectionError يُعيد NetworkFailure', () {
      final failure = mapDioError(
        DioException(
          requestOptions: RequestOptions(path: '/api/test'),
          type: DioExceptionType.connectionError,
        ),
      );

      expect(failure, isA<NetworkFailure>());
      expect(failure.messageAr, const NetworkFailure().messageAr);
    });

    test('unknown type يُعيد UnknownFailure', () {
      final failure = mapDioError(
        DioException(
          requestOptions: RequestOptions(path: '/api/test'),
          type: DioExceptionType.unknown,
        ),
      );

      expect(failure, isA<UnknownFailure>());
    });
  });
}
