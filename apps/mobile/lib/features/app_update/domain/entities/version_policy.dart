import 'package:mobile/features/app_update/domain/entities/app_version.dart';

/// What the backend says about versions of this app on this device's store.
///
/// Every field is optional: an unconfigured platform is an empty policy, and
/// an empty policy never asks the user to update.
final class VersionPolicy {
  const VersionPolicy({this.minimumVersion, this.latestVersion, this.storeUrl});

  /// Builds below this must update before they can be used.
  final AppVersion? minimumVersion;

  /// Newest published version. Builds below it are offered an update.
  final AppVersion? latestVersion;

  /// The store listing to update from.
  final String? storeUrl;
}
