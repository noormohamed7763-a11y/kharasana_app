import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

class AppLogger {
  AppLogger._();

  static const _sensitiveKeys = {
    'password',
    'confirmpassword',
    'token',
    'refreshtoken',
    'accesstoken',
    'authorization',
    'phone',
    'phonenumber',
    'clientphone',
    'driverphone',
    'supervisorphone',
    'amount',
    'creditcard',
    'cvv',
    'idempotencykey',
    'idempotency-key',
  };

  static void info(String tag, String message) {
    if (!kReleaseMode) {
      developer.log(message, name: 'ℹ️ $tag');
    }
  }

  static void warning(String tag, String message) {
    if (!kReleaseMode) {
      developer.log(message, name: '⚠️ $tag');
    }
  }

  static void error(
    String tag,
    Object error, [
    StackTrace? stackTrace,
    String? context,
  ]) {
    // في Release، يُسجل سياق موجز فقط بدون تسريب بيانات حساسة
    developer.log(
      context ?? 'حدث خطأ',
      name: '🔴 $tag',
      error: kReleaseMode ? error.runtimeType.toString() : error,
      stackTrace: kReleaseMode ? null : stackTrace,
      level: 1000,
    );
  }

  static void apiRequest(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? headers,
  }) {
    if (!kReleaseMode) {
      final sanitizedPath = _sanitizeUrl(path);
      final sanitizedData = _redact(data);
      developer.log(
        '$method $sanitizedPath\nBody: $sanitizedData',
        name: '🌐 API →',
      );
    }
  }

  static void apiResponse(String method, String path, int? statusCode) {
    if (!kReleaseMode) {
      final sanitizedPath = _sanitizeUrl(path);
      developer.log('$method $sanitizedPath → [$statusCode]', name: '🌐 API ←');
    }
  }

  static void apiError(
    String method,
    String path,
    int? statusCode,
    dynamic responseBody,
  ) {
    if (!kReleaseMode) {
      final sanitizedPath = _sanitizeUrl(path);
      developer.log(
        '$method $sanitizedPath → [$statusCode]\nResponse: ${_redact(responseBody)}',
        name: '🔴 API ✗',
      );
    }
  }

  static String _sanitizeUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasQuery) return url;
    final sanitizedParams = Map<String, String>.from(uri.queryParameters);
    for (final key in sanitizedParams.keys.toList()) {
      if (_sensitiveKeys.contains(key.toLowerCase())) {
        sanitizedParams[key] = '***';
      }
    }
    return uri.replace(queryParameters: sanitizedParams).toString();
  }

  static dynamic _redact(dynamic data) {
    if (data == null) return null;
    if (data is Map) {
      final copy = <String, dynamic>{};
      data.forEach((key, value) {
        final keyStr = key.toString().toLowerCase();
        if (_sensitiveKeys.contains(keyStr)) {
          copy[key.toString()] = '***';
        } else {
          copy[key.toString()] = _redact(value);
        }
      });
      return copy;
    }
    if (data is List) {
      return data.map(_redact).toList();
    }
    if (data is String) {
      if (data.toLowerCase().startsWith('bearer ')) {
        return 'Bearer ***';
      }
      return data;
    }
    return data;
  }
}
