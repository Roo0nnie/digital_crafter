import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/app_update/domain/entities/app_version.dart';
import 'package:mobile/features/app_update/domain/entities/update_status.dart';
import 'package:mobile/features/app_update/domain/entities/version_policy.dart';

void main() {
  group('AppVersion.tryParse', () {
    test('reads major.minor.patch and drops a build suffix', () {
      expect(AppVersion.tryParse('1.2.3'), const AppVersion(1, 2, 3));
      expect(AppVersion.tryParse('1.2.3+45'), const AppVersion(1, 2, 3));
      expect(AppVersion.tryParse(' 10.0.7 '), const AppVersion(10, 0, 7));
    });

    test('rejects anything else', () {
      for (final value in [
        null,
        '',
        '1.2',
        '1.2.3.4',
        'v1.2.3',
        '1.2.x',
        '1.2.3-beta',
        '1..3',
      ]) {
        expect(AppVersion.tryParse(value), isNull, reason: '$value');
      }
    });
  });

  test('versions compare by number, not as text', () {
    expect(const AppVersion(1, 9, 0) < const AppVersion(1, 10, 0), isTrue);
    expect(const AppVersion(2, 0, 0) < const AppVersion(1, 99, 99), isFalse);
    expect(const AppVersion(1, 0, 1) < const AppVersion(1, 0, 1), isFalse);
    expect(const AppVersion(1, 0, 1).toString(), '1.0.1');
  });

  group('UpdateStatus.evaluate', () {
    UpdateStatus evaluate(
      String current, {
      String? minimum,
      String? latest,
      String? storeUrl,
    }) => UpdateStatus.evaluate(
      current: AppVersion.tryParse(current),
      policy: VersionPolicy(
        minimumVersion: AppVersion.tryParse(minimum),
        latestVersion: AppVersion.tryParse(latest),
        storeUrl: storeUrl,
      ),
    );

    test('no policy means up to date', () {
      expect(evaluate('1.0.0'), isA<UpToDate>());
    });

    test('below the minimum requires an update, with the store link', () {
      final status = evaluate(
        '1.0.0',
        minimum: '1.1.0',
        latest: '1.2.0',
        storeUrl: 'https://store.test/app',
      );
      expect(status, isA<UpdateRequired>());
      status as UpdateRequired;
      expect(status.minimumVersion, const AppVersion(1, 1, 0));
      expect(status.storeUrl, 'https://store.test/app');
    });

    test('at the minimum but below the latest offers an update', () {
      final status = evaluate('1.1.0', minimum: '1.1.0', latest: '1.2.0');
      expect(status, isA<UpdateAvailable>());
      expect(
        (status as UpdateAvailable).latestVersion,
        const AppVersion(1, 2, 0),
      );
    });

    test('at or above the latest is up to date', () {
      expect(
        evaluate('1.2.0', minimum: '1.0.0', latest: '1.2.0'),
        isA<UpToDate>(),
      );
      expect(evaluate('1.3.0', latest: '1.2.0'), isA<UpToDate>());
    });

    test('a build that cannot name its version is never blocked', () {
      expect(
        UpdateStatus.evaluate(
          current: null,
          policy: const VersionPolicy(minimumVersion: AppVersion(9, 0, 0)),
        ),
        isA<UpToDate>(),
      );
    });
  });
}
