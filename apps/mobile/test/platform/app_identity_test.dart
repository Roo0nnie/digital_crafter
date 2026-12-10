import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The app's identity (bundle id, display name) per environment, on both
/// platforms. See config/README.md.
///
/// Source-level checks, run from the package root. iOS cannot be built on
/// every machine, so these are what keep its wiring from silently breaking.
void main() {
  // Normalised, so a Windows checkout with autocrlf reads the same.
  String read(String p) => File(p).readAsStringSync().replaceAll('\r\n', '\n');

  String gradleValue(String name) => RegExp(
    'val $name = "([^"]+)"',
  ).firstMatch(read('android/app/build.gradle.kts'))!.group(1)!;

  test('Android and iOS share one base bundle id', () {
    final id = gradleValue('baseApplicationId');
    final pbxproj = read('ios/Runner.xcodeproj/project.pbxproj');

    // Runner: Debug, Release, Profile.
    expect(
      'PRODUCT_BUNDLE_IDENTIFIER = "$id\$(APP_ID_SUFFIX)";'.allMatches(pbxproj),
      hasLength(3),
    );
    expect(
      'PRODUCT_BUNDLE_IDENTIFIER = $id.RunnerTests;'.allMatches(pbxproj),
      hasLength(3),
    );
  });

  test('Android and iOS share one base app name', () {
    final name = gradleValue('baseAppName');
    for (final config in ['Debug', 'Release']) {
      expect(
        read('ios/Flutter/$config.xcconfig'),
        contains('APP_NAME=$name\n'),
        reason: config,
      );
    }
  });

  test('iOS reads the environment values written by the scheme', () {
    for (final config in ['Debug', 'Release']) {
      final xcconfig = read('ios/Flutter/$config.xcconfig');
      // The include comes after the defaults, so its values win.
      expect(
        xcconfig.indexOf('#include? "DartDefines.xcconfig"'),
        greaterThan(xcconfig.indexOf('APP_ID_SUFFIX=')),
        reason: config,
      );
    }

    final scheme = read(
      'ios/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme',
    );
    expect(scheme, contains('Write App Identity From Dart Defines'));
    expect(scheme, contains('Flutter/DartDefines.xcconfig'));
    expect(read('.gitignore'), contains('ios/Flutter/DartDefines.xcconfig'));

    expect(
      read('ios/Runner/Info.plist'),
      contains(
        '<key>CFBundleDisplayName</key>\n\t<string>\$(APP_NAME)</string>',
      ),
    );
  });

  test('the Dart product name matches the native base name', () {
    expect(
      read('lib/core/constants/app_info.dart'),
      contains("static const String name = '${gradleValue('baseAppName')}';"),
    );
  });
}
