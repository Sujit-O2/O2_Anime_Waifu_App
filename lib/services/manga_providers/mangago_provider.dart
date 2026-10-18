import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

class MangaGoProvider implements MangaProvider {
  MangaGoProvider({http.Client? client}) : _client = client ?? secureHttpClient;

  static final Uri _baseUri = Uri.parse('https://www.mangago.me');
  static final RegExp _mangaPath = RegExp(r'^/read-manga/[A-Za-z0-9_-]+/?$');
  static final RegExp _chapterPath = RegExp(
    r'^/read-manga/[A-Za-z0-9_-]+/[A-Za-z0-9_-]+/[A-Za-z0-9_-]+/pg-[0-9]+/$',
  );
  final http.Client _client;

  @override
  String get name => 'MangaGo';

  bool _supports(MangaCategory? category) =>
      category == null || category == MangaCategory.manga;

  @override
  Future<List<MangaItem>> searchManga(
    String title, {
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) {
    if (!_supports(category)) return Future.value([]);
    return _loadCatalog(
      _baseUri.replace(
        path: '/r/l_search/',
        queryParameters: {
          'name': title.trim(),
          'page': '${_pageFor(limit, offset)}',
        },
      ),
      limit,
      offset,
    );
  }

  @override
  Future<List<MangaItem>> getTrending({
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) {
    if (!_supports(category)) return Future.value([]);
    final page = _pageFor(limit, offset);
    return _loadCatalog(
      _baseUri.replace(path: '/list/latest/all/$page/'),
      limit,
      offset,
    );
  }

  @override
  Future<List<MangaItem>> getByTag(
    String tagId, {
    int limit = 24,
    int offset = 0,
    MangaCategory? category,
  }) {
    if (!_supports(category)) return Future.value([]);
    final page = _pageFor(limit, offset);
    return _loadCatalog(
      _baseUri.replace(path: '/genre/$tagId/$page/'),
      limit,
      offset,
    );
  }

  int _pageFor(int limit, int offset) =>
      (offset ~/ (limit < 1 ? 1 : limit)) + 1;

  Future<List<MangaItem>> _loadCatalog(Uri uri, int limit, int offset) async {
    try {
      final response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw http.ClientException(
          'MangaGo returned HTTP ${response.statusCode}',
          uri,
        );
      }
      final document = html_parser.parse(response.body);
      final results = <MangaItem>[];
      for (final row in document.querySelectorAll('#search_list li')) {
        final anchor = row.querySelector('a[href*="/read-manga/"]');
        final path = anchor?.attributes['href'];
        if (path == null || !_mangaPath.hasMatch(path)) continue;
        final image = anchor?.querySelector('img');
        final title =
            (anchor?.attributes['title'] ??
                    image?.attributes['alt'] ??
                    anchor?.text ??
                    '')
                .trim();
        if (title.isEmpty) continue;
        final cover = image?.attributes['data-src'] ?? image?.attributes['src'];
        results.add(
          MangaItem(
            id: path,
            title: title,
            description: row.querySelector('.row-5')?.text.trim() ?? '',
            status: 'unknown',
            contentRating: 'safe',
            externalCoverUrl: _validHttpUrl(cover),
            tags: row
                .querySelectorAll('.row-4 a')
                .map((tag) => tag.text.trim())
                .where((tag) => tag.isNotEmpty)
                .toList(),
            availableLanguages: const ['en'],
          ),
        );
      }
      return results.take(limit).toList();
    } catch (error, stackTrace) {
      if (kDebugMode) AppLogger.warn('MangaGo', 'Catalog failed: $error');
      AppLogger.error('MangaGo', 'Catalog request failed', error, stackTrace);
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
    final path = mangaId.startsWith('/') ? mangaId : '/read-manga/$mangaId/';
    if (!_mangaPath.hasMatch(path)) return [];
    try {
      final response = await _client
          .get(_baseUri.replace(path: path), headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw http.ClientException(
          'MangaGo returned HTTP ${response.statusCode}',
          _baseUri.replace(path: path),
        );
      }
      final document = html_parser.parse(response.body);
      final chapters = <ChapterItem>[];
      final seen = <String>{};
      for (final anchor in document.querySelectorAll(
        'a[href*="/read-manga/"][href*="_chapter-"]',
      )) {
        final chapterPath = anchor.attributes['href'];
        if (chapterPath == null || !seen.add(chapterPath)) continue;
        final label = anchor.text.trim().replaceAll(RegExp(r'\s+'), ' ');
        final number = RegExp(
          r'chapter[-\s]*([0-9]+(?:\.[0-9]+)?)',
          caseSensitive: false,
        ).firstMatch('$chapterPath $label')?.group(1);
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
      AppLogger.error('MangaGo', 'Chapter list failed', error, stackTrace);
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
    return ChapterPages(
      chapterId: chapterId,
      pageUrls: const [],
      readerUrl: _baseUri.replace(path: path).toString(),
    );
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
