import 'dart:async';
import 'dart:convert';

import 'package:anime_waifu/services/security/secure_log.dart';

enum LogLevel { debug, info, warn, error }

enum DiagnosticOutcome { success, failure, cancelled }

enum DiagnosticCategory {
  startup,
  navigation,
  network,
  storage,
  security,
  performance,
  feature,
  telemetry,
  general;

  static DiagnosticCategory parse(String value) {
    for (final category in DiagnosticCategory.values) {
      if (category.name == value.toLowerCase()) return category;
    }
    return DiagnosticCategory.general;
  }
}

class LogEntry {
  final int id;
  final DateTime time;
  final LogLevel level;
  final String tag;
  final String message;
  final String category;
  final String? eventName;
  final String? correlationId;
  final Map<String, Object?> fields;

  const LogEntry(
    this.id,
    this.time,
    this.level,
    this.tag,
    this.message, {
    this.category = 'general',
    this.eventName,
    this.correlationId,
    this.fields = const <String, Object?>{},
  });

  String get levelLabel => level.name.toUpperCase();

  String get timeFormatted {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    final s = time.second.toString().padLeft(2, '0');
    final ms = time.millisecond.toString().padLeft(3, '0');
    return '$h:$m:$s.$ms';
  }

  String get fullFormatted {
    final event = eventName == null ? '' : ' [$eventName]';
    final correlation = correlationId == null ? '' : ' [corr:$correlationId]';
    final details = fields.isEmpty ? '' : ' ${fields.toString()}';
    return '[$timeFormatted] [$levelLabel] [$category] [$tag]'
        '$event$correlation $message$details';
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'timestamp': time.toUtc().toIso8601String(),
    'severity': level.name,
    'category': category,
    'tag': tag,
    'event': eventName,
    'correlationId': correlationId,
    'message': message,
    'fields': fields,
  };
}

/// In-app, always-on log buffer. AppLogger and the framework error handlers
/// push here, so the whole app's logs are captured — including in release mode
/// (where the console is normally silent). The viewer page renders [stream]
/// live, and every hour the current buffer is rotated into [previous].
class AppLog {
  AppLog._();
  static final AppLog instance = AppLog._();

  static const int _maxLive = 3000;
  static const Duration retentionWindow = Duration(days: 7);
  static const int maxLowPriorityPerTagPerMinute = 120;
  static final Object _correlationZoneKey = Object();
  static int _correlationSequence = 0;

  final List<LogEntry> _live = [];
  List<LogEntry> _previous = const [];
  final Map<String, _SampleWindow> _sampleWindows = <String, _SampleWindow>{};
  final Map<String, int> _outcomeCounts = <String, int>{};

  final _stream = StreamController<LogEntry>.broadcast();
  final _rotation = StreamController<void>.broadcast();

  int _id = 0;
  int _droppedLowPriorityCount = 0;
  Timer? _rotationTimer;

  Stream<LogEntry> get stream => _stream.stream;
  Stream<void> get rotationStream => _rotation.stream;

  List<LogEntry> get live => List.unmodifiable(_live);
  List<LogEntry> get previous => _previous;

  List<LogEntry> recent([int limit = 50]) {
    final recent = <LogEntry>[];
    final source = [..._live.reversed, ..._previous.reversed];
    for (final entry in source) {
      recent.add(entry);
      if (recent.length >= limit) break;
    }
    return recent;
  }

  int get totalCount => _live.length + _previous.length;
  int get droppedLowPriorityCount => _droppedLowPriorityCount;
  Map<String, int> get outcomeCounts =>
      Map<String, int>.unmodifiable(_outcomeCounts);
  static String? get currentCorrelationId =>
      Zone.current[_correlationZoneKey] as String?;

  static String newCorrelationId() {
    _correlationSequence++;
    return 'op-${DateTime.now().microsecondsSinceEpoch}-$_correlationSequence';
  }

  static Future<T> withCorrelationId<T>(
    Future<T> Function() operation, {
    String? correlationId,
  }) {
    return runZoned<Future<T>>(
      operation,
      zoneValues: <Object, Object>{
        _correlationZoneKey: correlationId ?? newCorrelationId(),
      },
    );
  }

  List<String> get availableTags {
    final tags = <String>{};
    for (final e in _live) {
      tags.add(e.tag);
    }
    for (final e in _previous) {
      tags.add(e.tag);
    }
    return tags.toList()..sort();
  }

  void init() {
    _rotationTimer?.cancel();
    _rotationTimer = Timer.periodic(const Duration(hours: 1), (_) => _rotate());
  }

  void _rotate() {
    _previous = List.from(_live);
    _live
      ..clear()
      ..add(
        LogEntry(
          _id++,
          DateTime.now(),
          LogLevel.info,
          'AppLog',
          'Hourly rotation: previous hour archived, live buffer cleared.',
        ),
      );
    _rotation.add(null);
  }

  void record(
    LogLevel level,
    String tag,
    String message, {
    String category = 'general',
    String? eventName,
    String? correlationId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    purgeExpired();
    if (!_allowRecord(level, tag)) return;
    final safeTag = _bounded(SecureLog.redact(tag), 80);
    final safeCategory = DiagnosticCategory.parse(category).name;
    final entry = LogEntry(
      _id++,
      DateTime.now().toUtc(),
      level,
      safeTag,
      _bounded(SecureLog.redact(message), 2048),
      category: safeCategory,
      eventName: eventName == null
          ? null
          : _bounded(SecureLog.redact(eventName), 100),
      correlationId: correlationId ?? currentCorrelationId,
      fields: SecureLog.redactFields(fields),
    );
    _live.add(entry);
    if (_live.length > _maxLive) _live.removeAt(0);
    _stream.add(entry);
  }

  /// Removes diagnostic records older than the local retention window.
  void purgeExpired({DateTime? now}) {
    final cutoff = (now ?? DateTime.now()).toUtc().subtract(retentionWindow);
    _live.removeWhere((entry) => entry.time.isBefore(cutoff));
    _previous = _previous
        .where((entry) => !entry.time.isBefore(cutoff))
        .toList(growable: false);
  }

  /// Creates an opt-in, content-free support report from the selected entries.
  String createSupportReport({required Iterable<LogEntry> entries}) {
    final selected = entries.toList(growable: false);
    final severityCounts = <String, int>{};
    final categoryCounts = <String, int>{};
    for (final entry in selected) {
      severityCounts[entry.level.name] =
          (severityCounts[entry.level.name] ?? 0) + 1;
      categoryCounts[entry.category] = (categoryCounts[entry.category] ?? 0) + 1;
    }
    return jsonEncode(<String, Object?>{
      'schemaVersion': 1,
      'generatedAt': DateTime.now().toUtc().toIso8601String(),
      'recordCount': selected.length,
      'droppedLowPriorityCount': _droppedLowPriorityCount,
      'severityCounts': severityCounts,
      'categoryCounts': categoryCounts,
      'records': selected
          .map(
            (entry) => <String, Object?>{
              'timestamp': entry.time.toUtc().toIso8601String(),
              'severity': entry.level.name,
              'category': entry.category,
              'event': entry.eventName,
              'correlationId': entry.correlationId,
              'fields': SecureLog.redactFields(entry.fields),
            },
          )
          .toList(growable: false),
    });
  }

  void recordOutcome({
    required String category,
    required String operation,
    required DiagnosticOutcome outcome,
    Duration? duration,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    final key = '${DiagnosticCategory.parse(category).name}.${outcome.name}';
    _outcomeCounts[key] = (_outcomeCounts[key] ?? 0) + 1;
    record(
      outcome == DiagnosticOutcome.failure ? LogLevel.warn : LogLevel.info,
      category,
      '$operation ${outcome.name}',
      category: category,
      eventName: 'operation.${outcome.name}',
      fields: <String, Object?>{
        'operation': operation,
        if (duration != null) 'durationMs': duration.inMilliseconds,
        ...fields,
      },
    );
  }

  Future<T> measure<T>({
    required String category,
    required String operation,
    required Future<T> Function() action,
    Duration budget = const Duration(seconds: 1),
    bool Function(Object error)? isCancellation,
  }) {
    final correlationId = currentCorrelationId ?? newCorrelationId();
    return withCorrelationId<T>(() async {
      final stopwatch = Stopwatch()..start();
      record(
        LogLevel.debug,
        category,
        '$operation started',
        category: category,
        eventName: 'operation.started',
        correlationId: correlationId,
      );
      try {
        final result = await action();
        stopwatch.stop();
        recordOutcome(
          category: category,
          operation: operation,
          outcome: DiagnosticOutcome.success,
          duration: stopwatch.elapsed,
        );
        if (stopwatch.elapsed > budget) {
          record(
            LogLevel.warn,
            category,
            '$operation exceeded latency budget',
            category: 'performance',
            eventName: 'performance.budget_exceeded',
            fields: <String, Object?>{
              'operation': operation,
              'durationMs': stopwatch.elapsedMilliseconds,
              'budgetMs': budget.inMilliseconds,
            },
          );
        }
        return result;
      } catch (error, stackTrace) {
        stopwatch.stop();
        final cancelled = isCancellation?.call(error) ?? false;
        recordOutcome(
          category: category,
          operation: operation,
          outcome: cancelled
              ? DiagnosticOutcome.cancelled
              : DiagnosticOutcome.failure,
          duration: stopwatch.elapsed,
          fields: <String, Object?>{'errorType': error.runtimeType.toString()},
        );
        if (!cancelled) {
          record(
            LogLevel.error,
            category,
            '$operation failed',
            category: category,
            eventName: 'operation.failure.detail',
            fields: <String, Object?>{
              'operation': operation,
              'errorType': error.runtimeType.toString(),
              'durationMs': stopwatch.elapsedMilliseconds,
            },
            correlationId: correlationId,
          );
        }
        Error.throwWithStackTrace(error, stackTrace);
      }
    }, correlationId: correlationId);
  }

  bool _allowRecord(LogLevel level, String tag) {
    if (level == LogLevel.warn || level == LogLevel.error) return true;
    final now = DateTime.now();
    final window = _sampleWindows.putIfAbsent(tag, () => _SampleWindow(now));
    if (now.difference(window.startedAt) >= const Duration(minutes: 1)) {
      window
        ..startedAt = now
        ..count = 0;
    }
    if (window.count >= maxLowPriorityPerTagPerMinute) {
      _droppedLowPriorityCount++;
      return false;
    }
    window.count++;
    if (_sampleWindows.length > 200) {
      _sampleWindows.remove(_sampleWindows.keys.first);
    }
    return true;
  }

  static String _bounded(String value, int maxLength) => value.length <= maxLength
      ? value
      : '${value.substring(0, maxLength)}[TRUNCATED]';

  void injectTestLogs() {
    record(
      LogLevel.debug,
      'Diagnostics',
      'Diagnostic trace: memory cache verified, 0 leaks',
    );
    record(
      LogLevel.info,
      'Network',
      'HTTP GET /api/v2/handshake -> 200 OK (48ms)',
    );
    record(
      LogLevel.warn,
      'Battery',
      'Battery level low (19%) - reduced sensor polling rate',
    );
    record(
      LogLevel.error,
      'Storage',
      'Simulated lock acquisition retry on sqlite_cache.db: succeeded on retry #2',
    );
  }

  void clearLive() => _live.clear();
  void clearAll() {
    _live.clear();
    _previous = const [];
    _outcomeCounts.clear();
    _sampleWindows.clear();
    _droppedLowPriorityCount = 0;
  }
}

class _SampleWindow {
  _SampleWindow(this.startedAt);

  DateTime startedAt;
  int count = 0;
}
