import 'package:anime_waifu/core/cache/prefs_cache.dart';
// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

export 'package:anime_waifu/widgets/adaptive_widgets.dart'
    show AdaptiveWidget, BatteryAwareParticles;

/// ═══════════════════════════════════════════════════════════════════════════
/// ADAPTIVE PERFORMANCE ENGINE — v15.02
/// Battery-aware, thermal-aware, frame-budget-aware performance management.
/// Automatically scales visual quality to preserve battery and smoothness.
/// ═══════════════════════════════════════════════════════════════════════════

enum PerformanceTier {
  ultra, // Plugged in, cool, high-end device
  high, // Good battery, normal temp
  balanced, // Mid battery or mild thermal
  eco, // Low battery or warm device
  minimal, // Critical battery or hot device
}

class PerformanceProfile {
  final PerformanceTier tier;
  final int particleCount;
  final double blurSigma;
  final bool enableParticles;
  final bool enableBackdropBlur;
  final bool enableShadows;
  final bool enableAnimations;
  final int targetFps;
  final double animationScale;

  const PerformanceProfile({
    required this.tier,
    required this.particleCount,
    required this.blurSigma,
    required this.enableParticles,
    required this.enableBackdropBlur,
    required this.enableShadows,
    required this.enableAnimations,
    required this.targetFps,
    required this.animationScale,
  });

  static const ultra = PerformanceProfile(
    tier: PerformanceTier.ultra,
    particleCount: 40,
    blurSigma: 12,
    enableParticles: true,
    enableBackdropBlur: true,
    enableShadows: true,
    enableAnimations: true,
    targetFps: 120,
    animationScale: 1.0,
  );

  static const high = PerformanceProfile(
    tier: PerformanceTier.high,
    particleCount: 25,
    blurSigma: 8,
    enableParticles: true,
    enableBackdropBlur: true,
    enableShadows: true,
    enableAnimations: true,
    targetFps: 60,
    animationScale: 0.85,
  );

  static const balanced = PerformanceProfile(
    tier: PerformanceTier.balanced,
    particleCount: 12,
    blurSigma: 4,
    enableParticles: true,
    enableBackdropBlur: false,
    enableShadows: false,
    enableAnimations: true,
    targetFps: 60,
    animationScale: 0.7,
  );

  static const eco = PerformanceProfile(
    tier: PerformanceTier.eco,
    particleCount: 0,
    blurSigma: 0,
    enableParticles: false,
    enableBackdropBlur: false,
    enableShadows: false,
    enableAnimations: false,
    targetFps: 30,
    animationScale: 0.0,
  );

  static const minimal = PerformanceProfile(
    tier: PerformanceTier.minimal,
    particleCount: 0,
    blurSigma: 0,
    enableParticles: false,
    enableBackdropBlur: false,
    enableShadows: false,
    enableAnimations: false,
    targetFps: 30,
    animationScale: 0.0,
  );
}

class AdaptivePerformanceEngine extends ChangeNotifier {
  static final AdaptivePerformanceEngine _instance =
      AdaptivePerformanceEngine._internal();
  factory AdaptivePerformanceEngine() => _instance;
  AdaptivePerformanceEngine._internal();

  PerformanceProfile _profile = PerformanceProfile.balanced;
  PerformanceTier _tier = PerformanceTier.balanced;
  double _batteryLevel = 1.0;
  bool _isCharging = false;
  bool _userOverride = false;
  PerformanceTier? _overrideTier;

  Timer? _monitorTimer;
  final List<double> _frameTimes = [];
  bool _isPaused = false;
  bool _isIdle = false;
  String _currentScreenName = 'home';
  final List<void Function(String screen, double frameMs)> _slowScreenListeners = [];

  static const double slowFrameThresholdMs = 100.0;

  PerformanceProfile get profile => _profile;
  PerformanceTier get tier => _tier;
  double get batteryLevel => _batteryLevel;
  bool get isCharging => _isCharging;
  bool get isIdle => _isIdle;
  bool get isPaused => _isPaused;
  String get currentScreenName => _currentScreenName;

  // ── Init ──────────────────────────────────────────────────────────────────

  Future<void> initialize() async {
    await _loadPrefs();
    _startFrameMonitor();
    _restartMonitorTimer();
    _evaluate();
  }

  // ── Frame Monitor & Performance Alerts (PERF-018) ─────────────────────────

  void updateCurrentScreen(String screen) {
    _currentScreenName = screen;
  }

  void addSlowScreenListener(void Function(String screen, double frameMs) listener) {
    _slowScreenListeners.add(listener);
  }

  void removeSlowScreenListener(void Function(String screen, double frameMs) listener) {
    _slowScreenListeners.remove(listener);
  }

  void _startFrameMonitor() {
    SchedulerBinding.instance.addTimingsCallback(_onFrameTimings);
  }

  void _onFrameTimings(List<FrameTiming> timings) {
    for (final t in timings) {
      final ms = t.totalSpan.inMicroseconds / 1000.0;
      _frameTimes.add(ms);
      if (_frameTimes.length > 60) _frameTimes.removeAt(0);

      // PERF-018: Alert on slow or blocked frames (>100ms)
      if (ms > slowFrameThresholdMs) {
        AppLogger.warn(
          'AdaptivePerformanceEngine',
          'Slow/blocked frame detected on $_currentScreenName: ${ms.toStringAsFixed(1)}ms',
        );
        for (final listener in List.of(_slowScreenListeners)) {
          try {
            listener(_currentScreenName, ms);
          } catch (e, stackTrace) {
        debugPrint('Ignoring error in adaptive_performance_engine.dart: $e $stackTrace');
      }
        }
      }
    }
  }

  double get _avgFrameMs {
    if (_frameTimes.isEmpty) return 16.0;
    return _frameTimes.reduce((a, b) => a + b) / _frameTimes.length;
  }

  double get _frameVariance {
    if (_frameTimes.length < 5) return 0.0;
    final avg = _avgFrameMs;
    double sum = 0;
    for (final t in _frameTimes) {
      sum += (t - avg) * (t - avg);
    }
    return sum / _frameTimes.length;
  }

  // ── Idle & Background CPU Management (PERF-005, PERF-009, PERF-010, PERF-019) ───

  /// Pauses background monitoring when the app is inactive or hidden (PERF-005).
  void pause() {
    _isPaused = true;
    _monitorTimer?.cancel();
    _monitorTimer = null;
  }

  /// Resumes monitoring on app resume (PERF-005).
  void resume() {
    _isPaused = false;
    _restartMonitorTimer();
    _evaluate();
  }

  /// Adjusts polling frequency when user is idle to conserve battery (PERF-010, PERF-019).
  void setIdle(bool idle) {
    if (_isIdle == idle) return;
    _isIdle = idle;
    _restartMonitorTimer();
  }

  void _restartMonitorTimer() {
    _monitorTimer?.cancel();
    if (_isPaused) return;
    final interval = _isIdle
        ? const Duration(seconds: 60)
        : const Duration(seconds: 15);
    _monitorTimer = Timer.periodic(interval, (_) => _evaluate());
  }

  // ── Battery (via SharedPreferences cache from platform) ───────────────────

  void updateBattery(double level, bool charging) {
    _batteryLevel = level.clamp(0.0, 1.0);
    _isCharging = charging;
    _evaluate();
  }

  // ── Evaluation ────────────────────────────────────────────────────────────

  void _evaluate() {
    if (_userOverride && _overrideTier != null) {
      _applyTier(_overrideTier!);
      return;
    }

    final avgMs = _avgFrameMs;
    final variance = _frameVariance;

    // Score based on average frame time (lower is better)
    final frameScore = avgMs < 16.67
        ? 1.0
        : avgMs < 25
        ? 0.8
        : avgMs < 33
        ? 0.5
        : 0.2;

    // Penalize for high variance (unstable framerate)
    final stabilityScore = variance < 10
        ? 1.0
        : variance < 30
        ? 0.6
        : 0.2;

    // Battery score
    final batteryScore = _isCharging ? 1.0 : _batteryLevel;

    // Combined with stability weight
    final combined =
        (frameScore * 0.35 + stabilityScore * 0.25 + batteryScore * 0.4);

    PerformanceTier newTier;
    if (combined >= 0.8) {
      newTier = _isCharging ? PerformanceTier.ultra : PerformanceTier.high;
    } else if (combined >= 0.6) {
      newTier = PerformanceTier.balanced;
    } else if (combined >= 0.35) {
      newTier = PerformanceTier.eco;
    } else {
      newTier = PerformanceTier.minimal;
    }

    if (newTier != _tier) {
      _applyTier(newTier);
    }
  }

  void _applyTier(PerformanceTier tier) {
    _tier = tier;
    _profile = switch (tier) {
      PerformanceTier.ultra => PerformanceProfile.ultra,
      PerformanceTier.high => PerformanceProfile.high,
      PerformanceTier.balanced => PerformanceProfile.balanced,
      PerformanceTier.eco => PerformanceProfile.eco,
      PerformanceTier.minimal => PerformanceProfile.minimal,
    };
    notifyListeners();
  }

  // ── User Override ─────────────────────────────────────────────────────────

  void setOverride(PerformanceTier? tier) {
    _userOverride = tier != null;
    _overrideTier = tier;
    _evaluate();
    _savePrefs();
  }

  // ── Convenience Getters ───────────────────────────────────────────────────

  int get particleCount => _profile.particleCount;
  bool get shouldBlur => _profile.enableBackdropBlur;
  bool get shouldAnimate => _profile.enableAnimations;
  double get blurSigma => _profile.blurSigma;
  double get animScale => _profile.animationScale;

  String get tierLabel => switch (_tier) {
    PerformanceTier.ultra => '⚡ Ultra',
    PerformanceTier.high => '🔥 High',
    PerformanceTier.balanced => '⚖️ Balanced',
    PerformanceTier.eco => '🌿 Eco',
    PerformanceTier.minimal => '🔋 Minimal',
  };

  // ── Persistence ───────────────────────────────────────────────────────────

  Future<void> _savePrefs() async {
    try {
      final prefs = PrefsCache.instance;
      if (_userOverride && _overrideTier != null) {
        await prefs.setInt('perf_override', _overrideTier!.index);
      } else {
        await prefs.remove('perf_override');
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[PerfEngine] _savePrefs failed: $e');
    }
  }

  Future<void> _loadPrefs() async {
    try {
      final prefs = PrefsCache.instance;
      final idx = prefs.getInt('perf_override');
      if (idx != null) {
        _userOverride = true;
        _overrideTier = PerformanceTier.values[idx];
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[PerfEngine] _loadPrefs failed: $e');
    }
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onFrameTimings);
    _monitorTimer?.cancel();
    _slowScreenListeners.clear();
    super.dispose();
  }
}
