import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/shared/widgets/state_views.dart';

import '../../helpers/l10n.dart';

/// `AsyncValueView`: the one way screens show loading, error and empty.
void main() {
  Widget host(AsyncValue<List<int>> value, {VoidCallback? onRetry}) =>
      localizedApp(
        home: Scaffold(
          body: AsyncValueView(
            value: value,
            onRetry: onRetry,
            errorTitle: 'Failed to load',
            isEmpty: (items) => items.isEmpty,
            empty: const EmptyView(icon: Icons.inbox, title: 'Nothing here'),
            data: (items) => Text('items: ${items.length}'),
          ),
        ),
      );

  testWidgets('loading shows a progress indicator', (tester) async {
    await tester.pumpWidget(host(const AsyncLoading()));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('data shows the builder', (tester) async {
    await tester.pumpWidget(host(const AsyncData([1, 2])));
    expect(find.text('items: 2'), findsOneWidget);
  });

  testWidgets('empty data shows the empty view', (tester) async {
    await tester.pumpWidget(host(const AsyncData([])));
    expect(find.text('Nothing here'), findsOneWidget);
  });

  testWidgets('an error shows the fixed message and a working retry', (
    tester,
  ) async {
    var retries = 0;
    await tester.pumpWidget(
      host(
        const AsyncError(NetworkFailure(), StackTrace.empty),
        onRetry: () => retries++,
      ),
    );

    expect(find.text('Failed to load'), findsOneWidget);
    expect(find.textContaining('Could not reach the server'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });

  testWidgets('a raw exception never reaches the screen', (tester) async {
    await tester.pumpWidget(
      host(AsyncError(StateError('db host pg-7 refused'), StackTrace.empty)),
    );
    expect(find.textContaining('pg-7'), findsNothing);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('a refresh keeps the previous data on screen', (tester) async {
    var calls = 0;
    final items = FutureProvider<List<int>>((ref) async {
      calls++;
      return calls == 1 ? [1, 2, 3] : Completer<List<int>>().future;
    });
    final container = ProviderContainer();
    await container.read(items.future);
    container.invalidate(items);

    final refreshing = container.read(items);
    expect(refreshing.isLoading, isTrue);

    await tester.pumpWidget(host(refreshing));
    expect(find.text('items: 3'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // Before the test ends, not in tearDown: the pending refresh holds a
    // timer that the widget-test binding checks for.
    container.dispose();
  });
}
