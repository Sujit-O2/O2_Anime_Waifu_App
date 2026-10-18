import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;
import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

class MangaDexProvider implements MangaProvider {
  static const String _base = 'https://api.mangadex.org';

  MangaDexProvider({http.Client? client})
    : _client = client ?? secureHttpClient;

  final http.Client _client;

  final List<String> _ratings = ['safe', 'suggestive'];
  static const List<String> _adultRatings = ['erotica', 'pornographic'];

  List<String> _ratingsFor(MangaCategory? category) =>
      category == MangaCategory.adult || category == MangaCategory.adultManhwa
      ? _adultRatings
      : _ratings;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'User-Agent': 'AnimeWaifuApp/3.0',
  };

  @override
  String get name => 'MangaDex';

  // Build a full query string with repeated array params properly.
  Uri _buildUriWithArrays(
    String path, {
    required Map<String, String> scalar,
    required Map<String, List<String>> arrays,
  }) {
    final parts = <String>[];
    scalar.forEach((k, v) => parts.add('$k=${Uri.encodeQueryComponent(v)}'));
    arrays.forEach((k, values) {
      for (final v in values) {
        parts.add('$k[]=${Uri.encodeQueryComponent(v)}');
      }
    });
    return Uri.parse('$_base$path?${parts.join('&')}');
  }

  @override
  Future<List<MangaItem>> searchManga(
    String title, {
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) async {
    final arrays = _catalogArrays(category);
    final uri = _buildUriWithArrays(
      '/manga',
      scalar: {
        'title': title,
        'limit': limit.toString(),
        'offset': offset.toString(),
        'order[relevance]': 'desc',
      },
      arrays: arrays,
    );
    return _fetchMangaList(uri);
  }

  @override
  Future<List<MangaItem>> getTrending({
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) async {
    final uri = _buildUriWithArrays(
      '/manga',
      scalar: {
        'limit': limit.toString(),
        'offset': offset.toString(),
        'order[followedCount]': 'desc',
      },
      arrays: _catalogArrays(category),
    );
    return _fetchMangaList(uri);
  }

  static const Map<String, String> _knownTagUuids = {
    'action': '391b0423-d847-456f-aff0-8b0cfc03066b',
    'romance': '423e2eae-a7a2-4a8b-ac03-a8351462d71d',
    'comedy': '4d32cc48-9f00-4cca-9b5a-a56702952269',
    'fantasy': 'cdc58593-87dd-415e-bbc0-2ec27bf404cc',
    'sci-fi': '256c8bd9-4904-4360-bf4f-508a76d67183',
    'scifi': '256c8bd9-4904-4360-bf4f-508a76d67183',
    'drama': 'b9af3a63-f058-46de-a9a0-e0c13906197a',
    'adventure': '87cc87cd-a395-47af-b27a-93258283bbc6',
    'horror': 'cdad7e68-1419-41dd-bdce-27753074a640',
    'supernatural': 'eabc5b4c-6aff-42f3-b657-3e90cbd00b75',
    'school': 'caaa44eb-cd40-4177-b930-79d3ef2bbe87',
    'school life': 'caaa44eb-cd40-4177-b930-79d3ef2bbe87',
    'school-life': 'caaa44eb-cd40-4177-b930-79d3ef2bbe87',
    'harem': 'aafb99c1-7f60-43fa-b75f-fc9502ce29c7',
    'historical': '33771934-028e-4cb3-8744-691e866a923e',
    'sports': '69964a64-2f90-4d33-beeb-f3ed2875eb4c',
    'slice of life': 'e5301a23-ebd9-49dd-a0cb-2add944c7fe9',
    'ecchi': '2d1f5d56-a1e5-4d0d-a961-2193588b08ec',
    'mystery': 'ee9634b1-62d7-402a-b3aa-f1e1592f1ebb',
    'psychological': '3b60b75c-a2d7-4860-ab56-05f391bb889c',
    'thriller': '070d7072-e11a-497e-97ba-50ad1313ecab',
    'isekai': 'ace04997-f6bd-436e-b261-779182193d3d',
    'adult': '2d1f5d56-a1e5-4d0d-a961-2193588b08ec',
    'mature': '2d1f5d56-a1e5-4d0d-a961-2193588b08ec',
    'smut': '2d1f5d56-a1e5-4d0d-a961-2193588b08ec',
  };

  Map<String, List<String>> _catalogArrays(MangaCategory? category) {
    final arrays = <String, List<String>>{
      'includes': ['cover_art'],
      'availableTranslatedLanguage': ['en'],
      'contentRating': _ratingsFor(category),
    };
    if (category != null) {
      arrays['originalLanguage'] = switch (category) {
        MangaCategory.manhwa || MangaCategory.adultManhwa => ['ko'],
        MangaCategory.manga || MangaCategory.adult => ['ja'],
      };
    }
    return arrays;
  }

  static final _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  @override
  Future<List<MangaItem>> getByTag(
    String tagId, {
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) async {
    final cleanTag = tagId.trim().toLowerCase();
    String? resolvedUuid;
    if (_uuidPattern.hasMatch(tagId.trim())) {
      resolvedUuid = tagId.trim();
    } else {
      resolvedUuid = _knownTagUuids[cleanTag];
    }

    if (resolvedUuid == null) {
      // Fallback: search by tag keyword so user never gets an error
      return searchManga(
        tagId,
        limit: limit,
        offset: offset,
        category: category,
      );
    }

    final uri = _buildUriWithArrays(
      '/manga',
      scalar: {
        'limit': limit.toString(),
        'offset': offset.toString(),
        'order[followedCount]': 'desc',
      },
      arrays: {
        'includes': ['cover_art'],
        'includedTags': [resolvedUuid],
        'contentRating': _ratingsFor(category),
        if (category != null)
          'originalLanguage': switch (category) {
            MangaCategory.manhwa || MangaCategory.adultManhwa => ['ko'],
            MangaCategory.manga || MangaCategory.adult => ['ja'],
          },
      },
    );
    return _fetchMangaList(uri);
  }

  @override
  Future<List<ChapterItem>> getChapters(
    String mangaId, {
    String lang = 'en',
    int limit = 100,
    int offset = 0,
  }) async {
    try {
      final uri = _buildUriWithArrays(
        '/manga/$mangaId/feed',
        scalar: {
          'limit': limit.toString(),
          'offset': offset.toString(),
          'order[chapter]': 'asc',
          'order[volume]': 'asc',
        },
        arrays: {
          'translatedLanguage': [lang],
        },
      );
      final resp = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return [];
      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final data = json['data'] as List<dynamic>? ?? [];
      final chapters = <ChapterItem>[];
      for (final entry in data) {
        if (entry is! Map) continue;
        try {
          final chapter = ChapterItem.fromJson(
            Map<String, dynamic>.from(entry),
          );
          if (chapter.id.isNotEmpty) chapters.add(chapter);
        } catch (e) {
          if (kDebugMode) {
            AppLogger.debug('Auto', '[MangaDex] skipped malformed chapter: $e');
          }
        }
      }
      return chapters;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[MangaDex] getChapters failed: $e');
      return [];
    }
  }

  @override
  Future<ChapterPages?> getChapterPages(
    String chapterId, {
    bool dataSaver = false,
  }) async {
    try {
      final uri = Uri.parse('$_base/at-home/server/$chapterId');
      final resp = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return null;
      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final baseUrl = json['baseUrl'] as String;
      final chapter = json['chapter'] as Map<String, dynamic>;
      final hash = chapter['hash'] as String;
      final files = dataSaver
          ? (chapter['dataSaver'] as List<dynamic>).cast<String>()
          : (chapter['data'] as List<dynamic>).cast<String>();
      final quality = dataSaver ? 'data-saver' : 'data';
      final pageUrls = files.map((f) => '$baseUrl/$quality/$hash/$f').toList();
      return ChapterPages(chapterId: chapterId, pageUrls: pageUrls);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[MangaDex] getChapterPages failed: $e');
      return null;
    }
  }

  @override
  Future<List<TagItem>> getTags() async {
    try {
      final uri = Uri.parse('$_base/manga/tag');
      final resp = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return [];
      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final data = json['data'] as List<dynamic>? ?? [];
      final tags = <TagItem>[];
      for (final entry in data) {
        if (entry is! Map) continue;
        try {
          final tag = TagItem.fromJson(Map<String, dynamic>.from(entry));
          if (tag.group == 'genre' &&
              tag.id.isNotEmpty &&
              tag.name.isNotEmpty) {
            tags.add(tag);
          }
        } catch (e) {
          if (kDebugMode) {
            AppLogger.debug('Auto', '[MangaDex] skipped malformed tag: $e');
          }
        }
      }
      tags.sort((a, b) => a.name.compareTo(b.name));
      return tags;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[MangaDex] getTags failed: $e');
      return [];
    }
  }

  Future<List<MangaItem>> _fetchMangaList(Uri uri) async {
    try {
      final resp = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) return [];
      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final data = json['data'] as List<dynamic>? ?? [];
      final items = <MangaItem>[];
      for (final entry in data) {
        if (entry is! Map) continue;
        try {
          final item = MangaItem.fromJson(Map<String, dynamic>.from(entry));
          if (item.id.trim().isNotEmpty && item.title.trim().isNotEmpty) {
            items.add(item);
          }
        } catch (e) {
          if (kDebugMode) {
            AppLogger.debug('Auto', '[MangaDex] skipped malformed manga: $e');
          }
        }
      }
      return items;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[MangaDex] _fetchMangaList failed: $e');
      return [];
    }
  }
}
