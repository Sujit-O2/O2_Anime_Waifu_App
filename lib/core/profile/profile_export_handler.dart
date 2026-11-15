import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/services/database_storage/user_data_wipe_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';

/// FEAT-SEC-005 — One-Tap Data Export & Purge (GDPR).
///
/// Replaces the former empty stub. `exportAll` bundles profile + chat +
/// affection + settings into one JSON archive and shares it via the same
/// `share_plus` / `path_provider` pattern as `ChatShareExportPage`.
/// `purgeAll` permanently wipes SharedPreferences + [AppDB] tables (plus
/// blobs/memory via [UserDataWipeService]) — callers must gate it behind
/// an explicit confirmation dialog (see `DataPrivacyPage`).
class ProfileExportHandler {
  ProfileExportHandler._();
  static final ProfileExportHandler instance = ProfileExportHandler._();

  /// Pure archive builder — no platform channels, unit-testable.
  static Map<String, dynamic> buildExportArchive({
    required Map<String, dynamic> profile,
    required List<Map<String, dynamic>> chat,
    required Map<String, dynamic> affection,
    required Map<String, dynamic> settings,
    DateTime? exportedAt,
  }) =>
      <String, dynamic>{
        'app': 'O2-Waifu',
        'exportType': 'gdpr_data_export',
        'exportedAt': (exportedAt ?? DateTime.now()).toIso8601String(),
        'profile': profile,
        'chat': chat,
        'affection': affection,
        'settings': settings,
      };

  /// Backwards-compatible name from the old stub.
  Future<File> export() => exportAll();

  /// Gathers local data, writes the JSON archive, and opens the share sheet.
  Future<File> exportAll({List<Map<String, dynamic>>? chatMessages}) async {
    final prefs = await SharedPreferences.getInstance();
    final all = <String, Object?>{for (final k in prefs.getKeys()) k: prefs.get(k)};

    final profile = <String, dynamic>{
      for (final e in all.entries)
        if (e.key.startsWith('user_profile_') || e.key == 'profile_cache_v1')
          e.key: e.value,
    };
    final chat = chatMessages ??
        _decodeChatCache(all) ??
        <Map<String, dynamic>>[];
    final aff = AffectionService.instance;
    final affection = <String, dynamic>{
      'points': aff.points,
      'streakDays': aff.streakDays,
      'levelName': aff.levelName,
      'levelProgress': aff.levelProgress,
    };
    final settings = <String, dynamic>{
      for (final e in all.entries)
        if (!e.key.startsWith('user_profile_') &&
            e.key != 'profile_cache_v1' &&
            !e.key.startsWith('local_chat_cache'))
          e.key: e.value,
    };

    final archive = buildExportArchive(
      profile: profile,
      chat: chat,
      affection: affection,
      settings: settings,
    );
    final dir = await getApplicationDocumentsDirectory();
    final file = File(
      '${dir.path}/o2_waifu_gdpr_export_${DateTime.now().millisecondsSinceEpoch}.json',
    );
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(archive));
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'O2-Waifu GDPR Data Export',
      text: 'My O2-Waifu data export (GDPR)',
    );
    return file;
  }

  /// Permanently wipes all local user data. Never throws — partial failures
  /// are reported in [PurgeResult.failedSteps].
  Future<PurgeResult> purgeAll() async {
    final failures = <String>[];

    // 1) Blobs, long-term memory, companion profiles, chat cache, AppDB.
    try {
      final wipe = await UserDataWipeService.instance.wipeOnLogout();
      failures.addAll(wipe.failedSteps);
    } catch (_) {
      failures.add('user_data_wipe');
    }

    // 2) Full SharedPreferences clear (GDPR purge — no preserved keys).
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (_) {
      failures.add('prefs_clear');
    }

    // 3) AppDB tables (kv + feature_stats) — belt and braces after wipe.
    try {
      await AppDB.instance.clearAll();
    } catch (_) {
      failures.add('appdb_clear');
    }

    PrefsCache.reset();
    return PurgeResult(failedSteps: List.unmodifiable(failures));
  }

  List<Map<String, dynamic>>? _decodeChatCache(Map<String, Object?> all) {
    for (final e in all.entries) {
      if (e.key == 'local_chat_cache_v1' ||
          e.key.startsWith('local_chat_cache_v1_')) {
        final raw = e.value;
        if (raw is String) {
          try {
            final decoded = jsonDecode(raw);
            if (decoded is List) {
              return decoded
                  .whereType<Map<String, dynamic>>()
                  .toList();
            }
          } catch (_) {
            // Not JSON — fall through to empty chat.
          }
        }
      }
    }
    return null;
  }
}

/// Outcome of [ProfileExportHandler.purgeAll].
class PurgeResult {
  const PurgeResult({required this.failedSteps});

  final List<String> failedSteps;

  bool get ok => failedSteps.isEmpty;
}
