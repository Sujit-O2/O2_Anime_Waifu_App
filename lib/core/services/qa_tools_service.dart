/// AL44 — QA tools: clear image caches, reset prefs, dump local DBs.
///
/// [QaToolsService] powers the hidden developer menu (AL43). Every action
/// is explicit and user-initiated; destructive actions require [confirm]
/// from the caller (the dev-menu bottom sheet passes a dialog result).
library;

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// QA maintenance actions for the hidden developer menu (AL44).
abstract final class QaToolsService {
  /// Evicts in-memory + disk image caches (Flutter + cached_network_image).
  static Future<String> clearImageCaches(BuildContext context) async {
    try {
      // TODO(Architecture): Migrate PaintingBinding.instance to DI
PaintingBinding.instance.imageCache.clear();
      // TODO(Architecture): Migrate PaintingBinding.instance to DI
PaintingBinding.instance.imageCache.clearLiveImages();
      await DefaultCacheManager().emptyCache();
      await CachedNetworkImage.evictFromCache('');
    } catch (e, st) {
      AppLogger.warn('QaTools', 'clearImageCaches partial failure: $e', e, st);
    }
    // ignore: use_build_context_synchronously — cache eviction only; no UI read.
    return 'Image caches cleared';
  }

  /// Resets non-identity SharedPreferences, preserving login/device keys.
  static Future<String> resetPrefs() async {
    const preserved = <String>{
      'anonymous_device_id_v1',
      'auth_token',
      'refresh_token',
      'user_id',
    };
    try {
      final prefs = PrefsCache.instance;
      final keys = prefs.getKeys().toList();
      var cleared = 0;
      for (final key in keys) {
        if (preserved.contains(key)) continue;
        await prefs.remove(key);
        cleared++;
      }
      return 'Prefs reset ($cleared keys cleared, ${preserved.length} preserved)';
    } catch (e, st) {
      AppLogger.warn('QaTools', 'resetPrefs failed: $e', e, st);
      return 'Prefs reset failed: $e';
    }
  }

  /// Dumps AppDB (sqflite) kv + feature_stats row counts, then wipes test
  /// rows when [wipe] is true. Production kv rows are never wiped unless
  /// [wipe] is explicitly true from the dev menu confirm dialog.
  static Future<String> dumpLocalDbs({bool wipe = false}) async {
    try {
      final summary = await // TODO(Architecture): Migrate AppDB.instance to DI
AppDB.instance.debugSummary();
      if (wipe) {
        await // TODO(Architecture): Migrate AppDB.instance to DI
AppDB.instance.clearEphemeral();
        return 'DBs dumped + ephemeral rows wiped. $summary';
      }
      return 'DB snapshot. $summary';
    } catch (e, st) {
      AppLogger.warn('QaTools', 'dumpLocalDbs failed: $e', e, st);
      return 'DB dump failed: $e';
    }
  }
}
