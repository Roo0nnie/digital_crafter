import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:mobile/core/constants/posthog_constants.dart';
import 'package:mobile/core/constants/sentry_constants.dart';
import 'package:mobile/core/widgets/startup_screen.dart';
import 'package:mobile/features/app_update/presentation/providers/update_status_provider.dart';
import 'package:mobile/features/app_update/presentation/screens/update_required_screen.dart';
import 'package:mobile/features/app_update/presentation/widgets/update_prompt.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/features/auth/presentation/screens/change_password_screen.dart';
import 'package:mobile/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:mobile/features/auth/presentation/screens/login_screen.dart';
import 'package:mobile/features/auth/presentation/screens/register_screen.dart';
import 'package:mobile/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:mobile/features/auth/presentation/screens/verify_email_screen.dart';
import 'package:mobile/core/navigation/home_shell.dart';
import 'package:mobile/features/account/presentation/screens/account_screen.dart';
import 'package:mobile/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:mobile/features/settings/presentation/screens/settings_screen.dart';
import 'package:mobile/features/todos/presentation/screens/todos_screen.dart';
import 'package:mobile/features/onboarding/presentation/providers/onboarding_provider.dart';
import 'package:mobile/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:mobile/l10n/l10n.dart';
import 'package:mobile/services/analytics/analytics_screens.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

part 'app_router.g.dart';

/// Named route paths used across the app.
class AppRoutes {
  AppRoutes._();

  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';

  // Opened from emailed links. The paths match the web app's pages, so the
  // same URL opens the app when it is installed and the website when not.
  static const resetPassword = '/reset-password';
  static const verifyEmail = '/verify-email';

  /// The paths app links may open: keep in step with the Android intent
  /// filter, the iOS associated domain and the web's `.well-known` files.
  static const linkPaths = [resetPassword, verifyEmail];

  /// Shown only until the launch's first session check answers.
  static const startup = '/startup';

  /// Replaces the whole app while this build is below the minimum version.
  static const updateRequired = '/update-required';

  // The four tabs, in bottom-bar order. Each is a branch of the shell route
  // with its own navigator, so a tab keeps its stack when you leave it.
  static const home = '/home';
  static const todos = '/todos';
  static const profile = '/profile';
  static const settings = '/settings';

  static const tabs = [home, todos, profile, settings];

  static const changePassword = '/profile/change-password';
}

/// Where the router sends [location], or `null` to stay.
///
/// [updateRequired] is whether this build is below the backend's minimum
/// version: it outranks everything, emailed links included.
///
/// [sessionChecked] is whether the launch's first session check has answered.
/// Until it has, signed in and signed out cannot be told apart, so the app
/// waits on [AppRoutes.startup] instead of guessing /login. Later loading
/// states (sign-in, sign-out) count as signed out, as before: sign-out relies
/// on /login showing at once.
String? appRedirect({
  required String location,
  required bool updateRequired,
  required bool onboardingDone,
  required bool sessionChecked,
  required bool authenticated,
}) {
  final isOnOnboarding = location == AppRoutes.onboarding;
  final isOnStartup = location == AppRoutes.startup;
  final isOnAuthRoute =
      location == AppRoutes.login ||
      location == AppRoutes.register ||
      location == AppRoutes.forgotPassword;

  // Blocked until updated: nothing else opens, and the block lifts by itself
  // once a check says otherwise.
  final isOnUpdateRequired = location == AppRoutes.updateRequired;
  if (updateRequired) {
    return isOnUpdateRequired ? null : AppRoutes.updateRequired;
  }
  if (isOnUpdateRequired) return AppRoutes.home;

  // 0. An emailed link works in any state: it needs no session, and sending
  //    it through onboarding or the startup wait would lose its token.
  if (AppRoutes.linkPaths.contains(location)) return null;

  // 1. Not done with onboarding → force onboarding. It needs no session.
  if (!onboardingDone) {
    return isOnOnboarding ? null : AppRoutes.onboarding;
  }

  // 2. First session check still running → wait on the startup screen.
  if (!sessionChecked) {
    return isOnStartup ? null : AppRoutes.startup;
  }

  // 3. Done with onboarding or startup → wherever the session says.
  if (isOnOnboarding || isOnStartup) {
    return authenticated ? AppRoutes.home : AppRoutes.login;
  }

  // 4. Not authenticated → force login (except register).
  if (!authenticated) {
    return isOnAuthRoute ? null : AppRoutes.login;
  }

  // 5. Authenticated but on auth route → go home.
  if (isOnAuthRoute) {
    return AppRoutes.home;
  }

  return null;
}

/// Provides the [GoRouter] instance configured with redirect logic
/// based on onboarding and authentication state.
///
/// Uses [refreshListenable] so the **same** GoRouter instance re-evaluates
/// its redirect whenever auth or onboarding state changes, instead of
/// recreating the router (which would not trigger a navigation).
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  // A notifier that fires whenever auth or onboarding state changes,
  // telling GoRouter to re-run its redirect callback.
  final refreshNotifier = ValueNotifier<int>(0);

  // Whether the launch's first session check has answered (with a session, no
  // session, or an error). Set once and never cleared: later loading states
  // are sign-in and sign-out, which keep their old handling.
  var sessionChecked = !ref.read(authStateProvider).isLoading;

  ref.listen(authStateProvider, (_, next) {
    if (!next.isLoading) sessionChecked = true;
    refreshNotifier.value++;
  });
  ref.listen(hasCompletedOnboardingProvider, (_, _) {
    refreshNotifier.value++;
  });
  ref.listen(updateRequiredProvider, (_, _) {
    refreshNotifier.value++;
  });

  final router = GoRouter(
    initialLocation: AppRoutes.home,
    // Diagnostics log every location, query string included. go_router logs
    // through dart:developer in every build mode, so this stays debug-only.
    debugLogDiagnostics: kDebugMode,
    refreshListenable: refreshNotifier,
    // Route names become navigation breadcrumbs, so a crash report shows the
    // screens the user passed through, and PostHog screen views. Each
    // observer exists only in a build with its own defines; with neither, the
    // list is empty and no observer is constructed at all.
    observers: _observers(),
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      return appRedirect(
        location: state.matchedLocation,
        updateRequired: ref.read(updateRequiredProvider),
        onboardingDone: ref.read(hasCompletedOnboardingProvider),
        sessionChecked: sessionChecked,
        authenticated: !authState.isLoading && authState.value != null,
      );
    },
    routes: [
      GoRoute(
        path: AppRoutes.startup,
        builder: (context, state) => const StartupScreen(),
      ),
      GoRoute(
        path: AppRoutes.updateRequired,
        builder: (context, state) => const UpdateRequiredScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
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
          email: state.extra is String ? state.extra! as String : null,
        ),
      ),
      GoRoute(path: '/', redirect: (context, state) => AppRoutes.home),
      StatefulShellRoute.indexedStack(
        // The optional update offer waits for the signed-in shell, so it never
        // interrupts sign-in or an emailed link.
        builder: (context, state, navigationShell) =>
            UpdatePrompt(child: HomeShell(navigationShell: navigationShell)),
        branches: [
          _tab(AppRoutes.home, const DashboardScreen()),
          _tab(AppRoutes.todos, const TodosScreen()),
          _tab(
            AppRoutes.profile,
            const AccountScreen(),
            routes: [
              GoRoute(
                path: 'change-password',
                name: AppRoutes.changePassword,
                builder: (context, state) => const ChangePasswordScreen(),
              ),
            ],
          ),
          _tab(AppRoutes.settings, const SettingsScreen()),
        ],
      ),
    ],
    // Never shows the location: an unknown link can still carry a token.
    errorBuilder: (context, state) =>
        Scaffold(body: Center(child: Text(context.l10n.pageNotFound))),
  );

  ref.onDispose(() {
    refreshNotifier.dispose();
    router.dispose();
  });

  return router;
}

/// One bottom-bar tab: a shell branch whose root is [screen]. Add a tab's
/// detail screens as [routes], so they open inside the tab and keep the bar.
/// Give each a `name:` of its full path: that is its analytics screen name.
StatefulShellBranch _tab(
  String path,
  Widget screen, {
  List<RouteBase> routes = const [],
}) => StatefulShellBranch(
  observers: _observers(),
  routes: [
    GoRoute(path: path, builder: (context, state) => screen, routes: routes),
  ],
);

/// Route names become navigation breadcrumbs, so a crash report shows the
/// screens the user passed through, and PostHog screen views. Each observer
/// exists only in a build with its own config; with neither, the list is
/// empty and no observer is constructed at all.
///
/// A new list per navigator: an observer can watch one navigator only, and
/// every shell branch has its own.
List<NavigatorObserver> _observers() => [
  if (SentryConstants.isEnabled) SentryNavigatorObserver(),
  if (PosthogConstants.isEnabled)
    PosthogObserver(nameExtractor: AnalyticsScreens.nameFor),
];
