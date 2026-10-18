import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'package:flutter/material.dart';

/// Late Night Service — makes late night mode actually work
/// Uses adaptive next-boundary scheduling instead of redundant 1-minute wake loops (PERF-009, PERF-010).
/// App can listen to `notifier` to apply dark filter / reduce animations / cozy voice.
/// Singleton with ValueNotifier for reactive UI.
class LateNightService {
  LateNightService._();
  static final LateNightService instance = LateNightService._();

  static const String _enabledKey = 'late_night_enabled_v2';
  static const String _startKey = 'late_night_start_v2';
  static const String _endKey = 'late_night_end_v2';
  static const String _cozyVoiceKey = 'late_night_cozy_voice_v2';
  static const String _reduceAnimationsKey = 'late_night_reduce_animations_v2';

  final ValueNotifier<bool> notifier = ValueNotifier<bool>(false);
  Timer? _timer;
  bool _lastActive = false;

  bool get isEnabled => PrefsCache.instance.getBool(_enabledKey) ?? false;
  bool get cozyVoiceEnabled => PrefsCache.instance.getBool(_cozyVoiceKey) ?? false;
  bool get reduceAnimationsEnabled =>
      PrefsCache.instance.getBool(_reduceAnimationsKey) ?? false;

  TimeOfDay _decode(String? raw, TimeOfDay fallback) {
    if (raw == null || !raw.contains(':')) return fallback;
    final p = raw.split(':');
    final h = int.tryParse(p.first);
    final m = int.tryParse(p.last);
    if (h == null || m == null) return fallback;
    return TimeOfDay(hour: h, minute: m);
  }

  bool get isNightActive {
    if (!isEnabled) return false;
    final now = TimeOfDay.now();
    final nowMin = now.hour * 60 + now.minute;
    final start = _decode(
      PrefsCache.instance.getString(_startKey),
      const TimeOfDay(hour: 23, minute: 0),
    );
    final end = _decode(
      PrefsCache.instance.getString(_endKey),
      const TimeOfDay(hour: 6, minute: 0),
    );
    final s = start.hour * 60 + start.minute;
    final e = end.hour * 60 + end.minute;
    return s > e ? (nowMin >= s || nowMin <= e) : (nowMin >= s && nowMin <= e);
  }

  void start() {
    _scheduleNextCheck();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _check() {
    final active = isNightActive;
    if (active != _lastActive) {
      _lastActive = active;
      notifier.value = active;
    } else if (notifier.value != active) {
      notifier.value = active;
    }
  }

  Duration _calculateNextDelay() {
    if (!isEnabled) return const Duration(minutes: 15);
    final now = TimeOfDay.now();
    final nowMin = now.hour * 60 + now.minute;
    final start = _decode(
      PrefsCache.instance.getString(_startKey),
      const TimeOfDay(hour: 23, minute: 0),
    );
    final end = _decode(
      PrefsCache.instance.getString(_endKey),
      const TimeOfDay(hour: 6, minute: 0),
    );
    final s = start.hour * 60 + start.minute;
    final e = end.hour * 60 + end.minute;

    int minutesToBoundary;
    final active = s > e ? (nowMin >= s || nowMin <= e) : (nowMin >= s && nowMin <= e);
    if (active) {
      minutesToBoundary = e >= nowMin ? (e - nowMin) : (1440 - nowMin + e);
    } else {
      minutesToBoundary = s >= nowMin ? (s - nowMin) : (1440 - nowMin + s);
    }

    if (minutesToBoundary <= 1) {
      return const Duration(seconds: 30);
    }
    // Cap next wake to 15 minutes max, but sleep longer when hours away (PERF-009, PERF-010)
    final delayMinutes = minutesToBoundary.clamp(1, 15);
    return Duration(minutes: delayMinutes);
  }

  void _scheduleNextCheck() {
    _timer?.cancel();
    _check();
    if (!isEnabled) {
      // If disabled, check on refresh or after 15 minutes
      _timer = Timer(const Duration(minutes: 15), _scheduleNextCheck);
      return;
    }
    final delay = _calculateNextDelay();
    _timer = Timer(delay, _scheduleNextCheck);
  }

  void refresh() {
    _scheduleNextCheck();
  }

  void dispose() {
    stop();
    notifier.dispose();
  }
}
