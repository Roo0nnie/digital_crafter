import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/l10n/l10n.dart';
import 'package:mobile/core/navigation/app_router.dart';
import 'package:mobile/core/navigation/home_shell.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/services/analytics/analytics_screens.dart';

/// A tab body that counts taps, to show a tab keeps its state.
class _CounterTab extends StatefulWidget {
  const _CounterTab(this.name);

  final String name;

  @override
  State<_CounterTab> createState() => _CounterTabState();
}

class _CounterTabState extends State<_CounterTab> {
  var _count = 0;

  @override
  Widget build(BuildContext context) => Center(
    child: TextButton(
      onPressed: () => setState(() => _count++),
      child: Text('${widget.name} $_count'),
    ),
  );
}

/// The same shell the app uses, with stand-in tab bodies.
Future<GoRouter> _pumpShell(WidgetTester tester) async {
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          for (final tab in AppRoutes.tabs)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: tab,
                  builder: (context, state) => _CounterTab(tab),
                ),
              ],
            ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      // Signed out as far as the tour knows, so it does not start.
      overrides: [currentUserProvider.overrideWithValue(null)],
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  final screens = <String>[];

  setUp(() {
    screens.clear();
    AnalyticsScreens.apply = screens.add;
  });

  tearDown(AnalyticsScreens.reset);

  testWidgets('opens on Home and records it once', (tester) async {
    await _pumpShell(tester);

    expect(find.text('/home 0'), findsOneWidget);
    expect(screens, ['/home']);
  });

  testWidgets('a tab tap switches tab and records it', (tester) async {
    await _pumpShell(tester);

    await tester.tap(find.text('Todos'));
    await tester.pumpAndSettle();

    expect(find.text('/todos 0'), findsOneWidget);
    expect(screens, ['/home', '/todos']);
  });

  testWidgets('tapping the tab you are on records nothing', (tester) async {
    await _pumpShell(tester);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(screens, ['/home']);
  });

  testWidgets('a tab keeps its state while another is shown', (tester) async {
    await _pumpShell(tester);

    await tester.tap(find.text('/home 0'));
    await tester.pump();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(find.text('/home 1'), findsOneWidget);
  });

  testWidgets('going to a tab route opens that tab', (tester) async {
    final router = await _pumpShell(tester);

    router.go(AppRoutes.profile);
    await tester.pumpAndSettle();

    expect(find.text('/profile 0'), findsOneWidget);
    expect(screens.last, '/profile');
  });

  testWidgets('back on another tab returns to Home', (tester) async {
    await _pumpShell(tester);
    await tester.tap(find.text('Todos'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('/home 0'), findsOneWidget);
  });
}
