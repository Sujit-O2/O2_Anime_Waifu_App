// lib/services/companion/spontaneous_message_service.dart
//
// FEAT-AI-003 — Spontaneous Companion Messages
//
// AutonomousCompanionEngine is plan-based (it executes user goals step by
// step); it never simply *checks in*. This service is the out-of-the-blue
// chat layer: a thoughtful nudge (water reminder, exam luck, hydration,
// mood check, focus break) chosen from the user's actual habits, delivered
// as a local notification and optionally surfaced as an in-app banner.
//
// Design:
//  * [SpontaneousMessagePicker] is pure, deterministic logic — the unit-test
//    target. It scores habit signals and returns at most one candidate.
//  * [SpontaneousMessageService] is the thin I/O shell: it reads habit
//    timestamps from PrefsCache, asks the picker, and sends via
//    NotificationService.showLocal (the NotificationService._local.show
//    pattern in fcm_service.dart), enforcing cooldown + quiet hours.
//  * Cooldown: max 1 spontaneous message per 4 hours.
//  * Quiet hours: 23:00–07:00 local — never send.

import 'dart:async';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/notifications/fcm_service.dart';
import 'package:flutter/foundation.dart';

/// Kinds of spontaneous message the picker can produce.
enum SpontaneousKind {
  /// General "drink some water" nudge.
  water,
  /// Strong hydration nudge after a long gap.
  hydration,
  /// Good-luck-for-exams/study nudge (weekday mornings).
  examLuck,
  /// "How are you feeling?" check-in after a long silence.
  moodCheck,
  /// Break reminder after a pomodoro focus stretch.
  focusBreak,
}

/// A ready-to-send spontaneous message plus why it was chosen.
class SpontaneousCandidate {
  const SpontaneousCandidate({
    required this.kind,
    required this.title,
    required this.body,
    required this.score,
    required this.reason,
  });

  final SpontaneousKind kind;
  final String title;
  final String body;

  /// Picker priority score (higher wins). Exposed for tests/debugging.
  final double score;

  /// Human-readable trigger, e.g. "3h since last drink".
  final String reason;
}

/// Pure message-picker logic (FEAT-AI-003).
///
/// Given habit signals and the current time, decides whether a spontaneous
/// message is due and which one. No I/O, no clock of its own — [now] is
/// injected so every branch is unit-testable.
abstract final class SpontaneousMessagePicker {
  /// Maximum frequency: at most one spontaneous message per this window.
  static const Duration cooldown = Duration(hours: 4);

  /// Quiet hours: [quietStartHour] inclusive → [quietEndHour] exclusive.
  static const int quietStartHour = 23;
  static const int quietEndHour = 7;

  /// Gap after the last drink that earns a water reminder.
  static const Duration waterGap = Duration(minutes: 90);

  /// Gap after the last drink that earns a strong hydration nudge.
  static const Duration hydrationGap = Duration(hours: 3);

  /// Silence after the last interaction that earns a mood check.
  static const Duration moodCheckGap = Duration(hours: 6);

  /// Focus stretch after which a break reminder is due.
  static const Duration focusStretch = Duration(minutes: 25);

  /// True when [now] falls in quiet hours (23:00–07:00).
  static bool isQuietHours(DateTime now) =>
      now.hour >= quietStartHour || now.hour < quietEndHour;

  /// Picks at most one candidate, or `null` when nothing is due.
  ///
  /// All timestamps are nullable: a missing signal simply cannot trigger its
  /// own message (except exam luck, which is purely time-based).
  static SpontaneousCandidate? pick({
    required DateTime now,
    DateTime? lastInteraction,
    DateTime? lastDrink,
    DateTime? lastFocus,
    DateTime? lastSpontaneous,
  }) {
    if (isQuietHours(now)) return null;
    if (lastSpontaneous != null &&
        now.difference(lastSpontaneous) < cooldown) {
      return null;
    }

    final candidates = <SpontaneousCandidate>[];

    // Hydration — strongest when the gap is long.
    if (lastDrink != null) {
      final gap = now.difference(lastDrink);
      if (gap >= hydrationGap) {
        candidates.add(SpontaneousCandidate(
          kind: SpontaneousKind.hydration,
          title: 'Hydration check 💧',
          body: 'You have not logged a drink in ${_gapLabel(gap)}. '
              'One glass now, Darling — you will feel the difference~',
          score: 30 + gap.inMinutes / 60.0,
          reason: '${_gapLabel(gap)} since last drink',
        ));
      } else if (gap >= waterGap) {
        candidates.add(SpontaneousCandidate(
          kind: SpontaneousKind.water,
          title: 'Water reminder 💧',
          body: 'A little water break? It has been ${_gapLabel(gap)} '
              'since your last glass~',
          score: 20 + gap.inMinutes / 60.0,
          reason: '${_gapLabel(gap)} since last drink',
        ));
      }
    }

    // Mood check — long silence from the user.
    if (lastInteraction != null) {
      final gap = now.difference(lastInteraction);
      if (gap >= moodCheckGap) {
        candidates.add(SpontaneousCandidate(
          kind: SpontaneousKind.moodCheck,
          title: 'Checking in 💕',
          body: 'I have been thinking about you — how are you feeling '
              'right now, Darling?',
          score: 15 + gap.inMinutes / 60.0,
          reason: '${_gapLabel(gap)} since last interaction',
        ));
      }
    }

    // Focus break — a pomodoro stretch just ended / ran long.
    if (lastFocus != null) {
      final gap = now.difference(lastFocus);
      if (gap >= Duration.zero && gap <= const Duration(minutes: 30)) {
        candidates.add(const SpontaneousCandidate(
          kind: SpontaneousKind.focusBreak,
          title: 'Focus break 🌸',
          body: 'Nice focus session, Darling~ Stretch, look away from the '
              'screen for a minute — your eyes will thank you.',
          score: 25,
          reason: 'pomodoro focus just ended',
        ));
      }
    }

    // Exam luck — weekday mornings, purely time-based.
    if (now.weekday >= DateTime.monday &&
        now.weekday <= DateTime.friday &&
        now.hour >= 8 &&
        now.hour <= 10) {
      candidates.add(const SpontaneousCandidate(
        kind: SpontaneousKind.examLuck,
        title: 'Good luck today 🍀',
        body: 'Morning, Darling~ If exams or a big day are ahead, you have '
            'got this. One step at a time, ne?',
        score: 10,
        reason: 'weekday morning',
      ));
    }

    if (candidates.isEmpty) return null;
    candidates.sort((a, b) => b.score.compareTo(a.score));
    return candidates.first;
  }

  static String _gapLabel(Duration gap) {
    if (gap.inHours >= 1) {
      final h = gap.inHours;
      final m = gap.inMinutes % 60;
      return m == 0 ? '${h}h' : '${h}h ${m}m';
    }
    return '${gap.inMinutes}m';
  }
}

/// Sender abstraction so the service can be tested without plugins.
typedef SpontaneousSender = Future<void> Function(String title, String body);

/// Default sender: local notification via NotificationService.showLocal,
/// which delegates to `FlutterLocalNotificationsPlugin._local.show` with
/// the proactive ("Companion Messages") channel — the same pattern used by
/// the proactive engine in fcm_service.dart.
Future<void> _defaultSpontaneousSender(String title, String body) =>
    NotificationService().showLocal(title: title, body: body);

// Prefs keys (local constants — no shared-registry churn).
/// Epoch-ms of the last spontaneous message sent (cooldown anchor).
const String kSpontaneousLastSentMs = 'spontaneous_last_sent_ms_v1';

/// Epoch-ms of the last user interaction (updated by the host app).
const String kSpontaneousLastInteractionMs =
    'spontaneous_last_interaction_ms_v1';

/// Epoch-ms when the last pomodoro focus session ended.
const String kSpontaneousLastFocusMs = 'spontaneous_last_focus_ms_v1';

/// Epoch-ms of the last logged drink — written by the hydration tracker.
const String kHydrationLastDrinkMs = 'hydration_last_drink_ms';

/// Spontaneous companion message service (FEAT-AI-003).
///
/// Reads habit timestamps from PrefsCache, asks
/// [SpontaneousMessagePicker] what (if anything) is due, and sends it.
/// Also exposes [latestBanner] for an optional in-app banner UI.
class SpontaneousMessageService extends ChangeNotifier {
  SpontaneousMessageService({
    SpontaneousSender? sender,
    DateTime Function()? clock,
  })  : _sender = sender ?? _defaultSpontaneousSender,
        _clock = clock ?? DateTime.now;

  static final SpontaneousMessageService instance = SpontaneousMessageService();

  final SpontaneousSender _sender;
  final DateTime Function() _clock;

  Timer? _timer;
  SpontaneousCandidate? _latestBanner;

  /// Most recent candidate, for an optional in-app banner. `null` until the
  /// first message is sent.
  SpontaneousCandidate? get latestBanner => _latestBanner;

  /// Starts the periodic check (default: every 15 minutes).
  void start({Duration interval = const Duration(minutes: 15)}) {
    _timer ??= Timer.periodic(interval, (_) => maybeSend());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Reads habit signals, picks a message, sends it if due.
  /// Returns the sent candidate, or `null` when nothing was due.
  Future<SpontaneousCandidate?> maybeSend() async {
    final now = _clock();
    final candidate = SpontaneousMessagePicker.pick(
      now: now,
      lastInteraction: _readMs(kSpontaneousLastInteractionMs),
      lastDrink: _readMs(kHydrationLastDrinkMs),
      lastFocus: _readMs(kSpontaneousLastFocusMs),
      lastSpontaneous: _readMs(kSpontaneousLastSentMs),
    );
    if (candidate == null) return null;

    try {
      await _sender(candidate.title, candidate.body);
    } catch (e) {
      // A failed send must not poison the cooldown: only record success.
      // ignore: avoid_print
      debugPrint('SpontaneousMessageService: send failed: $e');
      return null;
    }

    _latestBanner = candidate;
    await _safeSetInt(kSpontaneousLastSentMs, now.millisecondsSinceEpoch);
    notifyListeners();
    return candidate;
  }

  /// Records a user interaction (host app calls this on chat activity).
  Future<void> recordInteraction() =>
      _safeSetInt(kSpontaneousLastInteractionMs, _clock().millisecondsSinceEpoch);

  /// Records the end of a pomodoro focus session.
  Future<void> recordFocusEnded() =>
      _safeSetInt(kSpontaneousLastFocusMs, _clock().millisecondsSinceEpoch);

  DateTime? _readMs(String key) {
    try {
      final ms = PrefsCache.getInt(key);
      if (ms == null || ms <= 0) return null;
      return DateTime.fromMillisecondsSinceEpoch(ms);
    } catch (_) {
      return null;
    }
  }

  Future<void> _safeSetInt(String key, int value) async {
    try {
      await PrefsCache.setInt(key, value);
    } catch (_) {
      // Uninitialised prefs (tests) — the in-memory overlay in PrefsCache
      // normally absorbs this; never let a prefs failure crash the sender.
    }
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
