import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/app_update/data/repositories/app_update_repository_impl.dart';
import 'package:mobile/features/app_update/domain/entities/app_version.dart';
import 'package:mobile/features/app_update/domain/entities/version_policy.dart';
import 'package:mobile/features/app_update/presentation/providers/update_status_provider.dart';
import 'package:mobile/features/app_update/presentation/screens/update_required_screen.dart';
import 'package:mobile/features/app_update/presentation/widgets/update_prompt.dart';

import '../../../helpers/l10n.dart';
import '../fake_app_update_repository.dart';

void main() {
  const storeUrl = 'https://store.test/app';

  late FakeAppUpdateRepository repository;
  late List<Uri> opened;
  late bool launchSucceeds;

  setUp(() {
    repository = FakeAppUpdateRepository();
    opened = [];
    launchSucceeds = true;
  });

  Future<void> pump(WidgetTester tester, Widget home) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appUpdateRepositoryProvider.overrideWithValue(repository),
          installedAppVersionProvider.overrideWithValue(
            const AppVersion(1, 0, 0),
          ),
          storeLauncherProvider.overrideWithValue((url) async {
            opened.add(url);
            return launchSucceeds;
          }),
        ],
        child: localizedApp(home: home),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('UpdateRequiredScreen', () {
    setUp(() {
      repository.policy = const VersionPolicy(
        minimumVersion: AppVersion(2, 0, 0),
        storeUrl: storeUrl,
      );
    });

    testWidgets('opens the store listing', (tester) async {
      await pump(tester, const UpdateRequiredScreen());

      expect(find.text(en.updateRequiredTitle), findsOneWidget);
      expect(find.text(en.updateRequiredBody), findsOneWidget);
      await tester.tap(find.text(en.updateAction));
      await tester.pump();

      expect(opened, [Uri.parse(storeUrl)]);
    });

    testWidgets('says so when the store cannot be opened', (tester) async {
      launchSucceeds = false;
      await pump(tester, const UpdateRequiredScreen());

      await tester.tap(find.text(en.updateAction));
      await tester.pump();

      expect(find.text(en.updateStoreOpenFailed), findsOneWidget);
    });

    testWidgets('without a store link, points to the store in words', (
      tester,
    ) async {
      repository.policy = const VersionPolicy(
        minimumVersion: AppVersion(2, 0, 0),
      );
      await pump(tester, const UpdateRequiredScreen());

      expect(find.text(en.updateRequiredBodyNoStore), findsOneWidget);
      expect(find.text(en.updateAction), findsNothing);
    });
  });

  group('UpdatePrompt', () {
    const shell = UpdatePrompt(child: Scaffold(body: Text('shell')));

    setUp(() {
      repository.policy = const VersionPolicy(
        latestVersion: AppVersion(1, 2, 0),
        storeUrl: storeUrl,
      );
    });

    testWidgets('offers a newer version', (tester) async {
      await pump(tester, shell);

      expect(find.text(en.updateAvailableTitle), findsOneWidget);
      expect(find.text(en.updateAvailableBody('1.2.0')), findsOneWidget);
    });

    testWidgets('"Later" puts that version off', (tester) async {
      await pump(tester, shell);

      await tester.tap(find.text(en.updateLater));
      await tester.pumpAndSettle();

      expect(find.text(en.updateAvailableTitle), findsNothing);
      expect(repository.dismissed, const AppVersion(1, 2, 0));
      expect(opened, isEmpty);
    });

    testWidgets('"Update" opens the store without putting it off', (
      tester,
    ) async {
      await pump(tester, shell);

      await tester.tap(find.text(en.updateAction));
      await tester.pumpAndSettle();

      expect(opened, [Uri.parse(storeUrl)]);
      expect(repository.dismissed, isNull);
    });

    testWidgets('a put-off version is not offered again', (tester) async {
      repository.dismissed = const AppVersion(1, 2, 0);
      await pump(tester, shell);

      expect(find.text('shell'), findsOneWidget);
      expect(find.text(en.updateAvailableTitle), findsNothing);
    });

    testWidgets('nothing is offered when up to date', (tester) async {
      repository.policy = const VersionPolicy(
        latestVersion: AppVersion(1, 0, 0),
      );
      await pump(tester, shell);

      expect(find.text(en.updateAvailableTitle), findsNothing);
    });
  });
}
