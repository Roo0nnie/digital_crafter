/// Every way a request to the backend can fail, as one sealed type.
///
/// Repositories throw an [AppFailure] and nothing else. The UI never sees a
/// `DioException`, so it can branch on the failure without reading HTTP
/// details, and a `switch` over the subtypes is checked for exhaustiveness.
///
/// No subtype carries the server's message text. That text is not a fixed
/// string, can name infrastructure, and must never reach a screen; see
/// `failure_message.dart` for the strings the user does see. [code] is kept
/// because it is a stable identifier the app may branch on, and [requestId]
/// because it lets a support report be matched to a server log line.
sealed class AppFailure implements Exception {
  const AppFailure({this.statusCode, this.code, this.requestId});

  /// HTTP status, when the server answered.
  final int? statusCode;

  /// The server's machine-readable error code, e.g. `NotFoundException` or
  /// `INVALID_EMAIL_OR_PASSWORD`.
  final String? code;

  /// The `X-Request-Id` the backend logged this request under.
  final String? requestId;

  @override
  String toString() =>
      '$runtimeType(status: $statusCode, code: $code, requestId: $requestId)';
}

/// The server could not be reached: no connection, DNS failure, bad TLS.
final class NetworkFailure extends AppFailure {
  const NetworkFailure();
}

/// The server was reached but did not answer in time.
final class TimeoutFailure extends AppFailure {
  const TimeoutFailure();
}

/// The request was cancelled by the app.
final class CancelledFailure extends AppFailure {
  const CancelledFailure();
}

/// 401: no session, or the session expired.
final class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure({super.code, super.requestId})
    : super(statusCode: 401);
}

/// 403: signed in, but not allowed to touch this resource.
final class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure({super.code, super.requestId})
    : super(statusCode: 403);
}

/// 404: the resource does not exist, or is not visible to this user.
final class NotFoundFailure extends AppFailure {
  const NotFoundFailure({super.code, super.requestId}) : super(statusCode: 404);
}

/// 409: the change conflicts with existing data, e.g. a duplicate email.
final class ConflictFailure extends AppFailure {
  const ConflictFailure({super.code, super.requestId}) : super(statusCode: 409);
}

/// 400 or 422: the input was rejected.
final class ValidationFailure extends AppFailure {
  const ValidationFailure({
    this.details,
    super.statusCode = 400,
    super.code,
    super.requestId,
  });

  /// Structured validation details from the server, when it sent any. Use it
  /// to mark form fields; never render it verbatim.
  final Object? details;
}

/// 429: too many requests.
final class RateLimitedFailure extends AppFailure {
  const RateLimitedFailure({this.retryAfter, super.code, super.requestId})
    : super(statusCode: 429);

  /// How long the server asked the client to wait, from `Retry-After`.
  final Duration? retryAfter;
}

/// 5xx: the server failed.
final class ServerFailure extends AppFailure {
  const ServerFailure({super.statusCode, super.code, super.requestId});
}

/// The server answered 2xx, but the body did not match the model.
///
/// This is a contract drift between backend and app, so it is worth reporting
/// to Sentry: the user cannot fix it.
final class ParseFailure extends AppFailure {
  const ParseFailure(this.cause);

  final Object cause;
}

/// Anything not covered above.
final class UnknownFailure extends AppFailure {
  const UnknownFailure(this.cause, {super.statusCode, super.requestId});

  final Object? cause;
}
