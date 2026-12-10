import 'package:dio/dio.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/core/error/failure_mapper.dart';
import 'package:mobile/core/error/failure_message.dart';

/// Maps an auth failure to a fixed, user-facing string.
///
/// Errors used to be rendered with `error.toString()`, and the Dio branch fell
/// back to `error.message`, which embeds the host and port it tried to reach.
/// That put internal infrastructure on a user's screen — and into any
/// screenshot they send to support.
///
/// Every branch below returns a fixed string. Nothing derived from the
/// exception is interpolated, so there is no path by which a URL, a stack
/// frame or a server's raw text can reach the UI.
///
/// Only the cases where auth needs different wording from the app-wide
/// [FailureMessage] are handled here; the rest fall through to it.
String authErrorMessage(Object? error) {
  // AuthRepository throws AppFailure, but a raw DioException is still accepted
  // so nothing that reaches this function can bypass the fixed strings.
  final failure = error is DioException ? mapDioException(error) : error;

  return switch (failure) {
    // Same string for both, and for a missing account: a distinct message per
    // case is an account-enumeration oracle, exactly as in the reset flow.
    UnauthorizedFailure() ||
    ForbiddenFailure() => 'Incorrect email or password.',
    ConflictFailure() => 'That email is already registered.',
    CancelledFailure() => 'The request was cancelled.',
    UnknownFailure() => 'Something went wrong. Please try again.',
    final Object f => f.userMessage,
    null => 'Something went wrong. Please try again.',
  };
}
