import 'package:anime_waifu/models/anime_models.dart';
import 'package:injectable/injectable.dart';
import 'package:anime_waifu/services/anime_providers/amvstrm_provider.dart';
import 'package:anime_waifu/services/anime_providers/anilist_provider.dart';
import 'package:anime_waifu/services/anime_providers/anime_provider.dart';
import 'package:anime_waifu/services/anime_providers/hianime_provider.dart';
import 'package:anime_waifu/services/anime_providers/hanime_provider.dart';
import 'package:anime_waifu/services/anime_providers/hentai_heaven_provider.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';

enum AnimeSource { amvstrm, anilist, jikanPopular, hentaiHeaven, hanime }

class _AnimeCacheEntry {
  const _AnimeCacheEntry(this.items, this.expiresAt);

  final List<AnimeItem> items;
  final DateTime expiresAt;
}

/// Facade over the anime providers.
///
/// #181: this used to expose a mutable `static currentSource`, which made the
/// selected provider global hidden state that tests could not isolate. It is
/// now a normal instance service — obtain it through the DI container
/// (`sl<AnimeService>()`) or construct your own for tests.
@lazySingleton
class AnimeService {
  AnimeService({
    AnimeSource initialSource = AnimeSource.anilist,
    AmvstrmProvider? amvstrm,
    AniListProvider? anilist,
    HiAnimeProvider? legacyStreamProvider,
    HentaiHeavenProvider? hentaiHeaven,
    HanimeProvider? hanime,
  }) : currentSource = initialSource,
       _amvstrm = amvstrm ?? AmvstrmProvider(),
       _anilist = anilist ?? AniListProvider(),
       _legacyStreamProvider = legacyStreamProvider ?? HiAnimeProvider(),
       _hentaiHeaven = hentaiHeaven ?? HentaiHeavenProvider(),
       _hanime = hanime ?? HanimeProvider();

  final AmvstrmProvider _amvstrm;
  final AniListProvider _anilist;
  final HiAnimeProvider _legacyStreamProvider;
  final HentaiHeavenProvider _hentaiHeaven;
  final HanimeProvider _hanime;
  final Map<String, _AnimeCacheEntry> _catalogCache = {};
  final Map<String, Future<List<AnimeItem>>> _catalogRequests = {};
  static const Duration _catalogCacheTtl = Duration(minutes: 5);
  static const int _maxCatalogCacheEntries = 80;

  /// Currently selected content source.
  AnimeSource currentSource;

  Map<AnimeSource, AnimeProvider> get _providers => {
    AnimeSource.amvstrm: _amvstrm,
    AnimeSource.anilist: _anilist,
    // HiAnimeProvider uses Jikan for its catalog and resolves stream episodes
    // through its own fallback hosts.
    AnimeSource.jikanPopular: _legacyStreamProvider,
    AnimeSource.hentaiHeaven: _hentaiHeaven,
    AnimeSource.hanime: _hanime,
  };

  AnimeProvider get _provider => _providers[currentSource] ?? _amvstrm;

  String get sourceName => _provider.name;

  static String sourceDisplayName(AnimeSource source) {
    switch (source) {
      case AnimeSource.amvstrm:
        return 'Stream Auto';
      case AnimeSource.anilist:
        return 'AniList';
      case AnimeSource.jikanPopular:
        return 'Jikan';
      case AnimeSource.hentaiHeaven:
        return 'Hentai Heaven';
      case AnimeSource.hanime:
        return 'Hanime';
    }
  }

  Future<List<AnimeItem>> searchAnime(String title, {int limit = 24}) {
    if (!_adultAccessAllowed) return Future.value(const []);
    final query = title.trim();
    final key = 'search:${currentSource.name}:${query.toLowerCase()}:$limit';
    return _cachedCatalog(
      key,
      () => _provider.searchAnime(query, limit: limit),
    );
  }

  Future<List<AnimeItem>> getTrending({int limit = 24}) {
    if (!_adultAccessAllowed) return Future.value(const []);
    final key = 'trending:${currentSource.name}:$limit';
    return _cachedCatalog(key, () => _provider.getTrending(limit: limit));
  }

  Future<List<AnimeItem>> getPopular({int limit = 24}) {
    if (!_adultAccessAllowed) return Future.value(const []);
    final key = 'popular:${currentSource.name}:$limit';
    return _cachedCatalog(key, () => _provider.getPopular(limit: limit));
  }

  Future<List<AnimeItem>> _cachedCatalog(
    String key,
    Future<List<AnimeItem>> Function() load,
  ) async {
    final cached = _catalogCache[key];
    if (cached != null && DateTime.now().isBefore(cached.expiresAt)) {
      return cached.items;
    }
    final pending = _catalogRequests[key];
    if (pending != null) return pending;

    // Keep the future so concurrent callers can share the in-flight request.
    // ignore: unawaited_futures
    final request = load();
    _catalogRequests[key] = request;
    try {
      final items = await request;
      if (items.isEmpty) return cached?.items ?? items;
      _catalogCache[key] = _AnimeCacheEntry(
        items,
        DateTime.now().add(_catalogCacheTtl),
      );
      if (_catalogCache.length > _maxCatalogCacheEntries) {
        _catalogCache.remove(_catalogCache.keys.first);
      }
      return items;
    } catch (e) {
      if (cached != null) return cached.items;
      rethrow;
    } finally {
      if (identical(_catalogRequests[key], request)) {
        final _ = _catalogRequests.remove(key);
      }
    }
  }

  Future<List<AnimeEpisode>> getEpisodes(String animeId) {
    if (!_adultAccessAllowed) return Future.value(const []);
    return _provider.getEpisodes(animeId);
  }

  Future<List<AnimeVideoSource>> getVideoSources(String episodeId) {
    if (!_adultAccessAllowed) return Future.value(const []);
    return _provider.getVideoSources(episodeId);
  }

  Future<List<AnimeVideoSource>> getVideoSourcesForType(
    String episodeId,
    String type,
  ) async {
    if (!_adultAccessAllowed) return const [];
    if (currentSource == AnimeSource.anilist) {
      return _anilist.getVideoSourcesForType(episodeId, type);
    }

    final direct = await _legacyStreamProvider.getVideoSourcesForType(
      episodeId,
      type: type,
    );
    if (direct.isNotEmpty) {
      return direct;
    }

    return _provider.getVideoSources(episodeId);
  }

  Future<String> getGogoSlug(String animeTitle) async {
    return await _legacyStreamProvider.searchHiAnimeId(animeTitle) ?? '';
  }

  Future<String> getGogoSlugForType(String animeTitle, String type) async {
    return getGogoSlug(animeTitle);
  }

  Future<List<AnimeEpisode>> getGogoEpisodes(String sourceUrl) {
    return _legacyStreamProvider.getEpisodesByProviderId(sourceUrl);
  }

  bool get _adultAccessAllowed =>
      !{AnimeSource.hentaiHeaven, AnimeSource.hanime}.contains(currentSource) ||
      PrefsCache.getBool('adult_mode_enabled') == true;
}
