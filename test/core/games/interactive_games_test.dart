import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/games/game_activity_coordinator.dart';
import 'package:anime_waifu/services/games_gamification/game_difficulty.dart';

void main() {
  setUp(() {
    GameActivityCoordinator.instance.reset();
  });

  group('Interactive Activities and Mini-Games (GAME-001 through GAME-007)', () {
    test('GAME-001: Pause, resume, restart, and exit lifecycle transitions', () {
      final coordinator = GameActivityCoordinator.instance;

      expect(coordinator.state, GameLifecycleState.notStarted);

      // Start game
      final runId = coordinator.startGame('trivia_waifu');
      expect(coordinator.state, GameLifecycleState.playing);
      expect(coordinator.activeGameId, 'trivia_waifu');
      expect(runId, isNotEmpty);

      // Pause
      coordinator.pauseGame();
      expect(coordinator.state, GameLifecycleState.paused);

      // Resume
      coordinator.resumeGame();
      expect(coordinator.state, GameLifecycleState.playing);

      // Restart
      final newRunId = coordinator.restartGame();
      expect(coordinator.state, GameLifecycleState.playing);
      expect(newRunId, isNot(equals(runId)));

      // Exit
      coordinator.exitGame();
      expect(coordinator.state, GameLifecycleState.exited);
    });

    test('GAME-002: Rejects duplicate reward grants across retries or rapid taps', () {
      final coordinator = GameActivityCoordinator.instance;
      final runId = coordinator.startGame('snake_game');

      // First claim should succeed
      final firstClaim = coordinator.claimActivityReward(runId: runId, points: 50);
      expect(firstClaim, isTrue);

      // Retry or double tap on same runId must be rejected
      final retryClaim = coordinator.claimActivityReward(runId: runId, points: 50);
      expect(retryClaim, isFalse);
    });

    test('GAME-003: Preserves and restores game state when backgrounded or interrupted', () {
      final coordinator = GameActivityCoordinator.instance;
      coordinator.startGame('block_blast');
      coordinator.updateProgress(score: 420, level: 3, elapsedSeconds: 95);

      // App backgrounded: snapshot saved
      coordinator.preserveCurrentState({'grid': [1, 0, 1]});

      // Reset runtime coordinator to simulate process recreation/interruption
      coordinator.exitGame(saveCheckpoint: false);

      // Restore
      final snapshot = coordinator.restoreSavedState('block_blast');
      expect(snapshot, isNotNull);
      expect(snapshot!.currentScore, 420);
      expect(snapshot.currentLevel, 3);
      expect(snapshot.elapsedSeconds, 95);
      expect(snapshot.customData['grid'], [1, 0, 1]);
      expect(coordinator.state, GameLifecycleState.paused);
    });

    test('GAME-004: Understandable and adjustable difficulty progression with adaptive hints', () {
      final coordinator = GameActivityCoordinator.instance;
      coordinator.startGame('anime_quiz', difficulty: GameDifficulty.relaxed);
      expect(coordinator.currentDifficulty, GameDifficulty.relaxed);

      coordinator.setDifficulty(GameDifficulty.normal);
      expect(coordinator.currentDifficulty, GameDifficulty.normal);

      // Player won 3 games in a row -> adaptive suggestion to step up to intense
      final stepUp = coordinator.evaluateAdaptiveDifficulty(
        consecutiveWins: 3,
        consecutiveLosses: 0,
      );
      expect(stepUp, GameDifficulty.intense);

      // Player lost 3 games in a row -> adaptive suggestion to step down to relaxed
      final stepDown = coordinator.evaluateAdaptiveDifficulty(
        consecutiveWins: 0,
        consecutiveLosses: 3,
      );
      expect(stepDown, GameDifficulty.relaxed);
    });

    test('GAME-005: Makes instructions available before play and accessible during replay', () {
      final coordinator = GameActivityCoordinator.instance;
      const instruction = GameInstructionSet(
        gameId: 'memory_match',
        title: 'Memory Match',
        objective: 'Match pairs of waifu cards within the allowed moves',
        rules: ['Tap to flip card', 'Matches remain open', 'Mismatches flip back after 1s'],
        controls: ['Single tap on any face-down card'],
        quickTip: 'Remember corner cards early to plan matches',
      );

      coordinator.registerInstructions(instruction);

      final retrieved = coordinator.getInstructions('memory_match');
      expect(retrieved, isNotNull);
      expect(retrieved!.title, 'Memory Match');
      expect(retrieved.rules.length, 3);
      expect(retrieved.quickTip, contains('corner cards'));
    });

    test('GAME-006: Reduced motion toggle and visual alternatives to timed effects', () {
      final coordinator = GameActivityCoordinator.instance;
      const accessibleProfile = GameAccessibilityProfile(
        reducedMotion: true,
        showVisualTimerAlternative: true,
      );

      coordinator.updateAccessibilityProfile(accessibleProfile);

      expect(coordinator.accessibilityProfile.reducedMotion, isTrue);
      expect(coordinator.accessibilityProfile.shouldSimplifyAnimation(), isTrue);
      expect(coordinator.accessibilityProfile.showVisualTimerAlternative, isTrue);
    });

    test('GAME-007: Usability with large text scaling, minimum touch targets, and screen reader announcements', () {
      final coordinator = GameActivityCoordinator.instance;
      const profile = GameAccessibilityProfile(
        textScaleFactor: 1.5,
        minTouchTargetSize: 48.0,
      );

      coordinator.updateAccessibilityProfile(profile);
      expect(coordinator.accessibilityProfile.minTouchTargetSize, greaterThanOrEqualTo(48.0));

      final announcement = coordinator.accessibilityProfile.generateAccessibilityAnnouncement(
        activityName: 'Rhythm Tap',
        score: 1500,
        level: 2,
        timeRemainingSeconds: 45,
      );

      expect(announcement, 'Rhythm Tap: Level 2, Score 1500, Time left: 45 seconds');
    });
  });
}
