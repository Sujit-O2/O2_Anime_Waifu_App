import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/image_cache_manager.dart';

class StorageMaintenanceService {
  static Future<void> runDailyStorageMaintenance() async {
    const lastRunKey = 'storage_maintenance_last_run_epoch_ms';
    const lastResultKey = 'storage_maintenance_last_result';
    const minIntervalMs = 24 * 60 * 60 * 1000;
    try {
      final prefs = PrefsCache.instance;
      final now = DateTime.now().millisecondsSinceEpoch;
      final lastRun = prefs.getInt(lastRunKey) ?? 0;
      if (now - lastRun < minIntervalMs) return;

      final cacheManager = ImageCacheManager();
      await cacheManager.initialize();
      cacheManager.cleanupExpiredCache();
      final tempDir = await getTemporaryDirectory();
      await pruneOldTempFiles(tempDir, maxAge: const Duration(days: 7));
      await prefs.setInt(lastRunKey, now);
      await prefs.setString(lastResultKey, 'ok');
    } catch (e, st) {
      if (kDebugMode) {
        AppLogger.debug('Storage', 'Daily storage maintenance failed: $e\n$st');
      }
      try {
        final prefs = PrefsCache.instance;
        await prefs.setString(lastResultKey, 'error: $e');
      } catch (e2, st) {
        if (kDebugMode) {
          AppLogger.debug('StorageMaintenance', 'Failed to record error: $e2');
        }
      }
    }
  }

  static Future<void> pruneOldTempFiles(
    Directory dir, {
    required Duration maxAge,
  }) async {
    final now = DateTime.now();
    final entities = await dir
        .list(recursive: true, followLinks: false)
        .toList();
    for (final entity in entities) {
      if (entity is! File) continue;
      try {
        final stat = await entity.stat();
        final age = now.difference(stat.modified);
        if (age > maxAge) {
          await entity.delete();
        }
      } catch (e, st) {
        if (kDebugMode) {
          AppLogger.debug('StorageMaintenance', 'Temp file delete failed: $e');
        }
      }
    }
  }
}
