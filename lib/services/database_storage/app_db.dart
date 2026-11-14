import 'dart:async';
import 'dart:math';
import 'dart:io' show File;
import 'package:anime_waifu/core/db_clock.dart';
import 'package:anime_waifu/core/secure_storage_service.dart';
import 'package:anime_waifu/core/security/secure_defaults.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:sqflite/sqflite.dart' as sqflite_plain;
import 'package:sqflite_sqlcipher/sqflite.dart' as sqlcipher;
import 'package:path/path.dart';

/// Universal SQLite service for the entire app.
///
/// Tables:
///   kv          — generic key-value store (String value, JSON-serialisable)
///   feature_stats — per-feature: usageCount, lastUsed, streakDays, bestScore, level, totalPlayed
///
/// Usage:
///   // Read
///   final val = await AppDB.instance.get('habit_water_count', defaultValue: '0');
///   // Write
///   await AppDB.instance.set('habit_water_count', '5');
///   // Feature stats
///   await AppDB.instance.recordUsage('pomodoro');
///   final stats = await AppDB.instance.featureStats('pomodoro');
///   await AppDB.instance.saveFeatureStats('quiz', level: 3, bestScore: 120, totalPlayed: 10);
class AppDB {
  AppDB._();
  static final AppDB instance = AppDB._();
  sqlcipher.Database? _db;

  Future<sqlcipher.Database> get _database async {
    final db = _db;
    if (db != null) return db;
    final opened = await _open();
    _db = opened;
    return opened;
  }

  static Future<void> _onCreate(sqlcipher.Database db, int version) async {
    await db.execute('''
      CREATE TABLE kv (
        key   TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE feature_stats (
        featureId   TEXT PRIMARY KEY,
        usageCount  INTEGER NOT NULL DEFAULT 0,
        lastUsed    INTEGER NOT NULL DEFAULT 0,
        streakDays  INTEGER NOT NULL DEFAULT 0,
        bestScore   INTEGER NOT NULL DEFAULT 0,
        level       INTEGER NOT NULL DEFAULT 1,
        totalPlayed INTEGER NOT NULL DEFAULT 0,
        extraJson   TEXT    NOT NULL DEFAULT '{}'
      )
    ''');
  }

  /// Opens (or creates and probes) the encrypted database.
  Future<sqlcipher.Database> _openEncrypted(String path, String key) async {
    final db = await sqlcipher.openDatabase(
      path,
      password: key,
      version: 1,
      onCreate: _onCreate,
    );
    // Probe: opening a plain (unencrypted) file with a key only fails on
    // first read (this is the query SQLCipher runs internally).
    await db.rawQuery('SELECT count(*) FROM sqlite_master');
    return db;
  }

  /// Creates kv / feature_stats if they do not exist yet.
  /// Plain files created before the encryption rollback may lack the schema.
  static Future<void> _ensureTables(dynamic db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS kv (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
    await db.execute('''
      CREATE TABLE IF NOT EXISTS feature_stats (
        featureId   TEXT PRIMARY KEY,
        usageCount  INTEGER NOT NULL DEFAULT 0,
        lastUsed    INTEGER NOT NULL DEFAULT 0,
        streakDays  INTEGER NOT NULL DEFAULT 0,
        bestScore   INTEGER NOT NULL DEFAULT 0,
        level       INTEGER NOT NULL DEFAULT 1,
        totalPlayed INTEGER NOT NULL DEFAULT 0,
        extraJson   TEXT    NOT NULL DEFAULT '{}'
      )
    ''');
  }

  static Future<List<Map<String, Object?>>> _safeQuery(
    dynamic db,
    String table,
  ) async {
    try {
      return List<Map<String, Object?>>.from(await db.query(table));
    } catch (_) {
      // Table missing or unreadable in an old schema — start with zero rows.
      return const [];
    }
  }

  Future<sqlcipher.Database> _open() async {
    final path = join(
      await sqflite_plain.getDatabasesPath(),
      'app_universal.db',
    );
    final encrypt = await SecureDefaults.getEncryptLocalDb();
    final key = encrypt ? await _encryptionKey() : null;

    if (key != null) {
      try {
        return await _openEncrypted(path, key);
      } on MissingPluginException catch (e, st) {
        AppLogger.warn(
          'AppDB',
          'SQLCipher plugin unavailable; using plain SQLite',
          e,
          st,
        );
      } catch (e, st) {
        AppLogger.warn(
          'AppDB',
          'Encrypted open failed ($e); attempting plain migration/recreate',
          e,
          st,
        );
        try {
          await _migratePlainToEncrypted(path, key);
          return await _openEncrypted(path, key);
        } catch (e2, st2) {
          AppLogger.warn(
            'AppDB',
            'Plain→encrypted migration failed ($e2); recreating encrypted database',
            e2,
            st2,
          );
          // Keep a forensic copy of the unusable file; never block startup on it.
          try {
            final source = File(path);
            final backup = File('$path.corrupt');
            if (await source.exists() && !await backup.exists()) {
              await source.copy(backup.path);
            }
          } catch (_) {
            // Best effort only.
          }
          try {
            await sqflite_plain.deleteDatabase(path);
          } catch (_) {
            // Best effort: database startup proceeds with a fresh file.
          }
          return await _openEncrypted(path, key);
        }
      }
    } else if (encrypt) {
      AppLogger.warn(
        'AppDB',
        'Encryption key unavailable (secure storage); opening database without encryption.',
      );
    }

    final db = await sqflite_plain.openDatabase(
      path,
      version: 1,
      onCreate: (db, version) => _onCreate(db, version),
    );
    await _ensureTables(db);
    return db;
  }

  /// SQLCipher key, generated once and kept in secure storage.
  /// Returns null when secure storage is unavailable (fail-open).
  Future<String?> _encryptionKey() async {
    try {
      final svc = SecureStorageService.instance;
      var key = await svc.read('app_db_encryption_key');
      if (key == null || key.isEmpty) {
        final bytes = List<int>.generate(
          32,
          (_) => Random.secure().nextInt(256),
        );
        key = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
        await svc.write('app_db_encryption_key', key);
      }
      return key;
    } catch (e, st) {
      AppLogger.error('AppDB', 'Could not load encryption key', e, st);
      return null;
    }
  }

  /// Copies kv + feature_stats from a plain database into an encrypted one.
  /// Tolerant of old plain files that lack either table.
  Future<void> _migratePlainToEncrypted(String path, String key) async {
    final plain = await sqflite_plain.openDatabase(path);
    final kvMaps = await _safeQuery(plain, 'kv');
    final statRows = await _safeQuery(plain, 'feature_stats');
    await plain.close();
    await deleteDatabaseByFile(path);
    final encrypted = await sqlcipher.openDatabase(
      path,
      password: key,
      version: 1,
      onCreate: _onCreate,
    );
    final batch = encrypted.batch();
    for (final row in kvMaps) {
      batch.insert(
        'kv',
        row,
        conflictAlgorithm: sqlcipher.ConflictAlgorithm.replace,
      );
    }
    for (final row in statRows) {
      batch.insert(
        'feature_stats',
        row,
        conflictAlgorithm: sqlcipher.ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
    await encrypted.close();
    AppLogger.info(
      'AppDB',
      'Migrated plain database to encrypted (SQLCipher); '
          'copied ${kvMaps.length} kv rows, ${statRows.length} feature rows.',
    );
  }

  Future<void> deleteDatabaseByFile(String path) async {
    await sqflite_plain.deleteDatabase(path);
  }

  // ── Key-Value ─────────────────────────────────────────────────────────────

  Future<String?> get(String key, {String? defaultValue}) async {
    final db = await _database;
    final rows = await db.query('kv', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return defaultValue;
    final val = rows.first['value'];
    return val?.toString() ?? defaultValue;
  }

  Future<int> getInt(String key, {int defaultValue = 0}) async {
    final v = await get(key, defaultValue: defaultValue.toString());
    return int.tryParse(v ?? '') ?? defaultValue;
  }

  Future<bool> getBool(String key, {bool defaultValue = false}) async {
    final v = await get(key, defaultValue: defaultValue ? '1' : '0');
    return v == '1';
  }

  Future<List<dynamic>> getList(String key) async {
    final v = await get(key, defaultValue: '[]');
    if (v == null) return [];
    try {
      final decoded = jsonDecode(v);
      return decoded is List ? decoded : [];
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[AppDB] getList decode failed: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> getMap(String key) async {
    final v = await get(key, defaultValue: '{}');
    if (v == null) return {};
    try {
      final decoded = jsonDecode(v);
      return decoded is Map<String, dynamic>
          ? decoded
          : (decoded is Map ? Map<String, dynamic>.from(decoded) : {});
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[AppDB] getMap decode failed: $e');
      return {};
    }
  }

  Future<void> set(String key, String value) async {
    final db = await _database;
    await db.insert('kv', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: sqlcipher.ConflictAlgorithm.replace);
  }

  Future<void> setInt(String key, int value) => set(key, value.toString());
  Future<void> setBool(String key, bool value) => set(key, value ? '1' : '0');
  Future<void> setList(String key, List<dynamic> value) =>
      set(key, jsonEncode(value));
  Future<void> setMap(String key, Map<String, dynamic> value) =>
      set(key, jsonEncode(value));

  Future<List<String>> getAllKeys() async {
    final db = await _database;
    final rows = await db.query('kv', columns: ['key']);
    return rows
        .map((row) => row['key'])
        .whereType<String>()
        .toList(growable: false);
  }

  Future<void> delete(String key) async {
    final db = await _database;
    await db.delete('kv', where: 'key = ?', whereArgs: [key]);
  }

  Future<void> increment(String key, {int by = 1}) async {
    final db = await _database;
    await db.rawInsert(
      '''
      INSERT INTO kv (key, value) VALUES (?, ?)
      ON CONFLICT(key) DO UPDATE SET
        value = CAST(COALESCE(kv.value, '0') AS INTEGER) + ?
      ''',
      [key, by.toString(), by],
    );
  }

  // ── Feature Stats ─────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> featureStats(String featureId) async {
    final db = await _database;
    final rows = await db.query(
      'feature_stats',
      where: 'featureId = ?',
      whereArgs: [featureId],
    );
    if (rows.isEmpty) {
      return {
        'featureId': featureId,
        'usageCount': 0,
        'lastUsed': 0,
        'streakDays': 0,
        'bestScore': 0,
        'level': 1,
        'totalPlayed': 0,
        'extraJson': <String, dynamic>{},
      };
    }
    final row = Map<String, dynamic>.from(rows.first);
    try {
      final rawExtra = row['extraJson'];
      if (rawExtra is String && rawExtra.isNotEmpty) {
        final decoded = jsonDecode(rawExtra);
        row['extraJson'] = decoded is Map
            ? Map<String, dynamic>.from(decoded)
            : <String, dynamic>{};
      } else {
        row['extraJson'] = <String, dynamic>{};
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[AppDB] featureStats extraJson decode failed: $e',
        );
      row['extraJson'] = <String, dynamic>{};
    }
    return row;
  }

  Future<void> saveFeatureStats(
    String featureId, {
    int? level,
    int? bestScore,
    int? totalPlayed,
    int? streakDays,
    Map<String, dynamic>? extra,
  }) async {
    final db = await _database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'feature_stats',
        where: 'featureId = ?',
        whereArgs: [featureId],
        limit: 1,
      );
      final current = rows.isEmpty ? <String, Object?>{} : rows.first;
      final currentExtra = <String, dynamic>{};
      try {
        final raw = current['extraJson']?.toString();
        if (raw != null && raw.isNotEmpty) {
          final decoded = jsonDecode(raw);
          if (decoded is Map) {
            currentExtra.addAll(Map<String, dynamic>.from(decoded));
          }
        }
      } catch (e, st) {
        AppLogger.warn(
          'AppDB',
          'Invalid feature stats JSON for $featureId',
          e,
          st,
        );
      }
      await txn.insert('feature_stats', {
        'featureId': featureId,
        'usageCount': (current['usageCount'] as num?)?.toInt() ?? 0,
        'lastUsed': DbClock.nowMsUtc(),
        'streakDays':
            streakDays ?? (current['streakDays'] as num?)?.toInt() ?? 0,
        'bestScore': bestScore ?? (current['bestScore'] as num?)?.toInt() ?? 0,
        'level': level ?? (current['level'] as num?)?.toInt() ?? 1,
        'totalPlayed':
            totalPlayed ?? (current['totalPlayed'] as num?)?.toInt() ?? 0,
        'extraJson': jsonEncode(extra ?? currentExtra),
      }, conflictAlgorithm: sqlcipher.ConflictAlgorithm.replace);
    });
  }

  /// Call on every screen open — increments usageCount, updates lastUsed, updates streak atomically.
  Future<void> recordUsage(String featureId) async {
    final db = await _database;
    final now = DbClock.nowMsUtc();
    await db.transaction((txn) async {
      final rows = await txn.query(
        'feature_stats',
        where: 'featureId = ?',
        whereArgs: [featureId],
        limit: 1,
      );
      final current = rows.isEmpty ? <String, Object?>{} : rows.first;
      final previousUsageAt = (current['lastUsed'] as num?)?.toInt() ?? 0;
      final currentStreak = (current['streakDays'] as num?)?.toInt() ?? 0;
      final nextStreak = DbClock.nextDailyStreak(
        currentStreakDays: currentStreak,
        previousUsageAtMs: previousUsageAt,
        currentUsageAtMs: now,
      );

      await txn.insert('feature_stats', {
        'featureId': featureId,
        'usageCount': ((current['usageCount'] as num?)?.toInt() ?? 0) + 1,
        'lastUsed': now,
        'streakDays': nextStreak,
        'bestScore': (current['bestScore'] as num?)?.toInt() ?? 0,
        'level': (current['level'] as num?)?.toInt() ?? 1,
        'totalPlayed': (current['totalPlayed'] as num?)?.toInt() ?? 0,
        'extraJson': current['extraJson']?.toString() ?? '{}',
      }, conflictAlgorithm: sqlcipher.ConflictAlgorithm.replace);
    });
  }

  Future<int> usageCount(String featureId) async {
    final s = await featureStats(featureId);
    return (s['usageCount'] as num?)?.toInt() ?? 0;
  }

  Future<int> streakDays(String featureId) async {
    final s = await featureStats(featureId);
    return (s['streakDays'] as num?)?.toInt() ?? 0;
  }

  /// Returns all feature stats sorted by usageCount desc — useful for dashboards.
  Future<List<Map<String, dynamic>>> allFeatureStats() async {
    final db = await _database;
    final rows = await db.query('feature_stats', orderBy: 'usageCount DESC');
    return rows.map((r) {
      final m = Map<String, dynamic>.from(r);
      try {
        final rawExtra = m['extraJson'];
        if (rawExtra is String && rawExtra.isNotEmpty) {
          final decoded = jsonDecode(rawExtra);
          m['extraJson'] = decoded is Map
              ? Map<String, dynamic>.from(decoded)
              : <String, dynamic>{};
        } else {
          m['extraJson'] = <String, dynamic>{};
        }
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug(
            'Auto',
            '[AppDB] allFeatureStats extraJson decode failed: $e',
          );
        m['extraJson'] = <String, dynamic>{};
      }
      return m;
    }).toList();
  }

  Future<void> resetFeature(String featureId) async {
    final db = await _database;
    await db.delete(
      'feature_stats',
      where: 'featureId = ?',
      whereArgs: [featureId],
    );
  }

  /// AL44: one-line DB health snapshot for the QA tools menu.
  Future<String> debugSummary() async {
    try {
      final db = await _database;
      final kvRows = await db.rawQuery('SELECT COUNT(*) AS c FROM kv');
      final statRows = await db.rawQuery(
        'SELECT COUNT(*) AS c FROM feature_stats',
      );
      final kv = (kvRows.first['c'] as int?) ?? 0;
      final stats = (statRows.first['c'] as int?) ?? 0;
      return 'kv=$kv rows, feature_stats=$stats rows';
    } catch (e, st) {
      AppLogger.warn('AppDB', 'debugSummary failed: $e', e, st);
      return 'unavailable ($e)';
    }
  }

  /// AL44: wipes ephemeral QA rows (usage counters), never identity data.
  Future<void> clearEphemeral() async {
    try {
      final db = await _database;
      await db.delete('feature_stats');
    } catch (e, st) {
      AppLogger.warn('AppDB', 'clearEphemeral failed: $e', e, st);
    }
  }

  /// AN4: full local wipe for logout — clears `kv` + `feature_stats` in one
  /// step of the [UserDataWipeService] single loop. Never throws.
  Future<void> clearAll() async {
    try {
      final db = await _database;
      await db.transaction((txn) async {
        await txn.delete('kv');
        await txn.delete('feature_stats');
      });
    } catch (e, st) {
      AppLogger.warn('AppDB', 'clearAll failed: $e', e, st);
    }
  }
}
