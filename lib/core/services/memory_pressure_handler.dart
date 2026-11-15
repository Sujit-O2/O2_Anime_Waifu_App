/// C48 — Memory Pressure Handler
///
/// Listens for OS memory-pressure events via [WidgetsBindingObserver] and
/// responds by shedding cached state. Also handles app foreground/background
/// transitions to pause/resume non-critical work.
///
/// ### Integration
/// ```dart
/// // In main.dart, after WidgetsFlutterBinding.ensureInitialized():
/// MemoryPressureHandler.instance.init();
///
/// // Register services that want to react to pressure:
/// MemoryPressureHandler.instance.registerPressureCallback(() {
///   myHeavyService.evictCache();
/// });
/// ```
library;

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anime_waifu/core/services/battery_aware_service.dart';
import 'package:anime_waifu/core/widgets/optimized_image.dart'
    show MediaPreviewCache;
import 'package:anime_waifu/utils/app_logger.dart';

// ─────────────────────────────────────────────────────────────────────────────
// MemoryPressureHandler
// ─────────────────────────────────────────────────────────────────────────────

/// Singleton [WidgetsBindingObserver] that responds to memory and lifecycle
/// events.
class MemoryPressureHandler with WidgetsBindingObserver {
  // ── Singleton ──────────────────────────────────────────────────────────
  MemoryPressureHandler._();
  static final MemoryPressureHandler instance = MemoryPressureHandler._();

  static const String _tag = 'MemoryPressure';

  // ── State ──────────────────────────────────────────────────────────────
  bool _initialized = false;

  /// Registered callbacks invoked on memory pressure.
  final List<VoidCallback> _pressureCallbacks = [];

  /// Registered callbacks invoked when app enters background.
  final List<VoidCallback> _backgroundCallbacks = [];

  /// Registered callbacks invoked when app returns to foreground.
  final List<VoidCallback> _foregroundCallbacks = [];

  // ── Lifecycle ──────────────────────────────────────────────────────────

  /// Registers this handler with [WidgetsBinding].
  ///
  /// Safe to call multiple times — subsequent calls are no-ops.
  void init() {
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);
    AppLogger.info(_tag, 'Initialized');
  }

  /// Removes this handler from [WidgetsBinding]. Call on app shutdown.
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pressureCallbacks.clear();
    _backgroundCallbacks.clear();
    _foregroundCallbacks.clear();
    _initialized = false;
    AppLogger.info(_tag, 'Disposed');
  }

  // ── Callback registration ──────────────────────────────────────────────

  /// Registers [callback] to be invoked when the OS signals memory pressure.
  void registerPressureCallback(VoidCallback callback) {
    _pressureCallbacks.add(callback);
  }

  /// Unregisters a previously registered pressure [callback].
  void unregisterPressureCallback(VoidCallback callback) {
    _pressureCallbacks.remove(callback);
  }

  /// Registers [callback] to be invoked when the app backgrounds.
  void registerBackgroundCallback(VoidCallback callback) {
    _backgroundCallbacks.add(callback);
  }

  /// Registers [callback] to be invoked when the app foregrounds.
  void registerForegroundCallback(VoidCallback callback) {
    _foregroundCallbacks.add(callback);
  }

  // ── WidgetsBindingObserver ─────────────────────────────────────────────

  @override
  void didHaveMemoryPressure() {
    AppLogger.warn(_tag, 'Memory pressure received — evicting caches');
    _handleMemoryPressure();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _onBackground();
        break;
      case AppLifecycleState.resumed:
        _onForeground();
        break;
      case AppLifecycleState.inactive:
        // Transitional state — no action needed.
        break;
    }
  }

  // ── Handlers ───────────────────────────────────────────────────────────

  /// Clears image caches and notifies registered services.
  void _handleMemoryPressure() {
    // 1. Flutter's image cache
    try {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
      AppLogger.debug(_tag, 'Image cache cleared');
    } catch (e) {
      AppLogger.warn(_tag, 'Image cache clear error: $e');
    }

    // 2. In-app thumbnail cache
    MediaPreviewCache.instance.clear();

    // 3. Notify registered services
    for (final cb in List.of(_pressureCallbacks)) {
      try {
        cb();
      } catch (e) {
        AppLogger.warn(_tag, 'Pressure callback error: $e');
      }
    }

    // 4. Force a GC hint (Dart can't force GC but clearing refs helps)
    AppLogger.info(_tag, 'Memory pressure handled');
  }

  /// Pauses non-critical work when the app backgrounds.
  void _onBackground() {
    AppLogger.debug(_tag, 'App backgrounded');

    // Notify registered services (ambient audio, background timers, etc.)
    for (final cb in List.of(_backgroundCallbacks)) {
      try {
        cb();
      } catch (e) {
        AppLogger.warn(_tag, 'Background callback error: $e');
      }
    }
  }

  /// Restores services when the app returns to the foreground.
  void _onForeground() {
    AppLogger.debug(_tag, 'App foregrounded');

    // Sync battery state since it may have changed while backgrounded.
    unawaited(_syncBatteryState());

    for (final cb in List.of(_foregroundCallbacks)) {
      try {
        cb();
      } catch (e) {
        AppLogger.warn(_tag, 'Foreground callback error: $e');
      }
    }
  }

  Future<void> _syncBatteryState() async {
    try {
      await BatteryAwareService.instance.init();
    } catch (e, stackTrace) {
        debugPrint('Ignoring error in memory_pressure_handler.dart: $e $stackTrace');
      }
  }
}

/// Silences the "unawaited future" lint for fire-and-forget calls.
void unawaited(Future<void> future) {}
