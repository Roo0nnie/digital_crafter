import 'package:flutter/foundation.dart';

/// Which backend and app identity a build targets.
enum AppEnv {
  dev('development'),
  staging('staging'),
  prod('production');

  const AppEnv(this.label);

  /// The name monitoring tools expect, e.g. Sentry's `environment`.
  final String label;

  static AppEnv? tryParse(String value) {
    for (final env in values) {
      if (env.name == value) return env;
    }
    return null;
  }
}

/// Every build-time value the app reads, as the raw strings the build passed.
///
/// Builds pass them with `--dart-define-from-file=config/<env>.json` (see
/// `config/README.md`). The fields stay strings, booleans included, so that
/// [AppConfig.validate] can reject a typo such as `"ture"` instead of reading
/// it as `false` the way `bool.fromEnvironment` would.
@immutable
class ConfigValues {
  const ConfigValues({
    this.appEnv = '',
    this.appName = '',
    this.appIdSuffix = '',
    this.deepLinkHost = '',
    this.apiBaseUrl = '',
    this.apiVersion = '',
    this.sentryEnabled = '',
    this.sentryDsn = '',
    this.sentryEnvironment = '',
    this.posthogEnabled = '',
    this.posthogProjectToken = '',
    this.posthogHost = '',
  });

  /// The values compiled into this build.
  static const current = ConfigValues(
    appEnv: String.fromEnvironment('APP_ENV'),
    appName: String.fromEnvironment('APP_NAME'),
    appIdSuffix: String.fromEnvironment('APP_ID_SUFFIX'),
    deepLinkHost: String.fromEnvironment('DEEP_LINK_HOST'),
    apiBaseUrl: String.fromEnvironment('API_BASE_URL'),
    apiVersion: String.fromEnvironment('API_VERSION'),
    sentryEnabled: String.fromEnvironment('SENTRY_ENABLED'),
    sentryDsn: String.fromEnvironment('SENTRY_DSN'),
    sentryEnvironment: String.fromEnvironment('SENTRY_ENVIRONMENT'),
    posthogEnabled: String.fromEnvironment('POSTHOG_ENABLED'),
    posthogProjectToken: String.fromEnvironment('POSTHOG_PROJECT_TOKEN'),
    posthogHost: String.fromEnvironment('POSTHOG_HOST'),
  );

  /// The keys a config file may contain. Anything else is a typo.
  static const keys = {
    'APP_ENV',
    'APP_NAME',
    'APP_ID_SUFFIX',
    'DEEP_LINK_HOST',
    'API_BASE_URL',
    'API_VERSION',
    'SENTRY_ENABLED',
    'SENTRY_DSN',
    'SENTRY_ENVIRONMENT',
    'POSTHOG_ENABLED',
    'POSTHOG_PROJECT_TOKEN',
    'POSTHOG_HOST',
  };

  /// Reads a decoded config file, the way the Flutter tool turns each JSON
  /// value into a define string.
  factory ConfigValues.fromMap(Map<String, Object?> map) {
    String v(String key) => map[key]?.toString() ?? '';
    return ConfigValues(
      appEnv: v('APP_ENV'),
      appName: v('APP_NAME'),
      appIdSuffix: v('APP_ID_SUFFIX'),
      deepLinkHost: v('DEEP_LINK_HOST'),
      apiBaseUrl: v('API_BASE_URL'),
      apiVersion: v('API_VERSION'),
      sentryEnabled: v('SENTRY_ENABLED'),
      sentryDsn: v('SENTRY_DSN'),
      sentryEnvironment: v('SENTRY_ENVIRONMENT'),
      posthogEnabled: v('POSTHOG_ENABLED'),
      posthogProjectToken: v('POSTHOG_PROJECT_TOKEN'),
      posthogHost: v('POSTHOG_HOST'),
    );
  }

  final String appEnv;
  final String appName;
  final String appIdSuffix;
  final String deepLinkHost;
  final String apiBaseUrl;
  final String apiVersion;
  final String sentryEnabled;
  final String sentryDsn;
  final String sentryEnvironment;
  final String posthogEnabled;
  final String posthogProjectToken;
  final String posthogHost;
}

/// Thrown at startup when the build's configuration is wrong. Lists every
/// problem at once, so one rebuild fixes them all.
class ConfigError extends Error {
  ConfigError(this.problems);

  final List<String> problems;

  @override
  String toString() =>
      'Invalid build configuration:\n'
      '${problems.map((p) => '  - $p').join('\n')}\n'
      'Fix the --dart-define-from-file config (see apps/mobile/config/README.md).';
}

/// The build's environment, and the check that its configuration makes sense.
///
/// `main()` calls [ensureValid] before anything else. A misconfigured build
/// then stops on its first launch with a list of what is wrong, instead of
/// talking to the wrong server or silently dropping crash reports.
class AppConfig {
  AppConfig._();

  /// Defaults to [AppEnv.dev], so `flutter run` with no flags still works.
  static AppEnv get env =>
      AppEnv.tryParse(ConfigValues.current.appEnv) ?? AppEnv.dev;

  static void ensureValid() {
    final problems = validate(ConfigValues.current, release: kReleaseMode);
    if (problems.isNotEmpty) throw ConfigError(problems);
  }

  static final _apiVersion = RegExp(r'^v\d+$');
  static final _idSuffix = RegExp(r'^(\.[a-z][a-z0-9_]*)*$');
  static final _host = RegExp(
    r'^(?=.{1,253}$)([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$',
  );

  /// Every problem with [values], or none. [release] is whether this is a
  /// release build: those deny cleartext traffic and have no local fallback.
  static List<String> validate(ConfigValues values, {required bool release}) {
    final problems = <String>[];
    final env = values.appEnv.isEmpty
        ? AppEnv.dev
        : AppEnv.tryParse(values.appEnv);

    if (env == null) {
      problems.add(
        'APP_ENV must be dev, staging or prod, got "${values.appEnv}".',
      );
    }

    if (!_idSuffix.hasMatch(values.appIdSuffix)) {
      problems.add(
        'APP_ID_SUFFIX must be empty or like ".dev", got '
        '"${values.appIdSuffix}".',
      );
    } else if (env == AppEnv.prod && values.appIdSuffix.isNotEmpty) {
      problems.add(
        'APP_ID_SUFFIX must be empty for prod: the store app id has no '
        'suffix, got "${values.appIdSuffix}".',
      );
    }

    final host = values.deepLinkHost;
    if (host.isNotEmpty && !_host.hasMatch(host)) {
      problems.add(
        'DEEP_LINK_HOST must be a bare lowercase host name like '
        '"app.example.com" (no scheme, port or path), got "$host".',
      );
    }

    final url = values.apiBaseUrl;
    if (url.isEmpty) {
      if (release || (env != null && env != AppEnv.dev)) {
        problems.add(
          'API_BASE_URL is required for staging, prod and every release '
          'build. Only a dev debug build falls back to the local backend.',
        );
      }
    } else {
      final uri = Uri.tryParse(url);
      final httpsRequired = release || env == AppEnv.prod;
      if (uri == null ||
          !(uri.isScheme('https') || uri.isScheme('http')) ||
          uri.host.isEmpty) {
        problems.add('API_BASE_URL must be an http(s) URL, got "$url".');
      } else if (httpsRequired && !uri.isScheme('https')) {
        problems.add(
          'API_BASE_URL must use https:// for prod and release builds '
          '(release builds deny cleartext traffic), got "$url".',
        );
      } else if (url.endsWith('/')) {
        problems.add('API_BASE_URL must not end with "/", got "$url".');
      }
    }

    if (values.apiVersion.isNotEmpty &&
        !_apiVersion.hasMatch(values.apiVersion)) {
      problems.add(
        'API_VERSION must look like "v1", got "${values.apiVersion}".',
      );
    }

    _checkService(
      problems,
      name: 'SENTRY',
      enabled: values.sentryEnabled,
      credentialKey: 'SENTRY_DSN',
      credential: values.sentryDsn,
      // Never echo the DSN: it is a write credential.
      credentialValid: (dsn) {
        final uri = Uri.tryParse(dsn);
        return uri != null && uri.isScheme('https') && uri.host.isNotEmpty;
      },
      credentialRule: 'an https:// DSN',
    );
    _checkService(
      problems,
      name: 'POSTHOG',
      enabled: values.posthogEnabled,
      credentialKey: 'POSTHOG_PROJECT_TOKEN',
      credential: values.posthogProjectToken,
      credentialValid: (token) => token.startsWith('phc_'),
      credentialRule: 'a project token starting with "phc_"',
    );

    final posthogHost = values.posthogHost;
    if (posthogHost.isNotEmpty) {
      final uri = Uri.tryParse(posthogHost);
      if (uri == null || !uri.isScheme('https') || uri.host.isEmpty) {
        problems.add(
          'POSTHOG_HOST must be an https:// URL, got "$posthogHost".',
        );
      }
    }

    return problems;
  }

  static void _checkService(
    List<String> problems, {
    required String name,
    required String enabled,
    required String credentialKey,
    required String credential,
    required bool Function(String) credentialValid,
    required String credentialRule,
  }) {
    final flag = '${name}_ENABLED';
    if (!const {'', 'true', 'false'}.contains(enabled)) {
      problems.add('$flag must be true or false, got "$enabled".');
      return;
    }
    if (enabled == 'true' && credential.isEmpty) {
      problems.add('$flag is true but $credentialKey is empty.');
    }
    if (credential.isNotEmpty && !credentialValid(credential)) {
      problems.add('$credentialKey must be $credentialRule.');
    }
  }
}
