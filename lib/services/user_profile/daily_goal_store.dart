import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/user_profile/routine_store.dart';

/// Daily goals: the plan, the completion store, and the award ledger.
///
/// Extracted out of `daily_ritual_page.dart` so the whole decision surface is
/// unit-testable without importing the screen. The screen file re-exports this
/// library, so every existing import site and test keeps working unchanged.

/// One goal the user can tick off today.
class DailyGoal {
  final String id;
  final String label;
  final IconData icon;

  const DailyGoal(this.id, this.label, this.icon);
}

/// Builds today's goal list from the lifestyle goals chosen during onboarding,
/// topped up with a deterministic per-weekday rotation so the list is never
/// empty and never repeats a goal.
class DailyGoalPlan {
  DailyGoalPlan._();

  static const int maxGoals = 4;

  /// Substring-matched against the normalised lifestyle goal ids.
  static const List<(String, DailyGoal)> _byLifestyle = [
    (
      'fitness',
      DailyGoal(
        'fitness',
        'Move your body for 20 minutes',
        Icons.directions_run,
      ),
    ),
    (
      'water',
      DailyGoal(
        'hydration',
        'Drink 6 glasses of water',
        Icons.water_drop_outlined,
      ),
    ),
    (
      'health',
      DailyGoal(
        'health',
        'Stretch and take a short walk',
        Icons.favorite_outline,
      ),
    ),
    (
      'sleep',
      DailyGoal('sleep', 'Wind down before midnight', Icons.bedtime_outlined),
    ),
    (
      'study',
      DailyGoal(
        'study',
        'Finish one focused study block',
        Icons.menu_book_outlined,
      ),
    ),
    (
      'work',
      DailyGoal(
        'work',
        'Clear one thing off your to-do list',
        Icons.work_outline,
      ),
    ),
    (
      'read',
      DailyGoal('reading', 'Read for 20 minutes', Icons.auto_stories_outlined),
    ),
    (
      'mindful',
      DailyGoal(
        'mindfulness',
        'Breathe mindfully for 5 minutes',
        Icons.self_improvement,
      ),
    ),
    (
      'meditat',
      DailyGoal(
        'mindfulness',
        'Breathe mindfully for 5 minutes',
        Icons.self_improvement,
      ),
    ),
    (
      'social',
      DailyGoal(
        'social',
        'Reach out to someone you care about',
        Icons.chat_bubble_outline,
      ),
    ),
    (
      'creativ',
      DailyGoal(
        'creative',
        'Make something — anything counts',
        Icons.brush_outlined,
      ),
    ),
    (
      'money',
      DailyGoal('finance', 'Tidy up one money thing', Icons.savings_outlined),
    ),
    (
      'outdoor',
      DailyGoal('outdoors', 'Spend 10 minutes outside', Icons.park_outlined),
    ),
    (
      'nature',
      DailyGoal('outdoors', 'Spend 10 minutes outside', Icons.park_outlined),
    ),
    (
      'anime',
      DailyGoal('anime', 'Watch an episode you love', Icons.tv_outlined),
    ),
    (
      'focus',
      DailyGoal(
        'focus',
        'One distraction-free focus block',
        Icons.center_focus_strong,
      ),
    ),
    (
      'wellness',
      DailyGoal(
        'wellness',
        'Take a 20 minute walk or stretch',
        Icons.directions_walk,
      ),
    ),
    (
      'selfcare',
      DailyGoal(
        'selfcare',
        'Ten minutes that are only for you',
        Icons.spa_outlined,
      ),
    ),
    (
      'budgeting',
      DailyGoal('finance', 'Tidy up one money thing', Icons.savings_outlined),
    ),
  ];

  static const List<DailyGoal> _rotation = [
    DailyGoal(
      'hydration',
      'Drink 6 glasses of water',
      Icons.water_drop_outlined,
    ),
    DailyGoal('fitness', 'Move your body for 20 minutes', Icons.directions_run),
    DailyGoal(
      'focus',
      'One distraction-free focus block',
      Icons.center_focus_strong,
    ),
    DailyGoal('reading', 'Read for 20 minutes', Icons.auto_stories_outlined),
    DailyGoal(
      'mindfulness',
      'Breathe mindfully for 5 minutes',
      Icons.self_improvement,
    ),
    DailyGoal('outdoors', 'Spend 10 minutes outside', Icons.park_outlined),
  ];

  /// Interest pool (P30): onboarding interests biasing the rotation, each
  /// mapped to 1–2 goal templates. The bare labels are what onboarding
  /// persists to [PrefsKeys.userInterests]; matching is case-insensitive on
  /// the trimmed label so a future copy tweak cannot orphan a stored list.
  static const Map<String, List<DailyGoal>> _interestGoals =
      <String, List<DailyGoal>>{
    'Anime & Manga': <DailyGoal>[
      DailyGoal('anime', 'Watch an episode you love', Icons.tv_outlined),
      DailyGoal(
        'manga',
        'Read a chapter of your current manga',
        Icons.auto_stories_outlined,
      ),
    ],
    'Music': <DailyGoal>[
      DailyGoal('music', 'Listen to a playlist you love', Icons.music_note),
    ],
    'Gaming': <DailyGoal>[
      DailyGoal(
        'gaming',
        'Play one round of a game you enjoy',
        Icons.sports_esports_outlined,
      ),
    ],
    'Reading': <DailyGoal>[
      DailyGoal('reading', 'Read for 20 minutes', Icons.auto_stories_outlined),
    ],
    'Fitness': <DailyGoal>[
      DailyGoal('fitness', 'Move your body for 20 minutes', Icons.directions_run),
    ],
    'Cooking': <DailyGoal>[
      DailyGoal('cooking', 'Cook or prep one meal', Icons.restaurant_outlined),
    ],
    'Tech': <DailyGoal>[
      DailyGoal(
        'tech',
        'Tinker with one small build or fix',
        Icons.computer_outlined,
      ),
    ],
    'Art': <DailyGoal>[
      DailyGoal('art', 'Sketch or doodle for 15 minutes', Icons.palette_outlined),
    ],
    'Travel': <DailyGoal>[
      DailyGoal(
        'travel',
        'Plan one step of your next trip',
        Icons.flight_takeoff_outlined,
      ),
    ],
    'Learning': <DailyGoal>[
      DailyGoal('study', 'Finish one focused study block', Icons.menu_book_outlined),
    ],
  };

  /// The raw lifestyle selections that shaped today's list, for display.
  ///
  /// Returns the stored ids lowercased with non-letters stripped, matching the
  /// normalisation [_fromLifestyle] applies, so the copy names what was
  /// actually matched rather than a separate guess.
  static Set<String> lifestyleSelections(SharedPreferences prefs) {
    final String? raw = prefs.getString(PrefsKeys.lifestyleGoals);
    if (raw == null || raw.isEmpty) return const <String>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <String>{};
      return decoded
          .whereType<String>()
          .map((value) => value.toLowerCase().replaceAll(RegExp('[^a-z]'), ''))
          .where((value) => value.isNotEmpty)
          .toSet();
    } on FormatException {
      return const <String>{};
    }
  }

  /// Goals for [now]'s day, never empty and never longer than [maxGoals].
  ///
  /// Pool order (P19/P30): onboarding lifestyle goals first, then suggestions
  /// derived from today's real wellness state ([wellness]), then the
  /// interest-biased pool, and finally the fixed weekday rotation. [wellness]
  /// defaults to reading what the wellness services actually persisted
  /// ([WellnessSnapshot.fromPrefs]); tests pass a snapshot explicitly.
  static List<DailyGoal> forDay(
    SharedPreferences prefs, {
    DateTime? now,
    WellnessSnapshot? wellness,
  }) {
    final day = now ?? DateTime.now();
    final snapshot = wellness ?? WellnessSnapshot.fromPrefs(prefs, now: day);
    final goals = <DailyGoal>[];
    final seen = <String>{};
    for (final pool in <List<DailyGoal>>[
      _rotated(_fromLifestyle(prefs), day),
      _wellnessSuggestions(snapshot, day),
      _rotated(_fromInterests(prefs), day),
      _rotationForDay(day),
    ]) {
      for (final goal in pool) {
        if (goals.length >= maxGoals) break;
        if (seen.add(goal.id)) goals.add(goal);
      }
      if (goals.length >= maxGoals) break;
    }
    return goals;
  }

  /// Suggestions derived from today's REAL wellness state (P19).
  ///
  /// Every condition is a function of the snapshot and [day]'s hour only, so
  /// the output is deterministic within a day, and every suggestion is a goal
  /// the user has a real, checkable reason to act on:
  ///
  /// * no hydration logged today → the water goal;
  /// * nothing in the mood log today → log the mood;
  /// * a bedtime known from sleep tracking → wind down toward it (evening);
  /// * evening → a reflection moment before the day ends.
  static List<DailyGoal> _wellnessSuggestions(
    WellnessSnapshot wellness,
    DateTime day,
  ) {
    final goals = <DailyGoal>[];
    if (wellness.waterMlToday <= 0) {
      goals.add(const DailyGoal(
        'hydration',
        'Drink 6 glasses of water',
        Icons.water_drop_outlined,
      ));
    }
    if (!wellness.moodLoggedToday) {
      goals.add(const DailyGoal(
        'log_mood',
        'Log how today feels',
        Icons.mood_outlined,
      ));
    }
    final bedtime = wellness.bedtimeHour;
    if (bedtime != null && day.hour >= 18) {
      final label = _formatHour(bedtime);
      goals.add(DailyGoal(
        'bedtime',
        'Wind down toward your usual ~$label bedtime',
        Icons.bedtime_outlined,
      ));
    }
    if (day.hour >= 18) {
      goals.add(const DailyGoal(
        'evening_reflection',
        'Reflect on today for a minute',
        Icons.nightlight_round,
      ));
    }
    return goals;
  }

  /// `h` 0–23 → `'12 am' | '9 am' | '11 pm'` for the bedtime suggestion copy.
  static String _formatHour(int hour) {
    final h = hour % 24;
    final period = h < 12 ? 'am' : 'pm';
    var display = h % 12;
    if (display == 0) display = 12;
    return '$display $period';
  }

  /// Cycles a selection longer than [maxGoals] by weekday, so a big selection is
  /// not silently truncated to its first entries every single day.
  static List<DailyGoal> _rotated(List<DailyGoal> goals, DateTime day) {
    if (goals.length <= maxGoals) return goals;
    final start = (day.weekday - 1) % goals.length;
    return [
      for (var i = 0; i < goals.length; i++) goals[(start + i) % goals.length],
    ];
  }

  static List<DailyGoal> _rotationForDay(DateTime day) {
    final start = day.weekday % _rotation.length;
    return [
      for (var i = 0; i < maxGoals; i++)
        _rotation[(start + i) % _rotation.length],
    ];
  }

  /// Handles a missing, empty or malformed selection by falling back to the
  /// weekday rotation.
  static List<DailyGoal> _fromLifestyle(SharedPreferences prefs) {
    final String? raw = prefs.getString(PrefsKeys.lifestyleGoals);
    if (raw == null || raw.isEmpty) return const <DailyGoal>[];
    List<dynamic> decoded;
    try {
      final value = jsonDecode(raw);
      if (value is! List) return const <DailyGoal>[];
      decoded = value;
    } on FormatException {
      return const <DailyGoal>[];
    }

    final goals = <DailyGoal>[];
    for (final selection in decoded) {
      if (selection is! String) continue;
      final normalized = selection.toLowerCase().replaceAll(
        RegExp('[^a-z]'),
        '',
      );
      if (normalized.isEmpty) continue;
      for (final entry in _byLifestyle) {
        if (normalized.contains(entry.$1)) {
          goals.add(entry.$2);
          break;
        }
      }
    }
    return goals;
  }

  /// Daily goals derived from the interests the user picked during onboarding
  /// (P30). Absent / malformed interests simply shrink to nothing — the fixed
  /// rotation below keeps the plan non-empty regardless.
  static List<DailyGoal> _fromInterests(SharedPreferences prefs) {
    final goals = <DailyGoal>[];
    for (final selection in interestSelections(prefs)) {
      for (final entry in _interestGoals.entries) {
        if (selection.toLowerCase() == entry.key.toLowerCase()) {
          goals.addAll(entry.value);
          break;
        }
      }
    }
    return goals;
  }

  /// The raw interest labels stored at onboarding ([PrefsKeys.userInterests]),
  /// trimmed non-empty strings in stored order.
  static Set<String> interestSelections(SharedPreferences prefs) {
    final String? raw = prefs.getString(PrefsKeys.userInterests);
    if (raw == null || raw.isEmpty) return const <String>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <String>{};
      return decoded
          .whereType<String>()
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toSet();
    } on FormatException {
      return const <String>{};
    }
  }
}

/// Persists today's goal completion and which goals were already paid out.
class DailyGoalStore {
  DailyGoalStore._();

  /// Ids of the goals already granted affection today.
  ///
  /// Now [PrefsKeys.dailyGoalsAwarded] rather than a key private to this file:
  /// the literal value is unchanged, so existing installs keep their ledger,
  /// but the key is now discoverable from one place (ROUTINE-012).
  static const String _awardedKey = PrefsKeys.dailyGoalsAwarded;

  /// Day the [_awardedKey] ledger belongs to.
  static const String _awardedDateKey = PrefsKeys.dailyGoalsAwardedDate;

  static List<bool> loadState(
    SharedPreferences prefs,
    int count, {
    DateTime? now,
  }) {
    if (prefs.getString(PrefsKeys.dailyGoalsDate) != _iso(now)) {
      return List<bool>.filled(count, false);
    }
    final String? raw = prefs.getString(PrefsKeys.dailyGoalsState);
    if (raw == null || raw.isEmpty) return List<bool>.filled(count, false);
    List<dynamic> decoded;
    try {
      final value = jsonDecode(raw);
      if (value is! List) return List<bool>.filled(count, false);
      decoded = value;
    } on FormatException {
      return List<bool>.filled(count, false);
    }
    return List<bool>.generate(
      count,
      (i) => i < decoded.length && decoded[i] == true,
      growable: false,
    );
  }

  static Future<void> saveState(
    SharedPreferences prefs,
    List<bool> state, {
    DateTime? now,
  }) async {
    await prefs.setString(PrefsKeys.dailyGoalsState, jsonEncode(state));
    await prefs.setString(PrefsKeys.dailyGoalsDate, _iso(now));
  }

  /// Goals already rewarded today; empty on any other day.
  static Set<String> loadAwarded(SharedPreferences prefs, {DateTime? now}) {
    if (prefs.getString(_awardedDateKey) != _iso(now)) {
      return <String>{};
    }
    final String? raw = prefs.getString(_awardedKey);
    if (raw == null || raw.isEmpty) return <String>{};
    try {
      final value = jsonDecode(raw);
      if (value is! List) return <String>{};
      return value.whereType<String>().toSet();
    } on FormatException {
      return <String>{};
    }
  }

  /// Records the claim *before* the grant (see [DailyGoalAwardLedger] for why
  /// that ordering is the honest one).
  static Future<void> markAwarded(
    SharedPreferences prefs,
    String goalId, {
    DateTime? now,
  }) async {
    final awarded = loadAwarded(prefs, now: now)..add(goalId);
    await prefs.setString(_awardedDateKey, _iso(now));
    await prefs.setString(_awardedKey, jsonEncode(awarded.toList()..sort()));
  }

  /// Rolls a goal's claim back out of today's ledger (ROUTINE-004).
  ///
  /// Called when a completion is undone. The points already granted are **not**
  /// clawed back — see [DailyGoalAwardLedger.revokeAward] for the reasoning and
  /// the trade-off; this only restores eligibility so a genuine second
  /// completion pays again.
  static Future<bool> unmarkAwarded(
    SharedPreferences prefs,
    String goalId, {
    DateTime? now,
  }) async {
    final awarded = loadAwarded(prefs, now: now);
    if (!awarded.remove(goalId)) return false;
    await prefs.setString(_awardedKey, jsonEncode(awarded.toList()..sort()));
    return true;
  }

  /// Goal ids deliberately skipped today, per [PrefsKeys.dailyGoalsSkipped]
  /// (ROUTINE-005).
  static Set<String> loadSkipped(SharedPreferences prefs, {DateTime? now}) =>
      RoutineStore.skippedToday(prefs: prefs, now: now);

  /// Marks [goalId] as deliberately skipped today.
  static Future<void> markSkipped(
    SharedPreferences prefs,
    String goalId, {
    DateTime? now,
  }) => RoutineStore.markSkipped(goalId, prefs: prefs, now: now);

  /// Clears a skip, e.g. because the user went on to complete the goal.
  static Future<void> clearSkipped(SharedPreferences prefs, String goalId) =>
      RoutineStore.clearSkipped(goalId, prefs: prefs);

  static String _iso(DateTime? now) {
    final day = now ?? DateTime.now();
    return StreakService.isoDate(day);
  }
}

/// What [DailyGoalAwardLedger.apply] did, so the screen can update its ledger
/// without re-deriving it.
class DailyGoalAwardResult {
  const DailyGoalAwardResult({
    this.awardedNow = const <String>{},
    this.revokedNow = const <String>{},
    this.pointsGranted = 0,
  });

  /// Goals newly paid out by this call.
  final Set<String> awardedNow;

  /// Goals whose eligibility was restored by this call.
  final Set<String> revokedNow;

  /// Affection actually granted. `0` when nothing was paid.
  final int pointsGranted;

  /// Nothing happened.
  bool get isNoop => awardedNow.isEmpty && revokedNow.isEmpty;
}

/// Decides whether a goal toggle earns affection, and keeps the awarded ledger
/// consistent with the completion state (ROUTINE-004).
///
/// ## The bug this fixes
///
/// The old toggle did:
///
/// ```dart
/// if (!completing || alreadyRewarded) return;   // <-- un-tick returns here
/// await DailyGoalStore.markAwarded(...);
/// await AffectionService.instance.addPoints(_pointsPerGoal);
/// ```
///
/// The early return fired for *both* branches, so un-ticking a goal never
/// touched the ledger. Toggling off and on again therefore paid **0** for work
/// the user genuinely did twice — the app believed it had already paid, while
/// the player had already been paid once. Worse, the ledger and the completion
/// state disagreed permanently: nothing could ever re-pay that goal that day.
///
/// ## The rule
///
/// * Completing a goal that is not yet in today's ledger pays, and records the
///   claim **before** the grant.
/// * Completing a goal already in the ledger pays nothing. This is the
///   double-tap / rebuild guard and it must not be relaxed.
/// * Un-completing a goal removes it from the ledger, restoring eligibility.
///   The affection already granted is **not** clawed back.
///
/// ## Why the points are not reversed — the ordering tension
///
/// "Record before grant" (crash-safety) and "undo must restore eligibility"
/// (correctness) pull in opposite directions, because a perfect rollback would
/// have to un-grant the points too. We deliberately do not claw them back:
///
/// * **Under-paying is recoverable, over-refunding is not.** `addPoints` is an
///   increment with no inverse. Reversing it would either resurrect a deleted
///   account's balance or fabricate a "debt" on a player who legitimately
///   completed a goal. A single missed re-award is a one-off; a mangled
///   affection balance is a broken trust signal in a companion app.
/// * **A wrong un-tick is an accident, not a strategy.** The only way to reach
///   this branch is to un-tick a goal you already did. There is no exploit that
///   beats the ledger: re-completion pays exactly once per completion, and the
///   award is bounded by the number of goals per day (`DailyGoalPlan.maxGoals`).
/// * **The ledger tracks eligibility, not money.** That is the honest model.
///   `loadAwarded` answers "has this been claimed", never "how much is owed".
///
/// So: the claim is recorded first (a crash loses at most one award, and the
/// completion tick is already persisted so the player can see they did it), and
/// undo only ever moves the claim back out. Both orders are tested.
abstract final class DailyGoalAwardLedger {
  /// Applies the toggle and returns what changed.
  ///
  /// [alreadyRewarded] is passed in rather than re-read so the caller can
  /// decide from its in-memory mirror; the ledger on disk is still consulted by
  /// [DailyGoalStore.loadAwarded] on the next load, so the two can never drift
  /// into paying twice.
  static Future<DailyGoalAwardResult> apply({
    required SharedPreferences prefs,
    required String goalId,
    required bool completing,
    required bool alreadyRewarded,
    required int points,
  }) async {
    if (!completing) {
      // Undoing a completion restores eligibility so a real second completion
      // pays again. No-op when the goal was never claimed.
      final revoked = await DailyGoalStore.unmarkAwarded(prefs, goalId);
      return DailyGoalAwardResult(
        revokedNow: revoked ? <String>{goalId} : const <String>{},
      );
    }

    if (alreadyRewarded) return const DailyGoalAwardResult();

    // Recorded before the grant: a crash between these two lines loses the
    // points, whereas granting first would pay again on every crash-retry.
    await DailyGoalStore.markAwarded(prefs, goalId);

    final before = AffectionService.instance.points;
    await AffectionService.instance.addPoints(points);
    final granted = AffectionService.instance.points - before;

    return DailyGoalAwardResult(
      awardedNow: <String>{goalId},
      pointsGranted: granted,
    );
  }
}

/// Today's real wellness state, as [DailyGoalPlan] sees it (P19).
///
/// Everything here is read from the same SharedPreferences blobs the wellness
/// services persist themselves (`SleepTrackingService` → `sleep_tracking_v1`,
/// `HydrationNutritionService` → `hydration_nutrition_v1`, `MoodRepository` →
/// `mood_entries`), so the plan derives from what actually happened and never
/// invents a number it cannot see. Every field has a zero/default that means
/// "no data" and the plan treats that honestly (nothing logged → a nudge).
class WellnessSnapshot {
  const WellnessSnapshot({
    this.waterMlToday = 0,
    this.moodLoggedToday = false,
    this.bedtimeHour,
  });

  /// Millilitres logged by [HydrationNutritionService] so far today.
  final int waterMlToday;

  /// Whether [MoodRepository] holds any entry from today.
  final bool moodLoggedToday;

  /// Bedtime hour (0–23) as last recorded by [SleepTrackingService]'s data —
  /// the start hour of the most recent sleep session. `null` when no session
  /// has ever been recorded, in which case no bedtime goal is suggested
  /// rather than inventing a generic one (ROUTINE-006's honesty rule).
  final int? bedtimeHour;

  /// Reads the wellness services' persisted state. Tolerant: absent, empty or
  /// malformed blobs degrade to "no data", never to a crash.
  static WellnessSnapshot fromPrefs(SharedPreferences prefs, {DateTime? now}) {
    final day = now ?? DateTime.now();
    return WellnessSnapshot(
      waterMlToday: _todayWaterMl(prefs, day),
      moodLoggedToday: _moodLoggedToday(prefs, day),
      bedtimeHour: _bedtimeHour(prefs),
    );
  }

  /// Literals kept in lock-step with the owning services' private storage
  /// keys (`_storageKey`/`localKey`). If their value changes, update these.
  static const String _hydrationKey = 'hydration_nutrition_v1';
  static const String _moodKey = 'mood_entries';
  static const String _sleepKey = 'sleep_tracking_v1';

  static bool _isToday(int ms, DateTime day) {
    final value = DateTime.fromMillisecondsSinceEpoch(ms);
    return value.year == day.year &&
        value.month == day.month &&
        value.day == day.day;
  }

  static int _todayWaterMl(SharedPreferences prefs, DateTime day) {
    try {
      final raw = prefs.getString(_hydrationKey);
      if (raw == null || raw.isEmpty) return 0;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return 0;
      final logs = decoded['hydrationLogs'];
      if (logs is! List) return 0;
      var total = 0;
      for (final log in logs) {
        if (log is! Map) continue;
        final timestamp = log['timestamp'];
        final ms = switch (timestamp) {
          final String iso => DateTime.tryParse(iso)?.millisecondsSinceEpoch,
          final int m => m,
          _ => null,
        };
        if (ms == null) continue;
        if (_isToday(ms, day)) {
          final amount = log['amountMl'];
          if (amount is int && amount > 0) total += amount;
        }
      }
      return total;
    } on FormatException {
      return 0;
    }
  }

  static bool _moodLoggedToday(SharedPreferences prefs, DateTime day) {
    try {
      final raw = prefs.getString(_moodKey);
      if (raw == null || raw.isEmpty) return false;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return false;
      for (final entry in decoded) {
        if (entry is! Map) continue;
        final time = entry['time'];
        final ms = switch (time) {
          final int m => m,
          final num n => n.toInt(),
          final String iso => DateTime.tryParse(iso)?.millisecondsSinceEpoch,
          _ => null,
        };
        if (ms == null) continue;
        if (_isToday(ms, day)) return true;
      }
      return false;
    } on FormatException {
      return false;
    }
  }

  /// The start hour of the most recent recorded sleep session — the closest
  /// thing to a bedtime target the service exposes today. Averaged windows
  /// would compare 11:50 pm with 12:40 am and answer nonsense, so the single
  /// most recent reading is used instead.
  static int? _bedtimeHour(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(_sleepKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final history = decoded['sleepHistory'];
      if (history is! List || history.isEmpty) return null;
      for (final session in history) {
        if (session is! Map) continue;
        final start = session['startTime'];
        if (start is! String || start.isEmpty) continue;
        final parsed = DateTime.tryParse(start);
        if (parsed == null) continue;
        return parsed.hour;
      }
      return null;
    } on FormatException {
      return null;
    }
  }
}
