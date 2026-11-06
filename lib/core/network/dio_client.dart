import 'dart:async';

import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../constants/app_constants.dart';
import '../errors/failure.dart';
import '../storage/secure_storage_service.dart';
import '../utils/app_logger.dart';

class DioClient {
  DioClient(this._secureStorage) {
    // ============================================================
    // ✅ استخدام الرابط المتغير (getter) بدلاً من الثابت
    // ============================================================
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.apiBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onRequest: (options, handler) async {
          // ✅ إضافة التوكن (إن وجد)
          final token = await _secureStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          // ✅ إضافة مفتاح Idempotency (إن وجد في إعدادات الطلب)
          final idempotencyKey = options.extra['idempotencyKey'];
          if (idempotencyKey != null) {
            options.headers['Idempotency-Key'] = idempotencyKey;
          }

          AppLogger.apiRequest(
            options.method,
            options.path,
            data: options.data,
          );
          handler.next(options);
        },
        onResponse: (response, handler) {
          AppLogger.apiResponse(
            response.requestOptions.method,
            response.requestOptions.path,
            response.statusCode,
          );
          handler.next(response);
        },
        onError: (error, handler) async {
          AppLogger.apiError(
            error.requestOptions.method,
            error.requestOptions.path,
            error.response?.statusCode,
            error.response?.data,
          );

          final statusCode = error.response?.statusCode;
          final path = error.requestOptions.path;

          // ✅ تجديد التوكن تلقائياً عند انتهاء صلاحية الجلسة (401)
          if (statusCode == 401 &&
              !path.contains('/Auth/login') &&
              !path.contains('/Auth/register') &&
              !path.contains('/Auth/refresh-token')) {
            final newToken = await _tryRefreshToken();
            if (newToken != null) {
              // إعادة الطلب الأصلي بالتوكن الجديد
              error.requestOptions.headers['Authorization'] =
                  'Bearer $newToken';
              try {
                final response = await _dio.fetch(error.requestOptions);
                return handler.resolve(response);
              } catch (e) {
                // إذا فشلت إعادة الطلب، نستمر في معالجة الخطأ القياسية
              }
            }
          }

          handler.next(error);
        },
      ),
    );
  }

  late final Dio _dio;
  final SecureStorageService _secureStorage;

  Dio get dio => _dio;

  /// تجديد التوكن تلقائياً باستخدام Refresh Token المخزّن محلياً
  Future<String?> _tryRefreshToken() async {
    final refreshToken = await _secureStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return null;
    }

    try {
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: AppConstants.apiBaseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          headers: {'Content-Type': 'application/json'},
        ),
      );

      final response = await refreshDio.post(
        ApiEndpoints.refreshToken,
        data: {'refreshToken': refreshToken},
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>?;
        if (data != null) {
          final newToken = data['token'] as String?;
          final newRefreshToken = data['refreshToken'] as String?;

          if (newToken != null && newToken.isNotEmpty) {
            await _secureStorage.saveToken(newToken);
            if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
              await _secureStorage.saveRefreshToken(newRefreshToken);
            }
            AppLogger.info('DioClient', 'تم تجديد توكن الجلسة تلقائياً بنجاح');
            return newToken;
          }
        }
      }
    } catch (e) {
      AppLogger.warning('DioClient', 'فشل تجديد توكن الجلسة تلقائياً: $e');
      await _secureStorage.clearSession();
    }

    return null;
  }
}

/// ✅ دالة محسّنة لمعالجة أخطاء Dio
Failure mapDioError(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return const TimeoutFailure();
    case DioExceptionType.connectionError:
      return const NetworkFailure();
    case DioExceptionType.badResponse:
      final status = e.response?.statusCode;
      final data = e.response?.data as Map<String, dynamic>?;

      switch (status) {
        case 400:
          // ✅ معالجة أخطاء التحقق (Validation)
          if (data != null) {
            final message = _extractMessage(data);
            final fieldErrors = _extractFieldErrors(data);
            if (fieldErrors != null && fieldErrors.isNotEmpty) {
              // عرض أخطاء الحقول بشكل مفصل
              final errorsList = fieldErrors.values.expand((e) => e).join('\n');
              return ValidationFailure(errorsList, fieldErrors: fieldErrors);
            }
            if (message != null) {
              return ValidationFailure(message);
            }
          }
          return const ValidationFailure('البيانات المدخلة غير صحيحة.');

        case 401:
          return const UnauthorizedFailure();
        case 403:
          return const ForbiddenFailure();
        case 404:
          return const NotFoundFailure();
        case 409:
          if (data != null) {
            final message = _extractMessage(data);
            if (message != null && message.isNotEmpty) {
              return ValidationFailure(message);
            }
          }
          return const ValidationFailure(
            'البريد الإلكتروني أو رقم الهاتف مسجل بالفعل.',
          );
        case 500:
        default:
          return const ServerFailure();
      }

    case DioExceptionType.cancel:
      return const UnknownFailure();
    default:
      return const UnknownFailure();
  }
}

/// ✅ استخراج رسالة الخطأ من الاستجابة
String? _extractMessage(dynamic data) {
  if (data is Map<String, dynamic>) {
    return data['message']?.toString() ?? data['title']?.toString();
  }
  return null;
}

/// ✅ استخراج أخطاء الحقول من الاستجابة
Map<String, List<String>>? _extractFieldErrors(dynamic data) {
  if (data is Map<String, dynamic> && data['errors'] is Map) {
    final raw = data['errors'] as Map;
    return raw.map(
      (key, value) => MapEntry(
        key.toString(),
        (value as List).map((e) => e.toString()).toList(),
      ),
    );
  }
  return null;
}

/// معالجة الأخطاء غير المتوقعة (مثل أخطاء التحويل من JSON)
Failure mapUnexpectedError(Object error, StackTrace stackTrace) {
  AppLogger.error(
    'DataLayer',
    error,
    stackTrace,
    'خطأ غير متوقع في طبقة البيانات',
  );
  if (error is TypeError) {
    return const ParseFailure('خطأ في قراءة البيانات من الخادم.');
  }
  return const UnknownFailure();
}

/// ينفّذ نداءً شبكياً ويحوّل أي خطأ إلى [Failure] يُرمى كما هو.
Future<T> guardFailure<T>(
  Future<T> Function() call, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  try {
    return await call().timeout(timeout);
  } on DioException catch (e) {
    throw mapDioError(e);
  } on TimeoutException {
    throw const TimeoutFailure();
  } on Failure {
    rethrow;
  } catch (e, st) {
    throw mapUnexpectedError(e, st);
  }
}
