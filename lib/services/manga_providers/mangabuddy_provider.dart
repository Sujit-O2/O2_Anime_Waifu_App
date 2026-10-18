import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

class MangaBuddyProvider implements MangaProvider {
  MangaBuddyProvider({http.Client? client})
    : _client = client ?? secureHttpClient;

  static final Uri _baseUri = Uri.parse('https://mangabuddy1.co.uk');
  static final RegExp _seriesPath = RegExp(
    r'^/series/[A-Za-z0-9-]+\.[A-Za-z0-9]+$',
  );
  static final RegExp _chapterPath = RegExp(
    r'^/series/[A-Za-z0-9-]+\.[A-Za-z0-9]+/chapter-[A-Za-z0-9.-]+$',
  );
  final http.Client _client;

  @override
  String get name => 'MangaBuddy';

  String? _typeFor(MangaCategory? category) {
    switch (category) {
      case MangaCategory.manga:
      case MangaCategory.adult:
        return 'manga';
      case MangaCategory.manhwa:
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
  }) => _loadCatalog(
    _baseUri.replace(
      path: '/series',
      queryParameters: {
        'searchTerm': title.trim(),
        'page': '${_pageFor(limit, offset)}',
        if (_typeFor(category) case final String type) 'type': type,
      },
    ),
    category,
  );

  @override
  Future<List<MangaItem>> getTrending({
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) => _loadCatalog(
    _baseUri.replace(
      path: '/series',
      queryParameters: {
        'page': '${_pageFor(limit, offset)}',
        if (_typeFor(category) case final String type) 'type': type,
      },
    ),
    category,
  );

  @override
  Future<List<MangaItem>> getByTag(
    String tagId, {
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) => _loadCatalog(
    _baseUri.replace(
      path: '/series',
      queryParameters: {
        'genre': tagId,
        'page': '${_pageFor(limit, offset)}',
        if (_typeFor(category) case final String type) 'type': type,
      },
    ),
    category,
  );

  int _pageFor(int limit, int offset) =>
      (offset ~/ (limit < 1 ? 1 : limit)) + 1;

  Future<List<MangaItem>> _loadCatalog(Uri uri, MangaCategory? category) async {
    try {
      final response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw http.ClientException(
          'MangaBuddy returned HTTP ${response.statusCode}',
          uri,
        );
      }
      final document = html_parser.parse(response.body);
      final itemsByPath = <String, MangaItem>{};
      for (final anchor in document.querySelectorAll('a[href^="/series/"]')) {
        final path = anchor.attributes['href'];
        if (path == null || !_seriesPath.hasMatch(path)) continue;
        final card = anchor.parent;
        final type = card
            ?.querySelectorAll('span')
            .map((span) => span.text.trim().toLowerCase())
            .firstWhere(
              (text) => text == 'manga' || text == 'manhwa' || text == 'manhua',
              orElse: () => '',
            );
        if (type == null || type.isEmpty) continue;
        final expectedType = _typeFor(category);
        if (expectedType != null && type != expectedType) continue;

        final image = anchor.querySelector('img');
        final title = (image?.attributes['alt'] ?? anchor.text)
            .replaceFirst(RegExp(r'^Cover of\s+', caseSensitive: false), '')
            .trim();
        if (title.isEmpty) continue;
        final cover = image?.attributes['data-src'] ?? image?.attributes['src'];
        itemsByPath[path] = MangaItem(
          id: path,
          title: title,
          description: '',
          status: 'unknown',
          contentRating: 'safe',
          externalCoverUrl: _validHttpUrl(cover),
          tags: [type],
          availableLanguages: const ['en'],
        );
      }
      return itemsByPath.values.toList();
    } catch (error, stackTrace) {
      if (kDebugMode) AppLogger.warn('MangaBuddy', 'Catalog failed: $error');
      AppLogger.error(
        'MangaBuddy',
        'Catalog request failed',
        error,
        stackTrace,
      );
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
    final path = mangaId.startsWith('/') ? mangaId : '/series/$mangaId';
    if (!_seriesPath.hasMatch(path)) return [];
    try {
      final response = await _client
          .get(_baseUri.replace(path: path), headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw http.ClientException(
          'MangaBuddy returned HTTP ${response.statusCode}',
          _baseUri.replace(path: path),
        );
      }
      final document = html_parser.parse(response.body);
      final chapters = <ChapterItem>[];
      final seen = <String>{};
      for (final anchor in document.querySelectorAll('a[href*="/chapter-"]')) {
        final chapterPath = anchor.attributes['href'];
        if (chapterPath == null ||
            !_chapterPath.hasMatch(chapterPath) ||
            !seen.add(chapterPath)) {
          continue;
        }
        final label = anchor.text.trim().replaceAll(RegExp(r'\s+'), ' ');
        final number = RegExp(
          r'chapter\s*([0-9]+(?:\.[0-9]+)?)',
          caseSensitive: false,
        ).firstMatch(label)?.group(1);
        chapters.add(
          ChapterItem(
            id: chapterPath,
            chapter: number,
            title: label.isEmpty ? null : label,
            pageCount: 0,
          ),
        );
      }
      final start = offset.clamp(0, chapters.length);
      final end = (start + limit).clamp(start, chapters.length);
      return chapters.sublist(start, end);
    } catch (error, stackTrace) {
      AppLogger.error('MangaBuddy', 'Chapter list failed', error, stackTrace);
      return [];
    }
  }

  @override
  Future<ChapterPages?> getChapterPages(
    String chapterId, {
    bool dataSaver = false,
  }) async {
    final path = chapterId.startsWith('/') ? chapterId : '/$chapterId';
    if (!_chapterPath.hasMatch(path)) return null;
    try {
      final response = await _client
          .get(_baseUri.replace(path: path), headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw http.ClientException(
          'MangaBuddy returned HTTP ${response.statusCode}',
          _baseUri.replace(path: path),
        );
      }
      final document = html_parser.parse(response.body);
      final pages = document
          .querySelectorAll('img.image-thumb')
          .map(
            (image) => _validHttpUrl(
              image.attributes['data-src'] ?? image.attributes['src'],
            ),
          )
          .whereType<String>()
          .toList();
      return ChapterPages(chapterId: chapterId, pageUrls: pages);
    } catch (error, stackTrace) {
      AppLogger.error(
        'MangaBuddy',
        'Chapter page request failed',
        error,
        stackTrace,
      );
      return null;
    }
  }

  @override
  Future<List<TagItem>> getTags() async => const [];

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
    'Accept': 'text/html,application/xhtml+xml',
  };
}
