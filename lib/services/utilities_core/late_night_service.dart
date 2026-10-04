import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'package:flutter/material.dart';


/// Late Night Service — makes late night mode actually work `lib/screens/rituals/late_night_mode_page.dart:16`
/// Checks every minute if current time is within user’s window and exposes `isNightActive`.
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

  bool get isEnabled => // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getBool(_enabledKey) ?? true;
  bool get cozyVoiceEnabled => // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getBool(_cozyVoiceKey) ?? true;
  bool get reduceAnimationsEnabled => // TODO(Architecture): Migrate PrefsCache.instance to DI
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
    final start = _decode(// TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getString(_startKey), const TimeOfDay(hour: 23, minute: 0));
    final end = _decode(// TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getString(_endKey), const TimeOfDay(hour: 6, minute: 0));
    final s = start.hour * 60 + start.minute;
    final e = end.hour * 60 + end.minute;
    return s > e ? (nowMin >= s || nowMin <= e) : (nowMin >= s && nowMin <= e);
  }

  void start() {
    _timer?.cancel();
    _check();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _check());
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

  void refresh() => _check();

  void dispose() {
    stop();
    notifier.dispose();
  }
}
