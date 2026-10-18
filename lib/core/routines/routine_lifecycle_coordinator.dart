import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Routine operational state (ROUTINE-001).
enum RoutineLifecycleState {
  active,
  paused,
  ended,
}

/// A historical entry documenting a routine event (ROUTINE-001, ROUTINE-015).
class RoutineHistoryLog {
  final String routineId;
  final String dateIso; // YYYY-MM-DD
  final String event; // 'completed', 'skipped', 'undone', 'paused'
  final DateTime timestamp;

  const RoutineHistoryLog({
    required this.routineId,
    required this.dateIso,
    required this.event,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'routineId': routineId,
        'dateIso': dateIso,
        'event': event,
        'timestamp': timestamp.toIso8601String(),
      };

  factory RoutineHistoryLog.fromJson(Map<String, dynamic> json) => RoutineHistoryLog(
        routineId: json['routineId'] as String,
        dateIso: json['dateIso'] as String,
        event: json['event'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
      );
}

/// ROUTINE-001, ROUTINE-004, ROUTINE-007, ROUTINE-015:
/// Manages pause, edit, skip, completion, reversible completion, and history export.
class RoutineLifecycleCoordinator {
  static final RoutineLifecycleCoordinator instance = RoutineLifecycleCoordinator();

  final Map<String, RoutineLifecycleState> _routineStates = {};
  final List<RoutineHistoryLog> _history = [];
  final List<Map<String, dynamic>> _offlineMutationQueue = [];
  final Set<String> _completedToday = {};
  final Set<String> _skippedToday = {};

  int get historyCount => _history.length;
  int get offlineQueueLength => _offlineMutationQueue.length;

  /// ROUTINE-001: Pauses a routine without erasing its past history.
  void pauseRoutine(String routineId, String todayIso) {
    _routineStates[routineId] = RoutineLifecycleState.paused;
    _recordEvent(routineId, todayIso, 'paused');
    AppLogger.info('RoutineLifecycle', 'Paused routine $routineId, history retained.');
  }

  /// ROUTINE-001: Resumes a paused routine.
  void resumeRoutine(String routineId) {
    _routineStates[routineId] = RoutineLifecycleState.active;
    AppLogger.info('RoutineLifecycle', 'Resumed routine $routineId.');
  }

  /// ROUTINE-001: Ends a routine while preserving history.
  void endRoutine(String routineId, String todayIso) {
    _routineStates[routineId] = RoutineLifecycleState.ended;
    _recordEvent(routineId, todayIso, 'ended');
    AppLogger.info('RoutineLifecycle', 'Ended routine $routineId, history retained.');
  }

  /// Completes a routine for today (ROUTINE-007).
  void completeRoutine(String routineId, String todayIso, {bool isOffline = false}) {
    _skippedToday.remove(routineId);
    _completedToday.add(routineId);
    _recordEvent(routineId, todayIso, 'completed');

    if (isOffline) {
      _offlineMutationQueue.add({
        'action': 'complete',
        'routineId': routineId,
        'dateIso': todayIso,
        'timestamp': DateTime.now().toIso8601String(),
      });
    }
  }

  /// ROUTINE-004: Reverses a routine completion if tapped by mistake.
  bool undoCompletion(String routineId, String todayIso) {
    if (_completedToday.remove(routineId)) {
      _recordEvent(routineId, todayIso, 'undone');
      AppLogger.info('RoutineLifecycle', 'Reversed accidental completion for routine $routineId.');
      return true;
    }
    return false;
  }

  /// Skips a routine for today.
  void skipRoutine(String routineId, String todayIso) {
    _completedToday.remove(routineId);
    _skippedToday.add(routineId);
    _recordEvent(routineId, todayIso, 'skipped');
  }

  bool isCompletedToday(String routineId) => _completedToday.contains(routineId);
  bool isSkippedToday(String routineId) => _skippedToday.contains(routineId);
  RoutineLifecycleState getState(String routineId) =>
      _routineStates[routineId] ?? RoutineLifecycleState.active;
  RoutineLifecycleState getRoutineState(String routineId) => getState(routineId);

  /// Flushes offline mutation queue upon reconnect (ROUTINE-007).
  int flushOfflineQueue() {
    final count = _offlineMutationQueue.length;
    _offlineMutationQueue.clear();
    AppLogger.info('RoutineLifecycle', 'Flushed $count pending offline routine mutations.');
    return count;
  }

  /// Drains and returns offline mutations (ROUTINE-007).
  List<Map<String, dynamic>> drainOfflineQueue() {
    final copy = List<Map<String, dynamic>>.from(_offlineMutationQueue);
    _offlineMutationQueue.clear();
    return copy;
  }

  /// ROUTINE-015: Exports routine history as a JSON string independently from chat.
  String exportHistoryJson() {
    return jsonEncode({
      'exportType': 'routine_history',
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'logs': _history.map((h) => h.toJson()).toList(),
    });
  }

  /// ROUTINE-015: Deletes routine history independently from chat history.
  void deleteRoutineHistory({String? specificRoutineId}) {
    if (specificRoutineId != null) {
      _history.removeWhere((h) => h.routineId == specificRoutineId);
      AppLogger.info('RoutineLifecycle', 'Deleted history for routine $specificRoutineId.');
    } else {
      _history.clear();
      AppLogger.info('RoutineLifecycle', 'Deleted all routine history records.');
    }
  }

  void clearHistoryOnly() => deleteRoutineHistory();

  void _recordEvent(String routineId, String dateIso, String event) {
    _history.add(RoutineHistoryLog(
      routineId: routineId,
      dateIso: dateIso,
      event: event,
      timestamp: DateTime.now(),
    ));
  }

  @visibleForTesting
  void reset() {
    _routineStates.clear();
    _history.clear();
    _offlineMutationQueue.clear();
    _completedToday.clear();
    _skippedToday.clear();
  }
}
