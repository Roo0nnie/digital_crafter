// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_status_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The running build's version. A provider so tests can pretend to be an
/// older or newer build.

@ProviderFor(installedAppVersion)
const installedAppVersionProvider = InstalledAppVersionProvider._();

/// The running build's version. A provider so tests can pretend to be an
/// older or newer build.

final class InstalledAppVersionProvider
    extends $FunctionalProvider<AppVersion?, AppVersion?, AppVersion?>
    with $Provider<AppVersion?> {
  /// The running build's version. A provider so tests can pretend to be an
  /// older or newer build.
  const InstalledAppVersionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'installedAppVersionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$installedAppVersionHash();

  @$internal
  @override
  $ProviderElement<AppVersion?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppVersion? create(Ref ref) {
    return installedAppVersion(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppVersion? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppVersion?>(value),
    );
  }
}

String _$installedAppVersionHash() =>
    r'404a2f3ef2d04389a87ae6189534439f4db18b1d';

/// Whether this build must, may or need not be updated.
///
/// Starts as [UpToDate] and checks the backend at once, then again whenever
/// the app returns to the foreground, at most once per [recheckInterval]
/// after a check that succeeded. A check that fails changes nothing: the app
/// never blocks a user because the policy could not be fetched, and a build
/// already known to be too old stays blocked.

@ProviderFor(UpdateStatusController)
const updateStatusControllerProvider = UpdateStatusControllerProvider._();

/// Whether this build must, may or need not be updated.
///
/// Starts as [UpToDate] and checks the backend at once, then again whenever
/// the app returns to the foreground, at most once per [recheckInterval]
/// after a check that succeeded. A check that fails changes nothing: the app
/// never blocks a user because the policy could not be fetched, and a build
/// already known to be too old stays blocked.
final class UpdateStatusControllerProvider
    extends $NotifierProvider<UpdateStatusController, UpdateStatus> {
  /// Whether this build must, may or need not be updated.
  ///
  /// Starts as [UpToDate] and checks the backend at once, then again whenever
  /// the app returns to the foreground, at most once per [recheckInterval]
  /// after a check that succeeded. A check that fails changes nothing: the app
  /// never blocks a user because the policy could not be fetched, and a build
  /// already known to be too old stays blocked.
  const UpdateStatusControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'updateStatusControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$updateStatusControllerHash();

  @$internal
  @override
  UpdateStatusController create() => UpdateStatusController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpdateStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UpdateStatus>(value),
    );
  }
}

String _$updateStatusControllerHash() =>
    r'78e6ae8f1071873e36cb03637c18ec985e8fa994';

/// Whether this build must, may or need not be updated.
///
/// Starts as [UpToDate] and checks the backend at once, then again whenever
/// the app returns to the foreground, at most once per [recheckInterval]
/// after a check that succeeded. A check that fails changes nothing: the app
/// never blocks a user because the policy could not be fetched, and a build
/// already known to be too old stays blocked.

abstract class _$UpdateStatusController extends $Notifier<UpdateStatus> {
  UpdateStatus build();
  @$mustCallSuper
  @override
  void runBuild() {
    final created = build();
    final ref = this.ref as $Ref<UpdateStatus, UpdateStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<UpdateStatus, UpdateStatus>,
              UpdateStatus,
              Object?,
              Object?
            >;
    element.handleValue(ref, created);
  }
}

/// Whether the app is blocked until updated. What the router reads.

@ProviderFor(updateRequired)
const updateRequiredProvider = UpdateRequiredProvider._();

/// Whether the app is blocked until updated. What the router reads.

final class UpdateRequiredProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the app is blocked until updated. What the router reads.
  const UpdateRequiredProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'updateRequiredProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$updateRequiredHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return updateRequired(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$updateRequiredHash() => r'6426b852cbe2be62d874e58ef121c5de51918fa6';

/// Opens a store URL outside the app, in the store app when one handles it.
/// A provider so tests can see what would be opened.

@ProviderFor(storeLauncher)
const storeLauncherProvider = StoreLauncherProvider._();

/// Opens a store URL outside the app, in the store app when one handles it.
/// A provider so tests can see what would be opened.

final class StoreLauncherProvider
    extends $FunctionalProvider<StoreLauncher, StoreLauncher, StoreLauncher>
    with $Provider<StoreLauncher> {
  /// Opens a store URL outside the app, in the store app when one handles it.
  /// A provider so tests can see what would be opened.
  const StoreLauncherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storeLauncherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storeLauncherHash();

  @$internal
  @override
  $ProviderElement<StoreLauncher> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StoreLauncher create(Ref ref) {
    return storeLauncher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StoreLauncher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StoreLauncher>(value),
    );
  }
}

String _$storeLauncherHash() => r'eb46dc6d5c63ca4f67816e92497dffd2cd0a359e';
