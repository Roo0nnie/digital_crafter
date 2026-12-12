import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/config/app_config.dart';

/// Checks one config file the way a release build will read it, before the
/// build: `scripts/build-release.mjs` runs this with RELEASE_CONFIG set to
/// `config/<env>.json` and RELEASE_ENV to the environment it builds for.
///
/// staging.json and prod.json are gitignored (CI writes them from secrets),
/// so the committed-file tests in app_config_test.dart never see them, and
/// without this a typo would surface only when the store build first opens.
///
/// Skipped in a normal `flutter test` run.
void main() {
  final path = Platform.environment['RELEASE_CONFIG'];
  final expectedEnv = Platform.environment['RELEASE_ENV'];
  final skip = path == null
      ? 'RELEASE_CONFIG is not set; run by scripts/build-release.mjs'
      : null;

  test('the release config is valid', skip: skip, () {
    final file = File(path!);
    expect(file.existsSync(), isTrue, reason: '$path does not exist');

    final Object? decoded;
    try {
      decoded = jsonDecode(file.readAsStringSync());
    } on FormatException catch (e) {
      // The message holds the offending text, which may be a credential.
      fail('$path is not valid JSON (at offset ${e.offset}).');
    }
    expect(decoded, isA<Map<String, Object?>>(), reason: 'not a JSON object');
    final map = decoded! as Map<String, Object?>;

    final unknown = map.keys.toSet().difference(ConfigValues.keys);
    expect(unknown, isEmpty, reason: 'unknown keys in $path');

    final values = ConfigValues.fromMap(map);
    expect(
      values.appEnv,
      expectedEnv,
      reason: '$path is for a different environment',
    );
    expect(AppConfig.validate(values, release: true), isEmpty);
  });
}
