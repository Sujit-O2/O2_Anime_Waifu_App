import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:http/http.dart' as http;

/// NHentai Unofficial API — the most comprehensive adult doujinshi library.
/// API: https://nhentai.net/api/gallery/{id} and /galleries/search
class NhentaiProvider implements MangaProvider {
  NhentaiProvider({http.Client? client}) : _client = client ?? secureHttpClient;

  final http.Client _client;
  static const String _base = 'https://nhentai.net/api';
  static const String _cdnThumb = 'https://t.nhentai.net/galleries';
  static const String _cdnImg = 'https://i.nhentai.net/galleries';

  @override
  String get name => 'NHentai 🔞';

  Map<String, String> get _headers => {
    'User-Agent': 'Mozilla/5.0 (Linux; Android 11; Pixel 5) AppleWebKit/537.36',
    'Accept': 'application/json',
    'Referer': 'https://nhentai.net/',
  };

  @override
  Future<List<MangaItem>> searchManga(
    String title, {
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) async {
    try {
      final uri = Uri.parse('$_base/galleries/search').replace(
        queryParameters: {
          'query': title,
          'per_page': limit.toString(),
          'page': '${(offset ~/ limit) + 1}',
        },
      );
      final resp = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) return [];
      return _parseResults(resp.body);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[NHentai] searchManga failed: $e');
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
      // Popular/trending via main sorted endpoint
      final uri = Uri.parse('$_base/galleries/search').replace(
        queryParameters: {
          'query': '',
          'sort': 'popular-week',
          'per_page': limit.toString(),
          'page': ((offset ~/ limit) + 1).toString(),
        },
      );
      final resp = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) return await _fallbackPopular();
      final results = _parseResults(resp.body);
      if (results.isEmpty) return await _fallbackPopular();
      return results;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[NHentai] getTrending failed: $e');
      return await _fallbackPopular();
    }
  }

  /// Fallback: return popular by tag
  Future<List<MangaItem>> _fallbackPopular() async {
    try {
      final uri = Uri.parse('$_base/galleries/search').replace(
        queryParameters: {
          'query': 'language:english',
          'per_page': '24',
          'page': '1',
        },
      );
      final resp = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) return [];
      return _parseResults(resp.body);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[NHentai] _fallbackPopular failed: $e');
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
      final uri = Uri.parse('$_base/galleries/search').replace(
        queryParameters: {
          'query': tagId,
          'per_page': limit.toString(),
          'page': ((offset ~/ limit) + 1).toString(),
        },
      );
      final resp = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) return [];
      return _parseResults(resp.body);
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[NHentai] getByTag failed: $e');
      return [];
    }
  }

  @override
  Future<List<ChapterItem>> getChapters(
    String mangaId, {
    String lang = 'en',
    int limit = 100,
    int offset = 0,
  }) async {
    // NHentai doujins are single-chapter; return one chapter pointing to the gallery
    return [
      ChapterItem(
        id: mangaId, // gallery media_id
        chapter: '1',
        title: 'Full Gallery',
        publishedAt: null,
        pageCount: 0,
      ),
    ];
  }

  @override
  Future<ChapterPages?> getChapterPages(
    String chapterId, {
    bool dataSaver = false,
  }) async {
    // chapterId is the gallery id (NOT media_id)
    try {
      final uri = Uri.parse('$_base/gallery/$chapterId');
      final resp = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) return null;
      final decoded = jsonDecode(resp.body);
      if (decoded is! Map) return null;
      final json = Map<String, dynamic>.from(decoded);
      final mediaId = json['media_id']?.toString() ?? chapterId;
      final imageData = json['images'];
      final imageMap = imageData is Map ? imageData : const {};
      final rawPages = imageMap['pages'];
      final images = rawPages is List ? rawPages : const [];
      final exts = {'j': 'jpg', 'p': 'png', 'g': 'gif', 'w': 'webp'};
      final urls = <String>[];
      for (final entry in images.asMap().entries) {
        final page = entry.value;
        final extensionCode = page is Map ? page['t']?.toString() ?? 'j' : 'j';
        final ext = exts[extensionCode] ?? 'jpg';
        urls.add('$_cdnImg/$mediaId/${entry.key + 1}.$ext');
      }
      return ChapterPages(chapterId: chapterId, pageUrls: urls);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[NHentai] getChapterPages failed: $e');
      return null;
    }
  }

  @override
  Future<List<TagItem>> getTags() async {
    // NHentai uses search queries as "tags" — return common search terms
    return const [
      TagItem(id: 'language:english', name: '🇺🇸 English', group: 'genre'),
      TagItem(id: 'language:japanese', name: '🇯🇵 Japanese', group: 'genre'),
      TagItem(id: 'language:korean', name: '🇰🇷 Korean', group: 'genre'),
      TagItem(id: 'tag:big breasts', name: '💗 Big Breasts', group: 'genre'),
      TagItem(id: 'tag:romance', name: '💕 Romance', group: 'genre'),
      TagItem(id: 'tag:vanilla', name: '🍦 Vanilla', group: 'genre'),
      TagItem(id: 'tag:sole male', name: '🔵 Sole Male', group: 'genre'),
      TagItem(id: 'tag:uncensored', name: '🔓 Uncensored', group: 'genre'),
      TagItem(id: 'tag:netorare', name: '💔 NTR', group: 'genre'),
      TagItem(id: 'tag:incest', name: '🔞 Incest', group: 'genre'),
      TagItem(id: 'tag:milf', name: '🔞 Milf', group: 'genre'),
      TagItem(id: 'tag:hentai', name: '🔞 Hentai', group: 'genre'),
      TagItem(id: 'tag:full color', name: '🎨 Full Color', group: 'genre'),
      TagItem(id: 'tag:doujinshi', name: '📕 Doujinshi', group: 'genre'),
    ];
  }

  List<MangaItem> _parseResults(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map) return const [];
      final rawResults = decoded['result'];
      if (rawResults is! List) return const [];
      return rawResults
          .whereType<Map<dynamic, dynamic>>()
          .map((raw) {
            return _fromNH(Map<String, dynamic>.from(raw));
          })
          .where((item) => item.id.isNotEmpty && item.title != 'Unknown')
          .toList();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[NHentai] bad catalog payload: $e');
      return const [];
    }
  }

  MangaItem _fromNH(Map<String, dynamic> e) {
    final id = e['id']?.toString() ?? '';
    final mediaId = e['media_id']?.toString() ?? id;
    // Title
    final titleData = e['title'];
    final titles = titleData is Map ? titleData : const {};
    final title =
        titles['english'] as String? ??
        titles['pretty'] as String? ??
        titles['japanese'] as String? ??
        'Unknown';
    // Thumbnail
    final imageData = e['images'];
    final imageMap = imageData is Map ? imageData : const {};
    final thumbnailData = imageMap['thumbnail'];
    final thumbnail = thumbnailData is Map ? thumbnailData : const {};
    final thumbExt = thumbnail['t']?.toString() ?? 'j';
    final extMap = {'j': 'jpg', 'p': 'png', 'g': 'gif', 'w': 'webp'};
    final cover = '$_cdnThumb/$mediaId/thumb.${extMap[thumbExt] ?? 'jpg'}';
    // Tags
    final rawTags = e['tags'];
    final tags = rawTags is List
        ? rawTags
              .whereType<Map<dynamic, dynamic>>()
              .map((tag) => tag['name']?.toString() ?? '')
              .where((name) => name.isNotEmpty)
              .take(5)
              .toList()
        : <String>[];
    return MangaItem(
      id: id,
      title: title,
      description: 'Doujinshi · ${(e['num_pages'] ?? 0)} pages',
      status: 'completed',
      contentRating: 'pornographic',
      externalCoverUrl: cover,
      tags: tags,
      availableLanguages: const ['en'],
    );
  }
}
