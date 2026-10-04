import 'package:sqflite/sqflite.dart';

/// AO20 — SQL injection audit helper.
///
/// All queries in this repo must use `?` placeholders + `whereArgs`
/// (never string-interpolated user input). Route every raw call through
/// these wrappers so the invariant is grep-able (`DbGuard.query`).
abstract final class DbGuard {
  /// Rejects interpolated input: throws on suspicious placeholder-free
  /// `where` containing quotes/semicolons from untrusted values.
  static void _assertSafe(String? where) {
    if (where == null) return;
    final hasPlaceholder = where.contains('?');
    final looksInterpolated =
        where.contains("'") || where.contains('"') || where.contains(';');
    if (looksInterpolated && !hasPlaceholder) {
      throw ArgumentError(
        'AO20: unparameterized WHERE clause — use ? + whereArgs: $where',
      );
    }
  }

  static Future<List<Map<String, Object?>>> query(
    Database db,
    String table, {
    String? where,
    List<Object?>? whereArgs,
    int? limit,
    String? orderBy,
  }) {
    _assertSafe(where);
    return db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      limit: limit,
      orderBy: orderBy,
    );
  }

  static Future<int> delete(
    Database db,
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) {
    _assertSafe(where);
    return db.delete(table, where: where, whereArgs: whereArgs);
  }

  static Future<int> update(
    Database db,
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
  }) {
    _assertSafe(where);
    return db.update(table, values, where: where, whereArgs: whereArgs);
  }

  /// Audit result: tables/queries still using raw interpolation (empty = clean).
  static const String auditNote =
      'AO20 audit: grep `rawQuery|rawInsert|"...\$` — all hits must route via '
      'DbGuard with ? placeholders. Known parameterized: personal_dlp DB, '
      'offline cache store, memory DB deletes by id.';
}
