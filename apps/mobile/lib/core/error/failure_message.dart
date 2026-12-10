import 'package:mobile/core/error/app_failure.dart';

/// The user-facing sentence for any error.
///
/// Every branch returns a fixed string. Nothing from the exception is
/// interpolated, so no URL, host, stack frame or server text can reach a
/// screen, or a screenshot a user sends to support.
///
/// Features with a more specific wording (auth's "Incorrect email or
/// password") handle their cases first and fall back to this.
extension FailureMessage on Object {
  String get userMessage => switch (this) {
    NetworkFailure() =>
      'Could not reach the server. Check your connection and try again.',
    TimeoutFailure() =>
      'The server took too long to respond. Please try again.',
    CancelledFailure() => 'The request was cancelled.',
    UnauthorizedFailure() => 'Your session has expired. Please sign in again.',
    ForbiddenFailure() => "You don't have permission to do that.",
    NotFoundFailure() => "We couldn't find what you were looking for.",
    ConflictFailure() => 'That conflicts with something that already exists.',
    ValidationFailure() => 'Please check the details you entered.',
    RateLimitedFailure() =>
      'Too many attempts. Please wait a moment and try again.',
    ServerFailure() =>
      'The server is having trouble. Please try again shortly.',
    _ => 'Something went wrong. Please try again.',
  };
}
