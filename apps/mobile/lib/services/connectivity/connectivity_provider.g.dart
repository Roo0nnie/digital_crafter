// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'connectivity_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the device has a network connection: Wi-Fi, mobile data,
/// ethernet or VPN.
///
/// "Connected" is not "reachable": a captive portal or a dead access point
/// still reads as online. So this only drives hints (the offline banner,
/// retrying when the network returns). Requests are never blocked on it; a
/// request that fails still fails with `NetworkFailure`.
///
/// Any error reading the platform (no plugin in tests or on an unsupported
/// platform) reads as online, so a broken probe can never lock the app out.

@ProviderFor(isOnline)
const isOnlineProvider = IsOnlineProvider._();

/// Whether the device has a network connection: Wi-Fi, mobile data,
/// ethernet or VPN.
///
/// "Connected" is not "reachable": a captive portal or a dead access point
/// still reads as online. So this only drives hints (the offline banner,
/// retrying when the network returns). Requests are never blocked on it; a
/// request that fails still fails with `NetworkFailure`.
///
/// Any error reading the platform (no plugin in tests or on an unsupported
/// platform) reads as online, so a broken probe can never lock the app out.

final class IsOnlineProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, Stream<bool>>
    with $FutureModifier<bool>, $StreamProvider<bool> {
  /// Whether the device has a network connection: Wi-Fi, mobile data,
  /// ethernet or VPN.
  ///
  /// "Connected" is not "reachable": a captive portal or a dead access point
  /// still reads as online. So this only drives hints (the offline banner,
  /// retrying when the network returns). Requests are never blocked on it; a
  /// request that fails still fails with `NetworkFailure`.
  ///
  /// Any error reading the platform (no plugin in tests or on an unsupported
  /// platform) reads as online, so a broken probe can never lock the app out.
  const IsOnlineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isOnlineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isOnlineHash();

  @$internal
  @override
  $StreamProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<bool> create(Ref ref) {
    return isOnline(ref);
  }
}

String _$isOnlineHash() => r'44ed136acb1c809f3cb34c5681b9267b50ea31c2';
