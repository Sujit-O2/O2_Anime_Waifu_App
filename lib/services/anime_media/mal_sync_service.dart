import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

/// MyAnimeList Sync using Jikan API.
/// Requires NO API Key or OAuth login — just a username!
class MalSyncService {
  static const String _usernameKey = 'mal_username';
  static const String _malStatusKey = 'mal_sync_enabled';

  /// Check if MAL sync is configured.
  static Future<bool> isEnabled() async {
    final prefs = PrefsCache.instance;
    return prefs.getBool(_malStatusKey) ?? false;
  }

  /// Save MAL Username.
  static Future<void> setUsername(String username) async {
    final prefs = PrefsCache.instance;
    await prefs.setString(_usernameKey, username.trim());
    await prefs.setBool(_malStatusKey, username.trim().isNotEmpty);
  }

  /// Get stored Username.
  static Future<String?> getUsername() async {
    final prefs = PrefsCache.instance;
    return prefs.getString(_usernameKey);
  }

  /// Logout / disconnect MAL.
  static Future<void> disconnect() async {
    final prefs = PrefsCache.instance;
    await prefs.remove(_usernameKey);
    await prefs.setBool(_malStatusKey, false);
  }

  /// Get the user's MAL anime list via Jikan API v4.
  static Future<List<MalAnimeEntry>> getMyList({int limit = 50}) async {
    final username = await getUsername();
    if (username == null || username.isEmpty) return [];

    try {
      final resp = await secureHttpClient
          .get(Uri.parse('https://api.jikan.moe/v4/users/$username/animelist'))
          .timeout(const Duration(seconds: 12));

      if (resp.statusCode != 200) return [];
      final decoded = jsonDecode(resp.body);
      if (decoded is! Map) return [];
      final rawData = decoded['data'];
      final data = rawData is List ? rawData : [];

      return data.take(limit).map((e) {
        if (e is! Map) return null;
        final entry = Map<String, dynamic>.from(e);
        final anime = entry['anime'] is Map
            ? Map<String, dynamic>.from(entry['anime'] as Map)
            : <String, dynamic>{};
        final images = anime['images'] is Map
            ? Map<String, dynamic>.from(anime['images'] as Map)
            : <String, dynamic>{};
        final jpg = images['jpg'] is Map
            ? Map<String, dynamic>.from(images['jpg'] as Map)
            : <String, dynamic>{};

        // Map Jikan status int to MAL string
        String statusStr = 'Unknown';
        final statusCode = (entry['watching_status'] as num?)?.toInt() ?? 0;
        switch (statusCode) {
          case 1:
            statusStr = 'watching';
            break;
          case 2:
            statusStr = 'completed';
            break;
          case 3:
            statusStr = 'on_hold';
            break;
          case 4:
            statusStr = 'dropped';
            break;
          case 6:
            statusStr = 'plan_to_watch';
            break;
        }

        return MalAnimeEntry(
          malId: (anime['mal_id'] as num?)?.toInt() ?? 0,
          title: anime['title']?.toString() ?? 'Unknown Anime',
          coverUrl: jpg['large_image_url']?.toString() ??
              jpg['image_url']?.toString() ??
              '',
          status: statusStr,
          episodesWatched: (entry['episodes_watched'] as num?)?.toInt() ?? 0,
          score: (entry['score'] as num?)?.toInt() ?? 0,
        );
      }).whereType<MalAnimeEntry>().toList();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', 'MAL list fetch failed: $e');
      return [];
    }
  }
}

class MalAnimeEntry {
  final int malId;
  final String title;
  final String coverUrl;
  final String status;
  final int episodesWatched;
  final int score;

  MalAnimeEntry({
    required this.malId,
    required this.title,
    required this.coverUrl,
    required this.status,
    required this.episodesWatched,
    required this.score,
  });
}
