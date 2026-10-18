import 'package:flutter/foundation.dart';
import 'package:anime_waifu/services/user_profile/routine_store.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Transparent progress breakdown for daily goals and routines (ROUTINE-011).
class GoalProgressSummary {
  final int completedCount;
  final int totalCount;
  final double ratio; // 0.0 to 1.0
  final int percentage; // 0 to 100
  final int streakDays;
  final String formulaDescription;

  const GoalProgressSummary({
    required this.completedCount,
    required this.totalCount,
    required this.ratio,
    required this.percentage,
    required this.streakDays,
    required this.formulaDescription,
  });

  bool get isAllCompleted => totalCount > 0 && completedCount >= totalCount;
}

/// ROUTINE-011:
/// Provides uniform, transparent progress calculations across all screens.
class GoalProgressCalculator {
  static final GoalProgressCalculator instance = GoalProgressCalculator();

  /// Calculates progress metrics with complete mathematical transparency.
  GoalProgressSummary calculate({
    required int completedCount,
    required int totalCount,
    int streakDays = 0,
  }) {
    if (totalCount <= 0) {
      return GoalProgressSummary(
        completedCount: 0,
        totalCount: 0,
        ratio: 0.0,
        percentage: 0,
        streakDays: streakDays,
        formulaDescription: '0 / 0 routines (0%)',
      );
    }

    final safeCompleted = completedCount.clamp(0, totalCount);
    final ratio = safeCompleted / totalCount;
    final percentage = (ratio * 100).round();
    final streakSuffix = streakDays > 0 ? ' • $streakDays day streak' : '';

    return GoalProgressSummary(
      completedCount: safeCompleted,
      totalCount: totalCount,
      ratio: ratio,
      percentage: percentage,
      streakDays: streakDays,
      formulaDescription: '$safeCompleted / $totalCount routines ($percentage%)$streakSuffix',
    );
  }
}

/// Suggestion rationale detailing why a routine was recommended (ROUTINE-008).
class RoutineSuggestionRationale {
  final String routineId;
  final String title;
  final String explanation;
  final List<String> contributingFactors;

  const RoutineSuggestionRationale({
    required this.routineId,
    required this.title,
    required this.explanation,
    required this.contributingFactors,
  });
}

/// ROUTINE-008:
/// Explains which user routine data and habits were used to personalize suggestions.
class RoutineSuggestionExplainer {
  static final RoutineSuggestionExplainer instance = RoutineSuggestionExplainer();

  RoutineSuggestionRationale explain({
    required String routineId,
    required String title,
    required int recentCompletions,
    required List<String> matchingInterests,
    required String preferredTimeOfDay,
  }) {
    final factors = <String>[];
    if (recentCompletions > 0) {
      factors.add('Completed $recentCompletions times recently');
    }
    if (matchingInterests.isNotEmpty) {
      factors.add('Matches lifestyle interests: ${matchingInterests.join(', ')}');
    }
    factors.add('Aligned with your active $preferredTimeOfDay schedule');

    final explanation =
        'Suggested because you frequently engage with $preferredTimeOfDay routines '
        'and it supports your goals (${factors.first}).';

    return RoutineSuggestionRationale(
      routineId: routineId,
      title: title,
      explanation: explanation,
      contributingFactors: factors,
    );
  }
}

/// Routine suggestion cooldown manager (ROUTINE-013).
class RoutineSuggestionCooldownManager {
  static final RoutineSuggestionCooldownManager instance =
      RoutineSuggestionCooldownManager();

  final Map<String, DateTime> _dismissalTimestamps = {};
  Duration cooldownDuration = const Duration(days: 7);

  /// Dismisses a routine suggestion with a cooldown timestamp.
  void dismissSuggestion(String routineId, {DateTime? now}) {
    _dismissalTimestamps[routineId] = now ?? DateTime.now();
    AppLogger.info('RoutineCooldown', 'Dismissed suggestion $routineId with 7-day cooldown');
  }

  /// Checks if a suggestion is currently suppressed by cooldown.
  bool isSuppressed(String routineId, {DateTime? now}) {
    final dismissedAt = _dismissalTimestamps[routineId];
    if (dismissedAt == null) return false;

    final current = now ?? DateTime.now();
    if (current.difference(dismissedAt) < cooldownDuration) {
      return true; // Still in cooldown
    }
    // Cooldown expired, clean up
    _dismissalTimestamps.remove(routineId);
    return false;
  }

  /// Explicitly un-dismisses a suggestion.
  void unDismiss(String routineId) {
    _dismissalTimestamps.remove(routineId);
  }

  @visibleForTesting
  void reset() {
    _dismissalTimestamps.clear();
  }
}

/// ROUTINE-012:
/// Versioned schema migrator for routines, schedule models, and progress formats.
class RoutineDataMigrator {
  static const int currentSchemaVersion = 2;

  /// Migrates raw legacy routine JSON structures to Schema v2.
  static Map<String, dynamic> migrate({
    required Map<String, dynamic> legacyData,
    required int fromVersion,
  }) {
    var data = Map<String, dynamic>.from(legacyData);

    // v0 -> v1: Ensure 'schedule' and 'notificationsEnabled' exist
    if (fromVersion < 1) {
      if (data.containsKey('routines') && data['routines'] is List) {
        final routinesList = (data['routines'] as List).map((item) {
          if (item is Map<String, dynamic>) {
            final routine = Map<String, dynamic>.from(item);
            routine.putIfAbsent('notificationsEnabled', () => true);
            routine.putIfAbsent('minutesOfDay', () => null);
            return routine;
          } else if (item is String) {
            // String id only
            return {
              'id': item,
              'title': item,
              'minutesOfDay': null,
              'notificationsEnabled': true,
            };
          }
          return item;
        }).toList();
        data['routines'] = routinesList;
      }
      data['version'] = 1;
    }

    // v1 -> v2: Standardize history and timezone spec
    if (fromVersion < 2) {
      data.putIfAbsent('history', () => <dynamic>[]);
      data.putIfAbsent('timezoneOffsetMinutes', () => DateTime.now().timeZoneOffset.inMinutes);
      data['version'] = 2;
    }

    AppLogger.info('RoutineDataMigrator', 'Migrated routine data from v$fromVersion to v$currentSchemaVersion');
    return data;
  }
}

/// ROUTINE-014:
/// Handles device reboot alarm recreation and user account transition isolation.
class RoutineDeviceResilienceCoordinator {
  static final RoutineDeviceResilienceCoordinator instance =
      RoutineDeviceResilienceCoordinator();

  /// Recreates active reminder notifications after device reboot.
  int restoreAlarmsAfterReboot({
    required List<Routine> routines,
    required void Function(Routine routine) scheduleCallback,
  }) {
    int restoredCount = 0;
    for (final routine in routines) {
      if (routine.notificationsEnabled && routine.schedule.hasFixedTime) {
        scheduleCallback(routine);
        restoredCount++;
      }
    }
    AppLogger.info(
      'RoutineResilience',
      'Restored $restoredCount scheduled alarms following device reboot',
    );
    return restoredCount;
  }

  /// Safely isolates or clears routines when an account changes to prevent cross-account leak.
  void handleAccountChange({
    required String? oldUserId,
    required String? newUserId,
    required VoidCallback onClearLocalState,
  }) {
    if (oldUserId != newUserId) {
      onClearLocalState();
      AppLogger.info(
        'RoutineResilience',
        'Account changed from $oldUserId to $newUserId: local routine state sanitized.',
      );
    }
  }
}
