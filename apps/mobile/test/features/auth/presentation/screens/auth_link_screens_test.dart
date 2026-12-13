import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/l10n/l10n.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/core/error/failure_message.dart';
import 'package:mobile/core/navigation/app_router.dart';
import 'package:mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:mobile/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:mobile/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:mobile/features/auth/presentation/screens/verify_email_screen.dart';

import '../../../../helpers/fake_auth_repository.dart';
import '../../../../helpers/l10n.dart';

/// The screens emailed links open, and the forgot-password form, against a
/// fake repository. Routes are the app's own paths; /login is a stand-in.
Future<FakeAuthRepository> _pump(
  WidgetTester tester,
  String location, {
  Object? extra,
  Object? flowError,
}) async {
  final repo = FakeAuthRepository()..flowError = flowError;
  final router = GoRouter(
    initialLocation: location,
    initialExtra: extra,
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const Text('login screen'),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (context, state) =>
            ResetPasswordScreen(token: state.uri.queryParameters['token']),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (context, state) => VerifyEmailScreen(
          token: state.uri.queryParameters['token'],
          email: state.extra as String?,
        ),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

Future<void> _fillNewPassword(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).at(0), 'new-password');
  await tester.enterText(find.byType(TextField).at(1), 'new-password');
  await tester.tap(find.text('Update password'));
  await tester.pumpAndSettle();
}

void main() {
  group('reset password', () {
    testWidgets('a link without a token is expired', (tester) async {
      await _pump(tester, AppRoutes.resetPassword);

      expect(find.text('Link expired'), findsOneWidget);
      expect(find.text('Request a new link'), findsOneWidget);
    });

    testWidgets('sets the password with the link token', (tester) async {
      final repo = await _pump(tester, '${AppRoutes.resetPassword}?token=t');

      await _fillNewPassword(tester);

      expect(repo.calls, ['resetPassword']);
      expect(find.text('Password updated'), findsOneWidget);
    });

    testWidgets('mismatched passwords are caught before sending', (
      tester,
    ) async {
      final repo = await _pump(tester, '${AppRoutes.resetPassword}?token=t');

      await tester.enterText(find.byType(TextField).at(0), 'new-password');
      await tester.enterText(find.byType(TextField).at(1), 'other-password');
      await tester.tap(find.text('Update password'));
      await tester.pumpAndSettle();

      expect(find.text('Passwords do not match'), findsWidgets);
      expect(repo.calls, isEmpty);
    });

    testWidgets('a refused token shows the expired-link state', (tester) async {
      await _pump(
        tester,
        '${AppRoutes.resetPassword}?token=t',
        flowError: const ValidationFailure(code: 'INVALID_TOKEN'),
      );

      await _fillNewPassword(tester);

      expect(find.text('Link expired'), findsOneWidget);
    });

    testWidgets('an outage keeps the form and says so', (tester) async {
      await _pump(
        tester,
        '${AppRoutes.resetPassword}?token=t',
        flowError: const NetworkFailure(),
      );

      await _fillNewPassword(tester);

      expect(find.text('Update password'), findsOneWidget);
      expect(
        find.text(en.failureMessage(const NetworkFailure())),
        findsOneWidget,
      );
    });
  });

  group('verify email', () {
    testWidgets('a link verifies on open', (tester) async {
      final repo = await _pump(tester, '${AppRoutes.verifyEmail}?token=t');

      expect(repo.calls, ['verifyEmail']);
      expect(find.text('Email verified'), findsOneWidget);
    });

    testWidgets('a refused link offers to resend', (tester) async {
      await _pump(
        tester,
        '${AppRoutes.verifyEmail}?token=t',
        flowError: const UnauthorizedFailure(),
      );

      expect(find.text('Link expired'), findsOneWidget);
      expect(find.text('Resend verification email'), findsOneWidget);
    });

    testWidgets('without a link it says where the email went', (tester) async {
      final repo = await _pump(
        tester,
        AppRoutes.verifyEmail,
        extra: 'ann@test.dev',
      );

      expect(find.text('Check your inbox'), findsOneWidget);
      expect(find.textContaining('ann@test.dev'), findsOneWidget);

      await tester.tap(find.text('Resend verification email'));
      await tester.pumpAndSettle();

      expect(repo.calls, ['resendVerificationEmail']);
      expect(find.textContaining('If that address needs verifying'), findsOne);
    });
  });

  group('forgot password', () {
    testWidgets('confirms without saying whether the account exists', (
      tester,
    ) async {
      final repo = await _pump(tester, AppRoutes.forgotPassword);

      await tester.enterText(find.byType(TextField), 'ann@test.dev');
      await tester.tap(find.text('Send reset link'));
      await tester.pumpAndSettle();

      expect(repo.calls, ['requestPasswordReset']);
      expect(find.text('Check your email'), findsOneWidget);
      expect(find.textContaining('If an account exists'), findsOneWidget);
    });
  });
}
