import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/models/anime_models.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/services/anime_providers/anime_provider.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';
import 'package:anime_waifu/services/manga_providers/comick_provider.dart';
import 'package:anime_waifu/services/manga_providers/manga_dex_provider.dart';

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
    final normalized = tagId
        .replaceFirst(RegExp(r'^(tag:|language:)'), '')
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (secondary is MangaDexProvider) {
      const dexTags = <String, String>{
        'action': '391b0423-d847-456f-aff0-8b0cfc03066b',
        'romance': '423e2eae-a7a2-4a8b-ac03-a8351462d71d',
        'comedy': '4d32cc48-9f00-4cca-9b5a-a56702952269',
        'fantasy': 'cdc58593-87dd-415e-bbc0-2ec27bf404cc',
        'scifi': '256c8bd9-4904-4360-bf4f-508a76d67183',
        'drama': 'b9af3a63-f058-46de-a9a0-e0c13906197a',
        'adventure': '87cc87cd-a395-47af-b27a-93258283bbc6',
        'horror': 'cdad7e68-1419-41dd-bdce-27753074a640',
        'supernatural': 'eabc5b4c-6aff-42f3-b657-3e90cbd00b75',
        'school': 'caaa44eb-cd40-4177-b930-79d3ef2bbe87',
        'schoollife': 'caaa44eb-cd40-4177-b930-79d3ef2bbe87',
        'harem': 'aafb99c1-7f60-43fa-b75f-fc9502ce29c7',
        'historical': '33771934-028e-4cb3-8744-691e866a923e',
        'sports': '69964a64-2f90-4d33-beeb-f3ed2875eb4c',
        'sliceoflife': 'e5301a23-ebd9-49dd-a0cb-2add944c7fe9',
        'ecchi': '2d1f5d56-a1e5-4d0d-a961-2193588b08ec',
      };
      final mapped = dexTags[normalized] ?? tagId;
      return secondary.getByTag(mapped, limit: limit, offset: offset);
    }
    if (secondary is ComickProvider) {
      const comickTags = <String, String>{
        'action': '1',
        'adventure': '2',
        'comedy': '3',
        'drama': '6',
        'fantasy': '7',
        'harem': '8',
        'historical': '9',
        'horror': '10',
        'romance': '17',
        'scifi': '30',
        'sliceoflife': '34',
        'sports': '37',
        'supernatural': '38',
        'school': '22',
        'schoollife': '22',
        'ecchi': '46',
        'adult': '47',
      };
      return secondary.getByTag(
        comickTags[normalized] ?? tagId,
        limit: limit,
        offset: offset,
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
