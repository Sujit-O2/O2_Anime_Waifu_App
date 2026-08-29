// TODO(#133): Widget code in services — AdaptiveWidget/BatteryAwareParticles
// are StatelessWidgets and belong in lib/widgets/. Keep service pure; move
// widgets to lib/widgets/adaptive_widgets.dart. See ALL_ISSUES.md #133.
// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:anime_waifu/services/prefs_cache.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// ADAPTIVE PERFORMANCE ENGINE — v15.02
/// Battery-aware, thermal-aware, frame-budget-aware performance management.
/// Automatically scales visual quality to preserve battery and smoothness.
/// ═══════════════════════════════════════════════════════════════════════════

enum PerformanceTier {
  ultra,    // Plugged in, cool, high-end device
  high,     // Good battery, normal temp
  balanced, // Mid battery or mild thermal
  eco,      // Low battery or warm device
  minimal,  // Critical battery or hot device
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
  StreamSubscription<AccelerometerEvent>? _accelSub;
  final List<double> _frameTimes = [];

  PerformanceProfile get profile => _profile;
  PerformanceTier get tier => _tier;
  double get batteryLevel => _batteryLevel;
  bool get isCharging => _isCharging;

  // ── Init ──────────────────────────────────────────────────────────────────

  Future<void> initialize() async {
    await _loadPrefs();
    _startFrameMonitor();
    _startThermalMonitor();
    _monitorTimer = Timer.periodic(
        const Duration(seconds: 15), (_) => _evaluate());
    _evaluate();
  }

  // ── Frame Monitor ─────────────────────────────────────────────────────────

  void _startFrameMonitor() {
    SchedulerBinding.instance.addTimingsCallback(_onFrameTimings);
  }

  void _onFrameTimings(List<FrameTiming> timings) {
    for (final t in timings) {
      final ms = t.totalSpan.inMicroseconds / 1000.0;
      _frameTimes.add(ms);
      if (_frameTimes.length > 60) _frameTimes.removeAt(0);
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

  // ── Thermal Monitor (via accelerometer variance as proxy) ─────────────────

  void _startThermalMonitor() {
    // Use accelerometer noise as a rough thermal proxy:
    // high-end devices throttle CPU when hot, causing jitter.
    // Real thermal API not available in Flutter without platform channel.
    // We use frame time variance instead.
    _accelSub = accelerometerEventStream().listen((_) {});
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
    final frameScore = avgMs < 16.67 ? 1.0 : avgMs < 25 ? 0.8 : avgMs < 33 ? 0.5 : 0.2;
    
    // Penalize for high variance (unstable framerate)
    final stabilityScore = variance < 10 ? 1.0 : variance < 30 ? 0.6 : 0.2;
    
    // Battery score
    final batteryScore = _isCharging ? 1.0 : _batteryLevel;
    
    // Combined with stability weight
    final combined = (frameScore * 0.35 + stabilityScore * 0.25 + batteryScore * 0.4);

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
      if (kDebugMode) debugPrint('[PerfEngine] _savePrefs failed: $e');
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
      if (kDebugMode) debugPrint('[PerfEngine] _loadPrefs failed: $e');
    }
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onFrameTimings);
    _monitorTimer?.cancel();
    _accelSub?.cancel();
    super.dispose();
  }
}

// ─── AdaptiveWidget ──────────────────────────────────────────────────────────
/// Wraps a widget and rebuilds when the performance tier changes.
// TODO(#133): Move to lib/widgets/ — see file header.
class AdaptiveWidget extends StatelessWidget {
  final Widget Function(BuildContext context, PerformanceProfile profile) builder;

  const AdaptiveWidget({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AdaptivePerformanceEngine(),
      builder: (ctx, _) =>
          builder(ctx, AdaptivePerformanceEngine().profile),
    );
  }
}

// ─── BatteryAwareParticles ────────────────────────────────────────────────────
/// Renders particles only when performance tier allows it.
// TODO(#133): Move to lib/widgets/ — see file header.
class BatteryAwareParticles extends StatelessWidget {
  final Widget Function(int count) builder;
  final Widget? fallback;

  const BatteryAwareParticles({
    super.key,
    required this.builder,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    return AdaptiveWidget(
      builder: (ctx, profile) {
        if (!profile.enableParticles || profile.particleCount == 0) {
          return fallback ?? const SizedBox.shrink();
        }
        return builder(profile.particleCount);
      },
    );
  }
}
