import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/anime_media/anime_service.dart';
import 'package:anime_waifu/services/anime_media/manga_service.dart';

/// Single source of truth for the media providers the app can talk to.
///
/// Pages that describe what O2-WAIFU supports (About, Features, Data & Privacy)
/// read from here so new providers only need to be added to their service enums
/// instead of being re-typed on every screen.
class MediaSourceCatalog {
  const MediaSourceCatalog._();

  static const Set<AnimeSource> _adultAnimeSources = {
    AnimeSource.hentaiHeaven,
    AnimeSource.hanime,
  };

  static const Set<MangaSource> _adultMangaSources = {
    MangaSource.nhentai,
    MangaSource.hmanga,
  };

  static bool get adultModeEnabled =>
      PrefsCache.getBool('adult_mode_enabled') == true;

  /// Every anime provider currently wired into [AnimeService], gated by the
  /// user's Adult Mode preference.
  static List<String> get animeSources {
    return AnimeSource.values
        .where(
          (source) => adultModeEnabled || !_adultAnimeSources.contains(source),
        )
        .map(AnimeService.sourceDisplayName)
        .toList(growable: false);
  }

  /// Curated manga providers shown in the browse categories, in enum order.
  static List<String> get mangaSources {
    final active = <MangaSource>{};
    for (final sources in kCategorySources.values) {
      active.addAll(sources);
    }
    return MangaSource.values
        .where(active.contains)
        .where(
          (source) => adultModeEnabled || !_adultMangaSources.contains(source),
        )
        .map(MangaService.sourceDisplayName)
        .toList(growable: false);
  }

  static String get animeSummary => animeSources.join(' • ');

  static String get mangaSummary => mangaSources.join(' • ');
}
