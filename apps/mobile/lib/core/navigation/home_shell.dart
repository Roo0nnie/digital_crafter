import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/tour/tour_item.dart';
import 'package:mobile/core/tour/tour_provider.dart';
import 'package:mobile/core/tour/tour_storage_service.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/l10n/l10n.dart';
import 'package:mobile/services/analytics/analytics_screens.dart';
import 'package:showcaseview/showcaseview.dart';

/// The signed-in frame: the bottom bar around the current tab.
///
/// The tabs are the branches of the `StatefulShellRoute` in `app_router.dart`;
/// [navigationShell] shows the current one and switches between them. Each
/// tab is a route (`/home`, `/todos`, ...), so a deep link or `context.go`
/// can open any of them, and each keeps its own navigation stack.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  bool _checkedFirstRun = false;
  late final ShowcaseView _showcase;

  /// Set while the tour switches tabs, so its jumps are not screen views.
  bool _tourSwitching = false;

  StatefulNavigationShell get _shell => widget.navigationShell;

  @override
  void initState() {
    super.initState();
    // The tab the shell opened on (Home after sign-in, or whichever tab a
    // link opened) is the first screen view.
    AnalyticsScreens.recordTab(_shell.currentIndex);

    // The feature tour's controller. Registered for this screen's lifetime,
    // which is what the deprecated ShowCaseWidget wrapper did internally.
    _showcase = ShowcaseView.register(
      onStart: (index, key) {
        // Auto-navigate to the tab that owns the next showcase target.
        final tabIndex = TourRegistry.instance.tabForKey(key);
        if (tabIndex != null && _shell.currentIndex != tabIndex) {
          _goTab(tabIndex, byTour: true);
        }
      },
      onFinish: () {
        final userId = ref.read(currentUserProvider)?.id;
        if (userId != null) {
          ref.read(tourStorageServiceProvider).completeTour(userId);
        }
      },
    );
  }

  @override
  void didUpdateWidget(HomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Every tab change passes through here: a tap, a `context.go` to another
    // tab, the back button. Only the tour's own jumps are not screen views.
    final index = _shell.currentIndex;
    if (index != oldWidget.navigationShell.currentIndex && !_tourSwitching) {
      AnalyticsScreens.recordTab(index);
    }
  }

  @override
  void dispose() {
    _showcase.unregister();
    super.dispose();
  }

  void _goTab(int index, {bool byTour = false}) {
    _tourSwitching = byTour;
    // Tapping the tab you are on returns it to its first screen.
    _shell.goBranch(index, initialLocation: index == _shell.currentIndex);
    if (byTour) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _tourSwitching = false,
      );
    }
  }

  /// Visit every tab once so each tab's [TourItem] widgets build and register
  /// with [TourRegistry] (a branch builds on its first visit), then return to
  /// the first tab and start the showcase.
  Future<void> _ensureAllTabsMountedThenStart() async {
    for (var i = 0; i < AnalyticsScreens.tabs.length; i++) {
      _goTab(i, byTour: true);
      await WidgetsBinding.instance.endOfFrame;
    }
    _goTab(0, byTour: true);
    await WidgetsBinding.instance.endOfFrame;

    if (!mounted) return;
    _showcase.startShowCase(TourRegistry.instance.orderedKeys);
  }

  @override
  Widget build(BuildContext context) {
    // Listen for "Take a Tour" trigger from settings.
    ref.listen(tourTriggerProvider, (prev, next) {
      if (next) {
        ref.read(tourTriggerProvider.notifier).reset();
        _ensureAllTabsMountedThenStart();
      }
    });

    // Auto-start the tour for first-time users, once.
    if (!_checkedFirstRun) {
      _checkedFirstRun = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final userId = ref.read(currentUserProvider)?.id;
        if (userId == null) return;
        final hasCompleted = ref
            .read(tourStorageServiceProvider)
            .hasCompletedTour(userId);
        if (!hasCompleted) _ensureAllTabsMountedThenStart();
      });
    }

    final theme = Theme.of(context);
    final l10n = context.l10n;

    // Back on another tab's first screen returns to Home before leaving the
    // app. A tab's own stack pops first: its navigator handles back before
    // this scope sees it.
    return PopScope(
      canPop: _shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTab(0);
      },
      child: Scaffold(
        body: _shell,
        bottomNavigationBar: TourItem(
          tabIndex: null,
          order: 999,
          title: l10n.tourNavigationTitle,
          description: l10n.tourNavigationBody,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: theme.colorScheme.outlineVariant,
                  width: 0.5,
                ),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _shell.currentIndex,
              onDestinationSelected: _goTab,
              backgroundColor: theme.colorScheme.surface,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home),
                  label: l10n.tabHome,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.checklist_outlined),
                  selectedIcon: const Icon(Icons.checklist),
                  label: l10n.tabTodos,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.person_outlined),
                  selectedIcon: const Icon(Icons.person),
                  label: l10n.tabProfile,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.settings_outlined),
                  selectedIcon: const Icon(Icons.settings),
                  label: l10n.tabSettings,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
