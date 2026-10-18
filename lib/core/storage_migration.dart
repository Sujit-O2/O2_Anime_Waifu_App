import 'dart:async';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/large_blob_store.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Large JSON blobs previously lived in SharedPreferences, which has a ~1 MB
// per-value limit on Android. They now live in SQLite via [LargeBlobStore]
// (#299). Reads check SQLite first and fall back to the legacy
// SharedPreferences key (migrating it forward on hit); writes go to SQLite
// and clear the legacy key, falling back to SharedPreferences only when
// SQLite is unavailable (tests, web).
enum LargeStorageBackend { sharedPreferences, sqlite, hive }

class StorageMigration {
  StorageMigration._();

  static const int kPrefsSoftCapBytes = 800 * 1024;
  static const int kPrefsHardEntryCap = 500;

  static bool shouldMigrate(String jsonString) =>
      jsonString.length > kPrefsSoftCapBytes;

  static Future<List<String>> ensureMigrated(List<String> prefsKeys) async {
    final pending = <String>[];
    for (final key in prefsKeys) {
      try {
        final ok = await migrateIfNeeded(key);
        if (!ok) {
          final legacy = await _readLegacyPrefs(key);
          if (legacy != null && legacy.isNotEmpty) {
            pending.add(key);
          }
        }
      } catch (e, st) {
        AppLogger.error(
          'StorageMigration',
          'ensureMigrated $key failed: $e',
          e,
          st,
        );
        pending.add(key);
      }
    }
    return pending;
  }

  static Future<bool> migrateIfNeeded(String prefsKey) async {
    try {
      final legacy = await _readLegacyPrefs(prefsKey);
      if (legacy == null || legacy.isEmpty) {
        return await LargeBlobStore.instance.contains(prefsKey);
      }
      await LargeBlobStore.instance.write(prefsKey, legacy);
      await _removeLegacyPrefs(prefsKey);
      return true;
    } on TimeoutException catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'migrate $prefsKey timed out: $e',
        e,
        st,
      );
      return false;
    } catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'migrate $prefsKey failed: $e',
        e,
        st,
      );
      return false;
    }
  }

  static Future<String?> readLargeString(String key) async {
    try {
      final fromSqlite = await LargeBlobStore.instance.read(key);
      if (fromSqlite != null) return fromSqlite;
    } on TimeoutException catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'SQLite read $key timed out: $e',
        e,
        st,
      );
    } catch (e, st) {
      AppLogger.error('StorageMigration', 'SQLite read $key failed: $e', e, st);
    }

    final legacy = await _readLegacyPrefs(key);
    if (legacy == null || legacy.isEmpty) return null;

    try {
      await LargeBlobStore.instance.write(key, legacy);
      await _removeLegacyPrefs(key);
    } on TimeoutException catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'forward-migrate $key timed out: $e',
        e,
        st,
      );
    } catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'forward-migrate $key failed: $e',
        e,
        st,
      );
    }
    return legacy;
  }

  static Future<void> writeLargeString(String key, String value) async {
    try {
      await LargeBlobStore.instance.write(key, value);
      await _removeLegacyPrefs(key);
      return;
    } on TimeoutException catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'SQLite write $key timed out, using prefs fallback: $e',
        e,
        st,
      );
    } catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'SQLite write $key failed, using prefs fallback: $e',
        e,
        st,
      );
    }
    await _writeLegacyPrefs(key, value);
  }

  static Future<void> deleteLargeString(String key) async {
    try {
      await LargeBlobStore.instance.delete(key);
    } on TimeoutException catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'SQLite delete $key timed out: $e',
        e,
        st,
      );
    } catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'SQLite delete $key failed: $e',
        e,
        st,
      );
    }
    await _removeLegacyPrefs(key);
  }

  static List<T> capList<T>(List<T> list, {int cap = kPrefsHardEntryCap}) =>
      list.length <= cap ? list : list.sublist(0, cap);

  static void warnIfOversized(String key, String json) {
    if (shouldMigrate(json)) {
      AppLogger.debug(
        'Auto',
        '[StorageMigration] WARNING: $key JSON ${json.length} bytes exceeds soft cap — stored in SQLite (#299)',
      );
    }
  }

  static SharedPreferences? _syncPrefsOrNull() {
    try {
      return PrefsCache.instance;
    } catch (e, st) {
      AppLogger.error('StorageMigration', 'PrefsCache unavailable: $e', e, st);
      return null;
    }
  }

  static Future<SharedPreferences?> _prefsAsync() async {
    final sync = _syncPrefsOrNull();
    if (sync != null) return sync;
    try {
      return await SharedPreferences.getInstance();
    } on TimeoutException catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'SharedPreferences timed out: $e',
        e,
        st,
      );
      return null;
    } catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'SharedPreferences unavailable: $e',
        e,
        st,
      );
      return null;
    }
  }

  static Future<String?> _readLegacyPrefs(String key) async {
    try {
      final prefs = await _prefsAsync();
      return prefs?.getString(key);
    } on FormatException catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'legacy prefs read $key bad format: $e',
        e,
        st,
      );
      return null;
    } catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'legacy prefs read $key failed: $e',
        e,
        st,
      );
      return null;
    }
  }

  static Future<void> _writeLegacyPrefs(String key, String value) async {
    try {
      final prefs = await _prefsAsync();
      await prefs?.setString(key, value);
    } catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'legacy prefs write $key failed: $e',
        e,
        st,
      );
    }
  }

  static Future<void> _removeLegacyPrefs(String key) async {
    try {
      final prefs = await _prefsAsync();
      await prefs?.remove(key);
    } catch (e, st) {
      AppLogger.error(
        'StorageMigration',
        'legacy prefs remove $key failed: $e',
        e,
        st,
      );
    }
  }
}
