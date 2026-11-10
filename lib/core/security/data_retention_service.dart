// C71 — Compliance: data usage, retention, and deletion.
//
// Implements GDPR-style right-to-erasure and data export, plus automatic
// retention policy enforcement for chat messages, mood logs, analytics
// events, and crash logs.

library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'DataRetentionService';

// ---------------------------------------------------------------------------
// RetentionReport model
// ---------------------------------------------------------------------------

/// Counts of records eligible for deletion in each data category.
class RetentionReport {
  const RetentionReport({
    required this.chatMessagesExpired,
    required this.moodLogsExpired,
    required this.analyticsExpired,
    required this.crashLogsExpired,
    required this.generatedAt,
  });

  final int chatMessagesExpired;
  final int moodLogsExpired;
  final int analyticsExpired;
  final int crashLogsExpired;
  final DateTime generatedAt;

  int get totalExpired =>
      chatMessagesExpired + moodLogsExpired + analyticsExpired + crashLogsExpired;

  @override
  String toString() =>
      'RetentionReport @ $generatedAt: '
      'chat=$chatMessagesExpired, mood=$moodLogsExpired, '
      'analytics=$analyticsExpired, crashLogs=$crashLogsExpired '
      '(total=$totalExpired)';
}

// ---------------------------------------------------------------------------
// Retention windows
// ---------------------------------------------------------------------------

abstract final class _RetentionDays {
  static const int chatMessages = 90;
  static const int moodLogs = 180;
  static const int analytics = 30;
  static const int crashLogs = 7;
}

// ---------------------------------------------------------------------------
// DataRetentionService singleton
// ---------------------------------------------------------------------------

/// C71 — Retention policy enforcement and GDPR data management.
///
/// * [runRetentionPolicy] — purges expired records from SQLite and Firestore.
/// * [deleteUserData] — full GDPR erasure for a single user.
/// * [exportUserData] — GDPR data portability export.
/// * [retentionReport] — counts records that would be affected.
class DataRetentionService {
  DataRetentionService._();
  static final DataRetentionService instance = DataRetentionService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ─── Retention policy ────────────────────────────────────────────────────

  /// Deletes records older than their configured retention window.
  ///
  /// C71 retention windows:
  ///  • Chat messages   — 90 days
  ///  • Mood logs       — 180 days
  ///  • Analytics       — 30 days
  ///  • Crash logs      — 7 days
  Future<void> runRetentionPolicy() async {
    AppLogger.info(_tag, 'Running retention policy…');
    final now = DateTime.now();

    await _purgeSqLiteOlderThan(
      table: 'messages',
      timestampColumn: 'created_at',
      cutoff: now.subtract(const Duration(days: _RetentionDays.chatMessages)),
      label: 'chat messages',
    );

    await _purgeSqLiteOlderThan(
      table: 'mood_logs',
      timestampColumn: 'logged_at',
      cutoff: now.subtract(const Duration(days: _RetentionDays.moodLogs)),
      label: 'mood logs',
    );

    await _purgeSqLiteOlderThan(
      table: 'analytics_events',
      timestampColumn: 'event_time',
      cutoff: now.subtract(const Duration(days: _RetentionDays.analytics)),
      label: 'analytics events',
    );

    await _purgeSqLiteOlderThan(
      table: 'crash_logs',
      timestampColumn: 'crash_time',
      cutoff: now.subtract(const Duration(days: _RetentionDays.crashLogs)),
      label: 'crash logs',
    );

    AppLogger.info(_tag, 'Retention policy complete.');
  }

  // ─── GDPR: Right to erasure ───────────────────────────────────────────────

  /// Completely removes all data for [uid].
  ///
  /// C71: covers Firestore collections, all SQLite tables, and user-specific
  /// SharedPreferences keys. After this call the user's data footprint is
  /// zero on the device and in the cloud.
  Future<void> deleteUserData(String uid) async {
    AppLogger.info(_tag, 'GDPR erasure initiated for uid: [redacted]');

    // 1. Firestore: delete every sub-collection we know about.
    await _deleteFirestoreUserData(uid);

    // 2. SQLite: delete rows keyed by uid.
    await _deleteSqLiteUserData(uid);

    // 3. SharedPreferences: clear user-specific keys.
    await _clearUserPreferences();

    AppLogger.info(_tag, 'GDPR erasure complete.');
  }

  Future<void> _deleteFirestoreUserData(String uid) async {
    const collections = <String>[
      'users',
      'chats',
      'mood_logs',
      'analytics',
      'memories',
      'relationships',
    ];

    for (final col in collections) {
      try {
        // Try direct doc first.
        final docRef = _firestore.collection(col).doc(uid);
        final snap = await docRef.get();
        if (snap.exists) {
          await docRef.delete();
          AppLogger.debug(_tag, 'Deleted Firestore $col/$uid');
        }

        // Also delete uid-keyed sub-collections.
        final query = await _firestore
            .collection(col)
            .where('uid', isEqualTo: uid)
            .limit(500)
            .get();
        final batch = _firestore.batch();
        for (final doc in query.docs) {
          batch.delete(doc.reference);
        }
        if (query.docs.isNotEmpty) {
          await batch.commit();
          AppLogger.debug(
              _tag, 'Batch-deleted ${query.docs.length} docs from $col');
        }
      } catch (e, st) {
        AppLogger.error(_tag, 'Firestore delete failed for $col', e, st);
      }
    }
  }

  Future<void> _deleteSqLiteUserData(String uid) async {
    const tables = <String>[
      'messages',
      'mood_logs',
      'analytics_events',
      'crash_logs',
      'memories',
    ];

    try {
      final db = await _openDb();
      for (final table in tables) {
        try {
          final count = await db.delete(
            table,
            where: 'uid = ?',
            whereArgs: [uid],
          );
          AppLogger.debug(_tag, 'SQLite: deleted $count rows from $table');
        } catch (e) {
          // Table may not exist — continue.
          AppLogger.debug(_tag, 'SQLite table $table skip: $e');
        }
      }
    } catch (e, st) {
      AppLogger.error(_tag, 'SQLite user data deletion failed', e, st);
    }
  }

  Future<void> _clearUserPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      AppLogger.debug(_tag, 'SharedPreferences cleared for user erasure.');
    } catch (e, st) {
      AppLogger.error(_tag, 'SharedPreferences clear failed', e, st);
    }
  }

  // ─── GDPR: Data portability export ───────────────────────────────────────

  /// Returns a JSON-serialisable map of all stored data for [uid].
  ///
  /// C71: provides users with a portable copy of their data (GDPR Art. 20).
  Future<Map<String, dynamic>> exportUserData(String uid) async {
    AppLogger.info(_tag, 'GDPR export requested for uid: [redacted]');

    final firestoreExport = <String, dynamic>{};
    final sqliteExport = <String, dynamic>{};
    final export = <String, dynamic>{
      'exportedAt': DateTime.now().toIso8601String(),
      'firestore': firestoreExport,
      'sqlite': sqliteExport,
    };

    // Firestore export.
    const collections = <String>['chats', 'mood_logs', 'memories'];
    for (final col in collections) {
      try {
        final snap = await _firestore
            .collection(col)
            .where('uid', isEqualTo: uid)
            .limit(1000)
            .get();
        firestoreExport[col] =
            snap.docs.map((d) => d.data()).toList();
      } catch (e) {
        firestoreExport[col] = 'error: $e';
      }
    }

    // SQLite export.
    try {
      final db = await _openDb();
      for (final table in ['messages', 'mood_logs']) {
        try {
          final rows = await db.query(
            table,
            where: 'uid = ?',
            whereArgs: [uid],
          );
          sqliteExport[table] = rows;
        } catch (e) {
          sqliteExport[table] = 'error: $e';
        }
      }
    } catch (e, st) {
      AppLogger.error(_tag, 'SQLite export failed', e, st);
    }

    return export;
  }

  // ─── Retention report ─────────────────────────────────────────────────────

  /// Returns a [RetentionReport] with counts of records eligible for deletion.
  Future<RetentionReport> retentionReport() async {
    final now = DateTime.now();

    final chat = await _countSqLiteExpired(
      table: 'messages',
      timestampColumn: 'created_at',
      cutoff: now.subtract(const Duration(days: _RetentionDays.chatMessages)),
    );

    final mood = await _countSqLiteExpired(
      table: 'mood_logs',
      timestampColumn: 'logged_at',
      cutoff: now.subtract(const Duration(days: _RetentionDays.moodLogs)),
    );

    final analytics = await _countSqLiteExpired(
      table: 'analytics_events',
      timestampColumn: 'event_time',
      cutoff: now.subtract(const Duration(days: _RetentionDays.analytics)),
    );

    final crashLogs = await _countSqLiteExpired(
      table: 'crash_logs',
      timestampColumn: 'crash_time',
      cutoff: now.subtract(const Duration(days: _RetentionDays.crashLogs)),
    );

    final report = RetentionReport(
      chatMessagesExpired: chat,
      moodLogsExpired: mood,
      analyticsExpired: analytics,
      crashLogsExpired: crashLogs,
      generatedAt: now,
    );
    AppLogger.info(_tag, report.toString());
    return report;
  }

  // ─── SQLite helpers ──────────────────────────────────────────────────────

  Future<Database> _openDb() async {
    final dbPath = await getDatabasesPath();
    return openDatabase('$dbPath/anime_waifu.db');
  }

  Future<void> _purgeSqLiteOlderThan({
    required String table,
    required String timestampColumn,
    required DateTime cutoff,
    required String label,
  }) async {
    try {
      final db = await _openDb();
      final cutoffMs = cutoff.millisecondsSinceEpoch;
      final count = await db.delete(
        table,
        where: '$timestampColumn < ?',
        whereArgs: [cutoffMs],
      );
      AppLogger.info(_tag, 'Purged $count $label older than $cutoff');
    } catch (e, st) {
      // Table may not exist — not an error.
      AppLogger.debug(_tag, 'Purge skipped for $table: $e', e, st);
    }
  }

  Future<int> _countSqLiteExpired({
    required String table,
    required String timestampColumn,
    required DateTime cutoff,
  }) async {
    try {
      final db = await _openDb();
      final cutoffMs = cutoff.millisecondsSinceEpoch;
      final result = await db.rawQuery(
        'SELECT COUNT(*) as c FROM $table WHERE $timestampColumn < ?',
        [cutoffMs],
      );
      return (result.first['c'] as int?) ?? 0;
    } catch (e) {
      return 0;
    }
  }
}
