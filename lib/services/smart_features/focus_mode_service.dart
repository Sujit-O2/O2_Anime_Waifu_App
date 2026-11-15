import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/utils/api_call.dart';

class FocusSession {
  final String id;
  final String goal;
  final int plannedDuration;
  final int actualTime;
  final DateTime startTime;
  final DateTime? endTime;
  final bool isPaused;
  final int distractions;
  final int score;
  final String notes;

  FocusSession({
    required this.id,
    required this.goal,
    required this.plannedDuration,
    required this.actualTime,
    required this.startTime,
    this.endTime,
    this.isPaused = false,
    this.distractions = 0,
    this.score = 0,
    this.notes = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'goal': goal,
    'plannedDuration': plannedDuration,
    'actualTime': actualTime,
    'startTime': startTime.toIso8601String(),
    'endTime': endTime?.toIso8601String(),
    'isPaused': isPaused,
    'distractions': distractions,
    'score': score,
    'notes': notes,
  };

  factory FocusSession.fromJson(Map<String, dynamic> json) => FocusSession(
    id: json['id']?.toString() ?? '',
    goal: json['goal']?.toString() ?? '',
    plannedDuration: (json['plannedDuration'] as num?)?.toInt() ?? 0,
    actualTime: (json['actualTime'] as num?)?.toInt() ?? 0,
    startTime: DateTime.tryParse(json['startTime']?.toString() ?? '') ??
        DateTime.now(),
    endTime: json['endTime'] != null
        ? DateTime.tryParse(json['endTime'].toString())
        : null,
    isPaused: json['isPaused'] == true,
    distractions: (json['distractions'] as num?)?.toInt() ?? 0,
    score: (json['score'] as num?)?.toInt() ?? 0,
    notes: json['notes']?.toString() ?? '',
  );
}

class FocusModeService {
  static final FocusModeService instance = FocusModeService._internal();
  factory FocusModeService() => instance;
  FocusModeService._internal();

  static const String _sessionsKey = 'focus_sessions';
  static const String _activeSessionKey = 'active_focus_session';
  FocusSession? _activeSession;
  DateTime? _pauseStartTime;

  SharedPreferences get _prefs => PrefsCache.instance;

  Future<void> startFocusSession({
    required String goal,
    required Duration duration,
  }) async {
    final session = FocusSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      goal: goal,
      plannedDuration: duration.inSeconds,
      actualTime: 0,
      startTime: DateTime.now(),
    );
    _activeSession = session;
    final prefs = _prefs;
    await prefs.setString(_activeSessionKey, jsonEncode(session.toJson()));
  }

  Future<FocusSession?> endFocusSession() async {
    final session = _activeSession;
    if (session == null) return null;
    final endTime = DateTime.now();
    final totalElapsed = endTime
        .difference(session.startTime)
        .inSeconds;
    final distractions = _calculateDistractions(totalElapsed);
    final score = _calculateScore(
      session.plannedDuration,
      totalElapsed,
      distractions,
    );
    final completedSession = FocusSession(
      id: session.id,
      goal: session.goal,
      plannedDuration: session.plannedDuration,
      actualTime: totalElapsed,
      startTime: session.startTime,
      endTime: endTime,
      distractions: distractions,
      score: score,
    );
    final prefs = _prefs;
    final sessions = await getSessionHistory();
    sessions.add(completedSession);
    await prefs.setString(
      _sessionsKey,
      jsonEncode(sessions.map((s) => s.toJson()).toList()),
    );
    await prefs.remove(_activeSessionKey);
    _activeSession = null;
    return completedSession;
  }

  Future<void> pauseSession() async {
    final session = _activeSession;
    if (session != null && !session.isPaused) {
      _pauseStartTime = DateTime.now();
      final updated = FocusSession(
        id: session.id,
        goal: session.goal,
        plannedDuration: session.plannedDuration,
        actualTime: session.actualTime,
        startTime: session.startTime,
        endTime: session.endTime,
        isPaused: true,
        distractions: session.distractions,
        score: session.score,
        notes: session.notes,
      );
      _activeSession = updated;
      final prefs = _prefs;
      await prefs.setString(
        _activeSessionKey,
        jsonEncode(updated.toJson()),
      );
    }
  }

  Future<void> resumeSession() async {
    final session = _activeSession;
    final pauseStart = _pauseStartTime;
    if (session != null && session.isPaused && pauseStart != null) {
      final pauseDuration = DateTime.now().difference(pauseStart).inSeconds;
      final updated = FocusSession(
        id: session.id,
        goal: session.goal,
        plannedDuration: session.plannedDuration,
        actualTime: session.actualTime + pauseDuration,
        startTime: session.startTime,
        endTime: session.endTime,
        isPaused: false,
        distractions: session.distractions,
        score: session.score,
        notes: session.notes,
      );
      _activeSession = updated;
      _pauseStartTime = null;
      final prefs = _prefs;
      await prefs.setString(
        _activeSessionKey,
        jsonEncode(updated.toJson()),
      );
    }
  }

  Future<List<FocusSession>> getSessionHistory() async {
    final prefs = _prefs;
    final data = prefs.getString(_sessionsKey);
    if (data == null || data.isEmpty) return [];
    try {
      final decoded = jsonDecode(data);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((json) => FocusSession.fromJson(Map<String, dynamic>.from(json)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getFocusStats() async {
    final sessions = await getSessionHistory();
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final monthStart = DateTime(now.year, now.month, 1);
    final weekSessions = sessions
        .where((s) => s.endTime?.isAfter(weekStart) ?? false)
        .toList();
    final monthSessions = sessions
        .where((s) => s.endTime?.isAfter(monthStart) ?? false)
        .toList();
    int calculateStreak(List<FocusSession> allSessions) {
      final dates = allSessions
          .map((s) => s.endTime)
          .whereType<DateTime>()
          .map((e) => DateTime(e.year, e.month, e.day))
          .toSet()
          .toList();
      dates.sort((a, b) => b.compareTo(a));
      if (dates.isEmpty) return 0;
      int streak = 0;
      DateTime checkDate = DateTime.now();
      for (int i = 0; i < 365; i++) {
        final dateToCheck = DateTime(
          checkDate.year,
          checkDate.month,
          checkDate.day - i,
        );
        if (dates.any(
          (d) =>
              d.year == dateToCheck.year &&
              d.month == dateToCheck.month &&
              d.day == dateToCheck.day,
        )) {
          streak++;
        } else {
          break;
        }
      }
      return streak;
    }

    return {
      'week': {
        'totalTime': weekSessions.fold(0, (sum, s) => sum + s.actualTime),
        'sessions': weekSessions.length,
        'avgDuration': weekSessions.isEmpty
            ? 0
            : (weekSessions.fold(0, (sum, s) => sum + s.actualTime) /
                      weekSessions.length)
                  .round(),
        'streak': calculateStreak(sessions),
      },
      'month': {
        'totalTime': monthSessions.fold(0, (sum, s) => sum + s.actualTime),
        'sessions': monthSessions.length,
        'avgDuration': monthSessions.isEmpty
            ? 0
            : (monthSessions.fold(0, (sum, s) => sum + s.actualTime) /
                      monthSessions.length)
                  .round(),
        'streak': calculateStreak(sessions),
      },
      'allTime': {
        'totalTime': sessions.fold(0, (sum, s) => sum + s.actualTime),
        'sessions': sessions.length,
        'avgDuration': sessions.isEmpty
            ? 0
            : (sessions.fold(0, (sum, s) => sum + s.actualTime) /
                      sessions.length)
                  .round(),
        'streak': calculateStreak(sessions),
      },
    };
  }

  Future<String> getMotivationalQuote() async {
    try {
      final response = await ApiService().sendConversation([
        {
          'role': 'user',
          'content':
              'Give me a short, powerful motivational quote (max 2 sentences) to help someone stay focused on their work or study. Make it energetic and anime-inspired.',
        },
      ]);
      return response;
    } catch (e) {
      return 'You have the power to achieve anything you set your mind to!';
    }
  }

  int getDistractionCount() {
    final session = _activeSession;
    if (session == null) return 0;
    final elapsed =
        DateTime.now().difference(session.startTime).inSeconds -
        session.actualTime;
    return _calculateDistractions(elapsed);
  }

  int _calculateDistractions(int elapsedSeconds) {
    const baseRate = 0.02;
    return (elapsedSeconds / 60 * baseRate).round();
  }

  int _calculateScore(int planned, int actual, int distractions) {
    if (actual == 0) return 0;
    final completionRate = (actual / planned).clamp(0.0, 1.0);
    final distractionPenalty = distractions * 5;
    final score = (completionRate * 100 - distractionPenalty)
        .clamp(0, 100)
        .round();
    return score;
  }

  Future<FocusSession?> getActiveSession() async {
    if (_activeSession != null) return _activeSession;
    final prefs = _prefs;
    final data = prefs.getString(_activeSessionKey);
    if (data == null || data.isEmpty) return null;
    try {
      final decoded = jsonDecode(data);
      if (decoded is Map<String, dynamic>) {
        _activeSession = FocusSession.fromJson(decoded);
      } else if (decoded is Map) {
        _activeSession =
            FocusSession.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      return null;
    }
    return _activeSession;
  }

  Future<Map<String, int>> getDailyFocusTime(int days) async {
    final sessions = await getSessionHistory();
    final result = <String, int>{};
    final now = DateTime.now();
    for (int i = 0; i < days; i++) {
      final date = DateTime(now.year, now.month, now.day - i);
      final key = '${date.month}/${date.day}';
      final daySessions = sessions.where(
        (s) {
          final end = s.endTime;
          return end != null &&
              end.year == date.year &&
              end.month == date.month &&
              end.day == date.day;
        },
      );
      result[key] = daySessions.fold(0, (sum, s) => sum + s.actualTime);
    }
    return result;
  }
}
