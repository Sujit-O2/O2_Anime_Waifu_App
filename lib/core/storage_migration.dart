import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';

import 'package:anime_waifu/core/large_blob_store.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Large JSON blobs previously lived in SharedPreferences, which has a ~1 MB
// per-value limit on Android. They now live in SQLite via [LargeBlobStore]
// (#299). Reads check SQLite first and fall back to the legacy
// SharedPreferences key (migrating it forward on hit); writes go to SQLite
// and clear the legacy key, falling back to SharedPreferences only when
// SQLite is unavailable (tests, web).
//
// Callers storing unbounded data (histories, lists):
//   * PersonalityEvolutionService — interactionHistory (capped at 500)
//   * ConversationThreadMemory, MemoryService, RAG, etc.
//   * HabitLifeService, QuestsService, etc.
// must use [StorageMigration.readLargeString]/[writeLargeString] instead of
// raw `prefs.getString` / `prefs.setString`.

/// Describes a storage backend for large datasets.
///
/// SharedPreferences is fine for small flags (< few KB). Anything that can
/// grow (lists, histories) must use [LargeStorageBackend.sqlite].
enum LargeStorageBackend { sharedPreferences, sqlite, hive }

/// Migration helper — thresholds plus the SQLite-backed large-blob path.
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

  /// Migrates the legacy SharedPreferences value at [prefsKey] into SQLite.
  ///
  /// Returns true when a value is present in SQLite afterwards (already
  /// migrated or just moved). Returns false when no value exists anywhere
  /// or the migration failed (caller keeps using the prefs fallback).
  static Future<bool> migrateIfNeeded(String prefsKey) async {
    try {
      final legacy = await _readLegacyPrefs(prefsKey);
      if (legacy == null || legacy.isEmpty) {
        // Nothing legacy — migrated if SQLite already holds a value.
        return await LargeBlobStore.instance.contains(prefsKey);
      }
      await LargeBlobStore.instance.write(prefsKey, legacy);
      await _removeLegacyPrefs(prefsKey);
      return true;
    } on TimeoutException catch (e) {
      AppLogger.warn('StorageMigration', 'migrate $prefsKey timed out: $e');
      AppLogger.debug('Auto', '[StorageMigration] migrate $prefsKey failed: $e');
      return false;
    } catch (e) {
      AppLogger.warn('StorageMigration', 'migrate $prefsKey failed: $e');
      AppLogger.debug('Auto', '[StorageMigration] migrate $prefsKey failed: $e');
      return false;
    }
  }

  /// Reads a large string: SQLite first, legacy SharedPreferences fallback.
  ///
  /// On a legacy hit the value is copied forward into SQLite (and the prefs
  /// key removed) so subsequent reads hit SQLite. Returns null when absent
  /// in both stores.
  static Future<String?> readLargeString(String key) async {
    try {
      final fromSqlite = await LargeBlobStore.instance.read(key);
      if (fromSqlite != null) return fromSqlite;
    } on TimeoutException catch (e) {
      AppLogger.warn('StorageMigration', 'SQLite read $key timed out: $e');
      AppLogger.debug('Auto', '[StorageMigration] SQLite read $key failed: $e');
    } catch (e) {
      AppLogger.warn('StorageMigration', 'SQLite read $key failed: $e');
      AppLogger.debug('Auto', '[StorageMigration] SQLite read $key failed: $e');
    }
    final legacy = await _readLegacyPrefs(key);
    if (legacy == null || legacy.isEmpty) return null;
    // Opportunistic forward-migration; still return legacy on failure.
    try {
      await LargeBlobStore.instance.write(key, legacy);
      await _removeLegacyPrefs(key);
    } on TimeoutException catch (e) {
      AppLogger.warn('StorageMigration', 'forward-migrate $key timed out: $e');
      AppLogger.debug('Auto', '[StorageMigration] forward-migrate $key failed: $e');
    } catch (e) {
      AppLogger.warn('StorageMigration', 'forward-migrate $key failed: $e');
      AppLogger.debug('Auto', '[StorageMigration] forward-migrate $key failed: $e');
    }
    return legacy;
  }

  /// Writes a large string to SQLite, clearing the legacy prefs key.
  ///
  /// Falls back to SharedPreferences only when SQLite throws (tests without
  /// the sqflite plugin, web), preserving previous behavior. Defaults and
  /// payload format are unchanged — only the backend differs.
  static Future<void> writeLargeString(String key, String value) async {
    try {
      await LargeBlobStore.instance.write(key, value);
      await _removeLegacyPrefs(key);
      return;
    } on TimeoutException catch (e) {
      AppLogger.warn('StorageMigration', 'SQLite write $key timed out, using prefs fallback: $e');
      AppLogger.debug('Auto', '[StorageMigration] SQLite write $key failed, '
          'using prefs fallback: $e');
    } catch (e) {
      AppLogger.warn('StorageMigration', 'SQLite write $key failed, using prefs fallback: $e');
      AppLogger.debug('Auto', '[StorageMigration] SQLite write $key failed, '
          'using prefs fallback: $e');
    }
    await _writeLegacyPrefs(key, value);
  }

  /// Removes a large blob from both SQLite and legacy prefs.
  static Future<void> deleteLargeString(String key) async {
    try {
      await LargeBlobStore.instance.delete(key);
    } on TimeoutException catch (e) {
      AppLogger.warn('StorageMigration', 'SQLite delete $key timed out: $e');
      AppLogger.debug('Auto', '[StorageMigration] SQLite delete $key failed: $e');
    } catch (e) {
      AppLogger.warn('StorageMigration', 'SQLite delete $key failed: $e');
      AppLogger.debug('Auto', '[StorageMigration] SQLite delete $key failed: $e');
    }
    await _removeLegacyPrefs(key);
  }

  /// Trims a list to the hard cap (500) before persisting.
  /// Callers must use this before serializing histories to storage.
  static List<T> capList<T>(List<T> list, {int cap = kPrefsHardEntryCap}) =>
      list.length <= cap ? list : list.sublist(0, cap);

  /// Checks a JSON string and prints a warning if it would exceed the soft cap.
  /// Useful as a guard before writing large payloads.
  static void warnIfOversized(String key, String json) {
    if (shouldMigrate(json)) {
      // Use AppLogger in real code; keep print so stub has no extra deps.
      // ignore: avoid_print
      AppLogger.debug('Auto', '[StorageMigration] WARNING: $key JSON ${json.length} bytes exceeds soft cap — stored in SQLite (#299)');
    }
  }

  // ── Legacy SharedPreferences fallback ──────────────────────────────────

  static SharedPreferences? _syncPrefsOrNull() {
    try {
      return PrefsCache.instance;
    } catch (e) {
      AppLogger.warn('StorageMigration', 'PrefsCache unavailable: $e');
      return null;
    }
  }

  static Future<SharedPreferences?> _prefsAsync() async {
    final sync = _syncPrefsOrNull();
    if (sync != null) return sync;
    try {
      return await SharedPreferences.getInstance();
    } on TimeoutException catch (e) {
      AppLogger.warn('StorageMigration', 'SharedPreferences timed out: $e');
      AppLogger.debug('Auto', '[StorageMigration] SharedPreferences unavailable: $e');
      return null;
    } catch (e) {
      AppLogger.warn('StorageMigration', 'SharedPreferences unavailable: $e');
      AppLogger.debug('Auto', '[StorageMigration] SharedPreferences unavailable: $e');
      return null;
    }
  }

  static Future<String?> _readLegacyPrefs(String key) async {
    try {
      final prefs = await _prefsAsync();
      return prefs?.getString(key);
    } on FormatException catch (e) {
      AppLogger.warn('StorageMigration', 'legacy prefs read $key bad format: $e');
      AppLogger.debug('Auto', '[StorageMigration] legacy prefs read $key failed: $e');
      return null;
    } catch (e) {
      AppLogger.warn('StorageMigration', 'legacy prefs read $key failed: $e');
      AppLogger.debug('Auto', '[StorageMigration] legacy prefs read $key failed: $e');
      return null;
    }
  }

  static Future<void> _writeLegacyPrefs(String key, String value) async {
    try {
      final prefs = await _prefsAsync();
      await prefs?.setString(key, value);
    } catch (e) {
      AppLogger.warn('StorageMigration', 'legacy prefs write $key failed: $e');
      AppLogger.debug('Auto', '[StorageMigration] legacy prefs write $key failed: $e');
    }
  }

  static Future<void> _removeLegacyPrefs(String key) async {
    try {
      final prefs = await _prefsAsync();
      await prefs?.remove(key);
    } catch (e) {
      AppLogger.warn('StorageMigration', 'legacy prefs remove $key failed: $e');
      AppLogger.debug('Auto', '[StorageMigration] legacy prefs remove $key failed: $e');
    }
  }
}
