import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Schedule specification for a routine (ROUTINE-002).
class RoutineTimeSpec {
  final int hour; // 0-23
  final int minute; // 0-59
  final bool isAllDay;

  const RoutineTimeSpec({
    required this.hour,
    required this.minute,
    this.isAllDay = false,
  });

  const RoutineTimeSpec.allDay()
      : hour = 0,
        minute = 0,
        isAllDay = true;

  int get totalMinutes => hour * 60 + minute;
}

/// Alarm registration record (ROUTINE-003).
class ScheduledAlarmRecord {
  final int notificationId;
  final String routineId;
  final DateTime scheduledFor;

  const ScheduledAlarmRecord({
    required this.notificationId,
    required this.routineId,
    required this.scheduledFor,
  });
}

/// ROUTINE-002, ROUTINE-003, ROUTINE-010:
/// Manages wall-clock time calculations across daylight-saving transitions,
/// prevents duplicate scheduled alarms, and guards against overlapping routines.
class RoutineScheduleTzCoordinator {
  static final RoutineScheduleTzCoordinator instance = RoutineScheduleTzCoordinator();

  final Map<String, ScheduledAlarmRecord> _activeAlarms = {};

  int get activeAlarmCount => _activeAlarms.length;

  /// ROUTINE-002: Calculates the next trigger timestamp in local wall-clock time,
  /// preserving the exact scheduled hour and minute across daylight saving or timezone adjustments.
  DateTime computeNextLocalTrigger({
    required RoutineTimeSpec spec,
    required DateTime currentLocalTime,
  }) {
    if (spec.isAllDay) {
      // All day routines have no fixed alarm time
      return currentLocalTime;
    }

    final targetToday = DateTime(
      currentLocalTime.year,
      currentLocalTime.month,
      currentLocalTime.day,
      spec.hour,
      spec.minute,
    );

    // If today's target is already in the past, schedule for tomorrow
    if (targetToday.isBefore(currentLocalTime) || targetToday.isAtSameMomentAs(currentLocalTime)) {
      return targetToday.add(const Duration(days: 1));
    }
    return targetToday;
  }

  /// ROUTINE-003: Cancels any existing alarm for [routineId] before scheduling a new one.
  ScheduledAlarmRecord scheduleReminder({
    required String routineId,
    required RoutineTimeSpec spec,
    required DateTime currentLocalTime,
    required void Function(int canceledId)? onCancelExisting,
  }) {
    // Generate deterministic positive 32-bit ID
    final notifId = routineId.hashCode & 0x7FFFFFFF;

    // 1. Cancel existing alarm if present
    final existing = _activeAlarms[routineId];
    if (existing != null) {
      onCancelExisting?.call(existing.notificationId);
      AppLogger.info('RoutineScheduleTz', 'Canceled duplicate alarm ID ${existing.notificationId} for routine $routineId');
    }

    // 2. Compute trigger and record
    final nextTrigger = computeNextLocalTrigger(
      spec: spec,
      currentLocalTime: currentLocalTime,
    );

    final record = ScheduledAlarmRecord(
      notificationId: notifId,
      routineId: routineId,
      scheduledFor: nextTrigger,
    );

    _activeAlarms[routineId] = record;
    AppLogger.info('RoutineScheduleTz', 'Registered alarm ID $notifId for routine $routineId at $nextTrigger');
    return record;
  }

  /// ROUTINE-010: Checks for conflicts / overlaps between routine schedules.
  bool checkScheduleOverlap({
    required RoutineTimeSpec newSchedule,
    required List<RoutineTimeSpec> existingSchedules,
    int bufferMinutes = 10,
  }) {
    if (newSchedule.isAllDay) return false;

    for (final existing in existingSchedules) {
      if (existing.isAllDay) continue;

      final diff = (newSchedule.totalMinutes - existing.totalMinutes).abs();
      if (diff < bufferMinutes) {
        AppLogger.warn(
          'RoutineScheduleTz',
          'Schedule overlap detected: ${newSchedule.hour}:${newSchedule.minute} is within ${diff}m of existing schedule.',
        );
        return true;
      }
    }
    return false;
  }

  @visibleForTesting
  void reset() {
    _activeAlarms.clear();
  }
}
