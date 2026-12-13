import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/features/app_update/data/repositories/app_update_repository_impl.dart';
import 'package:mobile/features/app_update/domain/entities/app_version.dart';
import 'package:mobile/features/app_update/domain/entities/update_status.dart';
import 'package:mobile/features/app_update/domain/entities/version_policy.dart';
import 'package:mobile/features/app_update/presentation/providers/update_status_provider.dart';

import '../fake_app_update_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeAppUpdateRepository repository;
  late DateTime clock;

  setUp(() {
    repository = FakeAppUpdateRepository();
    clock = DateTime(2026);
    UpdateStatusController.now = () => clock;
  });

  tearDown(() => UpdateStatusController.now = DateTime.now);

  ProviderContainer container({String installed = '1.0.0'}) {
    final c = ProviderContainer(
      overrides: [
        appUpdateRepositoryProvider.overrideWithValue(repository),
        installedAppVersionProvider.overrideWithValue(
          AppVersion.tryParse(installed),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('starts up to date, then checks at once', () async {
    repository.policy = const VersionPolicy(
      minimumVersion: AppVersion(1, 1, 0),
    );
    final c = container();

    expect(c.read(updateStatusControllerProvider), isA<UpToDate>());
    await pumpEventQueue();

    expect(repository.fetches, 1);
    expect(c.read(updateStatusControllerProvider), isA<UpdateRequired>());
    expect(c.read(updateRequiredProvider), isTrue);
  });

  test('a failed check never blocks', () async {
    repository.error = const NetworkFailure();
    final c = container();
    c.read(updateStatusControllerProvider);
    await pumpEventQueue();

    expect(c.read(updateStatusControllerProvider), isA<UpToDate>());
  });

  test('a failed check keeps a known block in place', () async {
    repository.policy = const VersionPolicy(
      minimumVersion: AppVersion(1, 1, 0),
    );
    final c = container();
    c.read(updateStatusControllerProvider);
    await pumpEventQueue();

    repository.error = const NetworkFailure();
    await c.read(updateStatusControllerProvider.notifier).check(force: true);

    expect(c.read(updateRequiredProvider), isTrue);
  });

  test('rechecks at most once per interval after a success', () async {
    final c = container();
    c.read(updateStatusControllerProvider);
    await pumpEventQueue();
    final controller = c.read(updateStatusControllerProvider.notifier);

    await controller.check();
    expect(repository.fetches, 1, reason: 'too soon');

    clock = clock.add(UpdateStatusController.recheckInterval);
    repository.policy = const VersionPolicy(latestVersion: AppVersion(1, 2, 0));
    await controller.check();

    expect(repository.fetches, 2);
    expect(c.read(updateStatusControllerProvider), isA<UpdateAvailable>());
  });

  test('after a failure, the next resume tries again at once', () async {
    repository.error = const NetworkFailure();
    final c = container();
    c.read(updateStatusControllerProvider);
    await pumpEventQueue();

    repository.error = null;
    await c.read(updateStatusControllerProvider.notifier).check();

    expect(repository.fetches, 2);
  });

  testWidgets('returning to the foreground checks again', (tester) async {
    final c = container();
    c.read(updateStatusControllerProvider);
    await tester.pump();
    expect(repository.fetches, 1);

    clock = clock.add(UpdateStatusController.recheckInterval);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(repository.fetches, 2);
  });

  group('the optional prompt', () {
    const available = UpdateAvailable(latestVersion: AppVersion(1, 2, 0));

    test('is offered until that version is put off', () async {
      final controller = container().read(
        updateStatusControllerProvider.notifier,
      );
      expect(controller.shouldPrompt(available), isTrue);

      await controller.dismiss(available);

      expect(repository.dismissed, const AppVersion(1, 2, 0));
      expect(controller.shouldPrompt(available), isFalse);
    });

    test('returns for a newer version', () {
      repository.dismissed = const AppVersion(1, 1, 0);
      final controller = container().read(
        updateStatusControllerProvider.notifier,
      );
      expect(controller.shouldPrompt(available), isTrue);
    });
  });
}
