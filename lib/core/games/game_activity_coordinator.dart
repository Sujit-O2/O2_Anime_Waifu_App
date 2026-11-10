import 'package:flutter/foundation.dart';
import 'package:anime_waifu/services/games_gamification/game_difficulty.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Activity execution state (GAME-001).
enum GameLifecycleState {
  notStarted,
  playing,
  paused,
  completed,
  exited,
}

/// Serialized state snapshot for uninterrupted gameplay across app backgrounding (GAME-003).
class GameActivitySnapshot {
  final String gameId;
  final String runId;
  final int currentScore;
  final int currentLevel;
  final int elapsedSeconds;
  final Map<String, dynamic> customData;
  final DateTime savedAt;

  const GameActivitySnapshot({
    required this.gameId,
    required this.runId,
    required this.currentScore,
    required this.currentLevel,
    required this.elapsedSeconds,
    required this.customData,
    required this.savedAt,
  });

  Map<String, dynamic> toJson() => {
        'gameId': gameId,
        'runId': runId,
        'currentScore': currentScore,
        'currentLevel': currentLevel,
        'elapsedSeconds': elapsedSeconds,
        'customData': customData,
        'savedAt': savedAt.toIso8601String(),
      };

  factory GameActivitySnapshot.fromJson(Map<String, dynamic> json) =>
      GameActivitySnapshot(
        gameId: json['gameId'] as String,
        runId: json['runId'] as String,
        currentScore: json['currentScore'] as int? ?? 0,
        currentLevel: json['currentLevel'] as int? ?? 1,
        elapsedSeconds: json['elapsedSeconds'] as int? ?? 0,
        customData: Map<String, dynamic>.from(json['customData'] as Map? ?? {}),
        savedAt: DateTime.parse(json['savedAt'] as String),
      );
}

/// Pre-play and in-game replay instructions (GAME-005).
class GameInstructionSet {
  final String gameId;
  final String title;
  final String objective;
  final List<String> rules;
  final List<String> controls;
  final String quickTip;

  const GameInstructionSet({
    required this.gameId,
    required this.title,
    required this.objective,
    required this.rules,
    required this.controls,
    required this.quickTip,
  });
}

/// Accessibility profile for activities (GAME-006, GAME-007).
class GameAccessibilityProfile {
  final bool reducedMotion;
  final bool showVisualTimerAlternative;
  final double textScaleFactor;
  final double minTouchTargetSize; // Defaults to 48.0 dp

  const GameAccessibilityProfile({
    this.reducedMotion = false,
    this.showVisualTimerAlternative = false,
    this.textScaleFactor = 1.0,
    this.minTouchTargetSize = 48.0,
  });

  /// Evaluates whether high-speed animations should be suppressed in favor of gentle fades.
  bool shouldSimplifyAnimation() => reducedMotion;

  /// Semantic announcement for screen readers.
  String generateAccessibilityAnnouncement({
    required String activityName,
    required int score,
    required int level,
    int? timeRemainingSeconds,
  }) {
    final timerText = timeRemainingSeconds != null ? ', Time left: $timeRemainingSeconds seconds' : '';
    return '$activityName: Level $level, Score $score$timerText';
  }
}

/// Central coordinator for mini-games and interactive activities (GAME-001 through GAME-007).
class GameActivityCoordinator {
  static final GameActivityCoordinator instance = GameActivityCoordinator();

  GameLifecycleState _state = GameLifecycleState.notStarted;
  String? _activeGameId;
  String? _currentRunId;
  int _score = 0;
  int _level = 1;
  int _elapsedSeconds = 0;

  final Map<String, GameActivitySnapshot> _savedSnapshots = {};
  final Set<String> _claimedRewardRunIds = {};
  final Map<String, GameInstructionSet> _instructionRegistry = {};

  GameDifficulty _currentDifficulty = GameDifficulty.normal;
  GameAccessibilityProfile _accessibilityProfile = const GameAccessibilityProfile();

  GameLifecycleState get state => _state;
  String? get activeGameId => _activeGameId;
  String? get currentRunId => _currentRunId;
  int get score => _score;
  int get level => _level;
  GameDifficulty get currentDifficulty => _currentDifficulty;
  GameAccessibilityProfile get accessibilityProfile => _accessibilityProfile;

  // ── GAME-001: Activity Lifecycle (Start, Pause, Resume, Restart, Exit) ──

  /// Starts a new activity session.
  String startGame(String gameId, {GameDifficulty difficulty = GameDifficulty.normal}) {
    _activeGameId = gameId;
    _currentDifficulty = difficulty;
    final runId = '${gameId}_${DateTime.now().microsecondsSinceEpoch}';
    _currentRunId = runId;
    _score = 0;
    _level = 1;
    _elapsedSeconds = 0;
    _state = GameLifecycleState.playing;
    AppLogger.info('GameCoordinator', 'Started game $gameId (Run: $runId, Difficulty: ${difficulty.label})');
    return runId;
  }

  /// Pauses the running activity.
  void pauseGame() {
    if (_state == GameLifecycleState.playing) {
      _state = GameLifecycleState.paused;
      AppLogger.info('GameCoordinator', 'Paused game $_activeGameId');
    }
  }

  /// Resumes a paused activity.
  void resumeGame() {
    if (_state == GameLifecycleState.paused) {
      _state = GameLifecycleState.playing;
      AppLogger.info('GameCoordinator', 'Resumed game $_activeGameId');
    }
  }

  /// Restarts the activity from beginning with a fresh run id.
  String restartGame() {
    final activeGame = _activeGameId;
    if (activeGame != null) {
      return startGame(activeGame, difficulty: _currentDifficulty);
    }
    return '';
  }

  /// Exits the activity, with optional snapshot preservation.
  void exitGame({bool saveCheckpoint = true}) {
    if (_activeGameId != null && saveCheckpoint && _state != GameLifecycleState.completed) {
      preserveCurrentState();
    }
    _state = GameLifecycleState.exited;
    AppLogger.info('GameCoordinator', 'Exited game $_activeGameId');
  }

  // ── GAME-002: Anti-Duplicate Reward Protection ──

  /// Awards reward points idempotently. If [runId] was already claimed, returns false.
  bool claimActivityReward({required String runId, required int points}) {
    if (_claimedRewardRunIds.contains(runId)) {
      AppLogger.warn('GameCoordinator', 'Duplicate reward claim rejected for run $runId');
      return false; // Prevent double claim on retry or double tap
    }

    _claimedRewardRunIds.add(runId);
    AppLogger.info('GameCoordinator', 'Granted reward $points points for run $runId');
    return true;
  }

  // ── GAME-003: State Preservation across Background / Interruption ──

  /// Creates and saves a state snapshot before backgrounding or app switch.
  void preserveCurrentState([Map<String, dynamic>? extraState]) {
    final activeGame = _activeGameId;
    final runId = _currentRunId;
    if (activeGame == null || runId == null) return;

    final snapshot = GameActivitySnapshot(
      gameId: activeGame,
      runId: runId,
      currentScore: _score,
      currentLevel: _level,
      elapsedSeconds: _elapsedSeconds,
      customData: extraState ?? {},
      savedAt: DateTime.now(),
    );

    _savedSnapshots[activeGame] = snapshot;
    AppLogger.info('GameCoordinator', 'Preserved snapshot for game $activeGame (Score: $_score)');
  }

  /// Restores saved state after interruption.
  GameActivitySnapshot? restoreSavedState(String gameId) {
    final snapshot = _savedSnapshots[gameId];
    if (snapshot != null) {
      _activeGameId = snapshot.gameId;
      _currentRunId = snapshot.runId;
      _score = snapshot.currentScore;
      _level = snapshot.currentLevel;
      _elapsedSeconds = snapshot.elapsedSeconds;
      _state = GameLifecycleState.paused;
      AppLogger.info('GameCoordinator', 'Restored snapshot for game $gameId');
      return snapshot;
    }
    return null;
  }

  void clearSavedState(String gameId) {
    _savedSnapshots.remove(gameId);
  }

  // ── GAME-004: Difficulty Progression ──

  void setDifficulty(GameDifficulty difficulty) {
    _currentDifficulty = difficulty;
    AppLogger.info('GameCoordinator', 'Set difficulty to ${difficulty.label}');
  }

  /// Evaluates and suggests adaptive difficulty shift based on recent streak.
  GameDifficulty? evaluateAdaptiveDifficulty({
    required int consecutiveWins,
    required int consecutiveLosses,
  }) {
    if (consecutiveWins >= 3 && _currentDifficulty != GameDifficulty.intense) {
      return _currentDifficulty == GameDifficulty.relaxed
          ? GameDifficulty.normal
          : GameDifficulty.intense;
    }
    if (consecutiveLosses >= 3 && _currentDifficulty != GameDifficulty.relaxed) {
      return _currentDifficulty == GameDifficulty.intense
          ? GameDifficulty.normal
          : GameDifficulty.relaxed;
    }
    return null;
  }

  // ── GAME-005: Pre-play & In-Game Instructions ──

  void registerInstructions(GameInstructionSet instructionSet) {
    _instructionRegistry[instructionSet.gameId] = instructionSet;
  }

  GameInstructionSet? getInstructions(String gameId) {
    return _instructionRegistry[gameId];
  }

  // ── GAME-006 & GAME-007: Accessibility & Touch Alternatives ──

  void updateAccessibilityProfile(GameAccessibilityProfile profile) {
    _accessibilityProfile = profile;
    AppLogger.info(
      'GameCoordinator',
      'Updated accessibility: reducedMotion=${profile.reducedMotion}, minTouchTarget=${profile.minTouchTargetSize}',
    );
  }

  @visibleForTesting
  void updateProgress({int? score, int? level, int? elapsedSeconds}) {
    if (score != null) _score = score;
    if (level != null) _level = level;
    if (elapsedSeconds != null) _elapsedSeconds = elapsedSeconds;
  }

  @visibleForTesting
  void reset() {
    _state = GameLifecycleState.notStarted;
    _activeGameId = null;
    _currentRunId = null;
    _score = 0;
    _level = 1;
    _elapsedSeconds = 0;
    _savedSnapshots.clear();
    _claimedRewardRunIds.clear();
    _instructionRegistry.clear();
    _currentDifficulty = GameDifficulty.normal;
    _accessibilityProfile = const GameAccessibilityProfile();
  }
}
