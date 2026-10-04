// lib/core/offline/offline_first_repository.dart
// AL7 / AL26 — Abstract offline-first repository using sqflite as L1 cache.
//
// Pattern:
//   1. Read from local SQLite cache first (fast, works offline).
//   2. Sync with remote Firestore in the background.
//   3. Write to local cache immediately; sync to remote when online.

import 'package:sqflite/sqflite.dart';
import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'OfflineFirstRepository';

/// Abstract base class for repositories that need offline-first behaviour.
///
/// Subclasses implement [tableName], [toMap], [fromMap], [idColumn], and
/// optionally override [syncToRemote] / [syncFromRemote].
///
/// Usage:
/// ```dart
/// class ChatRepository extends OfflineFirstRepository<ChatMessage> {
///   @override String get tableName => 'messages';
///   @override String get idColumn => 'id';
///   @override Map<String, dynamic> toMap(ChatMessage item) => item.toJson();
///   @override ChatMessage fromMap(Map<String, dynamic> map) =>
///     ChatMessage.fromJson(map);
/// }
/// ```
abstract class OfflineFirstRepository<T> {
  /// The SQLite table name for this repository.
  String get tableName;

  /// The primary-key column name (typically `'id'`).
  String get idColumn => 'id';

  /// Converts a domain object to a SQLite-compatible map.
  Map<String, dynamic> toMap(T item);

  /// Constructs a domain object from a SQLite row.
  T fromMap(Map<String, dynamic> map);

  Database? _db;

  /// Injects the SQLite database.  Call this during app bootstrap.
  void attachDatabase(Database db) => _db = db;

  Database get _database {
    assert(_db != null, 'attachDatabase() must be called before use');
    return _db!;
  }

  // ─── Local CRUD ───────────────────────────────────────────────────────────

  /// Inserts or replaces [item] in the local cache.
  Future<int> save(T item) async {
    try {
      return await _database.insert(
        tableName,
        toMap(item),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e, st) {
      AppLogger.error(_tag, 'save() failed for $tableName', e, st);
      rethrow;
    }
  }

  /// Inserts or replaces all [items] in a single transaction.
  Future<void> saveAll(List<T> items) async {
    try {
      await _database.transaction((txn) async {
        final batch = txn.batch();
        for (final item in items) {
          batch.insert(
            tableName,
            toMap(item),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
      });
    } catch (e, st) {
      AppLogger.error(_tag, 'saveAll() failed for $tableName', e, st);
      rethrow;
    }
  }

  /// Returns all rows from the local cache.
  Future<List<T>> getAll({String? orderBy, int? limit}) async {
    try {
      final rows = await _database.query(
        tableName,
        orderBy: orderBy,
        limit: limit,
      );
      return rows.map(fromMap).toList();
    } catch (e, st) {
      AppLogger.error(_tag, 'getAll() failed for $tableName', e, st);
      return [];
    }
  }

  /// Returns a single item by its [id], or [null] if not found.
  Future<T?> getById(dynamic id) async {
    try {
      final rows = await _database.query(
        tableName,
        where: '$idColumn = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return fromMap(rows.first);
    } catch (e, st) {
      AppLogger.error(_tag, 'getById($id) failed for $tableName', e, st);
      return null;
    }
  }

  /// Deletes the row with [id].
  Future<int> deleteById(dynamic id) async {
    try {
      return await _database.delete(
        tableName,
        where: '$idColumn = ?',
        whereArgs: [id],
      );
    } catch (e, st) {
      AppLogger.error(_tag, 'deleteById($id) failed for $tableName', e, st);
      return 0;
    }
  }

  /// Removes all rows from the local cache.
  Future<void> clearAll() async {
    try {
      await _database.delete(tableName);
      AppLogger.debug(_tag, 'Cleared table: $tableName');
    } catch (e, st) {
      AppLogger.error(_tag, 'clearAll() failed for $tableName', e, st);
    }
  }

  // ─── Remote sync hooks (override as needed) ───────────────────────────────

  /// Override to push local changes to Firestore / remote.
  Future<void> syncToRemote(T item) async {}

  /// Override to pull remote changes into the local cache.
  Future<void> syncFromRemote() async {}
}
