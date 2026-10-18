import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// BOOT-012: Safe behavior when an app update changes required local data formats.
/// Manages versioned local schema migrations, atomic backups, rollback on failure,
/// and graceful fallback if data corruption is detected.

typedef MigrationStep = Future<void> Function();

/// Result of a schema migration attempt.
class MigrationResult {
  final int fromVersion;
  final int toVersion;
  final bool isSuccess;
  final bool resetPerformed;
  final String? errorMessage;
  final List<String> appliedSteps;

  const MigrationResult({
    required this.fromVersion,
    required this.toVersion,
    required this.isSuccess,
    this.resetPerformed = false,
    this.errorMessage,
    this.appliedSteps = const [],
  });

  bool get wasMigrated => fromVersion < toVersion && isSuccess;
  bool get isCleanInstall => fromVersion == 0;
}

/// Abstract storage adapter for reading and updating schema version and data.
abstract class MigrationStorageAdapter {
  Future<int> readSchemaVersion();
  Future<void> writeSchemaVersion(int version);
  Future<void> backupData(String backupKey);
  Future<void> restoreBackup(String backupKey);
  Future<void> purgeCorruptData();
}

/// In-memory default adapter for testing or fallback.
class InMemoryMigrationStorageAdapter implements MigrationStorageAdapter {
  int _version;
  final Map<String, dynamic> data = {};
  final Map<String, Map<String, dynamic>> _backups = {};

  InMemoryMigrationStorageAdapter({int initialVersion = 0}) : _version = initialVersion;

  @override
  Future<int> readSchemaVersion() async => _version;

  @override
  Future<void> writeSchemaVersion(int version) async {
    _version = version;
  }

  @override
  Future<void> backupData(String backupKey) async {
    _backups[backupKey] = Map<String, dynamic>.from(data);
  }

  @override
  Future<void> restoreBackup(String backupKey) async {
    final backup = _backups[backupKey];
    if (backup != null) {
      data.clear();
      data.addAll(Map<String, dynamic>.from(backup));
    }
  }

  @override
  Future<void> purgeCorruptData() async {
    data.clear();
  }
}

/// Coordinates versioned schema migrations during app startup.
class StartupMigrationCoordinator {
  final int targetSchemaVersion;
  final MigrationStorageAdapter storageAdapter;
  final Map<int, MigrationStep> _migrationSteps = {};
  final bool allowDataResetOnCorruption;

  StartupMigrationCoordinator({
    required this.targetSchemaVersion,
    required this.storageAdapter,
    this.allowDataResetOnCorruption = true,
  });

  /// Registers a migration handler from [fromVersion] to [fromVersion + 1].
  void registerStep(int fromVersion, MigrationStep step) {
    _migrationSteps[fromVersion] = step;
  }

  /// Runs the migration flow safely.
  Future<MigrationResult> runMigration() async {
    final currentVersion = await storageAdapter.readSchemaVersion();
    final applied = <String>[];

    // Clean install path: current version is 0
    if (currentVersion == 0) {
      AppLogger.info('StartupMigration', 'Clean install detected. Setting target schema v$targetSchemaVersion.');
      await storageAdapter.writeSchemaVersion(targetSchemaVersion);
      return MigrationResult(
        fromVersion: 0,
        toVersion: targetSchemaVersion,
        isSuccess: true,
      );
    }

    // Already up to date
    if (currentVersion == targetSchemaVersion) {
      return MigrationResult(
        fromVersion: currentVersion,
        toVersion: targetSchemaVersion,
        isSuccess: true,
      );
    }

    // Down-grade path (unsupported schema from future release)
    if (currentVersion > targetSchemaVersion) {
      AppLogger.warn(
        'StartupMigration',
        'Downgrade detected: stored v$currentVersion > target v$targetSchemaVersion.',
      );
      if (allowDataResetOnCorruption) {
        await storageAdapter.purgeCorruptData();
        await storageAdapter.writeSchemaVersion(targetSchemaVersion);
        return MigrationResult(
          fromVersion: currentVersion,
          toVersion: targetSchemaVersion,
          isSuccess: true,
          resetPerformed: true,
          errorMessage: 'Downgrade detected; data safely reset to target schema.',
        );
      } else {
        return MigrationResult(
          fromVersion: currentVersion,
          toVersion: targetSchemaVersion,
          isSuccess: false,
          errorMessage: 'Cannot downgrade schema from v$currentVersion to v$targetSchemaVersion.',
        );
      }
    }

    // Upgrade migration path (currentVersion < targetSchemaVersion)
    const backupKey = 'migration_pre_upgrade_backup';
    try {
      await storageAdapter.backupData(backupKey);
    } catch (e) {
      AppLogger.warn('StartupMigration', 'Backup before migration failed: $e');
    }

    int pointer = currentVersion;
    try {
      while (pointer < targetSchemaVersion) {
        final step = _migrationSteps[pointer];
        if (step == null) {
          throw StateError('Missing migration step from v$pointer to v${pointer + 1}');
        }
        AppLogger.info('StartupMigration', 'Executing migration step v$pointer -> v${pointer + 1}...');
        await step();
        applied.add('v$pointer->v${pointer + 1}');
        pointer++;
        await storageAdapter.writeSchemaVersion(pointer);
      }

      AppLogger.info('StartupMigration', 'Successfully migrated to target schema v$targetSchemaVersion.');
      return MigrationResult(
        fromVersion: currentVersion,
        toVersion: targetSchemaVersion,
        isSuccess: true,
        appliedSteps: applied,
      );
    } catch (error, stackTrace) {
      AppLogger.error('StartupMigration', 'Migration failed at v$pointer: $error', error, stackTrace);
      // Attempt restore
      try {
        await storageAdapter.restoreBackup(backupKey);
        await storageAdapter.writeSchemaVersion(currentVersion);
      } catch (restoreErr) {
        AppLogger.error('StartupMigration', 'Rollback failed: $restoreErr');
      }

      if (allowDataResetOnCorruption) {
        try {
          await storageAdapter.purgeCorruptData();
          await storageAdapter.writeSchemaVersion(targetSchemaVersion);
          return MigrationResult(
            fromVersion: currentVersion,
            toVersion: targetSchemaVersion,
            isSuccess: true,
            resetPerformed: true,
            errorMessage: 'Migration failed ($error). Performed safe reset to target schema.',
            appliedSteps: applied,
          );
        } catch (resetErr) {
          AppLogger.error('StartupMigration', 'Safe reset failed: $resetErr');
        }
      }

      return MigrationResult(
        fromVersion: currentVersion,
        toVersion: pointer,
        isSuccess: false,
        errorMessage: error.toString(),
        appliedSteps: applied,
      );
    }
  }
}
