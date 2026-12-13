import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:mobile/core/constants/app_info.dart';
import 'package:mobile/features/app_update/data/repositories/app_update_repository_impl.dart';
import 'package:mobile/features/app_update/domain/entities/app_version.dart';
import 'package:mobile/features/app_update/domain/entities/update_status.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:url_launcher/url_launcher.dart';

part 'update_status_provider.g.dart';

/// The running build's version. A provider so tests can pretend to be an
/// older or newer build.
@Riverpod(keepAlive: true)
AppVersion? installedAppVersion(Ref ref) =>
    AppVersion.tryParse(AppInfo.version);

/// Whether this build must, may or need not be updated.
///
/// Starts as [UpToDate] and checks the backend at once, then again whenever
/// the app returns to the foreground, at most once per [recheckInterval]
/// after a check that succeeded. A check that fails changes nothing: the app
/// never blocks a user because the policy could not be fetched, and a build
/// already known to be too old stays blocked.
@Riverpod(keepAlive: true)
class UpdateStatusController extends _$UpdateStatusController {
  /// The least time between two successful checks on resume.
  static const recheckInterval = Duration(minutes: 30);

  /// The clock the throttle reads. Replaced in tests.
  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  DateTime? _lastSuccess;
  bool _checking = false;

  @override
  UpdateStatus build() {
    final lifecycle = AppLifecycleListener(onResume: () => unawaited(check()));
    ref.onDispose(lifecycle.dispose);
    Future.microtask(() => check(force: true));
    return const UpToDate();
  }

  /// Fetches the policy and updates the status. Skipped while a check runs,
  /// and within [recheckInterval] of the last success unless [force]d.
  Future<void> check({bool force = false}) async {
    if (_checking) return;
    final last = _lastSuccess;
    if (!force && last != null && now().difference(last) < recheckInterval) {
      return;
    }

    _checking = true;
    try {
      final policy = await ref.read(appUpdateRepositoryProvider).fetchPolicy();
      if (!ref.mounted) return;
      _lastSuccess = now();
      state = UpdateStatus.evaluate(
        current: ref.read(installedAppVersionProvider),
        policy: policy,
      );
    } on Object {
      // Fail open: offline, server down or a malformed answer all leave the
      // status as it was.
    } finally {
      _checking = false;
    }
  }

  /// Whether to offer [status]'s update: not if the user already put off
  /// this version or a newer one.
  bool shouldPrompt(UpdateAvailable status) {
    final dismissed = ref.read(appUpdateRepositoryProvider).dismissedVersion();
    return dismissed == null || dismissed < status.latestVersion;
  }

  /// Remembers that the user put off [status]'s update.
  Future<void> dismiss(UpdateAvailable status) =>
      ref.read(appUpdateRepositoryProvider).dismiss(status.latestVersion);
}

/// Whether the app is blocked until updated. What the router reads.
@riverpod
bool updateRequired(Ref ref) =>
    ref.watch(updateStatusControllerProvider) is UpdateRequired;

/// Opens a store listing. Returns whether it opened.
typedef StoreLauncher = Future<bool> Function(Uri url);

/// Opens a store URL outside the app, in the store app when one handles it.
/// A provider so tests can see what would be opened.
@Riverpod(keepAlive: true)
StoreLauncher storeLauncher(Ref ref) =>
    (url) => launchUrl(url, mode: LaunchMode.externalApplication);
