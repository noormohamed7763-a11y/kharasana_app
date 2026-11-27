import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/network/dio_client.dart';
import 'package:kharasana_app/core/storage/secure_storage_service.dart';

class _NoopStorage implements SecureStorageService {
  @override
  Future<String?> readToken() async => 'test-token';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FlakyAdapter implements HttpClientAdapter {
  int attempts = 0;
  final int failCount;

  _FlakyAdapter(this.failCount);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    attempts++;
    if (attempts <= failCount) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionTimeout,
        message: '2G timeout',
      );
    }
    return ResponseBody.fromString(
      '{"success":true,"data":[]}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test(
      'DioClient retries safe GET requests with exponential backoff on 2G/3G timeouts',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test.local/api/v1'));
    final adapter = _FlakyAdapter(2); // يفشل مرتين ثم ينجح في الثالثة
    dio.httpClientAdapter = adapter;

    final client = DioClient(
      _NoopStorage(),
      dio: dio,
      retryBaseDelay: const Duration(milliseconds: 1),
    );

    final resp = await client.dio.get('/Orders');
    expect(resp.statusCode, 200);
    expect(adapter.attempts, 3);
  });

  test(
      'DioClient does NOT blindly retry non-idempotent POST requests on timeout',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test.local/api/v1'));
    final adapter = _FlakyAdapter(2);
    dio.httpClientAdapter = adapter;

    final client = DioClient(
      _NoopStorage(),
      dio: dio,
      retryBaseDelay: const Duration(milliseconds: 1),
    );

    await expectLater(
      () => client.dio.post('/Orders', data: {'quantity': 10}),
      throwsA(isA<DioException>()),
    );
    expect(adapter.attempts, 1);
  });
}
