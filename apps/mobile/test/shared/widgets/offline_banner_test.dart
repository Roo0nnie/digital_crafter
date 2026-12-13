import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/services/connectivity/connectivity_provider.dart';
import 'package:mobile/shared/widgets/offline_banner.dart';
import 'package:mobile/shared/widgets/state_views.dart';

import '../../helpers/l10n.dart';

void main() {
  late StreamController<bool> online;

  setUp(() => online = StreamController<bool>());
  // Not awaited: close() completes only once a listener drains the stream,
  // and a screen that never reads connectivity never listens.
  tearDown(() => unawaited(online.close()));

  Future<void> pump(WidgetTester tester, Widget home) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [isOnlineProvider.overrideWith((ref) => online.stream)],
        child: localizedApp(home: home),
      ),
    );
  }

  Future<void> setOnline(WidgetTester tester, bool value) async {
    online.add(value);
    await tester.pumpAndSettle();
  }

  group('OfflineBanner', () {
    testWidgets('shows only while offline', (tester) async {
      await pump(tester, const OfflineBanner(child: Text('screen')));
      await setOnline(tester, true);
      expect(find.text(en.offlineBanner), findsNothing);
      expect(find.text('screen'), findsOneWidget);

      await setOnline(tester, false);
      expect(find.text(en.offlineBanner), findsOneWidget);
      expect(find.text('screen'), findsOneWidget);

      await setOnline(tester, true);
      expect(find.text(en.offlineBanner), findsNothing);
    });

    testWidgets('shows nothing before the first reading', (tester) async {
      await pump(tester, const OfflineBanner(child: Text('screen')));
      await tester.pumpAndSettle();
      expect(find.text(en.offlineBanner), findsNothing);
    });
  });

  group('ErrorView', () {
    testWidgets('a connection failure retries when the network returns', (
      tester,
    ) async {
      var retries = 0;
      await pump(
        tester,
        Scaffold(
          body: ErrorView(
            error: const NetworkFailure(),
            onRetry: () => retries++,
          ),
        ),
      );
      await setOnline(tester, false);
      expect(retries, 0);

      await setOnline(tester, true);
      expect(retries, 1);

      // Staying online is not another reconnect.
      await setOnline(tester, true);
      expect(retries, 1);
    });

    testWidgets('a server failure does not retry on reconnect', (tester) async {
      var retries = 0;
      await pump(
        tester,
        Scaffold(
          body: ErrorView(
            error: const ServerFailure(statusCode: 500),
            onRetry: () => retries++,
          ),
        ),
      );
      await setOnline(tester, false);
      await setOnline(tester, true);
      expect(retries, 0);
    });
  });
}
