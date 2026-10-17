import 'package:anime_waifu/models/anime_models.dart';
import 'package:anime_waifu/services/anime_providers/amvstrm_provider.dart';
import 'package:anime_waifu/services/anime_providers/anilist_provider.dart';
import 'package:anime_waifu/services/anime_providers/anime_provider.dart';
import 'package:anime_waifu/services/anime_providers/hianime_provider.dart';

enum AnimeSource { amvstrm, anilist, jikanPopular }

/// Facade over the anime providers.
///
/// #181: this used to expose a mutable `static currentSource`, which made the
/// selected provider global hidden state that tests could not isolate. It is
/// now a normal instance service — obtain it through the DI container
/// (`sl<AnimeService>()`) or construct your own for tests.
class AnimeService {
  AnimeService({
    AnimeSource initialSource = AnimeSource.anilist,
    AmvstrmProvider? amvstrm,
    AniListProvider? anilist,
    HiAnimeProvider? legacyStreamProvider,
  }) : currentSource = initialSource,
       _amvstrm = amvstrm ?? AmvstrmProvider(),
       _anilist = anilist ?? AniListProvider(),
       _legacyStreamProvider = legacyStreamProvider ?? HiAnimeProvider();

  final AmvstrmProvider _amvstrm;
  final AniListProvider _anilist;
  final HiAnimeProvider _legacyStreamProvider;

  /// Currently selected content source.
  AnimeSource currentSource;

  Map<AnimeSource, AnimeProvider> get _providers => {
    AnimeSource.amvstrm: _amvstrm,
    AnimeSource.anilist: _anilist,
    // HiAnimeProvider uses Jikan for its catalog and resolves stream episodes
    // through its own fallback hosts.
    AnimeSource.jikanPopular: _legacyStreamProvider,
  };

  AnimeProvider get _provider => _providers[currentSource]!;

  String get sourceName => _provider.name;

  static String sourceDisplayName(AnimeSource source) {
    switch (source) {
      case AnimeSource.amvstrm:
        return 'Stream Auto';
      case AnimeSource.anilist:
        return 'AniList';
      case AnimeSource.jikanPopular:
        return 'Jikan';
    }
  }

  Future<List<AnimeItem>> searchAnime(String title, {int limit = 24}) {
    return _provider.searchAnime(title, limit: limit);
  }

  Future<List<AnimeItem>> getTrending({int limit = 24}) {
    return _provider.getTrending(limit: limit);
  }

  Future<List<AnimeItem>> getPopular({int limit = 24}) {
    return _provider.getPopular(limit: limit);
  }

  Future<List<AnimeEpisode>> getEpisodes(String animeId) {
    return _provider.getEpisodes(animeId);
  }

  Future<List<AnimeVideoSource>> getVideoSources(String episodeId) {
    return _provider.getVideoSources(episodeId);
  }

  Future<List<AnimeVideoSource>> getVideoSourcesForType(
    String episodeId,
    String type,
  ) async {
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
}
