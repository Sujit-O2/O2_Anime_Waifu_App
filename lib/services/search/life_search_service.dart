import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';
import 'package:workmanager/workmanager.dart';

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
        await LifeSearchService.instance.indexAll(incremental: true);
        AppLogger.info(_tag, 'WorkManager incremental index completed');
      } catch (e, st) {
        AppLogger.error(_tag, 'WorkManager index failed', e, st);
        return false;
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

  double get daysAgo =>
      DateTime.now().difference(dateTime).inHours / 24.0;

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
  }) =>
      LifeSearchResult(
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
  static const String _isIndexedKey = 'life_search_indexed_once';

  Database? _db;
  Completer<Database>? _dbCompleter;
  bool _disposed = false;
  bool _indexing = false;

  static const MethodChannel _channel =
      MethodChannel('com.o2waifu/life_search');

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
          } catch (e, st) { AppLogger.warn('LifeSearch', 'Caught: $e', e, st); }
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
          } catch (e, st) { AppLogger.warn('LifeSearch', 'Caught: $e', e, st); }
        },
      );
    }
  }

  bool _isFtsAtRuntime = true;

  Future<bool> _checkIsFts() async {
    try {
      final db = await _database;
      final res = await db.rawQuery(
        "SELECT sql FROM sqlite_master WHERE type='table' AND name='$_table'",
      );
      if (res.isEmpty) return true;
      final sql = (res.first['sql'] as String?) ?? '';
      _isFtsAtRuntime = sql.toLowerCase().contains('fts5');
      return _isFtsAtRuntime;
    } catch (_) {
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
        if (permission == Permission.sms ||
            permission == Permission.contacts) {
          final s = await permission.status;
          if (s.isGranted || s.isLimited) return true;
          final r = await permission.request();
          return r.isGranted || r.isLimited;
        }
      }
      final status = await permission.status;
      if (status.isGranted || status.isLimited) return true;
      if (status.isPermanentlyDenied) {
        AppLogger.debug(_tag, 'Permission $permission permanently denied');
        return false;
      }
      final result = await permission.request();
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
  /// file-system / heavy parsing part runs in an isolate — DB writes stay on
  /// the main isolate because sqflite is not isolate-safe.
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

      final rawItems = runInIsolate
          ? await _collectInIsolate(sinceMs)
          : await _collectAll(sinceMs);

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
        AppLogger.info(_tag, 'indexAll: nothing new (incremental=$incremental)');
        return 0;
      }

      final inserted = await _bulkInsert(deduped);

      // Watermark: max ts seen
      final maxTs = deduped.map((e) => e.ts).reduce(math.max);
      await _setLastIndexedMs(maxTs);
      await _setLastIndexCount(inserted);

      try {
        final prefs = PrefsCache.instance;
        await prefs.setBool(_isIndexedKey, true);
      } catch (e) {
        AppLogger.debug(_tag, 'PrefsCache set indexed flag failed: $e');
      }

      AppLogger.info(
        _tag,
        'Indexed $inserted/${deduped.length} items in ${sw.elapsedMilliseconds}ms '
        '(fts=$_isFtsAtRuntime, since=${sinceMs != null ? DateTime.fromMillisecondsSinceEpoch(sinceMs).toIso8601String() : 'full'})',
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

  // ── Isolate collection ───────────────────────────────────────────────────

  Future<List<_RawLifeItem>> _collectInIsolate(int? sinceMs) async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final tmpDir = await getTemporaryDirectory();
      final payload = _IsolateCollectPayload(
        sinceMs: sinceMs,
        docsPath: docsDir.path,
        tempPath: tmpDir.path,
      );
      // Isolate.run is preferred over compute for clean Dart 3.x usage.
      final jsonList = await Isolate.run(
        () => _isolateCollect(payload.toJson()),
      );
      return (jsonList as List)
          .map((e) => _RawLifeItem.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    } catch (e, st) {
      AppLogger.warn(_tag, 'Isolate collect failed, falling back: $e');
      AppLogger.debug(_tag, '$st');
      return _collectAll(sinceMs);
    }
  }

  /// Pure, isolate-safe collector — must not touch sqflite, PrefsCache,
  /// MethodChannel or any plugin that needs platform binding.
  static List<Map<String, dynamic>> _isolateCollect(
    Map<String, dynamic> payload,
  ) {
    final sinceMs = payload['sinceMs'] as int?;
    final docsPath = payload['docsPath'] as String;
    final tempPath = payload['tempPath'] as String;
    final out = <Map<String, dynamic>>[];
    final since = sinceMs != null
        ? DateTime.fromMillisecondsSinceEpoch(sinceMs)
        : null;

    void scanDir(String path, String type) {
      try {
        final dir = Directory(path);
        if (!dir.existsSync()) return;
        final ents = dir.listSync(recursive: true, followLinks: false);
        for (final ent in ents) {
          if (ent is! File) continue;
          try {
            final stat = ent.statSync();
            if (since != null && stat.modified.isBefore(since)) continue;
            final name = ent.path.split(Platform.pathSeparator).last;
            if (name.startsWith('.')) continue;
            // Skip absurdly large binary logs
            if (stat.size > 50 * 1024 * 1024) continue;
            final ext = name.contains('.')
                ? name.split('.').last.toLowerCase()
                : '';
            final isImage = {
              'jpg',
              'jpeg',
              'png',
              'webp',
              'heic',
              'gif',
              'bmp'
            }.contains(ext);
            final isScreenshot = name.toLowerCase().contains('screenshot') ||
                ent.path.toLowerCase().contains('screenshot');
            final resolvedType = isScreenshot
                ? 'screenshot'
                : isImage
                    ? 'photo'
                    : type;
            out.add(_RawLifeItem(
              type: resolvedType,
              title: name,
              snippet:
                  '$resolvedType • ${ent.path} • ${stat.size} bytes • ${stat.modified.toIso8601String()}',
              ts: stat.modified.millisecondsSinceEpoch,
              uri: ent.uri.toString(),
            ).toJson());
            if (out.length > 1200) break;
          } catch (e, st) { AppLogger.warn('LifeSearch', 'Caught: $e', e, st); }
        }
      } catch (e, st) { AppLogger.warn('LifeSearch', 'Caught: $e', e, st); }
    }

    // Scan docs, temp, and common download/photo roots if they live under
    // the app sandbox (emulator) — real external storage is handled on main
    // isolate via path_provider + permission checks.
    scanDir(docsPath, 'file');
    scanDir(tempPath, 'file');

    // Scan potential download mirrors inside isolate-accessible paths
    // (best-effort; external storage needs permission on main isolate)
    try {
      final downloadMirrors = [
        '$docsPath/Downloads',
        '$tempPath/Downloads',
      ];
      for (final pth in downloadMirrors) {
        scanDir(pth, 'download');
      }
    } catch (e, st) { AppLogger.warn('LifeSearch', 'Caught: $e', e, st); }

    return out;
  }

  Future<List<_RawLifeItem>> _collectAll(int? sinceMs) async {
    final items = <_RawLifeItem>[];
    items.addAll(await _collectFiles(sinceMs));
    items.addAll(await _collectDownloads(sinceMs));
    items.addAll(await _collectMediaStore(sinceMs));
    return items;
  }

  // ── Store collectors (main isolate — may use permissions / channels) ─────

  Future<List<_RawLifeItem>> _collectFiles(int? sinceMs) async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      return await _scanDirectory(docs, 'file', sinceMs);
    } catch (e) {
      AppLogger.debug(_tag, 'collectFiles failed: $e');
      return [];
    }
  }

  Future<List<_RawLifeItem>> _collectDownloads(int? sinceMs) async {
    try {
      // Downloads on Android often needs storage permission
      final hasPerm = await _ensurePermission(Permission.storage);
      if (!hasPerm) {
        // Try without permission — app sandbox may still have files
        AppLogger.debug(_tag, 'Downloads: storage permission not granted, trying sandbox');
      }
      final candidates = <Directory>[];
      try {
        final ext = await getExternalStorageDirectory();
        if (ext != null) candidates.add(ext);
      } catch (e, st) { AppLogger.warn('LifeSearch', 'Caught: $e', e, st); }
      try {
        final dl = await getDownloadsDirectory();
        if (dl != null) candidates.add(dl);
      } catch (e, st) { AppLogger.warn('LifeSearch', 'Caught: $e', e, st); }
      try {
        final docs = await getApplicationDocumentsDirectory();
        candidates.add(Directory(join(docs.path, 'Downloads')));
      } catch (e, st) { AppLogger.warn('LifeSearch', 'Caught: $e', e, st); }

      final items = <_RawLifeItem>[];
      for (final dir in candidates) {
        if (!dir.existsSync()) continue;
        items.addAll(await _scanDirectory(dir, 'download', sinceMs, recursive: true, limit: 600));
      }
      // Also try conventional external path via channel (best-effort)
      try {
        final extPath = await _channel.invokeMethod<String>('getDownloadsPath');
        if (extPath != null && extPath.isNotEmpty) {
          final d = Directory(extPath);
          if (d.existsSync()) {
            items.addAll(await _scanDirectory(d, 'download', sinceMs, recursive: false, limit: 400));
          }
        }
      } catch (e, st) { AppLogger.warn('LifeSearch', 'Caught: $e', e, st); }
      return items;
    } catch (e) {
      AppLogger.debug(_tag, 'collectDownloads failed: $e');
      return [];
    }
  }

  Future<List<_RawLifeItem>> _collectMediaStore(int? sinceMs) async {
    try {
      final needsPhoto = !kIsWeb && Platform.isAndroid;
      if (needsPhoto) {
        final granted = await _ensurePermission(Permission.photos)
            .then((v) async => v || await _ensurePermission(Permission.storage));
        if (!granted) {
          AppLogger.debug(_tag, 'MediaStore permission denied — skipping');
          return [];
        }
      }
      // Best-effort: ask host for MediaStore dump via platform channel.
      // If channel not implemented, fall back to directory scan.
      try {
        final raw = await _channel.invokeMethod<String>(
          'queryMediaStore',
          {'sinceMs': sinceMs},
        );
        if (raw != null && raw.isNotEmpty) {
          // AQ29: Offload heavy list parsing to isolate
          final decoded = await Isolate.run(() => jsonDecode(raw) as List);
          return decoded.map((e) {
            final m = (e as Map).cast<String, dynamic>();
            return _RawLifeItem(
              type: (m['type'] as String?) ?? 'photo',
              title: (m['title'] as String?) ?? (m['displayName'] as String?) ?? 'photo',
              snippet: (m['snippet'] as String?) ?? (m['path'] as String?) ?? '',
              ts: (m['ts'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
              uri: (m['uri'] as String?) ?? (m['path'] as String?) ?? '',
            );
          }).toList();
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
          // Walk up to /storage/emulated/0 style roots if accessible
          final root = Directory('/storage/emulated/0');
          if (root.existsSync()) {
            picsDirs.add(Directory(join(root.path, 'DCIM')));
            picsDirs.add(Directory(join(root.path, 'Pictures')));
            picsDirs.add(Directory(join(root.path, 'Download')));
          }
        }
      } catch (e, st) { AppLogger.warn('LifeSearch', 'Caught: $e', e, st); }
      final items = <_RawLifeItem>[];
      for (final d in picsDirs) {
        if (!d.existsSync()) continue;
        try {
          items.addAll(await _scanDirectory(d, 'photo', sinceMs, limit: 500));
        } catch (e, st) { AppLogger.warn('LifeSearch', 'Caught: $e', e, st); }
      }
      return items;
    } catch (e) {
      AppLogger.debug(_tag, 'collectMediaStore failed: $e');
      return [];
    }
  }

  Future<List<_RawLifeItem>> _collectBrowserBookmarks(int? sinceMs) async {
    try {
      // BOOKMARKS_URI on Android requires com.android.browser.permission.READ_HISTORY_BOOKMARKS
      // Gracefully skip if not granted or on non-Android.
      if (kIsWeb || !Platform.isAndroid) return [];
      // No runtime permission constant for bookmarks — try channel and catch
      try {
        final raw = await _channel.invokeMethod<String>(
          'queryBookmarks',
          {'sinceMs': sinceMs},
        );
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
      final granted = await _ensurePermission(Permission.calendarFullAccess)
          .then((v) async => v || await _ensurePermission(Permission.calendar));
      if (!granted) {
        AppLogger.debug(_tag, 'Calendar permission denied — skipping');
        return [];
      }
      try {
        final raw = await _channel.invokeMethod<String>(
          'queryCalendar',
          {'sinceMs': sinceMs},
        );
        if (raw != null && raw.isNotEmpty) {
          // AQ29: Offload heavy list parsing to isolate
          final decoded = await Isolate.run(() => jsonDecode(raw) as List);
          return decoded.map((e) {
            final m = (e as Map).cast<String, dynamic>();
            return _RawLifeItem(
              type: 'calendar',
              title: (m['title'] as String?) ?? 'Event',
              snippet: (m['description'] as String?) ??
                  (m['snippet'] as String?) ??
                  '${m['start'] ?? ''} ${m['location'] ?? ''}'.trim(),
              ts: (m['ts'] as int?) ??
                  (m['startMs'] as int?) ??
                  DateTime.now().millisecondsSinceEpoch,
              uri: (m['uri'] as String?) ?? 'content://calendar/${m['id'] ?? ''}',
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
        final raw = await _channel.invokeMethod<String>(
          'queryContacts',
          {'sinceMs': sinceMs},
        );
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
              uri: (m['uri'] as String?) ?? 'content://contacts/${m['id'] ?? ''}',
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
        final raw = await _channel.invokeMethod<String>(
          'querySms',
          {'sinceMs': sinceMs},
        );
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
              ts: (m['ts'] as int?) ??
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
        out.add(_RawLifeItem(
          type: 'memory',
          title: fact.length > 60 ? '${fact.substring(0, 60)}…' : fact,
          snippet: fact,
          ts: dt.millisecondsSinceEpoch,
          uri: 'memory://${fact.hashCode}',
        ));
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
      final granted = await _ensurePermission(Permission.locationWhenInUse)
          .then((v) async => v || await _ensurePermission(Permission.location));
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
              snippet: (m['address'] as String?) ?? (m['snippet'] as String?) ?? '',
              ts: (m['ts'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
              uri: (m['uri'] as String?) ?? 'geo:${m['lat'] ?? 0},${m['lng'] ?? 0}',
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
        final raw = await _channel.invokeMethod<String>(
          'queryNotifications',
          {'sinceMs': sinceMs},
        );
        if (raw != null && raw.isNotEmpty) {
          // AQ29: Offload heavy list parsing to isolate
          final decoded = await Isolate.run(() => jsonDecode(raw) as List);
          return decoded.map((e) {
            final m = (e as Map).cast<String, dynamic>();
            return _RawLifeItem(
              type: 'notification',
              title: (m['title'] as String?) ?? 'Notification',
              snippet: (m['text'] as String?) ?? (m['snippet'] as String?) ?? '',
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
    } catch (_) {
      return false;
    }
  }

  Future<List<_RawLifeItem>> _scanDirectory(
    Directory dir,
    String type,
    int? sinceMs, {
    bool recursive = true,
    int limit = 800,
  }) async {
    final out = <_RawLifeItem>[];
    try {
      if (!dir.existsSync()) return out;
      final since = sinceMs != null
          ? DateTime.fromMillisecondsSinceEpoch(sinceMs)
          : null;
      final ents = dir.listSync(recursive: recursive, followLinks: false);
      for (final ent in ents) {
        if (ent is! File) continue;
        try {
          final stat = ent.statSync();
          if (since != null && stat.modified.isBefore(since)) continue;
          final name = ent.path.split(Platform.pathSeparator).last;
          if (name.startsWith('.')) continue;
          final isScreenshot = name.toLowerCase().contains('screenshot') ||
              ent.path.toLowerCase().contains('screenshot');
          final resolvedType = isScreenshot ? 'screenshot' : type;
          out.add(_RawLifeItem(
            type: resolvedType,
            title: name,
            snippet: '$resolvedType • ${ent.path} • ${stat.size} bytes',
            ts: stat.modified.millisecondsSinceEpoch,
            uri: ent.uri.toString(),
          ));
          if (out.length >= limit) break;
        } catch (e, st) { AppLogger.warn('LifeSearch', 'Caught: $e', e, st); }
      }
    } catch (e) {
      AppLogger.debug(_tag, 'scan ${dir.path} failed: $e');
    }
    return out;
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
        } catch (e, st) { AppLogger.warn('LifeSearch', 'Caught: $e', e, st); }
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
      final likeClauses = words.map((_) => '(title LIKE ? OR snippet LIKE ?)').join(' OR ');
      final likeArgs = <String>[];
      for (final w in words) {
        likeArgs.add('%$w%');
        likeArgs.add('%$w%');
      }

      final whereType =
          (types != null && types.isNotEmpty) ? ' AND type IN (${List.filled(types.length, '?').join(',')})' : '';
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
          final sql = '''
            SELECT rowid, type, title, snippet, uri, ts, rank as bm25Rank
            FROM $_table
            WHERE $_table MATCH ?$whereType$timeFilter
            ORDER BY rank
            LIMIT ? OFFSET ?
          ''';
          final args = <Object?>[ftsQuery, ...typeArgs, ...timeArgs, limit, offset];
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
          final args = <Object?>[...likeArgs, ...typeArgs, ...timeArgs, limit, offset];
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

        scored.add(LifeSearchResult.fromMap(
          r,
          score: score,
          bm25Rank: rawRank,
        ));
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
  }) =>
      search(query, limit: limit);

  // ── Temporal NLP ─────────────────────────────────────────────────────────

  ({DateTime? since, DateTime? until}) _parseTemporalHint(String query) {
    final q = query.toLowerCase();
    final now = DateTime.now();
    DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
    DateTime endOfDay(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

    // "today" / "yesterday"
    if (q.contains('today')) {
      return (since: startOfDay(now), until: endOfDay(now));
    }
    if (q.contains('yesterday')) {
      final y = now.subtract(const Duration(days: 1));
      return (since: startOfDay(y), until: endOfDay(y));
    }

    // "last Sunday" etc — find most recent past weekday
    const weekdayNames = {
      'monday': DateTime.monday,
      'tuesday': DateTime.tuesday,
      'wednesday': DateTime.wednesday,
      'thursday': DateTime.thursday,
      'friday': DateTime.friday,
      'saturday': DateTime.saturday,
      'sunday': DateTime.sunday,
    };
    for (final entry in weekdayNames.entries) {
      if (q.contains('last ${entry.key}') || q.contains(entry.key)) {
        final target = entry.value;
        var d = now.subtract(const Duration(days: 1));
        while (d.weekday != target) {
          d = d.subtract(const Duration(days: 1));
        }
        // "last Sunday" when today is Sunday should mean 7 days ago
        if (q.contains('last ${entry.key}') && d.difference(startOfDay(now)).inDays == 0) {
          d = d.subtract(const Duration(days: 7));
        }
        // If query says just "sunday" without last, treat as that most recent Sunday
        return (since: startOfDay(d), until: endOfDay(d));
      }
    }

    // "last week" / "this week" / "last month"
    if (q.contains('last week')) {
      final weekAgo = now.subtract(const Duration(days: 7));
      return (since: startOfDay(weekAgo), until: endOfDay(now));
    }
    if (q.contains('this week')) {
      final monday = now.subtract(Duration(days: now.weekday - 1));
      return (since: startOfDay(monday), until: endOfDay(now));
    }
    if (q.contains('last month')) {
      final m = DateTime(now.year, now.month - 1, 1);
      final end = DateTime(now.year, now.month, 0);
      return (since: startOfDay(m), until: endOfDay(end));
    }
    if (q.contains('last 7 days') || q.contains('past week')) {
      return (since: startOfDay(now.subtract(const Duration(days: 7))), until: endOfDay(now));
    }
    if (q.contains('last 30 days') || q.contains('past month')) {
      return (since: startOfDay(now.subtract(const Duration(days: 30))), until: endOfDay(now));
    }

    return (since: null, until: null);
  }

  // ── Maintenance helpers ──────────────────────────────────────────────────

  /// Total row count (fast).
  Future<int> count({String? type}) async {
    try {
      final db = await _database;
      final where = type != null ? 'WHERE type = ?' : '';
      final args = type != null ? [type] : <Object?>[];
      final res = await db.rawQuery('SELECT COUNT(*) as c FROM $_table $where', args);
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
      try {
        final prefs = PrefsCache.instance;
        await prefs.remove(_lastIndexedKey);
        await prefs.remove(_lastIndexCountKey);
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
        'indexedOnce': prefs.getBool(_isIndexedKey) ?? false,
        'disposed': _disposed,
      };
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  /// Rebuild entirely from scratch (clear + full index).
  Future<int> rebuild() async {
    await clearAll();
    return indexAll(incremental: false);
  }
}
