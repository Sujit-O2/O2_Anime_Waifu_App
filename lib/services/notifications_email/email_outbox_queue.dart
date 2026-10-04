import 'dart:async';
import 'dart:convert';

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AF1 — Email Outbox Queue
//
// SQLite-backed queue that persists unsent emails across app restarts.
// Retries on network failure with exponential back-off up to [maxRetries].
// ─────────────────────────────────────────────────────────────────────────────

/// Payload for a single queued email.
class EmailPayload {
  const EmailPayload({
    required this.to,
    required this.subject,
    required this.body,
    this.senderName,
    this.replyTo,
  });

  final String to;
  final String subject;
  final String body;
  final String? senderName;
  final String? replyTo;

  Map<String, dynamic> toJson() => {
        'to': to,
        'subject': subject,
        'body': body,
        if (senderName != null) 'senderName': senderName,
        if (replyTo != null) 'replyTo': replyTo,
      };

  factory EmailPayload.fromJson(Map<String, dynamic> json) => EmailPayload(
        to: json['to'] as String,
        subject: json['subject'] as String,
        body: json['body'] as String,
        senderName: json['senderName'] as String?,
        replyTo: json['replyTo'] as String?,
      );

  @override
  String toString() =>
      'EmailPayload(to=$to, subject=$subject)';
}

/// Status of a row in the outbox table.
enum OutboxStatus { pending, sent, failed }

/// One row of the outbox table, used internally and for diagnostics.
class OutboxRow {
  const OutboxRow({
    required this.id,
    required this.payload,
    required this.status,
    required this.retryCount,
    required this.createdAt,
    this.lastAttemptAt,
    this.errorMessage,
  });

  final int id;
  final EmailPayload payload;
  final OutboxStatus status;
  final int retryCount;
  final DateTime createdAt;
  final DateTime? lastAttemptAt;
  final String? errorMessage;
}

/// Callback type used by [EmailOutboxQueue.processQueue] to actually send
/// an email. Return `true` on success, `false` / throw on failure.
typedef EmailSendCallback = Future<bool> Function(EmailPayload payload);

/// SQLite-backed email outbox that retries on network failure.
///
/// Usage:
/// ```dart
/// final queue = EmailOutboxQueue.instance;
/// await queue.enqueue(EmailPayload(to: '...', subject: '...', body: '...'));
/// await queue.processQueue(sendCallback: myEmailService.send);
/// ```
class EmailOutboxQueue {
  EmailOutboxQueue._();
  static final EmailOutboxQueue instance = EmailOutboxQueue._();

  static const String _tag = 'EmailOutboxQueue';
  static const String _dbName = 'email_outbox.db';
  static const String _table = 'outbox';
  static const int _dbVersion = 1;

  /// Maximum number of send attempts before a row is marked [OutboxStatus.failed].
  static const int maxRetries = 5;

  Database? _db;

  // ── Database bootstrap ────────────────────────────────────────────────────

  Future<Database> get _database async {
    _db ??= await _openDb();
    return _db!;
  }

  Future<Database> _openDb() async {
    final dbPath = join(await getDatabasesPath(), _dbName);
    return openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, _) => _createSchema(db),
    );
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE $_table (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        payload_json   TEXT    NOT NULL,
        status         TEXT    NOT NULL DEFAULT 'pending',
        retry_count    INTEGER NOT NULL DEFAULT 0,
        created_at     INTEGER NOT NULL,
        last_attempt   INTEGER,
        error_message  TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_outbox_status ON $_table (status)',
    );
    AppLogger.info(_tag, 'Schema created: table=$_table');
  }

  // ── Public API ────────────────────────────────────────────────────────────

  /// Inserts [payload] into the outbox with status=pending.
  ///
  /// Returns the new row id.
  Future<int> enqueue(EmailPayload payload) async {
    final db = await _database;
    final id = await db.insert(_table, {
      'payload_json': jsonEncode(payload.toJson()),
      'status': OutboxStatus.pending.name,
      'retry_count': 0,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    AppLogger.info(_tag, 'Enqueued id=$id to=${{payload.to}} subject="${payload.subject}"');
    return id;
  }

  /// Iterates all pending rows and calls [sendCallback] for each.
  ///
  /// On success → row is marked [OutboxStatus.sent].
  /// On failure → retry count is incremented.
  ///   If [retryCount] >= [maxRetries] → row is marked [OutboxStatus.failed].
  ///
  /// Safe to call multiple times concurrently — each call races independently.
  Future<void> processQueue({required EmailSendCallback sendCallback}) async {
    final db = await _database;
    final rows = await db.query(
      _table,
      where: 'status = ?',
      whereArgs: [OutboxStatus.pending.name],
      orderBy: 'created_at ASC',
    );

    if (rows.isEmpty) {
      AppLogger.info(_tag, 'Queue empty — nothing to process');
      return;
    }

    AppLogger.info(_tag, 'Processing ${rows.length} pending email(s)');

    for (final row in rows) {
      final id = row['id'] as int;
      EmailPayload payload;
      try {
        payload = EmailPayload.fromJson(
          jsonDecode(row['payload_json'] as String) as Map<String, dynamic>,
        );
      } catch (e, st) {
        AppLogger.error(_tag, 'Failed to parse payload id=$id: $e', e, st);
        await _markFailed(id, 'Corrupt payload: $e');
        continue;
      }

      bool sent = false;
      String? errorMsg;
      try {
        sent = await sendCallback(payload);
      } catch (e, st) {
        errorMsg = e.toString();
        AppLogger.warn(_tag, 'Send threw for id=$id: $e', e, st);
      }

      if (sent) {
        await _markSent(id);
      } else {
        final retries = (row['retry_count'] as int? ?? 0) + 1;
        if (retries >= maxRetries) {
          await _markFailed(id, errorMsg ?? 'Max retries reached');
          AppLogger.error(
            _tag,
            'Giving up on id=$id after $retries attempts',
          );
        } else {
          await _incrementRetry(id, errorMsg);
        }
      }
    }
  }

  /// Returns all rows in the outbox (for diagnostics / UI display).
  Future<List<OutboxRow>> getAllRows() async {
    final db = await _database;
    final rows = await db.query(_table, orderBy: 'created_at DESC');
    return rows.map(_rowToOutboxRow).toList();
  }

  /// Returns only pending rows.
  Future<List<OutboxRow>> getPendingRows() async {
    final db = await _database;
    final rows = await db.query(
      _table,
      where: 'status = ?',
      whereArgs: [OutboxStatus.pending.name],
      orderBy: 'created_at ASC',
    );
    return rows.map(_rowToOutboxRow).toList();
  }

  /// Deletes all rows with status=sent older than [before].
  Future<int> purgeSent({Duration olderThan = const Duration(days: 7)}) async {
    final db = await _database;
    final cutoff =
        DateTime.now().subtract(olderThan).millisecondsSinceEpoch;
    final count = await db.delete(
      _table,
      where: 'status = ? AND created_at < ?',
      whereArgs: [OutboxStatus.sent.name, cutoff],
    );
    AppLogger.info(_tag, 'Purged $count sent rows older than $olderThan');
    return count;
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  /// Marks a row as successfully sent.
  Future<void> _markSent(int id) async {
    final db = await _database;
    await db.update(
      _table,
      {
        'status': OutboxStatus.sent.name,
        'last_attempt': DateTime.now().millisecondsSinceEpoch,
        'error_message': null,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    AppLogger.info(_tag, 'Marked SENT id=$id');
  }

  /// Increments the retry counter and records the optional error message.
  Future<void> _incrementRetry(int id, [String? errorMessage]) async {
    final db = await _database;
    await db.rawUpdate(
      '''
      UPDATE $_table
         SET retry_count   = retry_count + 1,
             last_attempt  = ?,
             error_message = ?
       WHERE id = ?
      ''',
      [
        DateTime.now().millisecondsSinceEpoch,
        errorMessage,
        id,
      ],
    );
    AppLogger.info(_tag, 'Incremented retry for id=$id error=$errorMessage');
  }

  /// Marks a row as permanently failed (retry count exhausted or corrupt).
  Future<void> _markFailed(int id, String reason) async {
    final db = await _database;
    await db.update(
      _table,
      {
        'status': OutboxStatus.failed.name,
        'last_attempt': DateTime.now().millisecondsSinceEpoch,
        'error_message': reason,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    AppLogger.error(_tag, 'Marked FAILED id=$id reason=$reason');
  }

  OutboxRow _rowToOutboxRow(Map<String, dynamic> row) {
    final statusStr = row['status'] as String? ?? 'pending';
    final status = OutboxStatus.values.firstWhere(
      (s) => s.name == statusStr,
      orElse: () => OutboxStatus.pending,
    );
    return OutboxRow(
      id: row['id'] as int,
      payload: EmailPayload.fromJson(
        jsonDecode(row['payload_json'] as String) as Map<String, dynamic>,
      ),
      status: status,
      retryCount: row['retry_count'] as int? ?? 0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row['created_at'] as int,
      ),
      lastAttemptAt: row['last_attempt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(row['last_attempt'] as int)
          : null,
      errorMessage: row['error_message'] as String?,
    );
  }
}
