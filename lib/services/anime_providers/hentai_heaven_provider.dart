import 'dart:convert';

import 'package:anime_waifu/models/anime_models.dart';
import 'package:anime_waifu/services/anime_providers/anime_provider.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:http/http.dart' as http;

/// Adapter for the public HentaiHaven catalog/episode API.
/// Stream URLs are short lived and must be resolved when playback starts.
class HentaiHeavenProvider implements AnimeProvider {
  HentaiHeavenProvider({http.Client? client})
    : _client = client ?? secureHttpClient;

  static const String _baseUrl = 'https://haven.reyamika.eu.cc/api';
  static const Map<String, String> _headers = {
    'Accept': 'application/json',
    'User-Agent': 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36',
  };

  final http.Client _client;

  @override
  String get name => 'Hentai Heaven';

  @override
  Future<List<AnimeItem>> searchAnime(String title, {int limit = 24}) async {
    final q = title.trim();
    if (q.isEmpty) return getPopular(limit: limit);
    return _catalog('/search', {'q': q, 'page': '1', 'pages': '1'}, limit);
  }

  @override
  Future<List<AnimeItem>> getTrending({int limit = 24}) =>
      _catalog('/featured', {'limit': '$limit'}, limit);

  @override
  Future<List<AnimeItem>> getPopular({int limit = 24}) =>
      _catalog('/popular', {'offset': '0', 'limit': '$limit'}, limit);

  Future<List<AnimeItem>> _catalog(
    String route,
    Map<String, String> query,
    int limit,
  ) async {
    try {
      final uri = Uri.parse('$_baseUrl$route').replace(queryParameters: query);
      final response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return [];
      final decoded = jsonDecode(response.body);
      final rows = decoded is List
          ? decoded
          : decoded is Map
          ? decoded['results'] ?? decoded['data'] ?? decoded['anime'] ?? []
          : [];
      if (rows is! List) return [];
      return rows
          .whereType<Map<dynamic, dynamic>>()
          .map(_toAnime)
          .where((item) => item.id.isNotEmpty && item.title.isNotEmpty)
          .take(limit)
          .toList();
    } catch (e) {
      return [];
    }
  }

  AnimeItem _toAnime(Map<dynamic, dynamic> raw) {
    final row = Map<String, dynamic>.from(raw);
    final id = (row['slug'] ?? row['id'] ?? row['animeId'] ?? '').toString();
    return AnimeItem(
      id: 'hh:$id',
      title: (row['title'] ?? row['name'] ?? 'Untitled').toString(),
      description: (row['description'] ?? '').toString(),
      coverUrl: (row['posterUrl'] ?? row['poster'] ?? row['cover'] ?? '')
          .toString(),
      status: 'Adult',
      totalEpisodes: (row['totalEpisodes'] as num?)?.toInt() ?? 0,
      genres: (row['genres'] as List? ?? const [])
          .map((v) => v.toString())
          .toList(),
    );
  }

  @override
  Future<List<AnimeEpisode>> getEpisodes(String animeId) async {
    final slug = _slug(animeId);
    if (slug.isEmpty) return [];
    try {
      final response = await _get(
        '/anime/${Uri.encodeComponent(slug)}/episodes',
      );
      if (response == null) return [];
      final raw =
          response['episodes'] ?? response['data'] ?? response['results'];
      if (raw is! List) return [];
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map((value) {
            final row = Map<String, dynamic>.from(value);
            final number =
                int.tryParse(
                  '${row['number'] ?? row['episode'] ?? row['id']}',
                ) ??
                0;
            return AnimeEpisode(
              id: 'hh:$slug:$number',
              number: number,
              title: (row['title'] ?? row['name'] ?? 'Episode $number')
                  .toString(),
            );
          })
          .where((episode) => episode.number > 0)
          .toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<AnimeVideoSource>> getVideoSources(String episodeId) async {
    final parts = episodeId.replaceFirst('hh:', '').split(':');
    if (parts.length != 2) return [];
    final slug = parts.first;
    final episode = int.tryParse(parts.last);
    if (slug.isEmpty || episode == null || episode < 1) return [];
    final response = await _get(
      '/anime/${Uri.encodeComponent(slug)}/episodes/$episode/stream',
    );
    if (response == null) return [];
    final raw = response['streams'] ?? response['sources'] ?? response['data'];
    if (raw is! List) return [];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map((value) {
          final row = Map<String, dynamic>.from(value);
          final url = (row['url'] ?? row['src'] ?? '').toString();
          final headersRaw = row['headers'] ?? response['headers'];
          final headers = headersRaw is Map
              ? headersRaw.map(
                  (key, value) => MapEntry(key.toString(), value.toString()),
                )
              : null;
          return AnimeVideoSource(
            url: url,
            quality: (row['label'] ?? row['quality'] ?? 'Auto').toString(),
            isM3U8:
                (row['type']?.toString().toLowerCase() == 'hls') ||
                url.contains('.m3u8'),
            headers: headers,
          );
        })
        .where((source) => source.url.startsWith('https://'))
        .toList();
  }

  Future<Map<String, dynamic>?> _get(String route) async {
    try {
      final response = await _client
          .get(Uri.parse('$_baseUrl$route'), headers: _headers)
          .timeout(const Duration(seconds: 18));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (e) {
      return null;
    }
  }

  String _slug(String id) =>
      id.startsWith('hh:') ? id.substring(3).split(':').first : id;
}
