import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/widgets.dart';

/// Manages app lifecycle transitions.
/// Saves user state when app goes to background, and refreshes when
/// returning to foreground. 
///
/// Usage in main.dart:
/// ```dart
/// final lifecycleObserver = AppLifecycleObserver(
///   onResume: () => refreshData(),
///   onPause: () => saveCurrentState(),
/// );
/// // TODO(Architecture): Migrate WidgetsBinding.instance to DI
/// WidgetsBinding.instance.addObserver(lifecycleObserver);
/// ```
class AppLifecycleObserver extends WidgetsBindingObserver {
  final VoidCallback? onResume;
  final VoidCallback? onPause;
  final VoidCallback? onDetach;
  final VoidCallback? onInactive;

  DateTime? _pausedAt;
  bool _disposed = false;
  
  /// How long the app must be in background before triggering
  /// a full refresh on resume (default 5 minutes)
  final Duration staleThreshold;

  AppLifecycleObserver({
    this.onResume,
    this.onPause,
    this.onDetach,
    this.onInactive,
    this.staleThreshold = const Duration(minutes: 5),
  });

  /// Whether the data is stale (app was backgrounded > threshold)
  bool get isStale => _pausedAt != null && 
      DateTime.now().difference(_pausedAt!) > staleThreshold;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        final away = _pausedAt != null ? DateTime.now().difference(_pausedAt!).inSeconds : 0;
        AppLogger.debug('Lifecycle', 'Resumed after ${away}s (stale: $isStale)');
        onResume?.call();
        _pausedAt = null;
        break;

      case AppLifecycleState.paused:
        _pausedAt = DateTime.now();
        AppLogger.debug('Lifecycle', 'Paused — saving state');
        onPause?.call();
        break;

      case AppLifecycleState.detached:
        AppLogger.debug('Lifecycle', 'Detached');
        onDetach?.call();
        break;

      case AppLifecycleState.inactive:
        onInactive?.call();
        break;

      case AppLifecycleState.hidden:
        break;
    }
  }

  /// Call this to clean up when no longer needed
  void dispose() {
    if (!_disposed) {
      _disposed = true;
      // TODO(Architecture): Migrate WidgetsBinding.instance to DI
WidgetsBinding.instance.removeObserver(this);
    }
  }
}
