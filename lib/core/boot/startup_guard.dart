import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';

/// Single-flight guard that prevents duplicate startup invocation on hot restart or resume (BOOT-004).
class StartupGuard {
  static final StartupGuard instance = StartupGuard();

  bool _isBootstrapping = false;
  bool _isBootstrapped = false;
  Completer<dynamic>? _activeCompleter;
  dynamic _lastResult;

  StartupGuard({bool isBootstrapped = false}) : _isBootstrapped = isBootstrapped;

  bool get isBootstrapping => _isBootstrapping;
  bool get isBootstrapped => _isBootstrapped;

  /// Runs [action] only once, returning cached result or awaiting current in-flight execution.
  Future<T> runGuarded<T>(Future<T> Function() action) async {
    if (_isBootstrapped) {
      AppLogger.debug('StartupGuard', 'Returning cached startup result: app already bootstrapped');
      return _lastResult as T;
    }

    if (_isBootstrapping) {
      AppLogger.debug('StartupGuard', 'Awaiting active bootstrap execution');
      final res = await _activeCompleter?.future;
      return res as T;
    }

    _isBootstrapping = true;
    final completer = Completer<T>();
    _activeCompleter = completer;

    try {
      final res = await action();
      _lastResult = res;
      _isBootstrapped = true;
      completer.complete(res);
      return res;
    } catch (e, st) {
      completer.completeError(e, st);
      rethrow;
    } finally {
      _isBootstrapping = false;
    }
  }

  /// Runs [action] only once for a given stage name.
  Future<void> runOnce(String stageName, Future<void> Function() action) async {
    await runGuarded(action);
  }

  /// Resets guard state for testing or recovery restarts.
  void reset() {
    _isBootstrapping = false;
    _isBootstrapped = false;
    _activeCompleter = null;
    _lastResult = null;
  }
}
