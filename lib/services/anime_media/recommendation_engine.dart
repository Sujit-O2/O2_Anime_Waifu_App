import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// FEAT-MEDIA-003 — Companion Recommendation Matchmaker engine.
///
/// Pure ranking logic (genre/tag similarity, scoring, Zero Two commentary)
/// is separated from the AniList GraphQL fetching so it can be unit-tested
/// offline. [RecommendationEngine] does the network work; the top-level
/// functions below it are pure and deterministic.
class AnimeProfile {
  const AnimeProfile({
    required this.id,
    required this.title,
    this.genres = const [],
    this.tags = const [],
    this.averageScore,
    this.popularity,
    this.coverUrl = '',
    this.description = '',
  });

  final int id;
  final String title;
  final List<String> genres;
  final List<String> tags;
  final int? averageScore;
  final int? popularity;
  final String coverUrl;
  final String description;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'genres': genres,
    'tags': tags,
    'averageScore': averageScore,
    'popularity': popularity,
    'coverUrl': coverUrl,
    'description': description,
  };

  factory AnimeProfile.fromJson(Map<String, dynamic> json) => AnimeProfile(
    id: (json['id'] as num?)?.toInt() ?? 0,
    title: json['title']?.toString() ?? 'Unknown',
    genres: (json['genres'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    tags: (json['tags'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    averageScore: (json['averageScore'] as num?)?.toInt(),
    popularity: (json['popularity'] as num?)?.toInt(),
    coverUrl: json['coverUrl']?.toString() ?? '',
    description: json['description']?.toString() ?? '',
  );
}

class RecommendationCandidate {
  const RecommendationCandidate({
    required this.profile,
    this.sourceFavoriteIds = const {},
  });

  final AnimeProfile profile;
  final Set<int> sourceFavoriteIds;

  int get sourceCount => sourceFavoriteIds.length;

  RecommendationCandidate withSource(int favoriteId) => RecommendationCandidate(
    profile: profile,
    sourceFavoriteIds: {...sourceFavoriteIds, favoriteId},
  );
}

class RankedRecommendation {
  const RankedRecommendation({
    required this.candidate,
    required this.score,
    required this.sharedGenres,
    required this.sharedTags,
    required this.commentary,
  });

  final RecommendationCandidate candidate;
  final double score;
  final List<String> sharedGenres;
  final List<String> sharedTags;

  /// Companion commentary, e.g. why Zero Two thinks the user will like it.
  final String commentary;
}

Set<String> _normalize(Iterable<String> values) => values
    .map((v) => v.trim().toLowerCase())
    .where((v) => v.isNotEmpty)
    .toSet();

/// Jaccard similarity in [0, 1] over normalized token sets.
/// Returns 0 when either side is empty (never NaN).
double jaccardSimilarity(Iterable<String> a, Iterable<String> b) {
  final setA = _normalize(a);
  final setB = _normalize(b);
  if (setA.isEmpty || setB.isEmpty) return 0;
  final intersection = setA.intersection(setB).length;
  final union = setA.union(setB).length;
  if (union == 0) return 0;
  return intersection / union;
}

/// Aggregate genre/tag profile across all favorite anime.
({Set<String> genres, Set<String> tags}) favoriteProfile(
  List<AnimeProfile> favorites,
) {
  final genres = <String>{};
  final tags = <String>{};
  for (final fav in favorites) {
    genres.addAll(_normalize(fav.genres));
    tags.addAll(_normalize(fav.tags));
  }
  return (genres: genres, tags: tags);
}

/// Pure scoring: how strongly a candidate appeals given the favorites.
///
/// Weights: recommendation-source agreement dominates, then genre overlap,
/// then tag overlap, then community score / popularity as tie-breakers.
/// Scores are in [0, 1] and deterministic for a given input.
double scoreCandidate({
  required RecommendationCandidate candidate,
  required List<AnimeProfile> favorites,
  double maxSourceCount = 1,
  int maxPopularity = 1,
}) {
  if (favorites.isEmpty) return 0;
  final profile = favoriteProfile(favorites);
  final genreScore = jaccardSimilarity(candidate.profile.genres, profile.genres);
  final tagScore = jaccardSimilarity(candidate.profile.tags, profile.tags);
  final sourceScore =
      maxSourceCount <= 0 ? 0.0 : candidate.sourceCount / maxSourceCount;
  final ratingScore = ((candidate.profile.averageScore ?? 0) / 100).clamp(0.0, 1.0);
  final popularityScore = maxPopularity <= 0
      ? 0.0
      : ((candidate.profile.popularity ?? 0) / maxPopularity).clamp(0.0, 1.0);
  return (0.45 * sourceScore +
          0.30 * genreScore +
          0.10 * tagScore +
          0.10 * ratingScore +
          0.05 * popularityScore)
      .clamp(0.0, 1.0);
}

/// Builds the "why Zero Two likes it" companion commentary from shared
/// genres/tags. Pure template logic — no I/O.
String buildZeroTwoCommentary({
  required String title,
  required List<String> sharedGenres,
  required List<String> sharedTags,
  required int sourceCount,
}) {
  final genres = sharedGenres.where((g) => g.trim().isNotEmpty).take(3).toList();
  final tags = sharedTags.where((t) => t.trim().isNotEmpty).take(2).toList();
  final buffer = StringBuffer('Zero Two: "');
  if (genres.isNotEmpty) {
    buffer.write(
      'This one hits the same ${genres.join(' + ')} nerve as your favorites. ',
    );
  } else if (tags.isNotEmpty) {
    buffer.write('It leans into the ${tags.join(' + ')} side you keep coming back to. ');
  } else {
    buffer.write('It is a little outside your usual genres, which is exactly why I picked it. ');
  }
  if (sourceCount > 1) {
    buffer.write('It kept showing up next to $sourceCount of your favorites — that is a sign. ');
  }
  if (tags.isNotEmpty && genres.isNotEmpty) {
    buffer.write('Plus the ${tags.join(' / ')} tag energy. ');
  }
  buffer.write('$title — watch it with me?"');
  return buffer.toString();
}

/// Ranks candidates, drops anything the user already picked as a favorite,
/// and attaches Zero Two commentary. Pure.
List<RankedRecommendation> rankRecommendations({
  required List<RecommendationCandidate> candidates,
  required List<AnimeProfile> favorites,
  int limit = 20,
}) {
  final favoriteIds = favorites.map((f) => f.id).toSet();
  final profile = favoriteProfile(favorites);
  final maxSourceCount = candidates.fold<int>(
    1,
    (max, c) => math.max(max, c.sourceCount),
  );
  final maxPopularity = candidates.fold<int>(
    1,
    (max, c) => math.max(max, c.profile.popularity ?? 0),
  );

  final ranked = candidates
      .where((c) => !favoriteIds.contains(c.profile.id))
      .map((candidate) {
    final sharedGenres = _normalize(candidate.profile.genres)
        .intersection(profile.genres)
        .toList()
      ..sort();
    final sharedTags = _normalize(candidate.profile.tags)
        .intersection(profile.tags)
        .toList()
      ..sort();
    return RankedRecommendation(
      candidate: candidate,
      score: scoreCandidate(
        candidate: candidate,
        favorites: favorites,
        maxSourceCount: maxSourceCount.toDouble(),
        maxPopularity: maxPopularity,
      ),
      sharedGenres: sharedGenres,
      sharedTags: sharedTags,
      commentary: buildZeroTwoCommentary(
        title: candidate.profile.title,
        sharedGenres: sharedGenres,
        sharedTags: sharedTags,
        sourceCount: candidate.sourceCount,
      ),
    );
  }).toList();

  ranked.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    return (b.candidate.profile.popularity ?? 0)
        .compareTo(a.candidate.profile.popularity ?? 0);
  });
  return ranked.take(limit).toList();
}

/// AniList-backed fetcher. Mirrors the GraphQL pattern in
/// `AniListProvider` / `OpEdPlayerPage` (secureHttpClient, same endpoint).
class RecommendationEngine {
  RecommendationEngine({http.Client? client})
      : _client = client ?? secureHttpClient;

  final http.Client _client;

  static const String _base = 'https://graphql.anilist.co';
  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  static const String _mediaFields = '''
    id
    title { romaji english native }
    description(asHtml: false)
    coverImage { large extraLarge }
    genres
    tags { name }
    averageScore
    popularity
  ''';

  Future<Map<String, dynamic>> _post(
    String query,
    Map<String, dynamic> variables,
  ) async {
    final resp = await _client
        .post(
          Uri.parse(_base),
          headers: _headers,
          body: jsonEncode({'query': query, 'variables': variables}),
        )
        .timeout(const Duration(seconds: 12));
    if (resp.statusCode != 200) {
      throw Exception('AniList HTTP ${resp.statusCode}');
    }
    if (resp.body.trimLeft().startsWith('<')) {
      throw Exception('AniList returned HTML (possible intercept)');
    }
    final decoded = jsonDecode(resp.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Unexpected AniList response');
    }
    return decoded;
  }

  AnimeProfile _profileFromMedia(Map<String, dynamic> value) {
    final title = value['title'] as Map<String, dynamic>? ?? {};
    final cover = value['coverImage'] as Map<String, dynamic>? ?? {};
    final tags = (value['tags'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map((t) => t['name']?.toString() ?? '')
            .where((t) => t.isNotEmpty)
            .toList() ??
        const <String>[];
    return AnimeProfile(
      id: (value['id'] as num?)?.toInt() ?? 0,
      title: title['english']?.toString() ??
          title['romaji']?.toString() ??
          'Unknown',
      genres: (value['genres'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      tags: tags,
      averageScore: (value['averageScore'] as num?)?.toInt(),
      popularity: (value['popularity'] as num?)?.toInt(),
      coverUrl: cover['extraLarge']?.toString() ??
          cover['large']?.toString() ??
          '',
      description: (value['description']?.toString() ?? '')
          .replaceAll(RegExp(r'<[^>]*>'), ''),
    );
  }

  /// Searches AniList for favorite-anime candidates (same shape as the
  /// search in `OpEdPlayerPage`).
  Future<List<AnimeProfile>> searchAnime(String query, {int limit = 10}) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    const gqlQuery = '''
      query(\$search: String, \$perPage: Int) {
        Page(perPage: \$perPage) {
          media(search: \$search, type: ANIME, sort: SEARCH_MATCH) {
            $_mediaFields
          }
        }
      }
    ''';
    try {
      final decoded = await _post(gqlQuery, {'search': q, 'perPage': limit});
      final media = (decoded['data']?['Page'] as Map<String, dynamic>?)?['media']
              as List? ??
          [];
      return media
          .whereType<Map<String, dynamic>>()
          .map(_profileFromMedia)
          .toList();
    } catch (e, st) {
      AppLogger.debug('RecommendationEngine', 'search failed: $e', e, st);
      rethrow;
    }
  }

  /// Fetches AniList recommendations for a single favorite anime id.
  Future<List<RecommendationCandidate>> fetchRecommendationsFor(int animeId) async {
    const gqlQuery = '''
      query(\$id: Int) {
        Media(id: \$id, type: ANIME) {
          recommendations(perPage: 25) {
            media { $_mediaFields }
          }
        }
      }
    ''';
    final decoded = await _post(gqlQuery, {'id': animeId});
    final recs = (decoded['data']?['Media'] as Map<String, dynamic>?)?['recommendations']
            as List? ??
        [];
    return recs
        .whereType<Map<String, dynamic>>()
        .map((r) => r['media'] as Map<String, dynamic>? ?? {})
        .where((m) => m.isNotEmpty)
        .map((m) => RecommendationCandidate(profile: _profileFromMedia(m)))
        .toList();
  }

  /// Aggregates recommendations across all favorites, counting how many
  /// favorites recommended each candidate, then ranks them.
  Future<List<RankedRecommendation>> recommendFor(
    List<AnimeProfile> favorites, {
    int limit = 20,
  }) async {
    if (favorites.isEmpty) return const [];
    final byId = <int, RecommendationCandidate>{};
    for (final fav in favorites) {
      try {
        final recs = await fetchRecommendationsFor(fav.id);
        for (final rec in recs) {
          final id = rec.profile.id;
          if (id == 0) continue;
          final existing = byId[id];
          byId[id] = existing == null
              ? rec.withSource(fav.id)
              : existing.withSource(fav.id);
        }
      } catch (e, st) {
        AppLogger.debug(
          'RecommendationEngine',
          'recommendations failed for ${fav.id}: $e',
          e,
          st,
        );
      }
    }
    return rankRecommendations(
      candidates: byId.values.toList(),
      favorites: favorites,
      limit: limit,
    );
  }
}
