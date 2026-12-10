import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:mobile/services/api/api_service.dart';

/// Answers every request with one canned JSON response and records the last
/// request, so a test can assert on method, path and body.
///
/// Repository tests use this instead of a mocking library: the real
/// [ApiService], data source and DTO decoding all run.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter({this.statusCode = 200, this.body});

  final int statusCode;
  final Object? body;

  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// An [ApiService] whose every request goes to [adapter].
ApiService fakeApiService(HttpClientAdapter adapter) => ApiService(
  Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = adapter,
);
