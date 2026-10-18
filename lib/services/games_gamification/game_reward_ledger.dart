import 'dart:async';
import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode, visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';

/// Idempotent payout ledger for activity/mini-game rewards (GAME-002/010).
///
/// ## Why this exists
///
/// [AffectionService.addPoints] is a plain `+=` behind an in-process FIFO queue.
/// It dedupes nothing and has no per-day cap, so any activity whose result can
/// be *submitted* more than once — a retry after a network failure, a double
/// tap on "collect", a widget rebuilt mid-callback, an `initState` that re-runs
/// after a restore — pays out again. Fifteen game call sites did exactly that.
///
/// ## The rule
///
/// A reward is keyed by an **identity of the run**, `<gameId>:<sessionKey>`:
/// the ledger stores the *amount that was actually granted* under that key, so
/// a caller can read back how much a run paid without re-deriving it from
/// score maths (which is where "we recomputed it and got a different number"
/// bugs come from).
///
/// Order of operations, and why:
///
/// 1. [claim] reads the ledger and bails out if the key is already present.
///    This makes a repeat submit a no-op rather than an error.
/// 2. It records the claim **before** granting. A crash between the two loses
///    at most the points, whereas granting first and recording second would
///    double-pay on every crash-and-retry. Under-paying is the recoverable
///    direction for an emotional-companion app; over-paying corrupts the
///    affection balance the user has built up over weeks.
/// 3. If [AffectionService.addPoints] throws, [release] un-burns the key so a
///    later attempt can retry (same pattern as
///    `NotificationPolicy.releaseClaim`).
///
/// ## Concurrency
///
/// SharedPreferences has no transactions, so [claim]/[release] are
/// read-modify-write. They are serialised through [_queue] *within the
/// process*, which is what closes the double-tap window that made the old
/// `DailyGoalStore.markAwarded` racy. Cross-process racing is still possible in
/// principle; it is not reachable from the app today because all callers run on
/// the UI isolate, and this is documented rather than papered over.
class GameRewardLedger {
  GameRewardLedger._();

  /// Entries kept before the oldest are dropped. Sized so the JSON blob stays
  /// small while comfortably covering a month of play for every activity.
  static const int maxEntries = 500;

  /// Serialises the read-modify-write cycles within this process.
  static Future<void> _queue = Future<void>.value();

  static String _key(String gameId, String sessionKey) => '$gameId:$sessionKey';

  /// Stable identity for a reward that may only be earned once per day.
  static String dailySessionKey(DateTime now) => StreakService.isoDate(now);

  /// Stable identity for a single run of an activity.
  ///
  /// Distinct per process *and* per invocation, so two plays of the same
  /// activity in one session are two runs. Callers that want "one payout per
  /// launch" should pass [dailySessionKey] instead.
  static String runSessionKey([DateTime? at]) {
    final when = at ?? DateTime.now();
    return 'run-${when.microsecondsSinceEpoch}';
  }

  /// Amount previously granted under [key], or `null` when never granted.
  static int? grantedAmount(
    SharedPreferences prefs,
    String gameId,
    String sessionKey,
  ) => _read(prefs)[_key(gameId, sessionKey)];

  /// Whether [gameId]/[sessionKey] has already been paid out.
  static bool alreadyGranted(
    SharedPreferences prefs,
    String gameId,
    String sessionKey,
  ) => grantedAmount(prefs, gameId, sessionKey) != null;

  /// Grants [amount] to [gameId]/[sessionKey] unless it was already granted.
  ///
  /// Returns the amount actually granted: `0` when the ledger already held this
  /// run, otherwise the requested [amount]. Callers should render [amount]
  /// they got back rather than the amount they asked for.
  static Future<int> claim(
    String gameId,
    String sessionKey,
    int amount, {
    DateTime? now,
    bool grant = true,
  }) {
    return _serialize(() async {
      final prefs = _prefs();
      if (prefs == null) return 0;

      final key = _key(gameId, sessionKey);
      final ledger = _read(prefs);
      final existing = ledger[key];
      if (existing != null) {
        if (kDebugMode) {
          AppLogger.debug(
            'GameRewardLedger',
            'Skipped duplicate payout $key (already $existing)',
          );
        }
        return 0;
      }

      if (amount <= 0) {
        // Nothing worth recording. Still record nothing so a later, larger
        // payout for the same run is not silently swallowed.
        return 0;
      }

      // Recorded before the grant — see the class doc.
      ledger[key] = amount;
      await _write(prefs, ledger);

      if (!grant) return amount;

      try {
        await AffectionService.instance.addPoints(amount);
        return amount;
      } catch (error, stack) {
        // The grant failed, so the claim must not stand — otherwise the run is
        // permanently unpaid and the user silently loses earned progress.
        if (kDebugMode) {
          AppLogger.warn(
            'GameRewardLedger',
            'Grant failed for $key, releasing claim',
            error,
            stack,
          );
        }
        await release(gameId, sessionKey);
        return 0;
      }
    });
  }

  /// Un-burns a claim so a failed or abandoned grant can be retried.
  ///
  /// Only ever removes the exact key, and is a no-op when the key was never
  /// claimed, so it is safe to call defensively.
  static Future<void> release(String gameId, String sessionKey) {
    return _serialize(() async {
      final prefs = _prefs();
      if (prefs == null) return;
      final key = _key(gameId, sessionKey);
      final ledger = _read(prefs);
      if (ledger.remove(key) == null) return;
      await _write(prefs, ledger);
    });
  }

  /// Every entry recorded for [gameId], newest first.
  ///
  /// The inventory/collection screens read this so the reward rules they show
  /// are the same data the payout path used (GAME-009) rather than a second,
  /// separately-maintained copy of the numbers.
  static List<MapEntry<String, int>> entriesForGame(String gameId) {
    final prefix = '$gameId:';
    return _read(_prefsOrNull()).entries
        .where((entry) => entry.key.startsWith(prefix))
        .toList(growable: false)
      ..sort((a, b) => b.key.compareTo(a.key));
  }

  /// Total affection this activity has paid out, across every recorded run.
  static int totalGrantedForGame(String gameId) =>
      entriesForGame(gameId).fold<int>(0, (sum, entry) => sum + entry.value);

  /// Number of recorded runs for [gameId].
  static int runsGrantedForGame(String gameId) => entriesForGame(gameId).length;

  /// Forgets every record for [gameId].
  ///
  /// Used by "reset progress" so a wiped game does not keep silently refusing
  /// to pay out.
  static Future<void> clearGame(String gameId) {
    return _serialize(() async {
      final prefs = _prefs();
      if (prefs == null) return;
      final prefix = '$gameId:';
      final ledger = _read(prefs)
        ..removeWhere((key, _) => key.startsWith(prefix));
      await _write(prefs, ledger);
    });
  }

  /// Wipes the whole ledger. Exposed for the privacy/data-hygiene surface so
  /// routine and activity history can be deleted independently of chat.
  static Future<void> clearAll() {
    return _serialize(() async {
      await _prefs()?.remove(PrefsKeys.gameRewardLedger);
    });
  }

  static Future<T> _serialize<T>(Future<T> Function() op) {
    final result = _queue.then((_) => op());
    _queue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );
    return result;
  }

  static SharedPreferences? _prefsOrNull() {
    try {
      return PrefsCache.instance;
    } on StateError {
      // PrefsCache is not initialised (very early boot, or a unit test that
      // forgot to seed). Fail closed rather than throwing out of a getter.
      return null;
    }
  }

  static SharedPreferences? _prefs() => _prefsOrNull();

  static Map<String, int> _read(SharedPreferences? prefs) {
    final raw = prefs?.getString(PrefsKeys.gameRewardLedger);
    if (raw == null || raw.isEmpty) return <String, int>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return <String, int>{};
      final result = <String, int>{};
      decoded.forEach((key, value) {
        if (key is String && value is int) result[key] = value;
      });
      return result;
    } on FormatException {
      // Corrupt blob: treat as empty rather than bricking every activity.
      return <String, int>{};
    }
  }

  static Future<void> _write(
    SharedPreferences prefs,
    Map<String, int> ledger,
  ) async {
    if (ledger.length > maxEntries) {
      // Dart maps preserve insertion order, and re-adding an existing key keeps
      // its original position — so the first `n - maxEntries` keys are the
      // oldest claims.
      final overflow = ledger.length - maxEntries;
      final stale = ledger.keys.take(overflow).toList(growable: false);
      for (final key in stale) {
        ledger.remove(key);
      }
    }
    await prefs.setString(PrefsKeys.gameRewardLedger, jsonEncode(ledger));
  }

  /// Test-only: drops the serialisation queue so a failed op cannot leak into
  /// the next test.
  @visibleForTesting
  static void resetForTests() {
    _queue = Future<void>.value();
  }
}
