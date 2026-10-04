import 'package:anime_waifu/models/anime_models.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/services/anime_providers/anime_provider.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

/// Wraps two Anime providers to create a highly fault-tolerant engine.
/// It attempts to fetch data from the [primary] provider first.
/// If the data is empty or the network call throws, it instantly falls back to [secondary].
class RobustAnimeWrapper implements AnimeProvider {
  final AnimeProvider primary;
  final AnimeProvider secondary;

  const RobustAnimeWrapper({required this.primary, required this.secondary});

  @override
  String get name => primary.name;

  @override
  Future<List<AnimeItem>> searchAnime(String title, {int limit = 24}) async {
    try {
      final res = await primary.searchAnime(title, limit: limit);
      if (res.isNotEmpty) return res;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[RobustAnime] ${primary.name}.searchAnime failed: $e');
    }
    return secondary.searchAnime(title, limit: limit);
  }

  @override
  Future<List<AnimeItem>> getTrending({int limit = 24}) async {
    try {
      final res = await primary.getTrending(limit: limit);
      if (res.isNotEmpty) return res;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[RobustAnime] ${primary.name}.getTrending failed: $e');
    }
    return secondary.getTrending(limit: limit);
  }

  @override
  Future<List<AnimeItem>> getPopular({int limit = 24}) async {
    try {
      final res = await primary.getPopular(limit: limit);
      if (res.isNotEmpty) return res;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[RobustAnime] ${primary.name}.getPopular failed: $e');
    }
    return secondary.getPopular(limit: limit);
  }

  @override
  Future<List<AnimeEpisode>> getEpisodes(String animeId) async {
    try {
      final res = await primary.getEpisodes(animeId);
      if (res.isNotEmpty) return res;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[RobustAnime] ${primary.name}.getEpisodes failed: $e');
    }
    return secondary.getEpisodes(animeId);
  }

  @override
  Future<List<AnimeVideoSource>> getVideoSources(String episodeId) async {
    try {
      final res = await primary.getVideoSources(episodeId);
      if (res.isNotEmpty) return res;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[RobustAnime] ${primary.name}.getVideoSources failed: $e');
    }
    return secondary.getVideoSources(episodeId);
  }
}

/// Wraps two Manga providers for fault-tolerance against CloudFlare 403s.
class RobustMangaWrapper implements MangaProvider {
  final MangaProvider primary;
  final MangaProvider secondary;

  const RobustMangaWrapper({required this.primary, required this.secondary});

  @override
  String get name => primary.name;

  @override
  Future<List<MangaItem>> searchManga(String title, {int limit = 24}) async {
    try {
      final res = await primary.searchManga(title, limit: limit);
      if (res.isNotEmpty) return res;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[RobustManga] ${primary.name}.searchManga failed: $e');
    }
    return secondary.searchManga(title, limit: limit);
  }

  @override
  Future<List<MangaItem>> getTrending({int limit = 24, int offset = 0}) async {
    try {
      final res = await primary.getTrending(limit: limit, offset: offset);
      if (res.isNotEmpty) return res;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[RobustManga] ${primary.name}.getTrending failed: $e');
    }
    return secondary.getTrending(limit: limit, offset: offset);
  }

  @override
  Future<List<MangaItem>> getByTag(String tagId, {int limit = 24, int offset = 0}) async {
    try {
      final res = await primary.getByTag(tagId, limit: limit, offset: offset);
      if (res.isNotEmpty) return res;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[RobustManga] ${primary.name}.getByTag failed: $e');
    }
    return secondary.getByTag(tagId, limit: limit, offset: offset);
  }

  @override
  Future<List<ChapterItem>> getChapters(String mangaId, {String lang = 'en', int limit = 100, int offset = 0}) async {
    try {
      final res = await primary.getChapters(mangaId, lang: lang, limit: limit, offset: offset);
      if (res.isNotEmpty) return res;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[RobustManga] ${primary.name}.getChapters failed: $e');
    }
    return secondary.getChapters(mangaId, lang: lang, limit: limit, offset: offset);
  }

  @override
  Future<ChapterPages?> getChapterPages(String chapterId, {bool dataSaver = false}) async {
    try {
      final res = await primary.getChapterPages(chapterId, dataSaver: dataSaver);
      if (res != null && res.pageUrls.isNotEmpty) return res;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[RobustManga] ${primary.name}.getChapterPages failed: $e');
    }
    return secondary.getChapterPages(chapterId, dataSaver: dataSaver);
  }

  @override
  Future<List<TagItem>> getTags() async {
    try {
      final res = await primary.getTags();
      if (res.isNotEmpty) return res;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[RobustManga] ${primary.name}.getTags failed: $e');
    }
    return secondary.getTags();
  }
}


