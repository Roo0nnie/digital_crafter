import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/services/api/api_service.dart';

/// Answers every request with one canned response and records the request.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({this.statusCode = 200, this.body});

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

/// Fails every request before it reaches a server.
class _UnreachableAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException.connectionError(
      requestOptions: options,
      reason: 'host unreachable',
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiService serviceWith(HttpClientAdapter adapter) => ApiService(
  Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = adapter,
);

void main() {
  test('decodes a successful response', () async {
    final api = serviceWith(_FakeAdapter(body: {'id': 1}));
    final id = await api.get('/x', decode: (json) => Json.object(json)['id']);
    expect(id, 1);
  });

  test('sends the body it was given', () async {
    final adapter = _FakeAdapter(body: {'ok': true});
    await serviceWith(adapter).post('/x', body: {'title': 'a'}, decode: (_) {});
    expect(adapter.lastRequest?.method, 'POST');
    expect(adapter.lastRequest?.data, {'title': 'a'});
  });

  test('an HTTP error arrives as a typed failure', () async {
    final api = serviceWith(
      _FakeAdapter(
        statusCode: 404,
        body: {
          'success': false,
          'error': {'code': 'NotFoundException', 'message': 'nope'},
        },
      ),
    );
    await expectLater(
      api.get('/x', decode: (_) {}),
      throwsA(
        isA<NotFoundFailure>().having(
          (f) => f.code,
          'code',
          'NotFoundException',
        ),
      ),
    );
  });

  test('an unreachable host arrives as NetworkFailure', () async {
    final api = serviceWith(_UnreachableAdapter());
    await expectLater(
      api.get('/x', decode: (_) {}),
      throwsA(isA<NetworkFailure>()),
    );
  });

  test('a body of the wrong shape arrives as ParseFailure', () async {
    final api = serviceWith(_FakeAdapter(body: {'not': 'a list'}));
    await expectLater(
      api.get('/x', decode: (json) => Json.list(json, (o) => o)),
      throwsA(isA<ParseFailure>()),
    );
  });

  test('delete ignores the body', () async {
    final adapter = _FakeAdapter(body: {'success': true, 'id': 3});
    await serviceWith(adapter).delete('/x/3');
    expect(adapter.lastRequest?.method, 'DELETE');
  });
}
