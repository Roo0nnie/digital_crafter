import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/features/auth/presentation/utils/auth_error_message.dart';
import 'package:mobile/features/auth/presentation/utils/auth_validation.dart';

/// Auth error messages and password rules.
void main() {
  group('error messages never leak infrastructure', () {
    final host =
        'http://internal-api.corp.local:8443/api/v1/auth/sign-in/email';

    DioException dio(DioExceptionType type, {int? status}) => DioException(
      requestOptions: RequestOptions(path: host),
      type: type,
      message: 'Connection refused to $host',
      response: status == null
          ? null
          : Response(
              requestOptions: RequestOptions(path: host),
              statusCode: status,
            ),
    );

    test('a connection failure names no host or port', () {
      final message = authErrorMessage(dio(DioExceptionType.connectionError));
      expect(message, isNot(contains('internal-api')));
      expect(message, isNot(contains('8443')));
      expect(message, isNot(contains('http')));
    });

    test('an arbitrary exception never reaches the user verbatim', () {
      final message = authErrorMessage(
        StateError('secret internal detail 0xDEADBEEF'),
      );
      expect(message, isNot(contains('0xDEADBEEF')));
      expect(message, isNot(contains('secret internal detail')));
    });

    test('401 and 403 are indistinguishable', () {
      // A distinct message per case is an account-enumeration oracle, the same
      // reasoning as the reset path.
      expect(
        authErrorMessage(dio(DioExceptionType.badResponse, status: 401)),
        authErrorMessage(dio(DioExceptionType.badResponse, status: 403)),
      );
    });

    test('every mapped message is a fixed, human sentence', () {
      for (final type in DioExceptionType.values) {
        final message = authErrorMessage(dio(type));
        expect(message, isNotEmpty);
        expect(message, isNot(contains('Exception')));
        expect(message, isNot(contains('DioException')));
        expect(
          message.endsWith('.'),
          isTrue,
          reason: '"$message" should read as a sentence',
        );
      }
    });

    test('rate limiting is distinguishable, since the user can act on it', () {
      expect(
        authErrorMessage(dio(DioExceptionType.badResponse, status: 429)),
        contains('Too many'),
      );
    });
  });

  group('password rules match the server', () {
    test('minimum is 8, matching register.schema.ts', () {
      expect(AuthValidation.passwordMinLength, 8);
    });

    test('rejects a 7-character password the server would refuse', () {
      expect(AuthValidation.password('1234567'), isNotNull);
    });

    test('accepts 8 characters', () {
      expect(AuthValidation.password('12345678'), isNull);
    });

    test('requires a value', () {
      expect(AuthValidation.password(''), isNotNull);
      expect(AuthValidation.password(null), isNotNull);
    });
  });

  group('password and verification flows', () {
    const unverified = ForbiddenFailure(code: 'EMAIL_NOT_VERIFIED');

    test('an unverified sign-in is told so, not "incorrect password"', () {
      expect(isEmailNotVerified(unverified), isTrue);
      expect(authErrorMessage(unverified), contains('verify your email'));
      expect(isEmailNotVerified(const ForbiddenFailure()), isFalse);
      expect(
        authErrorMessage(const ForbiddenFailure()),
        'Incorrect email or password.',
      );
    });

    test('any refused link reads as invalid or expired', () {
      for (final failure in const <AppFailure>[
        ValidationFailure(code: 'INVALID_TOKEN'),
        UnauthorizedFailure(code: 'TOKEN_EXPIRED'),
        NotFoundFailure(),
      ]) {
        expect(isInvalidLinkFailure(failure), isTrue);
        expect(authLinkErrorMessage(failure), invalidLinkMessage);
      }
    });

    test('a rate limit or outage is not an invalid link', () {
      expect(isInvalidLinkFailure(const RateLimitedFailure()), isFalse);
      expect(isInvalidLinkFailure(const NetworkFailure()), isFalse);
      expect(isInvalidLinkFailure(const ServerFailure()), isFalse);
    });

    test('change password explains a wrong current password', () {
      expect(
        changePasswordErrorMessage(
          const ValidationFailure(code: 'INVALID_PASSWORD'),
        ),
        'Your current password is incorrect.',
      );
      expect(
        changePasswordErrorMessage(
          const ValidationFailure(code: 'CREDENTIAL_ACCOUNT_NOT_FOUND'),
        ),
        contains('Google'),
      );
    });
  });
}
