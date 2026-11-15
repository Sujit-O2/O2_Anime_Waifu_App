import 'dart:async';
import 'dart:math';

/// Scheduling execution type (C122).
enum SchedulerTaskType {
  oneOff,
  periodic,
}

/// Underlying platform execution backend (C122).
enum SchedulerBackend {
  inAppTimer,
  workmanager,
  alarmManager,
}

/// Execution constraints for background jobs (C122).
class TaskConstraints {
  final bool requireNetwork;
  final bool requireCharging;
  final bool requireBatteryNotLow;
  final bool requireDeviceIdle;

  const TaskConstraints({
    this.requireNetwork = false,
    this.requireCharging = false,
    this.requireBatteryNotLow = false,
    this.requireDeviceIdle = false,
  });
}

/// Backoff and retry policy for failing tasks (C122).
class RetryPolicy {
  final Duration initialDelay;
  final int maxRetries;
  final double backoffMultiplier;
  final Duration maxDelay;
  final bool jitterEnabled;

  const RetryPolicy({
    this.initialDelay = const Duration(seconds: 5),
    this.maxRetries = 3,
    this.backoffMultiplier = 2.0,
    this.maxDelay = const Duration(minutes: 30),
    this.jitterEnabled = true,
  });

  /// Calculates delay before attempt N with optional jitter.
  Duration computeDelay(int attempt, {Random? random}) {
    if (attempt <= 0) return Duration.zero;
    final clampedAttempt = attempt > 10 ? 10 : attempt;
    final millis = initialDelay.inMilliseconds * pow(backoffMultiplier, clampedAttempt - 1);
    var finalMillis = millis.clamp(0, maxDelay.inMilliseconds).toDouble();

    if (jitterEnabled) {
      final rng = random ?? Random();
      // Apply +/- 15% random jitter
      final jitterFactor = 0.85 + (rng.nextDouble() * 0.3);
      finalMillis *= jitterFactor;
    }

    return Duration(milliseconds: finalMillis.round());
  }
}

/// Unified task definition for background and scheduled operations (C122).
class ScheduledTaskConfig {
  final String taskId;
  final String name;
  final Duration interval;
  final SchedulerTaskType taskType;
  final SchedulerBackend backend;
  final TaskConstraints constraints;
  final RetryPolicy retryPolicy;
  final Duration timeout;
  final Future<bool> Function()? action;

  const ScheduledTaskConfig({
    required this.taskId,
    required this.name,
    this.interval = const Duration(hours: 1),
    this.taskType = SchedulerTaskType.periodic,
    this.backend = SchedulerBackend.inAppTimer,
    this.constraints = const TaskConstraints(),
    this.retryPolicy = const RetryPolicy(),
    this.timeout = const Duration(seconds: 30),
    this.action,
  });
}

/// Execution telemetry and history for a scheduled task (C122).
class TaskExecutionRecord {
  final String taskId;
  DateTime? lastRunTime;
  DateTime? nextScheduledTime;
  int runCount;
  int successCount;
  int failureCount;
  int consecutiveFailures;
  int lastDurationMs;
  String? lastError;
  bool isCurrentlyRunning;

  TaskExecutionRecord({
    required this.taskId,
    this.lastRunTime,
    this.nextScheduledTime,
    this.runCount = 0,
    this.successCount = 0,
    this.failureCount = 0,
    this.consecutiveFailures = 0,
    this.lastDurationMs = 0,
    this.lastError,
    this.isCurrentlyRunning = false,
  });

  bool get isHealthy => consecutiveFailures < 3;
}

/// System-wide background scheduler health report (C122).
class SchedulerHealthReport {
  final int totalTasks;
  final int healthyTasks;
  final int failingTasks;
  final List<String> missedSchedules;
  final Map<String, TaskExecutionRecord> records;

  const SchedulerHealthReport({
    required this.totalTasks,
    required this.healthyTasks,
    required this.failingTasks,
    required this.missedSchedules,
    required this.records,
  });
}

/// Unified background scheduler maintainability controller (C122).
/// Standardizes task lifecycle, constraint validation, retries, and health monitoring.
class BackgroundSchedulerMaintainabilityController {
  final Map<String, ScheduledTaskConfig> _tasks = {};
  final Map<String, TaskExecutionRecord> _records = {};
  final Map<String, Timer> _activeTimers = {};

  void registerTask(ScheduledTaskConfig config) {
    _tasks[config.taskId] = config;
    _records.putIfAbsent(
      config.taskId,
      () => TaskExecutionRecord(
        taskId: config.taskId,
        nextScheduledTime: DateTime.now().add(config.interval),
      ),
    );
  }

  void cancelTask(String taskId) {
    _activeTimers[taskId]?.cancel();
    _activeTimers.remove(taskId);
    _tasks.remove(taskId);
  }

  /// Evaluates whether current system conditions satisfy task constraints (C122).
  bool evaluateConstraints(
    TaskConstraints constraints, {
    bool hasNetwork = true,
    bool isCharging = false,
    bool isBatteryLow = false,
    bool isDeviceIdle = false,
  }) {
    if (constraints.requireNetwork && !hasNetwork) return false;
    if (constraints.requireCharging && !isCharging) return false;
    if (constraints.requireBatteryNotLow && isBatteryLow) return false;
    if (constraints.requireDeviceIdle && !isDeviceIdle) return false;
    return true;
  }

  /// Triggers a task execution manually or on schedule, tracking metrics and retries (C122).
  Future<bool> triggerTask(
    String taskId, {
    bool ignoreConstraints = false,
    bool hasNetwork = true,
    bool isCharging = false,
    bool isBatteryLow = false,
    bool isDeviceIdle = false,
  }) async {
    final config = _tasks[taskId];
    if (config == null) return false;

    final record = _records.putIfAbsent(
      taskId,
      () => TaskExecutionRecord(taskId: taskId),
    );

    if (record.isCurrentlyRunning) {
      return false; // Prevent concurrent overlapping runs
    }

    if (!ignoreConstraints) {
      final satisfied = evaluateConstraints(
        config.constraints,
        hasNetwork: hasNetwork,
        isCharging: isCharging,
        isBatteryLow: isBatteryLow,
        isDeviceIdle: isDeviceIdle,
      );
      if (!satisfied) {
        return false;
      }
    }

    record.isCurrentlyRunning = true;
    record.runCount++;
    final stopwatch = Stopwatch()..start();

    try {
      bool success = true;
      final action = config.action;
      if (action != null) {
        success = await action().timeout(
          config.timeout,
          onTimeout: () => throw TimeoutException('Task ${config.name} timed out'),
        );
      }
      stopwatch.stop();

      record.lastRunTime = DateTime.now();
      record.lastDurationMs = stopwatch.elapsedMilliseconds;
      record.nextScheduledTime = DateTime.now().add(config.interval);

      if (success) {
        record.successCount++;
        record.consecutiveFailures = 0;
        record.lastError = null;
      } else {
        record.failureCount++;
        record.consecutiveFailures++;
        record.lastError = 'Action returned false';
      }
      return success;
    } catch (e) {
      stopwatch.stop();
      record.lastRunTime = DateTime.now();
      record.lastDurationMs = stopwatch.elapsedMilliseconds;
      record.failureCount++;
      record.consecutiveFailures++;
      record.lastError = e.toString();
      return false;
    } finally {
      record.isCurrentlyRunning = false;
    }
  }

  /// Generates a comprehensive health report of all background jobs (C122).
  SchedulerHealthReport getHealthReport({DateTime? referenceTime}) {
    final now = referenceTime ?? DateTime.now();
    int healthy = 0;
    int failing = 0;
    final missed = <String>[];

    for (final entry in _records.entries) {
      if (entry.value.isHealthy) {
        healthy++;
      } else {
        failing++;
      }

      final nextTime = entry.value.nextScheduledTime;
      if (nextTime != null &&
          now.isAfter(nextTime.add(const Duration(minutes: 15)))) {
        missed.add(entry.key);
      }
    }

    return SchedulerHealthReport(
      totalTasks: _tasks.length,
      healthyTasks: healthy,
      failingTasks: failing,
      missedSchedules: missed,
      records: Map.unmodifiable(_records),
    );
  }

  TaskExecutionRecord? getExecutionRecord(String taskId) => _records[taskId];

  Map<String, ScheduledTaskConfig> get allTasks => Map.unmodifiable(_tasks);

  void reset() {
    for (final timer in _activeTimers.values) {
      timer.cancel();
    }
    _activeTimers.clear();
    _tasks.clear();
    _records.clear();
  }
}
