import 'dart:io';
import 'dart:typed_data';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/constants/api_constants.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:mobile/services/storage/secure_storage_service.dart';

import '../../../../helpers/fake_http.dart';

/// Password reset, email verification and password change, through the real
/// data source with HTTP faked.
///
/// The part worth pinning is anti-enumeration: the reset and resend requests
/// must answer the same whether or not an account exists, so only failures
/// that say nothing about the address may reach the user.

class _UnreachableAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => throw DioException.connectionError(
    requestOptions: options,
    reason: 'host unreachable',
  );

  @override
  void close({bool force = false}) {}
}

class _FakeSecureStorage extends SecureStorageService {
  final tokens = <String>[];

  @override
  Future<void> setSessionToken(String token) async => tokens.add(token);
}

void main() {
  late Directory dir;
  late _FakeSecureStorage storage;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('auth_flows_');
    storage = _FakeSecureStorage();
  });

  tearDown(() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  AuthRepositoryImpl repositoryWith(HttpClientAdapter adapter) =>
      AuthRepositoryImpl(
        AuthRemoteDataSource(Dio()..httpClientAdapter = adapter),
        storage,
        PersistCookieJar(storage: FileStorage('${dir.path}/.cookies/')),
      );

  group('sign-up on a server that requires verification', () {
    test('returns no session instead of failing to parse', () async {
      final repo = repositoryWith(
        FakeHttpAdapter(
          body: {
            'token': null,
            'user': {'id': 'u1', 'name': 'Ann', 'email': 'ann@test.dev'},
          },
        ),
      );

      final session = await repo.signUp(
        email: 'ann@test.dev',
        password: 'password1',
        name: 'Ann',
      );

      expect(session, isNull);
      expect(storage.tokens, isEmpty);
    });
  });

  group('requestPasswordReset', () {
    test('posts the address', () async {
      final adapter = FakeHttpAdapter(body: {'status': true});
      await repositoryWith(adapter).requestPasswordReset(email: 'a@test.dev');

      expect(
        adapter.lastRequest?.uri.toString(),
        ApiConstants.requestPasswordReset,
      );
      expect(adapter.lastRequest?.data, containsPair('email', 'a@test.dev'));
    });

    for (final status in [400, 404, 500]) {
      test('a $status says nothing about the account', () async {
        final repo = repositoryWith(FakeHttpAdapter(statusCode: status));
        await expectLater(
          repo.requestPasswordReset(email: 'a@test.dev'),
          completes,
        );
      });
    }

    test('a rate limit reaches the user', () {
      final repo = repositoryWith(FakeHttpAdapter(statusCode: 429));
      expect(
        repo.requestPasswordReset(email: 'a@test.dev'),
        throwsA(isA<RateLimitedFailure>()),
      );
    });

    test('no connection reaches the user', () {
      final repo = repositoryWith(_UnreachableAdapter());
      expect(
        repo.requestPasswordReset(email: 'a@test.dev'),
        throwsA(isA<NetworkFailure>()),
      );
    });
  });

  group('resendVerificationEmail', () {
    test('a 400 says nothing about the account', () async {
      final repo = repositoryWith(FakeHttpAdapter(statusCode: 400));
      await expectLater(
        repo.resendVerificationEmail(email: 'a@test.dev'),
        completes,
      );
    });

    test('a server error reaches the user: the email cannot be sent', () {
      final repo = repositoryWith(FakeHttpAdapter(statusCode: 500));
      expect(
        repo.resendVerificationEmail(email: 'a@test.dev'),
        throwsA(isA<ServerFailure>()),
      );
    });
  });

  group('links', () {
    test('resetPassword sends the token and the new password', () async {
      final adapter = FakeHttpAdapter(body: {'status': true});
      await repositoryWith(
        adapter,
      ).resetPassword(token: 'tok', newPassword: 'password1');

      expect(adapter.lastRequest?.method, 'POST');
      expect(adapter.lastRequest?.data, {
        'token': 'tok',
        'newPassword': 'password1',
      });
    });

    test('a refused reset token is a typed 4xx failure', () {
      final repo = repositoryWith(
        FakeHttpAdapter(statusCode: 400, body: {'code': 'INVALID_TOKEN'}),
      );
      expect(
        repo.resetPassword(token: 'tok', newPassword: 'password1'),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('verifyEmail sends the token as a query parameter', () async {
      final adapter = FakeHttpAdapter(body: {'status': true});
      await repositoryWith(adapter).verifyEmail(token: 'tok');

      expect(adapter.lastRequest?.method, 'GET');
      expect(adapter.lastRequest?.uri.queryParameters, {'token': 'tok'});
    });
  });

  group('changePassword', () {
    test('stores the rotated session token', () async {
      final repo = repositoryWith(
        FakeHttpAdapter(
          body: {
            'token': 'NEW',
            'user': {'id': 'u1'},
          },
        ),
      );

      await repo.changePassword(
        currentPassword: 'old-password',
        newPassword: 'new-password',
      );

      expect(storage.tokens, ['NEW']);
    });

    test('a wrong current password keeps its code for the message', () {
      final repo = repositoryWith(
        FakeHttpAdapter(statusCode: 400, body: {'code': 'INVALID_PASSWORD'}),
      );
      expect(
        repo.changePassword(
          currentPassword: 'wrong-password',
          newPassword: 'new-password',
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.code,
            'code',
            'INVALID_PASSWORD',
          ),
        ),
      );
    });
  });
}
