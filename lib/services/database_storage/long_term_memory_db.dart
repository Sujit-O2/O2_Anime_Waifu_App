import 'package:sqflite/sqflite.dart';
import 'package:anime_waifu/core/db_clock.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:anime_waifu/core/constants.dart';
import 'dart:async';
import 'dart:convert';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';

class LongTermMemoryDb {
  static Database? _database;
  static Completer<Database>? _dbCompleter;

  static Future<Database> get database async {
    final db = _database;
    if (db != null) return db;
    final completer = _dbCompleter ??= Completer<Database>();
    if (!completer.isCompleted) {
      try {
        final initialized = await _initDB();
        _database = initialized;
        completer.complete(initialized);
      } catch (e, st) {
        completer.completeError(e, st);
        _dbCompleter = null;
        rethrow;
      }
    }
    return completer.future;
  }

  static Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'zerotwo_memory.db');

    // Try FTS5 first; if the Android SQLite build doesn't include FTS5
    // (common on some OEM builds), fall back to a regular table with LIKE queries.
    try {
      return await openDatabase(
        path,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE VIRTUAL TABLE memories USING fts5(
              fact,
              timestamp UNINDEXED
            )
          ''');
        },
      );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[MemoryVault] FTS5 not available, falling back to regular table: $e',
        );
      return await openDatabase(
        path,
        version: 1,
        onCreate: (db, version) async {
          // Fallback: regular table with LIKE-based search
          await db.execute('''
            CREATE TABLE memories (
              fact TEXT,
              timestamp TEXT
            )
          ''');
          await db.execute(
            'CREATE INDEX idx_memories_timestamp ON memories(timestamp)',
          );
          await db.execute('CREATE INDEX idx_memories_fact ON memories(fact)');
        },
      );
    }
  }

  /// Silent background processor that analyzes the conversation for permanent facts
  static Future<void> extractAndSave(
    String userMessage,
    String aiResponse,
  ) async {
    try {
      const apiKey = (bool.hasEnvironment('API_KEY') ? String.fromEnvironment('API_KEY') : null) ?? (bool.hasEnvironment('GROQ_API_KEY') ? String.fromEnvironment('GROQ_API_KEY') : null) ?? '';
      if (apiKey.isEmpty) return;

      final prompt =
          """
Analyze the following conversation turn between a User and their AI companion.
Did the User explicitly state any NEW, distinct, permanent personal facts about themselves, their life, their preferences, their history, or their relationships?
For example: "My dog is named Rufus", "I live in Texas", "I hate broccoli", "I have an interview next Tuesday".

If YES: Output EXACTLY ONE concise sentence summarizing the fact from a third-person perspective (e.g. "The user's dog is named Rufus.").
If NO: Output EXACTLY the word "NONE" with no punctuation.

User: $userMessage
AI: $aiResponse
""";

      final resp = await secureHttpClient
          .post(
            Uri.parse(ApiConfig.groqChatUrl),
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': 'openai/gpt-oss-120b',
              'messages': [
                {
                  'role': 'user',
                  'content': AiRequestContextLimiter.limitText(prompt),
                },
              ],
              'temperature': 0.1,
              'max_tokens': 50,
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final choices = (data['choices'] as List?) ?? [];
        if (choices.isEmpty) return;
        final result = choices[0]['message']['content'].toString().trim();

        if (result != 'NONE' &&
            result.isNotEmpty &&
            !result.toLowerCase().startsWith('none')) {
          final db = await database;
          await db.insert('memories', {
            'fact': result,
            'timestamp': DbClock.nowIsoUtc(),
          });
          if (kDebugMode)
            AppLogger.debug(
              'Auto',
              '[MemoryVault] Saved permanent fact: $result',
            );
        }
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[MemoryVault] Failed to extract facts: $e');
    }
  }

  /// Queries the database for stored facts matching the current discussion
  static Future<List<String>> getRelevantContext(String userMessage) async {
    try {
      final db = await database;

      // Clean query string for FTS matching (remove punctuation, keep > 3 chars)
      final words = userMessage
          .replaceAll(RegExp(r'[^\w\s]'), '')
          .split(' ')
          .where((w) => w.length > 3)
          .toList();

      if (words.isEmpty) return [];

      // Try FTS5 MATCH query first; if it fails (table is regular, not FTS5),
      // fall back to LIKE-based search.
      try {
        // Create an OR search query: "word1 OR word2 OR word3*"
        final ftsQuery = words.map((w) => '$w*').join(' OR ');

        final results = await db.query(
          'memories',
          where: 'memories MATCH ?',
          whereArgs: [ftsQuery],
          limit: 5,
        );

        return results.map((e) => e['fact'] as String).toList();
      } catch (e) {
        // FTS5 MATCH not available — fall back to LIKE queries
        if (kDebugMode)
          AppLogger.debug(
            'Auto',
            '[MemoryVault] FTS MATCH failed, using LIKE fallback: $e',
          );

        // Build OR conditions: fact LIKE '%word1%' OR fact LIKE '%word2%' ...
        final whereClauses = words.map((w) => 'fact LIKE ?').join(' OR ');
        final whereArgs = words.map((w) => '%$w%').toList();

        final results = await db.query(
          'memories',
          where: whereClauses,
          whereArgs: whereArgs,
          limit: 5,
        );

        return results.map((e) => e['fact'] as String).toList();
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[MemoryVault] Query error: $e');
      return [];
    }
  }

  /// Retrieve all memories (Useful for a UI dump)
  static Future<List<Map<String, dynamic>>> getAllMemories() async {
    final db = await database;
    return await db.query('memories', orderBy: 'timestamp DESC');
  }

  /// Clear a specific memory
  static Future<void> deleteMemory(String fact) async {
    final db = await database;
    await db.delete('memories', where: 'fact = ?', whereArgs: [fact]);
  }

  static Future<void> insertMemory(String fact, String timestamp) async {
    final db = await database;
    await db.insert('memories', {'fact': fact, 'timestamp': timestamp});
  }

  /// AN4: deletes all memory rows (logout wipe step). Never throws.
  static Future<void> clearAll() async {
    try {
      final db = await database;
      await db.delete('memories');
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[MemoryVault] clearAll failed: $e');
    }
  }

  /// AN4: closes + resets the handle so post-logout use re-opens cleanly.
  static Future<void> closeForWipe() async {
    try {
      await _database?.close();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[MemoryVault] closeForWipe failed: $e');
    } finally {
      _database = null;
      _dbCompleter = null;
    }
  }
}
