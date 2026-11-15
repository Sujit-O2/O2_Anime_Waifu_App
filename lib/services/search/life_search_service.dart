import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/core/accessibility/semantic_helpers.dart';
import 'package:anime_waifu/core/security/permission_request_queue.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:workmanager/workmanager.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:anime_waifu/services/database_storage/long_term_memory_db.dart';

import 'package:anime_waifu/utils/app_logger.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Life Search — cross-device, cross-store unified search
///
/// Goal: answer "that restaurant I looked at last Sunday" by connecting
/// unrelated signals across:
///
///   • MediaStore (photos / screenshots / files)
///   • Downloads
///   • Browser (BOOKMARKS_URI)
///   • CalendarContract
///   • ContactsContract
///   • Sms
///   • LongTermMemoryDb
///   • Notes / Calendar / Location* / Notifications* (OS-permits)
///
/// Every store is normalized into a single FTS5 table `life_items` in
/// `life_search.db` with columns (type, title, snippet, ts, uri) and ranked
/// with `BM25 + time-decay exp(-days/30)`.
///
/// Patterns reused from [LongTermMemoryDb] (FTS5 MATCH + OR LIKE fallback) and
/// [PrefsCache]/[AppLogger] conventions.
///
/// Indexing runs in an isolate, incremental by last-index watermark, scheduled
/// every 6h via WorkManager, with graceful permission fallback and proper
/// [dispose].
///
/// Behaviour notes:
///  * the watermark is stored as `max(ts) - [_kIndexOverlap]` (clamped at 0) so
///    files whose read failed with a permission/IO error are retried instead of
///    being skipped forever; rows are upserted by uri so the overlap is cheap;
///  * every filesystem walk (`listSync`/`statSync`) happens in a background
///    isolate and only returns JSON-safe primitives — permission checks and DB
///    writes stay on the main isolate;
///  * the isolate payload is a single NDJSON string, decoded in a single pass
///    and bounded by [_kMaxCollectedItems];
///  * rows are pruned by age/size after a successful index run ([prune]);
///  * natural-language time hints are parsed by the pure, unit-tested
///    [parseLifeSearchTemporalHint]; hits can be acted on with [openResult].
/// ─────────────────────────────────────────────────────────────────────────────

const String _tag = 'LifeSearch';
const String _lifeSearchTaskName = 'lifeSearchIndexTask';
const String _lifeSearchUniqueName = 'life-search-periodic';

/// WorkManager entry-point. Register in [main] via
/// `Workmanager().initialize(lifeSearchCallbackDispatcher)` or keep the
/// existing `callbackDispatcher` and add a branch for [_lifeSearchTaskName].
@pragma('vm:entry-point')
void lifeSearchCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == _lifeSearchTaskName) {
      try {
        try {
          await WakelockPlus.enable();
        } catch (e) {
          AppLogger.debug(_tag, 'wakelock enable failed: $e');
        }
        await LifeSearchService.instance.indexAll(incremental: true);
        AppLogger.info(_tag, 'WorkManager incremental index completed');
      } catch (e, st) {
        AppLogger.error(_tag, 'WorkManager index failed', e, st);
        return false;
      } finally {
        try {
          await WakelockPlus.disable();
        } catch (e) {
          AppLogger.debug(_tag, 'wakelock disable failed: $e');
        }
      }
    }
    return true;
  });
}

/// Normalized type for every indexed row. Raw string stored in DB as
/// [LifeSearchResult.type].
enum LifeSearchType {
  photo,
  screenshot,
  download,
  bookmark,
  calendar,
  contact,
  sms,
  memory,
  note,
  location,
  notification,
  file,
  other;

  static LifeSearchType fromString(String v) {
    for (final e in values) {
      if (e.name == v) return e;
    }
    return other;
  }
}

/// Public search hit — fully decoded from DB row plus computed ranking.
class LifeSearchResult {
  final int? id;
  final String type;
  final String title;
  final String snippet;
  final int ts;
  final String uri;
  final double score;
  final double bm25Rank;

  const LifeSearchResult({
    this.id,
    required this.type,
    required this.title,
    required this.snippet,
    required this.ts,
    required this.uri,
    this.score = 0,
    this.bm25Rank = 0,
  });

  DateTime get dateTime => DateTime.fromMillisecondsSinceEpoch(ts);

  double get daysAgo => DateTime.now().difference(dateTime).inHours / 24.0;

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'title': title,
    'snippet': snippet,
    'ts': ts,
    'uri': uri,
    'score': score,
    'bm25Rank': bm25Rank,
  };

  factory LifeSearchResult.fromMap(
    Map<String, dynamic> m, {
    double score = 0,
    double bm25Rank = 0,
  }) => LifeSearchResult(
    id: m['rowid'] as int? ?? m['id'] as int?,
    type: (m['type'] as String?) ?? 'other',
    title: (m['title'] as String?) ?? '',
    snippet: (m['snippet'] as String?) ?? '',
    ts: (m['ts'] as int?) ?? 0,
    uri: (m['uri'] as String?) ?? '',
    score: score,
    bm25Rank: bm25Rank,
  );
}

/// Lightweight raw item before DB insertion — isolate-safe (no DB handles).
class _RawLifeItem {
  final String type;
  final String title;
  final String snippet;
  final int ts;
  final String uri;

  const _RawLifeItem({
    required this.type,
    required this.title,
    required this.snippet,
    required this.ts,
    required this.uri,
  });

  Map<String, dynamic> toDbMap() => {
    'type': type,
    'title': title,
    'snippet': snippet,
    'ts': ts,
    'uri': uri,
  };

  Map<String, dynamic> toJson() => toDbMap();

  factory _RawLifeItem.fromJson(Map<String, dynamic> j) => _RawLifeItem(
    type: j['type'] as String,
    title: j['title'] as String,
    snippet: j['snippet'] as String,
    ts: j['ts'] as int,
    uri: j['uri'] as String,
  );
}

/// Result of one filesystem scan: normalized items plus the number of files
/// that could not be read (permission / IO / absurd size).
class _RawScan {
  final List<_RawLifeItem> items;
  final int skipped;

  const _RawScan(this.items, this.skipped);

  static const _RawScan empty = _RawScan(<_RawLifeItem>[], 0);
}

/// Payload passed into isolate — only primitives / JSON-safe values.
class _IsolateCollectPayload {
  final int? sinceMs;
  final String docsPath;
  final String tempPath;

  const _IsolateCollectPayload({
    required this.sinceMs,
    required this.docsPath,
    required this.tempPath,
  });

  Map<String, dynamic> toJson() => {
    'sinceMs': sinceMs,
    'docsPath': docsPath,
    'tempPath': tempPath,
  };
}

/// A time window extracted from a query — `(null, null)` when the query holds
/// no temporal phrase.
typedef LifeSearchTimeWindow = ({DateTime? since, DateTime? until});

/// Image extensions used as a fast path next to the magic-byte sniff.
const Set<String> _kImageExts = {
  'jpg',
  'jpeg',
  'png',
  'webp',
  'heic',
  'gif',
  'bmp',
};

const Map<String, int> _kWeekdayNames = {
  'monday': DateTime.monday,
  'tuesday': DateTime.tuesday,
  'wednesday': DateTime.wednesday,
  'thursday': DateTime.thursday,
  'friday': DateTime.friday,
  'saturday': DateTime.saturday,
  'sunday': DateTime.sunday,
};

DateTime _lifeStartOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _lifeEndOfDay(DateTime d) =>
    DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

LifeSearchTimeWindow _lifeDayWindow(DateTime d) =>
    (since: _lifeStartOfDay(d), until: _lifeEndOfDay(d));

/// Rolling window — from the start of the day [days] ago until end of today.
LifeSearchTimeWindow _lifeRollingWindow(DateTime now, int days) => (
  since: _lifeStartOfDay(now.subtract(Duration(days: days))),
  until: _lifeEndOfDay(now),
);

/// "this week" — from Monday of the current week until end of today.
LifeSearchTimeWindow _lifeWeekToDateWindow(DateTime now) => (
  since: _lifeStartOfDay(now.subtract(Duration(days: now.weekday - 1))),
  until: _lifeEndOfDay(now),
);

/// "this month" — from the 1st of the current month until end of today.
LifeSearchTimeWindow _lifeMonthToDateWindow(DateTime now) =>
    (since: DateTime(now.year, now.month, 1), until: _lifeEndOfDay(now));

/// "last month" — the whole previous calendar month. Anchored on the first of
/// the current month so January correctly resolves to December of the previous
/// year (no `month - 1 == 0` underflow).
LifeSearchTimeWindow _lifePreviousMonthWindow(DateTime now) {
  final firstOfThisMonth = DateTime(now.year, now.month, 1);
  final lastOfPrevMonth = firstOfThisMonth.subtract(const Duration(days: 1));
  final firstOfPrevMonth = DateTime(
    lastOfPrevMonth.year,
    lastOfPrevMonth.month,
    1,
  );
  return (
    since: _lifeStartOfDay(firstOfPrevMonth),
    until: _lifeEndOfDay(lastOfPrevMonth),
  );
}

/// Most recent [weekday] strictly *before* today. When today is that weekday
/// the result is 7 days back, so "last Sunday" said on a Sunday means the
/// previous Sunday.
DateTime _lifeMostRecentWeekday(int weekday, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final back = (today.weekday - weekday + 7) % 7;
  final days = back == 0 ? 7 : back;
  return DateTime(today.year, today.month, today.day - days);
}

/// One candidate temporal phrase found in a query.
class _TemporalMatch {
  final int start;
  final int end;
  final int order;
  final LifeSearchTimeWindow Function() resolve;

  const _TemporalMatch(this.start, this.end, this.order, this.resolve);
}

/// Extracts a time window from a natural-language query, e.g.
/// "that restaurant from last Sunday".
///
/// Pure and isolate-safe; [now] is injectable for tests. Matching is
/// word-boundary based (`\b`) so "sundae" / "mondayish" never match. Multi-day
/// phrases ("last 7 days", "last week", "this week", "last month",
/// "this month") are declared before single weekday phrases, a phrase nested
/// inside a longer one (the "sunday" of "last sunday") is discarded, and the
/// phrase appearing latest in the query wins.
///
/// Returns `(since: null, until: null)` when no temporal phrase is present.
LifeSearchTimeWindow parseLifeSearchTemporalHint(
  String query, {
  DateTime? now,
}) {
  final ref = now ?? DateTime.now();
  final q = query.toLowerCase();
  if (q.isEmpty) return (since: null, until: null);

  // Order matters only as a tie-break: earlier = higher priority.
  final rules = <(RegExp, LifeSearchTimeWindow Function())>[
    (RegExp(r'\btoday\b'), () => _lifeDayWindow(ref)),
    (
      RegExp(r'\byesterday\b'),
      () => _lifeDayWindow(ref.subtract(const Duration(days: 1))),
    ),
    (RegExp(r'\blast\s+7\s+days\b'), () => _lifeRollingWindow(ref, 7)),
    (RegExp(r'\blast\s+30\s+days\b'), () => _lifeRollingWindow(ref, 30)),
    (RegExp(r'\bpast\s+week\b'), () => _lifeRollingWindow(ref, 7)),
    (RegExp(r'\bpast\s+month\b'), () => _lifeRollingWindow(ref, 30)),
    (RegExp(r'\blast\s+week\b'), () => _lifeRollingWindow(ref, 7)),
    (RegExp(r'\bthis\s+week\b'), () => _lifeWeekToDateWindow(ref)),
    (RegExp(r'\blast\s+month\b'), () => _lifePreviousMonthWindow(ref)),
    (RegExp(r'\bthis\s+month\b'), () => _lifeMonthToDateWindow(ref)),
    for (final e in _kWeekdayNames.entries)
      (
        RegExp('\\blast\\s+${e.key}\\b'),
        () => _lifeDayWindow(_lifeMostRecentWeekday(e.value, ref)),
      ),
    for (final e in _kWeekdayNames.entries)
      (
        RegExp('\\b${e.key}\\b'),
        () => _lifeDayWindow(_lifeMostRecentWeekday(e.value, ref)),
      ),
  ];

  final matches = <_TemporalMatch>[];
  for (var i = 0; i < rules.length; i++) {
    final m = rules[i].$1.firstMatch(q);
    if (m != null) matches.add(_TemporalMatch(m.start, m.end, i, rules[i].$2));
  }
  if (matches.isEmpty) return (since: null, until: null);

  // Drop matches strictly contained in a longer phrase.
  final kept = <_TemporalMatch>[];
  for (var i = 0; i < matches.length; i++) {
    final candidate = matches[i];
    final candidateLen = candidate.end - candidate.start;
    var contained = false;
    for (var j = 0; j < matches.length; j++) {
      if (i == j) continue;
      final other = matches[j];
      if (other.start <= candidate.start &&
          other.end >= candidate.end &&
          (other.end - other.start) > candidateLen) {
        contained = true;
        break;
      }
    }
    if (!contained) kept.add(candidate);
  }

  kept.sort((a, b) {
    final byPosition = b.start.compareTo(a.start);
    if (byPosition != 0) return byPosition;
    final byLength = (b.end - b.start).compareTo(a.end - a.start);
    if (byLength != 0) return byLength;
    return a.order.compareTo(b.order);
  });
  return kept.first.resolve();
}

/// What a search hit should do when the user taps it.
enum LifeSearchOpenKind {
  /// Local image file (`file://` uri of a photo / screenshot).
  localImage,

  /// Local non-image file.
  localFile,

  /// `http(s)` uri (bookmark / link).
  webUrl,

  /// Nothing to open (e.g. memory rows).
  none,
}

/// Resolved, dependency-free description of how to open a hit.
class LifeSearchOpenAction {
  final LifeSearchOpenKind kind;
  final String location;
  final String label;

  const LifeSearchOpenAction({
    required this.kind,
    required this.location,
    required this.label,
  });

  @override
  String toString() => 'LifeSearchOpenAction(${kind.name}, $location)';
}

/// Pure mapping from a hit to its open action — no I/O, isolate-safe.
///
/// * `file` / `photo` / `screenshot` / `download` → local file viewer
/// * `bookmark` / any `http(s)` uri → [LifeSearchOpenKind.webUrl]
/// * `memory` → [LifeSearchOpenKind.none]
LifeSearchOpenAction resolveOpenAction(LifeSearchResult result) {
  final uri = result.uri.trim();
  if (uri.isEmpty) {
    return const LifeSearchOpenAction(
      kind: LifeSearchOpenKind.none,
      location: '',
      label: 'Nothing to open',
    );
  }
  final lower = uri.toLowerCase();
  if (lower.startsWith('http://') || lower.startsWith('https://')) {
    return LifeSearchOpenAction(
      kind: LifeSearchOpenKind.webUrl,
      location: uri,
      label: 'Open link',
    );
  }
  final localPath = _localPathFromUri(uri);
  if (localPath == null) {
    return LifeSearchOpenAction(
      kind: LifeSearchOpenKind.none,
      location: uri,
      label: 'No viewer for ${result.type}',
    );
  }
  return LifeSearchOpenAction(
    kind: _kImageExts.contains(_fileExtension(localPath))
        ? LifeSearchOpenKind.localImage
        : LifeSearchOpenKind.localFile,
    location: localPath,
    label: result.title,
  );
}

/// Extracts a filesystem path from a `file://` uri or a plain absolute path.
/// Returns null for `content://`, `memory://`, `geo:` style uris.
String? _localPathFromUri(String uri) {
  if (uri.startsWith('file://')) {
    final decoded = Uri.parse(uri).toFilePath(windows: Platform.isWindows);
    return decoded.isEmpty ? null : decoded;
  }
  if (uri.contains('://') || uri.contains(':')) return null;
  final absolute = Platform.isWindows
      ? RegExp(r'^[a-zA-Z]:[\\/]').hasMatch(uri)
      : uri.startsWith('/');
  return absolute ? uri : null;
}

/// Lower-cased extension without the dot, or an empty string when there is none.
String _fileExtension(String filePath) {
  final dot = filePath.lastIndexOf('.');
  final separator = filePath.lastIndexOf(Platform.pathSeparator);
  if (dot < 0 || dot < separator) return '';
  return filePath.substring(dot + 1).toLowerCase();
}

// ─────────────────────────────────────────────────────────────────────────────
// Service
// ─────────────────────────────────────────────────────────────────────────────

class LifeSearchService {
  LifeSearchService._();
  static final LifeSearchService instance = LifeSearchService._();

  static const String _dbName = 'life_search.db';
  static const String _table = 'life_items';
  static const String _lastIndexedKey = 'life_search_last_index_ms';
  static const String _lastIndexCountKey = 'life_search_last_index_count';
  static const String _lastSkippedKey = 'life_search_last_skipped_files';
  static const String _isIndexedKey = 'life_search_indexed_once';

  /// Watermark overlap: files with an mtime inside this window before the
  /// recorded watermark are re-scanned, so items skipped by a permission/IO
  /// error during the previous run are picked up later. Cheap because rows are
  /// upserted by uri.
  static const Duration _kIndexOverlap = Duration(days: 1);

  Database? _db;
  Completer<Database>? _dbCompleter;
  bool _disposed = false;
  bool _indexing = false;

  static const MethodChannel _channel = MethodChannel(
    'com.o2waifu/life_search',
  );

  // ── DB handle ────────────────────────────────────────────────────────────

  Future<Database> get _database async {
    if (_disposed) throw StateError('LifeSearchService disposed');
    if (_db != null) return _db!;
    _dbCompleter ??= Completer<Database>();
    if (!_dbCompleter!.isCompleted) {
      _db = await _initDb();
      _dbCompleter!.complete(_db);
    }
    return _db!;
  }

  Future<Database> _initDb() async {
    // A fresh handle may describe a different schema — drop the cached probe.
    _invalidateFtsCache();
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    try {
      return await openDatabase(
        path,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE VIRTUAL TABLE $_table USING fts5(
              type,
              title,
              snippet,
              uri,
              ts UNINDEXED,
              tokenize='porter unicode61'
            )
          ''');
          // Keep watermark table for incremental indexing metadata if needed
          await db.execute('''
            CREATE TABLE IF NOT EXISTS life_search_meta(
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        },
        onOpen: (db) async {
          // Ensure meta table exists even if DB was created with older code
          try {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS life_search_meta(
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL
              )
            ''');
          } catch (e, st) {
            AppLogger.warn('LifeSearch', 'Caught: $e', e, st);
          }
        },
      );
    } catch (e) {
      AppLogger.warn(_tag, 'FTS5 unavailable, falling back to LIKE table: $e');
      return openDatabase(
        path,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $_table(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              type TEXT NOT NULL,
              title TEXT NOT NULL,
              snippet TEXT NOT NULL,
              uri TEXT NOT NULL,
              ts INTEGER NOT NULL
            )
          ''');
          await db.execute('CREATE INDEX idx_life_ts ON $_table(ts)');
          await db.execute('CREATE INDEX idx_life_type ON $_table(type)');
          await db.execute('CREATE INDEX idx_life_uri ON $_table(uri)');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS life_search_meta(
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        },
        onOpen: (db) async {
          try {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS life_search_meta(
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL
              )
            ''');
          } catch (e, st) {
            AppLogger.warn('LifeSearch', 'Caught: $e', e, st);
          }
        },
      );
    }
  }

  bool _isFtsAtRuntime = true;

  /// Whether [_checkIsFts] already probed `sqlite_master`. The probe result is
  /// immutable for a given DB handle, so it is cached and only re-run after the
  /// handle is recreated (see [_invalidateFtsCache]).
  bool? _ftsChecked;

  void _invalidateFtsCache() {
    _ftsChecked = null;
    _isFtsAtRuntime = true;
  }

  Future<bool> _checkIsFts() async {
    final cached = _ftsChecked;
    if (cached != null) return cached;
    try {
      final db = await _database;
      final res = await db.rawQuery(
        "SELECT sql FROM sqlite_master WHERE type='table' AND name='$_table'",
      );
      if (res.isEmpty) {
        _ftsChecked = _isFtsAtRuntime;
        return _isFtsAtRuntime;
      }
      final sql = (res.first['sql'] as String?) ?? '';
      _isFtsAtRuntime = sql.toLowerCase().contains('fts5');
      _ftsChecked = _isFtsAtRuntime;
      return _isFtsAtRuntime;
    } catch (e, st) {
      AppLogger.warn(_tag, 'Failed to probe FTS: $e', e, st);
      return true;
    }
  }

  // ── Lifecycle ────────────────────────────────────────────────────────────

  /// Initialize DB, warm FTS check and schedule periodic WorkManager task.
  /// Safe to call multiple times.
  Future<void> init() async {
    if (_disposed) {
      AppLogger.warn(_tag, 'init called after dispose — ignoring');
      return;
    }
    try {
      await _database;
      await _checkIsFts();
      await _schedulePeriodic();
      AppLogger.info(_tag, 'Initialized (fts=$_isFtsAtRuntime)');
    } catch (e, st) {
      AppLogger.error(_tag, 'init failed', e, st);
    }
  }

  /// Cancel periodic task and close DB. Service becomes unusable after this.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    try {
      await Workmanager().cancelByUniqueName(_lifeSearchUniqueName);
    } catch (e) {
      AppLogger.debug(_tag, 'cancel WorkManager on dispose failed: $e');
    }
    try {
      await _db?.close();
    } catch (e) {
      AppLogger.debug(_tag, 'DB close failed: $e');
    }
    _db = null;
    _dbCompleter = null;
    _invalidateFtsCache();
    AppLogger.info(_tag, 'Disposed');
  }

  // ── WorkManager 6h incremental ───────────────────────────────────────────

  Future<void> _schedulePeriodic() async {
    try {
      await Workmanager().registerPeriodicTask(
        _lifeSearchUniqueName,
        _lifeSearchTaskName,
        frequency: const Duration(hours: 6),
        flexInterval: const Duration(minutes: 30),
        constraints: Constraints(
          networkType: NetworkType.notRequired,
          requiresBatteryNotLow: false,
          requiresCharging: false,
          requiresDeviceIdle: false,
        ),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        initialDelay: const Duration(minutes: 10),
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 15),
      );
      AppLogger.info(_tag, 'WorkManager 6h incremental scheduled');
    } catch (e) {
      AppLogger.debug(_tag, 'WorkManager schedule failed (graceful): $e');
    }
  }

  /// Public hook to (re)schedule the 6h periodic incremental index.
  Future<void> registerPeriodicSync() => _schedulePeriodic();

  /// Cancel the periodic task (e.g. on logout).
  Future<void> cancelPeriodicSync() async {
    try {
      await Workmanager().cancelByUniqueName(_lifeSearchUniqueName);
      AppLogger.info(_tag, 'Periodic sync cancelled');
    } catch (e) {
      AppLogger.debug(_tag, 'cancelPeriodicSync failed: $e');
    }
  }

  // ── Permission helper (graceful fallback) ────────────────────────────────

  Future<bool> _ensurePermission(Permission permission) async {
    try {
      if (kIsWeb) return false;
      if (Platform.isIOS || Platform.isMacOS) {
        // iOS has no sms/calendar content-provider; gracefully skip
        if (permission == Permission.sms || permission == Permission.contacts) {
          final s = await permission.status;
          if (s.isGranted || s.isLimited) return true;
          final r = await PermissionRequestQueue.run(
            () => permission.request(),
          );
          return r.isGranted || r.isLimited;
        }
      }
      final status = await permission.status;
      if (status.isGranted || status.isLimited) return true;
      if (status.isPermanentlyDenied) {
        AppLogger.debug(_tag, 'Permission $permission permanently denied');
        return false;
      }
      final result = await PermissionRequestQueue.run(
        () => permission.request(),
      );
      final granted = result.isGranted || result.isLimited;
      if (!granted) {
        AppLogger.debug(_tag, 'Permission $permission denied: $result');
      }
      return granted;
    } catch (e) {
      AppLogger.debug(_tag, 'Permission check $permission failed: $e');
      return false;
    }
  }

  // ── Indexing ─────────────────────────────────────────────────────────────

  /// Full or incremental index. When [runInIsolate] is true (default) the
  /// file-system / heavy parsing part runs in a background isolate — DB writes
  /// stay on the main isolate because sqflite is not isolate-safe.
  ///
  /// The watermark is stored as `max(ts) - [_kIndexOverlap]` so items whose read
  /// failed last run (see the skipped-files metric persisted via PrefsCache and
  /// exposed by [getStatus] as `lastSkippedFiles`) are retried.
  ///
  /// Returns number of rows inserted.
  Future<int> indexAll({
    bool incremental = true,
    bool runInIsolate = true,
  }) async {
    if (_disposed) {
      AppLogger.warn(_tag, 'indexAll after dispose');
      return 0;
    }
    if (_indexing) {
      AppLogger.debug(_tag, 'Index already in progress — skipping');
      return 0;
    }
    _indexing = true;
    final sw = Stopwatch()..start();
    try {
      await _database;
      final sinceMs = incremental ? _lastIndexedMs() : null;

      final scanned = runInIsolate
          ? await _collectInIsolate(sinceMs)
          : await _collectAll(sinceMs);
      final rawItems = scanned.items;
      await _setLastSkippedFiles(scanned.skipped);

      // Always collect LongTermMemoryDb on main isolate (sqflite handle)
      final memItems = await _collectLongTermMemory(sinceMs);
      final smsItems = await _collectSms(sinceMs);
      final contactsItems = await _collectContacts(sinceMs);
      final calendarItems = await _collectCalendar(sinceMs);
      final browserItems = await _collectBrowserBookmarks(sinceMs);
      final locationItems = await _collectLocation(sinceMs);
      final notificationItems = await _collectNotifications(sinceMs);

      final all = <_RawLifeItem>[
        ...rawItems,
        ...memItems,
        ...smsItems,
        ...contactsItems,
        ...calendarItems,
        ...browserItems,
        ...locationItems,
        ...notificationItems,
      ];

      // Deduplicate by uri — keep newest
      final byUri = <String, _RawLifeItem>{};
      for (final it in all) {
        final prev = byUri[it.uri];
        if (prev == null || it.ts > prev.ts) byUri[it.uri] = it;
      }
      final deduped = byUri.values.toList();

      if (deduped.isEmpty) {
        AppLogger.info(
          _tag,
          'indexAll: nothing new (incremental=$incremental)',
        );
        return 0;
      }

      final inserted = await _bulkInsert(deduped);

      // Watermark: max ts seen minus the retry overlap, clamped at 0.
      final maxTs = deduped.map((e) => e.ts).reduce(math.max);
      final watermark = math.max(0, maxTs - _kIndexOverlap.inMilliseconds);
      await _setLastIndexedMs(watermark);
      await _setLastIndexCount(inserted);

      try {
        final prefs = PrefsCache.instance;
        await prefs.setBool(_isIndexedKey, true);
      } catch (e) {
        AppLogger.debug(_tag, 'PrefsCache set indexed flag failed: $e');
      }

      final pruned = await prune();

      AppLogger.info(
        _tag,
        'Indexed $inserted/${deduped.length} items in ${sw.elapsedMilliseconds}ms '
        '(fts=$_isFtsAtRuntime, skipped=${scanned.skipped}, pruned=$pruned, '
        'since=${sinceMs != null ? DateTime.fromMillisecondsSinceEpoch(sinceMs).toIso8601String() : 'full'})',
      );
      return inserted;
    } catch (e, st) {
      AppLogger.error(_tag, 'indexAll failed', e, st);
      return 0;
    } finally {
      sw.stop();
      _indexing = false;
    }
  }

  /// Incremental shortcut used by WorkManager.
  Future<int> indexIncremental() => indexAll(incremental: true);

  int? _lastIndexedMs() {
    try {
      final prefs = PrefsCache.instance;
      final v = prefs.getInt(_lastIndexedKey);
      if (v != null && v > 0) return v;
      return null;
    } catch (e) {
      AppLogger.debug(_tag, 'read lastIndexed failed: $e');
      return null;
    }
  }

  Future<void> _setLastIndexedMs(int ms) async {
    try {
      final prefs = PrefsCache.instance;
      await prefs.setInt(_lastIndexedKey, ms);
    } catch (e) {
      AppLogger.debug(_tag, 'set lastIndexed failed: $e');
    }
  }

  Future<void> _setLastIndexCount(int count) async {
    try {
      final prefs = PrefsCache.instance;
      await prefs.setInt(_lastIndexCountKey, count);
    } catch (e) {
      AppLogger.debug(_tag, 'set lastIndexCount failed: $e');
    }
  }

  /// Persist how many files the last scan could not read (permission/IO) so
  /// the condition is visible via [getStatus] instead of being lost in the
  /// isolate log.
  Future<void> _setLastSkippedFiles(int count) async {
    try {
      final prefs = PrefsCache.instance;
      await prefs.setInt(_lastSkippedKey, count);
    } catch (e) {
      AppLogger.debug(_tag, 'set lastSkippedFiles failed: $e');
    }
  }

  // ── Isolate collection ───────────────────────────────────────────────────

  Future<_RawScan> _collectInIsolate(int? sinceMs) async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final tmpDir = await getTemporaryDirectory();
      final payload = _IsolateCollectPayload(
        sinceMs: sinceMs,
        docsPath: docsDir.path,
        tempPath: tmpDir.path,
      );
      // Isolate.run is preferred over compute for clean Dart 3.x usage.
      final res = await Isolate.run(() => _isolateCollect(payload.toJson()));
      final map = res.cast<String, dynamic>();
      final scan = _decodeNdjsonItems((map['ndjson'] as String?) ?? '');
      final skipped = (map['skipped'] as int?) ?? 0;
      AppLogger.info(
        _tag,
        'Isolate collect decoded ${scan.items.length} items '
        '($skipped files skipped)',
      );
      return _RawScan(scan.items, skipped);
    } catch (e, st) {
      AppLogger.warn(_tag, 'Isolate collect failed, falling back: $e');
      AppLogger.debug(_tag, '$st');
      return _collectAll(sinceMs);
    }
  }

  /// Decodes the isolate NDJSON payload in a single pass (J6).
  ///
  /// Walks the payload by `\n` boundaries and json-decodes one line at a time,
  /// so the list-of-all-lines is never materialized on top of the payload
  /// string (2× peak memory for large indexes). A trailing newline is
  /// tolerated; undecodable lines are logged at debug and skipped.
  static _RawScan _decodeNdjsonItems(String payloadStr) {
    final items = <_RawLifeItem>[];
    var undecodable = 0;
    final len = payloadStr.length;
    var start = 0;
    while (start < len) {
      var end = payloadStr.indexOf('\n', start);
      if (end == -1) end = len;
      var from = start;
      var to = end;
      while (from < to && _isNdjsonBlank(payloadStr.codeUnitAt(from))) {
        from++;
      }
      while (to > from && _isNdjsonBlank(payloadStr.codeUnitAt(to - 1))) {
        to--;
      }
      if (to > from) {
        try {
          final decoded = jsonDecode(payloadStr.substring(from, to));
          items.add(
            _RawLifeItem.fromJson((decoded as Map).cast<String, dynamic>()),
          );
        } catch (e) {
          undecodable++;
          AppLogger.debug(_tag, 'isolate payload line decode failed: $e');
        }
      }
      start = end + 1;
    }
    if (undecodable > 0) {
      AppLogger.warn(_tag, 'isolate payload skipped $undecodable bad lines');
    }
    return _RawScan(items, 0);
  }

  static bool _isNdjsonBlank(int codeUnit) =>
      codeUnit == 0x20 || codeUnit == 0x09 || codeUnit == 0x0D;

  /// Isolate entry point for a single directory walk (J7) — returns JSON-safe
  /// primitives only.
  static Map<String, dynamic> _isolateScanDir(Map<String, dynamic> payload) {
    final res = _scanFilesJson(
      path: payload['path'] as String,
      type: payload['type'] as String,
      sinceMs: payload['sinceMs'] as int?,
      recursive: payload['recursive'] as bool? ?? true,
      limit: payload['limit'] as int? ?? 800,
    );
    return {'items': res.items, 'skipped': res.skipped};
  }

  /// Pure, isolate-safe collector — must not touch sqflite, PrefsCache,
  /// MethodChannel or any plugin that needs platform binding.
  static const int _kMaxScanDepth = 8;
  static const int _kMaxScannedFiles = 4000;
  static const int _kMaxIndexedFileBytes = 50 * 1024 * 1024;
  static const int _kMaxCollectedItems = 4000;

  /// Enumerates files under [dir], bounded by depth and by [maxFiles].
  ///
  /// `unreadable` counts directories that could not be listed (permission/IO)
  /// so callers can surface them as skipped files.
  static ({List<File> files, int unreadable}) _listFilesBounded(
    Directory dir, {
    required bool recursive,
    int maxFiles = _kMaxScannedFiles,
  }) {
    final out = <File>[];
    var unreadable = 0;
    var truncated = false;
    void walk(Directory d, int depth) {
      if (depth > _kMaxScanDepth || truncated) return;
      List<FileSystemEntity> ents;
      try {
        ents = d.listSync(followLinks: false).toList();
      } on FileSystemException catch (e, st) {
        unreadable++;
        AppLogger.warn(_tag, 'Permission error listing ${d.path}: $e', e, st);
        return;
      } catch (e, st) {
        unreadable++;
        AppLogger.warn(_tag, 'list failed at ${d.path}: $e', e, st);
        return;
      }
      for (final ent in ents) {
        if (ent is File) {
          out.add(ent);
          if (out.length >= maxFiles) {
            truncated = true;
            AppLogger.info(
              _tag,
              'scan truncated at $maxFiles files under ${dir.path}',
            );
            return;
          }
        } else if (ent is Directory && recursive) {
          walk(ent, depth + 1);
          if (truncated) return;
        }
      }
    }

    walk(dir, 0);
    return (files: out, unreadable: unreadable);
  }

  /// Walks a directory tree and normalizes every readable file into a
  /// JSON-safe item map. Isolate-safe: only `dart:io` is touched.
  ///
  /// * [limit] — max items collected for this directory
  /// * [includeModifiedInSnippet] — append the mtime to the snippet
  /// * [skipOversized] — count files above [_kMaxIndexedFileBytes] as skipped
  static ({List<Map<String, dynamic>> items, int skipped, bool limitReached})
  _scanFilesJson({
    required String path,
    required String type,
    int? sinceMs,
    bool recursive = true,
    int limit = 800,
    bool includeModifiedInSnippet = false,
    bool skipOversized = false,
  }) {
    final items = <Map<String, dynamic>>[];
    var skipped = 0;
    var limitReached = false;
    try {
      final dir = Directory(path);
      if (!dir.existsSync()) {
        return (items: items, skipped: 0, limitReached: false);
      }
      final since = sinceMs != null
          ? DateTime.fromMillisecondsSinceEpoch(sinceMs)
          : null;
      final listed = _listFilesBounded(dir, recursive: recursive);
      skipped += listed.unreadable;
      for (final f in listed.files) {
        try {
          final stat = f.statSync();
          if (since != null && stat.modified.isBefore(since)) continue;
          final name = f.path.split(Platform.pathSeparator).last;
          if (name.startsWith('.')) continue;
          // Skip absurdly large binary logs.
          if (skipOversized && stat.size > _kMaxIndexedFileBytes) {
            skipped++;
            continue;
          }
          final ext = name.contains('.')
              ? name.split('.').last.toLowerCase()
              : '';
          final isImage = _sniffIsImage(f) || _kImageExts.contains(ext);
          final isScreenshot =
              name.toLowerCase().contains('screenshot') ||
              f.path.toLowerCase().contains('screenshot');
          final resolvedType = isScreenshot
              ? 'screenshot'
              : isImage
              ? 'photo'
              : type;
          final snippet = includeModifiedInSnippet
              ? '$resolvedType • ${f.path} • ${stat.size} bytes • ${stat.modified.toIso8601String()}'
              : '$resolvedType • ${f.path} • ${stat.size} bytes';
          items.add(
            _RawLifeItem(
              type: resolvedType,
              title: name,
              snippet: snippet,
              ts: stat.modified.millisecondsSinceEpoch,
              uri: f.uri.toString(),
            ).toJson(),
          );
          if (items.length >= limit) {
            limitReached = true;
            break;
          }
        } on FileSystemException catch (e, st) {
          skipped++;
          AppLogger.warn(_tag, 'Permission/IO skipped ${f.path}: $e', e, st);
        } catch (e, st) {
          skipped++;
          AppLogger.warn(_tag, 'Skipped ${f.path}: $e', e, st);
        }
      }
    } on FileSystemException catch (e, st) {
      skipped++;
      AppLogger.error(_tag, 'Permission error scanning $path: $e', e, st);
    } catch (e, st) {
      AppLogger.warn(_tag, 'scan failed for $path: $e', e, st);
    }
    return (items: items, skipped: skipped, limitReached: limitReached);
  }

  static bool _sniffIsImage(File f) {
    try {
      final raf = f.openSync();
      try {
        final b = raf.readSync(12);
        if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF)
          return true;
        if (b.length >= 8 &&
            b[0] == 0x89 &&
            b[1] == 0x50 &&
            b[2] == 0x4E &&
            b[3] == 0x47)
          return true;
        if (b.length >= 6 &&
            b[0] == 0x47 &&
            b[1] == 0x49 &&
            b[2] == 0x46 &&
            b[3] == 0x38 &&
            (b[4] == 0x37 || b[4] == 0x39) &&
            b[5] == 0x61)
          return true;
        if (b.length >= 12 &&
            b[0] == 0x52 &&
            b[1] == 0x49 &&
            b[2] == 0x46 &&
            b[3] == 0x46 &&
            b[8] == 0x57 &&
            b[9] == 0x45 &&
            b[10] == 0x42 &&
            b[11] == 0x50)
          return true;
        if (b.length >= 2 && b[0] == 0x42 && b[1] == 0x4D) return true;
        if (b.length >= 12 &&
            b[4] == 0x66 &&
            b[5] == 0x74 &&
            b[6] == 0x79 &&
            b[7] == 0x70) {
          final brand = String.fromCharCodes(b.sublist(8, 12));
          if (brand == 'heic' ||
              brand == 'heix' ||
              brand == 'mif1' ||
              brand == 'msf1')
            return true;
        }
        return false;
      } finally {
        raf.closeSync();
      }
    } catch (e) {
      AppLogger.debug(_tag, 'mime sniff failed for ${f.path}: $e');
      return false;
    }
  }

  static Map<String, dynamic> _isolateCollect(Map<String, dynamic> payload) {
    final sinceMs = payload['sinceMs'] as int?;
    final docsPath = payload['docsPath'] as String;
    final tempPath = payload['tempPath'] as String;
    final out = <Map<String, dynamic>>[];
    var skippedFiles = 0;

    // J9: one cap for the total number of collected items across every scanned
    // directory (not per directory) — scanning stops once it is reached.
    void scanDir(String path, String type) {
      if (out.length >= _kMaxCollectedItems) return;
      final res = _scanFilesJson(
        path: path,
        type: type,
        sinceMs: sinceMs,
        recursive: true,
        limit: _kMaxCollectedItems - out.length,
        includeModifiedInSnippet: true,
        skipOversized: true,
      );
      out.addAll(res.items);
      skippedFiles += res.skipped;
      if (res.limitReached || out.length >= _kMaxCollectedItems) {
        AppLogger.info(
          _tag,
          'isolate collect truncated at $_kMaxCollectedItems items — '
          'remaining directories not scanned',
        );
      }
    }

    // Scan docs, temp, and common download/photo roots if they live under
    // the app sandbox (emulator) — real external storage is handled on main
    // isolate via path_provider + permission checks.
    scanDir(docsPath, 'file');
    scanDir(tempPath, 'file');

    // Scan potential download mirrors inside isolate-accessible paths
    // (best-effort; external storage needs permission on main isolate)
    try {
      final downloadMirrors = ['$docsPath/Downloads', '$tempPath/Downloads'];
      for (final pth in downloadMirrors) {
        if (out.length >= _kMaxCollectedItems) break;
        scanDir(pth, 'download');
      }
    } catch (e) {
      AppLogger.warn(_tag, 'isolate mirrors scan failed: $e');
    }

    if (skippedFiles > 0) {
      AppLogger.info(
        _tag,
        'isolate collect skipped $skippedFiles files (permission/access)',
      );
    }
    // J9: NDJSON single-string payload instead of thousands of JSON objects.
    // Every line is a complete JSON object (the cap applies to whole items), so
    // the last line can never be a truncated object.
    final sb = StringBuffer();
    for (final m in out) {
      sb.writeln(jsonEncode(m));
    }
    return {'ndjson': sb.toString(), 'skipped': skippedFiles};
  }

  Future<_RawScan> _collectAll(int? sinceMs) async {
    final files = await _collectFiles(sinceMs);
    final downloads = await _collectDownloads(sinceMs);
    final media = await _collectMediaStore(sinceMs);
    return _RawScan(<_RawLifeItem>[
      ...files.items,
      ...downloads.items,
      ...media.items,
    ], files.skipped + downloads.skipped + media.skipped);
  }

  // ── Store collectors (main isolate — may use permissions / channels) ─────

  Future<_RawScan> _collectFiles(int? sinceMs) async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      return await _scanDirectory(docs, 'file', sinceMs);
    } catch (e) {
      AppLogger.debug(_tag, 'collectFiles failed: $e');
      return _RawScan.empty;
    }
  }

  Future<_RawScan> _collectDownloads(int? sinceMs) async {
    try {
      // Downloads on Android often needs storage permission
      final hasPerm = await _ensurePermission(Permission.storage);
      if (!hasPerm) {
        // Try without permission — app sandbox may still have files
        AppLogger.debug(
          _tag,
          'Downloads: storage permission not granted, trying sandbox',
        );
      }
      final candidates = <Directory>[];
      try {
        final ext = await getExternalStorageDirectory();
        if (ext != null) candidates.add(ext);
      } catch (e, st) {
        AppLogger.warn(_tag, 'getExternalStorageDirectory failed: $e', e, st);
      }
      try {
        final dl = await getDownloadsDirectory();
        if (dl != null) candidates.add(dl);
      } catch (e, st) {
        AppLogger.warn(_tag, 'getDownloadsDirectory failed: $e', e, st);
      }
      try {
        final docs = await getApplicationDocumentsDirectory();
        candidates.add(Directory(join(docs.path, 'Downloads')));
      } catch (e, st) {
        AppLogger.warn(
          _tag,
          'getApplicationDocumentsDirectory failed: $e',
          e,
          st,
        );
      }

      // Missing directories are filtered inside the scan isolate, so no
      // main-isolate existsSync() probing here.
      final items = <_RawLifeItem>[];
      var skipped = 0;
      for (final dir in candidates) {
        final scan = await _scanDirectory(
          dir,
          'download',
          sinceMs,
          recursive: true,
          limit: 600,
        );
        items.addAll(scan.items);
        skipped += scan.skipped;
      }
      // Also try conventional external path via channel (best-effort)
      try {
        final extPath = await _channel.invokeMethod<String>('getDownloadsPath');
        if (extPath != null && extPath.isNotEmpty) {
          final scan = await _scanDirectory(
            Directory(extPath),
            'download',
            sinceMs,
            recursive: false,
            limit: 400,
          );
          items.addAll(scan.items);
          skipped += scan.skipped;
        }
      } catch (e, st) {
        AppLogger.warn(_tag, 'getDownloadsPath channel failed: $e', e, st);
      }
      return _RawScan(items, skipped);
    } catch (e) {
      AppLogger.debug(_tag, 'collectDownloads failed: $e');
      return _RawScan.empty;
    }
  }

  Future<_RawScan> _collectMediaStore(int? sinceMs) async {
    try {
      final needsPhoto = !kIsWeb && Platform.isAndroid;
      if (needsPhoto) {
        final granted = await _ensurePermission(
          Permission.photos,
        ).then((v) async => v || await _ensurePermission(Permission.storage));
        if (!granted) {
          AppLogger.debug(_tag, 'MediaStore permission denied — skipping');
          return _RawScan.empty;
        }
      }
      // Best-effort: ask host for MediaStore dump via platform channel.
      // If channel not implemented, fall back to directory scan.
      try {
        final raw = await _channel.invokeMethod<String>('queryMediaStore', {
          'sinceMs': sinceMs,
        });
        if (raw != null && raw.isNotEmpty) {
          // AQ29: Offload heavy list parsing to isolate
          final decoded = await Isolate.run(() => jsonDecode(raw) as List);
          return _RawScan(
            decoded.map((e) {
              final m = (e as Map).cast<String, dynamic>();
              return _RawLifeItem(
                type: (m['type'] as String?) ?? 'photo',
                title:
                    (m['title'] as String?) ??
                    (m['displayName'] as String?) ??
                    'photo',
                snippet:
                    (m['snippet'] as String?) ?? (m['path'] as String?) ?? '',
                ts: (m['ts'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
                uri: (m['uri'] as String?) ?? (m['path'] as String?) ?? '',
              );
            }).toList(),
            0,
          );
        }
      } catch (e) {
        AppLogger.debug(_tag, 'MediaStore channel not available: $e');
      }

      // Fallback: scan pictures directories
      final picsDirs = <Directory>[];
      try {
        final ext = await getExternalStorageDirectory();
        if (ext != null) {
          picsDirs.add(Directory(join(ext.path, 'Pictures')));
          picsDirs.add(Directory(join(ext.path, 'DCIM')));
          // Also try conventional /storage/emulated/0 style roots — the scan
          // isolate drops the ones that do not exist.
          const root = '/storage/emulated/0';
          picsDirs.add(Directory(join(root, 'DCIM')));
          picsDirs.add(Directory(join(root, 'Pictures')));
          picsDirs.add(Directory(join(root, 'Download')));
        }
      } catch (e, st) {
        AppLogger.warn(_tag, 'MediaStore dir probe failed: $e', e, st);
      }
      final items = <_RawLifeItem>[];
      var skipped = 0;
      for (final d in picsDirs) {
        final scan = await _scanDirectory(d, 'photo', sinceMs, limit: 500);
        items.addAll(scan.items);
        skipped += scan.skipped;
      }
      return _RawScan(items, skipped);
    } catch (e) {
      AppLogger.debug(_tag, 'collectMediaStore failed: $e');
      return _RawScan.empty;
    }
  }

  Future<List<_RawLifeItem>> _collectBrowserBookmarks(int? sinceMs) async {
    try {
      // BOOKMARKS_URI on Android requires com.android.browser.permission.READ_HISTORY_BOOKMARKS
      // Gracefully skip if not granted or on non-Android.
      if (kIsWeb || !Platform.isAndroid) return [];
      // No runtime permission constant for bookmarks — try channel and catch
      try {
        final raw = await _channel.invokeMethod<String>('queryBookmarks', {
          'sinceMs': sinceMs,
        });
        if (raw != null && raw.isNotEmpty) {
          // AQ29: Offload heavy list parsing to isolate
          final decoded = await Isolate.run(() => jsonDecode(raw) as List);
          return decoded.map((e) {
            final m = (e as Map).cast<String, dynamic>();
            return _RawLifeItem(
              type: 'bookmark',
              title: (m['title'] as String?) ?? 'Bookmark',
              snippet: (m['url'] as String?) ?? (m['snippet'] as String?) ?? '',
              ts: (m['ts'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
              uri: (m['url'] as String?) ?? (m['uri'] as String?) ?? '',
            );
          }).toList();
        }
      } catch (e) {
        AppLogger.debug(_tag, 'Browser bookmarks query skipped: $e');
      }
      return [];
    } catch (e) {
      AppLogger.debug(_tag, 'collectBrowserBookmarks failed: $e');
      return [];
    }
  }

  Future<List<_RawLifeItem>> _collectCalendar(int? sinceMs) async {
    try {
      if (kIsWeb) return [];
      final granted = await _ensurePermission(
        Permission.calendarFullAccess,
      ).then((v) async => v || await _ensurePermission(Permission.calendar));
      if (!granted) {
        AppLogger.debug(_tag, 'Calendar permission denied — skipping');
        return [];
      }
      try {
        final raw = await _channel.invokeMethod<String>('queryCalendar', {
          'sinceMs': sinceMs,
        });
        if (raw != null && raw.isNotEmpty) {
          // AQ29: Offload heavy list parsing to isolate
          final decoded = await Isolate.run(() => jsonDecode(raw) as List);
          return decoded.map((e) {
            final m = (e as Map).cast<String, dynamic>();
            return _RawLifeItem(
              type: 'calendar',
              title: (m['title'] as String?) ?? 'Event',
              snippet:
                  (m['description'] as String?) ??
                  (m['snippet'] as String?) ??
                  '${m['start'] ?? ''} ${m['location'] ?? ''}'.trim(),
              ts:
                  (m['ts'] as int?) ??
                  (m['startMs'] as int?) ??
                  DateTime.now().millisecondsSinceEpoch,
              uri:
                  (m['uri'] as String?) ??
                  'content://calendar/${m['id'] ?? ''}',
            );
          }).toList();
        }
      } catch (e) {
        AppLogger.debug(_tag, 'Calendar channel unavailable: $e');
      }
      return [];
    } catch (e) {
      AppLogger.debug(_tag, 'collectCalendar failed: $e');
      return [];
    }
  }

  Future<List<_RawLifeItem>> _collectContacts(int? sinceMs) async {
    try {
      if (kIsWeb) return [];
      final granted = await _ensurePermission(Permission.contacts);
      if (!granted) {
        AppLogger.debug(_tag, 'Contacts permission denied — skipping');
        return [];
      }
      try {
        final raw = await _channel.invokeMethod<String>('queryContacts', {
          'sinceMs': sinceMs,
        });
        if (raw != null && raw.isNotEmpty) {
          // AQ29: Offload heavy list parsing to isolate
          final decoded = await Isolate.run(() => jsonDecode(raw) as List);
          return decoded.map((e) {
            final m = (e as Map).cast<String, dynamic>();
            return _RawLifeItem(
              type: 'contact',
              title: (m['displayName'] as String?) ?? 'Contact',
              snippet: (m['phone'] as String?) ?? (m['email'] as String?) ?? '',
              ts: (m['ts'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
              uri:
                  (m['uri'] as String?) ??
                  'content://contacts/${m['id'] ?? ''}',
            );
          }).toList();
        }
      } catch (e) {
        AppLogger.debug(_tag, 'Contacts channel unavailable: $e');
      }
      return [];
    } catch (e) {
      AppLogger.debug(_tag, 'collectContacts failed: $e');
      return [];
    }
  }

  Future<List<_RawLifeItem>> _collectSms(int? sinceMs) async {
    try {
      if (kIsWeb || !Platform.isAndroid) return [];
      final granted = await _ensurePermission(Permission.sms);
      if (!granted) {
        AppLogger.debug(_tag, 'SMS permission denied — skipping');
        return [];
      }
      try {
        final raw = await _channel.invokeMethod<String>('querySms', {
          'sinceMs': sinceMs,
        });
        if (raw != null && raw.isNotEmpty) {
          // AQ29: Offload heavy list parsing to isolate
          final decoded = await Isolate.run(() => jsonDecode(raw) as List);
          return decoded.map((e) {
            final m = (e as Map).cast<String, dynamic>();
            final body = (m['body'] as String?) ?? '';
            final addr = (m['address'] as String?) ?? '';
            return _RawLifeItem(
              type: 'sms',
              title: addr.isNotEmpty ? 'SMS: $addr' : 'SMS',
              snippet: body.length > 220 ? '${body.substring(0, 220)}…' : body,
              ts:
                  (m['ts'] as int?) ??
                  (m['date'] as int?) ??
                  DateTime.now().millisecondsSinceEpoch,
              uri: (m['uri'] as String?) ?? 'content://sms/${m['id'] ?? ''}',
            );
          }).toList();
        }
      } catch (e) {
        AppLogger.debug(_tag, 'SMS channel unavailable: $e');
      }
      return [];
    } catch (e) {
      AppLogger.debug(_tag, 'collectSms failed: $e');
      return [];
    }
  }

  Future<List<_RawLifeItem>> _collectLongTermMemory(int? sinceMs) async {
    try {
      final all = await LongTermMemoryDb.getAllMemories();
      final out = <_RawLifeItem>[];
      for (final row in all) {
        final fact = (row['fact'] as String?) ?? '';
        if (fact.isEmpty) continue;
        final tsStr = (row['timestamp'] as String?) ?? '';
        final dt = DateTime.tryParse(tsStr) ?? DateTime.now();
        if (sinceMs != null && dt.millisecondsSinceEpoch <= sinceMs) continue;
        out.add(
          _RawLifeItem(
            type: 'memory',
            title: fact.length > 60 ? '${fact.substring(0, 60)}…' : fact,
            snippet: fact,
            ts: dt.millisecondsSinceEpoch,
            uri: 'memory://${fact.hashCode}',
          ),
        );
      }
      return out;
    } catch (e) {
      AppLogger.debug(_tag, 'collectLongTermMemory failed: $e');
      return [];
    }
  }

  Future<List<_RawLifeItem>> _collectLocation(int? sinceMs) async {
    try {
      if (kIsWeb) return [];
      final granted = await _ensurePermission(
        Permission.locationWhenInUse,
      ).then((v) async => v || await _ensurePermission(Permission.location));
      if (!granted) {
        AppLogger.debug(_tag, 'Location permission denied — skipping');
        return [];
      }
      try {
        final raw = await _channel.invokeMethod<String>(
          'queryLocationHistory',
          {'sinceMs': sinceMs},
        );
        if (raw != null && raw.isNotEmpty) {
          // AQ29: Offload heavy list parsing to isolate
          final decoded = await Isolate.run(() => jsonDecode(raw) as List);
          return decoded.map((e) {
            final m = (e as Map).cast<String, dynamic>();
            return _RawLifeItem(
              type: 'location',
              title: (m['name'] as String?) ?? 'Location',
              snippet:
                  (m['address'] as String?) ?? (m['snippet'] as String?) ?? '',
              ts: (m['ts'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
              uri:
                  (m['uri'] as String?) ??
                  'geo:${m['lat'] ?? 0},${m['lng'] ?? 0}',
            );
          }).toList();
        }
      } catch (e) {
        AppLogger.debug(_tag, 'Location channel unavailable: $e');
      }
      return [];
    } catch (e) {
      AppLogger.debug(_tag, 'collectLocation failed: $e');
      return [];
    }
  }

  Future<List<_RawLifeItem>> _collectNotifications(int? sinceMs) async {
    try {
      if (kIsWeb || !Platform.isAndroid) return [];
      // Notifications require Notification Listener access — no runtime
      // permission dialog, user must enable in settings. Probe via channel.
      final hasAccess = await _hasNotificationAccess();
      if (!hasAccess) {
        AppLogger.debug(_tag, 'Notification access not granted — skipping');
        return [];
      }
      try {
        final raw = await _channel.invokeMethod<String>('queryNotifications', {
          'sinceMs': sinceMs,
        });
        if (raw != null && raw.isNotEmpty) {
          // AQ29: Offload heavy list parsing to isolate
          final decoded = await Isolate.run(() => jsonDecode(raw) as List);
          return decoded.map((e) {
            final m = (e as Map).cast<String, dynamic>();
            return _RawLifeItem(
              type: 'notification',
              title: (m['title'] as String?) ?? 'Notification',
              snippet:
                  (m['text'] as String?) ?? (m['snippet'] as String?) ?? '',
              ts: (m['ts'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
              uri: (m['uri'] as String?) ?? 'notification://${m['id'] ?? ''}',
            );
          }).toList();
        }
      } catch (e) {
        AppLogger.debug(_tag, 'Notifications channel unavailable: $e');
      }
      return [];
    } catch (e) {
      AppLogger.debug(_tag, 'collectNotifications failed: $e');
      return [];
    }
  }

  Future<bool> _hasNotificationAccess() async {
    try {
      final v = await _channel.invokeMethod<bool>('hasNotificationAccess');
      return v ?? false;
    } catch (e, st) {
      AppLogger.warn(_tag, 'Failed to check notification access: $e', e, st);
      return false;
    }
  }

  /// Walks [dir] in a background isolate (J7) and maps the returned
  /// JSON-safe primitives into [_RawLifeItem]s on this isolate.
  ///
  /// Permission checks stay on the main isolate — this method never touches
  /// sqflite, PrefsCache, MethodChannel or any plugin from inside the isolate.
  Future<_RawScan> _scanDirectory(
    Directory dir,
    String type,
    int? sinceMs, {
    bool recursive = true,
    int limit = 800,
  }) async {
    try {
      final res = await Isolate.run(
        () => _isolateScanDir({
          'path': dir.path,
          'type': type,
          'sinceMs': sinceMs,
          'recursive': recursive,
          'limit': limit,
        }),
      );
      final map = res.cast<String, dynamic>();
      final raw = (map['items'] as List?) ?? const [];
      final items = <_RawLifeItem>[];
      for (final entry in raw) {
        final m = (entry as Map).cast<String, dynamic>();
        items.add(_RawLifeItem.fromJson(m));
      }
      if (map['skipped'] != null && map['skipped'] != 0) {
        AppLogger.debug(
          _tag,
          'scan ${dir.path} skipped ${map['skipped']} file(s)',
        );
      }
      return _RawScan(items, (map['skipped'] as int?) ?? 0);
    } catch (e, st) {
      AppLogger.debug(_tag, 'scan ${dir.path} failed: $e');
      AppLogger.debug(_tag, '$st');
      return _RawScan.empty;
    }
  }

  // ── Bulk insert ──────────────────────────────────────────────────────────

  Future<int> _bulkInsert(List<_RawLifeItem> items) async {
    if (items.isEmpty) return 0;
    final db = await _database;
    var inserted = 0;
    try {
      await db.transaction((txn) async {
        final batch = txn.batch();
        for (final it in items) {
          // Use INSERT OR REPLACE keyed by uri to allow incremental upserts.
          // For FTS5 there is no UNIQUE constraint, so we delete by uri first
          // then insert — done in batches of 400 to stay under sqlite limits.
          batch.delete(_table, where: 'uri = ?', whereArgs: [it.uri]);
        }
        await batch.commit(noResult: true, continueOnError: true);

        final batch2 = txn.batch();
        for (final it in items) {
          batch2.insert(_table, it.toDbMap());
        }
        await batch2.commit(noResult: true, continueOnError: true);
        inserted = items.length;
      });
    } catch (e) {
      AppLogger.error(_tag, 'bulkInsert transaction failed', e);
      // Fallback: row-by-row best-effort
      inserted = 0;
      for (final it in items) {
        try {
          await db.delete(_table, where: 'uri = ?', whereArgs: [it.uri]);
          await db.insert(_table, it.toDbMap());
          inserted++;
        } catch (e, st) {
          AppLogger.warn('LifeSearch', 'Caught: $e', e, st);
        }
      }
    }
    return inserted;
  }

  // ── Search ───────────────────────────────────────────────────────────────

  /// Unified search across all indexed stores.
  ///
  /// * [query] — free-text query, e.g. "that restaurant I looked at last Sunday"
  /// * [limit] — max hits (default 20)
  /// * [types] — optional filter by [LifeSearchType.name] values
  /// * [since]/[until] — optional time window; if null, temporal phrases in
  ///   [query] ("last Sunday", "yesterday") are parsed automatically.
  /// * [offset] — pagination offset
  ///
  /// Ranking: BM25 (via FTS5 `rank`) × `exp(-days/30)` time decay.
  /// Falls back to `LIKE '%term%'` OR search when FTS5 MATCH fails — same
  /// pattern as [LongTermMemoryDb.getRelevantContext].
  Future<List<LifeSearchResult>> search(
    String query, {
    int limit = 20,
    int offset = 0,
    List<String>? types,
    DateTime? since,
    DateTime? until,
  }) async {
    if (_disposed) return [];
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];
    try {
      final db = await _database;
      final isFts = await _checkIsFts();

      // Temporal hint extraction e.g. "last Sunday" → since/until window
      final temporal = _parseTemporalHint(trimmed);
      final effSince = since ?? temporal.since;
      final effUntil = until ?? temporal.until;

      // Build sanitized FTS query — same style as LongTermMemoryDb
      final words = trimmed
          .replaceAll(RegExp(r'[^\w\s]'), ' ')
          .split(RegExp(r'\s+'))
          .where((w) => w.length > 2)
          .toList();
      if (words.isEmpty) return [];

      final ftsQuery = words.map((w) => '$w*').join(' OR ');
      final likeClauses = words
          .map((_) => '(title LIKE ? OR snippet LIKE ?)')
          .join(' OR ');
      final likeArgs = <String>[];
      for (final w in words) {
        likeArgs.add('%$w%');
        likeArgs.add('%$w%');
      }

      final whereType = (types != null && types.isNotEmpty)
          ? ' AND type IN (${List.filled(types.length, '?').join(',')})'
          : '';
      final typeArgs = types ?? <String>[];

      // Time window SQL fragment (ts is INTEGER ms epoch)
      String timeFilter = '';
      final timeArgs = <int>[];
      if (effSince != null) {
        timeFilter += ' AND ts >= ?';
        timeArgs.add(effSince.millisecondsSinceEpoch);
      }
      if (effUntil != null) {
        timeFilter += ' AND ts <= ?';
        timeArgs.add(effUntil.millisecondsSinceEpoch);
      }

      List<Map<String, dynamic>> rows = [];

      if (isFts) {
        try {
          // FTS5 path: use `rank` BM25 column. rowid is implicit docid.
          final sql =
              '''
            SELECT rowid, type, title, snippet, uri, ts, rank as bm25Rank
            FROM $_table
            WHERE $_table MATCH ?$whereType$timeFilter
            ORDER BY rank
            LIMIT ? OFFSET ?
          ''';
          final args = <Object?>[
            ftsQuery,
            ...typeArgs,
            ...timeArgs,
            limit,
            offset,
          ];
          rows = await db.rawQuery(sql, args);
        } catch (e) {
          AppLogger.debug(_tag, 'FTS MATCH failed, falling back to LIKE: $e');
          rows = [];
        }
      }

      // LIKE fallback when FTS produced nothing or DB is non-FTS
      if (rows.isEmpty) {
        try {
          final sql = isFts
              ? '''
            SELECT rowid, type, title, snippet, uri, ts, 0 as bm25Rank
            FROM $_table
            WHERE ($likeClauses)$whereType$timeFilter
            ORDER BY ts DESC
            LIMIT ? OFFSET ?
          '''
              : '''
            SELECT id as rowid, type, title, snippet, uri, ts, 0 as bm25Rank
            FROM $_table
            WHERE ($likeClauses)$whereType$timeFilter
            ORDER BY ts DESC
            LIMIT ? OFFSET ?
          ''';
          final args = <Object?>[
            ...likeArgs,
            ...typeArgs,
            ...timeArgs,
            limit,
            offset,
          ];
          rows = await db.rawQuery(sql, args);
        } catch (e) {
          AppLogger.debug(_tag, 'LIKE fallback query failed: $e');
          return [];
        }
      }

      if (rows.isEmpty) return [];

      // ── BM25 + time-decay ranking: score = bm25Score * exp(-days/30) ──────
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final scored = <LifeSearchResult>[];
      for (final r in rows) {
        final ts = (r['ts'] as int?) ?? nowMs;
        final rawRank = (r['bm25Rank'] as num?)?.toDouble() ?? 0;
        // FTS5 rank is negative — more negative = more relevant. Invert.
        // LIKE fallback has rank 0, so synthesize a count-based relevance.
        double bm25Score;
        if (rawRank == 0) {
          // Count how many query words appear in title+snippet
          final hay = '${r['title'] ?? ''} ${r['snippet'] ?? ''}'.toLowerCase();
          var hits = 0;
          for (final w in words) {
            if (hay.contains(w.toLowerCase())) hits++;
          }
          bm25Score = hits > 0 ? hits.toDouble() : 0.5;
        } else {
          bm25Score = -rawRank;
          if (bm25Score <= 0) bm25Score = 0.1;
        }
        final days = (nowMs - ts) / (24 * 60 * 60 * 1000);
        final clampedDays = days.clamp(0, 3650).toDouble();
        final decay = math.exp(-clampedDays / 30.0);
        final score = bm25Score * decay;

        scored.add(
          LifeSearchResult.fromMap(r, score: score, bm25Rank: rawRank),
        );
      }

      // Final sort by decayed score descending — brings recent relevant hits up
      scored.sort((a, b) => b.score.compareTo(a.score));
      return scored;
    } catch (e, st) {
      AppLogger.error(_tag, 'search failed for "$query"', e, st);
      return [];
    }
  }

  /// Convenience: search with temporal NLP helper surfaced separately for UI.
  Future<List<LifeSearchResult>> searchWithTimeHint(
    String query, {
    int limit = 20,
  }) => search(query, limit: limit);

  // ── Opening a hit ────────────────────────────────────────────────────────

  /// Acts on a search hit according to [resolveOpenAction]:
  ///
  /// * local image / file → full-screen viewer (requires [context])
  /// * `http(s)` uri → `url_launcher` in the external browser
  /// * memory / content rows → no-op with a debug log
  ///
  /// Every platform path is defensive; failures are logged and, when a
  /// [context] is available, surfaced as a snackbar. Returns true when the hit
  /// was handled.
  Future<bool> openResult(
    LifeSearchResult result, {
    BuildContext? context,
  }) async {
    final action = resolveOpenAction(result);
    switch (action.kind) {
      case LifeSearchOpenKind.none:
        AppLogger.debug(
          _tag,
          'openResult: nothing to open for ${result.type} (${result.uri})',
        );
        return false;
      case LifeSearchOpenKind.webUrl:
        return _launchExternal(context, action);
      case LifeSearchOpenKind.localImage:
      case LifeSearchOpenKind.localFile:
        return _openLocalFile(action, result, context);
    }
  }

  Future<bool> _launchExternal(
    BuildContext? context,
    LifeSearchOpenAction action,
  ) async {
    // Resolved before any await so no BuildContext crosses an async gap.
    final messenger = _messengerFor(context);
    try {
      final uri = Uri.parse(action.location);
      if (!await canLaunchUrl(uri)) {
        AppLogger.warn(_tag, 'cannot launch ${action.location}');
        _notifyFailure(messenger, 'No app can open this link');
        return false;
      }
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) {
        AppLogger.warn(_tag, 'launchUrl returned false for ${action.location}');
        _notifyFailure(messenger, 'Could not open link');
      }
      return ok;
    } catch (e, st) {
      AppLogger.warn(_tag, 'launch failed for ${action.location}: $e', e, st);
      _notifyFailure(messenger, 'Could not open link');
      return false;
    }
  }

  Future<bool> _openLocalFile(
    LifeSearchOpenAction action,
    LifeSearchResult result,
    BuildContext? context,
  ) async {
    final messenger = _messengerFor(context);
    try {
      final file = File(action.location);
      if (!file.existsSync()) {
        AppLogger.warn(_tag, 'local file missing: ${action.location}');
        _notifyFailure(messenger, 'File is no longer available');
        return false;
      }
      if (context == null || !context.mounted) {
        AppLogger.debug(
          _tag,
          'openResult: no BuildContext — cannot present viewer for '
          '${action.location}',
        );
        return false;
      }
      final stat = file.statSync();
      final subtitle =
          '${DateTime.fromMillisecondsSinceEpoch(result.ts).toIso8601String()}'
          ' • ${stat.size} bytes';
      if (action.kind == LifeSearchOpenKind.localImage) {
        await _showImageViewer(context, file, action.label, subtitle);
      } else {
        await _showFileDetails(
          context,
          action.label,
          action.location,
          subtitle,
        );
      }
      return true;
    } catch (e, st) {
      AppLogger.warn(_tag, 'open local file failed: $e', e, st);
      _notifyFailure(messenger, 'Could not open file');
      return false;
    }
  }

  /// Captures the messenger while the context is still guaranteed mounted so it
  /// can be used after an await.
  ScaffoldMessengerState? _messengerFor(BuildContext? context) {
    if (context == null || !context.mounted) return null;
    try {
      return ScaffoldMessenger.of(context);
    } catch (e) {
      AppLogger.debug(_tag, 'ScaffoldMessenger unavailable: $e');
      return null;
    }
  }

  void _notifyFailure(ScaffoldMessengerState? messenger, String message) {
    try {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      AppLogger.debug(_tag, 'failure snackbar failed: $e');
    }
  }

  /// Full-screen pinch-zoom viewer, mirroring the pattern used by
  /// `memory_wall_page.dart` / `chat_bubble_renderer.dart`.
  Future<void> _showImageViewer(
    BuildContext context,
    File file,
    String label,
    String subtitle,
  ) async {
    try {
      await showDialog<void>(
        context: context,
        barrierColor: Colors.black,
        builder: (ctx) => Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 6,
                  child: Center(
                    child: Image.file(
                      file,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.broken_image_rounded,
                        color: Colors.white.withValues(alpha: 0.3),
                        size: 72,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: semanticIconButton(
                  label: 'Close image viewer',
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: Icon(
                    Icons.close_rounded,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 24,
                child: Column(
                  children: [
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.45),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e, st) {
      AppLogger.warn(_tag, 'image viewer failed: $e', e, st);
    }
  }

  /// Fallback for non-image local files — no external viewer dependency.
  Future<void> _showFileDetails(
    BuildContext context,
    String label,
    String location,
    String subtitle,
  ) async {
    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(location, style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e, st) {
      AppLogger.warn(_tag, 'file details dialog failed: $e', e, st);
    }
  }

  // ── Temporal NLP ─────────────────────────────────────────────────────────

  /// Thin delegate to [parseLifeSearchTemporalHint] (kept so existing callers
  /// inside the service stay unchanged).
  ({DateTime? since, DateTime? until}) _parseTemporalHint(String query) =>
      parseLifeSearchTemporalHint(query);

  // ── Maintenance helpers ──────────────────────────────────────────────────

  /// Total row count (fast).
  Future<int> count({String? type}) async {
    try {
      final db = await _database;
      final where = type != null ? 'WHERE type = ?' : '';
      final args = type != null ? [type] : <Object?>[];
      final res = await db.rawQuery(
        'SELECT COUNT(*) as c FROM $_table $where',
        args,
      );
      return (res.first['c'] as int?) ?? 0;
    } catch (e) {
      AppLogger.debug(_tag, 'count failed: $e');
      return 0;
    }
  }

  /// Delete a single row by its uri.
  Future<void> deleteByUri(String uri) async {
    try {
      final db = await _database;
      await db.delete(_table, where: 'uri = ?', whereArgs: [uri]);
    } catch (e) {
      AppLogger.debug(_tag, 'deleteByUri failed: $e');
    }
  }

  /// Delete all rows and reset watermark. Useful on logout / "clear history".
  Future<void> clearAll() async {
    try {
      final db = await _database;
      await db.delete(_table);
      await _setLastIndexedMs(0);
      _invalidateFtsCache();
      try {
        final prefs = PrefsCache.instance;
        await prefs.remove(_lastIndexedKey);
        await prefs.remove(_lastIndexCountKey);
        await prefs.remove(_lastSkippedKey);
        await prefs.setBool(_isIndexedKey, false);
      } catch (e) {
        AppLogger.debug(_tag, 'clearAll prefs reset failed: $e');
      }
      AppLogger.info(_tag, 'Cleared all life_search rows');
    } catch (e, st) {
      AppLogger.error(_tag, 'clearAll failed', e, st);
    }
  }

  /// Fetch most recent items without a query — for debugging / UI preview.
  Future<List<LifeSearchResult>> recent({int limit = 20, String? type}) async {
    try {
      final db = await _database;
      final where = type != null ? 'WHERE type = ?' : '';
      final args = <Object?>[?type, limit];
      final rows = await db.rawQuery(
        'SELECT rowid, type, title, snippet, uri, ts, 0 as bm25Rank FROM $_table $where ORDER BY ts DESC LIMIT ?',
        args,
      );
      return rows.map((r) => LifeSearchResult.fromMap(r)).toList();
    } catch (e) {
      AppLogger.debug(_tag, 'recent failed: $e');
      return [];
    }
  }

  /// Quick status for settings/debug UI.
  Future<Map<String, dynamic>> getStatus() async {
    try {
      final prefs = PrefsCache.instance;
      return {
        'count': await count(),
        'fts': _isFtsAtRuntime,
        'lastIndexedMs': prefs.getInt(_lastIndexedKey) ?? 0,
        'lastIndexCount': prefs.getInt(_lastIndexCountKey) ?? 0,
        'lastSkippedFiles': prefs.getInt(_lastSkippedKey) ?? 0,
        'indexedOnce': prefs.getBool(_isIndexedKey) ?? false,
        'disposed': _disposed,
      };
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  /// Retention maintenance: drops rows older than [keepDays], then — if the
  /// table is still bigger than [maxRows] — the oldest rows down to [maxRows].
  ///
  /// `VACUUM` is only attempted for the non-FTS (LIKE) table, where the FTS5
  /// shadow tables are not involved; guarded by try/catch either way.
  /// Returns the number of deleted rows.
  Future<int> prune({int keepDays = 180, int maxRows = 20000}) async {
    if (_disposed) return 0;
    try {
      final db = await _database;
      var deleted = 0;

      final cutoff = DateTime.now()
          .subtract(Duration(days: keepDays))
          .millisecondsSinceEpoch;
      deleted += await db.delete(_table, where: 'ts < ?', whereArgs: [cutoff]);

      final total =
          (await db.rawQuery('SELECT COUNT(*) as c FROM $_table')).first['c']
              as int? ??
          0;
      if (total > maxRows) {
        final excess = total - maxRows;
        deleted += await db.rawDelete(
          'DELETE FROM $_table WHERE rowid IN ('
          'SELECT rowid FROM $_table ORDER BY ts ASC, rowid ASC LIMIT ?)',
          [excess],
        );
      }

      if (deleted > 0) {
        if (await _checkIsFts()) {
          AppLogger.debug(_tag, 'prune skipped VACUUM for FTS table');
        } else {
          try {
            await db.execute('VACUUM');
          } catch (e, st) {
            AppLogger.debug(_tag, 'VACUUM after prune failed: $e', e, st);
          }
        }
        AppLogger.info(
          _tag,
          'Pruned $deleted of $total rows (keepDays=$keepDays, maxRows=$maxRows)',
        );
      }
      return deleted;
    } catch (e, st) {
      AppLogger.error(_tag, 'prune failed', e, st);
      return 0;
    }
  }

  /// Rebuild entirely from scratch (clear + full index). [clearAll] invalidates
  /// the cached FTS capability so the next probe re-runs against the new handle.
  Future<int> rebuild() async {
    await clearAll();
    return indexAll(incremental: false);
  }
}
