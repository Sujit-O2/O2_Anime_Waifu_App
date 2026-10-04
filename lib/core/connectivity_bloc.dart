import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Lightweight connectivity notifier used to pause background work while the
/// device is offline (E13). It is a plain ChangeNotifier rather than the
/// full Bloc package so it can be dropped in without a new dependency.
class ConnectivityBloc extends ChangeNotifier {
  ConnectivityBloc() {
    _sub = Connectivity().onConnectivityChanged.listen((_) => _refresh());
    _refresh();
  }

  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _online = true;

  bool get isOnline => _online;

  Future<void> _refresh() async {
    final results = await Connectivity().checkConnectivity();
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
    _sub?.cancel();
    _sub = null;
    super.dispose();
  }
}
