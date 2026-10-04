import 'package:anime_waifu/utils/app_logger.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Global, fail-fast connectivity probe.
///
/// Unlike waiting on a 15-second socket timeout, this lets callers immediately
/// route to offline fallbacks before attempting a network request.
class ConnectivityService {
  ConnectivityService._();
  static final ConnectivityService instance = ConnectivityService._();

  /// True when the device has a usable network connection. Fails open (true)
  /// only when the probe itself errors, so a bug never silently blocks every
  /// request.
  Future<bool> get isOnline async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.isNotEmpty && !results.contains(ConnectivityResult.none);
    } catch (_, st) {
      return true;
    }
  }

  /// Runs [action] only when online; otherwise returns the offline fallback.
  Future<T> runIfOnline<T>(
    Future<T> Function() action, {
    required T Function() onOffline,
  }) async {
    if (!await isOnline) {
      return onOffline();
    }
    return action();
  }
}
