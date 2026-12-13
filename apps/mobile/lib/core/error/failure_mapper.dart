import 'package:dio/dio.dart';
import 'package:mobile/core/error/app_failure.dart';

/// Converts a [DioException] into an [AppFailure].
///
/// This is the only place in the app that understands Dio's exception types
/// and the backend's error bodies. Two body shapes reach the app:
///
/// - The Nest exception filter:
///   `{ success: false, error: { code, message, details? }, timestamp }`
/// - Better Auth and oRPC: `{ code, message, ... }` at the top level.
///
/// Only `code` and `details` are read. `message` is ignored on purpose: it is
/// server text, and server text never reaches the UI.
AppFailure mapDioException(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return const TimeoutFailure();
    case DioExceptionType.connectionError:
    case DioExceptionType.badCertificate:
      return const NetworkFailure();
    case DioExceptionType.cancel:
      return const CancelledFailure();
    case DioExceptionType.badResponse:
    case DioExceptionType.unknown:
      break;
  }

  final response = e.response;
  final status = response?.statusCode;
  if (response == null || status == null) return UnknownFailure(e);

  final error = _errorObject(response.data);
  final code = error?['code'] is String ? error!['code'] as String : null;
  final requestId = response.headers.value('x-request-id');

  return switch (status) {
    400 || 422 => ValidationFailure(
      details: error?['details'] ?? error?['data'],
      statusCode: status,
      code: code,
      requestId: requestId,
    ),
    401 => UnauthorizedFailure(code: code, requestId: requestId),
    403 => ForbiddenFailure(code: code, requestId: requestId),
    404 => NotFoundFailure(code: code, requestId: requestId),
    409 => ConflictFailure(code: code, requestId: requestId),
    429 => RateLimitedFailure(
      retryAfter: parseRetryAfter(response.headers.value('retry-after')),
      code: code,
      requestId: requestId,
    ),
    >= 500 => ServerFailure(
      statusCode: status,
      code: code,
      requestId: requestId,
    ),
    _ => UnknownFailure(e, statusCode: status, requestId: requestId),
  };
}

/// The error object inside either body shape, or `null` for anything else.
Map<String, dynamic>? _errorObject(Object? body) {
  if (body is! Map<String, dynamic>) return null;
  final nested = body['error'];
  if (nested is Map<String, dynamic>) return nested;
  return body;
}

/// Reads `Retry-After` in its delta-seconds form.
///
/// The HTTP-date form is not used by this backend's throttler and is treated
/// as absent.
Duration? parseRetryAfter(String? value) {
  final seconds = int.tryParse(value?.trim() ?? '');
  if (seconds == null || seconds < 0) return null;
  return Duration(seconds: seconds);
}
