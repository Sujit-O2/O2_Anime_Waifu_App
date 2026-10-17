import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/core/large_blob_store.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/services/database_storage/long_term_memory_db.dart';
import 'package:anime_waifu/services/profile/profile_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// AN4 — Transactional data wipe on user logout.
///
/// One service, one loop: memory DBs, local prefs storage, and SQLite are
/// all cleared together so logout never leaves a partial identity behind.
/// Each step is isolated (try/catch) and reported in [WipeResult] — a
/// failing step is logged, never fatal to the remaining steps.
///
/// Preserved keys: [deviceScopedKeys] are ALWAYS preserved (see that set for
/// the device-vs-account reasoning) and [preserveKeys] is *unioned* on top, so
/// a caller can never accidentally drop the device flags by forgetting to
/// re-list them. Firestore cloud docs are NOT touched here (see
/// `UserDataCleanupService` for account-deletion cascades); this is the
/// local-device logout wipe.
class UserDataWipeService {
  UserDataWipeService._();
  static final UserDataWipeService instance = UserDataWipeService._();

  /// Keys that describe the DEVICE, not the account, and therefore survive a
  /// logout (DATA-007 — wiping them sent every returning user back through
  /// onboarding).
  ///
  /// Membership test: does the value identify, describe or reveal the *user*?
  /// If yes it is account-scoped and must be wiped. Only keys that are either
  /// (a) a zero-payload boolean/index about which screens this install has
  /// already shown, or (b) a UI preference with no personal content, qualify.
  ///
  /// Deliberately NOT here (account-scoped, wiped on logout):
  ///   `user_profile_*` (name, gender, dob, location, email, bio, avatar),
  ///   `affection*` / `affection.<uid>.*`, `profile_cache_v1`,
  ///   `mood_entries`, `custom_personas_list_v1` (authored user content),
  ///   `anonymous_device_id_v1` companions carrying account data,
  ///   `memory*`, `vault*`, `chat*` caches, `local_chat_cache_v1*`,
  ///   `lastCelebratedMilestone` / `lastCelebratedLevel` (derived from another
  ///   account's points) and every `flutter.*` usage counter.
  static const Set<String> deviceScopedKeys = <String>{
    // Has the onboarding carousel been shown on this install?
    'onboarding_completed_v1',
    // Wizard resume positions for the static onboarding flow — ints only.
    'onboarding_tour_page_v1',
    'onboarding_profile_step_v1',
    // Profile-wizard completion pair. The boolean records *that* the wizard
    // finished; `profile_setup_owner_uid` records *whose* it was, so a
    // different account signing in on the same device is still sent through
    // setup (see UserProfileService.isSetupComplete). Both are zero-payload
    // markers — every field they gate (`user_profile_*`) is wiped.
    'profile_setup_complete',
    'profile_setup_owner_uid',
    // Companion persona id — a UI preference equivalent to the theme choice,
    // holding no user-authored content. `custom_personas_list_v1` (the actual
    // persona definitions) stays account-scoped and IS wiped.
    'selected_persona_v1',
    // Has this install shown the pre-permission rationale screen? A one-shot
    // UI flag about this device, holding no user data. Permission *state* lives
    // in the OS, not here, so wiping this only means the rationale is shown
    // once more.
    'permissions_rationale_done_v1',
  };

  /// Union of the always-preserved device flags with the caller's extras.
  static Set<String> resolvePreservedKeys(Set<String> callerKeys) => <String>{
    ...deviceScopedKeys,
    ...callerKeys,
  };

  /// Clears all local user data in a single loop. Returns per-step results.
  Future<WipeResult> wipeOnLogout({Set<String> preserveKeys = const {}}) async {
    final preserved = resolvePreservedKeys(preserveKeys);
    final steps = <String, Future<void> Function()>{
      'prefs': () => _wipePrefs(preserved),
      'appdb_kv': () => AppDB.instance.clearAll(),
      'large_blobs': () => _wipeLargeBlobs(),
      'local_chat_cache': () => _wipeLocalChatCache(),
      'long_term_memory': () => LongTermMemoryDb.clearAll(),
      'companion_profiles': () => ProfileService.instance.clearAll(),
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
      try {
        await _restore(prefs, entry.key, entry.value);
      } catch (e, st) {
        AppLogger.warn(
          'DataWipe',
          'preserve restore ${entry.key} failed: $e',
          e,
          st,
        );
      }
    }
  }

  static Future<void> _restore(
    SharedPreferences prefs,
    String key,
    Object value,
  ) async {
    if (value is String) {
      await prefs.setString(key, value);
    } else if (value is int) {
      await prefs.setInt(key, value);
    } else if (value is double) {
      await prefs.setDouble(key, value);
    } else if (value is bool) {
      await prefs.setBool(key, value);
    } else if (value is List<String>) {
      await prefs.setStringList(key, value);
    } else if (value is List) {
      await prefs.setStringList(key, value.map((e) => e.toString()).toList());
    } else {
      AppLogger.warn(
        'DataWipe',
        'unrestorable preserved key $key (${value.runtimeType})',
      );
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
