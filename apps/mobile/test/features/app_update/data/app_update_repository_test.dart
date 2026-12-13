import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/features/app_update/data/datasources/app_update_remote_data_source.dart';
import 'package:mobile/features/app_update/data/repositories/app_update_repository_impl.dart';
import 'package:mobile/features/app_update/domain/entities/app_version.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/fake_http.dart';

void main() {
  const body = {
    'android': {
      'minimumVersion': '1.1.0',
      'latestVersion': '1.2.0',
      'storeUrl': 'https://play.test/app',
    },
    'ios': {'minimumVersion': null, 'latestVersion': '2.0.0', 'storeUrl': null},
  };

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  AppUpdateRepositoryImpl repository(
    FakeHttpAdapter adapter,
    TargetPlatform platform,
  ) => AppUpdateRepositoryImpl(
    AppUpdateRemoteDataSource(fakeApiService(adapter)),
    prefs,
    platform,
  );

  test('asks the public version-policy endpoint', () async {
    final adapter = FakeHttpAdapter(body: body);
    await repository(adapter, TargetPlatform.android).fetchPolicy();

    expect(adapter.lastRequest!.method, 'GET');
    expect(adapter.lastRequest!.path, endsWith('/v1/mobile/version-policy'));
  });

  test('reads the entry for the Android store on Android', () async {
    final policy = await repository(
      FakeHttpAdapter(body: body),
      TargetPlatform.android,
    ).fetchPolicy();

    expect(policy.minimumVersion, const AppVersion(1, 1, 0));
    expect(policy.latestVersion, const AppVersion(1, 2, 0));
    expect(policy.storeUrl, 'https://play.test/app');
  });

  test('reads the entry for the App Store on iOS', () async {
    final policy = await repository(
      FakeHttpAdapter(body: body),
      TargetPlatform.iOS,
    ).fetchPolicy();

    expect(policy.minimumVersion, isNull);
    expect(policy.latestVersion, const AppVersion(2, 0, 0));
    expect(policy.storeUrl, isNull);
  });

  test('has no policy where there is no store', () async {
    final policy = await repository(
      FakeHttpAdapter(body: body),
      TargetPlatform.linux,
    ).fetchPolicy();

    expect(policy.minimumVersion, isNull);
    expect(policy.latestVersion, isNull);
  });

  test('a malformed answer is a ParseFailure', () async {
    await expectLater(
      repository(
        FakeHttpAdapter(body: {'android': 'nope'}),
        TargetPlatform.android,
      ).fetchPolicy(),
      throwsA(isA<ParseFailure>()),
    );
  });

  test('remembers the dismissed version across instances', () async {
    final adapter = FakeHttpAdapter(body: body);
    expect(
      repository(adapter, TargetPlatform.android).dismissedVersion(),
      isNull,
    );

    await repository(
      adapter,
      TargetPlatform.android,
    ).dismiss(const AppVersion(1, 2, 0));

    expect(
      repository(adapter, TargetPlatform.android).dismissedVersion(),
      const AppVersion(1, 2, 0),
    );
  });
}
