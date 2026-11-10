/// C36 — Battery-Aware Service
///
/// Monitors device battery level and power-save mode, then exposes simple
/// getters that the rest of the app consults to decide whether to skip
/// expensive effects (particles, blur, heavy animations).
///
/// ### Integration
/// Call [BatteryAwareService.instance.init()] once during app startup (after
/// runApp, in phase-1 or phase-2 of [StartupSequencer]).
///
/// Then gate expensive work:
/// ```dart
/// if (!BatteryAwareService.instance.reducedAnimations) {
///   // play particle effect
/// }
/// ```
///
/// Or wire it directly into a Provider:
/// ```dart
/// ChangeNotifierProvider.value(value: BatteryAwareService.instance)
/// ```
library;

import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';

import 'package:anime_waifu/config/optimized_performance.dart';
import 'package:anime_waifu/services/utilities_core/home_widget_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Singleton that tracks battery state and exposes power-save flags.
class BatteryAwareService extends ChangeNotifier {
  // ── Singleton ──────────────────────────────────────────────────────────
  BatteryAwareService._();
  static final BatteryAwareService instance = BatteryAwareService._();

  static const String _tag = 'BatteryAware';

  // ── Internal state ─────────────────────────────────────────────────────
  final Battery _battery = Battery();
  StreamSubscription<BatteryState>? _stateSub;
  Timer? _pollTimer;

  int _level = 100; // 0–100
  BatteryState _state = BatteryState.full;
  bool _initialized = false;

  // ── Thresholds ─────────────────────────────────────────────────────────
  /// Battery percentage below which power-save kicks in.
  static const int _savingThreshold = 20;

  // ── Lifecycle ──────────────────────────────────────────────────────────

  /// Initializes battery monitoring.
  ///
  /// Safe to call multiple times — subsequent calls are no-ops.
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      _level = await _battery.batteryLevel;
      _state = await _battery.batteryState;
      AppLogger.info(_tag, 'Init level=$_level% state=$_state');
      // Seed the assistant widget's battery readout on startup.
      unawaited(HomeWidgetService.updateBatteryLevel(_level));

      // Stream for mode changes (charging ↔ discharging ↔ saving).
      _stateSub = _battery.onBatteryStateChanged.listen(_onStateChange);

      // Poll level every 5 minutes (battery_plus doesn't stream level).
      _pollTimer = Timer.periodic(const Duration(minutes: 5), (_) async {
        try {
          final level = await _battery.batteryLevel;
          _updateLevel(level);
        } catch (e) {
          AppLogger.warn(_tag, 'Level poll error: $e');
        }
      });
    } catch (e) {
      AppLogger.warn(_tag, 'Init failed (running with defaults): $e');
    }
  }

  void _onStateChange(BatteryState state) {
    if (_state == state) return;
    _state = state;
    AppLogger.debug(_tag, 'State changed → $state');
    notifyListeners();
    // Mode flips (e.g. charging started) often move the level; re-read it.
    _battery.batteryLevel.then(_updateLevel).catchError((_) => _level);
  }

  void _updateLevel(int level) {
    if (_level == level) return;
    final wasInSave = isSaving;
    _level = level;
    // Keep the assistant widget's battery readout in step with the OS.
    unawaited(HomeWidgetService.updateBatteryLevel(level));
    if (wasInSave != isSaving) {
      AppLogger.info(_tag, 'Saving mode → $isSaving (level=$_level%)');
      notifyListeners();
    }
  }

  // ── Public getters ─────────────────────────────────────────────────────

  /// Current battery percentage (0–100).
  int get batteryLevel => _level;

  /// Current [BatteryState] reported by the OS.
  BatteryState get batteryState => _state;

  /// `true` when the device is in OS battery-saver mode OR level ≤ 20%.
  bool get isSaving =>
      _state == BatteryState.connectedNotCharging ||
      _level <= _savingThreshold;

  /// `true` when animations should be reduced to conserve power.
  ///
  /// Heavy callers (particles, blur) should gate on this flag.
  bool get reducedAnimations => isSaving;

  /// Particle count appropriate for the current power state.
  ///
  /// Returns 0 in save mode, [PerformanceConfig.maxParticles] otherwise.
  int get particleCount => isSaving ? 0 : PerformanceConfig.maxParticles;

  /// Whether "lite mode" is active (alias for [isSaving]).
  ///
  /// Aligns with [PerformanceConfig] lite-mode terminology.
  bool get isLiteMode => isSaving;

  // ── Disposal ───────────────────────────────────────────────────────────

  @override
  void dispose() {
    _stateSub?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }
}
