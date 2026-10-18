import 'dart:convert';

import 'package:anime_waifu/models/anime_models.dart';
import 'package:anime_waifu/services/anime_providers/anime_provider.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:http/http.dart' as http;

/// Adapter for the public HaniAPI proxy. The upstream is unofficial and can
/// become unavailable; every request therefore degrades to an empty result.
class HanimeProvider implements AnimeProvider {
  HanimeProvider({http.Client? client}) : _client = client ?? secureHttpClient;

  static const String _baseUrl = 'https://hani.nyt92.eu.org';
  final http.Client _client;

  @override
  String get name => 'Hanime';

  @override
  Future<List<AnimeItem>> searchAnime(String title, {int limit = 24}) async {
    final query = title.trim();
    if (query.isEmpty) return getTrending(limit: limit);
    final payload = await _request('/search', {'q': query, 'p': '0'});
    return _items(payload).take(limit).toList();
  }

  @override
  Future<List<AnimeItem>> getTrending({int limit = 24}) async {
    final payload = await _request('/getLanding/trending', {
      'time': 'week',
      'p': '0',
    });
    return _items(payload).take(limit).toList();
  }

  @override
  Future<List<AnimeItem>> getPopular({int limit = 24}) async {
    final payload = await _request('/getLanding/recent', {'p': '0'});
    return _items(payload).take(limit).toList();
  }

  List<AnimeItem> _items(dynamic payload) {
    final rows = payload is List
        ? payload
        : payload is Map
        ? payload['data'] ??
              payload['results'] ??
              payload['videos'] ??
              payload['hentai'] ??
              []
        : [];
    if (rows is! List) return [];
    return rows
        .whereType<Map<dynamic, dynamic>>()
        .map((raw) {
          final row = Map<String, dynamic>.from(raw);
          final id = (row['id'] ?? row['slug'] ?? row['video_id'] ?? '')
              .toString();
          return AnimeItem(
            id: 'hanime:$id',
            title:
                (row['name'] ??
                        row['title'] ??
                        row['title_english'] ??
                        'Untitled')
                    .toString(),
            description: (row['description'] ?? '').toString(),
            coverUrl:
                (row['cover_url'] ??
                        row['poster_url'] ??
                        row['thumbnail_url'] ??
                        row['image_url'] ??
                        '')
                    .toString(),
            status: 'Adult',
            totalEpisodes: 1,
            genres: (row['tags'] is List ? row['tags'] as List : const [])
                .map((v) => v.toString())
                .toList(),
          );
        })
        .where((item) => item.id != 'hanime:' && item.title != 'Untitled')
        .toList();
  }

  @override
  Future<List<AnimeEpisode>> getEpisodes(String animeId) async {
    final id = _id(animeId);
    if (id.isEmpty) return [];
    final info = await _request('/getInfo/${Uri.encodeComponent(id)}');
    final raw = info is Map ? info['videos'] ?? info['episodes'] : null;
    if (raw is List && raw.isNotEmpty) {
      return raw.whereType<Map<dynamic, dynamic>>().map((value) {
        final row = Map<String, dynamic>.from(value);
        final videoId = (row['id'] ?? row['video_id'] ?? id).toString();
        return AnimeEpisode(
          id: 'hanime:$videoId',
          number: 1,
          title: (row['name'] ?? row['title'] ?? 'Watch').toString(),
        );
      }).toList();
    }
    return [AnimeEpisode(id: 'hanime:$id', number: 1, title: 'Watch')];
  }

  @override
  Future<List<AnimeVideoSource>> getVideoSources(String episodeId) async {
    final id = _id(episodeId);
    if (id.isEmpty) return [];
    final payload = await _request('/getVideo/${Uri.encodeComponent(id)}');
    final raw = payload is Map
        ? payload['streams'] ??
              payload['sources'] ??
              payload['videos_manifest'] ??
              payload['data']
        : payload;
    if (raw is! List) return [];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map((value) {
          final row = Map<String, dynamic>.from(value);
          final url = (row['url'] ?? row['src'] ?? row['stream_url'] ?? '')
              .toString();
          return AnimeVideoSource(
            url: url,
            quality:
                (row['label'] ?? row['quality'] ?? row['resolution'] ?? 'Auto')
                    .toString(),
            isM3U8:
                row['type']?.toString().toLowerCase() == 'hls' ||
                url.contains('.m3u8'),
            headers: payload is Map && payload['headers'] is Map
                ? (payload['headers'] as Map).map(
                    (key, value) => MapEntry(key.toString(), value.toString()),
                  )
                : null,
          );
        })
        .where((source) => source.url.startsWith('https://'))
        .toList();
  }

  Future<dynamic> _request(
    String route, [
    Map<String, String> query = const <String, String>{},
  ]) async {
    try {
      final uri = Uri.parse('$_baseUrl$route').replace(queryParameters: query);
      final response = await _client
          .get(
            uri,
            headers: const {
              'Accept': 'application/json',
              'User-Agent':
                  'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36',
            },
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;
      return jsonDecode(response.body);
    } catch (_) {
      return null;
    }
  }

  String _id(String value) =>
      value.startsWith('hanime:') ? value.substring(7) : value;
}
