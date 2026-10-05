import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where a routine stands for a given day (ROUTINE-005).
enum RoutineStatus {
  /// On the list for today, not done and not deliberately passed on.
  planned,

  /// Ticked off. The only state that pays out.
  completed,

  /// The user explicitly chose not to do it today.
  ///
  /// Distinct from "still to do" on purpose: a deliberate skip is a decision
  /// the app must remember and must never re-prompt about.
  skipped,

  /// The routine's time passed and it was neither done nor skipped.
  ///
  /// Only ever produced for routines that *have* a time (ROUTINE-006) — an
  /// all-day routine has no moment it becomes late, so calling it overdue would
  /// be inventing a deadline the user never set.
  overdue;

  /// Whether this status counts as "handled" for today, i.e. the app should
  /// stop nudging.
  bool get isSettled =>
      this == RoutineStatus.completed || this == RoutineStatus.skipped;
}

/// A routine's timing. Routines with no fixed time are explicitly modelled
/// rather than being given an invented one (ROUTINE-006).
class RoutineSchedule {
  const RoutineSchedule.allDay() : minutesOfDay = null;

  const RoutineSchedule.at(int hour, int minute)
    : minutesOfDay = (hour * 60) + minute;

  /// `null` means "sometime today, at the user's convenience".
  final int? minutesOfDay;

  /// Whether this routine has a time at all.
  bool get hasFixedTime => minutesOfDay != null;

  /// Whether [now] is past this routine's time today.
  ///
  /// Always `false` for an all-day routine — that is the whole point.
  bool isPastTime(DateTime now) {
    final minutes = minutesOfDay;
    if (minutes == null) return false;
    return (now.hour * 60) + now.minute >= minutes;
  }

  /// `"09:30"`, or `"any time"` for an all-day routine.
  String describe() {
    final minutes = minutesOfDay;
    if (minutes == null) return 'any time';
    final h = (minutes ~/ 60).toString().padLeft(2, '0');
    final m = (minutes % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Overlaps [other] within [toleranceMinutes].
  ///
  /// Used to reject conflicting schedules before they are saved (ROUTINE-010).
  /// All-day routines never overlap anything, because they have no moment to
  /// collide with.
  bool conflictsWith(RoutineSchedule other, {int toleranceMinutes = 5}) {
    final mine = minutesOfDay;
    final theirs = other.minutesOfDay;
    if (mine == null || theirs == null) return false;
    return (mine - theirs).abs() < toleranceMinutes;
  }

  @override
  bool operator ==(Object other) =>
      other is RoutineSchedule && other.minutesOfDay == minutesOfDay;

  @override
  int get hashCode => minutesOfDay.hashCode;
}

/// A single routine as the app models it: an identity, a schedule and whether
/// its notifications are switched on.
class Routine {
  const Routine({
    required this.id,
    required this.title,
    this.schedule = const RoutineSchedule.allDay(),
    this.notificationsEnabled = true,
  });

  final String id;
  final String title;
  final RoutineSchedule schedule;

  /// Whether this routine may post a reminder.
  ///
  /// Independent of whether the routine exists: switching reminders off keeps
  /// the routine and its whole history (ROUTINE-009).
  final bool notificationsEnabled;

  Routine copyWith({
    RoutineSchedule? schedule,
    bool? notificationsEnabled,
    String? title,
  }) => Routine(
    id: id,
    title: title ?? this.title,
    schedule: schedule ?? this.schedule,
    notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'minutesOfDay': schedule.minutesOfDay,
    'notificationsEnabled': notificationsEnabled,
  };

  /// Tolerant decode: a routine that cannot be read is skipped rather than
  /// crashing the whole list, and an absent `notificationsEnabled` defaults to
  /// on (the pre-feature behaviour).
  static Routine? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    if (id is! String || id.isEmpty) return null;
    final minutes = raw['minutesOfDay'];
    return Routine(
      id: id,
      title: raw['title'] is String ? raw['title'] as String : id,
      schedule: minutes is int
          ? RoutineSchedule.at(minutes ~/ 60, minutes % 60)
          : const RoutineSchedule.allDay(),
      notificationsEnabled: raw['notificationsEnabled'] is bool
          ? raw['notificationsEnabled'] as bool
          : true,
    );
  }
}

/// Resolves a routine's status for a day, from two pieces of recorded truth.
class RoutineStatusResolver {
  RoutineStatusResolver._();

  /// Status of [routine] on [now].
  ///
  /// Precedence is deliberate and one-directional: a completion always wins
  /// over a skip (undoing a skip by completing the routine is legitimate), and
  /// a skip always wins over an overdue flag (deliberately declining something
  /// at 9pm is not "overdue", it is skipped). Overdue is only ever reached for
  /// a routine with a fixed time whose moment has passed.
  static RoutineStatus resolve({
    required Routine routine,
    required bool completed,
    required bool skipped,
    required DateTime now,
  }) {
    if (completed) return RoutineStatus.completed;
    if (skipped) return RoutineStatus.skipped;
    if (routine.schedule.isPastTime(now)) return RoutineStatus.overdue;
    return RoutineStatus.planned;
  }

  /// Statuses for a whole day, as a map keyed by routine id.
  static Map<String, RoutineStatus> resolveAll({
    required List<Routine> routines,
    required Set<String> completed,
    required Set<String> skipped,
    required DateTime now,
  }) => <String, RoutineStatus>{
    for (final routine in routines)
      routine.id: resolve(
        routine: routine,
        completed: completed.contains(routine.id),
        skipped: skipped.contains(routine.id),
        now: now,
      ),
  };
}

/// Owns the persisted routine list: schedules, per-routine notification
/// switches, and the per-day completed/skipped marks.
///
/// Backed by [PrefsKeys.dismissedRoutines] (dismissals), [PrefsKeys.
/// dailyGoalsSkipped] (skips) and the daily goal completion state. Kept in one
/// place so the daily goals screen, the habit tracker and any future routine
/// surface cannot drift into three different notions of "done".
class RoutineStore {
  RoutineStore._();

  // ── Dismissals (ROUTINE-013) ──────────────────────────────────────────────

  /// Routines the user dismissed from a suggestion list.
  static Set<String> dismissed({SharedPreferences? prefs}) =>
      _decodeStringSet(_prefs(prefs)?.getString(PrefsKeys.dismissedRoutines));

  /// Dismisses [routineId] so it is not suggested again.
  static Future<void> dismiss(String routineId, {SharedPreferences? prefs}) =>
      _mutate(
        PrefsKeys.dismissedRoutines,
        (set) => set.add(routineId),
        prefs: prefs,
      );

  /// Whether [routineId] is currently suppressed from suggestions.
  static bool isDismissed(String routineId, {SharedPreferences? prefs}) =>
      dismissed(prefs: prefs).contains(routineId);

  /// Brings a dismissed routine back. Un-dismissal exists because "don't show
  /// this again" must not be a one-way door (ROUTINE-001).
  static Future<void> restore(String routineId, {SharedPreferences? prefs}) =>
      _mutate(
        PrefsKeys.dismissedRoutines,
        (set) => set.remove(routineId),
        prefs: prefs,
      );

  static Future<void> clearDismissals({SharedPreferences? prefs}) =>
      _mutate(PrefsKeys.dismissedRoutines, (set) => set.clear(), prefs: prefs);

  /// Filters [ids] down to those the user has not dismissed.
  static List<String> suggestions(
    Iterable<String> ids, {
    SharedPreferences? prefs,
  }) {
    final hidden = dismissed(prefs: prefs);
    return ids.where((id) => !hidden.contains(id)).toList(growable: false);
  }

  // ── Notification switches (ROUTINE-009) ───────────────────────────────────

  /// Whether reminders may fire for [routineId].
  ///
  /// Unknown routines default to `true` so enabling a reminder for a newly
  /// added routine does not require an extra write.
  static bool notificationsEnabled(
    String routineId, {
    SharedPreferences? prefs,
  }) {
    final stored = _prefs(prefs)?.getBool(_notifKey(routineId));
    // Unknown routines default to `true` so enabling a reminder for a newly
    // added routine does not require an extra write.
    return stored ?? true;
  }

  /// Switches reminders off for [routineId] without touching the routine or
  /// its history.
  static Future<void> setNotificationsEnabled(
    String routineId,
    bool enabled, {
    SharedPreferences? prefs,
  }) async {
    await (prefs ?? _requirePrefs()).setBool(_notifKey(routineId), enabled);
  }

  static String _notifKey(String routineId) => 'routine.notify.$routineId';

  // ── Schedule registry (ROUTINE-010) ───────────────────────────────────────

  /// Persisted routines with their schedules.
  ///
  /// Storage key is derived from [PrefsKeys] rather than being a new global
  /// constant, because this is routine-scoped data — see [_registryKey].
  static List<Routine> routines({SharedPreferences? prefs}) =>
      _decodeRoutines(_prefs(prefs)?.getString(_registryKey));

  /// Saves [routines], rejecting any schedule that collides with an existing
  /// one (ROUTINE-010).
  ///
  /// Returns the routines that were actually persisted, so the caller can tell
  /// the user which edit was refused rather than silently dropping it.
  static Future<List<Routine>> saveRoutines(
    List<Routine> routines, {
    SharedPreferences? prefs,
  }) async {
    final accepted = withoutConflicts(routines);
    final target = prefs ?? _requirePrefs();
    await target.setString(
      _registryKey,
      jsonEncode(accepted.map((routine) => routine.toJson()).toList()),
    );
    return accepted;
  }

  /// [routines] minus any whose schedule conflicts with an earlier entry.
  ///
  /// First-wins, so the outcome does not depend on which record is edited.
  /// Conflict tolerance is 5 minutes — two reminders inside 5 minutes of each
  /// other are indistinguishable in a notification tray.
  static List<Routine> withoutConflicts(
    List<Routine> routines, {
    int toleranceMinutes = 5,
  }) {
    final accepted = <Routine>[];
    for (final routine in routines) {
      final clashes = accepted.any(
        (other) =>
            other.id != routine.id &&
            other.schedule.conflictsWith(
              routine.schedule,
              toleranceMinutes: toleranceMinutes,
            ),
      );
      if (!clashes) accepted.add(routine);
    }
    return accepted;
  }

  /// Routines whose reminders are allowed right now.
  ///
  /// Combines the per-routine switch with the dismissal list, so a dismissed
  /// routine stops reminding without being deleted.
  static List<Routine> remindable({SharedPreferences? prefs}) {
    final source = prefs ?? _prefsOrNull();
    final hidden = dismissed(prefs: source);
    return routines(prefs: source)
        .where((routine) => routine.notificationsEnabled)
        .where((routine) => !hidden.contains(routine.id))
        .toList(growable: false);
  }

  /// Storage key for the routine registry.
  ///
  /// Routine-scoped data, so it lives here rather than in [PrefsKeys] alongside
  /// the app-wide keys. This is the migration surface ROUTINE-012 tracks.
  static const String _registryKey = 'routine_registry_v1';

  // ── Per-day marks ─────────────────────────────────────────────────────────

  /// Goal/routine ids deliberately skipped on the day containing [now].
  static Set<String> skippedToday({SharedPreferences? prefs, DateTime? now}) {
    final source = prefs ?? _prefsOrNull();
    final raw = source?.getString(PrefsKeys.dailyGoalsSkipped);
    final set = _decodeStringSet(raw);
    if (set.isEmpty) return set;
    // Entries are stored as `<isoDate>|<id>` when a date is known, so a stale
    // skip cannot silence today's routine.
    final day = StreakService.isoDate(now ?? DateTime.now());
    final todays = <String>{};
    for (final entry in set) {
      final sep = entry.indexOf('|');
      if (sep <= 0) {
        // Legacy, undated entry — cannot prove it is stale, so honour it.
        todays.add(entry);
      } else if (entry.substring(0, sep) == day) {
        todays.add(entry.substring(sep + 1));
      }
    }
    return todays;
  }

  /// Records that [id] was deliberately skipped today.
  static Future<void> markSkipped(
    String id, {
    SharedPreferences? prefs,
    DateTime? now,
  }) {
    final day = StreakService.isoDate(now ?? DateTime.now());
    final entry = '$day|$id';
    return _mutate(PrefsKeys.dailyGoalsSkipped, (set) {
      set.remove(id);
      set.add(entry);
    }, prefs: prefs);
  }

  /// Un-skips [id], e.g. because the user changed their mind and did it.
  static Future<void> clearSkipped(String id, {SharedPreferences? prefs}) =>
      _mutate(
        PrefsKeys.dailyGoalsSkipped,
        (set) => set.removeWhere((e) => e == id || e.endsWith('|$id')),
        prefs: prefs,
      );

  // ── History export / delete (ROUTINE-015) ─────────────────────────────────

  /// Routine and goal history as plain JSON, independent of chat.
  ///
  /// Everything here lives under routine-owned keys, so exporting routines
  /// cannot leak or omit conversation data, and deleting routines leaves chat
  /// untouched.
  static Map<String, dynamic> exportHistory({
    SharedPreferences? prefs,
    DateTime? now,
  }) {
    final source = prefs ?? _prefsOrNull();
    final day = StreakService.isoDate(now ?? DateTime.now());
    final skippedRaw = source?.getString(PrefsKeys.dailyGoalsSkipped);
    return <String, dynamic>{
      'exportedAt': (now ?? DateTime.now()).toIso8601String(),
      'routines': routines(
        prefs: source,
      ).map((routine) => routine.toJson()).toList(),
      'dismissedRoutines': dismissed(prefs: source).toList()..sort(),
      'notificationSwitches': <String, bool>{
        for (final routine in routines(prefs: source))
          routine.id: routine.notificationsEnabled,
      },
      'today': <String, dynamic>{
        'date': day,
        'completedGoals': source?.getString(PrefsKeys.dailyGoalsState) ?? '[]',
        'completedDate': source?.getString(PrefsKeys.dailyGoalsDate),
        'skippedGoals': skippedRaw ?? '[]',
      },
    };
  }

  /// Deletes routine history. Chat history and affection points are untouched.
  static Future<void> deleteHistory({SharedPreferences? prefs}) async {
    final target = prefs ?? _requirePrefs();
    for (final key in <String>[
      PrefsKeys.dismissedRoutines,
      PrefsKeys.dailyGoalsSkipped,
      PrefsKeys.dailyGoalsState,
      PrefsKeys.dailyGoalsDate,
      _registryKey,
    ]) {
      await target.remove(key);
    }
  }

  // ── internals ─────────────────────────────────────────────────────────────

  /// Read-modify-write of a `Set<String>`-shaped prefs key.
  ///
  /// Takes the key explicitly rather than inferring it from a flag, so adding a
  /// third set-backed key cannot silently write to the wrong one.
  static Future<void> _mutate(
    String key,
    void Function(Set<String> current) mutate, {
    SharedPreferences? prefs,
  }) async {
    final target = prefs ?? _requirePrefs();
    final next = _decodeStringSet(target.getString(key));
    mutate(next);
    await target.setString(key, jsonEncode(next.toList()..sort()));
  }

  static Set<String> _decodeStringSet(String? raw) {
    if (raw == null || raw.isEmpty) return <String>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <String>{};
      return decoded.whereType<String>().toSet();
    } on FormatException {
      return <String>{};
    }
  }

  static List<Routine> _decodeRoutines(String? raw) {
    if (raw == null || raw.isEmpty) return <Routine>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <Routine>[];
      return decoded
          .map(Routine.fromJson)
          .whereType<Routine>()
          .toList(growable: false);
    } on FormatException {
      return <Routine>[];
    }
  }

  static SharedPreferences? _prefs(SharedPreferences? prefs) =>
      prefs ?? _prefsOrNull();

  static SharedPreferences? _prefsOrNull() {
    try {
      return PrefsCache.instance;
    } on StateError {
      return null;
    }
  }

  static SharedPreferences _requirePrefs() => PrefsCache.instance;
}
