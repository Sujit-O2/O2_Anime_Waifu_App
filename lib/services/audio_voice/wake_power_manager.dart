// FEAT-VOX-004 — Adaptive Wake-Word Power Management
//
// Battery-aware duty cycling for the always-on ONNX wake-word listener
// (`lib/utils/load_wakeword_code.dart`).
//
//   • ≤20 % battery → saver profile: the classifier runs on every 4th audio
//     chunk, the VAD gate needs 40 silent windows before sleeping, and the
//     silence threshold is tightened (fewer, louder speech onsets).
//   • screen off    → inference suspended entirely: a wake word cannot be
//     spoken at a dark display, and the mic pipeline is the dominant drain.
//   • ≤50 %         → balanced profile (every 2nd chunk).
//   • otherwise     → performance profile (every chunk, stock VAD windows).
//
// The manager also estimates battery drain (%/h) from persisted level
// samples and exposes a [WakePowerDebugSnapshot] for the debug readout.
//
// It is standalone-safe: [WakePowerManager.instance] works without the
// wake-word service. When `WakeWordService.attachPowerManager` is called the
// service consults [shouldInfer] for every audio chunk, so the manager can be
// attached or detached at runtime without restarting the audio pipeline.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:ui' show AppLifecycleState;

import 'package:battery_plus/battery_plus.dart' show BatteryState;
import 'package:flutter/foundation.dart' show ChangeNotifier, visibleForTesting;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter/widgets.dart'
    show WidgetsBinding, WidgetsBindingObserver;

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/core/services/battery_aware_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';

const String _kTag = 'WakePower';

/// Battery level at or below which the saver profile is applied.
const int _kSaverThreshold = 20;

/// Battery level at or below which the balanced profile is applied.
const int _kBalancedThreshold = 50;

/// How often a level sample is recorded when the level has not changed.
const Duration _kSampleInterval = Duration(minutes: 5);

/// How often the in-memory samples are flushed to prefs.
const Duration _kPersistInterval = Duration(minutes: 5);

/// Sliding window used to count classifier invocations.
const Duration _kRateLimitWindow = Duration(minutes: 1);

// ─────────────────────────────────────────────────────────────────────────────
// Battery source abstraction (unit-testable without platform channels)
// ─────────────────────────────────────────────────────────────────────────────

/// Minimal read-only view of the battery used by [WakePowerManager].
///
/// [BatteryAwareService] is a concrete singleton, so this interface keeps the
/// power manager testable: tests inject a fake instead of the real plugin.
abstract class WakeBatterySource {
  /// Current battery percentage (0–100).
  int get batteryLevel;

  /// Current OS battery state.
  BatteryState get batteryState;

  /// Whether the device is currently treated as power-saving.
  bool get isSaving;
}

/// Adapts the app-wide [BatteryAwareService] to [WakeBatterySource].
class BatteryAwareSource implements WakeBatterySource {
  BatteryAwareSource([this._battery]);

  final BatteryAwareService? _battery;

  BatteryAwareService get _service => _battery ?? BatteryAwareService.instance;

  @override
  int get batteryLevel => _service.batteryLevel;

  @override
  BatteryState get batteryState => _service.batteryState;

  @override
  bool get isSaving => _service.isSaving;
}

// ─────────────────────────────────────────────────────────────────────────────
// Duty-cycle profiles
// ─────────────────────────────────────────────────────────────────────────────

/// A duty-cycle profile applied to the wake-word inference loop.
///
/// All fields are relative to the stock [performance] profile, which mirrors
/// the constants the wake-word service shipped with before adaptive cycling.
class WakePowerProfile {
  const WakePowerProfile({
    required this.name,
    required this.inferenceStride,
    required this.vadSilenceWindowsToSleep,
    required this.vadVoiceWindowsToWake,
    required this.vadThresholdMultiplier,
    required this.maxInferencesPerMinute,
    required this.suspendInference,
  });

  /// Stable identifier, also used by [WakePowerDebugSnapshot].
  final String name;

  /// Run the classifier on every Nth audio chunk (1 = every chunk).
  final int inferenceStride;

  /// Consecutive silent windows before the VAD gate suspends inference.
  final int vadSilenceWindowsToSleep;

  /// Consecutive voiced windows needed to re-arm the VAD gate.
  final int vadVoiceWindowsToWake;

  /// Multiplier applied to the VAD silence RMS threshold (>1 = stricter).
  final double vadThresholdMultiplier;

  /// Sliding-window cap on classifier invocations (0 = unlimited).
  final int maxInferencesPerMinute;

  /// When true, inference is suspended entirely (screen off / user override).
  final bool suspendInference;

  /// Stock behaviour — no duty cycling at all.
  static const WakePowerProfile performance = WakePowerProfile(
    name: 'performance',
    inferenceStride: 1,
    vadSilenceWindowsToSleep: 12,
    vadVoiceWindowsToWake: 2,
    vadThresholdMultiplier: 1.0,
    maxInferencesPerMinute: 0,
    suspendInference: false,
  );

  /// Every second chunk, longer VAD sleeps.
  static const WakePowerProfile balanced = WakePowerProfile(
    name: 'balanced',
    inferenceStride: 2,
    vadSilenceWindowsToSleep: 20,
    vadVoiceWindowsToWake: 3,
    vadThresholdMultiplier: 1.25,
    maxInferencesPerMinute: 240,
    suspendInference: false,
  );

  /// Every fourth chunk, long VAD sleeps, strict silence gate.
  static const WakePowerProfile saver = WakePowerProfile(
    name: 'saver',
    inferenceStride: 4,
    vadSilenceWindowsToSleep: 40,
    vadVoiceWindowsToWake: 4,
    vadThresholdMultiplier: 1.5,
    maxInferencesPerMinute: 90,
    suspendInference: false,
  );

  /// Inference suspended — the listener is kept alive but idle.
  static const WakePowerProfile suspended = WakePowerProfile(
    name: 'suspended',
    inferenceStride: 1,
    vadSilenceWindowsToSleep: 12,
    vadVoiceWindowsToWake: 2,
    vadThresholdMultiplier: 1.0,
    maxInferencesPerMinute: 0,
    suspendInference: true,
  );

  /// Chooses the profile for the current battery + screen state.
  ///
  /// Screen-off always wins: there is no point listening to a dark display.
  factory WakePowerProfile.resolve({
    required int batteryLevel,
    required bool isSaving,
    required bool screenOff,
  }) {
    if (screenOff) return suspended;
    if (batteryLevel <= _kSaverThreshold || isSaving) return saver;
    if (batteryLevel <= _kBalancedThreshold) return balanced;
    return performance;
  }

  @override
  String toString() => 'WakePowerProfile($name '
      'stride=$inferenceStride '
      'vadSleep=$vadSilenceWindowsToSleep '
      'vadWake=$vadVoiceWindowsToWake '
      'vadThr=x$vadThresholdMultiplier '
      'cap=$maxInferencesPerMinute/min '
      'suspend=$suspendInference)';
}

// ─────────────────────────────────────────────────────────────────────────────
// Drain estimator
// ─────────────────────────────────────────────────────────────────────────────

/// One persisted battery level observation.
class WakePowerSample {
  const WakePowerSample({
    required this.timestampMs,
    required this.level,
    required this.charging,
  });

  final int timestampMs;
  final int level;
  final bool charging;

  Map<String, dynamic> toJson() => <String, dynamic>{
    't': timestampMs,
    'l': level,
    'c': charging,
  };

  static WakePowerSample? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final t = raw['t'];
    final l = raw['l'];
    if (t is! int || l is! int) return null;
    final c = raw['c'];
    return WakePowerSample(
      timestampMs: t,
      level: l,
      charging: c == true || c == 1,
    );
  }
}

/// Estimates battery drain in percent per hour from level deltas.
///
/// Samples are persisted (JSON list under [PrefsKeys.wakePowerDrainSamples]) so
/// the estimate survives restarts. Only discharging windows with a plausible
/// gap are counted: charging samples, clock jumps, and level *increases* while
/// "discharging" would otherwise poison the average.
class WakePowerDrainEstimator {
  WakePowerDrainEstimator({
    this.window = const Duration(hours: 6),
    this.minWindow = const Duration(minutes: 15),
    this.maxGap = const Duration(minutes: 15),
    this.maxSamples = 256,
  });

  /// Samples older than this are discarded.
  final Duration window;

  /// Minimum accumulated discharging time before an estimate is reported.
  final Duration minWindow;

  /// Consecutive samples further apart than this are not comparable.
  final Duration maxGap;

  /// Upper bound on retained samples.
  final int maxSamples;

  final List<WakePowerSample> _samples = <WakePowerSample>[];

  /// Number of retained samples.
  int get sampleCount => _samples.length;

  /// Most recent sample, if any.
  WakePowerSample? get lastSample =>
      _samples.isEmpty ? null : _samples.last;

  /// Records [sample], trimming the list to [window] / [maxSamples].
  void add(WakePowerSample sample) {
    _samples.add(sample);
    final cutoff = sample.timestampMs - window.inMilliseconds;
    _samples.removeWhere((s) => s.timestampMs < cutoff);
    if (_samples.length > maxSamples) {
      _samples.removeRange(0, _samples.length - maxSamples);
    }
  }

  /// Estimated drain in percent per hour, or `null` when there is not enough
  /// trustworthy history yet.
  double? get percentPerHour {
    if (_samples.length < 2) return null;
    var drain = 0.0;
    var hours = 0.0;
    for (var i = 1; i < _samples.length; i++) {
      final prev = _samples[i - 1];
      final next = _samples[i];
      if (prev.charging || next.charging) continue;
      final gapMs = next.timestampMs - prev.timestampMs;
      if (gapMs <= 0 || gapMs > maxGap.inMilliseconds) continue;
      final levelDelta = prev.level - next.level;
      if (levelDelta <= 0) continue;
      drain += levelDelta;
      hours += gapMs / 3600000.0;
    }
    if (hours < minWindow.inMilliseconds / 3600000.0) return null;
    return drain / hours;
  }

  /// Drops every sample.
  void clear() => _samples.clear();

  /// Serialises the samples for prefs persistence.
  String serialize() => jsonEncode(
    _samples.map((s) => s.toJson()).toList(growable: false),
  );

  /// Restores samples previously written by [serialize].
  void deserialize(String? raw) {
    _samples.clear();
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      for (final item in decoded) {
        final sample = WakePowerSample.fromJson(item);
        if (sample != null) _samples.add(sample);
      }
    } on Object catch (e) {
      AppLogger.warn(_kTag, 'drain sample restore failed: $e');
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Debug readout
// ─────────────────────────────────────────────────────────────────────────────

/// Immutable snapshot of the manager's live state, for the debug page / logs.
class WakePowerDebugSnapshot {
  const WakePowerDebugSnapshot({
    required this.timestampMs,
    required this.batteryLevel,
    required this.batteryState,
    required this.isAdaptiveEnabled,
    required this.isScreenOff,
    required this.profileName,
    required this.inferenceStride,
    required this.vadSilenceWindowsToSleep,
    required this.vadVoiceWindowsToWake,
    required this.vadThresholdMultiplier,
    required this.maxInferencesPerMinute,
    required this.inferencesInLastMinute,
    required this.drainPercentPerHour,
    required this.sampleCount,
    required this.estimatedMinutesRemaining,
  });

  final int timestampMs;
  final int batteryLevel;
  final String batteryState;
  final bool isAdaptiveEnabled;
  final bool isScreenOff;
  final String profileName;
  final int inferenceStride;
  final int vadSilenceWindowsToSleep;
  final int vadVoiceWindowsToWake;
  final double vadThresholdMultiplier;
  final int maxInferencesPerMinute;
  final int inferencesInLastMinute;
  final double? drainPercentPerHour;
  final int sampleCount;
  final double? estimatedMinutesRemaining;

  Map<String, dynamic> toMap() => <String, dynamic>{
    'timestampMs': timestampMs,
    'batteryLevel': batteryLevel,
    'batteryState': batteryState,
    'isAdaptiveEnabled': isAdaptiveEnabled,
    'isScreenOff': isScreenOff,
    'profileName': profileName,
    'inferenceStride': inferenceStride,
    'vadSilenceWindowsToSleep': vadSilenceWindowsToSleep,
    'vadVoiceWindowsToWake': vadVoiceWindowsToWake,
    'vadThresholdMultiplier': vadThresholdMultiplier,
    'maxInferencesPerMinute': maxInferencesPerMinute,
    'inferencesInLastMinute': inferencesInLastMinute,
    'drainPercentPerHour': drainPercentPerHour,
    'sampleCount': sampleCount,
    'estimatedMinutesRemaining': estimatedMinutesRemaining,
  };

  @override
  String toString() {
    final drain = drainPercentPerHour;
    final drainText = drain == null
        ? '?'
        : '${drain.toStringAsFixed(2)}%/h';
    final remaining = estimatedMinutesRemaining;
    final remainingText = remaining == null
        ? '?'
        : '${remaining.toStringAsFixed(0)}min';
    return 'WakePower[$profileName] battery=$batteryLevel% '
        'state=$batteryState screenOff=$isScreenOff '
        'stride=$inferenceStride '
        'vadSleep=$vadSilenceWindowsToSleep '
        'vadWake=$vadVoiceWindowsToWake '
        'vadThr=x$vadThresholdMultiplier '
        'cap=$maxInferencesPerMinute/min '
        'recent=$inferencesInLastMinute '
        'drain=$drainText samples=$sampleCount '
        'remaining=$remainingText';
  }
}

/// Probe for the display state. `true` = screen on.
///
/// Injected so tests can drive screen-off without a platform channel; the
/// default implementation calls a native method that is expected to be added
/// alongside the power manager.
typedef WakeScreenStateProbe = Future<bool> Function();

// ─────────────────────────────────────────────────────────────────────────────
// Manager
// ─────────────────────────────────────────────────────────────────────────────

/// Battery-adaptive duty cycling for the wake-word listener.
///
/// ## Lifecycle
/// Call [start] once at app start (after `runApp`) and [stop] when the app is
/// torn down. [start] registers a [WidgetsBindingObserver] so the manager sees
/// app lifecycle changes and refreshes on a timer.
///
/// ## Wiring
/// `WakeWordService.attachPowerManager(manager)` makes the listener call
/// [shouldInfer] for every audio chunk. Without that call the manager still
/// runs, still estimates drain, and still exposes [debugSnapshot] — it just
/// does not throttle anything.
class WakePowerManager extends ChangeNotifier with WidgetsBindingObserver {
  WakePowerManager({
    WakeBatterySource? battery,
    WakeScreenStateProbe? screenProbe,
    WakePowerDrainEstimator? estimator,
    bool? adaptiveEnabled,
    Duration pollInterval = const Duration(seconds: 5),
  })  : _battery = battery ?? BatteryAwareSource(),
        _screenProbe = screenProbe ?? _defaultScreenProbe,
        _estimator = estimator ?? WakePowerDrainEstimator(),
        _adaptiveEnabled = adaptiveEnabled ?? _readPersistedEnabled(),
        _pollInterval = pollInterval {
    _profile = WakePowerProfile.resolve(
      batteryLevel: _safeBatteryLevel(),
      isSaving: _safeIsSaving(),
      screenOff: false,
    );
  }

  /// App-wide singleton.
  static final WakePowerManager instance = WakePowerManager();

  /// Method channel used by the default [WakeScreenStateProbe].
  ///
  /// The native side is expected to answer `isScreenOn` with a bool. Until it
  /// does, the probe reports "unknown" (via [Object] catch) and the lifecycle
  /// observer remains the only screen-off signal.
  @visibleForTesting
  static const MethodChannelProxy screenChannel = MethodChannelProxy(
    'com.example.anime_waifu/screen_state',
  );

  static bool _readPersistedEnabled() =>
      PrefsCache.getBool(PrefsKeys.wakePowerAdaptiveEnabled) ?? true;

  static Future<bool> _defaultScreenProbe() => screenChannel.isScreenOn();

  final WakeBatterySource _battery;
  final WakeScreenStateProbe? _screenProbe;
  final WakePowerDrainEstimator _estimator;
  final Duration _pollInterval;

  Timer? _pollTimer;
  bool _started = false;
  bool _lifecycleRegistered = false;
  bool _disposed = false;

  late bool _adaptiveEnabled;
  bool _screenOff = false;
  bool _appInBackground = false;
  bool _screenProbeUnavailable = false;
  late WakePowerProfile _profile;

  final List<int> _inferenceTimestamps = <int>[];
  int _inferenceCount = 0;

  int? _lastSampleLevel;
  bool? _lastSampleCharging;
  int _lastSampleMs = 0;
  int _lastPersistMs = 0;

  // ── Getters ────────────────────────────────────────────────────────────

  /// Whether adaptive duty cycling is enabled (persisted setting).
  bool get isAdaptiveEnabled => _adaptiveEnabled;

  /// Active duty-cycle profile.
  WakePowerProfile get profile => _profile;

  /// Whether the display is currently off (or the app is backgrounded).
  bool get isScreenOff => _screenOff;

  /// Whether the manager is polling.
  bool get isStarted => _started;

  /// Estimated drain in percent per hour, or `null` without enough history.
  double? get drainPercentPerHour => _estimator.percentPerHour;

  /// Number of samples backing [drainPercentPerHour].
  int get sampleCount => _estimator.sampleCount;

  /// Total classifier invocations allowed by [shouldInfer] since [start].
  int get inferenceCount => _inferenceCount;

  /// Classifier invocations allowed in the last minute.
  int get inferencesInLastMinute => _countRecentInferences();

  // ── Lifecycle ───────────────────────────────────────────────────────────

  /// Starts polling + lifecycle observation. Safe to call repeatedly.
  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    _registerLifecycleObserver();
    _estimator.deserialize(PrefsCache.getString(PrefsKeys.wakePowerDrainSamples));
    await refresh();
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_pollInterval, (_) => unawaited(_onTick()));
    AppLogger.info(
      _kTag,
      'started (adaptive=$_adaptiveEnabled profile=${_profile.name})',
    );
  }

  /// Stops polling and flushes the drain samples.
  Future<void> stop() async {
    if (!_started) return;
    _started = false;
    _pollTimer?.cancel();
    _pollTimer = null;
    _unregisterLifecycleObserver();
    await _persistSamples();
    AppLogger.info(_kTag, 'stopped');
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _pollTimer?.cancel();
    _pollTimer = null;
    _unregisterLifecycleObserver();
    super.dispose();
  }

  // ── Settings ────────────────────────────────────────────────────────────

  /// Enables/disables adaptive duty cycling and persists the choice.
  Future<void> setAdaptiveEnabled(bool value) async {
    if (_adaptiveEnabled == value) return;
    _adaptiveEnabled = value;
    await PrefsCache.setBool(PrefsKeys.wakePowerAdaptiveEnabled, value);
    AppLogger.info(_kTag, 'adaptive → $value');
    await refresh();
    notifyListeners();
  }

  // ── Refresh ─────────────────────────────────────────────────────────────

  /// Re-reads battery + screen state and recomputes the profile.
  Future<void> refresh() async {
    if (_disposed) return;

    final level = _safeBatteryLevel();
    final charging = _safeCharging();
    _recordSample(level, charging);

    final screenOff = await _resolveScreenOff();
    final profile = _adaptiveEnabled
        ? WakePowerProfile.resolve(
            batteryLevel: level,
            isSaving: _safeIsSaving(),
            screenOff: screenOff,
          )
        : WakePowerProfile.performance;

    final changed = profile.name != _profile.name || screenOff != _screenOff;
    _profile = profile;
    _screenOff = screenOff;

    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastPersistMs >= _kPersistInterval.inMilliseconds) {
      _lastPersistMs = now;
      await _persistSamples();
    }

    if (changed) {
      AppLogger.info(
        _kTag,
        'profile → ${profile.name} '
        '(level=$level% charging=$charging screenOff=$screenOff '
        'drain=${drainPercentPerHour?.toStringAsFixed(2) ?? '?'}%/h)',
      );
      notifyListeners();
    }
  }

  // ── Duty cycling ────────────────────────────────────────────────────────

  /// Decides whether the wake-word classifier may run for chunk [chunkIndex].
  ///
  /// Returns `false` when the profile suspends inference, when the chunk is
  /// skipped by the stride, or when the per-minute rate cap is exhausted.
  bool shouldInfer(int chunkIndex) {
    if (!_adaptiveEnabled) return true;
    final profile = _profile;
    if (profile.suspendInference) return false;
    if (profile.inferenceStride > 1 &&
        chunkIndex % profile.inferenceStride != 0) {
      return false;
    }
    return _allowByRateLimit(profile);
  }

  /// Current debug readout (also used by the debug page).
  WakePowerDebugSnapshot get debugSnapshot {
    final level = _safeBatteryLevel();
    final drain = drainPercentPerHour;
    final remaining = (drain != null && drain > 0 && level > 0)
        ? (level / drain) * 60.0
        : null;
    return WakePowerDebugSnapshot(
      timestampMs: DateTime.now().millisecondsSinceEpoch,
      batteryLevel: level,
      batteryState: _safeBatteryState().name,
      isAdaptiveEnabled: _adaptiveEnabled,
      isScreenOff: _screenOff,
      profileName: _profile.name,
      inferenceStride: _profile.inferenceStride,
      vadSilenceWindowsToSleep: _profile.vadSilenceWindowsToSleep,
      vadVoiceWindowsToWake: _profile.vadVoiceWindowsToWake,
      vadThresholdMultiplier: _profile.vadThresholdMultiplier,
      maxInferencesPerMinute: _profile.maxInferencesPerMinute,
      inferencesInLastMinute: _countRecentInferences(),
      drainPercentPerHour: drain,
      sampleCount: _estimator.sampleCount,
      estimatedMinutesRemaining: remaining,
    );
  }

  // ── WidgetsBindingObserver ──────────────────────────────────────────────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final background = state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached;
    if (background == _appInBackground) return;
    _appInBackground = background;
    AppLogger.info(_kTag, 'lifecycle ${state.name} → background=$background');
    unawaited(refresh());
  }

  // ── Internals ───────────────────────────────────────────────────────────

  Future<void> _onTick() async {
    try {
      await refresh();
    } on Object catch (e, st) {
      AppLogger.warn(_kTag, 'tick failed: $e');
      AppLogger.error(_kTag, 'tick failed', e, st);
    }
  }

  int _safeBatteryLevel() {
    try {
      final level = _battery.batteryLevel;
      return level < 0 || level > 100 ? 100 : level;
    } on Object {
      return 100;
    }
  }

  BatteryState _safeBatteryState() {
    try {
      return _battery.batteryState;
    } on Object {
      return BatteryState.unknown;
    }
  }

  bool _safeIsSaving() {
    try {
      return _battery.isSaving;
    } on Object {
      return false;
    }
  }

  bool _safeCharging() {
    final state = _safeBatteryState();
    return state == BatteryState.charging || state == BatteryState.full;
  }

  Future<bool> _resolveScreenOff() async {
    if (_appInBackground) return true;
    final probe = _screenProbe;
    if (probe == null || _screenProbeUnavailable) return _screenOff;
    try {
      final on = await probe();
      return !on;
    } on Object {
      _screenProbeUnavailable = true;
      AppLogger.warn(
        _kTag,
        'screen probe unavailable — falling back to lifecycle only',
      );
      return _screenOff;
    }
  }

  void _recordSample(int level, bool charging) {
    if (level < 0 || level > 100) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final lastLevel = _lastSampleLevel;
    final lastCharging = _lastSampleCharging;
    if (lastLevel == level &&
        lastCharging == charging &&
        now - _lastSampleMs < _kSampleInterval.inMilliseconds) {
      return;
    }
    _lastSampleLevel = level;
    _lastSampleCharging = charging;
    _lastSampleMs = now;
    _estimator.add(
      WakePowerSample(timestampMs: now, level: level, charging: charging),
    );
  }

  Future<void> _persistSamples() async {
    try {
      await PrefsCache.setString(
        PrefsKeys.wakePowerDrainSamples,
        _estimator.serialize(),
      );
    } on Object catch (e) {
      AppLogger.warn(_kTag, 'persist samples failed: $e');
    }
  }

  bool _allowByRateLimit(WakePowerProfile profile) {
    final limit = profile.maxInferencesPerMinute;
    if (limit <= 0) {
      _inferenceCount++;
      return true;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    _inferenceTimestamps.removeWhere(
      (t) => now - t > _kRateLimitWindow.inMilliseconds,
    );
    if (_inferenceTimestamps.length >= limit) return false;
    _inferenceTimestamps.add(now);
    _inferenceCount++;
    return true;
  }

  int _countRecentInferences() {
    final now = DateTime.now().millisecondsSinceEpoch;
    _inferenceTimestamps.removeWhere(
      (t) => now - t > _kRateLimitWindow.inMilliseconds,
    );
    return _inferenceTimestamps.length;
  }

  void _registerLifecycleObserver() {
    if (_lifecycleRegistered) return;
    try {
      WidgetsBinding.instance.addObserver(this);
      _lifecycleRegistered = true;
    } on Object {
      // No binding (pure unit test) — lifecycle suspension is unavailable.
    }
  }

  void _unregisterLifecycleObserver() {
    if (!_lifecycleRegistered) return;
    try {
      WidgetsBinding.instance.removeObserver(this);
    } on Object {
      // Already torn down.
    }
    _lifecycleRegistered = false;
  }
}

/// Thin indirection over [MethodChannel] so the default screen probe can be
/// unit-tested without a platform channel.
class MethodChannelProxy {
  const MethodChannelProxy(this.name);

  final String name;

  Future<bool> isScreenOn() async {
    final channel = MethodChannel(name);
    final result = await channel.invokeMethod<bool>('isScreenOn');
    return result ?? true;
  }
}
