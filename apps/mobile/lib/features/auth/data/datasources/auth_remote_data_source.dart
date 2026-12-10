import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:mobile/core/constants/api_constants.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/core/error/failure_mapper.dart';
import 'package:mobile/features/auth/data/models/session_dto.dart';

/// HTTP calls to the Better Auth endpoints, and nothing else.
///
/// Auth talks to [Dio] directly instead of going through `ApiService`: it
/// needs the status code for its diagnostics, and Better Auth's responses are
/// not oRPC payloads. Failures are still mapped to [AppFailure] here, so no
/// `DioException` leaves this file.
///
/// Better Auth uses cookie-based sessions. The Dio cookie interceptor (in
/// `api_client.dart`) persists `set-cookie` headers on its own; storing and
/// purging credentials is the repository's job, not this class's.
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._dio);

  final Dio _dio;

  /// Logs an auth diagnostic, debug builds only.
  ///
  /// Two problems are closed here. `dart:developer`'s `log()` is not stripped
  /// from release builds, so anything passed to it ships to end-user devices
  /// and can be read with `adb logcat`. And the calls used to interpolate
  /// `response.data`, which for every auth endpoint contains the session token.
  ///
  /// Callers pass status and shape only — never a response body. The
  /// `kDebugMode` guard is a compile-time constant, so the whole call is tree
  /// shaken out of release builds.
  void _logDebug(String message) {
    if (kDebugMode) {
      developer.log(message, name: 'AuthRemoteDataSource');
    }
  }

  /// Sends a request, turning a transport or HTTP failure into an
  /// [AppFailure].
  Future<Response<dynamic>> _send(
    Future<Response<dynamic>> Function() request,
  ) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// Reads a successful auth response as a session, or `null` when the body
  /// is not one.
  SessionDto? _sessionFrom(String operation, Response<dynamic> response) {
    _logDebug(
      '$operation status=${response.statusCode} '
      'type=${response.data.runtimeType}',
    );

    final body = response.data;
    if (response.statusCode != 200 || body is! Map<String, dynamic>) {
      return null;
    }
    try {
      return SessionDto.fromAuthResponse(body);
    } catch (e) {
      // The body is a token carrier, so only the failure's type is reported.
      throw ParseFailure(e.runtimeType);
    }
  }

  /// `POST /sign-in/email`. Returns `{ token, redirect, user }`.
  Future<SessionDto?> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _send(
      () => _dio.post(
        ApiConstants.signIn,
        data: {'email': email, 'password': password},
      ),
    );
    return _sessionFrom('signIn', response);
  }

  /// `POST /sign-up/email`. Same shape as sign-in.
  Future<SessionDto?> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    final response = await _send(
      () => _dio.post(
        ApiConstants.signUp,
        data: {'email': email, 'password': password, 'name': name},
      ),
    );
    return _sessionFrom('signUp', response);
  }

  /// `GET /get-session`. Returns `{ session, user }` while the cookie is valid.
  Future<SessionDto?> getSession() async {
    final response = await _send(() => _dio.get(ApiConstants.getSession));
    return _sessionFrom('getSession', response);
  }

  /// `POST /sign-out`.
  Future<void> signOut() async {
    await _send(() => _dio.post(ApiConstants.signOut));
  }

  /// `POST /delete-user`. The whole exchange is one request: Better Auth is
  /// configured without `sendDeleteAccountVerification`, which would answer
  /// "verification email sent" and leave the account alive.
  Future<void> deleteAccount({required String password}) async {
    await _send(
      () => _dio.post(ApiConstants.deleteAccount, data: {'password': password}),
    );
  }
}
