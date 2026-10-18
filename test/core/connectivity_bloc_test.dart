import 'dart:async';

import 'package:anime_waifu/core/connectivity_bloc.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('coalesces concurrent connectivity refreshes', () async {
    final changes = StreamController<List<ConnectivityResult>>.broadcast();
    final check = Completer<List<ConnectivityResult>>();
    var checks = 0;
    final bloc = ConnectivityBloc(
      checkConnectivity: () {
        checks++;
        return check.future;
      },
      connectivityChanges: changes.stream,
    );
    var notifications = 0;
    bloc.addListener(() => notifications++);

    changes.add(const <ConnectivityResult>[ConnectivityResult.wifi]);
    changes.add(const <ConnectivityResult>[ConnectivityResult.mobile]);
    await Future<void>.delayed(Duration.zero);

    expect(checks, 1);
    check.complete(const <ConnectivityResult>[ConnectivityResult.none]);
    await Future<void>.delayed(Duration.zero);

    expect(bloc.isOnline, isFalse);
    expect(notifications, 1);

    bloc.dispose();
    await changes.close();
  });

  test('ignores an in-flight connectivity result after disposal', () async {
    final changes = StreamController<List<ConnectivityResult>>.broadcast();
    final check = Completer<List<ConnectivityResult>>();
    final bloc = ConnectivityBloc(
      checkConnectivity: () => check.future,
      connectivityChanges: changes.stream,
    );
    var notifications = 0;
    bloc.addListener(() => notifications++);

    bloc.dispose();
    check.complete(const <ConnectivityResult>[ConnectivityResult.none]);
    await Future<void>.delayed(Duration.zero);

    expect(bloc.isOnline, isTrue);
    expect(notifications, 0);
    await changes.close();
  });

  test('keeps last known connectivity when platform check throws', () async {
    final changes = StreamController<List<ConnectivityResult>>.broadcast();
    final bloc = ConnectivityBloc(
      checkConnectivity: () async => throw StateError('plugin unavailable'),
      connectivityChanges: changes.stream,
    );
    await Future<void>.delayed(Duration.zero);

    expect(bloc.isOnline, isTrue);
    bloc.dispose();
    await changes.close();
  });
}
