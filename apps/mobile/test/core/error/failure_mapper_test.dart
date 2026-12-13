import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/core/error/failure_mapper.dart';
import 'package:mobile/core/error/failure_message.dart';

import '../../helpers/l10n.dart';

/// `mapDioException`: one typed failure per way a request can fail, and both
/// backend error shapes read the same way.
void main() {
  final options = RequestOptions(path: 'https://internal-api.corp.local/x');

  DioException withResponse(
    int status, {
    Object? body,
    Map<String, List<String>> headers = const {},
  }) => DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(
      requestOptions: options,
      statusCode: status,
      data: body,
      headers: Headers.fromMap(headers),
    ),
  );

  DioException ofType(DioExceptionType type) =>
      DioException(requestOptions: options, type: type);

  group('transport failures', () {
    test('timeouts become TimeoutFailure', () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ]) {
        expect(mapDioException(ofType(type)), isA<TimeoutFailure>());
      }
    });

    test('no connection and bad TLS become NetworkFailure', () {
      expect(
        mapDioException(ofType(DioExceptionType.connectionError)),
        isA<NetworkFailure>(),
      );
      expect(
        mapDioException(ofType(DioExceptionType.badCertificate)),
        isA<NetworkFailure>(),
      );
    });

    test('cancel becomes CancelledFailure', () {
      expect(
        mapDioException(ofType(DioExceptionType.cancel)),
        isA<CancelledFailure>(),
      );
    });

    test('an unknown error with no response becomes UnknownFailure', () {
      expect(
        mapDioException(ofType(DioExceptionType.unknown)),
        isA<UnknownFailure>(),
      );
    });
  });

  group('status codes', () {
    final cases = <int, TypeMatcher<AppFailure>>{
      400: isA<ValidationFailure>(),
      401: isA<UnauthorizedFailure>(),
      403: isA<ForbiddenFailure>(),
      404: isA<NotFoundFailure>(),
      409: isA<ConflictFailure>(),
      422: isA<ValidationFailure>(),
      429: isA<RateLimitedFailure>(),
      500: isA<ServerFailure>(),
      503: isA<ServerFailure>(),
      418: isA<UnknownFailure>(),
    };

    cases.forEach((status, matcher) {
      test('$status maps to the matching failure and keeps the status', () {
        final failure = mapDioException(withResponse(status));
        expect(failure, matcher);
        expect(failure.statusCode, status);
      });
    });
  });

  group('error bodies', () {
    test('reads code and details from the Nest filter shape', () {
      final failure = mapDioException(
        withResponse(
          400,
          body: {
            'success': false,
            'error': {
              'code': 'BadRequestException',
              'message': 'title must not be empty',
              'details': {'field': 'title'},
            },
            'timestamp': '2026-01-01T00:00:00.000Z',
          },
        ),
      );

      expect(failure, isA<ValidationFailure>());
      expect(failure.code, 'BadRequestException');
      expect((failure as ValidationFailure).details, {'field': 'title'});
    });

    test('reads code from the Better Auth / oRPC top-level shape', () {
      final failure = mapDioException(
        withResponse(
          401,
          body: {'code': 'INVALID_EMAIL_OR_PASSWORD', 'message': 'Invalid'},
        ),
      );
      expect(failure.code, 'INVALID_EMAIL_OR_PASSWORD');
    });

    test('a non-JSON body still maps by status', () {
      final failure = mapDioException(withResponse(502, body: '<html>'));
      expect(failure, isA<ServerFailure>());
      expect(failure.code, isNull);
    });

    test('keeps the request id for support', () {
      final failure = mapDioException(
        withResponse(
          500,
          headers: {
            'x-request-id': ['req-123'],
          },
        ),
      );
      expect(failure.requestId, 'req-123');
    });

    test('reads Retry-After seconds on 429', () {
      final failure = mapDioException(
        withResponse(
          429,
          headers: {
            'retry-after': ['30'],
          },
        ),
      );
      expect(
        (failure as RateLimitedFailure).retryAfter,
        const Duration(seconds: 30),
      );
    });

    test('ignores a Retry-After it cannot read', () {
      expect(parseRetryAfter('Wed, 21 Oct 2026 07:28:00 GMT'), isNull);
      expect(parseRetryAfter('-5'), isNull);
      expect(parseRetryAfter(null), isNull);
    });
  });

  group('user messages', () {
    final failures = <AppFailure>[
      const NetworkFailure(),
      const TimeoutFailure(),
      const CancelledFailure(),
      const UnauthorizedFailure(),
      const ForbiddenFailure(),
      const NotFoundFailure(),
      const ConflictFailure(),
      const ValidationFailure(),
      const RateLimitedFailure(),
      const ServerFailure(statusCode: 500),
      ParseFailure(const FormatException('x')),
      UnknownFailure(StateError('x')),
    ];

    test('every failure reads as a fixed sentence', () {
      for (final failure in failures) {
        final message = en.failureMessage(failure);
        expect(message, isNotEmpty);
        expect(message.endsWith('.'), isTrue, reason: '"$message"');
        expect(message, isNot(contains('Failure')));
      }
    });

    test('the server message never reaches the user', () {
      final failure = mapDioException(
        withResponse(
          500,
          body: {
            'error': {
              'code': 'X',
              'message': 'db host pg-internal-7 refused connection',
            },
          },
        ),
      );
      expect(en.failureMessage(failure), isNot(contains('pg-internal')));
      expect(failure.toString(), isNot(contains('pg-internal')));
    });

    test('anything that is not an AppFailure gets the generic sentence', () {
      expect(
        en.failureMessage(StateError('secret 0xDEADBEEF')),
        isNot(contains('0xDEADBEEF')),
      );
    });
  });
}
