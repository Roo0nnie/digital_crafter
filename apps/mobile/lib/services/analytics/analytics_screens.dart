import 'package:flutter/widgets.dart';
import 'package:mobile/core/constants/posthog_constants.dart';
import 'package:mobile/core/navigation/app_router.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

/// Records one screen name.
typedef AnalyticsScreenSink = void Function(String name);

/// Screen names for PostHog `$screen` events.
///
/// Two sources, so each screen is counted once:
///
/// - Route observers name every pushed page ([nameFor]): login, register,
///   the auth links, and detail screens inside a tab.
/// - The tabs are not pushed when you switch to them (each branch's stack is
///   kept alive), so `HomeShell` records them itself through [recordTab], and
///   [nameFor] skips their root pages to avoid a double count on first visit.
abstract final class AnalyticsScreens {
  /// One name per tab, in bottom-bar order: the tab's route path.
  static const tabs = AppRoutes.tabs;

  /// The observer's name for a route, or `null` to record nothing.
  ///
  /// The name is go_router's route name or path pattern, never the location,
  /// so query parameters (a reset token, an email) cannot become a screen
  /// name. Give a nested route a `name:` with its full path, or it is
  /// recorded by its relative path.
  static String? nameFor(RouteSettings settings) => switch (settings.name) {
    // Only covers the launch's first session check: not a screen anyone
    // chose to visit.
    AppRoutes.startup => null,
    final String name when tabs.contains(name) => null,
    final name => name,
  };

  /// Records the tab at [index] as a screen view.
  static void recordTab(int index) => apply(tabs[index]);

  /// The active sink. Production code never reassigns this; see [reset].
  static AnalyticsScreenSink apply = posthogSink;

  static void posthogSink(String name) {
    if (!PosthogConstants.isEnabled) return;
    Posthog().screen(screenName: name);
  }

  /// Restores [posthogSink]. Test teardown only.
  @visibleForTesting
  static void reset() => apply = posthogSink;
}
