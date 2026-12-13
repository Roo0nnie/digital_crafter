import 'package:mobile/features/app_update/domain/entities/app_version.dart';
import 'package:mobile/features/app_update/domain/entities/version_policy.dart';

/// Whether the running build should be updated.
sealed class UpdateStatus {
  const UpdateStatus();

  /// Compares the running [current] version with [policy].
  ///
  /// A required update wins over an optional one. An unparseable [current]
  /// never blocks: the check exists to move users forward, and a build that
  /// cannot name its own version must not lock itself out.
  factory UpdateStatus.evaluate({
    required AppVersion? current,
    required VersionPolicy policy,
  }) {
    if (current == null) return const UpToDate();
    final minimum = policy.minimumVersion;
    if (minimum != null && current < minimum) {
      return UpdateRequired(minimumVersion: minimum, storeUrl: policy.storeUrl);
    }
    final latest = policy.latestVersion;
    if (latest != null && current < latest) {
      return UpdateAvailable(latestVersion: latest, storeUrl: policy.storeUrl);
    }
    return const UpToDate();
  }
}

/// Nothing to do. Also the answer whenever the check could not run.
final class UpToDate extends UpdateStatus {
  const UpToDate();
}

/// A newer version exists; the user may update or carry on.
final class UpdateAvailable extends UpdateStatus {
  const UpdateAvailable({required this.latestVersion, this.storeUrl});

  final AppVersion latestVersion;
  final String? storeUrl;
}

/// This build is below the minimum: the app is blocked until it is updated.
final class UpdateRequired extends UpdateStatus {
  const UpdateRequired({required this.minimumVersion, this.storeUrl});

  final AppVersion minimumVersion;
  final String? storeUrl;
}
