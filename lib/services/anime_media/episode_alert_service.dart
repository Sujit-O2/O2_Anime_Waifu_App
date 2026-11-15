import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

/// Episode Alert Service — checks for new episodes of followed anime.
/// Uses Jikan API to poll for newly aired episodes.
class EpisodeAlertService {
  static const String _followedKey = 'episode_alerts_followed';
  static const String _lastCheckKey = 'episode_alerts_last_check';
  static const String _alertsKey = 'episode_alerts_pending';

  /// Follow an anime for new episode alerts.
  static Future<void> followAnime(FollowedAnime anime) async {
    final list = await getFollowedAnime();
    if (list.any((e) => e.malId == anime.malId)) return;
    list.add(anime);
    await _saveFollowed(list);
  }

  /// Unfollow an anime.
  static Future<void> unfollowAnime(int malId) async {
    final list = await getFollowedAnime();
    list.removeWhere((e) => e.malId == malId);
    await _saveFollowed(list);
  }

  /// Check if an anime is being followed.
  static Future<bool> isFollowed(int malId) async {
    final list = await getFollowedAnime();
    return list.any((e) => e.malId == malId);
  }

  /// Get all followed anime.
  static Future<List<FollowedAnime>> getFollowedAnime() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getStringList(_followedKey) ?? [];
    final list = <FollowedAnime>[];
    for (final s in raw) {
      try {
        final decoded = jsonDecode(s);
        if (decoded is Map<String, dynamic>) {
          list.add(FollowedAnime.fromJson(decoded));
        } else if (decoded is Map) {
          list.add(FollowedAnime.fromJson(Map<String, dynamic>.from(decoded)));
        }
      } catch (_) { /* skip corrupt stored entry; keep defaults */ }
    }
    return list;
  }

  /// Check for new episodes (call periodically or on app launch).
  static Future<List<EpisodeAlert>> checkForNewEpisodes() async {
    final followed = await getFollowedAnime();
    if (followed.isEmpty) return [];

    final prefs = PrefsCache.instance;

    // Fetch all anime in parallel with staggered delays — use local variables
    // per-task and batch-apply after to avoid race on shared mutable state (#144)
    final results = await Future.wait(
      followed.asMap().entries.map((entry) async {
        final i = entry.key;
        final anime = entry.value;
        await Future.delayed(Duration(milliseconds: i * 400));
        // Local snapshot — never mutate shared list inside parallel task
        int localEpisode = anime.lastKnownEpisode;
        bool localIsAiring = anime.isAiring;
        EpisodeAlert? localAlert;
        try {
          final resp = await secureHttpClient
              .get(
                Uri.parse('https://api.jikan.moe/v4/anime/${anime.malId}'),
                headers: {'User-Agent': 'AnimeWaifuApp/3.0'},
              )
              .timeout(const Duration(seconds: 10));

          if (resp.statusCode == 200) {
            final decoded = jsonDecode(resp.body);
            final data = decoded is Map
                ? (decoded['data'] as Map<dynamic, dynamic>? ?? {})
                : {};
            final currentEps = (data['episodes'] as num?)?.toInt() ?? 0;
            final status = data['status']?.toString() ?? '';

            if (currentEps > localEpisode) {
              localAlert = EpisodeAlert(
                malId: anime.malId,
                title: anime.title,
                coverUrl: anime.coverUrl,
                newEpisode: currentEps,
                previousEpisode: localEpisode,
              );
              localEpisode = currentEps;
            }
            localIsAiring = status == 'Currently Airing';
          }
        } catch (e) {
          if (kDebugMode)
            AppLogger.debug(
              'Auto',
              'Alert check failed for ${anime.title}: $e',
            );
        }
        return (
          index: i,
          episode: localEpisode,
          isAiring: localIsAiring,
          alert: localAlert,
        );
      }),
    );

    // Batch-apply local results to shared state after all futures complete
    final alerts = <EpisodeAlert>[];
    for (final r in results) {
      followed[r.index].lastKnownEpisode = r.episode;
      followed[r.index].isAiring = r.isAiring;
      final alert = r.alert;
      if (alert != null) alerts.add(alert);
    }

    await _saveFollowed(followed);
    if (alerts.isNotEmpty) {
      await _saveAlerts(alerts);
    }
    await prefs.setString(_lastCheckKey, DateTime.now().toIso8601String());
    return alerts;
  }

  /// Get pending alerts (not yet seen by user).
  static Future<List<EpisodeAlert>> getPendingAlerts() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getStringList(_alertsKey) ?? [];
    final list = <EpisodeAlert>[];
    for (final s in raw) {
      try {
        final decoded = jsonDecode(s);
        if (decoded is Map<String, dynamic>) {
          list.add(EpisodeAlert.fromJson(decoded));
        } else if (decoded is Map) {
          list.add(EpisodeAlert.fromJson(Map<String, dynamic>.from(decoded)));
        }
      } catch (_) { /* skip corrupt stored entry; keep defaults */ }
    }
    return list;
  }

  /// Clear all pending alerts.
  static Future<void> clearAlerts() async {
    final prefs = PrefsCache.instance;
    await prefs.remove(_alertsKey);
  }

  /// Get last check timestamp.
  static Future<DateTime?> getLastCheckTime() async {
    final prefs = PrefsCache.instance;
    final str = prefs.getString(_lastCheckKey);
    return str != null ? DateTime.tryParse(str) : null;
  }

  static Future<void> _saveFollowed(List<FollowedAnime> list) async {
    final prefs = PrefsCache.instance;
    await prefs.setStringList(
      _followedKey,
      list.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }

  static Future<void> _saveAlerts(List<EpisodeAlert> alerts) async {
    final prefs = PrefsCache.instance;
    final existing = prefs.getStringList(_alertsKey) ?? [];
    final all = [...existing, ...alerts.map((a) => jsonEncode(a.toJson()))];
    await prefs.setStringList(_alertsKey, all);
  }
}

class FollowedAnime {
  final int malId;
  final String title;
  final String coverUrl;
  int lastKnownEpisode;
  bool isAiring;

  FollowedAnime({
    required this.malId,
    required this.title,
    required this.coverUrl,
    required this.lastKnownEpisode,
    this.isAiring = true,
  });

  Map<String, dynamic> toJson() => {
    'malId': malId,
    'title': title,
    'coverUrl': coverUrl,
    'lastKnownEpisode': lastKnownEpisode,
    'isAiring': isAiring,
  };

  factory FollowedAnime.fromJson(Map<String, dynamic> j) => FollowedAnime(
    malId: (j['malId'] as num?)?.toInt() ?? 0,
    title: j['title']?.toString() ?? '',
    coverUrl: j['coverUrl']?.toString() ?? '',
    lastKnownEpisode: (j['lastKnownEpisode'] as num?)?.toInt() ?? 0,
    isAiring: j['isAiring'] == true,
  );
}

class EpisodeAlert {
  final int malId;
  final String title;
  final String coverUrl;
  final int newEpisode;
  final int previousEpisode;
  final DateTime createdAt;

  EpisodeAlert({
    required this.malId,
    required this.title,
    required this.coverUrl,
    required this.newEpisode,
    required this.previousEpisode,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'malId': malId,
    'title': title,
    'coverUrl': coverUrl,
    'newEpisode': newEpisode,
    'previousEpisode': previousEpisode,
    'createdAt': createdAt.toIso8601String(),
  };

  factory EpisodeAlert.fromJson(Map<String, dynamic> j) => EpisodeAlert(
    malId: (j['malId'] as num?)?.toInt() ?? 0,
    title: j['title']?.toString() ?? '',
    coverUrl: j['coverUrl']?.toString() ?? '',
    newEpisode: (j['newEpisode'] as num?)?.toInt() ?? 0,
    previousEpisode: (j['previousEpisode'] as num?)?.toInt() ?? 0,
    createdAt: DateTime.tryParse(j['createdAt']?.toString() ?? '') ??
        DateTime.now(),
  );
}
