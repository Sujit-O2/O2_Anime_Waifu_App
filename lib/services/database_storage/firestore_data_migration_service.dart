import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/utils/app_logger.dart';

/// AN3 — Versioned Firestore data-migration service for pre-v19 collections.
///
/// Pre-v19 builds wrote several ad-hoc collection/field shapes (notably the
/// legacy `chats/{uid}` doc without a persona suffix, snake_case timestamps,
/// and docs missing `updatedAt`). This service runs once per schema version,
/// guarded by the [versionKey] in SharedPreferences, and is idempotent — safe
/// to call on every startup.
///
/// Current schema: [currentVersion] = 19.
/// Steps:
///   * v1..v18 → v19: copy legacy `chats/{uid}` → `chats_zero_two/{uid}`
///     (mirrors `FirestoreService.migrateLegacyChats`), rename legacy
///     snake_case fields (`last_used_at`, `updated_at_ms`) to canonical
///     camelCase, and stamp `updatedAt`/`schemaVersion` on touched docs.
class FirestoreDataMigrationService {
  FirestoreDataMigrationService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    SharedPreferences? prefs,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _prefsOverride = prefs;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  final SharedPreferences? _prefsOverride;

  /// Bump when a new breaking collection/field change lands.
  static const int currentVersion = 19;

  /// Persisted schema-version marker.
  static const String versionKey = 'firestore_schema_version_v1';

  /// Legacy per-persona default used when copying `chats/{uid}`.
  static const String defaultPersonaId = 'zero_two';

  /// Top-level user-scoped collections covered by field migrations.
  static const List<String> userCollections = <String>[
    'chats',
    'profiles',
    'affection',
    'memory',
    'quests',
    'mood',
    'settings',
    'alarm',
    'scores',
    'achievements',
  ];

  /// Legacy → canonical field renames applied with merge-set + delete.
  static const Map<String, String> fieldRenames = <String, String>{
    'last_used_at': 'lastUsedMs',
    'updated_at_ms': 'updatedAtMs',
    'last_interaction_ms': 'lastInteractionMs',
    'streak_days': 'streakDays',
  };

  /// Runs pending migrations. No-op when signed out or already current.
  /// Returns the schema version in effect afterwards.
  Future<int> migrateIfNeeded({String? uidOverride}) async {
    final stored = await _storedVersion();
    if (stored >= currentVersion) return stored;
    final uid = uidOverride ?? _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) return stored; // retry after sign-in
    try {
      if (stored < 19) {
        await _migrateLegacyChats(uid);
        await _migrateLegacyFields(uid);
      }
      await _storeVersion(currentVersion);
      AppLogger.debug(
        'Migration',
        'Firestore schema migrated $stored → $currentVersion',
      );
      return currentVersion;
    } catch (e, st) {
      AppLogger.warn(
        'Migration',
        'Firestore migration $stored → $currentVersion failed: $e',
        e,
        st,
      );
      return stored;
    }
  }

  // ── Steps ────────────────────────────────────────────────────────────────

  /// Copies legacy `chats/{uid}` → `chats_<persona>/{uid}` when the target
  /// does not exist yet, then deletes the legacy doc. Idempotent.
  Future<void> _migrateLegacyChats(String uid) async {
    try {
      final legacy = await _db.collection('chats').doc(uid).get();
      if (!legacy.exists) return;
      final data = legacy.data();
      final messages = data?['messages'] as List<dynamic>?;
      final target = _db.collection('chats_$defaultPersonaId').doc(uid);
      final targetSnap = await target.get();
      if (!targetSnap.exists && messages != null && messages.isNotEmpty) {
        await target.set(<String, dynamic>{
          'messages': messages,
          'totalMessages': messages.length,
          'migratedFrom': 'legacy',
          'schemaVersion': currentVersion,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await _db.collection('chats').doc(uid).delete();
    } catch (e, st) {
      AppLogger.warn('Migration', 'legacy chats migration failed: $e', e, st);
    }
  }

  /// Applies [fieldRenames] + `schemaVersion`/`updatedAt` stamps across
  /// [userCollections] in a single loop. Missing docs are skipped; each doc
  /// write is merge + legacy-field delete so re-runs are no-ops.
  Future<void> _migrateLegacyFields(String uid) async {
    for (final collection in userCollections) {
      try {
        final ref = _db.collection(collection).doc(uid);
        final snap = await ref.get();
        if (!snap.exists) continue;
        final data = snap.data();
        if (data == null) continue;
        final payload = <String, dynamic>{'schemaVersion': currentVersion};
        var touched = (data['schemaVersion'] as int? ?? 0) < currentVersion;
        for (final rename in fieldRenames.entries) {
          if (data.containsKey(rename.key) && !data.containsKey(rename.value)) {
            payload[rename.value] = data[rename.key];
            payload[rename.key] = FieldValue.delete();
            touched = true;
          }
        }
        // Backfill updatedAt on docs that predate server-timestamp usage.
        if (!data.containsKey('updatedAt')) {
          payload['updatedAt'] = FieldValue.serverTimestamp();
          touched = true;
        }
        if (touched) {
          await ref.set(payload, SetOptions(merge: true));
        }
      } catch (e, st) {
        AppLogger.warn(
          'Migration',
          'field migration failed for $collection: $e',
          e,
          st,
        );
      }
    }
  }

  // ── Version persistence ──────────────────────────────────────────────────

  Future<int> _storedVersion() async {
    try {
      final prefs = _prefsOverride ?? await SharedPreferences.getInstance();
      return prefs.getInt(versionKey) ?? 0;
    } catch (e, st) {
      AppLogger.debug('Migration', 'version read failed: $e');
      return 0;
    }
  }

  Future<void> _storeVersion(int version) async {
    try {
      final prefs = _prefsOverride ?? await SharedPreferences.getInstance();
      await prefs.setInt(versionKey, version);
    } catch (e, st) {
      AppLogger.debug('Migration', 'version write failed: $e');
    }
  }
}
