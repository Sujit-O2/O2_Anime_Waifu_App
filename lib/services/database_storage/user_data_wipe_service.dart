import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/core/large_blob_store.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/services/database_storage/long_term_memory_db.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// AN4 — Transactional data wipe on user logout.
///
/// One service, one loop: memory DBs, local prefs storage, and SQLite are
/// all cleared together so logout never leaves a partial identity behind.
/// Each step is isolated (try/catch) and reported in [WipeResult] — a
/// failing step is logged, never fatal to the remaining steps.
///
/// Preserved keys (default): none — callers pass [preserveKeys] for device
/// scoped flags (e.g. onboarding, FCM token) that must survive logout.
/// Firestore cloud docs are NOT touched here (see `UserDataCleanupService`
/// for account-deletion cascades); this is the local-device logout wipe.
class UserDataWipeService {
  UserDataWipeService._();
  static final UserDataWipeService instance = UserDataWipeService._();

  /// Clears all local user data in a single loop. Returns per-step results.
  Future<WipeResult> wipeOnLogout({Set<String> preserveKeys = const {}}) async {
    final steps = <String, Future<void> Function()>{
      'prefs': () => _wipePrefs(preserveKeys),
      'appdb_kv': () => AppDB.instance.clearAll(),
      'large_blobs': () => _wipeLargeBlobs(),
      'local_chat_cache': () => _wipeLocalChatCache(),
      'long_term_memory': () => LongTermMemoryDb.clearAll(),
    };
    final failures = <String>[];
    for (final entry in steps.entries) {
      try {
        await entry.value();
      } catch (e, st) {
        failures.add(entry.key);
        AppLogger.warn(
          'DataWipe',
          'logout wipe step ${entry.key} failed: $e',
          e,
          st,
        );
      }
    }
    try {
      await LongTermMemoryDb.closeForWipe();
    } catch (e, st) {
      AppLogger.warn('DataWipe', 'memory db close failed: $e', e, st);
    }
    final ok = failures.isEmpty;
    AppLogger.debug(
      'DataWipe',
      ok
          ? 'logout wipe complete (${steps.length} steps)'
          : 'logout wipe partial — failed: $failures',
    );
    return WipeResult(
      totalSteps: steps.length,
      failedSteps: List.unmodifiable(failures),
    );
  }

  Future<void> _wipePrefs(Set<String> preserveKeys) async {
    final prefs = await SharedPreferences.getInstance();
    if (preserveKeys.isEmpty) {
      await prefs.clear();
      return;
    }
    final snapshot = <String, Object>{};
    for (final key in preserveKeys) {
      final value = prefs.get(key);
      if (value != null) snapshot[key] = value;
    }
    await prefs.clear();
    for (final entry in snapshot.entries) {
      final value = entry.value;
      if (value is String) {
        await prefs.setString(entry.key, value);
      } else if (value is int) {
        await prefs.setInt(entry.key, value);
      } else if (value is double) {
        await prefs.setDouble(entry.key, value);
      } else if (value is bool) {
        await prefs.setBool(entry.key, value);
      } else if (value is List<String>) {
        await prefs.setStringList(entry.key, value);
      }
    }
  }

  Future<void> _wipeLargeBlobs() async {
    for (final key in LargeBlobStore.logoutWipeKeys) {
      try {
        await LargeBlobStore.instance.delete(key);
      } catch (e, st) {
        AppLogger.warn('DataWipe', 'blob delete $key failed: $e', e, st);
      }
    }
  }

  Future<void> _wipeLocalChatCache() async {
    final prefs = await SharedPreferences.getInstance();
    final targets = prefs
        .getKeys()
        .where(
          (k) =>
              k == 'local_chat_cache_v1' ||
              k.startsWith('local_chat_cache_v1_'),
        )
        .toList();
    for (final key in targets) {
      try {
        await prefs.remove(key);
      } catch (e, st) {
        AppLogger.warn('DataWipe', 'chat cache remove $key failed: $e', e, st);
      }
    }
  }
}

/// Outcome of [UserDataWipeService.wipeOnLogout].
class WipeResult {
  final int totalSteps;
  final List<String> failedSteps;

  const WipeResult({required this.totalSteps, required this.failedSteps});

  bool get ok => failedSteps.isEmpty;
}
