import 'package:flutter/foundation.dart';
import 'package:mobile/features/app_update/data/datasources/app_update_remote_data_source.dart';
import 'package:mobile/features/app_update/domain/entities/app_version.dart';
import 'package:mobile/features/app_update/domain/entities/version_policy.dart';
import 'package:mobile/features/app_update/domain/repositories/app_update_repository.dart';
import 'package:mobile/services/api/api_service.dart';
import 'package:mobile/services/storage/theme_storage_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'app_update_repository_impl.g.dart';

/// [AppUpdateRepository] backed by the API, picking the entry for the store
/// [platform] installs from, with the dismissed prompt kept in
/// [SharedPreferences].
class AppUpdateRepositoryImpl implements AppUpdateRepository {
  const AppUpdateRepositoryImpl(this._remote, this._prefs, this._platform);

  final AppUpdateRemoteDataSource _remote;
  final SharedPreferences _prefs;
  final TargetPlatform _platform;

  static const _dismissedKey = 'app_update_dismissed_version';

  @override
  Future<VersionPolicy> fetchPolicy() async {
    final policy = await _remote.fetchPolicy();
    return switch (_platform) {
      TargetPlatform.android => policy.android.toEntity(),
      TargetPlatform.iOS => policy.ios.toEntity(),
      // No store to update from: no policy.
      _ => const VersionPolicy(),
    };
  }

  @override
  AppVersion? dismissedVersion() =>
      AppVersion.tryParse(_prefs.getString(_dismissedKey));

  @override
  Future<void> dismiss(AppVersion version) =>
      _prefs.setString(_dismissedKey, version.toString());
}

@Riverpod(keepAlive: true)
AppUpdateRepository appUpdateRepository(Ref ref) => AppUpdateRepositoryImpl(
  AppUpdateRemoteDataSource(ref.watch(apiServiceProvider)),
  ref.watch(sharedPreferencesProvider),
  defaultTargetPlatform,
);
