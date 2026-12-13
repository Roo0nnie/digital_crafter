import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/config/app_config.dart';

const _valid = ConfigValues(
  appEnv: 'prod',
  appName: 'Shop',
  apiBaseUrl: 'https://api.shop.test/api',
  apiVersion: 'v1',
  sentryEnabled: 'true',
  sentryDsn: 'https://key@o1.ingest.sentry.io/2',
  posthogEnabled: 'true',
  posthogProjectToken: 'phc_abc',
  posthogHost: 'https://eu.i.posthog.com',
);

ConfigValues _with({
  String? appEnv,
  String? appIdSuffix,
  String? apiBaseUrl,
  String? apiVersion,
  String? sentryEnabled,
  String? sentryDsn,
  String? posthogEnabled,
  String? posthogProjectToken,
  String? posthogHost,
}) => ConfigValues(
  appEnv: appEnv ?? _valid.appEnv,
  appName: _valid.appName,
  appIdSuffix: appIdSuffix ?? _valid.appIdSuffix,
  apiBaseUrl: apiBaseUrl ?? _valid.apiBaseUrl,
  apiVersion: apiVersion ?? _valid.apiVersion,
  sentryEnabled: sentryEnabled ?? _valid.sentryEnabled,
  sentryDsn: sentryDsn ?? _valid.sentryDsn,
  posthogEnabled: posthogEnabled ?? _valid.posthogEnabled,
  posthogProjectToken: posthogProjectToken ?? _valid.posthogProjectToken,
  posthogHost: posthogHost ?? _valid.posthogHost,
);

List<String> _problems(ConfigValues values, {bool release = true}) =>
    AppConfig.validate(values, release: release);

void main() {
  group('AppConfig.validate', () {
    test('a complete prod release config passes', () {
      expect(_problems(_valid), isEmpty);
    });

    test('no defines at all is a valid dev debug build', () {
      expect(_problems(const ConfigValues(), release: false), isEmpty);
    });

    test('no defines at all is not a valid release build', () {
      expect(
        _problems(const ConfigValues()),
        contains(contains('API_BASE_URL is required')),
      );
    });

    test('lists every problem at once', () {
      final problems = _problems(
        _with(appEnv: 'production', apiVersion: '1', sentryEnabled: 'yes'),
      );
      expect(problems, hasLength(3));
    });

    test('rejects an unknown APP_ENV', () {
      expect(_problems(_with(appEnv: 'qa')), [contains('APP_ENV')]);
    });

    test('staging needs a URL even in debug', () {
      expect(
        _problems(_with(appEnv: 'staging', apiBaseUrl: ''), release: false),
        [contains('API_BASE_URL is required')],
      );
    });

    test('prod and release builds need https', () {
      final http = _with(apiBaseUrl: 'http://api.shop.test/api');
      expect(_problems(http), [contains('https://')]);
      expect(_problems(http, release: false), [contains('https://')]);
      expect(
        _problems(
          _with(appEnv: 'staging', apiBaseUrl: 'http://10.0.2.2:3000/api'),
          release: false,
        ),
        isEmpty,
      );
    });

    test('rejects a malformed URL and a trailing slash', () {
      expect(_problems(_with(apiBaseUrl: 'api.shop.test')), hasLength(1));
      expect(_problems(_with(apiBaseUrl: 'https://api.shop.test/api/')), [
        contains('must not end with "/"'),
      ]);
    });

    test('prod must not carry an app id suffix', () {
      expect(_problems(_with(appIdSuffix: '.dev')), [contains('prod')]);
      expect(
        _problems(_with(appEnv: 'staging', appIdSuffix: '.staging')),
        isEmpty,
      );
    });

    test('rejects a malformed app id suffix', () {
      expect(_problems(_with(appEnv: 'dev', appIdSuffix: 'dev')), [
        contains('APP_ID_SUFFIX'),
      ]);
    });

    test('a switch that is on without its credential is a problem', () {
      expect(_problems(_with(sentryDsn: '')), [
        contains('SENTRY_DSN is empty'),
      ]);
      expect(_problems(_with(posthogProjectToken: '')), [
        contains('POSTHOG_PROJECT_TOKEN is empty'),
      ]);
    });

    test('a credential without its switch stays off and is fine', () {
      expect(_problems(_with(sentryEnabled: 'false')), isEmpty);
    });

    test('a misspelled boolean is caught, not read as false', () {
      expect(_problems(_with(posthogEnabled: 'ture')), [
        contains('POSTHOG_ENABLED must be true or false'),
      ]);
    });

    test('never echoes the Sentry DSN', () {
      const dsn = 'http://secret@o1.ingest.sentry.io/2';
      final problems = _problems(_with(sentryDsn: dsn));
      expect(problems, hasLength(1));
      expect(problems.single, isNot(contains('secret')));
    });

    test('DEEP_LINK_HOST is a bare host name when set', () {
      expect(
        _problems(
          const ConfigValues(deepLinkHost: 'app.shop.test'),
          release: false,
        ),
        isEmpty,
      );
      for (final bad in [
        'https://app.shop.test',
        'app.shop.test/x',
        'App.Shop.test',
        'localhost',
      ]) {
        expect(_problems(ConfigValues(deepLinkHost: bad), release: false), [
          contains('DEEP_LINK_HOST'),
        ], reason: bad);
      }
    });

    test('checks the PostHog token and host shape', () {
      expect(_problems(_with(posthogProjectToken: 'abc')), hasLength(1));
      expect(_problems(_with(posthogHost: 'http://eu.i.posthog.com')), [
        contains('POSTHOG_HOST'),
      ]);
    });
  });

  group('committed config files', () {
    final files = Directory('config')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();

    Map<String, Object?> decode(File f) =>
        jsonDecode(f.readAsStringSync()) as Map<String, Object?>;

    test('dev, staging and prod are all present', () {
      final names = files.map((f) => f.uri.pathSegments.last).toSet();
      expect(
        names,
        containsAll(['dev.json', 'staging.example.json', 'prod.example.json']),
      );
    });

    test('every file uses exactly the known keys', () {
      for (final file in files) {
        expect(decode(file).keys.toSet(), ConfigValues.keys, reason: file.path);
      }
    });

    test('every file is valid for the builds it is meant for', () {
      for (final file in files) {
        final values = ConfigValues.fromMap(decode(file));
        // dev.json is for debug runs against the local backend; the others
        // are templates for release builds.
        final release = values.appEnv != 'dev';
        expect(
          AppConfig.validate(values, release: release),
          isEmpty,
          reason: file.path,
        );
      }
    });

    test('the filled staging and prod files are gitignored', () {
      final ignore = File('.gitignore').readAsStringSync();
      expect(ignore, contains('config/staging.json'));
      expect(ignore, contains('config/prod.json'));
    });

    test('config is not bundled as a Flutter asset', () {
      expect(
        File('pubspec.yaml').readAsStringSync(),
        isNot(contains('config/')),
      );
    });
  });
}
