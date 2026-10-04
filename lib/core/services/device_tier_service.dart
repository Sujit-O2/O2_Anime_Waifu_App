/// C37 — Device Tier Service
///
/// Classifies the device into [DeviceTier.high], [DeviceTier.mid], or
/// [DeviceTier.low] at startup using available platform signals (CPU cores,
/// total RAM hint via platform channel).  Downstream services query this
/// singleton to decide whether to enable particles, blur, etc.
///
/// ### Integration
/// ```dart
/// await DeviceTierService.instance.init();
/// // later:
/// if (DeviceTierService.instance.shouldEnableParticles) {
///   // start particle system
/// }
/// ```
library;

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:anime_waifu/config/optimized_performance.dart';
import 'package:anime_waifu/utils/app_logger.dart';

// ─────────────────────────────────────────────────────────────────────────────
// DeviceTier enum
// ─────────────────────────────────────────────────────────────────────────────

/// Coarse device capability bucket.
enum DeviceTier {
  /// Flagship (≥8 cores, ≥4GB RAM, capable screen).
  high,

  /// Mid-range (4–7 cores or limited RAM).
  mid,

  /// Budget / very old device (≤4 cores or ≤2GB RAM).
  low,
}

// ─────────────────────────────────────────────────────────────────────────────
// DeviceTierService
// ─────────────────────────────────────────────────────────────────────────────

/// Singleton that detects the device tier once at startup.
///
/// Detection uses:
///   1. `dart:io`'s `Platform.numberOfProcessors` (always available)
///   2. Android `ActivityManager.getMemoryInfo()` via MethodChannel
///      (falls back gracefully on failure / iOS / web)
class DeviceTierService {
  // ── Singleton ──────────────────────────────────────────────────────────
  DeviceTierService._();
  static final DeviceTierService instance = DeviceTierService._();

  static const String _tag = 'DeviceTier';

  // ── Platform channel ───────────────────────────────────────────────────
  /// Optional channel for reading total RAM from Kotlin/Android.
  ///
  /// The host side should respond to `getDeviceInfo` with:
  ///   `{ 'totalRamMb': int }`
  ///
  /// If the channel is absent or the call fails the service gracefully falls
  /// back to CPU-core-only classification.
  static const MethodChannel _channel =
      MethodChannel('anime_waifu/device_info');

  // ── State ──────────────────────────────────────────────────────────────
  DeviceTier _tier = DeviceTier.mid; // safe default
  bool _initialized = false;
  int _ramMb = 0;
  int _cpuCores = 0;

  // ── Lifecycle ──────────────────────────────────────────────────────────

  /// Detects the device tier. Safe to call multiple times (no-op after first).
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    _cpuCores = Platform.numberOfProcessors;
    _ramMb = await _readRamMb();
    _tier = _classify(_cpuCores, _ramMb);

    AppLogger.info(
      _tag,
      'Detected tier=$_tier cores=$_cpuCores ram=${_ramMb}MB',
    );
  }

  // ── RAM reading ────────────────────────────────────────────────────────

  Future<int> _readRamMb() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'getDeviceInfo',
      );
      final ram = result?['totalRamMb'];
      if (ram is int) return ram;
    } catch (e) {
      AppLogger.debug(_tag, 'RAM channel unavailable ($e) — using CPU only');
    }
    return 0; // unknown
  }

  // ── Classification ─────────────────────────────────────────────────────

  static DeviceTier _classify(int cores, int ramMb) {
    // RAM is the most reliable signal when available.
    if (ramMb > 0) {
      if (ramMb >= 6000 && cores >= 6) return DeviceTier.high;
      if (ramMb >= 3000 && cores >= 4) return DeviceTier.mid;
      return DeviceTier.low;
    }
    // Fallback: CPU-cores only (same logic as PerformanceConfig.deviceTier).
    if (cores >= 8) return DeviceTier.high;
    if (cores >= 4) return DeviceTier.mid;
    return DeviceTier.low;
  }

  // ── Public API ─────────────────────────────────────────────────────────

  /// Current device tier.
  DeviceTier get tier => _tier;

  /// `true` when particle effects should be enabled.
  bool get shouldEnableParticles =>
      _tier == DeviceTier.high || _tier == DeviceTier.mid;

  /// `true` when BackdropFilter / blur should be enabled.
  bool get shouldEnableBlur => _tier != DeviceTier.low;

  /// ListView `cacheExtent` appropriate for this tier.
  double get maxListCacheExtent {
    switch (_tier) {
      case DeviceTier.high:
        return PerformanceConfig.listCacheExtent * 2;
      case DeviceTier.mid:
        return PerformanceConfig.listCacheExtent;
      case DeviceTier.low:
        return PerformanceConfig.listCacheExtent * 0.5;
    }
  }

  /// Multiplier applied to animation durations (< 1.0 = faster on strong
  /// devices, > 1.0 = slower/disabled on weak ones).
  double get animationMultiplier {
    switch (_tier) {
      case DeviceTier.high:
        return 1.0;
      case DeviceTier.mid:
        return 1.0;
      case DeviceTier.low:
        return 0.5; // halve durations on budget devices
    }
  }

  /// Adaptive particle count for the current tier.
  int get adaptiveParticleCount {
    switch (_tier) {
      case DeviceTier.high:
        return PerformanceConfig.maxParticles;
      case DeviceTier.mid:
        return (PerformanceConfig.maxParticles * 0.7).round();
      case DeviceTier.low:
        return 0;
    }
  }

  // ── Debug helpers ───────────────────────────────────────────────────────

  /// Force-override the tier (for testing only).
  @visibleForTesting
  void overrideTier(DeviceTier t) => _tier = t;
}

// Expose the same [DeviceTier] enum from optimized_performance.dart if needed
// so callers can import just this file.
// ignore: avoid_classes_with_only_static_members
