import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;
import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

/// ComicK's public catalog API. See https://api.comick.dev/docs/.
class ComickProvider implements MangaProvider {
  static const String _base = 'https://api.comick.dev';

  ComickProvider({http.Client? client}) : _client = client ?? secureHttpClient;

  final http.Client _client;

  @override
  String get name => 'ComicK';

  @override
  Future<List<MangaItem>> searchManga(
    String title, {
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) async {
    try {
      final uri = _searchUri({
        'q': title,
        'limit': '$limit',
        'page': '${(offset ~/ limit) + 1}',
        if (category != null) 'country': _countryFor(category),
        if (category == MangaCategory.adult ||
            category == MangaCategory.adultManhwa)
          'genres': '47',
      });
      final resp = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return [];
      return _parseCatalogItems(jsonDecode(resp.body), operation: 'search');
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[ComicK] searchManga failed: $e');
      return [];
    }
  }

  @override
  Future<List<MangaItem>> getTrending({
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) async {
    try {
      final page = (offset ~/ limit) + 1;
      final uri = _searchUri({
        'sort': 'follow',
        'limit': '$limit',
        'page': '$page',
        if (category != null) 'country': _countryFor(category),
        if (category == MangaCategory.adult ||
            category == MangaCategory.adultManhwa)
          'genres': '47',
      });
      final resp = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return [];
      return _parseCatalogItems(jsonDecode(resp.body), operation: 'trending');
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[ComicK] getTrending failed: $e');
      return [];
    }
  }

  @override
  Future<List<MangaItem>> getByTag(
    String tagId, {
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) async {
    try {
      final page = (offset ~/ limit) + 1;
      final uri = _searchUri({
        'genres': tagId,
        'sort': 'follow',
        'limit': '$limit',
        'page': '$page',
        if (category != null) 'country': _countryFor(category),
      });
      final resp = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return [];
      return _parseCatalogItems(jsonDecode(resp.body), operation: 'genre');
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[ComicK] getByTag failed: $e');
      return [];
    }
  }

  Uri _searchUri(Map<String, String> query) =>
      Uri.parse('$_base/v1.0/search').replace(queryParameters: query);

  String _countryFor(MangaCategory category) =>
      category == MangaCategory.manhwa || category == MangaCategory.adultManhwa
      ? 'kr'
      : 'jp';

  @override
  Future<List<ChapterItem>> getChapters(
    String mangaId, {
    String lang = 'en',
    int limit = 100,
    int offset = 0,
  }) async {
    try {
      // mangaId for ComicK is the hid (slug)
      final uri = Uri.parse('$_base/comic/$mangaId/chapters').replace(
        queryParameters: {
          'lang': lang,
          'limit': limit.toString(),
          'page': (offset ~/ limit + 1).toString(),
        },
      );
      final resp = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return [];
      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final chapters = json['chapters'] as List<dynamic>? ?? [];
      final result = <ChapterItem>[];
      for (final entry in chapters) {
        if (entry is! Map) continue;
        final chapter = Map<String, dynamic>.from(entry);
        final id = (chapter['hid'] ?? chapter['id'])?.toString() ?? '';
        if (id.isEmpty) continue;
        result.add(
          ChapterItem(
            id: id,
            chapter: chapter['chap']?.toString(),
            volume: chapter['vol']?.toString(),
            title: chapter['title']?.toString(),
            publishedAt: chapter['created_at']?.toString(),
            pageCount: 0,
          ),
        );
      }
      return result;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[ComicK] getChapters failed: $e');
      return [];
    }
  }

  @override
  Future<ChapterPages?> getChapterPages(
    String chapterId, {
    bool dataSaver = false,
  }) async {
    try {
      final uri = Uri.parse('$_base/chapter/$chapterId');
      final resp = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return null;
      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final rawChapter = json['chapter'];
      if (rawChapter is! Map) return null;
      final chapter = Map<String, dynamic>.from(rawChapter);
      final rawImages = chapter['images'];
      if (rawImages is! List) return null;
      final pageUrls = <String>[];
      for (final image in rawImages) {
        if (image is! Map) continue;
        final url = image['url'];
        if (url is! String) continue;
        final parsed = Uri.tryParse(url);
        if (parsed != null &&
            (parsed.scheme == 'https' || parsed.scheme == 'http') &&
            parsed.host.isNotEmpty) {
          pageUrls.add(url);
        }
      }
      return ChapterPages(chapterId: chapterId, pageUrls: pageUrls);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[ComicK] getChapterPages failed: $e');
      return null;
    }
  }

  @override
  Future<List<TagItem>> getTags() async {
    // ComicK genre list (hardcoded for speed — no network roundtrip)
    return [
      const TagItem(id: '1', name: 'Action', group: 'genre'),
      const TagItem(id: '2', name: 'Adventure', group: 'genre'),
      const TagItem(id: '3', name: 'Comedy', group: 'genre'),
      const TagItem(id: '6', name: 'Drama', group: 'genre'),
      const TagItem(id: '7', name: 'Fantasy', group: 'genre'),
      const TagItem(id: '8', name: 'Harem', group: 'genre'),
      const TagItem(id: '9', name: 'Historical', group: 'genre'),
      const TagItem(id: '10', name: 'Horror', group: 'genre'),
      const TagItem(id: '14', name: 'Mystery', group: 'genre'),
      const TagItem(id: '17', name: 'Romance', group: 'genre'),
      const TagItem(id: '22', name: 'School', group: 'genre'),
      const TagItem(id: '30', name: 'Sci-Fi', group: 'genre'),
      const TagItem(id: '34', name: 'Slice of Life', group: 'genre'),
      const TagItem(id: '37', name: 'Sports', group: 'genre'),
      const TagItem(id: '38', name: 'Supernatural', group: 'genre'),
      const TagItem(id: '46', name: 'Ecchi', group: 'genre'),
      const TagItem(id: '47', name: 'Adult', group: 'genre'),
    ];
  }

  Map<String, String> get _headers => {
    'User-Agent': 'AnimeWaifuApp/3.0',
    'Accept': 'application/json',
  };

  List<MangaItem> _parseCatalogItems(
    Object? payload, {
    required String operation,
  }) {
    if (payload is! List) {
      if (kDebugMode) {
        AppLogger.debug('Auto', '[ComicK] $operation response was not a list');
      }
      return [];
    }
    final items = <MangaItem>[];
    for (final entry in payload) {
      if (entry is! Map) continue;
      try {
        final item = _fromComick(Map<String, dynamic>.from(entry));
        if (item.id.trim().isNotEmpty && item.title.trim().isNotEmpty) {
          items.add(item);
        }
      } catch (e) {
        if (kDebugMode) {
          AppLogger.debug(
            'Auto',
            '[ComicK] skipped malformed $operation entry: $e',
          );
        }
      }
    }
    return items;
  }

  MangaItem _fromComick(Map<String, dynamic> e) {
    final slug = [e['slug'], e['hid'], e['id']]
        .where((value) => value != null)
        .map((value) => value.toString().trim())
        .firstWhere((value) => value.isNotEmpty, orElse: () => '');
    var title = e['title']?.toString().trim() ?? '';
    if (title.isEmpty && e['md_titles'] is List) {
      for (final candidate in e['md_titles'] as List) {
        if (candidate is Map && candidate['title'] != null) {
          title = candidate['title'].toString().trim();
          if (title.isNotEmpty) break;
        }
      }
    }
    // Build cover URL safely
    String? cover = e['cover_url']?.toString();
    if (cover == null) {
      final covers = e['md_covers'] as List?;
      if (covers != null && covers.isNotEmpty) {
        final b2key = (covers.first as Map?)?['b2key'] as String?;
        if (b2key != null) cover = 'https://meo.comick.pictures/$b2key';
      }
    }
    final parsedCover = cover == null ? null : Uri.tryParse(cover);
    if (parsedCover == null ||
        (parsedCover.scheme != 'http' && parsedCover.scheme != 'https') ||
        parsedCover.host.isEmpty) {
      cover = null;
    }
    final rawYear = e['year'];
    final year = rawYear is num ? rawYear.toInt() : int.tryParse('$rawYear');
    final rawStatus = e['status'];
    final statusInt = rawStatus is num
        ? rawStatus.toInt()
        : int.tryParse('$rawStatus');
    final status = statusInt == 2
        ? 'completed'
        : statusInt == 3
        ? 'cancelled'
        : 'ongoing';
    final contentRating = (e['hentai'] == true || e['hentai'] == 1)
        ? 'pornographic'
        : 'safe';
    final rawGenres = e['genres'];
    final genres = rawGenres is List
        ? rawGenres
              .map((genre) {
                if (genre == null) return '';
                if (genre is Map) {
                  return (genre['name'] ?? genre['title'] ?? '').toString();
                }
                return genre.toString();
              })
              .where((genre) => genre.trim().isNotEmpty)
              .toList()
        : <String>[];
    return MangaItem(
      id: slug,
      title: title,
      description: e['desc']?.toString() ?? '',
      status: status,
      contentRating: contentRating,
      year: year,
      externalCoverUrl: cover,
      tags: genres,
      availableLanguages: const ['en'],
    );
  }
}
