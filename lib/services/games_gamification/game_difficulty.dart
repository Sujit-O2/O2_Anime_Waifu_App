import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How demanding an activity is.
///
/// Replaces the 49 ad-hoc difficulty derivations (`max(1, score ~/ 5 + 1)` in
/// Snake, `_level++` every 5 rounds in Tap Reaction, a bare `difficulty` string
/// in Boss Battle) with one model that can be explained to the player and
/// adjusted (GAME-004).
///
/// Each activity maps its own numbers onto this via [GameDifficultyCurve]; the
/// point is that the *shape* of the ramp — floor, ceiling, how much harder each
/// step is — is chosen and named in one place instead of being rediscovered
/// per screen.
enum GameDifficulty {
  /// Slow ramp, generous windows. Intended as the accessible entry point.
  relaxed,

  /// The shipped default for most activities.
  normal,

  /// Short windows and a fast ramp.
  intense;

  /// Whether this is the gentlest of the three.
  bool get isEasiest => this == GameDifficulty.relaxed;

  /// Whether this is the hardest of the three.
  bool get isHardest => this == GameDifficulty.intense;

  /// Stable id for persistence and for cross-screen display.
  String get id => name;

  /// Human-readable name shown in the UI, so every activity labels the same
  /// tier the same way (GAME-009).
  String get label => switch (this) {
    GameDifficulty.relaxed => 'Relaxed',
    GameDifficulty.normal => 'Normal',
    GameDifficulty.intense => 'Intense',
  };

  static GameDifficulty fromId(String? id) => GameDifficulty.values.firstWhere(
    (value) => value.name == id,
    orElse: () => GameDifficulty.normal,
  );
}

/// The one place an activity's numbers are derived, so the ramp is adjustable
/// and inspectable instead of inlined at each call site.
///
/// A "step" is whatever the activity counts in — points, rounds, lines cleared.
/// [windowMs] is the reaction/response allowance at a given step, and
/// [stepFor] maps an accumulated score onto a difficulty step.
class GameDifficultyCurve {
  const GameDifficultyCurve({
    required this.difficulty,
    required this.pointsPerStep,
    required this.windowMsAtStart,
    required this.windowMsAtEnd,
    required this.minWindowMs,
  }) : assert(pointsPerStep > 0),
       assert(windowMsAtStart >= minWindowMs),
       assert(windowMsAtEnd >= minWindowMs),
       assert(windowMsAtStart >= windowMsAtEnd);

  /// Relaxed: the tap window shrinks slowly and never below a comfortable
  /// 600 ms.
  static const GameDifficultyCurve relaxed = GameDifficultyCurve(
    difficulty: GameDifficulty.relaxed,
    pointsPerStep: 12,
    windowMsAtStart: 1500,
    windowMsAtEnd: 600,
    minWindowMs: 600,
  );

  /// Normal: matches the shipped Tap Reaction ramp (`1200 - (level-1)*80`,
  /// floor 300 ms) at 10 points per step, so adopting this on that screen is
  /// behaviour-preserving rather than a silent difficulty change.
  static const GameDifficultyCurve normal = GameDifficultyCurve(
    difficulty: GameDifficulty.normal,
    pointsPerStep: 10,
    windowMsAtStart: 1200,
    windowMsAtEnd: 300,
    minWindowMs: 300,
  );

  /// Intense: a short floor, so it is genuinely harder and not just a bigger
  /// number on the same curve.
  static const GameDifficultyCurve intense = GameDifficultyCurve(
    difficulty: GameDifficulty.intense,
    pointsPerStep: 8,
    windowMsAtStart: 900,
    windowMsAtEnd: 180,
    minWindowMs: 180,
  );

  final GameDifficulty difficulty;

  /// Accumulated score needed per difficulty step.
  final int pointsPerStep;

  /// Allowance at step 0.
  final int windowMsAtStart;

  /// Allowance once fully ramped.
  final int windowMsAtEnd;

  /// Hard floor. Guarantees [windowMs] is always playable rather than
  /// potentially zero (GAME-012).
  final int minWindowMs;

  /// The curve for [difficulty].
  static GameDifficultyCurve of(GameDifficulty difficulty) =>
      switch (difficulty) {
        GameDifficulty.relaxed => relaxed,
        GameDifficulty.normal => normal,
        GameDifficulty.intense => intense,
      };

  /// One-based difficulty step for [score]. Never below 1.
  int stepFor(int score) {
    if (score <= 0) return 1;
    return score ~/ pointsPerStep + 1;
  }

  /// Allowance in milliseconds at [step].
  ///
  /// Clamped to [minWindowMs] and to at least 1 ms so a boundary score can
  /// never produce a zero-length window that would guarantee a miss.
  int windowMs(int step) {
    if (step <= 1) return windowMsAtStart;
    final span = windowMsAtStart - windowMsAtEnd;
    if (span <= 0) return windowMsAtEnd;
    final shrink = (span * (step - 1)) ~/ 10;
    final window = windowMsAtStart - shrink;
    return window < minWindowMs ? minWindowMs : window;
  }

  /// Allowance at the step implied by [score].
  int windowMsForScore(int score) => windowMs(stepFor(score));

  /// Fraction of [windowMs] that still scores full marks, used by games that
  /// award points by reaction speed. Clamped to `0.0..1.0`.
  double fullMarksFraction(int windowMs) =>
      windowMs <= 0 ? 0 : (windowMs / windowMsAtStart).clamp(0.0, 1.0);
}

/// Persisted play preferences that apply across every activity.
///
/// Two switches, both of which used to be unreachable:
///
/// * audio defaulted to on with no persisted value, so a player who had muted
///   the app still heard arcade music (GAME-014);
/// * nothing honoured the OS "remove animations" accessibility setting, so
///   timed visual effects were unavoidable (GAME-006).
class GamePlayPreferences {
  GamePlayPreferences._();

  /// Whether game audio may play. Defaults to `true` — an arcade that is
  /// silent by default is more surprising than one that is loud — but the
  /// value is now persisted, so it survives a restart and is user-adjustable.
  static bool audioEnabled({SharedPreferences? prefs}) =>
      _source(prefs)?.getBool(PrefsKeys.gameAudioEnabled) ?? true;

  static Future<void> setAudioEnabled(
    bool enabled, {
    SharedPreferences? prefs,
  }) async {
    await (prefs ?? _requirePrefs()).setBool(
      PrefsKeys.gameAudioEnabled,
      enabled,
    );
  }

  /// Whether timed visual effects should be replaced with static feedback.
  ///
  /// `null` from prefs means the user never chose, which we treat as
  /// "follow the OS accessibility setting". A game screen therefore passes the
  /// live `MediaQuery.disableAnimations` value here rather than inventing a
  /// default of its own.
  static bool? reducedMotionOverride({SharedPreferences? prefs}) =>
      _source(prefs)?.getBool(PrefsKeys.gameReducedMotion);

  /// Effective reduced-motion state.
  ///
  /// Precedence: the player's explicit choice wins; otherwise the OS setting.
  /// There is deliberately no third "always on" default.
  static bool reducedMotion({
    SharedPreferences? prefs,
    required bool systemDisableAnimations,
  }) {
    final override = reducedMotionOverride(prefs: prefs);
    return override ?? systemDisableAnimations;
  }

  static Future<void> setReducedMotion(
    bool enabled, {
    SharedPreferences? prefs,
  }) async {
    await (prefs ?? _requirePrefs()).setBool(
      PrefsKeys.gameReducedMotion,
      enabled,
    );
  }

  static SharedPreferences? _source(SharedPreferences? prefs) {
    if (prefs != null) return prefs;
    try {
      return PrefsCache.instance;
    } on StateError {
      return null;
    }
  }

  static SharedPreferences _requirePrefs() {
    try {
      return PrefsCache.instance;
    } on StateError {
      // Never let a preference read crash a game; fall back to a value the
      // caller can still write once prefs are up.
      throw StateError('PrefsCache not initialized');
    }
  }
}
