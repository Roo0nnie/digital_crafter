import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/constants/app_info.dart';
import 'package:mobile/core/constants/sentry_constants.dart';

void main() {
  // Release builds pass APP_VERSION / APP_BUILD_NUMBER from the pubspec
  // (scripts/build-release.mjs). The defaults are what every other build
  // reports, so they must not drift from the pubspec either: the update check
  // and crash reports both read them.
  test('the version defaults match pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$',
      multiLine: true,
    ).firstMatch(pubspec);

    expect(version, isNotNull, reason: 'pubspec version must be X.Y.Z+N');
    expect(AppInfo.version, version!.group(1));
    expect(AppInfo.buildNumber, version.group(2));
    expect(
      SentryConstants.release,
      'mobile@${version.group(1)}+${version.group(2)}',
    );
  });
}
