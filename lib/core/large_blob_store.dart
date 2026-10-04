import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:anime_waifu/core/db_clock.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// SQLite-backed store for large string/JSON blobs (#299).
///
/// Android's SharedPreferences implementation keeps the whole XML file in
/// memory and enforces a ~1 MB per-value limit (`TransactionTooLarge` /
/// truncated reads). Anything unbounded (histories, large JSON) must go
/// here instead of `SharedPreferences`.
///
/// Thin key-value table — TEXT values have no 1 MB cap in SQLite:
/// ```sql
/// CREATE TABLE large_blobs (
///   key TEXT PRIMARY KEY,
///   value TEXT NOT NULL,
///   updated_at INTEGER NOT NULL
/// )
/// ```
///
/// All methods degrade gracefully (return null / no-op with a debug log)
/// when SQLite is unavailable (unit tests without the sqflite plugin, web,
/// corrupted DB) so callers can fall back to SharedPreferences legacy keys.
class LargeBlobStore {
  LargeBlobStore._();
  static final LargeBlobStore instance = LargeBlobStore._();

  static const String _dbName = 'o2_large_blobs.db';
  static const String _table = 'large_blobs';
  static const int _dbVersion = 1;

  /// AN1/AN4: large-blob keys holding user data, wiped on logout by
  /// [UserDataWipeService] (single loop over SQLite + prefs).
  static const List<String> logoutWipeKeys = <String>[
    'personality_evolution_v1',
    'emotional_memories_v1',
    'conversation_threads_v1',
    'rag_index_v1',
  ];

  Database? _db;
  Future<Database>? _openFuture;

  /// In-memory override used by unit tests to bypass the sqflite plugin.
  /// When non-null, [read]/[write]/[delete]/[contains] use it exclusively.
  /// Production code must leave this null.
  @visibleForTesting
  static Map<String, String>? testMemoryOverride;

  Future<Database?> _databaseOrNull() async {
    if (testMemoryOverride != null) return null;
    if (_db != null) return _db;
    _openFuture ??= _open();
    try {
      _db = await _openFuture;
      return _db;
    } on TimeoutException catch (e, st) {
      AppLogger.warn(
        'LargeBlobStore',
        'open timed out, caller should use prefs fallback: $e',
      );
      if (kDebugMode) {
        AppLogger.debug(
          'Auto',
          '[LargeBlobStore] open failed, caller should use prefs fallback: $e',
        );
      }
      _openFuture = null;
      return null;
    } catch (e, st) {
      AppLogger.warn(
        'LargeBlobStore',
        'open failed, caller should use prefs fallback: $e',
      );
      if (kDebugMode) {
        AppLogger.debug(
          'Auto',
          '[LargeBlobStore] open failed, caller should use prefs fallback: $e',
        );
      }
      _openFuture = null;
      return null;
    }
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE $_table ('
          'key TEXT PRIMARY KEY, '
          'value TEXT NOT NULL, '
          'updated_at INTEGER NOT NULL'
          ')',
        );
      },
    );
  }

  /// Reads the blob for [key], or null when absent / unavailable.
  Future<String?> read(String key) async {
    final mem = testMemoryOverride;
    if (mem != null) return mem[key];
    try {
      final db = await _databaseOrNull();
      if (db == null) return null;
      final rows = await db.query(
        _table,
        columns: const ['value'],
        where: 'key = ?',
        whereArgs: [key],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return rows.first['value'] as String?;
    } on TimeoutException catch (e, st) {
      AppLogger.warn('LargeBlobStore', 'read $key timed out: $e');
      if (kDebugMode) {
        AppLogger.debug('Auto', '[LargeBlobStore] read $key failed: $e');
      }
      return null;
    } catch (e, st) {
      AppLogger.warn('LargeBlobStore', 'read $key failed: $e');
      if (kDebugMode) {
        AppLogger.debug('Auto', '[LargeBlobStore] read $key failed: $e');
      }
      return null;
    }
  }

  /// Writes [value] for [key] (insert-or-replace).
  Future<void> write(String key, String value) async {
    final mem = testMemoryOverride;
    if (mem != null) {
      mem[key] = value;
      return;
    }
    final db = await _databaseOrNull();
    if (db == null) {
      throw StateError('LargeBlobStore unavailable (no SQLite handle)');
    }
    await db.insert(_table, {
      'key': key,
      'value': value,
      'updated_at': DbClock.nowMsUtc(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Deletes the blob for [key] if present.
  Future<void> delete(String key) async {
    final mem = testMemoryOverride;
    if (mem != null) {
      mem.remove(key);
      return;
    }
    try {
      final db = await _databaseOrNull();
      if (db == null) return;
      await db.delete(_table, where: 'key = ?', whereArgs: [key]);
    } on TimeoutException catch (e, st) {
      AppLogger.warn('LargeBlobStore', 'delete $key timed out: $e');
      if (kDebugMode) {
        AppLogger.debug('Auto', '[LargeBlobStore] delete $key failed: $e');
      }
    } catch (e, st) {
      AppLogger.warn('LargeBlobStore', 'delete $key failed: $e');
      if (kDebugMode) {
        AppLogger.debug('Auto', '[LargeBlobStore] delete $key failed: $e');
      }
    }
  }

  /// Whether a blob exists for [key].
  Future<bool> contains(String key) async {
    final mem = testMemoryOverride;
    if (mem != null) return mem.containsKey(key);
    try {
      final db = await _databaseOrNull();
      if (db == null) return false;
      final rows = await db.query(
        _table,
        columns: const ['key'],
        where: 'key = ?',
        whereArgs: [key],
        limit: 1,
      );
      return rows.isNotEmpty;
    } on TimeoutException catch (e, st) {
      AppLogger.warn('LargeBlobStore', 'contains $key timed out: $e');
      if (kDebugMode) {
        AppLogger.debug('Auto', '[LargeBlobStore] contains $key failed: $e');
      }
      return false;
    } catch (e, st) {
      AppLogger.warn('LargeBlobStore', 'contains $key failed: $e');
      if (kDebugMode) {
        AppLogger.debug('Auto', '[LargeBlobStore] contains $key failed: $e');
      }
      return false;
    }
  }

  /// Closes the database handle. Call on app shutdown / in tests.
  Future<void> close() async {
    try {
      await _db?.close();
    } on TimeoutException catch (e, st) {
      AppLogger.warn('LargeBlobStore', 'close timed out: $e');
      if (kDebugMode) {
        AppLogger.debug('Auto', '[LargeBlobStore] close failed: $e');
      }
    } catch (e, st) {
      AppLogger.warn('LargeBlobStore', 'close failed: $e');
      if (kDebugMode) {
        AppLogger.debug('Auto', '[LargeBlobStore] close failed: $e');
      }
    } finally {
      _db = null;
      _openFuture = null;
    }
  }

  /// Resets cached handles and test overrides. Test-only.
  @visibleForTesting
  Future<void> resetForTest() async {
    try {
      await _db?.close();
    } catch (e, st) {
      AppLogger.warn('LargeBlobStore', 'resetForTest close failed: $e');
    }
    _db = null;
    _openFuture = null;
    testMemoryOverride = null;
  }
}
