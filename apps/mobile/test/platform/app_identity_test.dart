import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/navigation/app_router.dart';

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

  // CI release builds sign by writing ios/Flutter/Signing.xcconfig. A target
  // setting in project.pbxproj outranks every xcconfig, so a team or profile
  // picked in Xcode's Signing tab would silently override CI's.
  test('iOS signing comes from Signing.xcconfig, not the project', () {
    for (final config in ['Debug', 'Release']) {
      final xcconfig = read('ios/Flutter/$config.xcconfig');
      expect(
        xcconfig.trimRight(),
        endsWith('#include? "Signing.xcconfig"'),
        reason: '$config: the signing include must come last',
      );
    }
    expect(read('.gitignore'), contains('ios/Flutter/Signing.xcconfig'));
    expect(File('ios/Flutter/Signing.xcconfig.example').existsSync(), isTrue);

    // Flutter's project-level default (Debug, Release, Profile) ranks below
    // the target's xcconfig, so Signing.xcconfig still overrides it.
    const projectDefault =
        '"CODE_SIGN_IDENTITY[sdk=iphoneos*]" = "iPhone Developer";';
    final full = read('ios/Runner.xcodeproj/project.pbxproj');
    expect(projectDefault.allMatches(full), hasLength(3));
    final pbxproj = full.replaceAll(projectDefault, '');
    for (final setting in [
      'DEVELOPMENT_TEAM',
      'CODE_SIGN_IDENTITY',
      'PROVISIONING_PROFILE',
    ]) {
      expect(
        pbxproj,
        isNot(contains(setting)),
        reason: 'set $setting in ios/Flutter/Signing.xcconfig instead',
      );
    }
    // Only the RunnerTests target (Debug, Release, Profile) sets a style;
    // it is never archived.
    expect('CODE_SIGN_STYLE = '.allMatches(pbxproj), hasLength(3));
  });

  test('the Dart product name matches the native base name', () {
    expect(
      read('lib/core/constants/app_info.dart'),
      contains("static const String name = '${gradleValue('baseAppName')}';"),
    );
  });

  group('app links', () {
    test('Android claims exactly the link routes, on the configured host', () {
      final manifest = read('android/app/src/main/AndroidManifest.xml');
      final paths = RegExp(
        r'android:path="([^"]+)"',
      ).allMatches(manifest).map((m) => m.group(1)).toList();

      expect(paths, AppRoutes.linkPaths);
      expect(manifest, contains('android:autoVerify="true"'));
      expect(manifest, contains(r'android:host="${deepLinkHost}"'));
      expect(
        read('android/app/build.gradle.kts'),
        contains('dartDefines["DEEP_LINK_HOST"]'),
      );
    });

    test('the web serves the same paths', () {
      final web = read('../web/core/lib/mobile-app-links.ts');
      final paths = RegExp(r'"(/[a-z-]+)"')
          .allMatches(
            RegExp(
              r'MOBILE_APP_LINK_PATHS = \[([^\]]*)\]',
            ).firstMatch(web)!.group(1)!,
          )
          .map((m) => m.group(1))
          .toList();

      expect(paths, AppRoutes.linkPaths);
    });

    test('iOS signs with the associated domain only when a host is set', () {
      // Free Apple accounts cannot have Associated Domains; a build without
      // DEEP_LINK_HOST must not ask for it.
      for (final config in ['Debug', 'Release']) {
        final xcconfig = read('ios/Flutter/$config.xcconfig');
        expect(xcconfig, contains('CODE_SIGN_ENTITLEMENTS=\n'), reason: config);
        expect(
          xcconfig.indexOf('#include? "DartDefines.xcconfig"'),
          greaterThan(xcconfig.indexOf('CODE_SIGN_ENTITLEMENTS=')),
          reason: config,
        );
      }
      expect(
        read('ios/Runner.xcodeproj/project.pbxproj'),
        isNot(contains('CODE_SIGN_ENTITLEMENTS')),
        reason: 'a target-level value would override the xcconfig',
      );

      final scheme = read(
        'ios/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme',
      );
      expect(scheme, contains('DEEP_LINK_HOST=?*)'));
      expect(
        scheme,
        contains('CODE_SIGN_ENTITLEMENTS=Runner/Runner.entitlements'),
      );
      expect(
        read('ios/Runner/Runner.entitlements'),
        contains(r'<string>applinks:$(DEEP_LINK_HOST)</string>'),
      );
    });

    test('Flutter hands incoming links to the router', () {
      expect(
        read('android/app/src/main/AndroidManifest.xml'),
        contains('flutter_deeplinking_enabled'),
      );
      expect(
        read('ios/Runner/Info.plist'),
        contains('<key>FlutterDeepLinkingEnabled</key>\n\t<true/>'),
      );
    });
  });
}
