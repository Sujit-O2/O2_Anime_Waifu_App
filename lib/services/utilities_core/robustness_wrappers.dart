import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';


/// Wraps manga sources without mixing their catalogs. Providers use different
/// IDs and can return unrelated manga/manhwa, so no request falls through to
/// another site's catalog or chapter endpoints.
class RobustMangaWrapper implements MangaProvider {
  final MangaProvider primary;
  final MangaProvider secondary;

  const RobustMangaWrapper({required this.primary, required this.secondary});

  @override
  String get name => primary.name;

  @override
  Future<List<MangaItem>> searchManga(String title, {int limit = 24}) async {
    try {
      return await primary.searchManga(title, limit: limit);
    } catch (e, st) {
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.searchManga failed: $e',
        e,
        st,
      );
      return const [];
    }
  }

  @override
  Future<List<MangaItem>> getTrending({int limit = 24, int offset = 0}) async {
    try {
      final List<MangaItem> res = await primary.getTrending(
        limit: limit,
        offset: offset,
      );
      return res;
    } catch (e, st) {
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getTrending failed: $e',
        e,
        st,
      );
    }
    return const [];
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
      return res;
    } catch (e, st) {
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getByTag failed: $e',
        e,
        st,
      );
    }
    return const [];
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
      return res;
    } catch (e, st) {
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getChapters failed: $e',
        e,
        st,
      );
      return const [];
    }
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
      return res;
    } catch (e, st) {
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getChapterPages failed: $e',
        e,
        st,
      );
      return null;
    }
  }

  @override
  Future<List<TagItem>> getTags() async {
    try {
      final List<TagItem> res = await primary.getTags();
      return res;
    } catch (e, st) {
      AppLogger.warn(
        'RobustManga',
        '${primary.name}.getTags failed: $e',
        e,
        st,
      );
      return const [];
    }
  }
}
