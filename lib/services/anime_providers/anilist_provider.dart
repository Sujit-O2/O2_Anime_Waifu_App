import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';

import 'package:http/http.dart' as http;

import 'package:anime_waifu/models/anime_models.dart';
import 'package:anime_waifu/services/anime_providers/anime_provider.dart';
import 'package:anime_waifu/services/anime_providers/hianime_provider.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

class AniListProvider implements AnimeProvider {
  static const String _base = 'https://graphql.anilist.co';
  static final HiAnimeProvider _hianime = HiAnimeProvider();

  /// AB89: cap search strings — AniList POST bodies don't hit 414s, but
  /// unbounded titles waste bandwidth and break the variables JSON shape.
  static const int _kMaxQueryLength = 100;

  /// AB94: search cancellation token — fast typing fires overlapping
  /// searches; stale runs return [] instead of racing the UI.
  int _searchToken = 0;

  /// AB94: invalidate any in-flight [searchAnime].
  void cancelSearch() => _searchToken++;

  /// AB88-analogue: AniList allows ~90 req/min — keep a 300 ms floor between
  /// calls so bursts from trending+popular+search don't 429.
  DateTime? _lastCallAt;
  static const Duration _kMinGap = Duration(milliseconds: 300);

  Future<void> _rateLimit() async {
    final last = _lastCallAt;
    if (last != null) {
      final waitMs =
          _kMinGap.inMilliseconds -
          DateTime.now().difference(last).inMilliseconds;
      if (waitMs > 0) {
        await Future<void>.delayed(Duration(milliseconds: waitMs));
      }
    }
    _lastCallAt = DateTime.now();
  }

  Map<String, String> get _headers => const {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  @override
  String get name => 'AniList';

  Future<List<AnimeItem>> _gql(
    String query,
    Map<String, dynamic> variables,
  ) async {
    await _rateLimit();
    try {
      final resp = await secureHttpClient
          .post(
            Uri.parse(_base),
            headers: _headers,
            body: jsonEncode({'query': query, 'variables': variables}),
          )
          .timeout(const Duration(seconds: 12));
      // AB97: log exact status codes — 429 vs 5xx need different handling.
      if (resp.statusCode != 200) {
        AppLogger.warn('AniList', '_gql HTTP ${resp.statusCode}');
        return [];
      }

      // AB81: HTML intercept pages inside 200 OK must not crash parsing.
      final trimmed = resp.body.trimLeft();
      if (trimmed.startsWith('<')) {
        AppLogger.warn(
          'AniList',
          '_gql 200 OK with HTML body — probable intercept, ignoring',
        );
        return [];
      }
      dynamic decoded;
      try {
        decoded = jsonDecode(resp.body);
      } catch (e, st) {
        AppLogger.error('AniList', '_gql jsonDecode failed', e, st);
        return [];
      }
      if (decoded is! Map<String, dynamic>) return [];
      final page = decoded['data']?['Page'] as Map<String, dynamic>? ?? {};
      final media = page['media'] as List? ?? [];
      // AB95: whereType is lazy — single terminal toList().
      return media.whereType<Map<String, dynamic>>().map(_fromAniList).toList();
    } catch (e, st) {
      // AB85: production telemetry via AppLogger, not debug-only prints.
      AppLogger.error('AniList', '_gql failed', e, st);
      return [];
    }
  }

  static const String _mediaFields = '''
    id
    title { romaji english native }
    description(asHtml: false)
    coverImage { large extraLarge }
    episodes
    status
    averageScore
    genres
    format
  ''';

  @override
  Future<List<AnimeItem>> searchAnime(String title, {int limit = 24}) async {
    // AB94: claim a token; AB89: cap the query length.
    final token = ++_searchToken;
    final capped = title.trim().length > _kMaxQueryLength
        ? title.trim().substring(0, _kMaxQueryLength)
        : title.trim();
    const query =
        '''
      query(\$search: String, \$perPage: Int) {
        Page(perPage: \$perPage) {
          media(search: \$search, type: ANIME, sort: SEARCH_MATCH) {
            $_mediaFields
          }
        }
      }
    ''';
    final result = await _gql(query, {'search': capped, 'perPage': limit});
    if (token != _searchToken) {
      AppLogger.debug('AniList', 'dropping stale search result for "$capped"');
      return [];
    }
    return result;
  }

  @override
  Future<List<AnimeItem>> getTrending({int limit = 24}) async {
    const query =
        '''
      query(\$perPage: Int) {
        Page(perPage: \$perPage) {
          media(type: ANIME, sort: TRENDING_DESC) {
            $_mediaFields
          }
        }
      }
    ''';
    return _gql(query, {'perPage': limit});
  }

  @override
  Future<List<AnimeItem>> getPopular({int limit = 24}) async {
    const query =
        '''
      query(\$perPage: Int) {
        Page(perPage: \$perPage) {
          media(type: ANIME, sort: POPULARITY_DESC) {
            $_mediaFields
          }
        }
      }
    ''';
    return _gql(query, {'perPage': limit});
  }

  @override
  Future<List<AnimeEpisode>> getEpisodes(String animeId) async {
    try {
      final meta = await _fetchMediaMeta(animeId);
      if (meta == null) {
        return [];
      }

      final hianimeId = await _findHiAnimeId(meta.titles);
      if (hianimeId != null) {
        final episodes = await _hianime.getEpisodesByProviderId(hianimeId);
        if (episodes.isNotEmpty) {
          return episodes;
        }
      }

      return List.generate(
        meta.episodeCount,
        (index) => AnimeEpisode(
          id: '$animeId-ep-${index + 1}',
          number: index + 1,
          title: 'Episode ${index + 1}',
        ),
      );
    } catch (e, st) {
      AppLogger.error('AniList', 'getEpisodes failed', e, st);
      return [];
    }
  }

  @override
  Future<List<AnimeVideoSource>> getVideoSources(String episodeId) {
    return getVideoSourcesForType(episodeId, 'sub');
  }

  Future<List<AnimeVideoSource>> getVideoSourcesForType(
    String episodeId,
    String type,
  ) async {
    try {
      if (!episodeId.contains('-ep-')) {
        return await _hianime.getVideoSourcesForType(episodeId, type: type);
      }

      final parts = episodeId.split('-ep-');
      final animeId = parts[0];
      final episodeNumber = int.tryParse(parts[1]) ?? 1;
      final meta = await _fetchMediaMeta(animeId);
      if (meta == null) {
        return [];
      }

      final hianimeId = await _findHiAnimeId(meta.titles);
      if (hianimeId == null) {
        return [];
      }

      final episodes = await _hianime.getEpisodesByProviderId(hianimeId);
      if (episodes.isEmpty) {
        return [];
      }

      final targetEpisode = episodes.firstWhere(
        (episode) => episode.number == episodeNumber,
        orElse: () => episodes.first,
      );

      return await _hianime.getVideoSourcesForType(
        targetEpisode.id,
        type: type,
      );
    } catch (e, st) {
      AppLogger.error('AniList', 'getVideoSourcesForType failed', e, st);
      return [];
    }
  }

  AnimeItem _fromAniList(Map<String, dynamic> value) {
    final title = value['title'] as Map<String, dynamic>? ?? {};
    final coverImage = value['coverImage'] as Map<String, dynamic>? ?? {};
    final displayTitle =
        title['english'] as String? ?? title['romaji'] as String? ?? 'Unknown';
    final score = (value['averageScore'] as int? ?? 0) / 10.0;

    String status;
    switch (value['status']) {
      case 'RELEASING':
        status = 'Airing';
        break;
      case 'FINISHED':
        status = 'Finished';
        break;
      case 'NOT_YET_RELEASED':
        status = 'Upcoming';
        break;
      default:
        status = value['status']?.toString() ?? 'Unknown';
    }

    return AnimeItem(
      id: '${value['id']}',
      title: displayTitle,
      description: (value['description'] as String? ?? '').replaceAll(
        RegExp(r'<[^>]*>'),
        '',
      ),
      coverUrl:
          coverImage['extraLarge'] as String? ??
          coverImage['large'] as String? ??
          '',
      status: status,
      totalEpisodes: value['episodes'] as int? ?? 0,
      score: score,
      genres: (value['genres'] as List?)?.cast<String>() ?? const [],
    );
  }

  Future<_AniListMediaMeta?> _fetchMediaMeta(String animeId) async {
    const query = '''
      query(\$id: Int) {
        Media(id: \$id, type: ANIME) {
          episodes
          title { english romaji native }
        }
      }
    ''';

    await _rateLimit();
    http.Response resp;
    try {
      resp = await secureHttpClient
          .post(
            Uri.parse(_base),
            headers: _headers,
            body: jsonEncode({
              'query': query,
              'variables': {'id': int.tryParse(animeId) ?? 0},
            }),
          )
          .timeout(const Duration(seconds: 10));
    } catch (e, st) {
      AppLogger.error('AniList', '_fetchMediaMeta request failed', e, st);
      return null;
    }
    if (resp.statusCode != 200) {
      // AB97: exact code for rate-limit debugging.
      AppLogger.warn('AniList', '_fetchMediaMeta HTTP ${resp.statusCode}');
      return null;
    }

    // AB81: defensive decode — never trust a 200 body blindly.
    dynamic decoded;
    try {
      decoded = jsonDecode(resp.body);
    } catch (e, st) {
      AppLogger.error('AniList', '_fetchMediaMeta jsonDecode failed', e, st);
      return null;
    }
    if (decoded is! Map<String, dynamic>) return null;
    final media = decoded['data']?['Media'] as Map<String, dynamic>?;
    if (media == null) {
      return null;
    }

    final title = media['title'] as Map<String, dynamic>? ?? {};
    final titles = <String>[
      title['english']?.toString() ?? '',
      title['romaji']?.toString() ?? '',
      title['native']?.toString() ?? '',
    ].where((entry) => entry.trim().isNotEmpty).toSet().toList();

    return _AniListMediaMeta(
      titles: titles,
      episodeCount: media['episodes'] as int? ?? 0,
    );
  }

  Future<String?> _findHiAnimeId(List<String> titles) async {
    for (final title in titles) {
      final id = await _hianime.searchHiAnimeId(title);
      if (id != null && id.isNotEmpty) {
        return id;
      }
    }
    return null;
  }
}

class _AniListMediaMeta {
  const _AniListMediaMeta({required this.titles, required this.episodeCount});

  final List<String> titles;
  final int episodeCount;
}
