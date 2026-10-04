import 'dart:async';

enum LogLevel { debug, info, warn, error }

class LogEntry {
  final int id;
  final DateTime time;
  final LogLevel level;
  final String tag;
  final String message;
  const LogEntry(this.id, this.time, this.level, this.tag, this.message);

  String get levelLabel => level.name.toUpperCase();

  String get timeFormatted {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    final s = time.second.toString().padLeft(2, '0');
    final ms = time.millisecond.toString().padLeft(3, '0');
    return '$h:$m:$s.$ms';
  }

  String get fullFormatted => '[$timeFormatted] [$levelLabel] [$tag] $message';
}

/// In-app, always-on log buffer. AppLogger and the framework error handlers
/// push here, so the whole app's logs are captured — including in release mode
/// (where the console is normally silent). The viewer page renders [stream]
/// live, and every hour the current buffer is rotated into [previous].
class AppLog {
  AppLog._();
  static final AppLog instance = AppLog._();

  static const int _maxLive = 3000;

  final List<LogEntry> _live = [];
  List<LogEntry> _previous = const [];

  final _stream = StreamController<LogEntry>.broadcast();
  final _rotation = StreamController<void>.broadcast();

  int _id = 0;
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

  void record(LogLevel level, String tag, String message) {
    final entry = LogEntry(_id++, DateTime.now(), level, tag, message);
    _live.add(entry);
    if (_live.length > _maxLive) _live.removeAt(0);
    _stream.add(entry);
  }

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
  }
}
