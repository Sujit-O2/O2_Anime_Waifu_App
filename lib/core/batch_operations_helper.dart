import 'package:anime_waifu/core/error_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Batch Operations Helper
/// Optimizes Firestore writes using batch operations (up to 500 writes per batch)
class BatchOperationsHelper {
  static const int maxBatchSize = 500;
  final FirebaseFirestore _firestore;
  late WriteBatch _currentBatch;
  int _operationCount = 0;
  BatchOperationsHelper({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance {
    _currentBatch = _firestore.batch();
  }

  /// Set document (create or overwrite)
  Future<void> set(
    String collection,
    String documentId,
    Map<String, Object?> data, {
    bool merge = false,
  }) async {
    if (_operationCount >= maxBatchSize) {
      await _flushBatch();
    }

    _currentBatch.set(
      _firestore.collection(collection).doc(documentId),
      data,
      SetOptions(merge: merge),
    );
    _operationCount++;
  }

  /// Update document
  Future<void> update(
    String collection,
    String documentId,
    Map<String, Object?> data,
  ) async {
    if (_operationCount >= maxBatchSize) {
      await _flushBatch();
    }

    _currentBatch.update(
      _firestore.collection(collection).doc(documentId),
      data,
    );
    _operationCount++;
  }

  /// Delete document
  Future<void> delete(String collection, String documentId) async {
    if (_operationCount >= maxBatchSize) {
      await _flushBatch();
    }

    _currentBatch.delete(_firestore.collection(collection).doc(documentId));
    _operationCount++;
  }

  /// Set document field to server timestamp
  Future<void> setServerTimestamp(
    String collection,
    String documentId,
    String field,
  ) async {
    await set(collection, documentId, {
      field: FieldValue.serverTimestamp(),
    }, merge: true);
  }

  /// Increment field value
  Future<void> incrementField(
    String collection,
    String documentId,
    String field,
    num value,
  ) async {
    if (_operationCount >= maxBatchSize) {
      await _flushBatch();
    }

    _currentBatch.update(_firestore.collection(collection).doc(documentId), {
      field: FieldValue.increment(value),
    });
    _operationCount++;
  }

  /// Add array element
  Future<void> addToArray(
    String collection,
    String documentId,
    String field,
    dynamic value,
  ) async {
    if (_operationCount >= maxBatchSize) {
      await _flushBatch();
    }

    _currentBatch.update(_firestore.collection(collection).doc(documentId), {
      field: FieldValue.arrayUnion([value]),
    });
    _operationCount++;
  }

  /// Remove array element
  Future<void> removeFromArray(
    String collection,
    String documentId,
    String field,
    dynamic value,
  ) async {
    if (_operationCount >= maxBatchSize) {
      await _flushBatch();
    }

    _currentBatch.update(_firestore.collection(collection).doc(documentId), {
      field: FieldValue.arrayRemove([value]),
    });
    _operationCount++;
  }

  /// Flush current batch
  Future<void> _flushBatch() async {
    if (_operationCount == 0) return;
    final batchToCommit = _currentBatch;
    final count = _operationCount;
    _currentBatch = _firestore.batch();
    _operationCount = 0;
    try {
      await batchToCommit.commit();
      AppLogger.debug('BatchOps', 'Flushed $count operations');
    } catch (e) {
      AppLogger.error(
        'BatchOps',
        'Error flushing batch ($count operations)',
        e,
      );
      rethrow;
    }
  }

  /// Commit all pending operations
  Future<void> commit() async {
    try {
      // Flush current batch if has operations
      if (_operationCount > 0) {
        await _flushBatch();
      }

      AppLogger.debug(
        'BatchOps',
        'All batch operations committed successfully',
      );
    } catch (e) {
      AppLogger.error('BatchOps', 'Error committing batches', e);
      rethrow;
    }
  }

  /// Get pending operations count
  int getPendingOperations() {
    return _operationCount;
  }

  /// Clear all pending operations
  void clear() {
    AppLogger.warn(
      'BatchOps',
      'Clearing $_operationCount pending operations — data will be lost',
    );
    _currentBatch = _firestore.batch();
    _operationCount = 0;
  }

  static const int _maxBatchSize = 500;

  /// Batch update multiple documents
  static Future<Result<void>> batchUpdateDocuments(
    String collection,
    Map<String, Map<String, Object?>> updates,
  ) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final entries = updates.entries.toList();

      // Split into batches of 500
      for (var i = 0; i < entries.length; i += _maxBatchSize) {
        final batch = firestore.batch();
        final end = (i + _maxBatchSize < entries.length)
            ? i + _maxBatchSize
            : entries.length;

        for (var j = i; j < end; j++) {
          batch.update(
            firestore.collection(collection).doc(entries[j].key),
            entries[j].value,
          );
        }

        await batch.commit();
      }

      AppLogger.debug('BatchOps', 'Batch updated ${updates.length} documents');
      return Result.success(null);
    } on FirebaseException catch (e, stackTrace) {
      AppLogger.warn(
        'BatchOps',
        'Batch update failed for $collection: ${e.code} ${e.message}',
      );
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    } catch (e, stackTrace) {
      AppLogger.warn('BatchOps', 'Batch update failed for $collection: $e');
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Batch delete multiple documents
  static Future<Result<void>> batchDeleteDocuments(
    String collection,
    List<String> documentIds,
  ) async {
    try {
      final firestore = FirebaseFirestore.instance;

      // Split into batches of 500
      for (var i = 0; i < documentIds.length; i += _maxBatchSize) {
        final batch = firestore.batch();
        final end = (i + _maxBatchSize < documentIds.length)
            ? i + _maxBatchSize
            : documentIds.length;

        for (var j = i; j < end; j++) {
          batch.delete(firestore.collection(collection).doc(documentIds[j]));
        }

        await batch.commit();
      }

      AppLogger.debug(
        'BatchOps',
        'Batch deleted ${documentIds.length} documents',
      );
      return Result.success(null);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Batch create multiple documents
  static Future<Result<void>> batchCreateDocuments(
    String collection,
    Map<String, Map<String, Object?>> documents,
  ) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final entries = documents.entries.toList();

      // Split into batches of 500
      for (var i = 0; i < entries.length; i += _maxBatchSize) {
        final batch = firestore.batch();
        final end = (i + _maxBatchSize < entries.length)
            ? i + _maxBatchSize
            : entries.length;

        for (var j = i; j < end; j++) {
          batch.set(
            firestore.collection(collection).doc(entries[j].key),
            entries[j].value,
          );
        }

        await batch.commit();
      }

      AppLogger.debug(
        'BatchOps',
        'Batch created ${documents.length} documents',
      );
      return Result.success(null);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Batch mixed operations
  static Future<Result<void>> batchMixedOperations(
    List<BatchOperation> operations,
  ) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();

      for (final op in operations) {
        switch (op.type) {
          case OperationType.set:
            final setData = op.data;
            if (setData != null) {
              batch.set(
                firestore.collection(op.collection).doc(op.documentId),
                setData,
              );
            } else {
              AppLogger.error(
                'BatchOps',
                'Skipping set operation for ${op.collection}/${op.documentId}: data is null',
              );
            }
            break;
          case OperationType.update:
            final updateData = op.data;
            if (updateData != null) {
              batch.update(
                firestore.collection(op.collection).doc(op.documentId),
                updateData,
              );
            } else {
              AppLogger.error(
                'BatchOps',
                'Skipping update operation for ${op.collection}/${op.documentId}: data is null',
              );
            }
            break;
          case OperationType.delete:
            batch.delete(
              firestore.collection(op.collection).doc(op.documentId),
            );
            break;
        }
      }

      await batch.commit();
      AppLogger.debug(
        'BatchOps',
        'Batch executed ${operations.length} mixed operations',
      );
      return Result.success(null);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }
}

/// Batch operation types
enum OperationType { set, update, delete }

/// Batch operation model
class BatchOperation {
  final OperationType type;
  final String collection;
  final String documentId;
  final Map<String, Object?>? data;

  BatchOperation({
    required this.type,
    required this.collection,
    required this.documentId,
    this.data,
  });
}
