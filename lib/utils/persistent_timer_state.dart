import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';

import 'package:anime_waifu/utils/app_logger.dart';

/// A restored timer snapshot, already fast-forwarded for the wall-clock time
/// that passed while the app was backgrounded / killed.
class TimerSnapshot {
  const TimerSnapshot({
    required this.remainingSeconds,
    required this.running,
    required this.paused,
    required this.elapsedWhileAway,
    this.extra = const {},
  });

  /// Seconds left on the timer *after* accounting for [elapsedWhileAway].
  final int remainingSeconds;
  final bool running;
  final bool paused;

  /// How many seconds passed between the last save and the restore.
  final int elapsedWhileAway;

  /// Page-specific state (phase, session counts, selected durations, …).
  final Map<String, dynamic> extra;

  /// True when the timer ran out while the app was not in the foreground.
  bool get expiredWhileAway => running && !paused && remainingSeconds <= 0;
}

/// Persists countdown-timer state to `SharedPreferences` so an in-progress
/// timer survives app backgrounding, process death and page navigation.
///
/// Usage:
/// ```dart
/// final _store = PersistentTimerState('focus_timer');
///
/// // in initState
/// final snap = _store.restore();
/// if (snap != null && snap.running) { /* resume */ }
///
/// // whenever state changes / every tick
/// _store.save(remainingSeconds: _currentSeconds, running: _running, paused: _paused);
///
/// // when the timer is stopped or completed
/// _store.clear();
/// ```
class PersistentTimerState {
  PersistentTimerState(this.id);

  /// Unique id for the owning page, e.g. `focus_timer`.
  final String id;

  String get _key => 'timer_state_$id';

  /// Persist the current timer state together with a wall-clock stamp.
  ///
  /// Fire-and-forget friendly: failures are logged, never thrown, so callers
  /// can safely invoke this from a `Timer.periodic` tick.
  Future<void> save({
    required int remainingSeconds,
    required bool running,
    bool paused = false,
    Map<String, dynamic> extra = const {},
  }) async {
    try {
      await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setString(
        _key,
        jsonEncode({
          'remaining': remainingSeconds,
          'running': running,
          'paused': paused,
          'savedAt': DateTime.now().millisecondsSinceEpoch,
          'extra': extra,
        }),
      );
    } on FormatException catch (e, st) {
      AppLogger.debug(
          'PersistentTimerState', 'save($id) FormatException: $e');
      AppLogger.error(
          'PersistentTimerState', 'save($id) encode failed', e, st);
    } catch (e, st) {
      AppLogger.debug('PersistentTimerState', 'save($id) failed: $e');
      AppLogger.error('PersistentTimerState', 'save($id) failed', e, st);
    }
  }

  /// Read back the last saved state, subtracting the time spent away for
  /// timers that were actively running (not paused).
  ///
  /// Returns `null` when nothing was stored or the payload is unreadable.
  TimerSnapshot? restore() {
    try {
      final raw = // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getString(_key);
      if (raw == null || raw.isEmpty) return null;

      final map = jsonDecode(raw) as Map<String, dynamic>;
      final remaining = (map['remaining'] as num?)?.toInt() ?? 0;
      final running = map['running'] as bool? ?? false;
      final paused = map['paused'] as bool? ?? false;
      final savedAt = (map['savedAt'] as num?)?.toInt() ?? 0;

      var elapsed = 0;
      if (savedAt > 0) {
        elapsed =
            (DateTime.now().millisecondsSinceEpoch - savedAt) ~/ 1000;
        if (elapsed < 0) elapsed = 0; // clock moved backwards
      }

      // Only a running, unpaused timer keeps counting in the background.
      final adjusted =
          (running && !paused) ? (remaining - elapsed) : remaining;

      return TimerSnapshot(
        remainingSeconds: adjusted < 0 ? 0 : adjusted,
        running: running,
        paused: paused,
        elapsedWhileAway: elapsed,
        extra: Map<String, dynamic>.from(
          (map['extra'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
      );
    } on FormatException catch (e, st) {
      AppLogger.debug(
          'PersistentTimerState', 'restore($id) FormatException: $e');
      AppLogger.error(
          'PersistentTimerState', 'restore($id) decode failed', e, st);
      return null;
    } catch (e, st) {
      AppLogger.debug('PersistentTimerState', 'restore($id) failed: $e');
      AppLogger.error('PersistentTimerState', 'restore($id) failed', e, st);
      return null;
    }
  }

  /// Drop the stored state (timer finished or was reset).
  Future<void> clear() async {
    try {
      await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.remove(_key);
    } catch (e, st) {
      AppLogger.debug('PersistentTimerState', 'clear($id) failed: $e');
      AppLogger.error('PersistentTimerState', 'clear($id) failed', e, st);
    }
  }
}
