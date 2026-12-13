import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/navigation/app_router.dart';

/// The router's redirect rules.
///
/// The case that motivated the startup route: a signed-in user's cold start.
/// The router used to treat "session still loading" as signed out, so it
/// showed /login (and PostHog recorded it) until the session check answered,
/// then jumped to Home.
void main() {
  String? redirect(
    String location, {
    bool updateRequired = false,
    bool onboardingDone = true,
    bool sessionChecked = true,
    bool authenticated = false,
  }) => appRedirect(
    location: location,
    updateRequired: updateRequired,
    onboardingDone: onboardingDone,
    sessionChecked: sessionChecked,
    authenticated: authenticated,
  );

  group('before the first session check answers', () {
    test('a launch waits on the startup screen, not on /login', () {
      expect(
        redirect(AppRoutes.home, sessionChecked: false),
        AppRoutes.startup,
      );
    });

    test('the startup screen stays put', () {
      expect(redirect(AppRoutes.startup, sessionChecked: false), isNull);
    });

    test('onboarding still comes first on a fresh install', () {
      expect(
        redirect(AppRoutes.home, onboardingDone: false, sessionChecked: false),
        AppRoutes.onboarding,
      );
    });
  });

  group('once the first session check answers', () {
    test('signed in: startup goes to Home', () {
      expect(redirect(AppRoutes.startup, authenticated: true), AppRoutes.home);
    });

    test('signed out: startup goes to /login', () {
      expect(redirect(AppRoutes.startup), AppRoutes.login);
    });
  });

  group('unchanged rules', () {
    test('onboarding not done forces onboarding', () {
      expect(
        redirect(AppRoutes.login, onboardingDone: false),
        AppRoutes.onboarding,
      );
      expect(redirect(AppRoutes.onboarding, onboardingDone: false), isNull);
    });

    test('finished onboarding leaves the onboarding route', () {
      expect(redirect(AppRoutes.onboarding), AppRoutes.login);
      expect(
        redirect(AppRoutes.onboarding, authenticated: true),
        AppRoutes.home,
      );
    });

    test('signed out is sent to /login, except register', () {
      expect(redirect(AppRoutes.home), AppRoutes.login);
      expect(redirect(AppRoutes.login), isNull);
      expect(redirect(AppRoutes.register), isNull);
    });

    test('signed in leaves the auth routes for Home', () {
      expect(redirect(AppRoutes.login, authenticated: true), AppRoutes.home);
      expect(redirect(AppRoutes.register, authenticated: true), AppRoutes.home);
      expect(redirect(AppRoutes.home, authenticated: true), isNull);
    });
  });

  group('emailed links', () {
    test('open in every state, so their token is never lost', () {
      for (final link in AppRoutes.linkPaths) {
        expect(redirect(link, onboardingDone: false), isNull, reason: link);
        expect(redirect(link, sessionChecked: false), isNull, reason: link);
        expect(redirect(link), isNull, reason: link);
        expect(redirect(link, authenticated: true), isNull, reason: link);
      }
    });

    test('forgot password is a signed-out route', () {
      expect(redirect(AppRoutes.forgotPassword), isNull);
      expect(
        redirect(AppRoutes.forgotPassword, authenticated: true),
        AppRoutes.home,
      );
    });

    test('a tab detail screen needs a session', () {
      expect(redirect(AppRoutes.changePassword), AppRoutes.login);
      expect(redirect(AppRoutes.changePassword, authenticated: true), isNull);
    });
  });

  group('when this build is below the minimum version', () {
    test('every location goes to the update screen', () {
      for (final location in [
        AppRoutes.home,
        AppRoutes.login,
        AppRoutes.onboarding,
        AppRoutes.startup,
        AppRoutes.resetPassword,
      ]) {
        expect(
          redirect(location, updateRequired: true, authenticated: true),
          AppRoutes.updateRequired,
          reason: location,
        );
      }
    });

    test('it outranks onboarding and the session check', () {
      expect(
        redirect(
          AppRoutes.home,
          updateRequired: true,
          onboardingDone: false,
          sessionChecked: false,
        ),
        AppRoutes.updateRequired,
      );
    });

    test('the update screen stays put', () {
      expect(redirect(AppRoutes.updateRequired, updateRequired: true), isNull);
    });

    test('once lifted, the update screen hands back to the usual rules', () {
      expect(redirect(AppRoutes.updateRequired), AppRoutes.home);
    });
  });
}
