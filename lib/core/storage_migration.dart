import 'package:flutter/foundation.dart';
// TODO(#299) SharedPreferences overuse — large JSON blobs exceed 1 MB Android limit.
// This file is the迁移 (migration) stub that documents and stages the move to SQLite.
// Currently many services store unbounded JSON via PrefsCache/SharedPreferences:
//   * PersonalityEvolutionService — interactionHistory (up to 2000 entries, now capped 500)
//   * ConversationThreadMemory, MemoryService, RAG, etc.
//   * HabitLifeService, QuestsService, etc.
// Each must migrate to a proper SQLite table or Hive box with pagination.

import 'dart:async';

/// Describes a storage backend for large datasets.
///
/// SharedPreferences is fine for small flags (< few KB). Anything that can
/// grow (lists, histories) must use [LargeStorageBackend.sqlite].
enum LargeStorageBackend { sharedPreferences, sqlite, hive }

/// Migration stub — logs intent, exposes thresholds, and provides a place
/// for future SQLite helper to live. Callers should gate on [shouldMigrate].
class StorageMigration {
  StorageMigration._();

  /// Android SharedPreferences file has a ~1 MB per-value limit (8192 chars
  /// on some devices). We enforce a soft cap at [kPrefsSoftCapBytes].
  static const int kPrefsSoftCapBytes = 800 * 1024; // 800 KB safety margin

  /// Hard cap for any JSON stored via SharedPreferences: 500 entries.
  /// PersonalityEvolutionService already uses this as _maxHistory = 500.
  static const int kPrefsHardEntryCap = 500;

  /// Whether a given JSON payload should be migrated to SQLite.
  static bool shouldMigrate(String jsonString) =>
      jsonString.length > kPrefsSoftCapBytes;

  /// Future SQLite migration entry point.
  ///
  /// Currently a no-op (returns false = "not yet implemented").
  /// When `sqflite` is added to `pubspec.yaml`, implement:
  /// ```dart
  /// final db = await openDatabase('o2_app.db');
  /// await db.execute('CREATE TABLE IF NOT EXISTS personality_history ...');
  /// // then migrate PrefsCache.getString('personality_evolution_v1') row-by-row
  /// ```
  static Future<bool> migrateIfNeeded(String prefsKey) async {
    // Stub — logs and returns not-migrated.
    // ignore: avoid_print
    debugPrint('[StorageMigration] stub: check $prefsKey (SQLite migration planned for #299)');
    return false;
  }

  /// Trims a list to the hard cap (500) before persisting to SharedPreferences.
  /// Callers must use this before `prefs.setString(key, jsonEncode(list))`.
  static List<T> capList<T>(List<T> list, {int cap = kPrefsHardEntryCap}) =>
      list.length <= cap ? list : list.sublist(0, cap);

  /// Checks a JSON string and prints a warning if it would exceed the soft cap.
  /// Useful as a guard before writing to PrefsCache.
  static void warnIfOversized(String key, String json) {
    if (shouldMigrate(json)) {
      // Use AppLogger in real code; keep print so stub has no extra deps.
      // TODO(#299) replace with AppLogger.warning and schedule SQLite migration.
      // ignore: avoid_print
      debugPrint('[StorageMigration] WARNING: $key JSON ${json.length} bytes exceeds soft cap — migrate to SQLite (#299)');
    }
  }
}
