/// The product's name and the running build's version.
///
/// `scripts/rename.mjs` rewrites [name] together with the bundle id and the
/// native app names, so there is one place to look. The launcher label per
/// environment (`<name> Dev`) comes from APP_NAME in `config/<env>.json`.
class AppInfo {
  AppInfo._();

  static const String name = 'Turbo Template';

  /// App version, from `pubspec.yaml`'s `version:` field.
  ///
  /// Dart cannot read `pubspec.yaml` at runtime and the Flutter tool does not
  /// pass `--build-name` to Dart, so `scripts/build-release.mjs` passes the
  /// pubspec version as `APP_VERSION`. The default covers `flutter run`;
  /// `test/core/constants/app_info_test.dart` keeps it equal to the pubspec,
  /// so bumping one without the other fails CI.
  static const String version = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.0',
  );

  /// Build number, the `+N` suffix of `pubspec.yaml`'s `version:`, passed as
  /// `APP_BUILD_NUMBER` the same way.
  static const String buildNumber = String.fromEnvironment(
    'APP_BUILD_NUMBER',
    defaultValue: '1',
  );
}
