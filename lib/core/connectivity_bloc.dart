import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Lightweight connectivity notifier used to pause background work while the
/// device is offline (E13). It is a plain ChangeNotifier rather than the
/// full Bloc package so it can be dropped in without a new dependency.
class ConnectivityBloc extends ChangeNotifier {
  ConnectivityBloc({
    Future<List<ConnectivityResult>> Function()? checkConnectivity,
    Stream<List<ConnectivityResult>>? connectivityChanges,
  }) : _checkConnectivity =
           checkConnectivity ?? Connectivity().checkConnectivity,
       _connectivityChanges =
           connectivityChanges ?? Connectivity().onConnectivityChanged {
    _sub = _connectivityChanges.listen((_) => unawaited(_refresh()));
    unawaited(_refresh());
  }

  final Future<List<ConnectivityResult>> Function() _checkConnectivity;
  final Stream<List<ConnectivityResult>> _connectivityChanges;
  StreamSubscription<List<ConnectivityResult>>? _sub;
  Future<void>? _refreshFuture;
  bool _online = true;
  bool _disposed = false;

  bool get isOnline => _online;

  Future<void> _refresh() {
    if (_disposed) return Future<void>.value();
    return _refreshFuture ??= _readConnectivity().whenComplete(() {
      _refreshFuture = null;
    });
  }

  Future<void> _readConnectivity() async {
    late final List<ConnectivityResult> results;
    try {
      results = await _checkConnectivity();
    } catch (_) {
      // Connectivity can be temporarily unavailable on some platform
      // versions. Keep the last known state and wait for the next event.
      return;
    }
    if (_disposed) return;

    final online =
        results.isNotEmpty && !results.contains(ConnectivityResult.none);
    if (online != _online) {
      _online = online;
      notifyListeners();
    }
  }

  /// Runs [run] only when the device is currently online; otherwise the call
  /// is skipped and this returns null (background syncing is paused).
  T? runWhenOnline<T>(T Function() run) {
    if (!_online) return null;
    return run();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _sub = null;
    super.dispose();
  }
}
