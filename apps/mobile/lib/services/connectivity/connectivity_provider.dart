import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'connectivity_provider.g.dart';

/// The connectivity events the app reacts to. A seam for tests, which have
/// no platform plugin.
typedef ConnectivityStream = Stream<List<ConnectivityResult>> Function();

/// Where [isOnline] reads from. Production code never reassigns this.
@visibleForTesting
ConnectivityStream connectivityChanges = _platformChanges;

Stream<List<ConnectivityResult>> _platformChanges() async* {
  final connectivity = Connectivity();
  yield await connectivity.checkConnectivity();
  yield* connectivity.onConnectivityChanged;
}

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
@Riverpod(keepAlive: true)
Stream<bool> isOnline(Ref ref) async* {
  yield true;
  try {
    await for (final results in connectivityChanges()) {
      // An empty list carries no information; only an explicit `none` is
      // offline.
      yield results.isEmpty || results.any((r) => r != ConnectivityResult.none);
    }
  } catch (_) {
    yield true;
  }
}
