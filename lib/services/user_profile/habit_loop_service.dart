import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/wellness/hydration_nutrition_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Daily ritual habit loops (P7).
///
/// Three small rituals, one claimable action each per day:
///
/// * **Morning check-in** — showing up (the ceremony opens) is the check-in;
///   it also accepts an explicit tick so the user can un-tick and re-tick it.
/// * **Hydration nudge** — a glass counter (cap [HabitLoopService.
///   hydrationCapPerDay]). Every increment records a real
///   [HabitLoopService.glassMl] into `HydrationNutritionService`, which does
///   expose a recording API (`logWaterIntake`), so the nudge feeds real data
///   rather than a fake number.
/// * **Evening reflection** — a one-tap reflection to close the day.
///
/// The completion store, the award ledger and the per-loop streaks all live
/// here so the daily ritual page stays a renderer. Ordering rule (the same one
/// `DailyGoalAwardLedger` documents): completion is persisted **first**, the
/// ledger claim second, and only then the grant — a crash between the two
/// steps leaves a tick the player can see, never points they cannot.
abstract final class HabitLoopIds {
  static const String morning = 'morning_checkin';
  static const String hydration = 'hydration_nudge';
  static const String evening = 'evening_reflection';

  /// All loops, in the order the ritual page renders them.
  static const List<String> all = <String>[morning, hydration, evening];
}

/// Where one loop stands for the owning day.
class HabitLoopStatus {
  const HabitLoopStatus({
    required this.id,
    required this.cap,
    this.count = 0,
    this.awarded = false,
    this.currentStreak = 0,
    this.bestStreak = 0,
  });

  final String id;

  /// Increments allowed today ([HabitLoopService.hydrationCapPerDay] for the
  /// hydration loop, 1 for the two one-tap loops).
  final int cap;

  /// Progress today. `>= 1` means the loop was answered; the hydration loop
  /// keeps counting real glasses up to [cap].
  final int count;

  /// Whether this loop's affection was already claimed today.
  final bool awarded;

  /// Consecutive days this loop was answered (today inclusive if answered).
  final int currentStreak;
  final int bestStreak;

  bool get completed => count > 0;

  HabitLoopStatus copyWith({
    int? count,
    bool? awarded,
    int? currentStreak,
    int? bestStreak,
  }) => HabitLoopStatus(
        id: id,
        cap: cap,
        count: count ?? this.count,
        awarded: awarded ?? this.awarded,
        currentStreak: currentStreak ?? this.currentStreak,
        bestStreak: bestStreak ?? this.bestStreak,
      );
}

/// An immutable read of all loops for one day.
class HabitLoopSnapshot {
  const HabitLoopSnapshot({required this.day, required this.loops});

  /// ISO date the snapshot belongs to.
  final String day;

  final List<HabitLoopStatus> loops;

  HabitLoopStatus byId(String id) =>
      loops.firstWhere((loop) => loop.id == id, orElse: () => _missing(id));

  static HabitLoopStatus _missing(String id) => HabitLoopStatus(
        id: id,
        cap: id == HabitLoopIds.hydration
            ? HabitLoopService.hydrationCapPerDay
            : 1,
      );

  int get answeredCount => loops.where((loop) => loop.completed).length;
}

/// Day-streak for a single loop, persisted as
/// `{id: {current, best, lastDate}}` under [PrefsKeys.habitLoopsStreaks].
class HabitLoopStreak {
  const HabitLoopStreak({
    this.current = 0,
    this.best = 0,
    this.lastDate = '',
  });

  final int current;
  final int best;

  /// ISO date of the last day the loop was answered (empty = none).
  final String lastDate;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'current': current,
        'best': best,
        'lastDate': lastDate,
      };

  static HabitLoopStreak fromJson(Object? raw) {
    if (raw is! Map) return const HabitLoopStreak();
    final last = raw['lastDate'];
    return HabitLoopStreak(
      current: raw['current'] is int ? raw['current'] as int : 0,
      best: raw['best'] is int ? raw['best'] as int : 0,
      lastDate: last is String ? last : '',
    );
  }
}

/// Persists loop progress, the per-loop award ledger and the streaks.
abstract final class HabitLoopStore {
  static const String _stateKey = PrefsKeys.habitLoopsState;
  static const String _dateKey = PrefsKeys.habitLoopsDate;
  static const String _awardedKey = PrefsKeys.habitLoopsAwarded;
  static const String _awardedDateKey = PrefsKeys.habitLoopsAwardedDate;
  static const String _streaksKey = PrefsKeys.habitLoopsStreaks;

  static String _iso(DateTime? now) =>
      StreakService.isoDate(now ?? DateTime.now());

  /// Progress for the loops on the day containing [now]; every counter is 0
  /// when the stored state belongs to another day — the day change resets it,
  /// visibly, because that is the truth.
  static Map<String, int> loadCounts(
    SharedPreferences prefs, {
    DateTime? now,
  }) {
    if (prefs.getString(_dateKey) != _iso(now)) return const <String, int>{};
    final String? raw = prefs.getString(_stateKey);
    if (raw == null || raw.isEmpty) return const <String, int>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const <String, int>{};
      return decoded.map<String, int>(
        (key, value) => MapEntry<String, int>(
          key is String ? key : key.toString(),
          value is int ? value : 0,
        ),
      );
    } on FormatException {
      return const <String, int>{};
    }
  }

  static Future<void> saveCounts(
    SharedPreferences prefs,
    Map<String, int> counts, {
    DateTime? now,
  }) async {
    await prefs.setString(_stateKey, jsonEncode(counts));
    await prefs.setString(_dateKey, _iso(now));
  }

  /// Loop ids whose affection has already been paid today.
  static Set<String> loadAwarded(SharedPreferences prefs, {DateTime? now}) {
    if (prefs.getString(_awardedDateKey) != _iso(now)) return <String>{};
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

  /// Records the claim *before* the grant.
  static Future<void> markAwarded(
    SharedPreferences prefs,
    String loopId, {
    DateTime? now,
  }) async {
    final awarded = loadAwarded(prefs, now: now)..add(loopId);
    await prefs.setString(_awardedDateKey, _iso(now));
    await prefs.setString(_awardedKey, jsonEncode(awarded.toList()..sort()));
  }

  /// Restores eligibility after an un-tick. Points already granted are NOT
  /// clawed back (same reasoning as [DailyGoalAwardLedger] in
  /// `daily_goal_store.dart`): `addPoints` has no inverse, and over-refunding
  /// is the unrecoverable direction.
  static Future<bool> unmarkAwarded(
    SharedPreferences prefs,
    String loopId, {
    DateTime? now,
  }) {
    final awarded = loadAwarded(prefs, now: now);
    if (!awarded.remove(loopId)) return Future.value(false);
    return prefs
        .setString(_awardedKey, jsonEncode(awarded.toList()..sort()))
        .then((_) => true);
  }

  static Map<String, HabitLoopStreak> loadStreaks(SharedPreferences prefs) {
    final String? raw = prefs.getString(_streaksKey);
    if (raw == null || raw.isEmpty) return const <String, HabitLoopStreak>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const <String, HabitLoopStreak>{};
      return decoded.map<String, HabitLoopStreak>(
        (key, value) => MapEntry<String, HabitLoopStreak>(
          key is String ? key : key.toString(),
          HabitLoopStreak.fromJson(value),
        ),
      );
    } on FormatException {
      return const <String, HabitLoopStreak>{};
    }
  }

  static Future<void> saveStreaks(
    SharedPreferences prefs,
    Map<String, HabitLoopStreak> streaks,
  ) =>
      prefs.setString(
        _streaksKey,
        jsonEncode(streaks.map((id, streak) => MapEntry(id, streak.toJson()))),
      );
}

/// What one [HabitLoopService.tap] changed, mirroring
/// [DailyGoalAwardResult] from `daily_goal_store.dart`.
class HabitLoopAwardResult {
  const HabitLoopAwardResult({
    this.awardedNow = false,
    this.revokedNow = false,
    this.pointsGranted = 0,
  });

  /// A new claim was recorded and paid.
  final bool awardedNow;

  /// An un-tick restored eligibility. Points are not clawed back.
  final bool revokedNow;

  /// Affection actually granted (0 when nothing was paid).
  final int pointsGranted;

  bool get isNoop => !awardedNow && !revokedNow;
}

/// Owns the three daily loops: completion counters, once-per-day affection
/// awards (claim-before-grant) and per-loop day-streaks.
///
/// Singleton like `HabitLifeService`; every method is async and takes an
/// optional [prefs] (default `PrefsCache.instance`) plus [now] so tests can
/// drive day changes without flaky clocks.
class HabitLoopService {
  static final HabitLoopService instance = HabitLoopService._();
  HabitLoopService._();

  /// Affection per loop per day, matching the per-goal payout on the goals
  /// card so no ritual is worth "more" than another by accident.
  static const int pointsPerLoop = 10;

  /// Glasses the hydration loop may log per day (cap 3, after which the
  /// counter honestly stops).
  static const int hydrationCapPerDay = 3;

  /// Millilitres each tap of the hydration loop records into
  /// `HydrationNutritionService` — a real, small glass of water.
  static const int glassMl = 250;

  static SharedPreferences _prefs(SharedPreferences? prefs) =>
      prefs ?? PrefsCache.instance;

  static int _cap(String loopId) =>
      loopId == HabitLoopIds.hydration ? hydrationCapPerDay : 1;

  /// Reads today's state for the UI.
  Future<HabitLoopSnapshot> snapshot({
    SharedPreferences? prefs,
    DateTime? now,
  }) async {
    final p = _prefs(prefs);
    final day = now ?? DateTime.now();
    final counts = HabitLoopStore.loadCounts(p, now: day);
    final awarded = HabitLoopStore.loadAwarded(p, now: day);
    final streaks = HabitLoopStore.loadStreaks(p);
    return _buildSnapshot(day, counts, awarded, streaks);
  }

  /// Tapping a loop.
  ///
  /// * One-tap loops ([HabitLoopIds.morning], [HabitLoopIds.evening]): the first
  ///   tap completes and claims the day's award; tapping again un-ticks and
  ///   restores eligibility (the points are not clawed back).
  /// * [HabitLoopIds.hydration]: taps increment up to [hydrationCapPerDay];
  ///   the 0→1 transition claims the award and counts the day in the streak.
  ///   Increments cannot be undone — they are real water, recorded into the
  ///   wellness tracker.
  Future<HabitLoopSnapshot> tap(
    String loopId, {
    SharedPreferences? prefs,
    DateTime? now,
  }) async {
    final p = _prefs(prefs);
    final day = now ?? DateTime.now();
    var counts = await _mutableCounts(p, day);
    if (loopId == HabitLoopIds.hydration) {
      return _incrementHydration(p, day, counts);
    }
    final completed = (counts[loopId] ?? 0) > 0;
    if (completed) {
      // One-tap loops can be un-ticked; this restores award eligibility.
      await HabitLoopStore.saveCounts(p, counts..[loopId] = 0, now: day);
      await HabitLoopStore.unmarkAwarded(p, loopId, now: day);
    } else {
      await _complete(p, day, counts, loopId);
    }
    return snapshot(prefs: p, now: day);
  }

  /// Called by the daily ritual page when it opens: showing up IS the morning
  /// check-in. Completing the loop automatically (idempotent per day — twice
  /// on the same day claims nothing extra) so the row reads as done because
  /// the user genuinely arrived.
  Future<HabitLoopSnapshot> recordMorningOpen({
    SharedPreferences? prefs,
    DateTime? now,
  }) async {
    final p = _prefs(prefs);
    final day = now ?? DateTime.now();
    final counts = await _mutableCounts(p, day);
    if ((counts[HabitLoopIds.morning] ?? 0) == 0) {
      await _complete(p, day, counts, HabitLoopIds.morning);
    }
    return _buildSnapshot(
      day,
      counts,
      HabitLoopStore.loadAwarded(p, now: day),
      HabitLoopStore.loadStreaks(p),
    );
  }

  /// Completes [loopId] on [day]: persist → claim → grant → streak. An undone
  /// award is re-paid here on a genuine re-completion, matching ROUTINE-004.
  Future<void> _complete(
    SharedPreferences p,
    DateTime day,
    Map<String, int> counts,
    String loopId,
  ) async {
    // 1) Completion first, so a crash below leaves a tick the user can see
    //    (and no award they cannot explain).
    await HabitLoopStore.saveCounts(p, counts..[loopId] = 1, now: day);
    // 2) Claim-before-grant, exactly like DailyGoalAwardLedger.apply.
    final already = HabitLoopStore.loadAwarded(p, now: day).contains(loopId);
    if (!already) {
      await HabitLoopStore.markAwarded(p, loopId, now: day);
      await AffectionService.instance.addPoints(pointsPerLoop);
    }
    // 3) The streak day is credited wherever the award lands, or not.
    await _bumpStreak(p, loopId, day);
  }

  /// Hydration increments: counter first, then the real wellness record, then
  /// the (first-increment-only) claim/grant/streak.
  Future<HabitLoopSnapshot> _incrementHydration(
    SharedPreferences p,
    DateTime day,
    Map<String, int> counts,
  ) async {
    const loopId = HabitLoopIds.hydration;
    final current = counts[loopId] ?? 0;
    if (current >= _cap(loopId)) return snapshot(prefs: p, now: day);
    await HabitLoopStore.saveCounts(p, counts..[loopId] = current + 1, now: day);
    await HydrationNutritionService.instance
        .logWaterIntake(glassMl)
        .catchError((Object err) {
      // The nudge is still valid even if the wellness record fails; the
      // counter above is the honest state the UI reads.
    });
    final firstIncrementToday = current == 0;
    final already = HabitLoopStore.loadAwarded(p, now: day).contains(loopId);
    if (firstIncrementToday && !already) {
      await HabitLoopStore.markAwarded(p, loopId, now: day);
      await AffectionService.instance.addPoints(pointsPerLoop);
      await _bumpStreak(p, loopId, day);
    }
    return snapshot(prefs: p, now: day);
  }

  /// Streaks count days the loop was answered; an un-tick does not rewrite
  /// history, and a skipped day resets the run (derives truth from dates).
  Future<void> _bumpStreak(
    SharedPreferences p,
    String loopId,
    DateTime day,
  ) async {
    final streaks = Map<String, HabitLoopStreak>.from(
      HabitLoopStore.loadStreaks(p),
    );
    final stored = streaks[loopId] ?? const HabitLoopStreak();
    final today = StreakService.isoDate(day);
    if (stored.lastDate == today) return;
    final yesterday = StreakService.isoDate(
      day.subtract(const Duration(days: 1)),
    );
    final current =
        stored.lastDate == yesterday ? stored.current + 1 : 1;
    streaks[loopId] = HabitLoopStreak(
      current: current,
      best: current > stored.best ? current : stored.best,
      lastDate: today,
    );
    await HabitLoopStore.saveStreaks(p, streaks);
  }

  Future<Map<String, int>> _mutableCounts(
    SharedPreferences p,
    DateTime day,
  ) async =>
      Map<String, int>.from(HabitLoopStore.loadCounts(p, now: day));

  HabitLoopSnapshot _buildSnapshot(
    DateTime day,
    Map<String, int> counts,
    Set<String> awarded,
    Map<String, HabitLoopStreak> streaks,
  ) {
    return HabitLoopSnapshot(
      day: StreakService.isoDate(day),
      loops: <HabitLoopStatus>[
        for (final id in HabitLoopIds.all)
          HabitLoopStatus(
            id: id,
            cap: _cap(id),
            count: counts[id] ?? 0,
            awarded: awarded.contains(id),
            currentStreak: streaks[id]?.current ?? 0,
            bestStreak: streaks[id]?.best ?? 0,
          ),
      ],
    );
  }
}

/// The once-per-day gratitude moment (P31).
///
/// One line, one tap, five affection points — paid at most once per *day*,
/// claim-before-grant like the loops, so re-editing the note can never re-pay.
abstract final class RitualGratitude {
  static const String _key = PrefsKeys.ritualGratitude;
  static const String _awardedKey = PrefsKeys.ritualGratitudeAwarded;
  static const String _awardedDateKey = PrefsKeys.ritualGratitudeAwardedDate;

  static const int points = 5;

  static String _iso(DateTime? now) =>
      StreakService.isoDate(now ?? DateTime.now());

  /// Today's note, or `null` when nothing was written today (an honest empty
  /// state — yesterday's note never pretends to be today's).
  static String? loadToday(SharedPreferences prefs, {DateTime? now}) {
    try {
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      if (decoded['date'] != _iso(now)) return null;
      final text = decoded['text'];
      if (text is! String || text.isEmpty) return null;
      return text;
    } on FormatException {
      return null;
    }
  }

  /// Saves the note for today.
  static Future<void> save(
    SharedPreferences prefs,
    String text, {
    DateTime? now,
  }) =>
      prefs.setString(
        _key,
        jsonEncode(<String, String>{'date': _iso(now), 'text': text}),
      );

  /// Whether the day's [points] have already been claimed.
  static bool awardedToday(SharedPreferences prefs, {DateTime? now}) =>
      prefs.getBool(_awardedKey) == true &&
      prefs.getString(_awardedDateKey) == _iso(now);

  /// Claims [points] (via AffectionService) unless they were already claimed
  /// today. The claim is recorded *before* the grant.
  static Future<int> claimOncePerDay(
    SharedPreferences prefs, {
    DateTime? now,
  }) async {
    if (awardedToday(prefs, now: now)) return 0;
    final day = _iso(now);
    await prefs.setString(_awardedDateKey, day);
    await prefs.setBool(_awardedKey, true);
    final before = AffectionService.instance.points;
    await AffectionService.instance.addPoints(points);
    return AffectionService.instance.points - before;
  }
}
