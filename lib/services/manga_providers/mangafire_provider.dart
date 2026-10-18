import 'dart:convert';

import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;

class MangaFireProvider implements MangaProvider {
  MangaFireProvider({http.Client? client})
    : _client = client ?? secureHttpClient;

  static final Uri _baseUri = Uri.parse('https://mangafire.to/api');
  final http.Client _client;

  @override
  String get name => 'MangaFire';

  String? _typeFor(MangaCategory? category) {
    switch (category) {
      case MangaCategory.manga:
        return 'manga';
      case MangaCategory.manhwa:
        return 'manhwa';
      case MangaCategory.adult:
        return 'manga';
      case MangaCategory.adultManhwa:
        return 'manhwa';
      case null:
        return null;
    }
  }

  @override
  Future<List<MangaItem>> searchManga(
    String title, {
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) => _catalog({
    'keyword': title.trim(),
    'page': '${_pageFor(limit, offset)}',
    'limit': '$limit',
    'order': 'relevance:desc',
    if (_typeFor(category) case final String type) 'types[]': type,
  });

  @override
  Future<List<MangaItem>> getTrending({
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) => _catalog({
    'page': '${_pageFor(limit, offset)}',
    'limit': '$limit',
    'order': 'trending:desc',
    if (_typeFor(category) case final String type) 'types[]': type,
  });

  @override
  Future<List<MangaItem>> getByTag(
    String tagId, {
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) => _catalog({
    'genres_in[]': tagId,
    'page': '${_pageFor(limit, offset)}',
    'limit': '$limit',
    if (_typeFor(category) case final String type) 'types[]': type,
  });

  int _pageFor(int limit, int offset) =>
      (offset ~/ (limit < 1 ? 1 : limit)) + 1;

  Future<List<MangaItem>> _catalog(Map<String, String> query) async {
    final data = await _getJson(
      _baseUri.replace(path: '/api/titles', queryParameters: query),
    );
    final rows = _listAt(data, 'items');
    return rows.map(_mangaFromJson).whereType<MangaItem>().toList();
  }

  @override
  Future<List<ChapterItem>> getChapters(
    String mangaId, {
    String lang = 'en',
    int limit = 100,
    int offset = 0,
  }) async {
    if (mangaId.isEmpty || mangaId.contains('/') || mangaId.contains('..')) {
      return [];
    }
    final data = await _getJson(
      _baseUri.replace(
        path: '/api/titles/$mangaId/chapters',
        queryParameters: {
          'page': '${_pageFor(limit, offset)}',
          'limit': '$limit',
          'q': lang,
          'sort': 'chapter',
          'order': 'desc',
        },
      ),
    );
    return _listAt(
      data,
      'items',
    ).map(_chapterFromJson).whereType<ChapterItem>().toList();
  }

  @override
  Future<ChapterPages?> getChapterPages(
    String chapterId, {
    bool dataSaver = false,
  }) async {
    if (chapterId.isEmpty ||
        chapterId.contains('/') ||
        chapterId.contains('..')) {
      return null;
    }
    final data = await _getJson(
      _baseUri.replace(path: '/api/chapters/$chapterId'),
    );
    if (data is! Map) return null;
    final chapter = data['data'] is Map ? data['data'] as Map : data;
    final rawPages = chapter['pages'] ?? chapter['images'];
    if (rawPages is! List) return null;
    final urls = rawPages
        .map((page) {
          if (page is String) return page;
          if (page is Map) {
            return (page['url'] ?? page['src'] ?? page['image'])?.toString();
          }
          return null;
        })
        .whereType<String>()
        .map(_validHttpUrl)
        .whereType<String>()
        .toList();
    return ChapterPages(chapterId: chapterId, pageUrls: urls);
  }

  @override
  Future<List<TagItem>> getTags() async => const [];

  Future<dynamic> _getJson(Uri uri) async {
    try {
      final response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw http.ClientException(
          'MangaFire returned HTTP ${response.statusCode}',
          uri,
        );
      }
      return jsonDecode(response.body);
    } catch (error, stackTrace) {
      if (kDebugMode) AppLogger.warn('MangaFire', 'Request failed: $error');
      AppLogger.error('MangaFire', 'Request failed', error, stackTrace);
      return null;
    }
  }

  List<dynamic> _listAt(dynamic data, String key) {
    if (data is Map) {
      final payload = data['data'] is Map ? data['data'] as Map : data;
      final list = payload[key];
      if (list is List) return list;
    }
    return const [];
  }

  MangaItem? _mangaFromJson(dynamic value) {
    if (value is! Map) return null;
    final id = (value['id'] ?? value['slug'] ?? '').toString();
    final title = (value['title'] ?? value['name'] ?? '').toString().trim();
    if (id.isEmpty || title.isEmpty) return null;
    final poster = value['poster'];
    final cover = poster is Map
        ? poster['medium']?.toString() ?? poster['large']?.toString()
        : poster?.toString();
    final genres = value['genres'];
    return MangaItem(
      id: id,
      title: title,
      description: (value['description'] ?? '').toString(),
      status: (value['status'] ?? 'unknown').toString(),
      contentRating: (value['content_rating'] ?? 'safe').toString(),
      year: int.tryParse(value['year']?.toString() ?? ''),
      externalCoverUrl: _validHttpUrl(cover),
      tags: genres is List
          ? genres
                .map((tag) => tag is Map ? tag['name']?.toString() : null)
                .whereType<String>()
                .toList()
          : const [],
      availableLanguages: const ['en'],
    );
  }

  ChapterItem? _chapterFromJson(dynamic value) {
    if (value is! Map) return null;
    final id = (value['id'] ?? value['hid'] ?? '').toString();
    if (id.isEmpty) return null;
    return ChapterItem(
      id: id,
      chapter: (value['chapter'] ?? value['number'])?.toString(),
      title: value['title']?.toString(),
      publishedAt: value['created_at']?.toString(),
      pageCount:
          int.tryParse(
            (value['pages_count'] ?? value['page_count'] ?? 0).toString(),
          ) ??
          0,
    );
  }

  String? _validHttpUrl(String? value) {
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty) {
      return null;
    }
    return uri.toString();
  }

  Map<String, String> get _headers => const {
    'User-Agent': 'AnimeWaifuApp/3.0',
    'Accept': 'application/json',
    'X-Requested-With': 'XMLHttpRequest',
    'Referer': 'https://mangafire.to/',
  };
}
