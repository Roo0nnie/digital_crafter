import 'package:mobile/features/app_update/domain/entities/app_version.dart';
import 'package:mobile/features/app_update/domain/entities/version_policy.dart';

/// Where the version policy comes from, and which optional update the user
/// already put off.
abstract interface class AppUpdateRepository {
  /// The policy for the store this device installs from. Throws an
  /// `AppFailure` when the request fails.
  Future<VersionPolicy> fetchPolicy();

  /// The latest version whose optional prompt the user dismissed, if any.
  AppVersion? dismissedVersion();

  /// Remembers that the user put off updating to [version], so the prompt
  /// returns only when a newer version is published.
  Future<void> dismiss(AppVersion version);
}
