import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/services/manga_providers/comick_provider.dart';
import 'package:anime_waifu/services/manga_providers/mangapill_provider.dart';
import 'package:anime_waifu/services/manga_providers/mangafire_provider.dart';
import 'package:anime_waifu/services/manga_providers/mangabuddy_provider.dart';
import 'package:anime_waifu/services/manga_providers/mangago_provider.dart';
import 'package:anime_waifu/services/manga_providers/manga_dex_provider.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';
import 'package:anime_waifu/services/manga_providers/hmanga_provider.dart';
import 'package:anime_waifu/services/manga_providers/nhentai_provider.dart';
import 'package:anime_waifu/utils/app_logger.dart';

export 'package:anime_waifu/models/manga_models.dart';

enum MangaSource {
  dex,
  comick,
  mangapill,
  mangafire,
  mangabuddy,
  mangago,
  mangapark,
  // Retained only so old reading-history rows keep their original source.
  nhentai,
  hmanga,
  manhwa,
  manytoon,
  mangatx,
  mangabob,
  webtoonxyz,
  mangaread,
  manhwa18,
  manhwatop,
  zinmanga,
  freewebtoon,
  mangaweebs,
  reaperscans,
  asurascans,
  flamescans,
  luminous,
  isekaiscan,
  manga347,
  harimanga,
  kunmanga,
  s2manga,
  aquamanga,
  lilymanga,
  nightcomic,
  mangaclash,
  mangachill,
  manhuaus,
  manhwaclan,
  toonclash,
  firstkissmanga,
  hiperdex,
  manhwa365,
  cozmanga,
  topmanhua,
  manhwabuddy,
  manga68,
  manhwafull,
  skymanga,
  manhwahentai,
  toonGod,
  manhwalist,
  webtoontr,
  manhwatrend,
  webtoonscan,
  manhwaus,
}

/// Logical grouping of manga sources into display categories.
extension MangaCategoryX on MangaCategory {
  String get label {
    switch (this) {
      case MangaCategory.manga:
        return 'Manga';
      case MangaCategory.manhwa:
        return 'Manhwa';
      case MangaCategory.adult:
        return 'Adult 🔞';
      case MangaCategory.adultManhwa:
        return 'Adult Manhwa 🔞';
    }
  }

  String get emoji {
    switch (this) {
      case MangaCategory.manga:
        return '📖';
      case MangaCategory.manhwa:
        return '🌸';
      case MangaCategory.adult:
        return '🔞';
      case MangaCategory.adultManhwa:
        return '🌶️';
    }
  }
}

/// Which [MangaSource] entries belong to each [MangaCategory].
/// Each category exposes its curated catalog providers.
const Map<MangaCategory, List<MangaSource>> kCategorySources = {
  MangaCategory.manga: [
    MangaSource.dex,
    MangaSource.mangabuddy,
    MangaSource.mangapill,
    MangaSource.comick,
    MangaSource.mangafire,
    MangaSource.mangago,
  ],
  MangaCategory.manhwa: [
    MangaSource.dex,
    MangaSource.comick,
    MangaSource.mangafire,
    MangaSource.mangabuddy,
  ],
  MangaCategory.adult: [
    MangaSource.nhentai,
    MangaSource.hmanga,
    MangaSource.dex,
    MangaSource.comick,
  ],
  MangaCategory.adultManhwa: [MangaSource.dex, MangaSource.comick],
};

class _MangaTtlEntry {
  final List<MangaItem> value;
  final DateTime expiresAt;
  const _MangaTtlEntry(this.value, this.expiresAt);
}

class MangaService {
  static MangaSource currentSource = MangaSource.dex;

  static const Map<String, String> _mangaPillCoverHeaders = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 Chrome/131.0.0.0 Mobile Safari/537.36',
    'Referer': 'https://mangapill.com/',
  };

  static Map<String, String> coverImageHeaders(MangaSource source) =>
      source == MangaSource.mangapill ? _mangaPillCoverHeaders : const {};

  static Map<String, String> coverImageHeadersForUrl(String url) =>
      Uri.tryParse(url)?.host == 'cdn.readdetectiveconan.com'
      ? _mangaPillCoverHeaders
      : const {};

  static final MangaDexProvider _dexProvider = MangaDexProvider();
  static final ComickProvider _comickProvider = ComickProvider();
  static final MangaPillProvider _mangaPillProvider = MangaPillProvider();
  static final MangaFireProvider _mangaFireProvider = MangaFireProvider();
  static final MangaBuddyProvider _mangaBuddyProvider = MangaBuddyProvider();
  static final MangaGoProvider _mangaGoProvider = MangaGoProvider();
  static final NhentaiProvider _nhentaiProvider = NhentaiProvider();
  static final HmangaProvider _hmangaProvider = HmangaProvider();

  static MangaProvider _providerFor(MangaSource source) {
    switch (source) {
      case MangaSource.dex:
        return _dexProvider;
      case MangaSource.comick:
        return _comickProvider;
      case MangaSource.mangapill:
        return _mangaPillProvider;
      case MangaSource.mangafire:
        return _mangaFireProvider;
      case MangaSource.mangabuddy:
        return _mangaBuddyProvider;
      case MangaSource.mangago:
        return _mangaGoProvider;
      case MangaSource.nhentai:
        return _nhentaiProvider;
      case MangaSource.hmanga:
        return _hmangaProvider;
      default:
        throw UnsupportedError(
          'The ${source.name} manga source is no longer available.',
        );
    }
  }

  static MangaProvider get _provider => _providerFor(currentSource);

  static String get sourceName => _provider.name;

  static String sourceDisplayName(MangaSource source) {
    switch (source) {
      case MangaSource.dex:
        return 'MangaDex';
      case MangaSource.comick:
        return 'ComicK';
      case MangaSource.mangapill:
        return 'MangaPill';
      case MangaSource.mangafire:
        return 'MangaFire';
      case MangaSource.mangabuddy:
        return 'MangaBuddy';
      case MangaSource.mangago:
        return 'MangaGo';
      case MangaSource.nhentai:
        return 'NHentai';
      case MangaSource.hmanga:
        return 'HManga';
      default:
        return '${source.name} (removed)';
    }
  }

  static Future<List<MangaItem>> searchManga(
    String title, {
    int limit = 24,
    int offset = 0,
    MangaSource? source,
    MangaCategory? category,
  }) async {
    // AB79/AB84-analogue: 15-min TTL cache with stale-serve on failure, so
    // flaky provider APIs degrade to last-good data instead of empty pages.
    // AB89-analogue: cap absurd query lengths before they hit provider URLs.
    final q = title.trim();
    final capped = q.length > 100 ? q.substring(0, 100) : q;
    final selectedSource = source ?? currentSource;
    final key =
        '${selectedSource.name}|${category?.name ?? 'all'}|${capped.toLowerCase()}|$offset|$limit';
    final hit = _searchCache[key];
    if (hit != null && DateTime.now().isBefore(hit.expiresAt)) {
      return hit.value;
    }
    try {
      final res = await _providerFor(
        selectedSource,
      ).searchManga(capped, limit: limit, offset: offset, category: category);
      if (res.isEmpty) {
        return hit?.value ?? res;
      }
      _searchCache[key] = _MangaTtlEntry(res, DateTime.now().add(_kSearchTtl));
      if (_searchCache.length > _kMaxSearchCache) {
        _searchCache.remove(_searchCache.keys.first);
      }
      return res;
    } catch (e, st) {
      // AB85-analogue: provider failures go to AppLogger telemetry.
      AppLogger.error('MangaService', 'searchManga failed', e, st);
      if (hit != null) return hit.value; // serve stale
      rethrow;
    }
  }

  static final Map<String, _MangaTtlEntry> _searchCache =
      <String, _MangaTtlEntry>{};
  static final Map<String, _MangaTtlEntry> _catalogCache =
      <String, _MangaTtlEntry>{};
  static final Map<String, Future<List<MangaItem>>> _catalogRequests =
      <String, Future<List<MangaItem>>>{};
  static const Duration _kSearchTtl = Duration(minutes: 15);
  static const Duration _kCatalogTtl = Duration(minutes: 5);
  static const int _kMaxSearchCache = 100;
  static const int _kMaxCatalogCache = 120;

  static Future<List<MangaItem>> _cachedCatalog(
    String key,
    Future<List<MangaItem>> Function() load,
  ) async {
    final hit = _catalogCache[key];
    if (hit != null && DateTime.now().isBefore(hit.expiresAt)) {
      return hit.value;
    }
    final pending = _catalogRequests[key];
    if (pending != null) return pending;

    // Keep the future so concurrent callers can share the in-flight request.
    // ignore: unawaited_futures
    final request = load();
    _catalogRequests[key] = request;
    try {
      final result = await request;
      if (result.isEmpty) return hit?.value ?? result;
      _catalogCache[key] = _MangaTtlEntry(
        result,
        DateTime.now().add(_kCatalogTtl),
      );
      if (_catalogCache.length > _kMaxCatalogCache) {
        _catalogCache.remove(_catalogCache.keys.first);
      }
      return result;
    } catch (_) {
      if (hit != null) return hit.value;
      rethrow;
    } finally {
      if (identical(_catalogRequests[key], request)) {
        final _ = _catalogRequests.remove(key);
      }
    }
  }

  static Future<List<MangaItem>> getTrending({
    int limit = 24,
    int offset = 0,
    MangaSource? source,
    MangaCategory? category,
  }) {
    final selected = source ?? currentSource;
    final provider = _providerFor(selected);
    final key =
        'trending:${selected.name}:${category?.name ?? 'all'}:$offset:$limit';
    return _cachedCatalog(
      key,
      () => provider.getTrending(
        limit: limit,
        offset: offset,
        category: category,
      ),
    );
  }

  static Future<List<MangaItem>> getByTag(
    String tagId, {
    int limit = 24,
    int offset = 0,
    MangaSource? source,
    MangaCategory? category,
  }) {
    final selected = source ?? currentSource;
    final provider = _providerFor(selected);
    final key =
        'tag:${selected.name}:${category?.name ?? 'all'}:${tagId.toLowerCase()}:$offset:$limit';
    return _cachedCatalog(
      key,
      () => provider.getByTag(
        tagId,
        limit: limit,
        offset: offset,
        category: category,
      ),
    );
  }

  static Future<List<ChapterItem>> getChapters(
    String mangaId, {
    String lang = 'en',
    int limit = 100,
    int offset = 0,
    MangaSource? source,
  }) => _providerFor(
    source ?? currentSource,
  ).getChapters(mangaId, lang: lang, limit: limit, offset: offset);

  static Future<ChapterPages?> getChapterPages(
    String chapterId, {
    bool dataSaver = false,
    MangaSource? source,
  }) => _providerFor(
    source ?? currentSource,
  ).getChapterPages(chapterId, dataSaver: dataSaver);

  static Future<List<TagItem>> getTags({MangaSource? source}) =>
      _providerFor(source ?? currentSource).getTags();
}
