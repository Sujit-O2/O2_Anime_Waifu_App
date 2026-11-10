import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import 'package:anime_waifu/utils/app_logger.dart';

import 'async/safe_async.dart';
import 'error_handler.dart';
import 'offline/offline_cache_store.dart';

/// Base Repository Abstract Class
/// Provides common CRUD operations for all repositories
abstract class BaseRepository<T> {
  final FirebaseFirestore firestore;
  final String collectionName;

  BaseRepository({required this.collectionName, FirebaseFirestore? firestore})
    : firestore = firestore ?? FirebaseFirestore.instance;

  bool _isCancellation(Object error) {
    if (error is FirebaseException) {
      final code = error.code.toLowerCase();
      return code == 'cancelled' || code == 'canceled' || code == 'aborted';
    }
    final type = error.runtimeType.toString().toLowerCase();
    return type.contains('cancel') || type.contains('abort');
  }

  /// Convert Firestore document to model
  T fromFirestore(Map<String, Object?> data);

  /// Convert model to Firestore document
  Map<String, Object?> toFirestore(T item);

  /// Maps query documents to models, skipping any single document that fails
  /// to parse instead of letting one malformed document throw and poison the
  /// entire result set.
  List<T> _mapDocsSafely(
    Iterable<QueryDocumentSnapshot<Map<String, Object?>>> docs,
  ) {
    final items = <T>[];
    for (final doc in docs) {
      try {
        items.add(fromFirestore(doc.data()));
      } catch (e, st) {
        AppLogger.warn(
          'Repository',
          'Skipping unparseable doc ${doc.id} in $collectionName: $e\n$st',
        );
      }
    }
    return items;
  }

  /// Create a new document
  Future<Result<String>> create(T item) async {
    try {
      final docRef = await AppLogger.measure(
        category: 'network',
        operation: 'firestore.create',
        action: () => firestore
            .collection(collectionName)
            .add(toFirestore(item)),
        budget: const Duration(seconds: 5),
        isCancellation: _isCancellation,
      );

      AppLogger.debug('Repository', 'Document created: ${docRef.id}');
      return Result.success(docRef.id);
    } on FirebaseException catch (e, stackTrace) {
      AppLogger.warn(
        'Repository',
        'Firestore create failed for $collectionName: ${e.code} ${e.message}',
      );
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    } on TimeoutException catch (e, stackTrace) {
      AppLogger.warn('Repository', 'create timed out for $collectionName: $e');
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    } catch (e, stackTrace) {
      AppLogger.warn('Repository', 'create failed for $collectionName: $e');
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Read a single document
  Future<Result<T?>> read(String documentId) async {
    try {
      final snapshot = await AppLogger.measure(
        category: 'network',
        operation: 'firestore.read',
        action: () => firestore
            .collection(collectionName)
            .doc(documentId)
            .get(),
        budget: const Duration(seconds: 5),
        isCancellation: _isCancellation,
      );

      if (!snapshot.exists) {
        return Result.success(null);
      }

      final data = snapshot.data();
      if (data == null) return Result.success(null);
      final item = fromFirestore(data);
      return Result.success(item);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Update a document
  Future<Result<void>> update(String documentId, T item) async {
    try {
      await AppLogger.measure<void>(
        category: 'network',
        operation: 'firestore.update',
        action: () => firestore
            .collection(collectionName)
            .doc(documentId)
            .update(toFirestore(item)),
        budget: const Duration(seconds: 5),
        isCancellation: _isCancellation,
      );

      AppLogger.debug('Repository', 'Document updated: $documentId');
      return Result.success(null);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Delete a document
  Future<Result<void>> delete(String documentId) async {
    try {
      await AppLogger.measure<void>(
        category: 'network',
        operation: 'firestore.delete',
        action: () =>
            firestore.collection(collectionName).doc(documentId).delete(),
        budget: const Duration(seconds: 5),
        isCancellation: _isCancellation,
      );

      AppLogger.debug('Repository', 'Document deleted: $documentId');
      return Result.success(null);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Get all documents
  Future<Result<List<T>>> getAll() async {
    try {
      final snapshot = await AppLogger.measure(
        category: 'network',
        operation: 'firestore.get_all',
        action: () => firestore.collection(collectionName).get(),
        budget: const Duration(seconds: 5),
        isCancellation: _isCancellation,
      );

      final items = _mapDocsSafely(snapshot.docs);

      return Result.success(items);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Query documents with where condition
  Future<Result<List<T>>> where(String field, dynamic isEqualTo) async {
    try {
      final snapshot = await AppLogger.measure(
        category: 'network',
        operation: 'firestore.where',
        action: () => firestore
            .collection(collectionName)
            .where(field, isEqualTo: isEqualTo)
            .get(),
        budget: const Duration(seconds: 5),
        isCancellation: _isCancellation,
      );

      final items = _mapDocsSafely(snapshot.docs);

      return Result.success(items);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Query with custom query function
  Future<Result<List<T>>> query(Query Function(Query) queryBuilder) async {
    try {
      Query query = firestore.collection(collectionName);
      query = queryBuilder(query);
      final snapshot = await AppLogger.measure(
        category: 'network',
        operation: 'firestore.query',
        action: () => query.get(),
        budget: const Duration(seconds: 5),
        isCancellation: _isCancellation,
      );

      final items = snapshot.docs
          .map((doc) {
            final raw = doc.data();
            if (raw == null) return null;
            // Null guard before cast — doc.data() may be null (fix #10)
            final data = raw as Map<String, Object?>;
            return fromFirestore(data);
          })
          .whereType<T>()
          .toList();

      return Result.success(items);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Count documents — robust against null count (e.g. Firestore SDK returns null
  /// on error or when count aggregation is unavailable). Logs and returns 0 instead
  /// of propagating null, and surfaces exception via [Result.failure].
  Future<Result<int>> count() async {
    try {
      final snapshot = await AppLogger.measure(
        category: 'network',
        operation: 'firestore.count',
        action: () => firestore.collection(collectionName).count().get(),
        budget: const Duration(seconds: 5),
        isCancellation: _isCancellation,
      );
      final rawCount = snapshot.count;
      if (rawCount == null) {
        AppLogger.warn(
          'Repository',
          'count() returned null for $collectionName — treating as 0 (snapshot: $snapshot)',
        );
        return Result.success(0);
      }
      return Result.success(rawCount);
    } catch (e, stackTrace) {
      AppLogger.warn('Repository', 'count() failed for $collectionName: $e');
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Batch create multiple documents
  Future<Result<void>> batchCreate(List<T> items) async {
    try {
      final batch = firestore.batch();

      for (final item in items) {
        final docRef = firestore.collection(collectionName).doc();
        batch.set(docRef, toFirestore(item));
      }

      await AppLogger.measure<void>(
        category: 'network',
        operation: 'firestore.batch_create',
        action: batch.commit,
        budget: const Duration(seconds: 5),
        isCancellation: _isCancellation,
      );
      AppLogger.debug('Repository', 'Batch created ${items.length} documents');
      return Result.success(null);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Batch delete multiple documents
  Future<Result<void>> batchDelete(List<String> documentIds) async {
    try {
      final batch = firestore.batch();

      for (final docId in documentIds) {
        batch.delete(firestore.collection(collectionName).doc(docId));
      }

      await AppLogger.measure<void>(
        category: 'network',
        operation: 'firestore.batch_delete',
        action: batch.commit,
        budget: const Duration(seconds: 5),
        isCancellation: _isCancellation,
      );
      AppLogger.debug(
        'Repository',
        'Batch deleted ${documentIds.length} documents',
      );
      return Result.success(null);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Stream single document in real-time
  Stream<Result<T?>> streamDocument(String documentId) {
    return firestore.collection(collectionName).doc(documentId).snapshots().map(
      (snapshot) {
        try {
          if (!snapshot.exists) {
            return Result.success(null);
          }
          final data = snapshot.data();
          if (data == null) return Result.success(null);
          final item = fromFirestore(data);
          return Result.success(item);
        } catch (e, stackTrace) {
          return Result.failure(ErrorHandler.handleException(e, stackTrace));
        }
      },
    );
  }

  /// Stream collection in real-time
  Stream<Result<List<T>>> streamCollection() {
    return firestore.collection(collectionName).snapshots().map((snapshot) {
      try {
        final items = _mapDocsSafely(snapshot.docs);
        return Result.success(items);
      } catch (e, stackTrace) {
        return Result.failure(ErrorHandler.handleException(e, stackTrace));
      }
    });
  }

  /// Search documents
  Future<Result<List<T>>> search(String searchField, String searchTerm) async {
    try {
      final snapshot = await AppLogger.measure(
        category: 'network',
        operation: 'firestore.search',
        action: () => firestore
            .collection(collectionName)
            .where(searchField, isGreaterThanOrEqualTo: searchTerm)
            .where(searchField, isLessThan: '$searchTerm~')
            .get(),
        budget: const Duration(seconds: 5),
        isCancellation: _isCancellation,
      );

      final items = _mapDocsSafely(snapshot.docs);

      return Result.success(items);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }
}

/// Offline-first repository implementation (AL7/AL26).
///
/// Works from the local cache when offline: writes made offline are queued
/// in [_offlineCache], mirrored to sqflite via [AppDB] (surviving restarts),
/// and flushed with [syncOfflineChanges] when connectivity returns.
class OfflineCapableRepository<T> extends BaseRepository<T> {
  static const int _maxOfflineCacheSize = 100;
  final Map<String, T> _offlineCache = {};
  bool _isOnline = true;

  /// Persistence backend (AL7/AL26). Defaults to sqflite via
  /// [AppDbOfflineCacheStore]; inject [InMemoryOfflineCacheStore] in tests.
  late final OfflineCacheStore _store;

  /// AN2: completes when the disk-backed restore finishes. Await before
  /// reading offline-first in startup paths to avoid racing the sqflite load.
  late final Future<void> ready;

  OfflineCapableRepository({
    required super.collectionName,
    super.firestore,
    OfflineCacheStore? store,
  }) {
    _store = store ?? AppDbOfflineCacheStore();
    // AL19: restore errors are reported, never unhandled async exceptions.
    ready = _restoreOfflineCache();
    safeUnawaited(() => ready, context: 'Repository.restore:$collectionName');
  }

  @override
  T fromFirestore(Map<String, Object?> data) {
    throw UnimplementedError('Subclasses must implement fromFirestore');
  }

  @override
  Map<String, Object?> toFirestore(T item) {
    throw UnimplementedError('Subclasses must implement toFirestore');
  }

  /// Set connectivity status
  void setOnlineStatus(bool isOnline) {
    _isOnline = isOnline;
  }

  /// Override create to use offline cache
  @override
  Future<Result<String>> create(T item) async {
    if (!_isOnline) {
      // Evict oldest entries if cache is full
      if (_offlineCache.length >= _maxOfflineCacheSize) {
        final keysToRemove = _offlineCache.keys
            .take(_offlineCache.length - _maxOfflineCacheSize + 1)
            .toList();
        for (final key in keysToRemove) {
          _offlineCache.remove(key);
        }
      }
      // Create locally with temporary ID
      final tempId = 'offline_${const Uuid().v4()}';
      _offlineCache[tempId] = item;
      await _persistOfflineCache();
      AppLogger.debug('Repository', 'Document created offline: $tempId');
      return Result.success(tempId);
    }

    return super.create(item);
  }

  /// Get from offline cache if available
  Future<Result<T?>> readOfflineFirst(String documentId) async {
    if (_offlineCache.containsKey(documentId)) {
      AppLogger.debug(
        'Repository',
        'Document loaded from offline cache: $documentId',
      );
      return Result.success(_offlineCache[documentId]);
    }

    return super.read(documentId);
  }

  /// Sync offline changes when back online
  Future<Result<void>> syncOfflineChanges() async {
    if (_isOnline && _offlineCache.isNotEmpty) {
      try {
        final batch = firestore.batch();

        for (final entry in _offlineCache.entries) {
          batch.set(
            firestore.collection(collectionName).doc(entry.key),
            toFirestore(entry.value),
          );
        }

        await AppLogger.measure<void>(
          category: 'network',
          operation: 'offline_cache.sync',
          action: batch.commit,
          budget: const Duration(seconds: 5),
          isCancellation: _isCancellation,
        );
        _offlineCache.clear();
        await _persistOfflineCache();

        AppLogger.info('Repository', 'Offline changes synced to server');
        return Result.success(null);
      } catch (e, stackTrace) {
        return Result.failure(ErrorHandler.handleException(e, stackTrace));
      }
    }

    return Result.success(null);
  }

  /// Get offline cache size
  int getOfflineCacheSize() {
    return _offlineCache.length;
  }

  /// AN2: explicit re-restore from disk (e.g. after a failed persist or in
  /// tests simulating a restart without constructing a new repository).
  Future<void> restoreOfflineCache() => _restoreOfflineCache();

  /// AN2/AN4: drops one queued offline write (memory + disk).
  Future<void> removeOfflineEntry(String documentId) async {
    _offlineCache.remove(documentId);
    await _persistOfflineCache();
  }

  /// AN2/AN4: clears the whole offline queue (memory + disk), e.g. on logout.
  Future<void> clearOfflineCache() async {
    _offlineCache.clear();
    await _persistOfflineCache();
  }

  // ── Persistence (AL7/AL26: sqflite-backed, survives restarts) ──────────
  //
  // Offline-first wiring: the in-memory [_offlineCache] is mirrored through
  // [_store] ([AppDbOfflineCacheStore] → sqflite `kv` table in production,
  // in-memory in tests) on every mutation and rehydrated in the
  // constructor, so offline writes survive process death. Serialization goes
  // through [toFirestore]/[fromFirestore], keeping one canonical mapping.
  Future<void> _persistOfflineCache() async {
    try {
      final encoded = <String, String>{};
      for (final entry in _offlineCache.entries) {
        try {
          encoded[entry.key] = jsonEncode(toFirestore(entry.value));
        } catch (e, st) {
          AppLogger.warn(
            'Repository',
            'Skipping unserializable offline entry ${entry.key}: $e',
            e,
            st,
          );
        }
      }
      await AppLogger.measure<void>(
        category: 'storage',
        operation: 'offline_cache.persist',
        action: () => _store.save(collectionName, encoded),
        budget: const Duration(seconds: 2),
        isCancellation: _isCancellation,
      );
    } catch (e, st) {
      AppLogger.warn(
        'Repository',
        'Failed to persist offline cache: $e',
        e,
        st,
      );
    }
  }

  Future<void> _restoreOfflineCache() async {
    try {
      final decoded = await AppLogger.measure<Map<String, String>>(
        category: 'storage',
        operation: 'offline_cache.restore',
        action: () => _store.load(collectionName),
        budget: const Duration(seconds: 2),
        isCancellation: _isCancellation,
      );
      for (final entry in decoded.entries) {
        try {
          final map = jsonDecode(entry.value) as Map<String, Object?>;
          _offlineCache[entry.key] = fromFirestore(map);
        } catch (e, st) {
          AppLogger.warn(
            'Repository',
            'Skipping offline cache entry ${entry.key}: $e',
            e,
            st,
          );
        }
      }
    } catch (e, st) {
      AppLogger.warn(
        'Repository',
        'Failed to restore offline cache: $e',
        e,
        st,
      );
    }
  }
}
