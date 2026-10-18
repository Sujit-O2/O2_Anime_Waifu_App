import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Failure categories for DATA-006.
enum StorageFailureType {
  readCorrupted,
  writeFailed,
  quotaExceeded,
  deserializationError,
  validationFailure,
  migrationFailed,
}

/// Structured storage telemetry event for DATA-006.
@immutable
class StorageFailureEvent {
  final StorageFailureType type;
  final String key;
  final Object error;
  final StackTrace? stackTrace;
  final DateTime timestamp;

  const StorageFailureEvent({
    required this.type,
    required this.key,
    required this.error,
    this.stackTrace,
    required this.timestamp,
  });

  @override
  String toString() => 'StorageFailureEvent(type: $type, key: $key, error: $error, timestamp: $timestamp)';
}

/// Storage constraint modes for low disk conditions (DATA-017).
enum StorageConstraintMode {
  normal,
  lowDisk,
  criticalDisk,
  readOnly,
}

/// Merge strategies for sync conflicts (DATA-015).
enum SyncMergeStrategy {
  localWins,
  remoteWins,
  lastWriteWins,
  fieldLevelMerge,
}

/// Database index definition for DATA-012.
@immutable
class DatabaseIndexDefinition {
  final String tableName;
  final String indexName;
  final List<String> columns;
  final bool isUnique;

  const DatabaseIndexDefinition({
    required this.tableName,
    required this.indexName,
    required this.columns,
    this.isUnique = false,
  });

  String toSql() {
    final uniqueClause = isUnique ? 'UNIQUE ' : '';
    final cols = columns.join(', ');
    return 'CREATE ${uniqueClause}INDEX IF NOT EXISTS $indexName ON $tableName ($cols);';
  }
}

/// Cache entry envelope with checksum and schema metadata (DATA-009).
class CacheEnvelope<T> {
  final int schemaVersion;
  final int createdAtMs;
  final String checksum;
  final T data;

  const CacheEnvelope({
    required this.schemaVersion,
    required this.createdAtMs,
    required this.checksum,
    required this.data,
  });

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'createdAtMs': createdAtMs,
    'checksum': checksum,
    'data': data,
  };

  static CacheEnvelope<dynamic>? fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('schemaVersion') ||
        !json.containsKey('createdAtMs') ||
        !json.containsKey('checksum') ||
        !json.containsKey('data')) {
      return null;
    }
    return CacheEnvelope(
      schemaVersion: json['schemaVersion'] as int,
      createdAtMs: json['createdAtMs'] as int,
      checksum: json['checksum'] as String,
      data: json['data'],
    );
  }

  static String generateChecksum(dynamic data) {
    final rawString = jsonEncode(data);
    return sha256.convert(utf8.encode(rawString)).toString();
  }
}

/// Validation result for persisted JSON and schema (DATA-003, DATA-014).
class ValidationResult {
  final bool isValid;
  final List<String> errors;

  const ValidationResult({
    required this.isValid,
    this.errors = const [],
  });

  bool get hasErrors => !isValid;
}

/// Journal entry for Write-Ahead Logging & crash recovery (DATA-018, DATA-020).
class JournalEntry {
  final String id;
  final String key;
  final dynamic payload;
  final DateTime timestamp;
  final bool committed;

  const JournalEntry({
    required this.id,
    required this.key,
    required this.payload,
    required this.timestamp,
    this.committed = false,
  });

  JournalEntry copyWith({bool? committed}) => JournalEntry(
    id: id,
    key: key,
    payload: payload,
    timestamp: timestamp,
    committed: committed ?? this.committed,
  );
}

/// Comprehensive coordinator for storage, persistence, cache integrity,
/// migrations, and sync conflict resolution (DATA-001 through DATA-020).
class DataStoragePersistenceCoordinator {
  static final DataStoragePersistenceCoordinator instance = DataStoragePersistenceCoordinator._internal();

  DataStoragePersistenceCoordinator._internal();
  factory DataStoragePersistenceCoordinator() => instance;

  static const String _tag = 'DataStoragePersistenceCoordinator';

  // -------------------------------------------------------------
  // DATA-001: Storage Auditor for Orphan & Stale Keys
  // -------------------------------------------------------------
  Set<String> auditOrphanKeys({
    required Set<String> allKeysInStorage,
    required Set<String> knownPrefixes,
    Set<String> knownExactKeys = const {},
  }) {
    final orphans = <String>{};
    for (final key in allKeysInStorage) {
      if (knownExactKeys.contains(key)) continue;
      final hasMatchingPrefix = knownPrefixes.any((prefix) => key.startsWith(prefix));
      if (!hasMatchingPrefix) {
        orphans.add(key);
      }
    }
    return orphans;
  }

  int pruneOrphanKeys({
    required Map<String, dynamic> storageStore,
    required Set<String> orphanKeys,
  }) {
    int count = 0;
    for (final orphan in orphanKeys) {
      if (storageStore.containsKey(orphan)) {
        storageStore.remove(orphan);
        count++;
      }
    }
    AppLogger.info(_tag, 'Pruned $count orphan storage keys');
    return count;
  }

  // -------------------------------------------------------------
  // DATA-002: Safe Migration Pipeline with Snapshot Rollback
  // -------------------------------------------------------------
  Future<bool> executeSafeMigration({
    required Map<String, dynamic> targetStore,
    required Future<void> Function(Map<String, dynamic> store) migrationStep,
  }) async {
    final backupSnapshot = Map<String, dynamic>.from(targetStore);
    try {
      await migrationStep(targetStore);
      return true;
    } catch (e, st) {
      AppLogger.error(_tag, 'Migration failed, rolling back to previous snapshot', e, st);
      targetStore.clear();
      targetStore.addAll(backupSnapshot);
      recordFailure(StorageFailureType.migrationFailed, 'migration', e, st);
      return false;
    }
  }

  // -------------------------------------------------------------
  // DATA-003: Post-Upgrade Schema Validation & Quarantine
  // -------------------------------------------------------------
  final List<Map<String, dynamic>> _quarantinedRecords = [];

  List<Map<String, dynamic>> get quarantinedRecords => List.unmodifiable(_quarantinedRecords);

  bool validateAndQuarantine({
    required String entityKey,
    required Map<String, dynamic> record,
    required List<String> requiredFields,
  }) {
    final missing = <String>[];
    for (final field in requiredFields) {
      if (!record.containsKey(field) || record[field] == null) {
        missing.add(field);
      }
    }

    if (missing.isNotEmpty) {
      _quarantinedRecords.add({
        'key': entityKey,
        'missingFields': missing,
        'record': record,
        'quarantinedAt': DateTime.now().toIso8601String(),
      });
      recordFailure(
        StorageFailureType.validationFailure,
        entityKey,
        'Missing required fields: ${missing.join(', ')}',
      );
      return false;
    }
    return true;
  }

  void clearQuarantine() {
    _quarantinedRecords.clear();
  }

  // -------------------------------------------------------------
  // DATA-004: Atomic Staged Writes
  // -------------------------------------------------------------
  Future<bool> atomicStagedWrite({
    required String key,
    required dynamic value,
    required Map<String, dynamic> store,
  }) async {
    final stagingKey = '$key.stage';
    try {
      // 1. Write to staging key
      store[stagingKey] = value;

      // 2. Validate written staging value is non-null and matches
      if (!store.containsKey(stagingKey) || store[stagingKey] != value) {
        throw StateError('Staging write verification mismatch for $stagingKey');
      }

      // 3. Commit to target key and remove staging
      store[key] = value;
      store.remove(stagingKey);
      return true;
    } catch (e, st) {
      store.remove(stagingKey);
      recordFailure(StorageFailureType.writeFailed, key, e, st);
      return false;
    }
  }

  // -------------------------------------------------------------
  // DATA-005: Concurrency Read/Write Mutex
  // -------------------------------------------------------------
  final Map<String, Completer<void>> _storageLocks = {};

  Future<T> withStorageLock<T>(String key, Future<T> Function() action) async {
    while (_storageLocks.containsKey(key)) {
      await _storageLocks[key]!.future;
    }

    final completer = Completer<void>();
    _storageLocks[key] = completer;

    try {
      return await action();
    } finally {
      _storageLocks.remove(key);
      completer.complete();
    }
  }

  bool isKeyLocked(String key) => _storageLocks.containsKey(key);

  // -------------------------------------------------------------
  // DATA-006: Telemetry & Corruption Logging
  // -------------------------------------------------------------
  final List<StorageFailureEvent> _failureEvents = [];
  final List<void Function(StorageFailureEvent)> _failureListeners = [];

  List<StorageFailureEvent> get failureEvents => List.unmodifiable(_failureEvents);

  void addFailureListener(void Function(StorageFailureEvent) listener) {
    _failureListeners.add(listener);
  }

  void removeFailureListener(void Function(StorageFailureEvent) listener) {
    _failureListeners.remove(listener);
  }

  void recordFailure(
    StorageFailureType type,
    String key,
    Object error, [
    StackTrace? stackTrace,
  ]) {
    final event = StorageFailureEvent(
      type: type,
      key: key,
      error: error,
      stackTrace: stackTrace,
      timestamp: DateTime.now(),
    );
    _failureEvents.add(event);
    AppLogger.error(_tag, 'Storage Failure: $type on key $key - $error', error, stackTrace);
    for (final listener in List.of(_failureListeners)) {
      try {
        listener(event);
      } catch (e, st) {
        AppLogger.error(_tag, 'Failure listener error', e, st);
      }
    }
  }

  // -------------------------------------------------------------
  // DATA-008: Cache Duplicate Cleanup
  // -------------------------------------------------------------
  int cleanDuplicateCacheEntries({
    required Map<String, dynamic> cacheStore,
    required String Function(dynamic value) uniqueContentExtractor,
    required DateTime Function(dynamic value) timestampExtractor,
  }) {
    final seen = <String, String>{}; // contentHash -> key
    final keysToRemove = <String>{};

    for (final entry in cacheStore.entries) {
      final content = uniqueContentExtractor(entry.value);
      if (seen.containsKey(content)) {
        final existingKey = seen[content]!;
        final existingTime = timestampExtractor(cacheStore[existingKey]);
        final incomingTime = timestampExtractor(entry.value);

        if (incomingTime.isAfter(existingTime)) {
          keysToRemove.add(existingKey);
          seen[content] = entry.key;
        } else {
          keysToRemove.add(entry.key);
        }
      } else {
        seen[content] = entry.key;
      }
    }

    for (final k in keysToRemove) {
      cacheStore.remove(k);
    }

    return keysToRemove.length;
  }

  // -------------------------------------------------------------
  // DATA-009: Resilient Cache Reader & Checksum Guard
  // -------------------------------------------------------------
  CacheEnvelope<T> createCacheEnvelope<T>({
    required T data,
    int schemaVersion = 1,
  }) {
    final checksum = CacheEnvelope.generateChecksum(data);
    return CacheEnvelope<T>(
      schemaVersion: schemaVersion,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
      checksum: checksum,
      data: data,
    );
  }

  T? readSafeCache<T>({
    required String key,
    required dynamic rawJson,
    T? fallbackValue,
  }) {
    if (rawJson == null) return fallbackValue;
    try {
      Map<String, dynamic> map;
      if (rawJson is String) {
        map = jsonDecode(rawJson) as Map<String, dynamic>;
      } else if (rawJson is Map<String, dynamic>) {
        map = rawJson;
      } else if (rawJson is Map) {
        map = Map<String, dynamic>.from(rawJson);
      } else {
        throw FormatException('Unexpected payload type: ${rawJson.runtimeType}');
      }

      final envelope = CacheEnvelope.fromJson(map);
      if (envelope == null) {
        recordFailure(StorageFailureType.readCorrupted, key, 'Malformed cache envelope structure');
        return fallbackValue;
      }

      final computedChecksum = CacheEnvelope.generateChecksum(envelope.data);
      if (computedChecksum != envelope.checksum) {
        recordFailure(
          StorageFailureType.readCorrupted,
          key,
          'Checksum mismatch: expected ${envelope.checksum}, got $computedChecksum',
        );
        return fallbackValue;
      }

      return envelope.data as T;
    } catch (e, st) {
      recordFailure(StorageFailureType.deserializationError, key, e, st);
      return fallbackValue;
    }
  }

  // -------------------------------------------------------------
  // DATA-010: Sync Overwrite Guard (User Action Precedence)
  // -------------------------------------------------------------
  final Map<String, DateTime> _lastUserActionTimestamps = {};

  void recordUserAction(String entityId, [DateTime? timestamp]) {
    _lastUserActionTimestamps[entityId] = timestamp ?? DateTime.now();
  }

  bool canApplyBackgroundSync({
    required String entityId,
    required DateTime syncPayloadTimestamp,
  }) {
    final lastAction = _lastUserActionTimestamps[entityId];
    if (lastAction == null) return true;
    return syncPayloadTimestamp.isAfter(lastAction);
  }

  void clearUserActionTimestamp(String entityId) {
    _lastUserActionTimestamps.remove(entityId);
  }

  // -------------------------------------------------------------
  // DATA-011: Version-Aware Preferences Migration
  // -------------------------------------------------------------
  final Map<int, Future<void> Function(Map<String, dynamic> prefs)> _prefsMigrationSteps = {};

  void registerPrefsMigrationStep(int fromVersion, Future<void> Function(Map<String, dynamic> prefs) step) {
    _prefsMigrationSteps[fromVersion] = step;
  }

  Future<int> migratePreferences({
    required Map<String, dynamic> preferencesStore,
    required int targetVersion,
    String versionKey = 'prefs_schema_version',
  }) async {
    int currentVersion = (preferencesStore[versionKey] as int?) ?? 0;
    while (currentVersion < targetVersion) {
      final step = _prefsMigrationSteps[currentVersion];
      if (step != null) {
        await step(preferencesStore);
      }
      currentVersion++;
      preferencesStore[versionKey] = currentVersion;
    }
    return currentVersion;
  }

  // -------------------------------------------------------------
  // DATA-012: Local DB Index Verification & Advisor
  // -------------------------------------------------------------
  final List<DatabaseIndexDefinition> _expectedIndexes = [];

  void registerExpectedIndex(DatabaseIndexDefinition indexDef) {
    _expectedIndexes.add(indexDef);
  }

  List<String> getMissingIndexCreationStatements(Set<String> existingIndexNames) {
    final statements = <String>[];
    for (final indexDef in _expectedIndexes) {
      if (!existingIndexNames.contains(indexDef.indexName)) {
        statements.add(indexDef.toSql());
      }
    }
    return statements;
  }

  // -------------------------------------------------------------
  // DATA-013: Multi-Tier Cache Cleanup (TTL & Max Entries LRU)
  // -------------------------------------------------------------
  int purgeExpiredCacheEntries({
    required Map<String, dynamic> cacheStore,
    required Duration ttl,
    required DateTime Function(dynamic item) timestampGetter,
  }) {
    final now = DateTime.now();
    final expiredKeys = <String>[];

    for (final entry in cacheStore.entries) {
      final itemTime = timestampGetter(entry.value);
      if (now.difference(itemTime) > ttl) {
        expiredKeys.add(entry.key);
      }
    }

    for (final key in expiredKeys) {
      cacheStore.remove(key);
    }
    return expiredKeys.length;
  }

  int enforceCacheCapacity({
    required Map<String, dynamic> cacheStore,
    required int maxCapacity,
    required DateTime Function(dynamic item) timestampGetter,
  }) {
    if (cacheStore.length <= maxCapacity) return 0;
    final excess = cacheStore.length - maxCapacity;

    final sortedEntries = cacheStore.entries.toList()
      ..sort((a, b) => timestampGetter(a.value).compareTo(timestampGetter(b.value)));

    for (int i = 0; i < excess; i++) {
      cacheStore.remove(sortedEntries[i].key);
    }
    return excess;
  }

  // -------------------------------------------------------------
  // DATA-014: Strong JSON & Nested Map Validator
  // -------------------------------------------------------------
  ValidationResult validateJsonSchema({
    required Map<String, dynamic> json,
    required Map<String, Type> expectedFieldTypes,
    Set<String> requiredFields = const {},
  }) {
    final errors = <String>[];

    for (final field in requiredFields) {
      if (!json.containsKey(field) || json[field] == null) {
        errors.add('Missing required field: $field');
      }
    }

    for (final entry in expectedFieldTypes.entries) {
      final field = entry.key;
      final expectedType = entry.value;
      if (json.containsKey(field) && json[field] != null) {
        final val = json[field];
        bool typeMatches = false;
        if (expectedType == String && val is String) typeMatches = true;
        if (expectedType == int && val is int) typeMatches = true;
        if (expectedType == double && (val is double || val is int)) typeMatches = true;
        if (expectedType == bool && val is bool) typeMatches = true;
        if (expectedType == Map && val is Map) typeMatches = true;
        if (expectedType == List && val is List) typeMatches = true;

        if (!typeMatches) {
          errors.add('Field "$field" expected $expectedType but got ${val.runtimeType}');
        }
      }
    }

    return ValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
    );
  }

  // -------------------------------------------------------------
  // DATA-015: 3-Way Sync Conflict Resolver
  // -------------------------------------------------------------
  Map<String, dynamic> resolveSyncConflict({
    required Map<String, dynamic> base,
    required Map<String, dynamic> local,
    required Map<String, dynamic> remote,
    required SyncMergeStrategy strategy,
    DateTime? localTimestamp,
    DateTime? remoteTimestamp,
  }) {
    switch (strategy) {
      case SyncMergeStrategy.localWins:
        return Map<String, dynamic>.from(local);

      case SyncMergeStrategy.remoteWins:
        return Map<String, dynamic>.from(remote);

      case SyncMergeStrategy.lastWriteWins:
        if (localTimestamp != null && remoteTimestamp != null) {
          return localTimestamp.isAfter(remoteTimestamp)
              ? Map<String, dynamic>.from(local)
              : Map<String, dynamic>.from(remote);
        }
        return Map<String, dynamic>.from(remote);

      case SyncMergeStrategy.fieldLevelMerge:
        final allKeys = {...base.keys, ...local.keys, ...remote.keys};
        final merged = <String, dynamic>{};

        for (final k in allKeys) {
          final baseVal = base[k];
          final localVal = local[k];
          final remoteVal = remote[k];

          if (localVal == remoteVal) {
            if (localVal != null) merged[k] = localVal;
          } else if (localVal == baseVal) {
            // Only remote changed
            if (remoteVal != null) merged[k] = remoteVal;
          } else if (remoteVal == baseVal) {
            // Only local changed
            if (localVal != null) merged[k] = localVal;
          } else {
            // Both changed conflictingly: default to local wins for user edits
            merged[k] = localVal ?? remoteVal;
          }
        }
        return merged;
    }
  }

  // -------------------------------------------------------------
  // DATA-017: Storage Constraint Mode & Low-Disk Adaptation
  // -------------------------------------------------------------
  StorageConstraintMode _storageMode = StorageConstraintMode.normal;

  StorageConstraintMode get storageMode => _storageMode;

  void setStorageConstraintMode(StorageConstraintMode mode) {
    _storageMode = mode;
    AppLogger.warn(_tag, 'Storage constraint mode updated: $mode');
  }

  bool canPerformWrite({bool isCritical = false}) {
    switch (_storageMode) {
      case StorageConstraintMode.normal:
        return true;
      case StorageConstraintMode.lowDisk:
        return isCritical; // Non-critical writes suppressed
      case StorageConstraintMode.criticalDisk:
        return isCritical; // Only critical emergency writes permitted
      case StorageConstraintMode.readOnly:
        return false;
    }
  }

  // -------------------------------------------------------------
  // DATA-018: Write-Ahead Recovery Journal
  // -------------------------------------------------------------
  final List<JournalEntry> _journal = [];

  List<JournalEntry> get journalEntries => List.unmodifiable(_journal);

  JournalEntry recordJournalEntry({
    required String id,
    required String key,
    required dynamic payload,
  }) {
    final entry = JournalEntry(
      id: id,
      key: key,
      payload: payload,
      timestamp: DateTime.now(),
      committed: false,
    );
    _journal.add(entry);
    return entry;
  }

  void markJournalCommitted(String entryId) {
    final index = _journal.indexWhere((e) => e.id == entryId);
    if (index != -1) {
      _journal[index] = _journal[index].copyWith(committed: true);
    }
  }

  List<JournalEntry> getUncommittedJournalEntries() {
    return _journal.where((e) => !e.committed).toList();
  }

  void replayUncommittedJournal(void Function(JournalEntry entry) replayHandler) {
    final uncommitted = getUncommittedJournalEntries();
    for (final entry in uncommitted) {
      try {
        replayHandler(entry);
        markJournalCommitted(entry.id);
      } catch (e, st) {
        AppLogger.error(_tag, 'Error replaying journal entry ${entry.id}', e, st);
      }
    }
  }

  // -------------------------------------------------------------
  // DATA-019: Retention Policy Manager
  // -------------------------------------------------------------
  int pruneByRetentionPolicy({
    required List<Map<String, dynamic>> records,
    required Duration retentionPeriod,
    required DateTime Function(Map<String, dynamic> r) timestampExtractor,
  }) {
    final cutoff = DateTime.now().subtract(retentionPeriod);
    final initialLength = records.length;
    records.removeWhere((r) => timestampExtractor(r).isBefore(cutoff));
    return initialLength - records.length;
  }

  // -------------------------------------------------------------
  // DATA-020: Crash-Resistant Cleanup
  // -------------------------------------------------------------
  int cleanupDanglingStagedEntries(Map<String, dynamic> store) {
    final danglingKeys = store.keys.where((k) => k.endsWith('.stage') || k.endsWith('.tmp')).toList();
    for (final k in danglingKeys) {
      store.remove(k);
    }
    if (danglingKeys.isNotEmpty) {
      AppLogger.info(_tag, 'Cleaned up ${danglingKeys.length} dangling staged keys from previous session');
    }
    return danglingKeys.length;
  }

  // -------------------------------------------------------------
  // Reset for Testing
  // -------------------------------------------------------------
  void reset() {
    _quarantinedRecords.clear();
    _storageLocks.clear();
    _failureEvents.clear();
    _failureListeners.clear();
    _lastUserActionTimestamps.clear();
    _prefsMigrationSteps.clear();
    _expectedIndexes.clear();
    _storageMode = StorageConstraintMode.normal;
    _journal.clear();
  }
}
