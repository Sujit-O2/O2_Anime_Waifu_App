import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:math';

import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/models/anime_models.dart';
import 'package:anime_waifu/core/di/service_locator.dart';
import 'package:anime_waifu/services/anime_media/anime_service.dart';
import 'package:anime_waifu/services/anime_media/episode_alert_service.dart';
import 'package:anime_waifu/services/anime_media/watchlist_service.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:anime_waifu/services/user_profile/dynamic_theme_service.dart';
import 'package:anime_waifu/services/utilities_core/download_service.dart';
import 'package:anime_waifu/widgets/anime_visual_effects.dart';
import 'package:anime_waifu/widgets/app_cached_image.dart';
import 'package:anime_waifu/widgets/premium_animations.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'anime_player_page.dart';
import 'character_database_page.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Main Anime browsing page — 4 servers, search, trending, visual effects.
/// #181: resolved from the DI container instead of using static state.
AnimeService get _anime => sl<AnimeService>();

class AnimeSectionPage extends StatefulWidget {
  const AnimeSectionPage({super.key});
  @override
  State<AnimeSectionPage> createState() => _AnimeSectionPageState();
}

class _AnimeSectionPageState extends State<AnimeSectionPage> {
  static const String _sourceKey = 'anime_section_source_v2';
  static const String _queryKey = 'anime_section_query_v2';

  final TextEditingController _searchController = TextEditingController();

  List<AnimeItem> _items = [];
  List<AnimeItem> _searchResults = [];
  Set<String> _favoriteIds = <String>{};
  Map<String, int> _favoriteGenres = <String, int>{};
  bool _loading = true;
  bool _loadingSearch = false;
  bool _showPopular = false;
  String _searchQuery = '';
  Timer? _debounce;

  // Daily recommendation
  AnimeItem? _dailyPick;

  // Server colors
  static const Map<AnimeSource, Color> _sourceColors = {
    AnimeSource.amvstrm: Colors.blueAccent,
    AnimeSource.anilist: Colors.deepPurple,
    AnimeSource.jikanPopular: Colors.amber,
    AnimeSource.hentaiHeaven: Colors.pinkAccent,
    AnimeSource.hanime: Colors.purpleAccent,
  };

  bool get _adultModeEnabled =>
      PrefsCache.getBool('adult_mode_enabled') == true;

  List<AnimeSource> get _visibleSources => AnimeSource.values.where((source) {
    final adultSource =
        source == AnimeSource.hentaiHeaven || source == AnimeSource.hanime;
    return !adultSource || _adultModeEnabled;
  }).toList();

  @override
  void initState() {
    super.initState();
    _restoreState();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _restoreState() async {
    final prefs = PrefsCache.instance;
    final savedSource = prefs.getString(_sourceKey);
    final savedQuery = prefs.getString(_queryKey) ?? '';

    for (final source in _visibleSources) {
      if (source.name == savedSource) {
        _anime.currentSource = source;
        break;
      }
    }
    if (!_visibleSources.contains(_anime.currentSource)) {
      _anime.currentSource = AnimeSource.anilist;
    }

    _searchQuery = savedQuery;
    _searchController.text = savedQuery;

    await _loadFavorites();
    await _loadContent();

    if (_searchQuery.trim().isNotEmpty) {
      await _performSearch(_searchQuery, persist: false);
    }
  }

  Future<void> _persistState() async {
    final prefs = PrefsCache.instance;
    await prefs.setString(_sourceKey, _anime.currentSource.name);
    await prefs.setString(_queryKey, _searchQuery);
  }

  Future<void> _loadFavorites() async {
    final watchlist = await WatchlistService.getAnimeWatchlist();
    if (!mounted) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _favoriteIds = watchlist.map((item) => item.id).toSet();
      _favoriteGenres = WatchlistService.genrePreferences(watchlist);
      _items = WatchlistService.rankByGenrePreferences<AnimeItem>(
        items: _items,
        genresOf: (anime) => anime.genres,
        preferences: _favoriteGenres,
      );
    });
  }

  Future<void> _loadContent() async {
    setState(() {
      _loading = true;
    });
    List<AnimeItem> results = <AnimeItem>[];
    try {
      results = _showPopular
          ? await _anime.getPopular(limit: 24)
          : await _anime.getTrending(limit: 24);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[AnimeSection] _loadContent failed: $e');
      results = <AnimeItem>[];
    }
    results = WatchlistService.rankByGenrePreferences<AnimeItem>(
      items: results,
      genresOf: (anime) => anime.genres,
      preferences: _favoriteGenres,
    );
    final dailyPick = results.isNotEmpty
        ? results[Random().nextInt(min(results.length, 6))]
        : null;
    if (!mounted) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _items = results;
      _dailyPick = dailyPick;
      _loading = false;
    });
  }

  Future<void> _performSearch(String value, {bool persist = true}) async {
    final query = value.trim();
    if (persist) {
      _searchQuery = value;
      await _persistState();
    }
    if (query.isEmpty) {
      if (!mounted) {
        return;
      }
      if (!mounted) return;
      setState(() {
        _searchResults = <AnimeItem>[];
        _loadingSearch = false;
      });
      return;
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _loadingSearch = true;
    });

    List<AnimeItem> results = <AnimeItem>[];
    try {
      results = await _anime.searchAnime(query, limit: 24);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[AnimeSection] _performSearch failed: $e');
      results = <AnimeItem>[];
    }

    if (!mounted) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _searchResults = results;
      _loadingSearch = false;
    });
  }

  Future<void> _refreshPage() async {
    await _loadFavorites();
    await _loadContent();
    if (_searchQuery.trim().isNotEmpty) {
      await _performSearch(_searchQuery, persist: false);
    }
  }

  Future<void> _switchSource(AnimeSource source) async {
    if (!_visibleSources.contains(source)) return;
    if (_anime.currentSource == source) {
      return;
    }
    HapticGate.run(HapticFeedback.selectionClick);
    _anime.currentSource = source;
    await _persistState();
    if (mounted) {
      setState(() {
        _dailyPick = null;
        _searchResults = <AnimeItem>[];
      });
    }
    await _loadContent();
    if (_searchQuery.trim().isNotEmpty) {
      await _performSearch(_searchQuery, persist: false);
    }
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    setState(() {
      _searchQuery = val;
    });
    _persistState();
    if (val.trim().isEmpty) {
      setState(() {
        _searchResults = <AnimeItem>[];
        _loadingSearch = false;
      });
      return;
    }
    setState(() {
      _loadingSearch = true;
    });
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      await _performSearch(val, persist: false);
    });
  }

  void _openAnimeDetail(AnimeItem anime) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _AnimeDetailPage(anime: anime)),
    ).then((_) => _loadFavorites());
  }

  Future<void> _toggleFavorite(AnimeItem anime) async {
    final isFavorite = _favoriteIds.contains(anime.id);
    HapticGate.run(HapticFeedback.mediumImpact);
    if (isFavorite) {
      await WatchlistService.removeAnime(anime.id);
      if (!mounted) {
        return;
      }
      if (!mounted) return;
      setState(() {
        _favoriteIds.remove(anime.id);
      });
      showUndoSnackbar(
        context,
        'Removed ${anime.title} from watchlist.',
        () async {
          await WatchlistService.addAnime(
            WatchlistItem(
              id: anime.id,
              title: anime.title,
              coverUrl: anime.coverUrl,
              type: 'anime',
              genres: anime.genres,
            ),
          );
          if (mounted) {
            await _loadFavorites();
          }
        },
      );
      await _loadFavorites();
    } else {
      await WatchlistService.addAnime(
        WatchlistItem(
          id: anime.id,
          title: anime.title,
          coverUrl: anime.coverUrl,
          type: 'anime',
          genres: anime.genres,
        ),
      );
      if (!mounted) {
        return;
      }
      if (!mounted) return;
      setState(() {
        _favoriteIds.add(anime.id);
      });
      showUndoSnackbar(context, 'Saved ${anime.title} to watchlist.', () async {
        await WatchlistService.removeAnime(anime.id);
        if (mounted) {
          await _loadFavorites();
        }
      });
      await _loadFavorites();
    }
  }

  String get _commentaryMood {
    if (_favoriteIds.length >= 8) {
      return 'achievement';
    }
    if (_searchQuery.trim().isNotEmpty || _items.length >= 12) {
      return 'motivated';
    }
    if (_items.isEmpty && !_loading) {
      return 'relaxed';
    }
    return 'neutral';
  }

  Widget _buildSourceChip(AnimeSource source, Color accent) {
    final isActive = _anime.currentSource == source;
    final color = _sourceColors[source] ?? accent;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => _switchSource(source),
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isActive
                ? color.withValues(alpha: 0.22)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isActive
                  ? color.withValues(alpha: 0.9)
                  : Colors.white.withValues(alpha: 0.08),
            ),
            boxShadow: isActive
                ? <BoxShadow>[
                    BoxShadow(
                      color: color.withValues(alpha: 0.26),
                      blurRadius: 18,
                      spreadRadius: -3,
                    ),
                  ]
                : null,
          ),
          child: Text(
            AnimeService.sourceDisplayName(source),
            style: GoogleFonts.outfit(
              color: isActive
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.60),
              fontSize: 12,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDailyPickCard(Color accent) {
    final dailyPick = _dailyPick;
    if (dailyPick == null) {
      return const SizedBox.shrink();
    }

    return GlassCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      glow: true,
      onTap: () => _openAnimeDetail(dailyPick),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: dailyPick.coverUrl.isNotEmpty
                ? AppCachedImage(
                    url: dailyPick.coverUrl,
                    width: 82,
                    height: 116,
                    fit: BoxFit.cover,
                  )
                : Container(
                    width: 82,
                    height: 116,
                    color: Colors.white.withValues(alpha: 0.08),
                    child: Icon(
                      Icons.movie_creation_outlined,
                      color: Colors.white.withValues(alpha: 0.54),
                    ),
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: accent.withValues(alpha: 0.18),
                    border: Border.all(color: accent.withValues(alpha: 0.45)),
                  ),
                  child: Text(
                    'Pick of the Day',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  dailyPick.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  dailyPick.description.isNotEmpty
                      ? dailyPick.description
                      : 'Freshly surfaced from your current source selection.',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _infoPill(
                      icon: Icons.star_rounded,
                      label: dailyPick.score > 0
                          ? dailyPick.score.toStringAsFixed(1)
                          : 'Unrated',
                      color: Colors.amber,
                    ),
                    _infoPill(
                      icon: Icons.movie_filter_rounded,
                      label: dailyPick.totalEpisodes > 0
                          ? '${dailyPick.totalEpisodes} eps'
                          : 'Episodes TBD',
                      color: accent,
                    ),
                    _infoPill(
                      icon: Icons.category_rounded,
                      label: dailyPick.genres.isNotEmpty
                          ? dailyPick.genres.first
                          : dailyPick.status,
                      color: V2Theme.secondaryColor,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoPill({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final isSearching = _searchQuery.trim().isNotEmpty;
    final displayItems = isSearching ? _searchResults : _items;
    final isLoading = isSearching ? _loadingSearch : _loading;
    final accent = _sourceColors[_anime.currentSource] ?? V2Theme.primaryColor;

    return Scaffold(
      backgroundColor: V2Theme.surfaceDark,
      body: RefreshIndicator(
        onRefresh: _refreshPage,
        color: accent,
        backgroundColor: V2Theme.surfaceDark,
        child: WaifuBackground(
          opacity: 0.08,
          tint: V2Theme.surfaceDark,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          if (Navigator.canPop(context))
                            IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Anime Universe',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Switch sources, save favorites, and refresh the latest picks.',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.54),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: accent.withValues(alpha: 0.18),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.42),
                              ),
                            ),
                            child: Text(
                              _anime.sourceName,
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      GlassCard(
                        margin: EdgeInsets.zero,
                        padding: const EdgeInsets.all(18),
                        glow: true,
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Curated for tonight',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.7,
                                      ),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    isSearching
                                        ? 'Your search lane is active.'
                                        : _favoriteGenres.isNotEmpty
                                        ? 'Ranked around genres in your saved titles.'
                                        : '${_showPopular ? 'Popular' : 'Trending'} shelves are loaded and ready.',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Open a title for details. Swipe a cover or double tap it to save it.',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.60,
                                      ),
                                      fontSize: 12,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            ProgressRing(
                              progress:
                                  ((displayItems.length).clamp(0, 24)) / 24,
                              foreground: accent,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    Icons.play_circle_fill_rounded,
                                    color: accent,
                                    size: 28,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${displayItems.length}',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Visible',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.54,
                                      ),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      WaifuCommentary(mood: _commentaryMood),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: StatCard(
                              title: _showPopular ? 'Popular' : 'Trending',
                              value: '${_items.length}',
                              icon: Icons.local_fire_department_rounded,
                              color: accent,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StatCard(
                              title: 'Watchlist',
                              value: '${_favoriteIds.length}',
                              icon: Icons.favorite_rounded,
                              color: tokens.glowColor,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: StatCard(
                              title: 'Sources',
                              value: '${_visibleSources.length}',
                              icon: Icons.hub_rounded,
                              color: V2Theme.secondaryColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StatCard(
                              title: 'Top Score',
                              value: _items.isNotEmpty && _items.first.score > 0
                                  ? (_items.isNotEmpty
                                        ? _items.first.score.toStringAsFixed(1)
                                        : '0.0')
                                  : '--',
                              icon: Icons.star_rounded,
                              color: Colors.amber,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // ── Server Selector Tabs with animated transitions ──
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    children: _visibleSources
                        .map((source) => _buildSourceChip(source, accent))
                        .toList(),
                  ),
                ),

                // ── Catalog mode ──
                if (!isSearching)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                    child: Row(
                      children: [
                        _catalogChip('Trending', !_showPopular, () {
                          if (!_showPopular) return;
                          setState(() => _showPopular = false);
                          _loadContent();
                        }),
                        const SizedBox(width: 8),
                        _catalogChip('Popular', _showPopular, () {
                          if (_showPopular) return;
                          setState(() => _showPopular = true);
                          _loadContent();
                        }),
                      ],
                    ),
                  ),

                // ── Search Bar ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: GlassCard(
                    margin: EdgeInsets.zero,
                    padding: const EdgeInsets.all(16),
                    child: V2SearchBar(
                      controller: _searchController,
                      hintText: 'Search anime across the current source...',
                      initialValue: _searchQuery,
                      onChanged: _onSearchChanged,
                    ),
                  ),
                ),

                // ── Daily Recommendation Banner ──
                if (_dailyPick != null && !isSearching && !isLoading)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                    child: AnimatedEntry(
                      index: 3,
                      child: _buildDailyPickCard(accent),
                    ),
                  ),

                // ── Section Title ──
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      isSearching
                          ? 'Search Results'
                          : _showPopular
                          ? 'Popular Anime'
                          : '🔥 Trending Now',
                      style: TextStyle(
                        color: Colors.grey.shade300,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),

                // ── Grid with Shimmer Loading + 3D Tilt + Parallax + Pull-to-Refresh ──
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final slide = Tween<Offset>(
                      begin: const Offset(0.05, 0),
                      end: Offset.zero,
                    ).animate(animation);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(position: slide, child: child),
                    );
                  },
                  child: isLoading
                      ? const Center(
                          key: ValueKey('shimmer'),
                          child: CircularProgressIndicator(),
                        )
                      : displayItems.isEmpty
                      ? EmptyState(
                          key: const ValueKey('empty'),
                          icon: isSearching
                              ? Icons.search_off_rounded
                              : Icons.live_tv_rounded,
                          title: isSearching
                              ? 'Nothing matched this search'
                              : 'No anime loaded yet',
                          subtitle: isSearching
                              ? 'Try a broader title, or switch sources for a different result pool.'
                              : 'Pull down to refresh and let Zero Two scout a fresh batch for you.',
                          buttonText: isSearching ? 'Clear Search' : 'Refresh',
                          onButtonPressed: () {
                            if (isSearching) {
                              _searchController.clear();
                              _onSearchChanged('');
                            } else {
                              _refreshPage();
                            }
                          },
                        )
                      : GridView.builder(
                          key: ValueKey(
                            'grid_${_anime.currentSource.name}_${_showPopular ? 'popular' : 'trending'}',
                          ),
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(12),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 160,
                                childAspectRatio: 0.52,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                              ),
                          itemCount: displayItems.length,
                          itemBuilder: (_, i) {
                            return TiltCard(
                              child: _AnimeTile(
                                anime: displayItems[i],
                                isFavorite: _favoriteIds.contains(
                                  displayItems[i].id,
                                ),
                                onTap: () => _openAnimeDetail(displayItems[i]),
                                onFavorite: () =>
                                    _toggleFavorite(displayItems[i]),
                                accentColor: accent,
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _catalogChip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: V2Theme.primaryColor.withValues(alpha: 0.28),
      backgroundColor: Colors.white.withValues(alpha: 0.06),
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.white70,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      side: BorderSide(
        color: selected
            ? V2Theme.primaryColor.withValues(alpha: 0.65)
            : Colors.white12,
      ),
    );
  }
}

// ──────────────────────── Anime Tile with Swipe-to-Favorite ────────────────────

class _AnimeTile extends StatelessWidget {
  final AnimeItem anime;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final Color accentColor;
  const _AnimeTile({
    required this.anime,
    required this.isFavorite,
    required this.onTap,
    required this.onFavorite,
    this.accentColor = Colors.deepPurple,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Dismissible(
      key: Key('anime_${anime.id}'),
      direction: DismissDirection.startToEnd,
      confirmDismiss: (_) async {
        onFavorite();
        return false;
      },
      background: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[
              tokens.glowColor.withValues(alpha: 0.32),
              accentColor.withValues(alpha: 0.16),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 16),
        child: Icon(Icons.favorite, color: tokens.glowColor, size: 28),
      ),
      child: GestureDetector(
        onTap: onTap,
        onDoubleTap: onFavorite,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Cover image with parallax shift
                    anime.coverUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: anime.coverUrl,
                            fit: BoxFit.cover,
                            memCacheWidth: 200,
                            placeholder: (_, _) =>
                                Container(color: Colors.grey.shade900),
                            errorWidget: (_, _, _) => Container(
                              color: Colors.grey.shade900,
                              child: const Icon(
                                Icons.broken_image,
                                color: Colors.grey,
                              ),
                            ),
                          )
                        : Container(
                            color: Colors.grey.shade900,
                            child: const Icon(Icons.movie, color: Colors.grey),
                          ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.08),
                              Colors.black.withValues(alpha: 0.62),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (isFavorite)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.glowColor.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Icon(
                            Icons.favorite_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ),
                    // Score badge
                    if (anime.score > 0)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star,
                                color: Colors.amber,
                                size: 12,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '${anime.score}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    // Episode count
                    if (anime.totalEpisodes > 0)
                      Positioned(
                        bottom: 4,
                        left: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${anime.totalEpisodes} ep',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 10,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (anime.genres.isNotEmpty)
                            Text(
                              anime.genres.take(2).join(' • '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          if (anime.status.isNotEmpty)
                            Text(
                              anime.status,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                color: accentColor.withValues(alpha: 0.95),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              anime.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────── Anime Detail Page with Glassmorphic Header ──────────

class _AnimeDetailPage extends StatefulWidget {
  final AnimeItem anime;
  const _AnimeDetailPage({required this.anime});
  @override
  State<_AnimeDetailPage> createState() => _AnimeDetailPageState();
}

class _AnimeDetailPageState extends State<_AnimeDetailPage> {
  List<AnimeEpisode> _episodes = [];
  bool _loading = true;
  bool _isFavorited = false;
  bool _isFollowed = false;
  String? _gogoSlug;
  ColorPalette _palette = ColorPalette.fallback();

  @override
  void initState() {
    super.initState();
    _loadEpisodes();
    _checkFavorite();
    _checkFollow();
    _extractColors();
  }

  Future<void> _extractColors() async {
    if (widget.anime.coverUrl.isNotEmpty) {
      final p = await DynamicThemeService.extractColors(widget.anime.coverUrl);
      if (mounted) setState(() => _palette = p);
    }
  }

  Future<void> _checkFavorite() async {
    _isFavorited = await WatchlistService.isAnimeFavorited(widget.anime.id);
    if (mounted) setState(() {});
  }

  Future<void> _toggleFavorite() async {
    if (_isFavorited) {
      await WatchlistService.removeAnime(widget.anime.id);
    } else {
      await WatchlistService.addAnime(
        WatchlistItem(
          id: widget.anime.id,
          title: widget.anime.title,
          coverUrl: widget.anime.coverUrl,
          type: 'anime',
          genres: widget.anime.genres,
        ),
      );
    }
    _isFavorited = !_isFavorited;
    if (mounted) setState(() {});
    // Show heart burst animation on favorite
    if (_isFavorited && mounted) {
      HeartBurstOverlay.show(context);
    }
  }

  Future<void> _checkFollow() async {
    final malId = int.tryParse(widget.anime.id);
    if (malId == null) return;
    _isFollowed = await EpisodeAlertService.isFollowed(malId);
    if (mounted) setState(() {});
  }

  Future<void> _toggleFollow() async {
    final malId = int.tryParse(widget.anime.id);
    if (malId == null) return;
    if (_isFollowed) {
      await EpisodeAlertService.unfollowAnime(malId);
    } else {
      await EpisodeAlertService.followAnime(
        FollowedAnime(
          malId: malId,
          title: widget.anime.title,
          coverUrl: widget.anime.coverUrl,
          lastKnownEpisode: widget.anime.totalEpisodes,
        ),
      );
    }
    _isFollowed = !_isFollowed;
    if (mounted) setState(() {});
  }

  void _showDownloadOptions() {
    if (_episodes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No episodes available to download'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _DownloadSheet(anime: widget.anime, episodes: _episodes),
    );
  }

  Future<void> _loadEpisodes() async {
    setState(() => _loading = true);
    _gogoSlug = await _anime.getGogoSlug(widget.anime.title);
    List<AnimeEpisode> eps = [];
    if (_gogoSlug != null) eps = await _anime.getGogoEpisodes(_gogoSlug!);
    if (eps.isEmpty) eps = await _anime.getEpisodes(widget.anime.id);
    _episodes = eps;
    if (mounted) setState(() => _loading = false);
  }

  void _playEpisode(AnimeEpisode ep) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AnimePlayerPage(
          animeTitle: widget.anime.title,
          episode: ep,
          animeId: widget.anime.id,
          animeCoverUrl: widget.anime.coverUrl,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final a = widget.anime;
    final accent = _palette.dominant;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Glassmorphic Hero Header ──
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: accent.withValues(alpha: 0.8),
            actions: [
              // ❤️ Favorite button
              IconButton(
                icon: Icon(
                  _isFavorited ? Icons.favorite : Icons.favorite_border,
                  color: _isFavorited ? tokens.glowColor : Colors.white,
                ),
                onPressed: _toggleFavorite,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (a.coverUrl.isNotEmpty)
                    AppCachedImage(
                      url: a.coverUrl,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  // Glassmorphic gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.3),
                          Colors.black.withValues(alpha: 0.95),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                  // Info overlay with glass effect
                  Positioned(
                    bottom: 12,
                    left: 12,
                    right: 12,
                    child: GlassContainer(
                      opacity: 0.12,
                      blur: 20,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            a.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              if (a.score > 0) ...[
                                const Icon(
                                  Icons.star,
                                  color: Colors.amber,
                                  size: 14,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${a.score}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
                              Text(
                                a.status,
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (a.totalEpisodes > 0) ...[
                                const SizedBox(width: 10),
                                Text(
                                  '${a.totalEpisodes} ep',
                                  style: TextStyle(
                                    color: Colors.grey.shade400,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (a.genres.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: a.genres
                                  .take(5)
                                  .map(
                                    (g) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: accent.withValues(alpha: 0.3),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        g,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Synopsis ──
          if (a.description.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  a.description,
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 13,
                    height: 1.5,
                  ),
                  maxLines: 6,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),

          // ── Action Buttons (Characters + Streak) ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CharacterDatabasePage(
                            animeId: a.id,
                            animeTitle: a.title,
                          ),
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.deepOrange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.deepOrange.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.people,
                              color: Colors.deepOrange,
                              size: 18,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Characters',
                              style: TextStyle(
                                color: Colors.deepOrange,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FutureBuilder<StreakInfo>(
                    future: StreakService.getStreak(),
                    builder: (_, snap) {
                      final streak = snap.data?.current ?? 0;
                      final badge = StreakService.streakBadge(streak);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.amber.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(badge, style: const TextStyle(fontSize: 16)),
                            const SizedBox(width: 4),
                            Text(
                              '$streak day streak',
                              style: const TextStyle(
                                color: Colors.amber,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // ── Follow + Download Buttons ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  // Follow for episode alerts
                  Expanded(
                    child: GestureDetector(
                      onTap: _toggleFollow,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _isFollowed
                              ? Colors.green.withValues(alpha: 0.2)
                              : Colors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _isFollowed
                                ? Colors.green.withValues(alpha: 0.4)
                                : Colors.blue.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _isFollowed
                                  ? Icons.notifications_active
                                  : Icons.notifications_none,
                              color: _isFollowed ? Colors.green : Colors.blue,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _isFollowed ? 'Following' : 'Follow',
                              style: TextStyle(
                                color: _isFollowed ? Colors.green : Colors.blue,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Download button
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _showDownloadOptions(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.green.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.download, color: Colors.green, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'Download',
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Episodes ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                'Episodes',
                style: TextStyle(
                  color: Colors.grey.shade200,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
          ),

          if (_loading)
            const SliverToBoxAdapter(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(color: Colors.deepPurple),
                ),
              ),
            )
          else if (_episodes.isEmpty)
            SliverToBoxAdapter(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Text(
                    'No episodes found.\nStreaming sources may be unavailable.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final ep = _episodes[index];
                return ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        '${ep.number}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  title: Text(
                    ep.title,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  subtitle: ep.isFiller
                      ? const Text(
                          'Filler',
                          style: TextStyle(color: Colors.orange, fontSize: 11),
                        )
                      : null,
                  trailing: Icon(
                    Icons.play_circle_fill,
                    color: accent,
                    size: 32,
                  ),
                  onTap: () => _playEpisode(ep),
                );
              }, childCount: _episodes.length),
            ),
        ],
      ),
    );
  }
}

// ──────────────────────── Download Sheet (real API) ──────────────────────────

class _DownloadSheet extends StatefulWidget {
  final AnimeItem anime;
  final List<AnimeEpisode> episodes;
  const _DownloadSheet({required this.anime, required this.episodes});
  @override
  State<_DownloadSheet> createState() => _DownloadSheetState();
}

class _DownloadSheetState extends State<_DownloadSheet> {
  final Map<String, _DlStatus> _status = {};

  Future<void> _downloadEp(AnimeEpisode ep) async {
    final key = ep.id;
    if (_status[key] == _DlStatus.downloading || _status[key] == _DlStatus.done)
      return;
    setState(() => _status[key] = _DlStatus.downloading);

    try {
      // Fetch the actual streaming URL for this episode
      final sources = await _anime.getVideoSources(ep.id);
      if (sources.isEmpty) {
        if (mounted) setState(() => _status[key] = _DlStatus.error);
        return;
      }

      // Pick best quality source
      String streamUrl = sources.first.url;
      for (final s in sources) {
        if (s.quality.contains('1080') || s.quality.contains('720')) {
          streamUrl = s.url;
          break;
        }
      }

      final result = await DownloadService.downloadAnimeEpisode(
        animeId: widget.anime.id,
        episodeId: ep.id,
        title: '${widget.anime.title} - Ep ${ep.number}',
        coverUrl: widget.anime.coverUrl,
        streamUrl: streamUrl,
        onProgress: (p) {
          // Could update progress UI here
        },
      );

      if (mounted) {
        setState(() {
          _status[key] = result != null ? _DlStatus.done : _DlStatus.error;
        });
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[AnimeSection] _downloadEp failed: $e');
      if (mounted) setState(() => _status[key] = _DlStatus.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.grey.shade700,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Text(
            'Download Episodes',
            style: TextStyle(
              color: Colors.grey.shade200,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.anime.title,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: widget.episodes.length,
              itemBuilder: (_, i) {
                final ep = widget.episodes[i];
                final st = _status[ep.id] ?? _DlStatus.idle;
                return ListTile(
                  dense: true,
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        '${ep.number}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  title: Text(
                    ep.title,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: _dlIcon(st),
                  onTap: st == _DlStatus.idle || st == _DlStatus.error
                      ? () => _downloadEp(ep)
                      : null,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _dlIcon(_DlStatus st) {
    switch (st) {
      case _DlStatus.idle:
        return const Icon(Icons.download, color: Colors.green, size: 22);
      case _DlStatus.downloading:
        return const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.green),
        );
      case _DlStatus.done:
        return const Icon(Icons.check_circle, color: Colors.green, size: 22);
      case _DlStatus.error:
        return const Icon(Icons.error, color: Colors.red, size: 22);
    }
  }
}

enum _DlStatus { idle, downloading, done, error }
