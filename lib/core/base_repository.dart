import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import 'package:anime_waifu/utils/app_logger.dart';

import 'error_handler.dart';

/// Base Repository Abstract Class
/// Provides common CRUD operations for all repositories
abstract class BaseRepository<T> {
  final FirebaseFirestore firestore;
  final String collectionName;

  BaseRepository({
    required this.collectionName,
    FirebaseFirestore? firestore,
  }) : firestore = firestore ?? FirebaseFirestore.instance;

  /// Convert Firestore document to model
  T fromFirestore(Map<String, dynamic> data);

  /// Convert model to Firestore document
  Map<String, dynamic> toFirestore(T item);

  /// Maps query documents to models, skipping any single document that fails
  /// to parse instead of letting one malformed document throw and poison the
  /// entire result set.
  List<T> _mapDocsSafely(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final items = <T>[];
    for (final doc in docs) {
      try {
        items.add(fromFirestore(doc.data()));
      } catch (e) {
        AppLogger.warn('Repository', 'Skipping unparseable doc ${doc.id} in $collectionName: $e');
      }
    }
    return items;
  }

  /// Create a new document
  Future<Result<String>> create(T item) async {
    try {
      final docRef = await firestore
          .collection(collectionName)
          .add(toFirestore(item));

      AppLogger.debug('Repository', 'Document created: ${docRef.id}');
      return Result.success(docRef.id);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Read a single document
  Future<Result<T?>> read(String documentId) async {
    try {
      final snapshot =
          await firestore.collection(collectionName).doc(documentId).get();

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
      await firestore
          .collection(collectionName)
          .doc(documentId)
          .update(toFirestore(item));

      AppLogger.debug('Repository', 'Document updated: $documentId');
      return Result.success(null);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Delete a document
  Future<Result<void>> delete(String documentId) async {
    try {
      await firestore.collection(collectionName).doc(documentId).delete();

      AppLogger.debug('Repository', 'Document deleted: $documentId');
      return Result.success(null);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Get all documents
  Future<Result<List<T>>> getAll() async {
    try {
      final snapshot = await firestore.collection(collectionName).get();

      final items = _mapDocsSafely(snapshot.docs);

      return Result.success(items);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Query documents with where condition
  Future<Result<List<T>>> where(
    String field,
    dynamic isEqualTo,
  ) async {
    try {
      final snapshot = await firestore
          .collection(collectionName)
          .where(field, isEqualTo: isEqualTo)
          .get();

      final items = _mapDocsSafely(snapshot.docs);

      return Result.success(items);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Query with custom query function
  Future<Result<List<T>>> query(
    Query Function(Query) queryBuilder,
  ) async {
    try {
      Query query = firestore.collection(collectionName);
      query = queryBuilder(query);
      final snapshot = await query.get();

      final items = snapshot.docs
          .map((doc) {
            final raw = doc.data();
            if (raw == null) return null;
            // Null guard before cast — doc.data() may be null (fix #10)
            final data = raw as Map<String, dynamic>;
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
      final snapshot = await firestore.collection(collectionName).count().get();
      final rawCount = snapshot.count;
      if (rawCount == null) {
        AppLogger.warn('Repository',
            'count() returned null for $collectionName — treating as 0 (snapshot: $snapshot)');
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

      await batch.commit();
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

      await batch.commit();
      AppLogger.debug('Repository', 'Batch deleted ${documentIds.length} documents');
      return Result.success(null);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Stream single document in real-time
  Stream<Result<T?>> streamDocument(String documentId) {
    return firestore
        .collection(collectionName)
        .doc(documentId)
        .snapshots()
        .map((snapshot) {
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
    });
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
  Future<Result<List<T>>> search(
    String searchField,
    String searchTerm,
  ) async {
    try {
      final snapshot = await firestore
          .collection(collectionName)
          .where(searchField, isGreaterThanOrEqualTo: searchTerm)
          .where(searchField, isLessThan: '$searchTerm~')
          .get();

      final items = _mapDocsSafely(snapshot.docs);

      return Result.success(items);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }
}

/// User Repository Example Implementation
class UserRepository extends BaseRepository<Map<String, dynamic>> {
  UserRepository() : super(collectionName: 'users');

  @override
  Map<String, dynamic> fromFirestore(Map<String, dynamic> data) {
    return data;
  }

  @override
  Map<String, dynamic> toFirestore(Map<String, dynamic> item) {
    return item;
  }

  /// Get user by email
  Future<Result<Map<String, dynamic>?>> getUserByEmail(String email) async {
    return where('email', email).then((result) {
      if (result.isSuccess) {
        return Result.success(result.data?.firstOrNull);
      }
      return Result.failure(result.error!);
    });
  }
}

/// Message Repository Example Implementation
class MessageRepository extends BaseRepository<Map<String, dynamic>> {
  MessageRepository() : super(collectionName: 'messages');

  @override
  Map<String, dynamic> fromFirestore(Map<String, dynamic> data) {
    return data;
  }

  @override
  Map<String, dynamic> toFirestore(Map<String, dynamic> item) {
    return item;
  }

  /// Get messages for user
  Future<Result<List<Map<String, dynamic>>>> getMessagesForUser(
    String userId,
  ) async {
    return where('userId', userId);
  }

  /// Get messages between users
  Future<Result<List<Map<String, dynamic>>>> getMessagesBetween(
    String userId,
    String characterId,
  ) async {
    return query((q) =>
        q.where('userId', isEqualTo: userId)
         .where('characterId', isEqualTo: characterId)
         .orderBy('createdAt', descending: true));
  }

  /// Stream messages for character
  Stream<Result<List<Map<String, dynamic>>>> streamCharacterMessages(
    String characterId,
  ) {
    return firestore
        .collection(collectionName)
        .where('characterId', isEqualTo: characterId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      try {
        final items = snapshot.docs.map((doc) => doc.data()).toList();
        return Result.success(items);
      } catch (e, stackTrace) {
        return Result.failure(ErrorHandler.handleException(e, stackTrace));
      }
    });
  }
}

/// Offline Repository Implementation
/// Can work with local cache when offline
///
/// TODO(#43): [_offlineCache] is currently in-memory only and is lost on
/// app restart. Persist to SharedPreferences/SQLite (e.g. via
/// [_persistOfflineCache]/[_restoreOfflineCache] stubs below) so offline
/// creations survive restarts. Until then, offline writes are best-effort.
class OfflineCapableRepository<T> extends BaseRepository<T> {
  static const int _maxOfflineCacheSize = 100;
  final Map<String, T> _offlineCache = {};
  bool _isOnline = true;

  OfflineCapableRepository({
    required super.collectionName,
    super.firestore,
  });

  @override
  T fromFirestore(Map<String, dynamic> data) {
    throw UnimplementedError('Subclasses must implement fromFirestore');
  }

  @override
  Map<String, dynamic> toFirestore(T item) {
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
      AppLogger.debug('Repository', 'Document created offline: $tempId');
      return Result.success(tempId);
    }

    return super.create(item);
  }

  /// Get from offline cache if available
  Future<Result<T?>> readOfflineFirst(String documentId) async {
    if (_offlineCache.containsKey(documentId)) {
      AppLogger.debug('Repository', 'Document loaded from offline cache: $documentId');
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

        await batch.commit();
        _offlineCache.clear();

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

  // ── Persistence stubs (TODO #43) ────────────────────────────────────────
  /// Persist current [_offlineCache] to local storage.
  /// Currently a stub — implement with SharedPreferences/SQLite (serialize via
  /// [toFirestore]) to survive app restarts.
  // ignore: unused_element
  Future<void> _persistOfflineCache() async {
    // TODO(#43): Implement persistence, e.g.:
    // final prefs = await SharedPreferences.getInstance();
    // final encoded = _offlineCache.map((k,v) => MapEntry(k, jsonEncode(toFirestore(v))));
    // await prefs.setString('offline_cache_$collectionName', jsonEncode(encoded));
    AppLogger.debug('Repository', '_persistOfflineCache stub called (${_offlineCache.length} items) – not yet persisted');
  }

  /// Restore [_offlineCache] from local storage.
  // ignore: unused_element
  Future<void> _restoreOfflineCache() async {
    // TODO(#43): Implement restoration counterpart to [_persistOfflineCache].
    AppLogger.debug('Repository', '_restoreOfflineCache stub called – not yet implemented');
  }
}


