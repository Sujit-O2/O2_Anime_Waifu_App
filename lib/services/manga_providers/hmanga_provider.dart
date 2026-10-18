import 'dart:convert';

import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;

/// HManga's public JSON catalog and gallery API.
///
/// The provider is only listed in the Adult category. A gallery is represented
/// as one reader chapter because HManga exposes pages per gallery rather than
/// a chapter feed.
class HmangaProvider implements MangaProvider {
  HmangaProvider({http.Client? client}) : _client = client ?? secureHttpClient;

  static const String _base = 'https://hmanga.world/api';
  static const String _searchFilter = '0100111111';
  final http.Client _client;
  final Map<String, Map<String, dynamic>> _galleryCache = {};

  @override
  String get name => 'HManga';

  @override
  Future<List<MangaItem>> searchManga(
    String title, {
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) async {
    final query = title.trim();
    if (query.isEmpty) {
      return getTrending(limit: limit, offset: offset, category: category);
    }
    final page = await _getList('/search', {
      'q': query,
      'p': '${(offset ~/ limit) + 1}',
      'd': _searchFilter,
    });
    return page.take(limit).toList();
  }

  @override
  Future<List<MangaItem>> getTrending({
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) async {
    final items = await _getList('/getnew', {'l': 'en'});
    final start = offset.clamp(0, items.length);
    return items.skip(start).take(limit).toList();
  }

  @override
  Future<List<MangaItem>> getByTag(
    String tagId, {
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) async {
    final items = await _getList('/search', {
      'q': tagId.trim(),
      'p': '${(offset ~/ limit) + 1}',
      'd': _searchFilter,
    });
    return items.take(limit).toList();
  }

  Future<List<MangaItem>> _getList(
    String route,
    Map<String, String> query,
  ) async {
    try {
      final uri = Uri.parse('$_base$route').replace(queryParameters: query);
      final response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return [];

      final decoded = jsonDecode(response.body);
      final rows = decoded is List
          ? decoded
          : decoded is Map
          ? decoded['results'] as List? ?? const []
          : const [];
      return rows.whereType<Map<dynamic, dynamic>>().map(_toItem).where((item) {
        return item.id.isNotEmpty && item.title.isNotEmpty;
      }).toList();
    } catch (error, stack) {
      AppLogger.error('HManga', 'Catalog request failed', error, stack);
      return [];
    }
  }

  MangaItem _toItem(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    final titles = json['titles'] is Map
        ? Map<String, dynamic>.from(json['titles'] as Map)
        : const <String, dynamic>{};
    final title = _decodeText(
      (titles['english'] ??
              titles['japanese'] ??
              titles.values.firstOrNull ??
              '')
          .toString(),
    );
    final cover = json['cover']?.toString() ?? '';
    return MangaItem(
      id: json['id']?.toString() ?? '',
      title: title,
      description: '',
      status: 'published',
      contentRating: 'pornographic',
      externalCoverUrl: _httpsUrl(cover),
      tags: const [],
      availableLanguages: const ['en'],
    );
  }

  static String _decodeText(String text) => text
      .replaceAll('&amp;', '&')
      .replaceAll('&#039;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');

  static String? _httpsUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'https' ? value : null;
  }

  @override
  Future<List<ChapterItem>> getChapters(
    String mangaId, {
    String lang = 'en',
    int limit = 100,
    int offset = 0,
  }) async {
    final id = _galleryId(mangaId);
    final gallery = await _getGallery(id);
    if (gallery == null) return [];
    final pages = gallery['page'] as List? ?? const [];
    if (pages.isEmpty) return [];
    return [
      ChapterItem(
        id: 'hmanga:$id',
        chapter: '1',
        title: 'Full gallery',
        pageCount: pages.length,
      ),
    ];
  }

  @override
  Future<ChapterPages?> getChapterPages(
    String chapterId, {
    bool dataSaver = false,
  }) async {
    final id = _galleryId(chapterId);
    final gallery = await _getGallery(id);
    if (gallery == null) return null;
    final baseUrl = gallery['baseurl']?.toString() ?? '';
    final extensions = gallery['page'] as List? ?? const [];
    final baseUri = Uri.tryParse(baseUrl);
    if (baseUri == null || baseUri.scheme != 'https' || extensions.isEmpty) {
      return null;
    }
    final pages = <String>[];
    for (var index = 0; index < extensions.length; index++) {
      final extension = extensions[index].toString().replaceAll('.', '');
      if (!RegExp(r'^[a-zA-Z0-9]{2,5}$').hasMatch(extension)) continue;
      pages.add('$baseUrl${index + 1}.$extension');
    }
    return pages.isEmpty
        ? null
        : ChapterPages(chapterId: chapterId, pageUrls: pages);
  }

  Future<Map<String, dynamic>?> _getGallery(String id) async {
    if (!_isNumericId(id)) return null;
    final cached = _galleryCache[id];
    if (cached != null) return cached;
    try {
      final uri = Uri.parse(
        '$_base/getdoujin',
      ).replace(queryParameters: {'id': id});
      final response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return null;
      final gallery = Map<String, dynamic>.from(decoded);
      _galleryCache[id] = gallery;
      if (_galleryCache.length > 32)
        _galleryCache.remove(_galleryCache.keys.first);
      return gallery;
    } catch (error, stack) {
      if (kDebugMode)
        AppLogger.error('HManga', 'Gallery request failed', error, stack);
      return null;
    }
  }

  static String _galleryId(String value) =>
      value.replaceFirst('hmanga:', '').replaceFirst(RegExp(r'^hmanga/'), '');

  static bool _isNumericId(String value) => RegExp(r'^\d+$').hasMatch(value);

  @override
  Future<List<TagItem>> getTags() async => const [
    TagItem(id: 'language:english', name: 'English', group: 'language'),
    TagItem(id: 'language:japanese', name: 'Japanese', group: 'language'),
    TagItem(id: 'doujinshi', name: 'Doujinshi', group: 'genre'),
    TagItem(id: 'manga', name: 'Manga', group: 'genre'),
    TagItem(id: 'artist', name: 'Artist', group: 'genre'),
  ];
}
