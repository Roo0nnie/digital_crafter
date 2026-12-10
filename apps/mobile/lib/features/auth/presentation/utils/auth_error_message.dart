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
    // Not an enumeration oracle: Better Auth checks the password before it
    // says the address is unverified, so only the account's owner sees this.
    ForbiddenFailure(code: emailNotVerifiedCode) =>
      'Please verify your email before signing in.',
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

/// Better Auth's code for a sign-in refused until the email is verified.
const emailNotVerifiedCode = 'EMAIL_NOT_VERIFIED';

/// Whether sign-in was refused because the address is not verified yet, so
/// the login screen can offer to resend the link.
bool isEmailNotVerified(Object? error) =>
    error is ForbiddenFailure && error.code == emailNotVerifiedCode;

/// Whether a reset-password or verify-email call refused the link's token:
/// wrong, expired or already used.
///
/// Any 4xx but a rate limit counts. Better Auth's codes for these differ by
/// route and version, so the failure type decides, not the code.
bool isInvalidLinkFailure(Object? error) => switch (error) {
  ValidationFailure() ||
  UnauthorizedFailure() ||
  ForbiddenFailure() ||
  NotFoundFailure() ||
  ConflictFailure() => true,
  _ => false,
};

const invalidLinkMessage =
    'This link is invalid or has expired. Request a new one.';

/// The message for a failed reset-password or verify-email link.
String authLinkErrorMessage(Object? error) =>
    isInvalidLinkFailure(error) ? invalidLinkMessage : authErrorMessage(error);

/// The message for a failed password change.
String changePasswordErrorMessage(Object? error) => switch (error) {
  AppFailure(code: 'INVALID_PASSWORD') => 'Your current password is incorrect.',
  // Signed up with Google: there is no password to change.
  AppFailure(code: 'CREDENTIAL_ACCOUNT_NOT_FOUND') =>
    'This account signs in with Google and has no password to change.',
  UnauthorizedFailure() => 'Your session has expired. Sign in again.',
  _ => authErrorMessage(error),
};
