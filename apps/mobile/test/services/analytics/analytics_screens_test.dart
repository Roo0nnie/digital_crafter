import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/navigation/app_router.dart';
import 'package:mobile/services/analytics/analytics_screens.dart';

/// Screen names for PostHog `$screen` events.
///
/// Route observers name pushed pages; the tabs are recorded by the shell, so
/// the observer skips their root pages and each screen is counted once.
void main() {
  /// Every screen name handed to analytics, in order.
  final screens = <String>[];

  setUp(() {
    screens.clear();
    AnalyticsScreens.apply = screens.add;
  });

  tearDown(AnalyticsScreens.reset);

  test('routes outside the shell keep their path', () {
    expect(
      AnalyticsScreens.nameFor(const RouteSettings(name: AppRoutes.login)),
      AppRoutes.login,
    );
  });

  test('tab roots are left to the shell', () {
    for (final tab in AppRoutes.tabs) {
      expect(AnalyticsScreens.nameFor(RouteSettings(name: tab)), isNull);
    }
  });

  test('a detail screen inside a tab is named by its route', () {
    expect(
      AnalyticsScreens.nameFor(
        const RouteSettings(name: '/profile/change-password'),
      ),
      '/profile/change-password',
    );
  });

  test('the startup screen is never a screen view', () {
    // It only covers the first session check; recording it would add a
    // screen nobody chose to visit to every launch.
    expect(
      AnalyticsScreens.nameFor(const RouteSettings(name: AppRoutes.startup)),
      isNull,
    );
  });

  test('query parameters never reach a screen name', () {
    // go_router passes them as route arguments, not in the name.
    expect(
      AnalyticsScreens.nameFor(
        const RouteSettings(
          name: '/reset-password',
          arguments: {'token': 'secret'},
        ),
      ),
      '/reset-password',
    );
  });

  test('recordTab names the tab by its route', () {
    AnalyticsScreens.recordTab(3);
    expect(screens, [AppRoutes.settings]);
  });

  test('one screen name per tab, in bar order', () {
    expect(AnalyticsScreens.tabs, ['/home', '/todos', '/profile', '/settings']);
  });
}
