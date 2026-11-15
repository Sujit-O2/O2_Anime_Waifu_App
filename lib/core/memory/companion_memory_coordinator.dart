import 'package:anime_waifu/utils/app_logger.dart';

/// Memory confidence and persistence tier (MEM-003).
enum MemoryConfidenceTier {
  /// Explicitly confirmed user fact (e.g. "My birthday is May 4th", "I live in Seattle").
  confirmedFact,

  /// Inferred by the AI model with an associated confidence score (e.g. "User seems to enjoy sci-fi").
  inferredPreference,

  /// Fleeting context that should not persist beyond the current session (e.g. "Eating lunch now").
  transientContext,
}

/// Retention period user preference (MEM-015).
enum MemoryRetentionPeriod {
  sevenDays(7),
  thirtyDays(30),
  ninetyDays(90),
  oneYear(365),
  indefinite(-1);

  final int days;
  const MemoryRetentionPeriod(this.days);
}

/// A discrete unit of companion memory (MEM-002, MEM-003, MEM-011).
class CompanionMemoryItem {
  final String id;
  final String? characterId; // null indicates account-wide/global user preference
  final String factKey;
  String factValue;
  final MemoryConfidenceTier tier;
  double confidenceScore; // 0.0 to 1.0
  final DateTime createdAt;
  DateTime updatedAt;
  DateTime? expiresAt;
  final String? sourceMessageId;

  CompanionMemoryItem({
    required this.id,
    this.characterId,
    required this.factKey,
    required this.factValue,
    required this.tier,
    this.confidenceScore = 1.0,
    required this.createdAt,
    required this.updatedAt,
    this.expiresAt,
    this.sourceMessageId,
  });

  bool get isGlobalPreference => characterId == null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'characterId': characterId,
        'factKey': factKey,
        'factValue': factValue,
        'tier': tier.name,
        'confidenceScore': confidenceScore,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'expiresAt': expiresAt?.toIso8601String(),
        'sourceMessageId': sourceMessageId,
      };

  factory CompanionMemoryItem.fromJson(Map<String, dynamic> json) => CompanionMemoryItem(
        id: json['id'] as String,
        characterId: json['characterId'] as String?,
        factKey: json['factKey'] as String,
        factValue: json['factValue'] as String,
        tier: MemoryConfidenceTier.values.firstWhere(
          (t) => t.name == json['tier'],
          orElse: () => MemoryConfidenceTier.confirmedFact,
        ),
        confidenceScore: (json['confidenceScore'] as num?)?.toDouble() ?? 1.0,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        expiresAt: json['expiresAt'] != null ? DateTime.parse(json['expiresAt'] as String) : null,
        sourceMessageId: json['sourceMessageId'] as String?,
      );
}

/// Human-readable explanation of why a recalled memory was used (MEM-005).
class MemoryAttribution {
  final String memoryId;
  final String factSummary;
  final double relevanceScore;
  final String explanation;

  const MemoryAttribution({
    required this.memoryId,
    required this.factSummary,
    required this.relevanceScore,
    required this.explanation,
  });
}

/// Contradiction detected between two memories (MEM-006).
class MemoryConflict {
  final String factKey;
  final CompanionMemoryItem existingItem;
  final String incomingValue;
  final String conflictDescription;

  const MemoryConflict({
    required this.factKey,
    required this.existingItem,
    required this.incomingValue,
    required this.conflictDescription,
  });
}

/// Tombstone record to ensure deleted memories never re-emerge via sync or backup restore (MEM-008, MEM-010).
class MemoryTombstone {
  final String memoryId;
  final String? characterId;
  final DateTime deletedAt;

  const MemoryTombstone({
    required this.memoryId,
    this.characterId,
    required this.deletedAt,
  });

  Map<String, dynamic> toJson() => {
        'memoryId': memoryId,
        'characterId': characterId,
        'deletedAt': deletedAt.toIso8601String(),
      };

  factory MemoryTombstone.fromJson(Map<String, dynamic> json) => MemoryTombstone(
        memoryId: json['memoryId'] as String,
        characterId: json['characterId'] as String?,
        deletedAt: DateTime.parse(json['deletedAt'] as String),
      );
}

/// Traceable audit entry for memory access (MEM-013).
class MemoryAuditRecord {
  final String query;
  final String accessedMemoryId;
  final double relevanceScore;
  final DateTime timestamp;
  final String? invokingCharacterId;

  const MemoryAuditRecord({
    required this.query,
    required this.accessedMemoryId,
    required this.relevanceScore,
    required this.timestamp,
    this.invokingCharacterId,
  });
}

/// Comprehensive coordinator for companion memory management, in-place corrections,
/// sensitivity exclusion, conflict resolution, tombstone sync, and retention cleanup.
///
/// Implements MEM-002 through MEM-015:
/// - MEM-002: In-place memory correction without global deletion.
/// - MEM-003: Distinct confirmed facts vs inferred preferences vs transient context.
/// - MEM-004: Transient conversation detail filtering.
/// - MEM-005: Recalled memory explanations and attribution metadata.
/// - MEM-006: Conflicting memory detection and correction path.
/// - MEM-007: Stale, duplicate, and low-confidence memory expiry limits.
/// - MEM-008: Multi-device deletion propagation via tombstone queues.
/// - MEM-009: Sensitive topic DLP scanning and exclusion.
/// - MEM-010: Backup and restore tombstone enforcement.
/// - MEM-011: Per-character vs account-wide preference isolation.
/// - MEM-012: Ephemeral memory-free conversation mode.
/// - MEM-013: Retrieval auditing for relevance, recency, and traceability.
/// - MEM-014: Clean memory handling across account switches and restore.
/// - MEM-015: User-controlled retention periods and automated cleanup.
class CompanionMemoryCoordinator {
  static const String tag = 'CompanionMemoryCoordinator';

  final Map<String, CompanionMemoryItem> _memoryStore = {};
  final Map<String, MemoryTombstone> _tombstoneStore = {};
  final List<MemoryAuditRecord> _auditLogs = [];

  bool _isEphemeralMode = false;
  MemoryRetentionPeriod _retentionPeriod = MemoryRetentionPeriod.indefinite;
  String _activeUserId = 'default_user';

  CompanionMemoryCoordinator({
    MemoryRetentionPeriod defaultRetention = MemoryRetentionPeriod.indefinite,
  }) : _retentionPeriod = defaultRetention;

  // ── MEM-012: Ephemeral Memory-Free Mode ──────────────────────────────────────

  bool get isEphemeralMode => _isEphemeralMode;

  void setEphemeralMode(bool enabled) {
    _isEphemeralMode = enabled;
    AppLogger.info(tag, 'Ephemeral mode toggled to: $enabled');
  }

  // ── MEM-003 & MEM-004 & MEM-009: Record Memory with Guardrails ──────────────

  /// Records a memory item, respecting sensitive DLP exclusions, ephemeral mode,
  /// and transient filters.
  CompanionMemoryItem? recordMemory({
    required String factKey,
    required String factValue,
    String? characterId,
    MemoryConfidenceTier tier = MemoryConfidenceTier.confirmedFact,
    double confidenceScore = 1.0,
    String? sourceMessageId,
  }) {
    // MEM-012: Do not write in ephemeral mode
    if (_isEphemeralMode) {
      AppLogger.info(tag, 'Skipping memory save: Ephemeral mode active.');
      return null;
    }

    // MEM-009: Sensitive topic DLP exclusion
    if (isSensitiveTopic(factKey, factValue)) {
      AppLogger.warn(tag, 'Rejected memory persistence for sensitive topic ($factKey).');
      return null;
    }

    // MEM-004: Transient detail filtering
    if (tier == MemoryConfidenceTier.transientContext && !shouldPersistTransientDetail(factValue)) {
      AppLogger.info(tag, 'Dropped transient conversation detail: $factValue');
      return null;
    }

    // Generate or derive memory ID
    final id = 'mem_${characterId ?? "global"}_${factKey.toLowerCase().replaceAll(' ', '_')}';

    // MEM-010: Ensure not tombstoned
    if (_tombstoneStore.containsKey(id)) {
      AppLogger.warn(tag, 'Cannot save memory $id: Item has an active deletion tombstone.');
      return null;
    }

    final now = DateTime.now();
    DateTime? expires;
    if (_retentionPeriod != MemoryRetentionPeriod.indefinite) {
      expires = now.add(Duration(days: _retentionPeriod.days));
    }

    final item = CompanionMemoryItem(
      id: id,
      characterId: characterId,
      factKey: factKey,
      factValue: factValue,
      tier: tier,
      confidenceScore: confidenceScore,
      createdAt: now,
      updatedAt: now,
      expiresAt: expires,
      sourceMessageId: sourceMessageId,
    );

    _memoryStore[id] = item;
    AppLogger.info(tag, 'Recorded memory ($id): $factKey = $factValue [Tier: ${tier.name}]');
    return item;
  }

  // ── MEM-002: In-Place Memory Correction ─────────────────────────────────────

  /// Allows targeted correction of a memory without deleting other memories.
  bool updateMemoryInPlace({
    required String memoryId,
    required String newValue,
    double? updatedConfidence,
  }) {
    final item = _memoryStore[memoryId];
    if (item == null) return false;

    // Check sensitivity
    if (isSensitiveTopic(item.factKey, newValue)) {
      AppLogger.warn(tag, 'Correction rejected: New value violates sensitive topic policy.');
      return false;
    }

    item.factValue = newValue.trim();
    item.updatedAt = DateTime.now();
    if (updatedConfidence != null) {
      item.confidenceScore = updatedConfidence;
    }

    AppLogger.info(tag, 'Updated memory in-place ($memoryId): ${item.factKey} = ${item.factValue}');
    return true;
  }

  // ── MEM-004: Transient Detail Filter ────────────────────────────────────────

  /// Evaluates whether a statement contains durable facts vs fleeting context.
  bool shouldPersistTransientDetail(String statement) {
    final lower = statement.toLowerCase();
    final fleetingPatterns = [
      'eating lunch right now',
      'eating dinner right now',
      'drinking coffee currently',
      'it is raining today',
      'the weather is sunny',
      'feeling a bit tired today',
      'just woke up',
      'going to sleep now',
      'brb',
    ];
    return !fleetingPatterns.any(lower.contains);
  }

  // ── MEM-005: Recalled Memory Explanations & Attribution ──────────────────────

  MemoryAttribution createAttribution({
    required CompanionMemoryItem item,
    required String currentContextQuery,
    required double relevance,
  }) {
    return MemoryAttribution(
      memoryId: item.id,
      factSummary: '${item.factKey}: ${item.factValue}',
      relevanceScore: relevance,
      explanation: 'Recalled because you previously shared "${item.factValue}" related to your $currentContextQuery context.',
    );
  }

  // ── MEM-006: Conflict Resolution ────────────────────────────────────────────

  MemoryConflict? detectConflict({
    required String factKey,
    required String incomingValue,
    String? characterId,
  }) {
    final targetId = 'mem_${characterId ?? "global"}_${factKey.toLowerCase().replaceAll(' ', '_')}';
    final existing = _memoryStore[targetId];
    if (existing == null) return null;

    if (existing.factValue.trim().toLowerCase() != incomingValue.trim().toLowerCase()) {
      return MemoryConflict(
        factKey: factKey,
        existingItem: existing,
        incomingValue: incomingValue,
        conflictDescription:
            'Existing memory says "${existing.factValue}", but new statement indicates "$incomingValue".',
      );
    }
    return null;
  }

  // ── MEM-007: Stale, Duplicate, & Low-Confidence Expiry ───────────────────────

  int pruneStaleOrLowConfidenceMemories({
    double minConfidenceThreshold = 0.35,
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();
    final keysToRemove = <String>[];

    for (final entry in _memoryStore.entries) {
      final item = entry.value;

      // Check explicit expiration date
      final expiresAt = item.expiresAt;
      if (expiresAt != null && currentTime.isAfter(expiresAt)) {
        keysToRemove.add(entry.key);
        continue;
      }

      // Check low confidence tier
      if (item.confidenceScore < minConfidenceThreshold && item.tier != MemoryConfidenceTier.confirmedFact) {
        keysToRemove.add(entry.key);
        continue;
      }
    }

    for (final key in keysToRemove) {
      _memoryStore.remove(key);
    }

    AppLogger.info(tag, 'Pruned ${keysToRemove.length} stale or low-confidence memories.');
    return keysToRemove.length;
  }

  // ── MEM-008 & MEM-010: Memory Deletion & Tombstone Propagation ──────────────

  /// Deletes a memory and records an immutable tombstone so it cannot be restored.
  bool deleteMemory(String memoryId) {
    final existing = _memoryStore.remove(memoryId);
    final now = DateTime.now();

    // Register tombstone for multi-device sync and restore defense (MEM-008, MEM-010)
    _tombstoneStore[memoryId] = MemoryTombstone(
      memoryId: memoryId,
      characterId: existing?.characterId,
      deletedAt: now,
    );

    AppLogger.info(tag, 'Deleted memory $memoryId and generated tombstone.');
    return true;
  }

  bool isTombstoned(String memoryId) => _tombstoneStore.containsKey(memoryId);

  List<MemoryTombstone> get activeTombstones => _tombstoneStore.values.toList();

  // ── MEM-009: Sensitive Topic DLP Exclusion ──────────────────────────────────

  bool isSensitiveTopic(String factKey, String factValue) {
    final combined = '$factKey $factValue'.toLowerCase();
    // Credit card / CVV / PIN / SSN / passwords / medical diagnosis patterns
    final sensitivePatterns = [
      RegExp(r'\b\d{3}-\d{2}-\d{4}\b'), // SSN
      RegExp(r'\b(?:\d{4}[ -]?){3}\d{4}\b'), // Credit Card
      RegExp(r'\b(password|passwd|api_key|secret_key|pin number)\b'),
      RegExp(r'\b(medical diagnosis|psychiatric record|prescription drugs)\b'),
    ];
    return sensitivePatterns.any((p) => p.hasMatch(combined));
  }

  // ── MEM-011: Per-Character vs Global Memory Isolation ───────────────────────

  List<CompanionMemoryItem> retrieveMemoriesForCharacter({
    required String characterId,
    bool includeGlobalPreferences = true,
  }) {
    if (_isEphemeralMode) return const [];

    return _memoryStore.values.where((item) {
      if (item.characterId == characterId) return true;
      if (includeGlobalPreferences && item.isGlobalPreference) return true;
      return false;
    }).toList();
  }

  // ── MEM-013: Retrieval Audit Logging ────────────────────────────────────────

  void recordAuditAccess({
    required String query,
    required String memoryId,
    required double relevance,
    String? characterId,
  }) {
    _auditLogs.add(MemoryAuditRecord(
      query: query,
      accessedMemoryId: memoryId,
      relevanceScore: relevance,
      timestamp: DateTime.now(),
      invokingCharacterId: characterId,
    ));
  }

  List<MemoryAuditRecord> get auditLogs => List.unmodifiable(_auditLogs);

  // ── MEM-014: Account Switch & Restore Reconciliation ────────────────────────

  void handleAccountSwitch(String newUserId) {
    if (_activeUserId != newUserId) {
      AppLogger.info(tag, 'Switching active user from $_activeUserId to $newUserId. Flushing local memory store.');
      _memoryStore.clear();
      _tombstoneStore.clear();
      _auditLogs.clear();
      _activeUserId = newUserId;
    }
  }

  /// Restores items from remote backup, strictly rejecting any tombstoned entries (MEM-010).
  int mergeRestoredMemories(List<CompanionMemoryItem> restoredItems) {
    int restoredCount = 0;
    for (final item in restoredItems) {
      if (_tombstoneStore.containsKey(item.id)) {
        AppLogger.warn(tag, 'Blocked restoration of tombstoned memory: ${item.id}');
        continue;
      }
      _memoryStore[item.id] = item;
      restoredCount++;
    }
    return restoredCount;
  }

  // ── MEM-015: User Retention Periods & Automatic Cleanup ─────────────────────

  MemoryRetentionPeriod get retentionPeriod => _retentionPeriod;

  void setRetentionPeriod(MemoryRetentionPeriod period) {
    _retentionPeriod = period;
    AppLogger.info(tag, 'Memory retention period configured to: ${period.name}');
    performAutomaticRetentionCleanup();
  }

  int performAutomaticRetentionCleanup([DateTime? now]) {
    if (_retentionPeriod == MemoryRetentionPeriod.indefinite) return 0;
    final currentTime = now ?? DateTime.now();
    final cutoff = currentTime.subtract(Duration(days: _retentionPeriod.days));

    final expiredKeys = <String>[];
    for (final entry in _memoryStore.entries) {
      if (entry.value.updatedAt.isBefore(cutoff)) {
        expiredKeys.add(entry.key);
      }
    }

    for (final key in expiredKeys) {
      deleteMemory(key);
    }

    AppLogger.info(tag, 'Automated retention cleanup removed ${expiredKeys.length} expired memories.');
    return expiredKeys.length;
  }

  // ── Accessors for Inspection (SAFETY-002) ───────────────────────────────────

  List<CompanionMemoryItem> get allMemories => _memoryStore.values.toList();

  CompanionMemoryItem? getMemory(String id) => _memoryStore[id];

  void clearAllMemories() {
    _memoryStore.clear();
    AppLogger.info(tag, 'Cleared all companion memories.');
  }
}
