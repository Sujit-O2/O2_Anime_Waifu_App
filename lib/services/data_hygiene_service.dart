import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart';

class DataHygieneService {
  static final DataHygieneService instance = DataHygieneService._();
  DataHygieneService._();

  Future<void> performHygieneCheck() async {
    try {
      await clearTemporaryCaches();
      await clearOldLogs();
    } catch (e, st) {
      if (kDebugMode) {
        AppLogger.debug('DataHygiene', 'Hygiene check failed: $e\n$st');
      }
    }
  }

  Future<void> clearTemporaryCaches() async {
    try {
      final tempDir = await getTemporaryDirectory();
      if (tempDir.existsSync()) {
        final tempFiles = tempDir.listSync(recursive: true);
        int deletedCount = 0;
        final now = DateTime.now();
        for (final entity in tempFiles) {
          if (entity is File) {
            final stat = entity.statSync();
            if (now.difference(stat.modified).inDays > 7) {
              entity.deleteSync();
              deletedCount++;
            }
          }
        }
        if (kDebugMode) {
          AppLogger.debug('DataHygiene', 'Cleared $deletedCount old temp files.');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        AppLogger.debug('DataHygiene', 'Failed to clear temp caches: $e');
      }
    }
  }

  Future<void> clearOldLogs() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final logsDir = Directory('${appDir.path}/logs');
      if (logsDir.existsSync()) {
        final logFiles = logsDir.listSync();
        int deletedCount = 0;
        final now = DateTime.now();
        for (final entity in logFiles) {
          if (entity is File) {
            final stat = entity.statSync();
            if (now.difference(stat.modified).inDays > 30) {
              entity.deleteSync();
              deletedCount++;
            }
          }
        }
        if (kDebugMode) {
          AppLogger.debug('DataHygiene', 'Cleared $deletedCount old log files.');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        AppLogger.debug('DataHygiene', 'Failed to clear old logs: $e');
      }
    }
  }
}
