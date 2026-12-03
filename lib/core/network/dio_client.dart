import 'dart:async';

import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../constants/app_constants.dart';
import '../errors/failure.dart';
import '../storage/secure_storage_service.dart';
import '../utils/app_logger.dart';

class DioClient {
  DioClient(
    this._secureStorage, {
    this.onSessionExpired,
    Dio? dio,
    Dio? refreshDio,
    Duration? retryBaseDelay,
  }) : _retryBaseDelay = retryBaseDelay ?? const Duration(milliseconds: 500) {
    _dio = dio ??
        Dio(
          BaseOptions(
            baseUrl: AppConstants.apiBaseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 20),
            headers: {
              'Content-Type': 'application/json',
              'Accept-Encoding': 'gzip',
            },
          ),
        );

    _refreshDio = refreshDio;

    _dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onRequest: (options, handler) async {
          // Add token if not already present
          if (!options.headers.containsKey('Authorization')) {
            final token = await _secureStorage.readToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }

          // Add Idempotency-Key header if present in extras
          final idempotencyKey = options.extra['idempotencyKey'] ??
              options.headers['Idempotency-Key'];
          if (idempotencyKey != null && idempotencyKey.toString().isNotEmpty) {
            options.headers['Idempotency-Key'] = idempotencyKey.toString();
          }

          AppLogger.apiRequest(
            options.method,
            options.path,
            data: options.data,
            headers: options.headers,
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
          final isAlreadyRetried =
              error.requestOptions.extra['isRetry'] == true;

          // Determine if the request is to an auth endpoint
          final isAuthEndpoint = path.contains(ApiEndpoints.login) ||
              path.contains(ApiEndpoints.register) ||
              path.contains(ApiEndpoints.refreshToken) ||
              path.contains(ApiEndpoints.revokeToken);

          if (statusCode == 401 && !isAuthEndpoint && !isAlreadyRetried) {
            final newToken = await _tryRefreshToken();
            if (newToken != null && newToken.isNotEmpty) {
              // Prepare retry options preserving idempotency key and other extras
              final retryOptions = error.requestOptions.copyWith();
              if (error.requestOptions.extra.containsKey('idempotencyKey')) {
                retryOptions.extra['idempotencyKey'] =
                    error.requestOptions.extra['idempotencyKey'];
              }
              retryOptions.headers['Authorization'] = 'Bearer $newToken';
              retryOptions.extra['isRetry'] = true;

              try {
                final response = await _dio.fetch(retryOptions);
                return handler.resolve(response);
              } on DioException catch (retryError) {
                return handler.next(retryError);
              } catch (e) {
                return handler.next(error);
              }
            }
          }

          // إعادة محاولة تلقائية بتأخير تصاعدي (Exponential Backoff) لطلبات GET الآمنة
          // عند انقطاع الشبكة العابر أو انتهاء المهلة على شبكات 2G/3G في اليمن
          final isSafeGet = error.requestOptions.method.toUpperCase() == 'GET';
          final isTransientNetwork =
              error.type == DioExceptionType.connectionTimeout ||
                  error.type == DioExceptionType.receiveTimeout ||
                  error.type == DioExceptionType.connectionError;
          final currentAttempt =
              (error.requestOptions.extra['retryAttempt'] as int?) ?? 0;

          if (isSafeGet && isTransientNetwork && currentAttempt < 2) {
            final nextAttempt = currentAttempt + 1;
            final delay = _retryBaseDelay * (1 << currentAttempt);
            await Future<void>.delayed(delay);

            final retryOptions = error.requestOptions.copyWith();
            retryOptions.extra['retryAttempt'] = nextAttempt;
            try {
              final response = await _dio.fetch(retryOptions);
              return handler.resolve(response);
            } on DioException catch (retryError) {
              return handler.next(retryError);
            }
          }

          handler.next(error);
        },
      ),
    );
  }

  late final Dio _dio;
  Dio? _refreshDio;
  final SecureStorageService _secureStorage;
  final FutureOr<void> Function()? onSessionExpired;
  final Duration _retryBaseDelay;

  Dio get dio => _dio;

  // Single‑Flight future for token refresh
  Future<String?>? _activeRefreshFuture;

  /// Refresh token with single‑flight semantics
  Future<String?> _tryRefreshToken() {
    // If a refresh is already in progress, return its future (single‑flight).
    if (_activeRefreshFuture != null) {
      return _activeRefreshFuture!;
    }

    // Start the refresh operation and store the future.
    _activeRefreshFuture = _performRefreshToken();
    // Reset the shared future when the operation finishes (success or failure).
    _activeRefreshFuture!.whenComplete(() => _activeRefreshFuture = null);
    return _activeRefreshFuture!;
  }

  Future<String?> _performRefreshToken() async {
    final refreshToken = await _secureStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await _handleSessionExpired();
      return null;
    }
    try {
      final client = _refreshDio ??
          Dio(
            BaseOptions(
              baseUrl: AppConstants.apiBaseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
              headers: {'Content-Type': 'application/json'},
            ),
          );

      final response = await client.post(
        ApiEndpoints.refreshToken,
        data: {'refreshToken': refreshToken},
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>?;
        if (data != null) {
          final newToken = data['token'] as String?;
          final newRefreshToken = data['refreshToken'] as String?;
          if (newToken != null && newToken.isNotEmpty) {
            await _secureStorage.saveTokens(
              token: newToken,
              refreshToken: newRefreshToken,
            );
            AppLogger.info('DioClient', 'تم تجديد توكن الجلسة تلقائياً بنجاح');
            return newToken;
          }
        }
      }
      // Unexpected response – treat as session expiration
      await _handleSessionExpired();
      return null;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      AppLogger.warning(
          'DioClient', 'فشل تجديد توكن الجلسة تلقائياً (status=$status): $e');
      // لا تُسقِط جلسة المستخدم عند انقطاع الإنترنت المؤقت في اليمن؛
      // تُنهى الجلسة فقط إذا رفض الخادم رمز التجديد صراحةً (400/401/403).
      if (status == 400 || status == 401 || status == 403) {
        await _handleSessionExpired();
      }
      return null;
    } catch (e) {
      AppLogger.warning(
          'DioClient', 'فشل غير متوقع أثناء تجديد توكن الجلسة: $e');
      return null;
    }
  }

  Future<void> _handleSessionExpired() async {
    if (onSessionExpired != null) {
      try {
        // دع SessionCoordinator يقرأ userId أولاً لمسح كاش Hive ثم يمسح الجلسة
        await onSessionExpired!();
      } catch (e, st) {
        AppLogger.error(
          'DioClient',
          e,
          st,
          'خطأ أثناء إشعار انتهاء الجلسة',
        );
      }
    }
    // ضمان مسح الجلسة الآمنة في جميع الأحوال (idempotent)
    await _secureStorage.clearSession();
  }
}

/// Map DioException to typed Failures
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
      final data = e.response?.data;
      final dataMap = data is Map<String, dynamic> ? data : null;
      switch (status) {
        case 400:
          if (dataMap != null) {
            final String? errorCode = dataMap['errorCode']?.toString();
            final message = _extractMessage(dataMap);
            final fieldErrors = _extractFieldErrors(dataMap);
            if (fieldErrors != null && fieldErrors.isNotEmpty) {
              final errorsList = fieldErrors.values.expand((e) => e).join('\n');
              return ValidationFailure(errorsList,
                  fieldErrors: fieldErrors, errorCode: errorCode);
            }
            if (message != null && message.isNotEmpty) {
              return ValidationFailure(message, errorCode: errorCode);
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
          final String? errorCode = dataMap?['errorCode']?.toString();
          if (dataMap != null) {
            final message = _extractMessage(dataMap);
            if (message != null && message.isNotEmpty) {
              return ValidationFailure(message, errorCode: errorCode);
            }
          }
          return ValidationFailure(
              'البريد الإلكتروني أو رقم الهاتف مسجل بالفعل.',
              errorCode: errorCode);
        case 500:
        default:
          final String? errorCode = dataMap?['errorCode']?.toString();
          final bool isRetryable = dataMap?['isRetryable'] == true;
          final message = _extractMessage(dataMap);
          return ServerFailure(
            errorCode: errorCode ?? 'SERVER_ERROR',
            isRetryable: isRetryable,
            message: message,
          );
      }
    case DioExceptionType.cancel:
      return const UnknownFailure();
    default:
      return const UnknownFailure();
  }
}

String? _extractMessage(dynamic data) {
  if (data is Map<String, dynamic>) {
    return data['message']?.toString() ?? data['title']?.toString();
  }
  return null;
}

Map<String, List<String>>? _extractFieldErrors(dynamic data) {
  if (data is Map<String, dynamic> && data['errors'] is Map) {
    final raw = data['errors'] as Map;
    return raw.map((key, value) => MapEntry(
        key.toString(), (value as List).map((e) => e.toString()).toList()));
  }
  return null;
}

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
