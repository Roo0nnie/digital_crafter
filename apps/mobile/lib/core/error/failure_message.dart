import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/l10n/l10n.dart';

/// The user-facing sentence for any error, in the user's language.
///
/// Every branch returns a fixed, translated string. Nothing from the
/// exception is interpolated, so no URL, host, stack frame or server text can
/// reach a screen, or a screenshot a user sends to support.
///
/// ```dart
/// Text(context.l10n.failureMessage(error))
/// ```
///
/// Features with a more specific wording (auth's "Incorrect email or
/// password") handle their cases first and fall back to this.
extension FailureMessage on AppLocalizations {
  String failureMessage(Object? error) => switch (error) {
    NetworkFailure() => failureNetwork,
    TimeoutFailure() => failureTimeout,
    CancelledFailure() => failureCancelled,
    UnauthorizedFailure() => failureUnauthorized,
    ForbiddenFailure() => failureForbidden,
    NotFoundFailure() => failureNotFound,
    ConflictFailure() => failureConflict,
    ValidationFailure() => failureValidation,
    RateLimitedFailure() => failureRateLimited,
    ServerFailure() => failureServer,
    _ => failureUnknown,
  };
}
