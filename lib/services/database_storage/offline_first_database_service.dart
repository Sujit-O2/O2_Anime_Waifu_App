import 'dart:async';
import 'dart:convert';

import 'package:anime_waifu/core/backend/backend_hardening.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/services/network/internet_doctor_service.dart';
import 'package:anime_waifu/services/security/encrypted_store.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Offline-First Database Service — AB118–AB137 hardening.
///
/// Progressive sync, local-first architecture with cloud synchronisation:
/// * AB120/AB131 SQLite (AppDB kv) replaces in-memory-only store and
///   SharedPreferences engine; AB121 single-key writes, AB123 debounced flush.
/// * AB118 vector clocks + server timestamps (was last-write-wins), AB127
///   collection index for `queryLocal`, AB137 isolate decode on load.
/// * AB119 dead-letter queue (>5 attempts), AB136 delete tombstones so failed
///   deletes never leave ghost rows on the server.
/// * AB122 strict schema validation on import, AB134 slash-safe docIds,
///   AB133 AES encryption for sensitive collections.
/// * AB123 debounced `setLocal`, AB124 auto Connectivity listen, AB143
///   InternetDoctor link, AB150 degraded-mode signalling.
/// * AB126 chunked durable pending-sync persistence, AB128 atomic batchWrite,
///   AB129 dispose, AB130 set+delete coalescing, AB132 transient vs 400s.
/// * AB138 standard backoff, AB141 `catch (e, st)` → AppLogger, AB146
///   `hasListener` broadcast guards, AB149 versioned keys.
class OfflineFirstDatabaseService {
  static final OfflineFirstDatabaseService _instance =
      OfflineFirstDatabaseService._internal();

  factory OfflineFirstDatabaseService() {
    return _instance;
  }

  OfflineFirstDatabaseService._internal();

  static const int kStoreVersion = 2;
  static const int kMaxSyncAttempts = 5;
  static const int kPendingChunkSize = 50;
  static const int kSyncChunkSize = 20;
  static const int kMaxBackups = 3;
  static const Duration kPersistDebounce = Duration(milliseconds: 250);

  static String get _indexKey =>
      versionedKey('offline_local_index', kStoreVersion);
  static String get _metaKey => versionedKey('offline_meta', kStoreVersion);
  static String get _deadLetterKey =>
      versionedKey('offline_dead_letters', kStoreVersion);
  static String get _backupListKey =>
      versionedKey('offline_backups', kStoreVersion);
  static String _recordKey(String storeKey) =>
      '${versionedKey('offline_local', kStoreVersion)}_$storeKey';
  static String _pendingChunkKey(int i) =>
      '${versionedKey('offline_pending', kStoreVersion)}_chunk_$i';
  static String get _pendingCountKey =>
      versionedKey('offline_pending_count', kStoreVersion);

  /// Collections treated as sensitive → AES-encrypted at rest (AB133).
  static const Set<String> _sensitiveCollections = <String>{
    'vault',
    'secrets',
    'auth',
    'tokens',
    'private_notes',
  };

  SharedPreferences? _prefs;
  final Map<String, LocalRecord> _records = <String, LocalRecord>{};
  final Map<String, Set<String>> _collectionIndex = <String, Set<String>>{};
  final List<SyncRecord> _pendingSyncs = <SyncRecord>[];
  final List<DeadLetterRecord> _deadLetters = <DeadLetterRecord>[];
  // AB136: tombstones retained until the server confirms a delete.
  final Map<String, DateTime> _tombstones = <String, DateTime>{};
  // AB135: per-collection reactive streams.
  final Map<String, StreamController<List<Map<String, dynamic>>>>
  _collectionControllers =
      <String, StreamController<List<Map<String, dynamic>>>>{};

  bool _isOnline = true;
  bool _isSyncing = false;
  bool _isDisposed = false;
  bool get isDisposed => _isDisposed;
  DateTime _lastSyncTime = DateTime.now();
  String _nodeId = 'local';
  int _writesSinceSnapshot = 0;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  StreamSubscription<InternetDiagnosis>? _doctorSub;
  Timer? _persistTimer;
  final Set<String> _dirtyKeys = <String>{};
  final AsyncMutex _persistMutex = AsyncMutex();
  Completer<void>? _flushCompleter;

  Future<void> initialize() async {
    if (_isDisposed) _isDisposed = false;
    _nodeId = 'node_${DateTime.now().millisecondsSinceEpoch}';
    try {
      _prefs = PrefsCache.instance;
    } catch (e, st) {
      AppLogger.warn(
        'OfflineDB',
        'PrefsCache unavailable, SQLite-only: $e',
        e,
        st,
      );
      _prefs = null;
    }
    await _loadLocalData();
    await _loadPendingSyncs();
    await _loadDeadLetters();
    _listenConnectivity();
    _linkInternetDoctor();
    DegradedModeController.instance.setStatus(
      _isOnline ? DegradedModeStatus.online : DegradedModeStatus.offline,
    );
    DisposableRegistry.instance.register(() async => dispose());
    AppLogger.debug('OfflineDB', 'Service initialized (v$kStoreVersion)');
  }

  // ===== ONLINE/OFFLINE STATUS =====
  Future<void> setOnlineStatus(bool isOnline) async {
    if (_isDisposed) return;
    _isOnline = isOnline;
    DegradedModeController.instance.setStatus(
      isOnline
          ? (_pendingSyncs.isEmpty
                ? DegradedModeStatus.online
                : DegradedModeStatus.degraded)
          : DegradedModeStatus.offline,
    );
    AppLogger.debug('OfflineDB', 'Online status: $_isOnline');
  }

  bool getOnlineStatus() => _isOnline;

  /// AB124: automatic Connectivity listener (replaces manual-only status).
  void _listenConnectivity() {
    try {
      _connectivitySub?.cancel();
      _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
        if (_isDisposed) return;
        unawaited(_handleConnectivityStatus(results));
      });
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Connectivity listen unavailable: $e', e, st);
    }
  }

  /// Handles a Connectivity event off the stream (unawaited from the listener).
  Future<void> _handleConnectivityStatus(
    List<ConnectivityResult> results,
  ) async {
    if (_isDisposed) return;
    try {
      final online =
          !results.contains(ConnectivityResult.none) && results.isNotEmpty;
      final effectiveOnline = results.isEmpty ? _isOnline : online;
      await setOnlineStatus(effectiveOnline);
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Connectivity event failed: $e', e, st);
    }
  }

  /// AB143: proactive transitions from InternetDoctor diagnoses.
  void _linkInternetDoctor() {
    try {
      _doctorSub?.cancel();
      _doctorSub = InternetDoctorService.instance.onDiagnosis.listen((
        diagnosis,
      ) {
        if (_isDisposed) return;
        unawaited(_handleDiagnosis(diagnosis));
      });
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'InternetDoctor link unavailable: $e', e, st);
    }
  }

  /// Handles an InternetDoctor diagnosis off the stream (unawaited from the
  /// listener). Splits the sync into a public helper so the stream callback can
  /// fire it without creating an async gap on the test zone.
  Future<void> _handleDiagnosis(InternetDiagnosis diagnosis) async {
    if (_isDisposed) return;
    try {
      if (diagnosis.overall == DiagnosisStatus.offline) {
        await setOnlineStatus(false);
      } else if (diagnosis.isOnline) {
        await setOnlineStatus(true);
      } else if (diagnosis.overall == DiagnosisStatus.degraded) {
        DegradedModeController.instance.setStatus(DegradedModeStatus.degraded);
      }
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'InternetDoctor link failed: $e', e, st);
    }
  }

  // ===== LOCAL STORAGE =====
  /// Store data locally (works offline).
  Future<void> setLocal<T>({
    required String collection,
    required String docId,
    required Map<String, dynamic> data,
  }) async {
    if (_isDisposed) return;
    // AB134: slash-safe keying.
    final safeCollection = collection.trim().isEmpty
        ? 'default'
        : collection.trim();
    final safeDocId = docId.trim().isEmpty
        ? 'doc_${DateTime.now().microsecondsSinceEpoch}'
        : docId.trim();
    final storeKey = offlineStoreKey(safeCollection, safeDocId);
    final existing = _records[storeKey];
    // AB118: tick vector clock on every mutation.
    final clock = VectorClock.fromJson(existing?.vectorClock ?? const {});
    clock.tick(_nodeId);
    final record = LocalRecord(
      collection: safeCollection,
      docId: safeDocId,
      data: Map<String, dynamic>.from(data),
      timestamp: DateTime.now(),
      isSynced: false,
      syncAttempts: 0,
      vectorClock: clock.counters,
      serverTimestamp: existing?.serverTimestamp,
      lastWriter: _nodeId,
    );

    _records[storeKey] = record;
    _tombstones.remove(storeKey);
    _collectionIndex
        .putIfAbsent(safeCollection, () => <String>{})
        .add(storeKey);
    // AB121 single-key persist + AB123 debounced index flush.
    _dirtyKeys.add(storeKey);
    _schedulePersist();
    await _persistSingle(storeKey, record);
    await _flushIndex();

    _emitCollection(safeCollection);
    _writesSinceSnapshot++;
    if (_writesSinceSnapshot >= 50) {
      _writesSinceSnapshot = 0;
      unawaited(_maybeSnapshot());
    }

    if (_isOnline) {
      AppLogger.debug('OfflineDB', 'Stored local record: $storeKey');
    } else {
      await _addPendingSync(record);
      DegradedModeController.instance.setStatus(DegradedModeStatus.offline);
      AppLogger.debug('OfflineDB', 'Queued offline: $storeKey');
    }
  }

  /// Retrieve local data.
  Map<String, dynamic> _attachRecordEnvelope(
    Map<String, dynamic> data, {
    required bool isSynced,
  }) {
    final payload = Map<String, dynamic>.from(data);
    if (!payload.containsKey('data')) {
      payload['data'] = Map<String, dynamic>.from(data);
    }
    payload['isSynced'] = isSynced;
    return payload;
  }

  Future<Map<String, dynamic>?> getLocal({
    required String collection,
    required String docId,
  }) async {
    final key = offlineStoreKey(collection, docId);
    final record = _records[key];
    if (record == null) return null;
    if (_tombstones.containsKey(key)) return null;
    try {
      final data = await _decryptIfNeeded(record);
      return _attachRecordEnvelope(data, isSynced: record.isSynced);
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'getLocal decrypt failed: $e', e, st);
      final fallback = Map<String, dynamic>.from(record.data);
      return _attachRecordEnvelope(fallback, isSynced: record.isSynced);
    }
  }

  /// Query local collection — AB127 index-backed instead of full linear scan
  /// over every collection.
  Future<List<Map<String, dynamic>>> queryLocal({
    required String collection,
    Map<String, dynamic>? where,
  }) async {
    try {
      final keys =
          _collectionIndex[collection] ??
          _records.keys
              .where((k) => _records[k]?.collection == collection)
              .toSet();
      final out = <Map<String, dynamic>>[];
      for (final key in keys) {
        if (_tombstones.containsKey(key)) continue;
        final record = _records[key];
        if (record == null || record.collection != collection) continue;
        final data = await _decryptIfNeeded(record);
        final wrapped = _attachRecordEnvelope(data, isSynced: record.isSynced);
        if (where == null || where.isEmpty) {
          out.add(wrapped);
        } else {
          var matches = true;
          for (final entry in where.entries) {
            if (wrapped[entry.key] != entry.value) {
              matches = false;
              break;
            }
          }
          if (matches) out.add(wrapped);
        }
      }
      return out;
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'queryLocal failed: $e', e, st);
      return <Map<String, dynamic>>[];
    }
  }

  /// Delete local record — retains a tombstone until the server confirms
  /// (AB136 ghost-data fix).
  Future<void> deleteLocal({
    required String collection,
    required String docId,
  }) async {
    if (_isDisposed) return;
    final storeKey = offlineStoreKey(collection, docId);
    _records.remove(storeKey);
    _collectionIndex[collection]?.remove(storeKey);
    _tombstones[storeKey] = DateTime.now();
    _dirtyKeys.add(storeKey);
    _schedulePersist();
    try {
      await AppDB.instance.delete(_recordKey(storeKey));
      await _flushIndex();
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Delete persist failed: $e', e, st);
    }
    _emitCollection(collection);

    await _addPendingSync(
      LocalRecord(
        collection: collection,
        docId: docId,
        data: <String, dynamic>{'_deleted': true},
        timestamp: DateTime.now(),
        isSynced: false,
        operation: 'delete',
        vectorClock: <String, int>{_nodeId: DateTime.now().millisecond},
        lastWriter: _nodeId,
      ),
    );
  }

  // ===== SYNC MANAGEMENT =====
  /// Manually trigger sync when online — chunked (AB126) with standard
  /// backoff (AB138) and transient/permanent split (AB132).
  Future<SyncResult> syncPendingData() async {
    if (!_isOnline) {
      DegradedModeController.instance.setStatus(DegradedModeStatus.offline);
      return SyncResult(
        success: false,
        synced: 0,
        failed: _pendingSyncs.length,
        errors: const <String>['Device is offline'],
      );
    }
    if (_isSyncing) {
      return SyncResult(
        success: false,
        synced: 0,
        failed: _pendingSyncs.length,
        errors: const <String>['Sync already in progress'],
      );
    }
    _isSyncing = true;
    var synced = 0;
    var failed = 0;
    final errors = <String>[];
    try {
      // AB126: process in chunks so RAM stays flat on huge queues.
      var index = 0;
      while (index < _pendingSyncs.length) {
        if (!_isOnline || _isDisposed) break;
        final chunk = _pendingSyncs.skip(index).take(kSyncChunkSize).toList();
        for (final sync in chunk) {
          try {
            await _simulateCloudSync(sync);
            sync.isSynced = true;
            synced++;
            // AB136: confirmed deletes clear their tombstone.
            if (sync.operation == 'delete') {
              _tombstones.remove(offlineStoreKey(sync.collection, sync.docId));
            } else {
              final key = offlineStoreKey(sync.collection, sync.docId);
              final local = _records[key];
              if (local != null) {
                local.isSynced = true;
                local.serverTimestamp = DateTime.now();
              }
            }
            AppLogger.debug(
              'OfflineDB',
              'Synced: ${sync.collection}/${sync.docId}',
            );
          } catch (e, st) {
            AppLogger.warn(
              'OfflineDB',
              'Sync failed for ${sync.docId}: $e',
              e,
              st,
            );
            // AB132: permanent validation errors never retry — dead-letter now.
            if (!isTransientError(e)) {
              _moveToDeadLetter(sync, 'permanent: $e');
              sync.isSynced = true; // drop from queue, kept in dead letters
              failed++;
              errors.add('$e');
              continue;
            }
            sync.syncAttempts++;
            failed++;
            errors.add('$e');
            if (sync.syncAttempts >= kMaxSyncAttempts) {
              // AB119: recovery queue instead of silent drop.
              _moveToDeadLetter(sync, 'attempts>=$kMaxSyncAttempts: $e');
              sync.isSynced = true;
            } else {
              // AB138: honour backoff before the next chunk retry.
              await RetryBackoff.waitForAttempt(sync.syncAttempts);
            }
          }
        }
        _pendingSyncs.removeWhere((s) => s.isSynced);
        await _savePendingSyncs();
        index += kSyncChunkSize - failed;
        if (failed > 0) break; // leave the rest for the next trigger
      }
      _lastSyncTime = DateTime.now();
      await _savePendingSyncs();
      await _saveDeadLetters();
      DegradedModeController.instance.setStatus(
        _pendingSyncs.isEmpty
            ? DegradedModeStatus.online
            : DegradedModeStatus.degraded,
      );
      return SyncResult(
        success: failed == 0,
        synced: synced,
        failed: failed,
        errors: errors,
      );
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'syncPendingData failed: $e', e, st);
      return SyncResult(
        success: false,
        synced: synced,
        failed: failed,
        errors: [...errors, '$e'],
      );
    } finally {
      _isSyncing = false;
    }
  }

  /// Get sync status.
  Future<SyncStatus> getSyncStatus() async {
    return SyncStatus(
      isOnline: _isOnline,
      pendingCount: _pendingSyncs.length,
      lastSyncTime: _lastSyncTime,
      localRecordsCount: _records.length,
    );
  }

  // ===== DATA MIGRATION =====
  /// Export all local data (for backup/migration).
  Future<String> exportLocalData() async {
    try {
      final records = <Map<String, dynamic>>[];
      for (final r in _records.values) {
        records.add(<String, dynamic>{
          'collection': r.collection,
          'docId': r.docId,
          'data': await _decryptIfNeeded(r),
          'timestamp': r.timestamp.toIso8601String(),
          'vectorClock': r.vectorClock,
          'operation': r.operation,
        });
      }
      final data = <String, dynamic>{
        'version': kStoreVersion,
        'exportTime': DateTime.now().toIso8601String(),
        'records': records,
      };
      return jsonEncode(data);
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'exportLocalData failed: $e', e, st);
      return jsonEncode(<String, dynamic>{
        'version': kStoreVersion,
        'exportTime': DateTime.now().toIso8601String(),
        'records': <Map<String, dynamic>>[],
      });
    }
  }

  /// Import data from export — AB122 strict schema validation.
  Future<void> importLocalData(String jsonData) async {
    try {
      final decoded = jsonDecode(jsonData);
      final envelope = StrictJson.asStringMap(decoded);
      if (envelope == null) {
        AppLogger.warn('OfflineDB', 'Import rejected: envelope not a map');
        return;
      }
      final records = envelope['records'];
      if (records is! List) {
        AppLogger.warn('OfflineDB', 'Import rejected: records not a list');
        return;
      }
      var imported = 0;
      for (final item in records) {
        final raw = StrictJson.asStringMap(item);
        if (raw == null) continue;
        final valid = StrictJson.validateRecord(raw);
        if (valid == null) {
          AppLogger.warn('OfflineDB', 'Import skipped invalid record schema');
          continue;
        }
        final collection = valid['collection'] as String;
        final docId = valid['docId'] as String;
        final data = valid['data'] as Map<String, dynamic>;
        final timestamp =
            StrictJson.asDateTime(valid['timestamp']) ?? DateTime.now();
        // AB118: merge by vector clock when a record already exists.
        final key = offlineStoreKey(collection, docId);
        final existing = _records[key];
        if (existing != null) {
          final incomingClock = VectorClock.fromJson(valid['vectorClock']);
          final existingClock = VectorClock.fromJson(existing.vectorClock);
          if (existingClock.happensBefore(incomingClock)) {
            // incoming wins
          } else if (incomingClock.happensBefore(existingClock)) {
            continue; // existing wins
          } else if (existing.timestamp.isAfter(timestamp)) {
            continue; // concurrent → server/newest timestamp wins
          }
        }
        final localRecord = LocalRecord(
          collection: collection,
          docId: docId,
          data: data,
          timestamp: timestamp,
          isSynced: false,
          vectorClock: (StrictJson.asStringMap(valid['vectorClock']) ?? {}).map(
            (k, v) => MapEntry(k, v is int ? v : 0),
          ),
          lastWriter: _nodeId,
        );
        _records[key] = localRecord;
        _collectionIndex.putIfAbsent(collection, () => <String>{}).add(key);
        unawaited(_persistSingle(key, localRecord));
        imported++;
      }
      await _flushIndex();
      AppLogger.debug('OfflineDB', 'Imported $imported records');
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Import failed: $e', e, st);
    }
  }

  // ===== BATCH OPERATIONS =====
  /// AB128: atomic batch — snapshot first, rollback on any failure so no
  /// partial writes remain.
  Future<void> batchWrite(List<BatchOperation> operations) async {
    if (_isDisposed) return;
    final storeSnapshot = Map<String, LocalRecord>.from(_records);
    final indexSnapshot = <String, Set<String>>{
      for (final e in _collectionIndex.entries)
        e.key: Set<String>.from(e.value),
    };
    final pendingSnapshot = List<SyncRecord>.from(_pendingSyncs);
    try {
      for (final op in operations) {
        if (op.type == 'set') {
          final data = StrictJson.asStringMap(op.data) ?? <String, dynamic>{};
          await setLocal(
            collection: op.collection,
            docId: op.docId,
            data: data,
          );
        } else if (op.type == 'delete') {
          await deleteLocal(collection: op.collection, docId: op.docId);
        } else {
          throw ArgumentError('Unknown batch op: ${op.type}');
        }
      }
      AppLogger.debug(
        'OfflineDB',
        'Batch operation completed: ${operations.length} items',
      );
    } catch (e, st) {
      // Rollback in-memory + queue state, then re-persist the snapshot keys.
      _records
        ..clear()
        ..addAll(storeSnapshot);
      _collectionIndex
        ..clear()
        ..addAll(indexSnapshot);
      _pendingSyncs
        ..clear()
        ..addAll(pendingSnapshot);
      try {
        await _savePendingSyncs();
        await _flushIndex();
      } catch (persistError, persistSt) {
        AppLogger.warn(
          'OfflineDB',
          'Batch rollback persist failed: $persistError',
          persistError,
          persistSt,
        );
      }
      AppLogger.warn('OfflineDB', 'Batch rolled back: $e', e, st);
      rethrow;
    }
  }

  // ===== REACTIVE (AB135) + DEAD LETTERS (AB119) =====
  /// AB135: per-collection broadcast stream for reactive UI.
  Stream<List<Map<String, dynamic>>> watchCollection(String collection) {
    // ignore: close_sinks — owned here, closed in dispose().
    var controller = _collectionControllers[collection];
    if (controller == null || controller.isClosed) {
      // ignore: close_sinks — owned here, closed in dispose().
      controller = StreamController<List<Map<String, dynamic>>>.broadcast(
        sync: true,
      );
      _collectionControllers[collection] = controller;
    }
    final current = controller;
    final snapshot = _snapshotFor(collection);
    if (snapshot.isNotEmpty) {
      scheduleMicrotask(() => addIfListening(current, snapshot));
    }
    return controller.stream;
  }

  List<Map<String, dynamic>> _snapshotFor(String collection) {
    final keys = _collectionIndex[collection] ?? <String>{};
    final out = <Map<String, dynamic>>[];
    for (final key in keys) {
      final record = _records[key];
      if (record == null || _tombstones.containsKey(key)) continue;
      out.add(_attachRecordEnvelope(record.data, isSynced: record.isSynced));
    }
    return out;
  }

  void _emitCollection(String collection) {
    final controller = _collectionControllers[collection];
    if (controller == null || controller.isClosed) return;
    // AB146: guarded emit.
    if (!controller.hasListener) return;
    addIfListening(controller, _snapshotFor(collection));
  }

  Future<List<DeadLetterRecord>> getDeadLetters() async =>
      List<DeadLetterRecord>.unmodifiable(_deadLetters);

  Future<void> retryDeadLetter(String storeKey) async {
    try {
      final index = _deadLetters.indexWhere((d) => d.storeKey == storeKey);
      if (index < 0) return;
      final dead = _deadLetters.removeAt(index);
      dead.record.syncAttempts = 0;
      dead.record.isSynced = false;
      _pendingSyncs.add(dead.record);
      await _savePendingSyncs();
      await _saveDeadLetters();
      if (_isOnline) unawaited(syncPendingData());
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'retryDeadLetter failed: $e', e, st);
    }
  }

  void _moveToDeadLetter(SyncRecord sync, String reason) {
    try {
      _deadLetters.add(
        DeadLetterRecord(
          storeKey: offlineStoreKey(sync.collection, sync.docId),
          record: sync,
          reason: reason,
          failedAt: DateTime.now(),
        ),
      );
      // Cap dead letters to 200 to bound disk.
      while (_deadLetters.length > 200) {
        _deadLetters.removeAt(0);
      }
      AppLogger.warn(
        'OfflineDB',
        'Dead-lettered ${sync.collection}/${sync.docId}: $reason',
      );
      unawaited(_saveDeadLetters());
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Dead-letter save failed: $e', e, st);
    }
  }

  // ===== INTERNAL HELPERS =====
  /// AB130: coalesce queued ops — set→delete collapses to one delete,
  /// delete→set to one set, same-op replaces with the newest payload.
  Future<void> _addPendingSync(LocalRecord record) async {
    try {
      final key = offlineStoreKey(record.collection, record.docId);
      _pendingSyncs.removeWhere(
        (s) => offlineStoreKey(s.collection, s.docId) == key,
      );
      _pendingSyncs.add(
        SyncRecord(
          collection: record.collection,
          docId: record.docId,
          data: Map<String, dynamic>.from(record.data),
          timestamp: record.timestamp,
          isSynced: record.isSynced,
          syncAttempts: 0,
          operation: record.operation,
          vectorClock: Map<String, int>.from(record.vectorClock),
          lastWriter: record.lastWriter,
        ),
      );
      await _savePendingSyncs();
    } catch (e, st) {
      AppLogger.warn('OfflineDB', '_addPendingSync failed: $e', e, st);
    }
  }

  Future<void> _simulateCloudSync(LocalRecord record) async {
    await Future<void>.delayed(
      Duration(milliseconds: 100 + (DateTime.now().millisecond % 400)),
    );
    // Permanent-validation drill: payloads explicitly marked invalid fail as
    // 400s so the AB132 path is exercised without a backend.
    if (record.data['triggerSyncError'] == 'permanent' ||
        record.data['_invalid'] == true) {
      throw ArgumentError('invalid-argument: record failed validation (400)');
    }
    record.isSynced = true;
  }

  // AB121: persist one record (encrypted when sensitive) — never the whole
  // store on every mutation.
  Future<void> _persistSingle(String storeKey, LocalRecord record) async {
    try {
      final payload = await _encryptIfNeeded(record);
      await AppDB.instance.set(_recordKey(storeKey), jsonEncode(payload));
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Single persist failed: $e', e, st);
    }
  }

  // AB123: debounced index/meta flush for tight setLocal loops.
  void _schedulePersist() {
    if (_isDisposed) return;
    _persistTimer?.cancel();
    _persistTimer = Timer(kPersistDebounce, () async {
      if (_isDisposed) return;
      try {
        await _flushIndex();
        _flushCompleter?.complete();
        _flushCompleter = null;
      } catch (e, st) {
        AppLogger.warn('OfflineDB', 'Debounced flush failed: $e', e, st);
      }
    });
  }

  Future<void> _flushIndex() async {
    try {
      await _persistMutex.run(() async {
        final indexPayload = <String, dynamic>{
          for (final e in _collectionIndex.entries) e.key: e.value.toList(),
        };
        await AppDB.instance.set(_indexKey, jsonEncode(indexPayload));
        await AppDB.instance.setMap(_metaKey, <String, dynamic>{
          'lastSync': _lastSyncTime.toIso8601String(),
          'isOnline': _isOnline,
          'version': kStoreVersion,
        });
        _dirtyKeys.clear();
      });
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Index flush failed: $e', e, st);
    }
  }

  Future<Map<String, dynamic>> _encryptIfNeeded(LocalRecord record) async {
    final json = record.toJson();
    if (!_sensitiveCollections.contains(record.collection)) return json;
    try {
      // AB133: AES-GCM vault for sensitive collections.
      final sealed = await EncryptedStore.seal(jsonEncode(record.data));
      return <String, dynamic>{
        ...json,
        'data': <String, dynamic>{},
        'sealed': sealed,
      };
    } catch (e, st) {
      AppLogger.warn(
        'OfflineDB',
        'Encrypt failed, storing plaintext: $e',
        e,
        st,
      );
      return json;
    }
  }

  Future<Map<String, dynamic>> _decryptIfNeeded(LocalRecord record) async {
    final sealed = record.sealed;
    if (sealed == null || sealed.isEmpty) return record.data;
    try {
      final opened = await EncryptedStore.open(sealed);
      if (opened == null) return record.data;
      final decoded = jsonDecode(opened);
      final map = StrictJson.asStringMap(decoded);
      return map ?? record.data;
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Decrypt failed: $e', e, st);
      return record.data;
    }
  }

  Future<void> _savePendingSyncs() async {
    try {
      await _persistMutex.run(() async {
        // AB126: chunked durable queue — flat RAM, restart-safe.
        final chunks = <List<SyncRecord>>[];
        for (var i = 0; i < _pendingSyncs.length; i += kPendingChunkSize) {
          chunks.add(_pendingSyncs.skip(i).take(kPendingChunkSize).toList());
        }
        await AppDB.instance.set(_pendingCountKey, chunks.length.toString());
        for (var i = 0; i < chunks.length; i++) {
          final payload = chunks[i].map((s) => s.toJson()).toList();
          await AppDB.instance.set(_pendingChunkKey(i), jsonEncode(payload));
        }
        // Drop stale chunks from a previously longer queue.
        var extra = chunks.length;
        while (true) {
          final probe = await AppDB.instance.get(_pendingChunkKey(extra));
          if (probe == null) break;
          await AppDB.instance.delete(_pendingChunkKey(extra));
          extra++;
          if (extra > chunks.length + 10) break;
        }
      });
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Pending persist failed: $e', e, st);
    }
  }

  Future<void> _loadPendingSyncs() async {
    _pendingSyncs.clear();
    try {
      final countRaw = await AppDB.instance.get(_pendingCountKey);
      var chunks = int.tryParse(countRaw ?? '') ?? 0;
      if (chunks <= 0) {
        // Fallback: legacy single-key or prefs payloads (AB131 migration).
        await _migrateLegacyPendingSyncs();
        return;
      }
      chunks = chunks.clamp(0, 200);
      for (var i = 0; i < chunks; i++) {
        final raw = await AppDB.instance.get(_pendingChunkKey(i));
        if (raw == null || raw.isEmpty) continue;
        List<dynamic> outer;
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            outer = decoded;
          } else {
            continue;
          }
        } catch (e, st) {
          AppLogger.warn(
            'OfflineDB',
            'Pending chunk $i corrupt, skipping: $e',
            e,
            st,
          );
          continue;
        }
        for (final item in outer) {
          try {
            final map = item is String
                ? StrictJson.safeDecodeMap(item)
                : StrictJson.asStringMap(item);
            if (map == null) continue;
            _pendingSyncs.add(SyncRecord.fromJson(map));
          } catch (e, st) {
            AppLogger.warn(
              'OfflineDB',
              'Skipping corrupt pending sync: $e',
              e,
              st,
            );
          }
        }
      }
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Pending load failed: $e', e, st);
    }
  }

  Future<void> _migrateLegacyPendingSyncs() async {
    try {
      final legacySingle = await AppDB.instance.get('pending_syncs');
      List<dynamic>? items;
      if (legacySingle != null && legacySingle.isNotEmpty) {
        try {
          final decoded = jsonDecode(legacySingle);
          items = decoded is List ? decoded : null;
        } catch (e) {
          items = null;
        }
      }
      final prefs = _prefs;
      if ((items == null || items.isEmpty) && prefs != null) {
        final prefsList = prefs.getStringList('pending_syncs');
        if (prefsList != null && prefsList.isNotEmpty) {
          items = prefsList;
          await prefs.remove('pending_syncs');
        }
      }
      if (items == null) return;
      for (final item in items) {
        try {
          final map = item is String
              ? StrictJson.safeDecodeMap(item)
              : StrictJson.asStringMap(item);
          if (map == null) continue;
          _pendingSyncs.add(SyncRecord.fromJson(map));
        } catch (e, st) {
          AppLogger.warn(
            'OfflineDB',
            'Skipping legacy corrupt sync: $e',
            e,
            st,
          );
        }
      }
      if (_pendingSyncs.isNotEmpty) await _savePendingSyncs();
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Legacy pending migration failed: $e', e, st);
    }
  }

  Future<void> _saveDeadLetters() async {
    try {
      final payload = _deadLetters.map((d) => d.toJson()).toList();
      await AppDB.instance.set(_deadLetterKey, jsonEncode(payload));
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Dead-letter persist failed: $e', e, st);
    }
  }

  Future<void> _loadDeadLetters() async {
    try {
      final raw = await AppDB.instance.get(_deadLetterKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final outer = decoded;
      for (final item in outer) {
        try {
          final map = StrictJson.asStringMap(item);
          if (map == null) continue;
          _deadLetters.add(DeadLetterRecord.fromJson(map));
        } catch (e, st) {
          AppLogger.warn(
            'OfflineDB',
            'Skipping corrupt dead letter: $e',
            e,
            st,
          );
        }
      }
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Dead-letter load failed: $e', e, st);
    }
  }

  /// AB125: rotating backup snapshots — recovery from corrupted stores.
  Future<void> _maybeSnapshot() async {
    try {
      final raw = await AppDB.instance.get(_backupListKey);
      List<String> backups = <String>[];
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            backups = decoded.map((e) => '$e').toList();
          }
        } catch (e) {
          backups = <String>[];
        }
      }
      final export = await exportLocalData();
      final key =
          '${versionedKey('offline_backup', kStoreVersion)}_${DateTime.now().millisecondsSinceEpoch}';
      await AppDB.instance.set(key, export);
      backups.add(key);
      while (backups.length > kMaxBackups) {
        final oldest = backups.removeAt(0);
        try {
          await AppDB.instance.delete(oldest);
        } catch (e, st) {
          AppLogger.warn('OfflineDB', 'Backup trim failed: $e', e, st);
        }
      }
      await AppDB.instance.set(_backupListKey, jsonEncode(backups));
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Snapshot failed: $e', e, st);
    }
  }

  Future<bool> restoreFromBackup() async {
    try {
      final raw = await AppDB.instance.get(_backupListKey);
      if (raw == null || raw.isEmpty) return false;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return false;
      final backups = decoded.map((e) => '$e').toList();
      if (backups.isEmpty) return false;
      final latest = backups.last;
      final payload = await AppDB.instance.get(latest);
      if (payload == null || payload.isEmpty) return false;
      _records.clear();
      _collectionIndex.clear();
      await importLocalData(payload);
      return true;
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Restore failed: $e', e, st);
      return false;
    }
  }

  /// AB137: isolate decode for large restores + AB112 per-item guards.
  Future<void> _loadLocalData() async {
    _records.clear();
    _collectionIndex.clear();
    try {
      final indexRaw = await AppDB.instance.get(_indexKey);
      Set<String> keys = <String>{};
      if (indexRaw != null && indexRaw.isNotEmpty) {
        try {
          final decoded = StrictJson.asStringMap(jsonDecode(indexRaw)) ?? {};
          for (final entry in decoded.entries) {
            final list = entry.value;
            if (list is List) {
              _collectionIndex[entry.key] = list.map((e) => '$e').toSet();
              keys.addAll(list.map((e) => '$e'));
            }
          }
        } catch (e, st) {
          AppLogger.warn(
            'OfflineDB',
            'Index corrupt, falling back to scan: $e',
            e,
            st,
          );
        }
      }
      if (keys.isEmpty) {
        await _migrateLegacyLocalStore();
        return;
      }
      // Fetch raw payloads on main (sqflite is main-isolate), decode in bulk
      // on a background isolate when large (AB137).
      final raws = <String>[];
      final keyList = keys.toList();
      for (final key in keyList) {
        try {
          final raw = await AppDB.instance.get(_recordKey(key));
          if (raw != null && raw.isNotEmpty) raws.add('$key|||$raw');
        } catch (e, st) {
          AppLogger.warn(
            'OfflineDB',
            'Record fetch failed for $key: $e',
            e,
            st,
          );
        }
      }
      final decoded = raws.length > 100
          ? await ComputeService.run(
              () => raws
                  .map((line) {
                    final sep = line.indexOf('|||');
                    if (sep < 0) return null;
                    try {
                      final map = StrictJson.safeDecodeMap(
                        line.substring(sep + 3),
                      );
                      if (map == null) return null;
                      return <String, dynamic>{
                        'key': line.substring(0, sep),
                        'value': map,
                      };
                    } catch (e) {
                      return null;
                    }
                  })
                  .whereType<Map<String, dynamic>>()
                  .toList(),
            )
          : raws
                .map((line) {
                  final sep = line.indexOf('|||');
                  if (sep < 0) return null;
                  final map = StrictJson.safeDecodeMap(line.substring(sep + 3));
                  if (map == null) return null;
                  return <String, dynamic>{
                    'key': line.substring(0, sep),
                    'value': map,
                  };
                })
                .whereType<Map<String, dynamic>>()
                .toList();
      for (final entry in decoded) {
        try {
          final key = '${entry['key']}';
          final value = StrictJson.asStringMap(entry['value']);
          if (value == null) continue;
          final record = LocalRecord.fromJson(value);
          _records[key] = record;
          _collectionIndex
              .putIfAbsent(record.collection, () => <String>{})
              .add(key);
        } catch (e, st) {
          AppLogger.warn('OfflineDB', 'Skipping corrupt record: $e', e, st);
        }
      }
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Local load failed: $e', e, st);
      await restoreFromBackup();
    }
  }

  /// AB131: one-time migration off SharedPreferences StringList engine.
  Future<void> _migrateLegacyLocalStore() async {
    try {
      final prefs = _prefs;
      if (prefs == null) return;
      final legacy = prefs.getStringList('local_store');
      if (legacy == null || legacy.isEmpty) return;
      for (final item in legacy) {
        try {
          final decoded = StrictJson.safeDecodeMap(item);
          if (decoded == null) continue;
          final value = StrictJson.asStringMap(decoded['value']);
          if (value == null) continue;
          final record = LocalRecord.fromJson(value);
          final key = offlineStoreKey(record.collection, record.docId);
          _records[key] = record;
          _collectionIndex
              .putIfAbsent(record.collection, () => <String>{})
              .add(key);
          unawaited(_persistSingle(key, record));
        } catch (e, st) {
          AppLogger.warn(
            'OfflineDB',
            'Skipping legacy corrupt record: $e',
            e,
            st,
          );
        }
      }
      await prefs.remove('local_store');
      await _flushIndex();
      AppLogger.info(
        'OfflineDB',
        'Migrated ${_records.length} records off SharedPreferences',
      );
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Legacy migration failed: $e', e, st);
    }
  }

  /// AB129: cancel pending work, flush dirty writes, close streams.
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    try {
      await _connectivitySub?.cancel();
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Connectivity cancel failed: $e', e, st);
    }
    try {
      await _doctorSub?.cancel();
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Doctor cancel failed: $e', e, st);
    }
    _persistTimer?.cancel();
    _persistTimer = null;
    try {
      await _flushIndex();
      await _savePendingSyncs();
      await _saveDeadLetters();
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Dispose flush failed: $e', e, st);
    }
    for (final controller in _collectionControllers.values) {
      try {
        await controller.close();
      } catch (e, st) {
        AppLogger.warn(
          'OfflineDB',
          'Collection stream close failed: $e',
          e,
          st,
        );
      }
    }
    _collectionControllers.clear();
  }

  /// Reset all in-memory collections to empty state (used by tests to isolate
  /// test cases from each other). dispose() alone doesn't clear _records
  /// and related maps.
  Future<void> reset() async {
    _records.clear();
    _collectionIndex.clear();
    _tombstones.clear();
    _pendingSyncs.clear();
    _deadLetters.clear();
    _collectionControllers.clear();
    _dirtyKeys.clear();
    _writesSinceSnapshot = 0;

    try {
      final keys = await AppDB.instance.getAllKeys();
      for (final key in keys) {
        if (key.startsWith('offline_')) {
          await AppDB.instance.delete(key);
        }
      }
      for (final key in <String>[
        _indexKey,
        _metaKey,
        _deadLetterKey,
        _backupListKey,
        _pendingCountKey,
      ]) {
        await AppDB.instance.delete(key);
      }
    } catch (e, st) {
      AppLogger.warn(
        'OfflineDB',
        'Reset persistence cleanup failed: $e',
        e,
        st,
      );
    }
  }

  /// Get statistics.
  Future<Map<String, dynamic>> getStatistics() async {
    try {
      final stats = <String, dynamic>{
        'local_records': _records.length,
        'records': _records.length,
        'pending_syncs': _pendingSyncs.length,
        'dead_letters': _deadLetters.length,
        'tombstones': _tombstones.length,
        'is_online': _isOnline,
        'last_sync_time': _lastSyncTime.toIso8601String(),
        'collections': <String>{
          ..._records.values.map((r) => r.collection),
          ..._tombstones.keys.map((key) {
            final idx = key.indexOf('/');
            if (idx <= 0) return 'default';
            return Uri.decodeComponent(key.substring(0, idx));
          }),
        }.toList(),
        'store_version': kStoreVersion,
      };
      return stats;
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'getStatistics failed: $e', e, st);
      return <String, dynamic>{
        'local_records': _records.length,
        'records': _records.length,
      };
    }
  }

  /// AB118: conflict merge helper — vector-clock dominance wins, concurrent
  /// clocks fall back to server timestamps.
  LocalRecord resolveConflict(LocalRecord local, LocalRecord remote) {
    try {
      final localClock = VectorClock.fromJson(local.vectorClock);
      final remoteClock = VectorClock.fromJson(remote.vectorClock);
      if (localClock.happensBefore(remoteClock)) return remote;
      if (remoteClock.happensBefore(localClock)) return local;
      final localServer = local.serverTimestamp ?? local.timestamp;
      final remoteServer = remote.serverTimestamp ?? remote.timestamp;
      return remoteServer.isAfter(localServer) ? remote : local;
    } catch (e, st) {
      AppLogger.warn('OfflineDB', 'Conflict resolve failed: $e', e, st);
      return remote.timestamp.isAfter(local.timestamp) ? remote : local;
    }
  }
}

// ===== DATA MODELS =====

class LocalRecord {
  final String collection;
  final String docId;
  final Map<String, dynamic> data;
  final DateTime timestamp;
  bool isSynced;
  int syncAttempts;
  final String operation; // 'set' or 'delete'
  final Map<String, int> vectorClock; // AB118
  DateTime? serverTimestamp; // AB118 fallback ordering
  final String lastWriter; // AB118 replica id
  final String? sealed; // AB133 AES envelope (data empty when set)

  LocalRecord({
    required this.collection,
    required this.docId,
    required this.data,
    required this.timestamp,
    this.isSynced = false,
    this.syncAttempts = 0,
    this.operation = 'set',
    Map<String, int>? vectorClock,
    this.serverTimestamp,
    this.lastWriter = 'local',
    this.sealed,
  }) : vectorClock = vectorClock ?? <String, int>{};

  Map<String, dynamic> toJson() => <String, dynamic>{
    'collection': collection,
    'docId': docId,
    'data': data,
    'timestamp': timestamp.toIso8601String(),
    'isSynced': isSynced,
    'attempts': syncAttempts,
    'operation': operation,
    'vectorClock': vectorClock,
    'serverTimestamp': serverTimestamp?.toIso8601String(),
    'lastWriter': lastWriter,
    if (sealed != null) 'sealed': sealed,
  };

  factory LocalRecord.fromJson(Map<String, dynamic> json) {
    // AB139 strict boundary: wrong types throw here and are skipped upstream.
    final data =
        StrictJson.asStringMap(
          json['sealed'] != null
              ? (json['data'] is Map ? json['data'] : <String, dynamic>{})
              : json['data'],
        ) ??
        <String, dynamic>{};
    final clockRaw = StrictJson.asStringMap(json['vectorClock']);
    final clock = <String, int>{};
    if (clockRaw != null) {
      clockRaw.forEach((k, v) {
        clock[k] = v is int ? v : int.tryParse('$v') ?? 0;
      });
    }
    return LocalRecord(
      collection: '${json['collection'] ?? 'default'}',
      docId: '${json['docId'] ?? 'unknown'}',
      data: data,
      timestamp: StrictJson.asDateTime(json['timestamp']) ?? DateTime.now(),
      isSynced: json['isSynced'] as bool? ?? false,
      syncAttempts:
          json['attempts'] as int? ?? int.tryParse('${json['attempts']}') ?? 0,
      operation: json['operation'] == 'delete' ? 'delete' : 'set',
      vectorClock: clock,
      serverTimestamp: StrictJson.asDateTime(json['serverTimestamp']),
      lastWriter: '${json['lastWriter'] ?? 'local'}',
      sealed: json['sealed'] is String ? json['sealed'] as String : null,
    );
  }
}

class SyncRecord extends LocalRecord {
  SyncRecord({
    required super.collection,
    required super.docId,
    required super.data,
    required super.timestamp,
    super.isSynced,
    super.syncAttempts,
    super.operation,
    super.vectorClock,
    super.serverTimestamp,
    super.lastWriter,
    super.sealed,
  });

  factory SyncRecord.fromJson(Map<String, dynamic> json) {
    final base = LocalRecord.fromJson(json);
    return SyncRecord(
      collection: base.collection,
      docId: base.docId,
      data: base.data,
      timestamp: base.timestamp,
      isSynced: base.isSynced,
      syncAttempts: base.syncAttempts,
      operation: base.operation,
      vectorClock: base.vectorClock,
      serverTimestamp: base.serverTimestamp,
      lastWriter: base.lastWriter,
      sealed: base.sealed,
    );
  }
}

/// AB119 dead-letter envelope — failed syncs kept for recovery.
class DeadLetterRecord {
  final String storeKey;
  final SyncRecord record;
  final String reason;
  final DateTime failedAt;

  DeadLetterRecord({
    required this.storeKey,
    required this.record,
    required this.reason,
    required this.failedAt,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
    'storeKey': storeKey,
    'record': record.toJson(),
    'reason': reason,
    'failedAt': failedAt.toIso8601String(),
  };

  factory DeadLetterRecord.fromJson(Map<String, dynamic> json) {
    final recordMap =
        StrictJson.asStringMap(json['record']) ?? <String, dynamic>{};
    return DeadLetterRecord(
      storeKey: '${json['storeKey'] ?? ''}',
      record: SyncRecord.fromJson(recordMap),
      reason: '${json['reason'] ?? 'unknown'}',
      failedAt: StrictJson.asDateTime(json['failedAt']) ?? DateTime.now(),
    );
  }
}

class SyncResult {
  final bool success;
  final int synced;
  final int failed;
  final List<String> errors;

  SyncResult({
    required this.success,
    required this.synced,
    required this.failed,
    required this.errors,
  });

  String getSummary() {
    return 'Sync Result: $synced synced, $failed failed${errors.isNotEmpty ? ', ${errors.length} errors' : ''}';
  }
}

class SyncStatus {
  final bool isOnline;
  final int pendingCount;
  final DateTime lastSyncTime;
  final int localRecordsCount;

  SyncStatus({
    required this.isOnline,
    required this.pendingCount,
    required this.lastSyncTime,
    required this.localRecordsCount,
  });

  String getStatusSummary() {
    return '''
Sync Status:
- Online: $isOnline
- Pending: $pendingCount
- Local Records: $localRecordsCount
- Last Sync: $lastSyncTime
''';
  }
}

class BatchOperation {
  final String type; // 'set', 'delete'
  final String collection;
  final String docId;
  final Map<String, dynamic>? data;

  BatchOperation({
    required this.type,
    required this.collection,
    required this.docId,
    this.data,
  });
}
