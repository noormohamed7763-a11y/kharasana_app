import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/network/dio_client.dart';
import 'package:kharasana_app/core/storage/secure_storage_service.dart';

/// محاكي لمحول شبكة Dio لاختبار حالات 401 والتزامن بدقة
class _MockHttpAdapter implements HttpClientAdapter {
  int refreshCallCount = 0;
  bool shouldRefreshSucceed = true;
  bool shouldRetrySucceed = true;
  int protectedRequestCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;

    if (path.contains('/Auth/refresh-token')) {
      refreshCallCount++;
      // محاكاة تأخير زمني طفيف لفحص التزامن ومشاركة الـ Future
      await Future<void>.delayed(const Duration(milliseconds: 50));

      if (shouldRefreshSucceed) {
        final json = jsonEncode({
          'success': true,
          'message': 'Token refreshed',
          'data': {
            'token': 'new_access_token_123',
            'refreshToken': 'new_refresh_token_456',
          },
        });
        return ResponseBody.fromString(
          json,
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      } else {
        final json = jsonEncode({
          'success': false,
          'message': 'Invalid refresh token',
        });
        return ResponseBody.fromString(
          json,
          401,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
    }

    if (path.contains('/test-protected')) {
      protectedRequestCount++;
      final isRetry = options.extra['isRetry'] == true;
      final authHeader = options.headers['Authorization'] as String?;

      if (isRetry && authHeader == 'Bearer new_access_token_123') {
        if (shouldRetrySucceed) {
          final json = jsonEncode({'success': true, 'data': 'protected_data'});
          return ResponseBody.fromString(
            json,
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        } else {
          // محاكاة فشل الطلب المعاد أيضاً بـ 401 لفحص منع التكرار اللانهائي
          final json = jsonEncode({'message': 'Unauthorized again'});
          return ResponseBody.fromString(
            json,
            401,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
      }

      // أول نداء يحصل دائماً على 401
      final json = jsonEncode({'message': 'Unauthorized'});
      return ResponseBody.fromString(
        json,
        401,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    return ResponseBody.fromString('Not Found', 404);
  }

  @override
  void close({bool force = false}) {}
}

/// ذاكرة وهمية في الذاكرة لفحص التخزين الآمن
class _InMemorySecureStorage extends SecureStorageService {
  final Map<String, String> _map = {};

  _InMemorySecureStorage() : super(const FlutterSecureStorage());

  @override
  Future<String?> readToken() async => _map['kharasana_jwt_token'];

  @override
  Future<String?> readRefreshToken() async => _map['kharasana_refresh_token'];

  @override
  Future<void> saveToken(String token) async =>
      _map['kharasana_jwt_token'] = token;

  @override
  Future<void> saveRefreshToken(String token) async =>
      _map['kharasana_refresh_token'] = token;

  @override
  Future<void> saveTokens({required String token, String? refreshToken}) async {
    _map['kharasana_jwt_token'] = token;
    if (refreshToken != null) {
      _map['kharasana_refresh_token'] = refreshToken;
    }
  }

  @override
  Future<void> clearSession() async {
    _map.clear();
  }

  @override
  Future<bool> hasActiveSession() async =>
      _map.containsKey('kharasana_jwt_token');
}

void main() {
  late _MockHttpAdapter adapter;
  late _InMemorySecureStorage storage;

  setUp(() async {
    adapter = _MockHttpAdapter();
    storage = _InMemorySecureStorage();
    await storage.saveTokens(
      token: 'old_access_token',
      refreshToken: 'valid_refresh_token',
    );
  });

  Dio createTestDio(_MockHttpAdapter adapter) {
    final dio = Dio(
      BaseOptions(
        baseUrl: 'https://test.kharasana.ye/api/v1',
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
      ),
    );
    dio.httpClientAdapter = adapter;
    return dio;
  }

  test('طلب واحد يحصل على 401: يجدد التوكن بنجاح ويعيد الطلب بنجاح', () async {
    final mainDio = createTestDio(adapter);
    final refreshDio = createTestDio(adapter);

    final dioClient = DioClient(
      storage,
      dio: mainDio,
      refreshDio: refreshDio,
    );

    final response = await dioClient.dio.get('/test-protected');

    expect(response.statusCode, 200);
    expect(response.data['data'], 'protected_data');
    expect(adapter.refreshCallCount, 1);
    expect(await storage.readToken(), 'new_access_token_123');
    expect(await storage.readRefreshToken(), 'new_refresh_token_456');
  });

  test(
      '5 طلبات متزامنة تحصل على 401: Single-Flight Refresh واحد فقط ينجح لجميع الطلبات',
      () async {
    final mainDio = createTestDio(adapter);
    final refreshDio = createTestDio(adapter);

    final dioClient = DioClient(
      storage,
      dio: mainDio,
      refreshDio: refreshDio,
    );

    // إرسال 5 طلبات في نفس اللحظة بالتوازي
    final futures = List.generate(
      5,
      (index) => dioClient.dio.get('/test-protected'),
    );

    final responses = await Future.wait(futures);

    // جميع الطلبات الـ 5 يجب أن تنجح
    for (final res in responses) {
      expect(res.statusCode, 200);
      expect(res.data['data'], 'protected_data');
    }

    // الأهم: تم استدعاء refresh-token مرة واحدة فقط بالخادم (Single-Flight)
    expect(adapter.refreshCallCount, 1);
    expect(await storage.readToken(), 'new_access_token_123');
  });

  test('فشل تجديد التوكن: يمسح الجلسة مرة واحدة ويشعر انتهاء الجلسة', () async {
    adapter.shouldRefreshSucceed = false;
    var sessionExpiredCalled = 0;

    final mainDio = createTestDio(adapter);
    final refreshDio = createTestDio(adapter);

    final dioClient = DioClient(
      storage,
      dio: mainDio,
      refreshDio: refreshDio,
      onSessionExpired: () {
        sessionExpiredCalled++;
      },
    );

    // إرسال 3 طلبات متزامنة مع فشل الـ refresh
    final futures = List.generate(
      3,
      (_) => dioClient.dio.get('/test-protected').catchError((e) => Response(
            requestOptions: RequestOptions(path: '/test-protected'),
            statusCode: (e as DioException).response?.statusCode,
          )),
    );

    final responses = await Future.wait(futures);

    for (final res in responses) {
      expect(res.statusCode, 401);
    }

    // التجديد نودي مرة واحدة
    expect(adapter.refreshCallCount, 1);
    // تم إشعار انتهاء الجلسة
    expect(sessionExpiredCalled, 1);
    // تم مسح الجلسة
    expect(await storage.hasActiveSession(), isFalse);
  });

  test(
      'الطلب المعاد يحصل على 401 مجدداً: يمنع التكرار اللانهائي ولا يستدعي refresh ثانٍ',
      () async {
    adapter.shouldRetrySucceed = false; // سيعيد 401 حتى بعد الـ refresh

    final mainDio = createTestDio(adapter);
    final refreshDio = createTestDio(adapter);

    final dioClient = DioClient(
      storage,
      dio: mainDio,
      refreshDio: refreshDio,
    );

    try {
      await dioClient.dio.get('/test-protected');
      fail('يجب أن يرمي DioException');
    } on DioException catch (e) {
      expect(e.response?.statusCode, 401);
    }

    // تأكيد: استدعى refresh مرة واحدة فقط ولم يدخل في حلقة لا نهائية
    expect(adapter.refreshCallCount, 1);
  });
}
