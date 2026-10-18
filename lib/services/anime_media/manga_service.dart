import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/services/manga_providers/comick_provider.dart';
import 'package:anime_waifu/services/manga_providers/madara_generic_provider.dart';
import 'package:anime_waifu/services/manga_providers/manga_dex_provider.dart';
import 'package:anime_waifu/services/manga_providers/manga_provider.dart';
import 'package:anime_waifu/services/manga_providers/mangapark_provider.dart';
import 'package:anime_waifu/services/manga_providers/nhentai_provider.dart';
import 'package:anime_waifu/services/manga_providers/raw_manhwa_provider.dart';
import 'package:anime_waifu/services/utilities_core/robustness_wrappers.dart';
import 'package:anime_waifu/utils/app_logger.dart';

export 'package:anime_waifu/models/manga_models.dart';

enum MangaSource {
  dex,
  comick,
  mangapark,
  nhentai,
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
  // Manga (Madara-based Japanese manga sites)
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
  // Manhwa (Madara-based Korean manhwa/webtoon sites)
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
enum MangaCategory { manga, manhwa, manhua, adult }

extension MangaCategoryX on MangaCategory {
  String get label {
    switch (this) {
      case MangaCategory.manga:
        return 'Manga';
      case MangaCategory.manhwa:
        return 'Manhwa';
      case MangaCategory.manhua:
        return 'Manhua';
      case MangaCategory.adult:
        return 'Adult 🔞';
    }
  }

  String get emoji {
    switch (this) {
      case MangaCategory.manga:
        return '📖';
      case MangaCategory.manhwa:
        return '🌸';
      case MangaCategory.manhua:
        return '🐉';
      case MangaCategory.adult:
        return '🔞';
    }
  }
}

/// Which [MangaSource] entries belong to each [MangaCategory].
/// Adult sources are hidden unless adult_mode_enabled pref is true.
const Map<MangaCategory, List<MangaSource>> kCategorySources = {
  MangaCategory.manga: [
    MangaSource.dex,
    MangaSource.comick,
    MangaSource.mangapark,
    MangaSource.reaperscans,
    MangaSource.asurascans,
    MangaSource.flamescans,
    MangaSource.luminous,
    MangaSource.mangatx,
    MangaSource.mangabob,
    MangaSource.mangaweebs,
    MangaSource.isekaiscan,
    MangaSource.manga347,
    MangaSource.harimanga,
    MangaSource.kunmanga,
    MangaSource.s2manga,
    MangaSource.aquamanga,
    MangaSource.lilymanga,
    MangaSource.nightcomic,
    MangaSource.mangaclash,
    MangaSource.mangachill,
    MangaSource.manhuaus,
  ],
  MangaCategory.manhwa: [
    MangaSource.manhwatop,
    MangaSource.zinmanga,
    MangaSource.freewebtoon,
    MangaSource.manhwaclan,
    MangaSource.toonclash,
    MangaSource.firstkissmanga,
    MangaSource.hiperdex,
    MangaSource.manhwa365,
    MangaSource.cozmanga,
    MangaSource.topmanhua,
    MangaSource.manhwabuddy,
    MangaSource.manga68,
    MangaSource.manhwafull,
    MangaSource.skymanga,
    MangaSource.toonGod,
    MangaSource.manhwalist,
    MangaSource.webtoontr,
    MangaSource.mangaread,
    MangaSource.manhwatrend,
    MangaSource.webtoonscan,
    MangaSource.manhwaus,
  ],
  MangaCategory.manhua: [
    MangaSource.comick,
    MangaSource.mangapark,
    MangaSource.mangaread,
    MangaSource.mangatx,
  ],
  MangaCategory.adult: [
    MangaSource.nhentai,
    MangaSource.manhwa18,
    MangaSource.manytoon,
    MangaSource.webtoonxyz,
    MangaSource.manhwa,
    MangaSource.manhwahentai,
  ],
};

class _MangaTtlEntry {
  final List<MangaItem> value;
  final DateTime expiresAt;
  const _MangaTtlEntry(this.value, this.expiresAt);
}

class MangaService {
  static MangaSource currentSource = MangaSource.dex;

  static final MangaDexProvider _dexProvider = MangaDexProvider();
  static final ComickProvider _comickProvider = ComickProvider();
  static final MangaParkProvider _mpProvider = MangaParkProvider();
  static final NhentaiProvider _nhProvider = NhentaiProvider();
  static final RawManhwaProvider _manhwaProvider = RawManhwaProvider();

  static final Map<MangaSource, MangaProvider> _madaraProviders = {
    MangaSource.manytoon: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'ManyToon',
        providerBaseUrl: 'https://manytoon.com',
        isAdult: true,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.mangatx: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'MangaTx',
        providerBaseUrl: 'https://mangatx.com',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    MangaSource.mangabob: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'MangaBob',
        providerBaseUrl: 'https://mangabob.com',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    MangaSource.webtoonxyz: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'WebtoonXYZ',
        providerBaseUrl: 'https://www.webtoon.xyz',
        isAdult: true,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.mangaread: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'MangaRead',
        providerBaseUrl: 'https://www.mangaread.org',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    MangaSource.manhwa18: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'Manhwa18',
        providerBaseUrl: 'https://manhwa18.com',
        isAdult: true,
      ),
      secondary: _nhProvider,
    ),
    MangaSource.manhwatop: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'ManhwaTop',
        providerBaseUrl: 'https://manhwatop.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.zinmanga: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'ZinManga',
        providerBaseUrl: 'https://zinmanga.com',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    MangaSource.freewebtoon: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'FreeWebtoons',
        providerBaseUrl: 'https://freewebtooncoins.com',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    MangaSource.mangaweebs: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'MangaWeebs',
        providerBaseUrl: 'https://mangaweebs.in',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.reaperscans: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'ReaperScans',
        providerBaseUrl: 'https://reaperscans.com',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    MangaSource.asurascans: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'AsuraScans',
        providerBaseUrl: 'https://asurascans.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.flamescans: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'FlameScans',
        providerBaseUrl: 'https://flamescans.org',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    MangaSource.luminous: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'Luminous',
        providerBaseUrl: 'https://luminousscans.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    // ── New Manga providers (Madara-based) ──
    MangaSource.isekaiscan: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'IsekaiScan',
        providerBaseUrl: 'https://isekaiscan.to',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    MangaSource.manga347: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'Manga347',
        providerBaseUrl: 'https://manga347.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.harimanga: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'HariManga',
        providerBaseUrl: 'https://harimanga.com',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    MangaSource.kunmanga: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'KunManga',
        providerBaseUrl: 'https://kunmanga.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.s2manga: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'S2Manga',
        providerBaseUrl: 'https://s2manga.io',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    MangaSource.aquamanga: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'AquaManga',
        providerBaseUrl: 'https://aquamanga.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.lilymanga: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'LilyManga',
        providerBaseUrl: 'https://lilymanga.net',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    MangaSource.nightcomic: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'NightComic',
        providerBaseUrl: 'https://nightcomic.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.mangaclash: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'MangaClash',
        providerBaseUrl: 'https://mangaclash.com',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    MangaSource.mangachill: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'MangaChill',
        providerBaseUrl: 'https://mangachill.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.manhuaus: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'ManhuaUS',
        providerBaseUrl: 'https://manhuaus.com',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    // ── New Manhwa providers (Madara-based) ──
    MangaSource.manhwaclan: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'ManhwaClan',
        providerBaseUrl: 'https://manhwaclan.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.toonclash: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'ToonClash',
        providerBaseUrl: 'https://toonclash.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.firstkissmanga: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: '1stKissManga',
        providerBaseUrl: 'https://1stkissmanga.me',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.hiperdex: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'HiperDex',
        providerBaseUrl: 'https://hiperdex.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.manhwa365: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'Manhwa365',
        providerBaseUrl: 'https://manhwa365.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.cozmanga: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'CozManga',
        providerBaseUrl: 'https://cozmanga.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.topmanhua: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'TopManhua',
        providerBaseUrl: 'https://topmanhua.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.manhwabuddy: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'ManhwaBuddy',
        providerBaseUrl: 'https://manhwabuddy.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.manga68: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'Manga68',
        providerBaseUrl: 'https://manga68.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.manhwafull: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'ManhwaFull',
        providerBaseUrl: 'https://manhwafull.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.skymanga: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'SkyManga',
        providerBaseUrl: 'https://skymanga.co',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.manhwahentai: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'ManhwaHentai',
        providerBaseUrl: 'https://manhwahentai.me',
        isAdult: true,
      ),
      secondary: _nhProvider,
    ),
    MangaSource.toonGod: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'ToonGod',
        providerBaseUrl: 'https://toongod.org',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.manhwalist: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'ManhwaList',
        providerBaseUrl: 'https://manhwalist.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.webtoontr: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'WebtoonTR',
        providerBaseUrl: 'https://webtoontr.com',
        isAdult: false,
      ),
      secondary: _comickProvider,
    ),
    MangaSource.manhwatrend: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'ManhwaTrend',
        providerBaseUrl: 'https://manhwatrend.com',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    MangaSource.webtoonscan: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'WebtoonScan',
        providerBaseUrl: 'https://webtoonscan.com',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
    MangaSource.manhwaus: RobustMangaWrapper(
      primary: MadaraGenericProvider(
        providerName: 'ManhwaUS',
        providerBaseUrl: 'https://manhwaus.com',
        isAdult: false,
      ),
      secondary: _dexProvider,
    ),
  };

  static MangaProvider _providerFor(MangaSource source) {
    if (_madaraProviders.containsKey(source)) {
      return _madaraProviders[source]!;
    }
    switch (source) {
      case MangaSource.dex:
        return _dexProvider;
      case MangaSource.comick:
        return _comickProvider;
      case MangaSource.mangapark:
        return _mpProvider;
      case MangaSource.nhentai:
        return _nhProvider;
      case MangaSource.manhwa:
        return _manhwaProvider;
      default:
        return _dexProvider; // Fallback
    }
  }

  static MangaProvider get _provider => _providerFor(currentSource);

  static String get sourceName => _provider.name;

  static String sourceDisplayName(MangaSource s) {
    if (_madaraProviders.containsKey(s)) {
      final name = _madaraProviders[s]!.name;
      // Assume _madaraProviders maps RobustMangaWrapper which exposes name.
      // To determine isAdult, we check if primary is MadaraGenericProvider.
      final wrapper = _madaraProviders[s] as RobustMangaWrapper;
      final isAdult = (wrapper.primary as MadaraGenericProvider).isAdult;
      return isAdult ? '🔞 $name' : '🌸 $name';
    }
    switch (s) {
      case MangaSource.dex:
        return '🟠 MangaDex';
      case MangaSource.comick:
        return '🔵 ComicK';
      case MangaSource.mangapark:
        return '🟣 MangaPark';
      case MangaSource.nhentai:
        return '🔞 NHentai';
      case MangaSource.manhwa:
        return '🌸 Toonily';
      case MangaSource.mangatx:
        return '🌸 MangaTx';
      case MangaSource.mangabob:
        return '🌸 MangaBob';
      case MangaSource.webtoonxyz:
        return '🔞 WebtoonXYZ';
      case MangaSource.mangaread:
        return '🌸 MangaRead';
      case MangaSource.manhwa18:
        return '🔞 Manhwa18';
      case MangaSource.manhwatop:
        return '🌸 ManhwaTop';
      case MangaSource.zinmanga:
        return '🌸 ZinManga';
      case MangaSource.freewebtoon:
        return '🌸 FreeWebtoons';
      case MangaSource.mangaweebs:
        return '🌸 MangaWeebs';
      case MangaSource.reaperscans:
        return '🌸 ReaperScans';
      case MangaSource.asurascans:
        return '🌸 AsuraScans';
      case MangaSource.flamescans:
        return '🌸 FlameScans';
      case MangaSource.luminous:
        return '🌸 Luminous';
      case MangaSource.isekaiscan:
        return '📖 IsekaiScan';
      case MangaSource.manga347:
        return '📖 Manga347';
      case MangaSource.harimanga:
        return '📖 HariManga';
      case MangaSource.kunmanga:
        return '📖 KunManga';
      case MangaSource.s2manga:
        return '📖 S2Manga';
      case MangaSource.aquamanga:
        return '📖 AquaManga';
      case MangaSource.lilymanga:
        return '📖 LilyManga';
      case MangaSource.nightcomic:
        return '📖 NightComic';
      case MangaSource.mangaclash:
        return '📖 MangaClash';
      case MangaSource.mangachill:
        return '📖 MangaChill';
      case MangaSource.manhuaus:
        return '🐉 ManhuaUS';
      case MangaSource.manhwaclan:
        return '🌸 ManhwaClan';
      case MangaSource.toonclash:
        return '🌸 ToonClash';
      case MangaSource.firstkissmanga:
        return '🌸 1stKissManga';
      case MangaSource.hiperdex:
        return '🌸 HiperDex';
      case MangaSource.manhwa365:
        return '🌸 Manhwa365';
      case MangaSource.cozmanga:
        return '🌸 CozManga';
      case MangaSource.topmanhua:
        return '🐉 TopManhua';
      case MangaSource.manhwabuddy:
        return '🌸 ManhwaBuddy';
      case MangaSource.manga68:
        return '🌸 Manga68';
      case MangaSource.manhwafull:
        return '🌸 ManhwaFull';
      case MangaSource.skymanga:
        return '🌸 SkyManga';
      case MangaSource.manhwahentai:
        return '🔞 ManhwaHentai';
      case MangaSource.toonGod:
        return '🌸 ToonGod';
      case MangaSource.manhwalist:
        return '🌸 ManhwaList';
      case MangaSource.webtoontr:
        return '🌸 WebtoonTR';
      case MangaSource.manhwatrend:
        return '🌸 ManhwaTrend';
      case MangaSource.webtoonscan:
        return '🌸 WebtoonScan';
      case MangaSource.manhwaus:
        return '🌸 ManhwaUS';
      default:
        return '📖 ${s.name}';
    }
  }

  static Future<List<MangaItem>> searchManga(
    String title, {
    int limit = 24,
    MangaSource? source,
  }) async {
    // AB79/AB84-analogue: 15-min TTL cache with stale-serve on failure, so
    // flaky provider APIs degrade to last-good data instead of empty pages.
    // AB89-analogue: cap absurd query lengths before they hit provider URLs.
    final q = title.trim();
    final capped = q.length > 100 ? q.substring(0, 100) : q;
    final selectedSource = source ?? currentSource;
    final key = '${selectedSource.name}|${capped.toLowerCase()}|$limit';
    final hit = _searchCache[key];
    if (hit != null && DateTime.now().isBefore(hit.expiresAt)) {
      return hit.value;
    }
    try {
      final res = await _providerFor(
        selectedSource,
      ).searchManga(capped, limit: limit);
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
  }) {
    final selected = source ?? currentSource;
    final provider = _providerFor(selected);
    final key = 'trending:${selected.name}:$offset:$limit';
    return _cachedCatalog(
      key,
      () => provider.getTrending(limit: limit, offset: offset),
    );
  }

  static Future<List<MangaItem>> getByTag(
    String tagId, {
    int limit = 24,
    int offset = 0,
    MangaSource? source,
  }) {
    final selected = source ?? currentSource;
    final provider = _providerFor(selected);
    final key = 'tag:${selected.name}:${tagId.toLowerCase()}:$offset:$limit';
    return _cachedCatalog(
      key,
      () => provider.getByTag(tagId, limit: limit, offset: offset),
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
