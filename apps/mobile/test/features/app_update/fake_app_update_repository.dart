import 'package:mobile/features/app_update/domain/entities/app_version.dart';
import 'package:mobile/features/app_update/domain/entities/version_policy.dart';
import 'package:mobile/features/app_update/domain/repositories/app_update_repository.dart';

/// An [AppUpdateRepository] answering with [policy], or throwing [error].
class FakeAppUpdateRepository implements AppUpdateRepository {
  FakeAppUpdateRepository({this.policy = const VersionPolicy()});

  VersionPolicy policy;
  Object? error;
  AppVersion? dismissed;
  int fetches = 0;

  @override
  Future<VersionPolicy> fetchPolicy() async {
    fetches++;
    final failure = error;
    if (failure != null) throw failure;
    return policy;
  }

  @override
  AppVersion? dismissedVersion() => dismissed;

  @override
  Future<void> dismiss(AppVersion version) async => dismissed = version;
}
