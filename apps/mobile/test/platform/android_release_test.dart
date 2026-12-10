import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Android release hardening: manifest, signing and package layout.
///
/// Source-level checks, run from the package root.
void main() {
  group('release hardening', () {
    String read(String p) => File(p).readAsStringSync();

    test('manifest drops the unused permissions and denies backup', () {
      final manifest = read('android/app/src/main/AndroidManifest.xml');
      expect(manifest, isNot(contains('SCHEDULE_EXACT_ALARM')));
      expect(manifest, isNot(contains('RECEIVE_BOOT_COMPLETED')));
      expect(manifest, contains('android:allowBackup="false"'));
    });

    test(
      'release is not signed with debug keys, and the id is not the sample',
      () {
        final gradle = read('android/app/build.gradle.kts');
        expect(
          gradle,
          isNot(
            matches(
              RegExp(r"""(namespace|applicationId) = "com.example.mobile"""),
            ),
          ),
        );
        expect(gradle, isNot(contains('signingConfigs.getByName("debug")')));
        expect(gradle, contains('signingConfigs.getByName("release")'));
        // Fails the build rather than emitting an unsigned release.
        expect(gradle, contains('Release signing is not configured'));
      },
    );

    test('MainActivity lives in the Gradle namespace', () {
      // The manifest names the activity `.MainActivity`, which Android resolves
      // against `namespace`. When the namespace moved and the Kotlin file did
      // not, every launch crashed with ClassNotFoundException.
      final namespace = RegExp(
        r'namespace = "([^"]+)"',
      ).firstMatch(read('android/app/build.gradle.kts'))!.group(1)!;
      final activity = File(
        'android/app/src/main/kotlin/${namespace.replaceAll('.', '/')}/MainActivity.kt',
      );
      expect(
        activity.existsSync(),
        isTrue,
        reason: 'expected ${activity.path}',
      );
      expect(activity.readAsStringSync(), startsWith('package $namespace\n'));
    });

    test('the application-id warning is recorded where it is set', () {
      expect(
        read('android/app/build.gradle.kts'),
        contains('CANNOT be changed'),
      );
    });

    test(
      'keystore material is gitignored and only an example is committed',
      () {
        expect(read('.gitignore'), contains('key.properties'));
        expect(File('android/key.properties.example').existsSync(), isTrue);
        expect(File('android/key.properties').existsSync(), isFalse);
      },
    );
  });
}
