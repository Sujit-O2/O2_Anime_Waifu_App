import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/routines/routine_lifecycle_coordinator.dart';
import 'package:anime_waifu/core/routines/routine_schedule_tz_coordinator.dart';
import 'package:anime_waifu/core/routines/goal_progress_calculator.dart';
import 'package:anime_waifu/services/user_profile/routine_store.dart';

void main() {
  setUp(() {
    RoutineLifecycleCoordinator.instance.reset();
    RoutineScheduleTzCoordinator.instance.reset();
    RoutineSuggestionCooldownManager.instance.reset();
  });

  group('Routines, Goals, and Planning (ROUTINE-001 through ROUTINE-015)', () {
    test('ROUTINE-001: Pause, resume, and end routine while preserving history logs', () {
      final coordinator = RoutineLifecycleCoordinator.instance;
      coordinator.pauseRoutine('routine_run', '2026-10-18');
      expect(coordinator.getRoutineState('routine_run'), RoutineLifecycleState.paused);
      expect(coordinator.historyCount, 1);

      coordinator.resumeRoutine('routine_run');
      expect(coordinator.getRoutineState('routine_run'), RoutineLifecycleState.active);

      coordinator.endRoutine('routine_run', '2026-10-18');
      expect(coordinator.getRoutineState('routine_run'), RoutineLifecycleState.ended);
      expect(coordinator.historyCount, 2);
    });

    test('ROUTINE-002: Clock calculations preserve local wall-clock hour across time triggers', () {
      final tzCoordinator = RoutineScheduleTzCoordinator.instance;
      const spec = RoutineTimeSpec(hour: 8, minute: 30);
      final morning = DateTime(2026, 10, 18, 7, 0);

      final nextTrigger = tzCoordinator.computeNextLocalTrigger(
        spec: spec,
        currentLocalTime: morning,
      );
      expect(nextTrigger.day, 18);
      expect(nextTrigger.hour, 8);
      expect(nextTrigger.minute, 30);

      // If already past 08:30, triggers next day at 08:30
      final afternoon = DateTime(2026, 10, 18, 14, 0);
      final nextDayTrigger = tzCoordinator.computeNextLocalTrigger(
        spec: spec,
        currentLocalTime: afternoon,
      );
      expect(nextDayTrigger.day, 19);
      expect(nextDayTrigger.hour, 8);
      expect(nextDayTrigger.minute, 30);
    });

    test('ROUTINE-003: Cancels existing alarm to prevent duplicate notifications upon schedule update', () {
      final tzCoordinator = RoutineScheduleTzCoordinator.instance;
      int? canceledId;

      tzCoordinator.scheduleReminder(
        routineId: 'stretch_daily',
        spec: const RoutineTimeSpec(hour: 9, minute: 0),
        currentLocalTime: DateTime(2026, 10, 18, 8, 0),
        onCancelExisting: null,
      );
      expect(tzCoordinator.activeAlarmCount, 1);

      // Reschedule stretch_daily to 10:00
      tzCoordinator.scheduleReminder(
        routineId: 'stretch_daily',
        spec: const RoutineTimeSpec(hour: 10, minute: 0),
        currentLocalTime: DateTime(2026, 10, 18, 8, 0),
        onCancelExisting: (id) => canceledId = id,
      );

      expect(canceledId, isNotNull);
      expect(tzCoordinator.activeAlarmCount, 1);
    });

    test('ROUTINE-004: Reversible routine completion restores previous state upon mistake tap', () {
      final coordinator = RoutineLifecycleCoordinator.instance;
      coordinator.completeRoutine('read_book', '2026-10-18');
      expect(coordinator.isCompletedToday('read_book'), isTrue);

      final undone = coordinator.undoCompletion('read_book', '2026-10-18');
      expect(undone, isTrue);
      expect(coordinator.isCompletedToday('read_book'), isFalse);
    });

    test('ROUTINE-005: Distinguishes planned, skipped, overdue, and completed states', () {
      const routine = Routine(
        id: 'workout',
        title: 'Workout',
        schedule: RoutineSchedule.at(7, 0),
      );

      final nowAfternoon = DateTime(2026, 10, 18, 15, 0);

      // 1. Completed
      final statusCompleted = RoutineStatusResolver.resolve(
        routine: routine,
        completed: true,
        skipped: false,
        now: nowAfternoon,
      );
      expect(statusCompleted, RoutineStatus.completed);

      // 2. Skipped
      final statusSkipped = RoutineStatusResolver.resolve(
        routine: routine,
        completed: false,
        skipped: true,
        now: nowAfternoon,
      );
      expect(statusSkipped, RoutineStatus.skipped);

      // 3. Overdue (past 7:00, neither completed nor skipped)
      final statusOverdue = RoutineStatusResolver.resolve(
        routine: routine,
        completed: false,
        skipped: false,
        now: nowAfternoon,
      );
      expect(statusOverdue, RoutineStatus.overdue);

      // 4. Planned (before 7:00)
      final statusPlanned = RoutineStatusResolver.resolve(
        routine: routine,
        completed: false,
        skipped: false,
        now: DateTime(2026, 10, 18, 6, 0),
      );
      expect(statusPlanned, RoutineStatus.planned);
    });

    test('ROUTINE-006: All-day routines have no fixed time and never become overdue', () {
      const allDayRoutine = Routine(
        id: 'drink_water',
        title: 'Drink 2L Water',
        schedule: RoutineSchedule.allDay(),
      );

      final lateNight = DateTime(2026, 10, 18, 23, 50);
      final status = RoutineStatusResolver.resolve(
        routine: allDayRoutine,
        completed: false,
        skipped: false,
        now: lateNight,
      );

      // Crucial: All-day routine must remain planned, not marked overdue
      expect(status, RoutineStatus.planned);
      expect(allDayRoutine.schedule.hasFixedTime, isFalse);
    });

    test('ROUTINE-007: Preserves completion mutations when offline and syncs queue upon reconnect', () {
      final coordinator = RoutineLifecycleCoordinator.instance;
      coordinator.completeRoutine('journaling', '2026-10-18', isOffline: true);

      expect(coordinator.offlineQueueLength, 1);
      expect(coordinator.isCompletedToday('journaling'), isTrue);

      final synced = coordinator.drainOfflineQueue();
      expect(synced.length, 1);
      expect(coordinator.offlineQueueLength, 0);
    });

    test('ROUTINE-008: Explains data points used to personalize suggestions', () {
      final explainer = RoutineSuggestionExplainer.instance;
      final rationale = explainer.explain(
        routineId: 'meditation',
        title: 'Morning Mindfulness',
        recentCompletions: 5,
        matchingInterests: ['mindfulness', 'calm'],
        preferredTimeOfDay: 'morning',
      );

      expect(rationale.contributingFactors.length, 3);
      expect(rationale.explanation, contains('morning routines'));
      expect(rationale.contributingFactors.first, contains('5 times'));
    });

    test('ROUTINE-009: Allows toggling notifications without deleting the routine', () {
      const routine = Routine(
        id: 'night_routine',
        title: 'Night Sleep Prep',
        notificationsEnabled: true,
      );

      final mutedRoutine = routine.copyWith(notificationsEnabled: false);
      expect(mutedRoutine.id, routine.id);
      expect(mutedRoutine.notificationsEnabled, isFalse);
    });

    test('ROUTINE-010: Guards against overlapping schedules and conflicting alarm times', () {
      final tzCoordinator = RoutineScheduleTzCoordinator.instance;
      final existing = [
        const RoutineTimeSpec(hour: 8, minute: 0),
        const RoutineTimeSpec(hour: 12, minute: 0),
      ];

      // Schedule at 8:05 conflicts with 8:00 inside 10m buffer
      final conflict = tzCoordinator.checkScheduleOverlap(
        newSchedule: const RoutineTimeSpec(hour: 8, minute: 5),
        existingSchedules: existing,
        bufferMinutes: 10,
      );
      expect(conflict, isTrue);

      // Schedule at 8:30 does not conflict
      final safe = tzCoordinator.checkScheduleOverlap(
        newSchedule: const RoutineTimeSpec(hour: 8, minute: 30),
        existingSchedules: existing,
        bufferMinutes: 10,
      );
      expect(safe, isFalse);
    });

    test('ROUTINE-011: GoalProgressCalculator provides transparent, uniform calculation across screens', () {
      final calc = GoalProgressCalculator.instance;
      final summary = calc.calculate(
        completedCount: 3,
        totalCount: 4,
        streakDays: 5,
      );

      expect(summary.completedCount, 3);
      expect(summary.totalCount, 4);
      expect(summary.ratio, 0.75);
      expect(summary.percentage, 75);
      expect(summary.formulaDescription, contains('3 / 4 routines (75%) • 5 day streak'));
      expect(summary.isAllCompleted, isFalse);

      final completeSummary = calc.calculate(completedCount: 4, totalCount: 4);
      expect(completeSummary.isAllCompleted, isTrue);
    });

    test('ROUTINE-012: Data migrator upgrades legacy data schemas cleanly to v2', () {
      final legacy = {
        'routines': ['meditate', 'read'],
      };

      final migrated = RoutineDataMigrator.migrate(
        legacyData: legacy,
        fromVersion: 0,
      );

      expect(migrated['version'], 2);
      expect(migrated['routines'], isA<List<dynamic>>());
      final routinesList = migrated['routines'] as List<dynamic>;
      expect((routinesList.first as Map<String, dynamic>)['notificationsEnabled'], isTrue);
      expect(migrated.containsKey('history'), isTrue);
    });

    test('ROUTINE-013: Dismissed suggestions respect 7-day cooldown and do not return immediately', () {
      final cooldownMgr = RoutineSuggestionCooldownManager.instance;
      final monday = DateTime(2026, 10, 18);

      cooldownMgr.dismissSuggestion('drink_smoothie', now: monday);

      // Same day -> suppressed
      expect(cooldownMgr.isSuppressed('drink_smoothie', now: monday), isTrue);

      // 3 days later -> still suppressed
      final wednesday = monday.add(const Duration(days: 3));
      expect(cooldownMgr.isSuppressed('drink_smoothie', now: wednesday), isTrue);

      // 8 days later -> cooldown elapsed
      final nextTuesday = monday.add(const Duration(days: 8));
      expect(cooldownMgr.isSuppressed('drink_smoothie', now: nextTuesday), isFalse);
    });

    test('ROUTINE-014: Device reboot alarm restoration and account change data isolation', () {
      final resilience = RoutineDeviceResilienceCoordinator.instance;
      final routines = [
        const Routine(id: 'r1', title: 'R1', schedule: RoutineSchedule.at(8, 0)),
        const Routine(id: 'r2', title: 'R2', schedule: RoutineSchedule.allDay()), // All day - no alarm
        const Routine(id: 'r3', title: 'R3', schedule: RoutineSchedule.at(18, 0), notificationsEnabled: false), // Muted
      ];

      final restoredIds = <String>[];
      final restoredCount = resilience.restoreAlarmsAfterReboot(
        routines: routines,
        scheduleCallback: (r) => restoredIds.add(r.id),
      );

      expect(restoredCount, 1);
      expect(restoredIds, ['r1']);

      // Account change isolation
      bool cleared = false;
      resilience.handleAccountChange(
        oldUserId: 'user_alice',
        newUserId: 'user_bob',
        onClearLocalState: () => cleared = true,
      );
      expect(cleared, isTrue);
    });

    test('ROUTINE-015: Routine history can be exported and deleted independently from chat history', () {
      final coordinator = RoutineLifecycleCoordinator.instance;
      coordinator.completeRoutine('workout', '2026-10-18');
      coordinator.pauseRoutine('running', '2026-10-18');

      final exportedJson = coordinator.exportHistoryJson();
      expect(exportedJson, contains('workout'));
      expect(exportedJson, contains('running'));

      coordinator.clearHistoryOnly();
      expect(coordinator.historyCount, 0);
    });
  });
}
