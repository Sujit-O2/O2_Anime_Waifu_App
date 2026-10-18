import 'package:anime_waifu/utils/app_logger.dart';

/// Thrown when an account attempts to access or mutate resources belonging to another account (FIREBASE-015).
class AccountIsolationException implements Exception {
  final String activeUserId;
  final String targetUserId;
  final String resource;

  const AccountIsolationException({
    required this.activeUserId,
    required this.targetUserId,
    required this.resource,
  });

  @override
  String toString() =>
      'AccountIsolationException: Active user $activeUserId cannot access resource "$resource" belonging to $targetUserId';
}

/// Strategy for resolving divergent records during offline sync (FIREBASE-015).
enum SyncConflictStrategy {
  lastWriteWins,
  remoteWins,
  localWins,
}

/// Represents a versioned data record subject to cloud synchronization.
class SyncRecord<T> {
  final String id;
  final String ownerUserId;
  final T data;
  final DateTime updatedAt;
  final int version;
  final bool isDeleted;

  const SyncRecord({
    required this.id,
    required this.ownerUserId,
    required this.data,
    required this.updatedAt,
    required this.version,
    this.isDeleted = false,
  });

  SyncRecord<T> copyWith({
    T? data,
    DateTime? updatedAt,
    int? version,
    bool? isDeleted,
  }) =>
      SyncRecord<T>(
        id: id,
        ownerUserId: ownerUserId,
        data: data ?? this.data,
        updatedAt: updatedAt ?? this.updatedAt,
        version: version ?? this.version,
        isDeleted: isDeleted ?? this.isDeleted,
      );
}

/// Handles multi-tenant account isolation, sync conflict reconciliation, and deletion cascade propagation (FIREBASE-015).
class OfflineConflictResolver {
  static final OfflineConflictResolver instance = OfflineConflictResolver();

  final Set<String> _tombstones = {};

  Set<String> get tombstones => Set.unmodifiable(_tombstones);

  /// Enforces account isolation: verifies that [activeUserId] strictly matches [resourceOwnerId].
  void enforceAccountIsolation({
    required String activeUserId,
    required String resourceOwnerId,
    required String resourceDescription,
  }) {
    if (activeUserId != resourceOwnerId) {
      AppLogger.warn(
        'OfflineConflictResolver',
        'Account isolation breach blocked: user $activeUserId attempted access on $resourceOwnerId/$resourceDescription',
      );
      throw AccountIsolationException(
        activeUserId: activeUserId,
        targetUserId: resourceOwnerId,
        resource: resourceDescription,
      );
    }
  }

  /// Resolves conflicts between divergent local and remote records.
  SyncRecord<T> resolve<T>({
    required SyncRecord<T> localRecord,
    required SyncRecord<T> remoteRecord,
    SyncConflictStrategy strategy = SyncConflictStrategy.lastWriteWins,
  }) {
    // 1. Account isolation check: both must belong to same owner
    enforceAccountIsolation(
      activeUserId: localRecord.ownerUserId,
      resourceOwnerId: remoteRecord.ownerUserId,
      resourceDescription: 'Sync conflict resolution for ${localRecord.id}',
    );

    // 2. Tombstone / deletion precedence: if either record is marked deleted with equal or higher version, deletion wins
    if (localRecord.isDeleted || remoteRecord.isDeleted) {
      final winningRecord = localRecord.version >= remoteRecord.version ? localRecord : remoteRecord;
      AppLogger.info('OfflineConflictResolver', 'Conflict resolved via deletion tombstone for ${localRecord.id}');
      return winningRecord.copyWith(isDeleted: true);
    }

    // 3. Strategy resolution
    switch (strategy) {
      case SyncConflictStrategy.localWins:
        return localRecord;
      case SyncConflictStrategy.remoteWins:
        return remoteRecord;
      case SyncConflictStrategy.lastWriteWins:
        if (localRecord.updatedAt.isAfter(remoteRecord.updatedAt)) {
          return localRecord;
        } else if (remoteRecord.updatedAt.isAfter(localRecord.updatedAt)) {
          return remoteRecord;
        }
        // If timestamps identical, compare monotonic version counter
        return localRecord.version >= remoteRecord.version ? localRecord : remoteRecord;
    }
  }

  /// Propagates deletion cascade across account resources, creating tombstones to prevent zombie resurrections.
  List<String> propagateAccountDeletion({
    required String activeUserId,
    required String targetUserId,
    required List<String> resourceKeys,
    required void Function(String resourceKey) onPurgeLocalResource,
  }) {
    enforceAccountIsolation(
      activeUserId: activeUserId,
      resourceOwnerId: targetUserId,
      resourceDescription: 'Account deletion cascade',
    );

    final purged = <String>[];
    for (final key in resourceKeys) {
      final tombstoneKey = '$targetUserId:$key';
      _tombstones.add(tombstoneKey);
      onPurgeLocalResource(key);
      purged.add(key);
    }

    AppLogger.info(
      'OfflineConflictResolver',
      'Propagated deletion cascade for account $targetUserId: purged ${purged.length} resources with tombstones.',
    );
    return purged;
  }

  /// Checks if a resource key has been tombstoned for a specific user.
  bool isTombstoned(String userId, String resourceKey) {
    return _tombstones.contains('$userId:$resourceKey');
  }

  void reset() {
    _tombstones.clear();
  }
}
