import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

class MangaPillProvider implements MangaProvider {
  MangaPillProvider({http.Client? client})
    : _client = client ?? secureHttpClient;

  static final Uri _baseUri = Uri.parse('https://mangapill.com');
  static final RegExp _mangaPathPattern = RegExp(
    r'^/?manga/[0-9]+/[A-Za-z0-9-]+$',
  );
  static final RegExp _chapterPathPattern = RegExp(
    r'^/?chapters/[0-9]+-[0-9]+/[A-Za-z0-9.-]+$',
  );
  static final RegExp _chapterNumberPattern = RegExp(
    r'chapter\s+([0-9]+(?:\.[0-9]+)?)',
    caseSensitive: false,
  );

  final http.Client _client;

  @override
  String get name => 'MangaPill';

  @override
  Future<List<MangaItem>> searchManga(
    String title, {
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) async {
    final query = <String, String>{
      'q': title.trim(),
      'page': '${_pageFor(limit, offset)}',
      if (category == MangaCategory.manga) 'type': 'manga',
    };
    return _loadCatalog(
      _baseUri.replace(path: '/search', queryParameters: query),
    );
  }

  @override
  Future<List<MangaItem>> getTrending({
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) async {
    return _loadCatalog(
      _baseUri.replace(
        path: '/mangas/new',
        queryParameters: {'page': '${_pageFor(limit, offset)}'},
      ),
    );
  }

  @override
  Future<List<MangaItem>> getByTag(
    String tagId, {
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) async {
    return _loadCatalog(
      _baseUri.replace(
        path: '/search',
        queryParameters: {
          'genre': tagId,
          'page': '${_pageFor(limit, offset)}',
          if (category == MangaCategory.manga) 'type': 'manga',
        },
      ),
    );
  }

  int _pageFor(int limit, int offset) =>
      (offset ~/ (limit < 1 ? 1 : limit)) + 1;

  Future<List<MangaItem>> _loadCatalog(Uri uri) async {
    try {
      final response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return [];
      final document = html_parser.parse(response.body);
      final itemsByPath = <String, MangaItem>{};

      for (final anchor in document.querySelectorAll('a[href^="/manga/"]')) {
        final path = anchor.attributes['href'];
        if (path == null || !_mangaPathPattern.hasMatch(path)) continue;

        final image = anchor.querySelector('img');
        final cover = _validHttpUrl(
          image?.attributes['data-src'] ?? image?.attributes['src'],
        );
        final anchorTitle = anchor.text.trim().replaceAll(RegExp(r'\s+'), ' ');
        final title = anchorTitle.isNotEmpty
            ? anchorTitle
            : (image?.attributes['alt'] ?? '').trim();
        if (title.isEmpty) continue;

        final previous = itemsByPath[path];
        itemsByPath[path] = MangaItem(
          id: path,
          title: previous != null && anchorTitle.isEmpty
              ? previous.title
              : title,
          description: '',
          status: 'unknown',
          contentRating: 'safe',
          externalCoverUrl: cover ?? previous?.externalCoverUrl,
          tags: const [],
          availableLanguages: const ['en'],
        );
      }

      return itemsByPath.values.toList();
    } catch (error, stackTrace) {
      if (kDebugMode) {
        AppLogger.warn('MangaPill', 'Catalog request failed: $error');
      }
      AppLogger.error('MangaPill', 'Catalog request failed', error, stackTrace);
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
    final path = mangaId.startsWith('/') ? mangaId : '/manga/$mangaId';
    if (!_mangaPathPattern.hasMatch(path)) return [];

    try {
      final response = await _client
          .get(_baseUri.replace(path: path), headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return [];

      final document = html_parser.parse(response.body);
      final chaptersByPath = <String, ChapterItem>{};
      for (final anchor in document.querySelectorAll('a[href^="/chapters/"]')) {
        final chapterPath = anchor.attributes['href'];
        if (chapterPath == null ||
            !_chapterPathPattern.hasMatch(chapterPath) ||
            chaptersByPath.containsKey(chapterPath)) {
          continue;
        }
        final label = (anchor.attributes['title'] ?? anchor.text)
            .trim()
            .replaceAll(RegExp(r'\s+'), ' ');
        final match = _chapterNumberPattern.firstMatch(label);
        chaptersByPath[chapterPath] = ChapterItem(
          id: chapterPath,
          chapter: match?.group(1),
          title: label.isEmpty ? null : label,
          pageCount: 0,
        );
      }
      final chapters = chaptersByPath.values.toList();
      final start = offset.clamp(0, chapters.length);
      final end = (start + limit).clamp(start, chapters.length);
      return chapters.sublist(start, end);
    } catch (error, stackTrace) {
      if (kDebugMode) {
        AppLogger.warn('MangaPill', 'Chapter list request failed: $error');
      }
      AppLogger.error(
        'MangaPill',
        'Chapter list request failed',
        error,
        stackTrace,
      );
      return [];
    }
  }

  @override
  Future<ChapterPages?> getChapterPages(
    String chapterId, {
    bool dataSaver = false,
  }) async {
    final path = chapterId.startsWith('/') ? chapterId : '/chapters/$chapterId';
    if (!_chapterPathPattern.hasMatch(path)) return null;

    try {
      final response = await _client
          .get(_baseUri.replace(path: path), headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;

      final document = html_parser.parse(response.body);
      final pages = document
          .querySelectorAll('img.js-page')
          .map(
            (image) => _validHttpUrl(
              image.attributes['data-src'] ?? image.attributes['src'],
            ),
          )
          .whereType<String>()
          .toList();
      return ChapterPages(chapterId: chapterId, pageUrls: pages);
    } catch (error, stackTrace) {
      if (kDebugMode) {
        AppLogger.warn('MangaPill', 'Chapter page request failed: $error');
      }
      AppLogger.error(
        'MangaPill',
        'Chapter page request failed',
        error,
        stackTrace,
      );
      return null;
    }
  }

  @override
  Future<List<TagItem>> getTags() async => const [
    TagItem(id: 'Action', name: 'Action', group: 'genre'),
    TagItem(id: 'Adventure', name: 'Adventure', group: 'genre'),
    TagItem(id: 'Comedy', name: 'Comedy', group: 'genre'),
    TagItem(id: 'Drama', name: 'Drama', group: 'genre'),
    TagItem(id: 'Fantasy', name: 'Fantasy', group: 'genre'),
    TagItem(id: 'Harem', name: 'Harem', group: 'genre'),
    TagItem(id: 'Horror', name: 'Horror', group: 'genre'),
    TagItem(id: 'Romance', name: 'Romance', group: 'genre'),
    TagItem(id: 'Sci-Fi', name: 'Sci-Fi', group: 'genre'),
    TagItem(id: 'Slice of Life', name: 'Slice of Life', group: 'genre'),
  ];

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
