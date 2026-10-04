import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/models/anime_models.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/services/anime_providers/anime_provider.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';

/// Wraps two Anime providers to create a highly fault-tolerant engine.
/// It attempts to fetch data from the [primary] provider first.
/// If the data is empty or the network call throws, it instantly falls back to [secondary].
///
/// Every primary failure is recorded through [AppLogger] (with its stack trace)
/// so a silent fallback can never hide a broken provider — previously these
/// were debug-only logs that vanished in release builds.
class RobustAnimeWrapper implements AnimeProvider {
  final AnimeProvider primary;
  final AnimeProvider secondary;

  const RobustAnimeWrapper({required this.primary, required this.secondary});

  @override
  String get name => primary.name;

  @override
  Future<List<AnimeItem>> searchAnime(String title, {int limit = 24}) async {
    try {
      final List<AnimeItem> res = await primary.searchAnime(
        title,
        limit: limit,
      );
      if (res.isNotEmpty) return res;
      AppLogger.warn(
        'RobustAnime',
        '${primary.name}.searchAnime returned no results for "$title", '
            'falling back to ${secondary.name}',
      );
    } catch (e, st) {
      AppLogger.warn(
        'RobustAnime',
        '${primary.name}.searchAnime failed, falling back to '
            '${secondary.name}: $e',
        e,
        st,
      );
    }
    return secondary.searchAnime(title, limit: limit);
  }

  @override
  Future<List<AnimeItem>> getTrending({int limit = 24}) async {
    try {
      final List<AnimeItem> res = await primary.getTrending(limit: limit);
      if (res.isNotEmpty) return res;
      AppLogger.warn(
        'RobustAnime',
        '${primary.name}.getTrending returned no results, falling back to '
            '${secondary.name}',
      );
    } catch (e, st) {
      AppLogger.warn(
        'RobustAnime',
        '${primary.name}.getTrending failed, falling back to '
            '${secondary.name}: $e',
        e,
        st,
      );
    }
    return secondary.getTrending(limit: limit);
  }

  @override
  Future<List<AnimeItem>> getPopular({int limit = 24}) async {
    try {
      final List<AnimeItem> res = await primary.getPopular(limit: limit);
      if (res.isNotEmpty) return res;
      AppLogger.warn(
        'RobustAnime',
        '${primary.name}.getPopular returned no results, falling back to '
            '${secondary.name}',
      );
    } catch (e, st) {
      AppLogger.warn(
        'RobustAnime',
        '${primary.name}.getPopular failed, falling back to '
            '${secondary.name}: $e',
        e,
        st,
      );
    }
    return secondary.getPopular(limit: limit);
  }

  @override
  Future<List<AnimeEpisode>> getEpisodes(String animeId) async {
    try {
      final List<AnimeEpisode> res = await primary.getEpisodes(animeId);
      if (res.isNotEmpty) return res;
      AppLogger.warn(
        'RobustAnime',
        '${primary.name}.getEpisodes returned no results for "$animeId", '
            'falling back to ${secondary.name}',
      );
    } catch (e, st) {
      AppLogger.warn(
        'RobustAnime',
        '${primary.name}.getEpisodes failed, falling back to '
            '${secondary.name}: $e',
        e,
        st,
      );
    }
    return secondary.getEpisodes(animeId);
  }

  @override
  Future<List<AnimeVideoSource>> getVideoSources(String episodeId) async {
    try {
      final List<AnimeVideoSource> res = await primary.getVideoSources(
        episodeId,
      );
      if (res.isNotEmpty) return res;
      AppLogger.warn(
        'RobustAnime',
        '${primary.name}.getVideoSources returned no sources for '
            '"$episodeId", falling back to ${secondary.name}',
      );
    } catch (e, st) {
      AppLogger.warn(
        'RobustAnime',
        '${primary.name}.getVideoSources failed, falling back to '
            '${secondary.name}: $e',
        e,
        st,
      );
    }
    return secondary.getVideoSources(episodeId);
  }
}

/// Wraps two Manga providers for fault-tolerance against CloudFlare 403s.
/// Primary failures (and empty primary payloads) are reported through
/// [AppLogger] instead of being swallowed.
class RobustMangaWrapper implements MangaProvider {
  final MangaProvider primary;
  final MangaProvider secondary;

  const RobustMangaWrapper({required this.primary, required this.secondary});

  @override
  String get name => primary.name;

  @override
  Future<List<MangaItem>> searchManga(String title, {int limit = 24}) async {
    try {
      final List<MangaItem> res = await primary.searchManga(
        title,
        limit: limit,
      );
      if (res.isNotEmpty) return res;
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.searchManga returned no results for "$title", '
            'falling back to ${secondary.name}',
      );
    } catch (e, st) {
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.searchManga failed, falling back to '
            '${secondary.name}: $e',
        e,
        st,
      );
    }
    return secondary.searchManga(title, limit: limit);
  }

  @override
  Future<List<MangaItem>> getTrending({int limit = 24, int offset = 0}) async {
    try {
      final List<MangaItem> res = await primary.getTrending(
        limit: limit,
        offset: offset,
      );
      if (res.isNotEmpty) return res;
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getTrending returned no results, falling back to '
            '${secondary.name}',
      );
    } catch (e, st) {
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getTrending failed, falling back to '
            '${secondary.name}: $e',
        e,
        st,
      );
    }
    return secondary.getTrending(limit: limit, offset: offset);
  }

  @override
  Future<List<MangaItem>> getByTag(
    String tagId, {
    int limit = 24,
    int offset = 0,
  }) async {
    try {
      final List<MangaItem> res = await primary.getByTag(
        tagId,
        limit: limit,
        offset: offset,
      );
      if (res.isNotEmpty) return res;
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getByTag returned no results for "$tagId", '
            'falling back to ${secondary.name}',
      );
    } catch (e, st) {
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getByTag failed, falling back to '
            '${secondary.name}: $e',
        e,
        st,
      );
    }
    return secondary.getByTag(tagId, limit: limit, offset: offset);
  }

  @override
  Future<List<ChapterItem>> getChapters(
    String mangaId, {
    String lang = 'en',
    int limit = 100,
    int offset = 0,
  }) async {
    try {
      final List<ChapterItem> res = await primary.getChapters(
        mangaId,
        lang: lang,
        limit: limit,
        offset: offset,
      );
      if (res.isNotEmpty) return res;
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getChapters returned no results for "$mangaId", '
            'falling back to ${secondary.name}',
      );
    } catch (e, st) {
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getChapters failed, falling back to '
            '${secondary.name}: $e',
        e,
        st,
      );
    }
    return secondary.getChapters(
      mangaId,
      lang: lang,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<ChapterPages?> getChapterPages(
    String chapterId, {
    bool dataSaver = false,
  }) async {
    try {
      final ChapterPages? res = await primary.getChapterPages(
        chapterId,
        dataSaver: dataSaver,
      );
      if (res != null && res.pageUrls.isNotEmpty) return res;
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getChapterPages returned no pages for "$chapterId", '
            'falling back to ${secondary.name}',
      );
    } catch (e, st) {
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getChapterPages failed, falling back to '
            '${secondary.name}: $e',
        e,
        st,
      );
    }
    return secondary.getChapterPages(chapterId, dataSaver: dataSaver);
  }

  @override
  Future<List<TagItem>> getTags() async {
    try {
      final List<TagItem> res = await primary.getTags();
      if (res.isNotEmpty) return res;
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getTags returned no tags, falling back to '
            '${secondary.name}',
      );
    } catch (e, st) {
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getTags failed, falling back to ${secondary.name}: $e',
        e,
        st,
      );
    }
    return secondary.getTags();
  }
}
