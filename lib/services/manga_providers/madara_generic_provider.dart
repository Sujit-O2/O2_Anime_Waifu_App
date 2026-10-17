import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:html/parser.dart' show parse;
import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/services/utilities_core/robust_http_client.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';

/// A universal wrapper for WordPress Madara themes.
/// By injecting a host URL, this class can natively scrape 15+ adult manhwa apps.
class MadaraGenericProvider implements MangaProvider {
  final String providerName;
  final String providerBaseUrl;
  final bool isAdult;

  MadaraGenericProvider({
    required this.providerName,
    required this.providerBaseUrl,
    this.isAdult = true,
  });

  Map<String, String> get _headers => {
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko)',
    'Referer': providerBaseUrl,
    'Accept': 'text/html',
  };

  @override
  String get name => providerName;

  /// Extremely optimized regex-based lightweight scraping to avoid HTML parsing library dependencies
  @override
  Future<List<MangaItem>> searchManga(String title, {int limit = 24}) async {
    try {
      final q = Uri.encodeQueryComponent(title);
      final uri = Uri.parse('$providerBaseUrl/?s=$q&post_type=wp-manga');
      final resp = await RobustHttpClient.get(uri, headers: _headers);
      if (resp.statusCode != 200) return [];
      return _regexScrapeMangaList(resp.body).take(limit).toList();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[$providerName] searchManga failed: $e');
      return [];
    }
  }

  @override
  Future<List<MangaItem>> getTrending({int limit = 24, int offset = 0}) async {
    try {
      final page = offset ~/ limit + 1;
      final uri = Uri.parse(
        page == 1
            ? '$providerBaseUrl/manga/'
            : '$providerBaseUrl/manga/page/$page/',
      );
      final resp = await RobustHttpClient.get(uri, headers: _headers);
      if (resp.statusCode != 200) return [];
      return _regexScrapeMangaList(resp.body).take(limit).toList();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[$providerName] getTrending failed: $e');
      return [];
    }
  }

  @override
  Future<List<MangaItem>> getByTag(
    String tagId, {
    int limit = 24,
    int offset = 0,
  }) async {
    try {
      final page = offset ~/ limit + 1;
      final uri = Uri.parse(
        page == 1
            ? '$providerBaseUrl/manga-genre/$tagId/'
            : '$providerBaseUrl/manga-genre/$tagId/page/$page/',
      );
      final resp = await RobustHttpClient.get(uri, headers: _headers);
      if (resp.statusCode != 200) return [];
      return _regexScrapeMangaList(resp.body).take(limit).toList();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[$providerName] getByTag failed: $e');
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
    try {
      // POST logic to get chapters on Madara themes
      final mangaSlug = mangaId
          .replaceAll(providerBaseUrl, '')
          .replaceAll('/manga/', '')
          .replaceAll('/', '');
      final uri = Uri.parse('$providerBaseUrl/manga/$mangaSlug/ajax/chapters/');
      final resp = await RobustHttpClient.post(uri, headers: _headers);
      if (resp.statusCode != 200) return [];

      final exp = RegExp(
        r'<a href="([^"]+)".*?>\s*(?:Chapter\s*)?([^<]+)\s*</a>',
        caseSensitive: false,
      );
      final matches = exp.allMatches(resp.body);

      return matches.map((m) {
        return ChapterItem(
          id: m.group(1) ?? '',
          chapter: m.group(2)?.trim() ?? '0',
          title: m.group(2)?.trim(),
          pageCount: 0,
        );
      }).toList();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[$providerName] getChapters failed: $e');
      return [];
    }
  }

  @override
  Future<ChapterPages?> getChapterPages(
    String chapterId, {
    bool dataSaver = false,
  }) async {
    try {
      final uri = Uri.parse(chapterId);
      final resp = await RobustHttpClient.get(uri, headers: _headers);
      if (resp.statusCode != 200) return null;

      final document = parse(resp.body);
      final images = document.querySelectorAll(
        '.reading-content img, .wp-manga-chapter-img, .chapter-content img',
      );
      final urls = <String>[];
      for (final image in images) {
        var url =
            image.attributes['data-src'] ??
            image.attributes['data-lazy-src'] ??
            image.attributes['src'] ??
            '';
        url = url.trim();
        if (url.startsWith('//')) url = 'https:$url';
        if (url.isNotEmpty &&
            url.startsWith('http') &&
            !urls.contains(url) &&
            _isValidImageUrl(url)) {
          urls.add(url);
        }
      }
      return ChapterPages(chapterId: chapterId, pageUrls: urls);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[$providerName] getChapterPages failed: $e');
      return null;
    }
  }

  @override
  Future<List<TagItem>> getTags() async {
    return [
      const TagItem(id: 'action', name: 'Action', group: 'genre'),
      const TagItem(id: 'adult', name: 'Adult', group: 'genre'),
      const TagItem(id: 'smut', name: 'Smut', group: 'genre'),
      const TagItem(id: 'mature', name: 'Mature', group: 'genre'),
      const TagItem(id: 'harem', name: 'Harem', group: 'genre'),
      const TagItem(id: 'romance', name: 'Romance', group: 'genre'),
    ];
  }

  List<MangaItem> _regexScrapeMangaList(String html) {
    final document = parse(html);
    final nodes = document.querySelectorAll(
      '.page-item-detail, .c-tabs-item__content, .manga-item, .post-item',
    );
    final items = <MangaItem>[];
    final seen = <String>{};
    for (final node in nodes) {
      final link = node.querySelector(
        '.post-title a, h3 a, .manga-name a, a[href*="/manga/"]',
      );
      final image = node.querySelector('img');
      if (link == null || image == null) continue;
      final href = link.attributes['href']?.trim() ?? '';
      final title = (link.attributes['title'] ?? link.text).trim();
      if (href.isEmpty || title.isEmpty || !seen.add(href)) continue;
      var cover =
          image.attributes['data-src'] ??
          image.attributes['data-lazy-src'] ??
          image.attributes['src'] ??
          '';
      if (cover.startsWith('//')) cover = 'https:$cover';
      if (cover.isNotEmpty && !cover.startsWith('http')) {
        cover = Uri.parse(providerBaseUrl).resolve(cover).toString();
      }
      items.add(
        MangaItem(
          id: href,
          title: title,
          description: '',
          externalCoverUrl: cover.isEmpty ? null : cover,
          status: 'ongoing',
          contentRating: isAdult ? 'pornographic' : 'safe',
          tags: isAdult ? const ['adult', 'mature'] : const [],
          availableLanguages: const ['en'],
        ),
      );
    }
    return items;
  }

  bool _isValidImageUrl(String url) {
    // Simple validation to filter out obviously invalid URLs
    if (url.isEmpty) return false;
    // Filter out URLs that look like they might be ad tracking or invalid
    if (url.contains('pixel') ||
        url.contains('track') ||
        url.contains('analytics'))
      return false;
    // Must contain a recognizable image extension or be from a known CDN/image host
    final lowerUrl = url.toLowerCase();
    return lowerUrl.endsWith('.jpg') ||
        lowerUrl.endsWith('.jpeg') ||
        lowerUrl.endsWith('.png') ||
        lowerUrl.endsWith('.webp') ||
        lowerUrl.endsWith('.gif') ||
        lowerUrl.contains('cdn') ||
        lowerUrl.contains('wp-content') ||
        lowerUrl.contains('uploads') ||
        lowerUrl.contains('manga') ||
        lowerUrl.contains('chapter');
  }
}
