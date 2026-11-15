import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';

import 'package:flutter/foundation.dart' show kDebugMode;

/// Tracks watch history with position for auto-resume.
class WatchHistoryService {
  static const String _key = 'watch_history';

  static Future<List<WatchHistoryEntry>> getHistory() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getStringList(_key) ?? [];
    final entries = <WatchHistoryEntry>[];
    for (final s in raw) {
      try {
        final decoded = jsonDecode(s);
        if (decoded is Map<String, dynamic>) {
          entries.add(WatchHistoryEntry.fromJson(decoded));
        } else if (decoded is Map) {
          entries.add(
            WatchHistoryEntry.fromJson(
              Map<String, dynamic>.from(decoded),
            ),
          );
        }
      } catch (_) { /* skip corrupt stored entry; keep defaults */ }
    }
    entries.sort((a, b) => b.watchedAt.compareTo(a.watchedAt));
    return entries;
  }

  /// Save or update watch progress for an episode.
  static Future<void> saveProgress({
    required String animeId,
    required String animeTitle,
    required String animeCoverUrl,
    required String episodeId,
    required int episodeNumber,
    required int positionMs,
    required int durationMs,
  }) async {
    final list = await getHistory();
    // Remove existing entry for same anime+episode
    list.removeWhere((e) => e.animeId == animeId && e.episodeId == episodeId);
    list.insert(
      0,
      WatchHistoryEntry(
        animeId: animeId,
        animeTitle: animeTitle,
        animeCoverUrl: animeCoverUrl,
        episodeId: episodeId,
        episodeNumber: episodeNumber,
        positionMs: positionMs,
        durationMs: durationMs,
        watchedAt: DateTime.now(),
      ),
    );
    // Keep only last 100 entries
    if (list.length > 100) list.removeRange(100, list.length);
    await _save(list);
  }

  /// Get last watched position for a specific episode.
  static Future<int?> getLastPosition(String animeId, String episodeId) async {
    final list = await getHistory();
    WatchHistoryEntry? entry;
    try {
      entry = list.firstWhere(
        (e) => e.animeId == animeId && e.episodeId == episodeId,
      );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[WatchHistory] getLastPosition failed: $e');
      entry = null;
    }
    return entry?.positionMs;
  }

  /// Get the "Continue Watching" list (most recent per anime).
  static Future<List<WatchHistoryEntry>> getContinueWatching() async {
    final list = await getHistory();
    final seen = <String>{};
    final continueList = <WatchHistoryEntry>[];
    for (final e in list) {
      if (seen.contains(e.animeId)) continue;
      // Only show if not finished (< 90% watched)
      if (e.durationMs > 0 && e.positionMs / e.durationMs < 0.9) {
        continueList.add(e);
        seen.add(e.animeId);
      }
    }
    return continueList.take(20).toList();
  }

  static Future<void> clearHistory() async {
    final prefs = PrefsCache.instance;
    await prefs.remove(_key);
  }

  static Future<void> _save(List<WatchHistoryEntry> list) async {
    final prefs = PrefsCache.instance;
    await prefs.setStringList(
      _key,
      list.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }
}

class WatchHistoryEntry {
  final String animeId;
  final String animeTitle;
  final String animeCoverUrl;
  final String episodeId;
  final int episodeNumber;
  final int positionMs;
  final int durationMs;
  final DateTime watchedAt;

  WatchHistoryEntry({
    required this.animeId,
    required this.animeTitle,
    required this.animeCoverUrl,
    required this.episodeId,
    required this.episodeNumber,
    required this.positionMs,
    required this.durationMs,
    required this.watchedAt,
  });

  double get progress => durationMs > 0 ? positionMs / durationMs : 0;
  String get progressText {
    final mins = positionMs ~/ 60000;
    final total = durationMs ~/ 60000;
    return '${mins}m / ${total}m';
  }

  Map<String, dynamic> toJson() => {
    'animeId': animeId,
    'animeTitle': animeTitle,
    'animeCoverUrl': animeCoverUrl,
    'episodeId': episodeId,
    'episodeNumber': episodeNumber,
    'positionMs': positionMs,
    'durationMs': durationMs,
    'watchedAt': watchedAt.toIso8601String(),
  };

  factory WatchHistoryEntry.fromJson(Map<String, dynamic> j) =>
      WatchHistoryEntry(
        animeId: j['animeId']?.toString() ?? '',
        animeTitle: j['animeTitle']?.toString() ?? '',
        animeCoverUrl: j['animeCoverUrl']?.toString() ?? '',
        episodeId: j['episodeId']?.toString() ?? '',
        episodeNumber: (j['episodeNumber'] as num?)?.toInt() ?? 0,
        positionMs: (j['positionMs'] as num?)?.toInt() ?? 0,
        durationMs: (j['durationMs'] as num?)?.toInt() ?? 0,
        watchedAt: DateTime.tryParse(j['watchedAt']?.toString() ?? '') ??
            DateTime.now(),
      );
}
