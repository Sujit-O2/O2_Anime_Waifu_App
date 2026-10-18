abstract class BackupRestoreService {
  /// Exports the system-level data to a backup file.
  Future<void> exportData(String destinationPath);

  /// Imports and restores system-level data from a backup file.
  Future<void> importData(String sourcePath);

  /// Checks if a backup exists at the given path.
  Future<bool> backupExists(String path);
}
