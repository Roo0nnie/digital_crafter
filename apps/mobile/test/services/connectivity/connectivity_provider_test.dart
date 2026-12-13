import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/services/connectivity/connectivity_provider.dart';

void main() {
  late StreamController<List<ConnectivityResult>> events;
  late ProviderContainer container;
  late List<bool> seen;

  setUp(() {
    events = StreamController<List<ConnectivityResult>>();
    connectivityChanges = () => events.stream;
    container = ProviderContainer();
    seen = [];
    container.listen(
      isOnlineProvider,
      (_, next) => next.whenData(seen.add),
      fireImmediately: true,
    );
  });

  tearDown(() {
    container.dispose();
    events.close();
  });

  Future<void> emit(List<ConnectivityResult> results) async {
    events.add(results);
    await Future<void>.delayed(Duration.zero);
  }

  test('starts online, so the banner never flashes on launch', () async {
    await Future<void>.delayed(Duration.zero);
    expect(seen.first, isTrue);
  });

  test('none is offline; any connection is online', () async {
    await emit([ConnectivityResult.none]);
    expect(seen.last, isFalse);

    await emit([ConnectivityResult.mobile]);
    expect(seen.last, isTrue);

    await emit([ConnectivityResult.none]);
    await emit([ConnectivityResult.vpn, ConnectivityResult.wifi]);
    expect(seen.last, isTrue);
  });

  test('an empty report is not taken as offline', () async {
    await emit([]);
    expect(seen.last, isTrue);
  });

  test('a broken probe reads as online, never locking the app out', () async {
    await emit([ConnectivityResult.none]);
    events.addError(Exception('no plugin'));
    await Future<void>.delayed(Duration.zero);
    expect(seen.last, isTrue);
  });
}
