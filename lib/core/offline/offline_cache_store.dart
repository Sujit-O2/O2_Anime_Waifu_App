/// AL7/AL26 — Offline-cache persistence seam.
///
/// [OfflineCacheStore] abstracts where queued offline writes live:
/// * production: [AppDbOfflineCacheStore] (sqflite `kv` table via [AppDB],
///   survives restarts — the offline-first requirement);
/// * tests / graceful degradation: [InMemoryOfflineCacheStore].
///
/// Entries are JSON strings produced by `toFirestore`; deserialization
/// failures are skipped entry-by-entry by the repository, never fatal.
library;

import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Key/value persistence for one repository collection's offline queue.
abstract class OfflineCacheStore {
  /// Loads persisted entries for [collectionName] (possibly empty).
  Future<Map<String, String>> load(String collectionName);

  /// Replaces persisted entries for [collectionName].
  Future<void> save(String collectionName, Map<String, String> entries);
}

/// Sqflite-backed store for production (AL7/AL26).
///
/// Falls back to a process-local map when sqflite is unavailable (Web,
/// unit tests without bindings) so offline queueing keeps working
/// in-memory instead of throwing.
class AppDbOfflineCacheStore implements OfflineCacheStore {
  /// Process-local fallback when sqflite is unreachable.
  static final Map<String, Map<String, String>> _memoryFallback =
      <String, Map<String, String>>{};

  @override
  Future<Map<String, String>> load(String collectionName) async {
    try {
      final decoded =
          await // TODO(Architecture): Migrate AppDB.instance to DI
AppDB.instance.getMap(_key(collectionName));
      return decoded.map((k, v) => MapEntry(k, v is String ? v : '$v'));
    } catch (e, st) {
      AppLogger.warn('OfflineStore',
          'sqflite load failed, using memory fallback: $e', e, st);
      return Map<String, String>.from(
          _memoryFallback[_key(collectionName)] ?? const {});
    }
  }

  @override
  Future<void> save(
      String collectionName, Map<String, String> entries) async {
    try {
      await AppDB.instance
          .setMap(_key(collectionName), <String, dynamic>{...entries});
    } catch (e, st) {
      AppLogger.warn('OfflineStore',
          'sqflite save failed, using memory fallback: $e', e, st);
      _memoryFallback[_key(collectionName)] = Map<String, String>.from(entries);
    }
  }

  static String _key(String collectionName) =>
      'offline_cache_$collectionName';
}

/// In-memory store for tests and fault injection.
class InMemoryOfflineCacheStore implements OfflineCacheStore {
  /// Shared backing map — pass the same instance to simulate restarts.
  final Map<String, Map<String, String>> backing;

  /// When true, [load]/[save] throw to simulate disk failure.
  bool failNext = false;

  InMemoryOfflineCacheStore(
      [Map<String, Map<String, String>>? backing])
      : backing = backing ?? <String, Map<String, String>>{};

  @override
  Future<Map<String, String>> load(String collectionName) async {
    if (failNext) {
      failNext = false;
      throw StateError('injected load failure');
    }
    return Map<String, String>.from(
        backing['offline_cache_$collectionName'] ?? const {});
  }

  @override
  Future<void> save(
      String collectionName, Map<String, String> entries) async {
    if (failNext) {
      failNext = false;
      throw StateError('injected save failure');
    }
    backing['offline_cache_$collectionName'] =
        Map<String, String>.from(entries);
  }
}
