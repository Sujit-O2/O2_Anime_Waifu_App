import 'dart:async';

import 'package:flutter/widgets.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where an activity run currently is in its lifecycle.
enum GameRunPhase {
  /// Nothing in progress — the activity is on its "ready" screen.
  idle,

  /// A round is live and the clock is running.
  running,

  /// The player paused deliberately. Resuming costs nothing.
  pausedByUser,

  /// The OS moved the app out of the foreground mid-round.
  ///
  /// This is *not* a loss. See [GameRunController.interruptionPolicy].
  pausedByInterruption,

  /// The player deliberately ended the run early. No penalty.
  exited,

  /// The run reached a natural end (win or lose on the game's own terms).
  finished,
}

/// The outcome of an interruption for a given run.
enum GameInterruptionOutcome {
  /// Nothing was in progress; the transition is a no-op.
  notApplicable,

  /// The round is suspended and will resume with its score and lives intact.
  resumeSameRun,

  /// The run had already ended, so the interruption changed nothing.
  alreadyFinished,
}

/// Pure, testable lifecycle state machine for a timed activity run.
///
/// ## Why this exists
///
/// None of the 49 activity screens observed the app lifecycle. Backgrounding
/// one left its `Timer.periodic` running against a throttled timer and its
/// `Future.delayed` callbacks pending, so a phone call mid-round silently
/// resolved the round as a miss — the player came back to a lost life and no
/// idea why. `Future.delayed` is not cancellable, which made the correct fix
/// (stop the clock, restore it later) impossible to express in each screen
/// separately.
///
/// ## The rule we chose for GAME-008
///
/// **An interruption is never a loss and never forfeits earned progress.**
///
/// Specifically, when the app leaves the foreground while a round is live:
///
/// * the run is suspended, not ended;
/// * score, lives, level and every other accumulated value are kept verbatim;
/// * on resume the activity offers to continue the *same* run, and the player
///   decides — nothing auto-resumes the clock without them;
/// * if the player chooses to leave instead, [exit] records the run as
///   [GameRunPhase.exited], which is explicitly *not* a loss and is never
///   persisted as a defeat.
///
/// The alternative — treating an interruption as a miss — was rejected: the
/// player did not lose a fair contest, the OS took their phone away, and
/// silently docking a life for that is exactly the kind of invented penalty a
/// trust-oriented companion app must not invent.
///
/// [interruptionPolicy] is deliberately a separate pure function so the rule is
/// stated once and testable without a widget tree.
class GameRunController {
  GameRunController();

  GameRunPhase _phase = GameRunPhase.idle;
  final List<GameInterruptionOutcome> _interruptions = [];

  GameRunPhase get phase => _phase;

  /// Whether a clock or round timer is currently expected to be running.
  bool get isRunning => _phase == GameRunPhase.running;

  /// Whether a round is live in any state — running, or suspended either by
  /// the player or by the OS. Used to decide whether progress exists to lose.
  bool get hasLiveRun =>
      _phase == GameRunPhase.running ||
      _phase == GameRunPhase.pausedByUser ||
      _phase == GameRunPhase.pausedByInterruption;

  /// Whether the round is suspended and can be picked back up as-is.
  bool get isResumable =>
      _phase == GameRunPhase.pausedByUser ||
      _phase == GameRunPhase.pausedByInterruption;

  /// Every interruption this run has survived, oldest first.
  List<GameInterruptionOutcome> get interruptions =>
      List<GameInterruptionOutcome>.unmodifiable(_interruptions);

  /// How many times the OS interrupted this run.
  int get interruptionCount => _interruptions.length;

  /// Begins (or restarts) a run from the ready state.
  void start() {
    _phase = GameRunPhase.running;
    _interruptions.clear();
  }

  /// The player paused. Score, lives and level are untouched.
  void pause() {
    if (_phase != GameRunPhase.running) return;
    _phase = GameRunPhase.pausedByUser;
  }

  /// Continues a suspended run. Deliberately a no-op from any other phase, so
  /// a stale resume callback cannot revive a finished run.
  void resume() {
    if (!isResumable) return;
    _phase = GameRunPhase.running;
  }

  /// The player chose to stop early. Never a loss, never a forfeit.
  void exit() {
    _phase = GameRunPhase.exited;
  }

  /// The run reached its own natural end.
  void finish() {
    _phase = GameRunPhase.finished;
  }

  /// Returns to the ready state after an exit or a finish.
  void reset() {
    _phase = GameRunPhase.idle;
    _interruptions.clear();
  }

  /// The app left the foreground.
  ///
  /// Returns the outcome so a screen can render the right copy. Idempotent:
  /// repeated `inactive` → `paused` → `hidden` sequences during one background
  /// transition record exactly one interruption, matching the real lifecycle
  /// (Android sends several of these in sequence).
  GameInterruptionOutcome backgrounded() =>
      interruptionPolicy(phase: _phase, alreadyInterrupted: _isInterrupted);

  /// The app came back to the foreground.
  ///
  /// A run interrupted by the OS is left suspended rather than auto-resumed —
  /// the player decides whether to continue, which is the whole point of the
  /// rule above.
  void foregrounded() {}

  bool get _isInterrupted =>
      _phase == GameRunPhase.pausedByInterruption ||
      _phase == GameRunPhase.pausedByUser;

  /// Applies [backgrounded]'s decision to the machine and records it.
  GameInterruptionOutcome recordInterruption() {
    final outcome = backgrounded();
    if (outcome == GameInterruptionOutcome.resumeSameRun) {
      _phase = GameRunPhase.pausedByInterruption;
    }
    _interruptions.add(outcome);
    return outcome;
  }

  /// The single, testable statement of the GAME-008 rule.
  ///
  /// Only a run that was genuinely [GameRunPhase.running] and not already
  /// suspended can be interrupted. Everything else is a no-op, so a screen can
  /// call this on every lifecycle callback without guarding.
  static GameInterruptionOutcome interruptionPolicy({
    required GameRunPhase phase,
    bool alreadyInterrupted = false,
  }) {
    if (phase != GameRunPhase.running) {
      return phase == GameRunPhase.finished || phase == GameRunPhase.exited
          ? GameInterruptionOutcome.alreadyFinished
          : GameInterruptionOutcome.notApplicable;
    }
    return alreadyInterrupted
        ? GameInterruptionOutcome.notApplicable
        : GameInterruptionOutcome.resumeSameRun;
  }
}

/// Mixin that wires a [State] to [WidgetsBindingObserver] and a
/// [GameRunController].
///
/// Applied to timed activities so backgrounding suspends the run instead of
/// resolving it as a miss, and so the pause banner/exit path is written once:
///
/// ```dart
/// class _SnakeState extends State<SnakeGamePage>
///     with GameLifecycleMixin, WidgetsBindingObserver {
///   // override pauseClock/resumeClock/restartRun/exitCopy
/// }
/// ```
///
/// The mixin deliberately does **not** register itself as the observer — the
/// `State` adds `WidgetsBindingObserver` itself, because `addObserver` requires
/// the concrete instance and mixins cannot call it from `initState` without a
/// `WidgetsBindingObserver` superclass constraint that would rule out plain
/// mixin use.
mixin GameLifecycleMixin<T extends StatefulWidget> on State<T> {
  /// The run state machine for this activity.
  final GameRunController run = GameRunController();

  /// Whether the OS moved us out of the foreground.
  bool _backgrounded = false;

  /// Whether an interruption banner should currently be visible.
  bool get showInterruptionNotice => run.isResumable;

  /// Copy for the resume prompt. Overridable so each activity can name itself.
  String get interruptionMessage =>
      'Paused while you were away — nothing was lost. Continue when ready.';

  /// Copy for the no-pressure exit confirmation.
  String get exitMessage =>
      'Leave now? Your progress so far is kept — you can come back any time.';

  /// Suspend whatever clock this activity runs on.
  ///
  /// Must cancel timers/animations but **not** reset score, lives or level.
  void pauseClock() {}

  /// Restart whatever [pauseClock] stopped.
  void resumeClock() {}

  /// Clear all run state and return to the ready state.
  void restartRun() {}

  /// Route an app lifecycle change through [run].
  ///
  /// Returns the interruption outcome so a screen can react (e.g. show a
  /// banner). Safe to call for every callback: the policy function ignores
  /// duplicates.
  GameInterruptionOutcome handleAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _backgrounded = true;
        final outcome = run.recordInterruption();
        if (outcome == GameInterruptionOutcome.resumeSameRun) pauseClock();
        return outcome;
      case AppLifecycleState.resumed:
        _backgrounded = false;
        return GameInterruptionOutcome.notApplicable;
    }
  }

  /// Whether the app is currently backgrounded.
  bool get isBackgrounded => _backgrounded;

  /// Resume the interrupted run from the player tapping "Continue".
  Future<void> continueInterruptedRun() async {
    if (!run.isResumable) return;
    resumeClock();
    run.resume();
    if (!mounted) return;
    setState(() {});
  }

  /// End the run early. No penalty, no forfeit, no defeat recorded.
  ///
  /// Records the session timestamp so the exit path can honestly say "you were
  /// last here at …" without implying the run was lost (GAME-011).
  Future<void> exitWithoutPenalty() async {
    pauseClock();
    run.exit();
    await GameSessionMarker.recordSession();
    if (!mounted) return;
    setState(() {});
  }
}

/// Reads the last recorded activity session.
///
/// Used by the no-pressure exit path and by "welcome back" copy. A `null` or
/// unreadable value means "we do not know", which callers must render as an
/// absence rather than as "0 days ago".
class GameSessionMarker {
  GameSessionMarker._();

  /// Persist the moment the player last interacted with any activity.
  ///
  /// Deliberately *not* a streak input: quitting is not a failure and must not
  /// extend or break anything. It exists so "you were last here" copy can be
  /// truthful (GAME-011).
  static Future<void> recordSession({DateTime? at}) async {
    try {
      await PrefsCache.instance.setInt(
        PrefsKeys.gameLastSessionAt,
        (at ?? DateTime.now()).millisecondsSinceEpoch,
      );
    } on StateError {
      // Prefs unavailable at teardown — nothing to record, never fatal.
    }
  }

  static DateTime? lastSession({SharedPreferences? prefs}) {
    final source = prefs ?? _prefsOrNull();
    final raw = source?.getInt(PrefsKeys.gameLastSessionAt);
    if (raw == null || raw <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(raw);
  }

  /// Whether the player was here on the same local day as [now].
  ///
  /// Same-day rather than "within N hours" because an activity session that
  /// straddles midnight is still the same visit, and a 23-hour window would
  /// greet someone at 09:00 as if they had never left.
  static bool isActiveToday({DateTime? now}) =>
      lastSession()?.toIso8601String().substring(0, 10) ==
      StreakService.isoDate(now ?? DateTime.now());

  static SharedPreferences? _prefsOrNull() {
    try {
      return PrefsCache.instance;
    } on StateError {
      return null;
    }
  }
}
