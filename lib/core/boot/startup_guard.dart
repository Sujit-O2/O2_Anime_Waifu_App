import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';

/// Single-flight guard that prevents duplicate startup invocation on hot restart or resume (BOOT-004).
class StartupGuard {
  StartupGuard._();
  static final StartupGuard instance = StartupGuard._();

  bool _isBootstrapping = false;
  bool _isBootstrapped = false;
  Completer<void>? _activeCompleter;

  bool get isBootstrapping => _isBootstrapping;
  bool get isBootstrapped => _isBootstrapped;

  /// Runs [action] only once. Concurrent or repeat calls await the existing flight or return immediately.
  Future<void> runOnce(String stageName, Future<void> Function() action) async {
    if (_isBootstrapped) {
      AppLogger.debug('StartupGuard', 'Skipping $stageName: app already fully bootstrapped');
      return;
    }

    if (_isBootstrapping) {
      AppLogger.debug('StartupGuard', 'Awaiting active bootstrap for $stageName');
      await _activeCompleter?.future;
      return;
    }

    _isBootstrapping = true;
    _activeCompleter = Completer<void>();

    try {
      await action();
      _isBootstrapped = true;
      _activeCompleter?.complete();
    } catch (e) {
      _activeCompleter?.completeError(e);
      rethrow;
    } finally {
      _isBootstrapping = false;
    }
  }

  /// Resets guard state for testing or recovery restarts.
  void reset() {
    _isBootstrapping = false;
    _isBootstrapped = false;
    _activeCompleter = null;
  }
}
