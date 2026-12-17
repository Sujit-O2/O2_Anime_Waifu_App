import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/services/anime_media/manga_service.dart';
import 'package:anime_waifu/services/anime_media/manga_reading_history_service.dart';
import 'package:anime_waifu/services/anime_media/watchlist_service.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:google_fonts/google_fonts.dart';

import 'manga_detail_page.dart';
import 'manga_reader_page.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Genre maps per source
// ─────────────────────────────────────────────────────────────────────────────

const _mdxGenres = <String, String>{
  '🔥 Action': '391b0423-d847-456f-aff0-8b0cfc03066b',
  '💕 Romance': '423e2eae-a7a2-4a8b-ac03-a8351462d71d',
  '😂 Comedy': '4d32cc48-9f00-4cca-9b5a-a56702952269',
  '🧙 Fantasy': 'cdc58593-87dd-415e-bbc0-2ec27bf404cc',
  '🚀 Sci-Fi': '256c8bd9-4904-4360-bf4f-508a76d67183',
  '🎭 Drama': 'b9af3a63-f058-46de-a9a0-e0c13906197a',
  '🗡️ Adventure': '87cc87cd-a395-47af-b27a-93258283bbc6',
  '😱 Horror': 'cdad7e68-1419-41dd-bdce-27753074a640',
  '🔮 Supernatural': 'eabc5b4c-6aff-42f3-b657-3e90cbd00b75',
  '🏫 School': 'caaa44eb-cd40-4177-b930-79d3ef2bbe87',
  '🌸 Harem': 'aafb99c1-7f60-43fa-b75f-fc9502ce29c7',
  '⚔️ Historical': '33771934-028e-4cb3-8744-691e866a923e',
  '🏃 Sports': '69964a64-2f90-4d33-beeb-f3ed2875eb4c',
  '💻 Slice of Life': 'e5301a23-ebd9-49dd-a0cb-2add944c7fe9',
  '🔞 Ecchi': '2d1f5d56-a1e5-4d0d-a961-2193588b08ec',
};

const _comickGenres = <String, String>{
  '🔥 Action': '1',
  '💕 Romance': '17',
  '😂 Comedy': '3',
  '🧙 Fantasy': '7',
  '🚀 Sci-Fi': '30',
  '🎭 Drama': '6',
  '🗡️ Adventure': '2',
  '😱 Horror': '10',
  '🔮 Supernatural': '38',
  '🏫 School': '22',
  '🌸 Harem': '8',
  '⚔️ Historical': '9',
  '🏃 Sports': '37',
  '💻 Slice of Life': '34',
  '🔞 Ecchi': '46',
  '🔞 Adult': '47',
};

const _mangaPillGenres = <String, String>{
  '🔥 Action': 'Action',
  '💕 Romance': 'Romance',
  '😂 Comedy': 'Comedy',
  '🧙 Fantasy': 'Fantasy',
  '🚀 Sci-Fi': 'Sci-Fi',
  '🎭 Drama': 'Drama',
  '🗡️ Adventure': 'Adventure',
  '😱 Horror': 'Horror',
  '🔮 Supernatural': 'Supernatural',
  '🏫 School': 'School',
  '🌸 Harem': 'Harem',
  '⚔️ Historical': 'Historical',
  '🏃 Sports': 'Sports',
  '💻 Slice of Life': 'Slice of Life',
};

const _nhentaiGenres = <String, String>{
  '🇺🇸 English': 'language:english',
  '🇯🇵 Japanese': 'language:japanese',
  '🇰🇷 Korean': 'language:korean',
  '💕 Romance': 'tag:romance',
  '🍦 Vanilla': 'tag:vanilla',
  '🔓 Uncensored': 'tag:uncensored',
  '💔 NTR': 'tag:netorare',
  '🎨 Full Color': 'tag:full color',
  '📕 Doujinshi': 'tag:doujinshi',
  '🔞 Hentai': 'tag:hentai',
};

const _hmangaGenres = <String, String>{
  '🇺🇸 English': 'language:english',
  '🇯🇵 Japanese': 'language:japanese',
  '📚 Doujinshi': 'doujinshi',
  '🎨 Artist': 'artist',
};

Map<String, String> _genresFor(MangaSource source) {
  switch (source) {
    case MangaSource.dex:
      return _mdxGenres;
    case MangaSource.comick:
      return _comickGenres;
    case MangaSource.mangapill:
      return _mangaPillGenres;
    case MangaSource.mangafire:
    case MangaSource.mangabuddy:
    case MangaSource.mangago:
      return const {};
    case MangaSource.nhentai:
      return _nhentaiGenres;
    case MangaSource.hmanga:
      return _hmangaGenres;
    default:
      return const {};
  }
}

Color _srcColor(MangaSource source) {
  switch (source) {
    case MangaSource.dex:
      return const Color(0xFFFF6740);
    case MangaSource.comick:
      return const Color(0xFF3EB8FF);
    case MangaSource.mangapill:
      return const Color(0xFFFFB84D);
    case MangaSource.mangafire:
      return const Color(0xFFEE4D6A);
    case MangaSource.mangabuddy:
      return const Color(0xFF7C5CFC);
    case MangaSource.mangago:
      return const Color(0xFF42A5F5);
    case MangaSource.nhentai:
      return const Color(0xFFFF3B72);
    case MangaSource.hmanga:
      return const Color(0xFFFF9F43);
    default:
      return const Color(0xFF7B61FF);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Category visual theme
// ─────────────────────────────────────────────────────────────────────────────

class _CatTheme {
  final Color primary;
  final Color secondary;
  final Color accent;
  final List<Color> bgGradient;
  final List<Color> heroGradient;
  final String titleText;
  final String subtitle;
  final String emoji;
  final bool isAdult;

  const _CatTheme({
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.bgGradient,
    required this.heroGradient,
    required this.titleText,
    required this.subtitle,
    required this.emoji,
    this.isAdult = false,
  });
}

const Map<MangaCategory, _CatTheme> _catThemes = {
  MangaCategory.manga: _CatTheme(
    primary: Color(0xFFFF6740),
    secondary: Color(0xFFAA52FF),
    accent: Color(0xFFFFB347),
    bgGradient: [Color(0xFF0C0015), Color(0xFF110018), Color(0xFF0A000E)],
    heroGradient: [Color(0xFFFF6740), Color(0xFFAA52FF)],
    titleText: 'Manga',
    subtitle: 'Japanese comics from top sources',
    emoji: '📖',
    isAdult: false,
  ),
  MangaCategory.manhwa: _CatTheme(
    primary: Color(0xFFFF80AB),
    secondary: Color(0xFF7B61FF),
    accent: Color(0xFFFFD6E7),
    bgGradient: [Color(0xFF0A0015), Color(0xFF100018), Color(0xFF08000F)],
    heroGradient: [Color(0xFFFF80AB), Color(0xFF7B61FF)],
    titleText: 'Manhwa',
    subtitle: 'Korean webtoons & manhwa',
    emoji: '🌸',
    isAdult: false,
  ),
  MangaCategory.adult: _CatTheme(
    primary: Color(0xFFE91E63),
    secondary: Color(0xFFFF1744),
    accent: Color(0xFFFF80AB),
    bgGradient: [Color(0xFF1A0008), Color(0xFF200010), Color(0xFF150006)],
    heroGradient: [Color(0xFFE91E63), Color(0xFF880E4F)],
    titleText: 'Adult',
    subtitle: 'Explicit content · 18+ only',
    emoji: '🔞',
    isAdult: true,
  ),
  MangaCategory.adultManhwa: _CatTheme(
    primary: Color(0xFFFF5C8A),
    secondary: Color(0xFF9C27B0),
    accent: Color(0xFFFFB0C8),
    bgGradient: [Color(0xFF16000D), Color(0xFF1D0018), Color(0xFF11000F)],
    heroGradient: [Color(0xFFFF5C8A), Color(0xFF9C27B0)],
    titleText: 'Adult Manhwa',
    subtitle: 'Korean mature webtoons · Adult Mode',
    emoji: '🌶️',
    isAdult: true,
  ),
};

// ─────────────────────────────────────────────────────────────────────────────
// MangaSectionPage — 4-tab cinematic universe page
// ─────────────────────────────────────────────────────────────────────────────

class MangaSectionPage extends StatefulWidget {
  const MangaSectionPage({super.key});

  @override
  State<MangaSectionPage> createState() => _MangaSectionPageState();
}

class _MangaSectionPageState extends State<MangaSectionPage>
    with TickerProviderStateMixin {
  late final TabController _tabController;
  late final AnimationController _bgAnim;
  late final AnimationController _pulseCtrl;
  late final List<MangaCategory> _tabs;

  final bool _adultEnabled =
      PrefsCache.instance.getBool('adult_mode_enabled') ?? false;

  Set<String> _favoriteIds = {};
  Map<String, int> _favoriteGenres = <String, int>{};

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('manga_section'));

    _tabs = [
      MangaCategory.manga,
      MangaCategory.manhwa,
      if (_adultEnabled) MangaCategory.adult,
      if (_adultEnabled) MangaCategory.adultManhwa,
    ];

    _tabController = TabController(length: _tabs.length, vsync: this)
      ..addListener(() {
        if (mounted) setState(() {});
      });

    _bgAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _loadFavorites();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _bgAnim.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    final watchlist = await WatchlistService.getMangaWatchlist();
    if (!mounted) return;
    setState(() {
      _favoriteIds = watchlist.map((i) => i.id).toSet();
      _favoriteGenres = WatchlistService.genrePreferences(watchlist);
    });
  }

  Future<void> _toggleFavorite(MangaItem manga) async {
    HapticGate.run(HapticFeedback.mediumImpact);
    final saved = _favoriteIds.contains(manga.id);
    if (saved) {
      await WatchlistService.removeManga(manga.id);
      if (!mounted) return;
      setState(() => _favoriteIds.remove(manga.id));
      showUndoSnackbar(context, 'Removed ${manga.title} from shelf.', () async {
        await WatchlistService.addManga(
          WatchlistItem(
            id: manga.id,
            title: manga.title,
            coverUrl: manga.coverUrl ?? '',
            type: 'manga',
            genres: manga.tags,
          ),
        );
        if (mounted) await _loadFavorites();
      });
      await _loadFavorites();
    } else {
      await WatchlistService.addManga(
        WatchlistItem(
          id: manga.id,
          title: manga.title,
          coverUrl: manga.coverUrl ?? '',
          type: 'manga',
          genres: manga.tags,
        ),
      );
      if (!mounted) return;
      setState(() => _favoriteIds.add(manga.id));
      showUndoSnackbar(context, 'Saved ${manga.title} to shelf.', () async {
        await WatchlistService.removeManga(manga.id);
        if (mounted) await _loadFavorites();
      });
      await _loadFavorites();
    }
  }

  MangaCategory get _currentCat => _tabs[_tabController.index];
  _CatTheme get _ct => _catThemes[_currentCat]!;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _tabController,
      builder: (context, _) {
        final ct = _ct;
        return Scaffold(
          backgroundColor: ct.bgGradient.first,
          body: Stack(
            children: [
              // Animated background orbs
              Positioned.fill(
                child: _AnimatedBg(anim: _bgAnim, ct: ct),
              ),
              // Content
              SafeArea(child: _buildContent(ct)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContent(_CatTheme ct) {
    return Column(
      children: [
        _buildAppBar(ct),
        const SizedBox(height: 12),
        _buildTabBar(ct),
        const SizedBox(height: 4),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            physics: const BouncingScrollPhysics(),
            children: _tabs
                .map(
                  (cat) => _MangaTabBody(
                    category: cat,
                    ct: _catThemes[cat]!,
                    favoriteIds: _favoriteIds,
                    favoriteGenres: _favoriteGenres,
                    onToggleFavorite: _toggleFavorite,
                    pulseCtrl: _pulseCtrl,
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildAppBar(_CatTheme ct) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          // Back
          _GlassButton(
            onTap: () => Navigator.pop(context),
            color: ct.primary,
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: ct.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: 14),
          // Titles
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShaderMask(
                  shaderCallback: (b) => LinearGradient(
                    colors: [ct.primary, ct.secondary],
                  ).createShader(b),
                  child: Text(
                    'Manga Universe',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                Text(
                  'Manga · Manhwa${_adultEnabled ? ' · Adult' : ''}',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          // Shelf badge
          _ShelfBadge(count: _favoriteIds.length, color: ct.primary),
        ],
      ),
    );
  }

  Widget _buildTabBar(_CatTheme ct) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          padding: const EdgeInsets.all(5),
          indicator: BoxDecoration(
            gradient: LinearGradient(
              colors: [_ct.primary, _ct.secondary],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: _ct.primary.withValues(alpha: 0.45),
                blurRadius: 14,
                spreadRadius: 0,
              ),
            ],
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelPadding: const EdgeInsets.symmetric(horizontal: 20),
          labelStyle: GoogleFonts.outfit(
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
          unselectedLabelStyle: GoogleFonts.outfit(
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.45),
          tabs: _tabs.map((cat) {
            final theme = _catThemes[cat]!;
            return Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(theme.emoji, style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 6),
                  Text(theme.titleText),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _MangaTabBody — one per category, keeps state alive via mixin
// ─────────────────────────────────────────────────────────────────────────────

class _MangaTabBody extends StatefulWidget {
  final MangaCategory category;
  final _CatTheme ct;
  final Set<String> favoriteIds;
  final Map<String, int> favoriteGenres;
  final Future<void> Function(MangaItem) onToggleFavorite;
  final AnimationController pulseCtrl;

  const _MangaTabBody({
    required this.category,
    required this.ct,
    required this.favoriteIds,
    required this.favoriteGenres,
    required this.onToggleFavorite,
    required this.pulseCtrl,
  });

  @override
  State<_MangaTabBody> createState() => _MangaTabBodyState();
}

class _MangaTabBodyState extends State<_MangaTabBody>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static const int _pageSize = 24;

  late List<MangaSource> _sources;
  late MangaSource _activeSource;

  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;

  List<MangaItem> _trending = [];
  List<MangaItem> _searchRes = [];
  List<MangaItem> _genreRes = [];

  bool _loadingTrending = true;
  bool _loadingSearch = false;
  bool _loadingGenre = false;
  bool _loadingMore = false;

  String _searchQuery = '';
  String? _selectedGenreId;
  String? _selectedGenreName;

  int _trendingOffset = 0;
  bool _hasMoreTrending = true;
  bool _hasMoreSearch = true;
  bool _hasMoreGenre = true;
  int _searchToken = 0;
  List<MangaReadingEntry> _recentReads = [];

  @override
  void initState() {
    super.initState();
    _sources = kCategorySources[widget.category] ?? [];
    _activeSource = _sources.isNotEmpty ? _sources.first : MangaSource.dex;
    _loadRecentReads();
    _loadTrending();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Data fetchers ──────────────────────────────────────────────────────────

  Future<void> _loadRecentReads() async {
    try {
      final entries = await MangaReadingHistoryService.getRecent();
      if (!mounted) return;
      final visibleSources = _sources.toSet();
      setState(
        () => _recentReads = entries
            .where((entry) => visibleSources.contains(entry.source))
            .toList(),
      );
    } catch (e, st) {
      AppLogger.warn('_MangaTabBody', 'recent reads unavailable: $e', e, st);
    }
  }

  Future<void> _loadTrending() async {
    if (!mounted) return;
    setState(() {
      _loadingTrending = true;
      _trending = [];
      _trendingOffset = 0;
      _hasMoreTrending = true;
      _loadingMore = false;
    });
    final source = _activeSource;
    List<MangaItem> results = [];
    try {
      results = _applyCategorySafety(
        await MangaService.getTrending(
          limit: _pageSize,
          offset: 0,
          source: source,
          category: widget.category,
        ),
      );
    } catch (e, st) {
      AppLogger.error('_MangaTabBody', '_loadTrending', e, st);
    }
    if (mounted && source == _activeSource) {
      setState(() {
        _trending = results;
        _loadingTrending = false;
        _trendingOffset = results.length;
        _hasMoreTrending = results.length >= _pageSize;
      });
    }
  }

  List<MangaItem> _applyCategorySafety(List<MangaItem> items) {
    bool isAdult(MangaItem item) => const {
      'adult',
      'erotica',
      'pornographic',
    }.contains(item.contentRating.toLowerCase());

    return items
        .where((item) => widget.ct.isAdult ? isAdult(item) : !isAdult(item))
        .toList();
  }

  Future<void> _refresh() async {
    if (_searchQuery.isNotEmpty) {
      final token = ++_searchToken;
      setState(() => _loadingSearch = true);
      await _performSearch(_searchQuery, token);
      return;
    }
    if (_selectedGenreId case final String id) {
      final name = _selectedGenreName ?? id;
      await _selectGenre(id, name);
      return;
    }
    await _loadTrending();
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    final query = _searchQuery;
    final genreId = _selectedGenreId;
    setState(() => _loadingMore = true);
    final source = _activeSource;
    List<MangaItem> results = [];
    try {
      if (query.isNotEmpty) {
        results = _applyCategorySafety(
          await MangaService.searchManga(
            query,
            limit: _pageSize,
            offset: _searchRes.length,
            source: source,
            category: widget.category,
          ),
        );
      } else if (genreId case final String id) {
        results = _applyCategorySafety(
          await MangaService.getByTag(
            id,
            limit: _pageSize,
            offset: _genreRes.length,
            source: source,
            category: widget.category,
          ),
        );
      } else {
        results = _applyCategorySafety(
          await MangaService.getTrending(
            limit: _pageSize,
            offset: _trendingOffset,
            source: source,
            category: widget.category,
          ),
        );
      }
    } catch (e, st) {
      AppLogger.error('_MangaTabBody', '_loadMore', e, st);
    }
    if (mounted) {
      setState(() {
        _loadingMore = false;
        if (source != _activeSource ||
            query != _searchQuery ||
            genreId != _selectedGenreId) {
          return;
        }
        if (query.isNotEmpty) {
          _searchRes.addAll(results);
          _hasMoreSearch = results.length >= _pageSize;
        } else if (genreId != null) {
          _genreRes.addAll(results);
          _hasMoreGenre = results.length >= _pageSize;
        } else {
          _trending.addAll(results);
          _trendingOffset += results.length;
          _hasMoreTrending = results.length >= _pageSize;
        }
      });
    }
  }

  static String _cleanGenreWord(String raw) {
    return raw
        .replaceAll(
          RegExp(
            r'[\u{1F300}-\u{1F9FF}]|[\u{2600}-\u{26FF}]|[\u{2700}-\u{27BF}]',
            unicode: true,
          ),
          '',
        )
        .replaceAll(RegExp(r'[^a-zA-Z0-9 ]'), '')
        .trim()
        .toLowerCase();
  }

  Future<void> _performSearch(String val, int token) async {
    final source = _activeSource;
    if (val.isEmpty) {
      if (mounted) {
        setState(() {
          _searchRes = [];
          _loadingSearch = false;
        });
      }
      return;
    }
    List<MangaItem> results = [];
    try {
      results = _applyCategorySafety(
        await MangaService.searchManga(
          val,
          limit: _pageSize,
          offset: 0,
          source: source,
          category: widget.category,
        ),
      );
    } catch (e, st) {
      AppLogger.error('_MangaTabBody', '_performSearch', e, st);
    }
    if (mounted && token == _searchToken && source == _activeSource) {
      setState(() {
        _searchRes = results;
        _loadingSearch = false;
        _hasMoreSearch = results.length >= _pageSize;
      });
    }
  }

  Future<void> _selectGenre(String id, String name) async {
    _debounce?.cancel();
    _searchToken++;
    _searchCtrl.clear();
    setState(() {
      _selectedGenreId = id;
      _selectedGenreName = name;
      _searchQuery = '';
      _searchRes = [];
      _loadingGenre = true;
      _genreRes = [];
      _hasMoreGenre = true;
    });
    final source = _activeSource;
    final cleanName = _cleanGenreWord(name);
    List<MangaItem> results = [];
    try {
      // 1. Try provider getByTag
      results = _applyCategorySafety(
        await MangaService.getByTag(
          id,
          limit: _pageSize,
          offset: 0,
          source: source,
          category: widget.category,
        ),
      );

      // 2. Fallback: search genre keyword on provider
      if (results.isEmpty && cleanName.isNotEmpty) {
        results = _applyCategorySafety(
          await MangaService.searchManga(
            cleanName,
            limit: _pageSize,
            offset: 0,
            source: source,
            category: widget.category,
          ),
        );
      }
    } catch (e, st) {
      AppLogger.error('_MangaTabBody', '_selectGenre', e, st);
    }
    if (mounted && source == _activeSource && _selectedGenreId == id) {
      setState(() {
        _genreRes = results;
        _loadingGenre = false;
        _hasMoreGenre = results.length >= _pageSize;
      });
    }
  }

  void _clearGenre() => setState(() {
    _selectedGenreId = null;
    _selectedGenreName = null;
    _genreRes = [];
    _loadingGenre = false;
    _hasMoreGenre = true;
  });

  void _switchSource(MangaSource src) {
    if (_activeSource == src) return;
    if (src == MangaSource.mangafire) {
      HapticGate.run(HapticFeedback.selectionClick);
      final type = widget.category == MangaCategory.manhwa ? 'manhwa' : 'manga';
      unawaited(
        Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => _MangaFireBrowserPage(
              category: widget.category,
              initialUrl: Uri.https('mangafire.to', '/browse', {'types': type}),
            ),
          ),
        ),
      );
      return;
    }
    _debounce?.cancel();
    HapticGate.run(HapticFeedback.selectionClick);
    setState(() {
      _searchToken++;
      _activeSource = src;
      _searchCtrl.clear();
      _searchQuery = '';
      _searchRes = [];
      _loadingSearch = false;
      _hasMoreSearch = true;
      _loadingGenre = false;
      _selectedGenreId = null;
      _selectedGenreName = null;
      _genreRes = [];
    });
    _loadTrending();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  List<MangaItem> get _activeItems {
    List<MangaItem> base;
    if (_searchQuery.isNotEmpty) {
      base = _searchRes;
    } else if (_selectedGenreId != null) {
      // An empty provider response is a real empty state, not a request to
      // show unrelated trending titles.
      base = _genreRes;
    } else {
      base = _trending;
    }
    return WatchlistService.rankByGenrePreferences<MangaItem>(
      items: base,
      genresOf: (manga) => manga.tags,
      preferences: widget.favoriteGenres,
    );
  }

  bool get _hasMore => _searchQuery.isNotEmpty
      ? _hasMoreSearch
      : _selectedGenreId != null
      ? _hasMoreGenre
      : _hasMoreTrending;

  Map<String, String> get _genres => _genresFor(_activeSource);

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n is ScrollEndNotification &&
            n.metrics.extentAfter < 300 &&
            _searchQuery.isEmpty &&
            _selectedGenreName == null) {
          _loadMore();
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: _refresh,
        color: widget.ct.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(child: _buildHeroHeader()),
            SliverToBoxAdapter(child: _buildSourceRow()),
            SliverToBoxAdapter(child: _buildSearchBar()),
            SliverToBoxAdapter(child: _buildGenreChips()),
            SliverToBoxAdapter(child: _buildRecentShelf()),
            ..._buildGridSlivers(),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  // ── Hero header ────────────────────────────────────────────────────────────

  Widget _buildHeroHeader() {
    final ct = widget.ct;
    if (ct.isAdult) return _buildAdultHero(ct);
    return _buildStandardHero(ct);
  }

  Widget _buildStandardHero(_CatTheme ct) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  ct.primary.withValues(alpha: 0.14),
                  ct.secondary.withValues(alpha: 0.07),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: ct.primary.withValues(alpha: 0.22),
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                // Icon orb
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [ct.primary, ct.secondary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: ct.primary.withValues(alpha: 0.5),
                        blurRadius: 18,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(ct.emoji, style: const TextStyle(fontSize: 26)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShaderMask(
                        shaderCallback: (b) => LinearGradient(
                          colors: [ct.primary, ct.accent],
                        ).createShader(b),
                        child: Text(
                          ct.titleText,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        ct.subtitle,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 12,
                        ),
                      ),
                      if (widget.favoriteGenres.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Taste-ranked from your saved genres: $_favoriteGenreSummary',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            color: ct.accent.withValues(alpha: 0.8),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Stats pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: ct.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: ct.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_activeItems.length}',
                        style: GoogleFonts.outfit(
                          color: ct.primary,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'titles',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.4),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String get _favoriteGenreSummary {
    final entries = widget.favoriteGenres.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(2).map((entry) => entry.key).join(' · ');
  }

  Widget _buildAdultHero(_CatTheme ct) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE91E63), Color(0xFF880E4F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ).scale(0.18),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFFE91E63).withValues(alpha: 0.45),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE91E63).withValues(alpha: 0.18),
                  blurRadius: 30,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Row(
              children: [
                // Pulsing 18+ badge
                AnimatedBuilder(
                  animation: widget.pulseCtrl,
                  builder: (_, _a) => Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE91E63), Color(0xFFB71C1C)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE91E63).withValues(
                            alpha: 0.3 + 0.35 * widget.pulseCtrl.value,
                          ),
                          blurRadius: 16 + 12 * widget.pulseCtrl.value,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        '18+',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Adult Section',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          shadows: [
                            Shadow(
                              color: const Color(
                                0xFFE91E63,
                              ).withValues(alpha: 0.6),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        ct.subtitle,
                        style: GoogleFonts.outfit(
                          color: const Color(
                            0xFFFF80AB,
                          ).withValues(alpha: 0.75),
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
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE91E63), Color(0xFF880E4F)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE91E63).withValues(alpha: 0.4),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_activeItems.length}',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'titles',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Source row ─────────────────────────────────────────────────────────────

  Widget _buildSourceRow() {
    if (_sources.isEmpty) {
      // No configured sources for this category: keep the same reserved
      // height as the chip row so the layout below never jumps, and say so
      // instead of silently collapsing away.
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: SizedBox(
          height: 42,
          child: Center(
            child: Text(
              'No sources available for this category yet',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.35),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: SizedBox(
        height: 42,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: _sources.map((src) {
            final isActive = _activeSource == src;
            final color = _srcColor(src);
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => _switchSource(src),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    gradient: isActive
                        ? LinearGradient(
                            colors: [
                              color.withValues(alpha: 0.32),
                              color.withValues(alpha: 0.15),
                            ],
                          )
                        : null,
                    color: isActive
                        ? null
                        : Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: isActive
                          ? color.withValues(alpha: 0.55)
                          : Colors.white.withValues(alpha: 0.09),
                      width: isActive ? 1.5 : 1,
                    ),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: color.withValues(alpha: 0.28),
                              blurRadius: 12,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    MangaService.sourceDisplayName(src),
                    style: GoogleFonts.outfit(
                      color: isActive
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.55),
                      fontSize: 12,
                      fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ── Search bar ─────────────────────────────────────────────────────────────

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    final query = value.trim();
    final token = ++_searchToken;
    setState(() {
      _searchQuery = query;
      _searchRes = [];
      _loadingSearch = query.isNotEmpty;
      _hasMoreSearch = true;
      _selectedGenreId = null;
      _selectedGenreName = null;
      _genreRes = [];
      _loadingGenre = false;
    });
    if (query.isEmpty) return;
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _performSearch(query, token);
    });
  }

  void _submitSearch(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.isEmpty) return;
    final token = ++_searchToken;
    setState(() {
      _searchQuery = query;
      _searchRes = [];
      _loadingSearch = true;
      _hasMoreSearch = true;
      _selectedGenreId = null;
      _selectedGenreName = null;
      _genreRes = [];
      _loadingGenre = false;
    });
    _performSearch(query, token);
  }

  Widget _buildSearchBar() {
    final ct = widget.ct;
    final accent = ct.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: TextField(
            controller: _searchCtrl,
            textInputAction: TextInputAction.search,
            onSubmitted: _submitSearch,
            style: GoogleFonts.outfit(color: Colors.white, fontSize: 15),
            cursorColor: accent,
            decoration: InputDecoration(
              hintText:
                  'Search ${widget.ct.titleText.replaceAll(' 🔞', '')}...',
              hintStyle: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.32),
                fontSize: 14,
              ),
              prefixIcon: GestureDetector(
                onTap: () => _submitSearch(_searchCtrl.text),
                child: Icon(Icons.search_rounded, color: accent, size: 22),
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        color: Colors.white.withValues(alpha: 0.45),
                        size: 20,
                      ),
                      onPressed: () {
                        _debounce?.cancel();
                        _searchToken++;
                        _searchCtrl.clear();
                        setState(() {
                          _searchQuery = '';
                          _searchRes = [];
                          _loadingSearch = false;
                        });
                      },
                    )
                  : null,
              filled: true,
              fillColor: ct.isAdult
                  ? const Color(0xFFE91E63).withValues(alpha: 0.07)
                  : Colors.white.withValues(alpha: 0.06),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 13,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(color: accent.withValues(alpha: 0.25)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(color: accent.withValues(alpha: 0.15)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(color: accent, width: 1.5),
              ),
            ),
            onChanged: _onSearchChanged,
          ),
        ),
      ),
    );
  }

  // ── Genre chips ────────────────────────────────────────────────────────────

  Widget _buildRecentShelf() {
    if (_recentReads.isEmpty ||
        _searchQuery.isNotEmpty ||
        _selectedGenreId != null) {
      return const SizedBox.shrink();
    }
    final accent = widget.ct.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 0, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 16, bottom: 10),
            child: Row(
              children: [
                Icon(Icons.history_rounded, color: accent, size: 18),
                const SizedBox(width: 7),
                Text(
                  'Recently read',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 116,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 16),
              itemCount: _recentReads.length.clamp(0, 12),
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final entry = _recentReads[index];
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MangaReaderPage(
                        chapter: entry.chapter,
                        mangaTitle: entry.manga.title,
                        manga: entry.manga,
                        source: entry.source,
                      ),
                    ),
                  ).then((_) => _loadRecentReads()),
                  child: Container(
                    width: 245,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.055),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: entry.manga.coverUrl == null
                              ? Container(
                                  width: 64,
                                  height: 100,
                                  color: accent.withValues(alpha: 0.18),
                                  child: Icon(Icons.menu_book, color: accent),
                                )
                              : CachedNetworkImage(
                                  imageUrl: entry.manga.coverUrl!,
                                  httpHeaders: MangaService.coverImageHeaders(
                                    entry.source,
                                  ),
                                  width: 64,
                                  height: 100,
                                  fit: BoxFit.cover,
                                  errorWidget: (_, _, _) => Container(
                                    width: 64,
                                    height: 100,
                                    color: accent.withValues(alpha: 0.18),
                                    child: Icon(Icons.menu_book, color: accent),
                                  ),
                                ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.manga.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                entry.chapter.displayTitle.isEmpty
                                    ? 'Continue reading'
                                    : entry.chapter.displayTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  color: accent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                MangaService.sourceDisplayName(entry.source),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  color: Colors.white54,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenreChips() {
    final ct = widget.ct;
    final genres = _genres;
    if (genres.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        children: [
          GestureDetector(
            onTap: _clearGenre,
            child: _GenreChip(
              label: 'All',
              isSelected: _selectedGenreId == null,
              color: ct.primary,
            ),
          ),
          ...genres.entries.map(
            (e) => Padding(
              padding: const EdgeInsets.only(left: 8),
              child: GestureDetector(
                onTap: () => _selectGenre(e.value, e.key),
                child: _GenreChip(
                  label: e.key,
                  isSelected: _selectedGenreId == e.value,
                  color: ct.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Grid slivers ───────────────────────────────────────────────────────────

  List<Widget> _buildGridSlivers() {
    final ct = widget.ct;
    final loading =
        _loadingTrending ||
        _loadingSearch ||
        (_selectedGenreName != null && _loadingGenre);

    if (loading) {
      return [
        SliverFillRemaining(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 48,
                  height: 48,
                  child: CircularProgressIndicator(
                    color: ct.primary,
                    strokeWidth: 3,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Loading ${ct.titleText}...',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    final items = _activeItems;

    if (_searchQuery.isNotEmpty && items.isEmpty && !_loadingSearch) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _buildEmpty('No results for "$_searchQuery"'),
        ),
      ];
    }
    if (_selectedGenreName != null && items.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _buildEmpty('Nothing in $_selectedGenreName'),
        ),
      ];
    }
    if (items.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _buildEmpty('Could not load content.\nPull down to retry.'),
        ),
      ];
    }

    final label =
        _selectedGenreName ??
        (_searchQuery.isNotEmpty
            ? 'Results for "$_searchQuery"'
            : 'Trending Now');

    return [
      // Section label row
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        sliver: SliverToBoxAdapter(
          child: Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [ct.primary, ct.secondary],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${items.length} titles',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.38),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),

      // Grid
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        sliver: SliverGrid(
          delegate: SliverChildBuilderDelegate(
            (context, i) => _buildCard(items[i]),
            childCount: items.length,
          ),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 160,
            crossAxisSpacing: 10,
            mainAxisSpacing: 14,
            childAspectRatio: 0.54,
          ),
        ),
      ),

      // Load more
      if (_hasMore)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Center(
              child: _loadingMore
                  ? CircularProgressIndicator(
                      color: ct.primary,
                      strokeWidth: 2.5,
                    )
                  : GestureDetector(
                      onTap: _loadMore,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              ct.primary.withValues(alpha: 0.18),
                              ct.secondary.withValues(alpha: 0.10),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: ct.primary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.expand_more_rounded,
                              color: ct.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'Load More',
                              style: GoogleFonts.outfit(
                                color: ct.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ),
    ];
  }

  // ── Manga card ─────────────────────────────────────────────────────────────

  Widget _buildCard(MangaItem manga) {
    final ct = widget.ct;
    final isAdult = ct.isAdult;
    final coverUrl = manga.coverUrl;
    final isFav = widget.favoriteIds.contains(manga.id);
    final isAdultContent =
        manga.contentRating == 'erotica' ||
        manga.contentRating == 'pornographic';
    final showAdultBadge = isAdult || isAdultContent;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MangaDetailPage(manga: manga, source: _activeSource),
        ),
      ).then((_) => _loadRecentReads()),
      onDoubleTap: () => widget.onToggleFavorite(manga),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                // Cover image
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    color: isAdult
                        ? const Color(0xFF2A0010)
                        : ct.primary.withValues(alpha: 0.06),
                    child: coverUrl != null
                        ? CachedNetworkImage(
                            imageUrl: coverUrl,
                            httpHeaders: MangaService.coverImageHeaders(
                              _activeSource,
                            ),
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            memCacheWidth: 200,
                            placeholder: (_, _u) => _shimmer(),
                            errorWidget: (_, _u, _e) =>
                                _placeholder(manga.title),
                          )
                        : _placeholder(manga.title),
                  ),
                ),

                // Adult glow border
                if (showAdultBadge)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(
                              0xFFE91E63,
                            ).withValues(alpha: 0.4),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),

                // Bottom gradient fade (title readability)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 40,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(14),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.65),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // 18+ badge
                if (showAdultBadge)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE91E63), Color(0xFFB71C1C)],
                        ),
                        borderRadius: BorderRadius.circular(5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFFE91E63,
                            ).withValues(alpha: 0.55),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: Text(
                        '18+',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),

                // Fav heart
                if (isFav)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [ct.primary, ct.secondary],
                        ),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: ct.primary.withValues(alpha: 0.55),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.favorite_rounded,
                        color: Colors.white,
                        size: 12,
                      ),
                    ),
                  ),

                // Status badge
                Positioned(
                  bottom: 5,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: manga.status == 'ongoing'
                            ? Colors.greenAccent.withValues(alpha: 0.5)
                            : Colors.white.withValues(alpha: 0.1),
                        width: 0.5,
                      ),
                    ),
                    child: Text(
                      manga.status.toUpperCase(),
                      style: GoogleFonts.outfit(
                        color: manga.status == 'ongoing'
                            ? Colors.greenAccent
                            : Colors.white.withValues(alpha: 0.45),
                        fontSize: 7,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            manga.title,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (manga.tags.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              manga.tags.take(2).join(' · '),
              style: GoogleFonts.outfit(
                color: isAdult
                    ? const Color(0xFFFF80AB).withValues(alpha: 0.5)
                    : ct.primary.withValues(alpha: 0.5),
                fontSize: 9,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _placeholder(String? title) {
    final ct = widget.ct;
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ct.primary.withValues(alpha: 0.14),
            ct.secondary.withValues(alpha: 0.07),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(
        (title?.isNotEmpty == true) ? title![0].toUpperCase() : '?',
        style: GoogleFonts.outfit(
          color: widget.ct.primary.withValues(alpha: 0.55),
          fontSize: 30,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _shimmer() {
    final ct = widget.ct;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ct.primary.withValues(alpha: 0.04),
            ct.primary.withValues(alpha: 0.10),
            ct.primary.withValues(alpha: 0.04),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(String msg) {
    final ct = widget.ct;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: ct.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: ct.primary.withValues(alpha: 0.25)),
              ),
              child: Center(
                child: Text(ct.emoji, style: const TextStyle(fontSize: 36)),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Nothing Here',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              msg,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.42),
                fontSize: 13,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Reusable small widgets
// ─────────────────────────────────────────────────────────────────────────────

class _GlassButton extends StatelessWidget {
  final Widget child;
  final Color color;
  final VoidCallback onTap;

  const _GlassButton({
    required this.child,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.24)),
        ),
        child: child,
      ),
    );
  }
}

class _ShelfBadge extends StatelessWidget {
  final int count;
  final Color color;

  const _ShelfBadge({required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.18),
            color.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.favorite_rounded, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            '$count',
            style: GoogleFonts.outfit(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _GenreChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;

  const _GenreChip({
    required this.label,
    required this.isSelected,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        gradient: isSelected
            ? LinearGradient(
                colors: [
                  color.withValues(alpha: 0.85),
                  color.withValues(alpha: 0.55),
                ],
              )
            : null,
        color: isSelected ? null : Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected
              ? color.withValues(alpha: 0.65)
              : Colors.white.withValues(alpha: 0.09),
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: isSelected
            ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 10)]
            : null,
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          color: isSelected
              ? Colors.white
              : Colors.white.withValues(alpha: 0.55),
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Animated background — floating gradient orbs that shift per category
// ─────────────────────────────────────────────────────────────────────────────

class _AnimatedBg extends StatelessWidget {
  final AnimationController anim;
  final _CatTheme ct;

  const _AnimatedBg({required this.anim, required this.ct});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: anim,
      builder: (_, _w) {
        final t = anim.value;
        return CustomPaint(
          painter: _BgPainter(t: t, ct: ct),
        );
      },
    );
  }
}

class _BgPainter extends CustomPainter {
  final double t;
  final _CatTheme ct;

  _BgPainter({required this.t, required this.ct});

  @override
  void paint(Canvas canvas, Size size) {
    // Base fill
    canvas.drawRect(Offset.zero & size, Paint()..color = ct.bgGradient.first);

    final w = size.width;
    final h = size.height;

    // Orb 1 — top right, drifts slowly
    _drawOrb(
      canvas,
      center: Offset(
        w * (0.75 + 0.12 * math.sin(t * math.pi)),
        h * (0.08 + 0.06 * math.cos(t * math.pi * 0.7)),
      ),
      radius: w * 0.52,
      color: ct.primary.withValues(alpha: 0.16 + 0.06 * t),
    );

    // Orb 2 — bottom left
    _drawOrb(
      canvas,
      center: Offset(
        w * (0.12 - 0.08 * math.cos(t * math.pi * 0.9)),
        h * (0.78 + 0.08 * math.sin(t * math.pi * 1.1)),
      ),
      radius: w * 0.48,
      color: ct.secondary.withValues(alpha: 0.12 + 0.05 * t),
    );

    // Orb 3 — center accent (subtle)
    _drawOrb(
      canvas,
      center: Offset(w * (0.45 + 0.05 * math.sin(t * math.pi * 1.3)), h * 0.45),
      radius: w * 0.35,
      color: ct.accent.withValues(alpha: 0.04 + 0.03 * t),
    );
  }

  void _drawOrb(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
  }) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(_BgPainter old) => old.t != t || old.ct != ct;
}

class _MangaFireBrowserPage extends StatelessWidget {
  const _MangaFireBrowserPage({
    required this.category,
    required this.initialUrl,
  });

  final MangaCategory category;
  final Uri initialUrl;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('MangaFire - ${category.label}')),
    body: InAppWebView(
      initialUrlRequest: URLRequest(url: WebUri.uri(initialUrl)),
    ),
  );
}
