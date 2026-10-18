import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/services/games_gamification/game_progress_db.dart';
import 'package:anime_waifu/widgets/premium_page_route.dart';
import 'package:anime_waifu/screens/games/game_common.dart';
import 'package:anime_waifu/screens/games/snake_game_page.dart';
import 'package:anime_waifu/screens/games/memory_match_page.dart';
import 'package:anime_waifu/screens/games/anime_wordle_page.dart';
import 'package:anime_waifu/screens/games/anime_quiz_page.dart';
import 'package:anime_waifu/screens/games/block_blast_page.dart';
import 'package:anime_waifu/screens/games/block_breaker_page.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/models/waifu_profile.dart';

class GamesHubPage extends StatefulWidget {
  const GamesHubPage({super.key});
  @override
  State<GamesHubPage> createState() => _GamesHubPageState();
}

class _GamesHubPageState extends State<GamesHubPage> {
  late final String _bannerAsset;
  bool _isLoading = true;
  String _selectedCategory = 'All';

  static const List<String> _categories = [
    'All',
    'Puzzle',
    'Action',
    'Quiz',
    'Arcade',
  ];
  static const List<String> _gameIds = [
    'snake',
    'memory_match',
    'wordle',
    'anime_quiz',
    'block_blast',
    'block_breaker',
  ];

  Map<String, Map<String, Object>> _dbStats = {};

  @override
  void initState() {
    super.initState();
    _bannerAsset = randomO2GameBackground();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final all = await GameProgressDB.instance.loadAll(_gameIds);
    if (!mounted) return;
    setState(() {
      _dbStats = {
        for (final entry in all.entries)
          entry.key: {
            for (final item in entry.value.entries)
              item.key: item.value as Object,
          },
      };
      _isLoading = false;
    });
  }

  int _level(String id) => (_dbStats[id]?['level'] as int?) ?? 1;
  int _best(String id) => (_dbStats[id]?['bestScore'] as int?) ?? 0;

  @override
  Widget build(BuildContext context) {
    final primary = V2Theme.primaryColorOf(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.canPop(context)
              ? Navigator.pop(context)
              : Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRouter.chat,
                  (r) => false,
                );
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Stack(
          children: [
            // Decorative backdrop (GameBackdrop uses Positioned.fill internally).
            GameBackdrop(
              asset: _bannerAsset,
              glowColor: primary,
              surfaceTint: Theme.of(context).scaffoldBackgroundColor,
            ),
            CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverAppBar(
                  expandedHeight: 240,
                  collapsedHeight: 240,
                  toolbarHeight: 240,
                  floating: false,
                  pinned: true,
                  backgroundColor: Theme.of(
                    context,
                  ).scaffoldBackgroundColor.withValues(alpha: 0.95),
                  elevation: 0,
                  leading: Semantics(
                    label: 'Back',
                    button: true,
                    child: IconButton(
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.8),
                        size: 22,
                      ),
                      tooltip: 'Back',
                      onPressed: () => Navigator.canPop(context)
                          ? Navigator.pop(context)
                          : Navigator.pushNamedAndRemoveUntil(
                              context,
                              AppRouter.chat,
                              (r) => false,
                            ),
                    ),
                  ),
                  flexibleSpace: FlexibleSpaceBar(
                    centerTitle: false,
                    titlePadding: const EdgeInsets.fromLTRB(72, 0, 20, 20),
                    title: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                primary.withValues(alpha: 0.2),
                                Colors.purpleAccent.withValues(alpha: 0.15),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: primary.withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            '🎮 ${WaifuProfiles.current.name.toUpperCase()} ARCADE',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'GAME ZONE',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.w900,
                            fontSize: 28,
                            color: Theme.of(context).colorScheme.onSurface,
                            letterSpacing: 2,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Play with ${WaifuProfiles.current.name}, Darling~',
                          style: GoogleFonts.outfit(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        ExcludeSemantics(
                          child: Image.asset(
                            _bannerAsset,
                            cacheWidth: 300,
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            errorBuilder: (_, _, _) => Image.asset(
                              o2GameFallbackAsset,
                              cacheWidth: 300,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                            ),
                          ),
                        ),
                        ExcludeSemantics(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Theme.of(context).scaffoldBackgroundColor
                                      .withValues(alpha: 0.1),
                                  Theme.of(context).scaffoldBackgroundColor
                                      .withValues(alpha: 0.8),
                                  Theme.of(context).scaffoldBackgroundColor
                                      .withValues(alpha: 0.95),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Decorative ambient orbs
                        Positioned(
                          top: -20,
                          right: -15,
                          child: ExcludeSemantics(
                            child: BackdropOrb(
                              size: 160,
                              color: primary.withValues(alpha: 0.18),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: -20,
                          left: -15,
                          child: ExcludeSemantics(
                            child: BackdropOrb(
                              size: 120,
                              color: Colors.cyanAccent.withValues(alpha: 0.12),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 80,
                          right: 40,
                          child: ExcludeSemantics(
                            child: BackdropOrb(
                              size: 80,
                              color: Colors.purpleAccent.withValues(
                                alpha: 0.15,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Theme.of(
                                  context,
                                ).colorScheme.surface.withValues(alpha: 0.9),
                                Theme.of(
                                  context,
                                ).colorScheme.surface.withValues(alpha: 0.8),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline,
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: primary.withValues(alpha: 0.15),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        ExcludeSemantics(
                                          child: Icon(
                                            Icons.auto_awesome_rounded,
                                            color: primary,
                                            size: 16,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'ARCADE MOOD',
                                          style: GoogleFonts.outfit(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.onSurface,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 2,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Game Hub',
                                      style: GoogleFonts.outfit(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Jump between reflex, puzzle, and quiz modes without losing the ${WaifuProfiles.current.name} arcade vibe.',
                                      style: GoogleFonts.outfit(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface,
                                        fontSize: 14,
                                        height: 1.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        const WaifuCommentary(mood: 'motivated'),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'GAME CATEGORIES',
                          style: GoogleFonts.outfit(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 44,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: _categories.map((cat) {
                              final sel = _selectedCategory == cat;
                              return Semantics(
                                // A11Y: the chip announces the filter and
                                // whether it is currently selected.
                                button: true,
                                selected: sel,
                                excludeSemantics: true,
                                label: '$cat game category',
                                child: GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onTap: () =>
                                      setState(() => _selectedCategory = cat),
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(22),
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 300,
                                          ),
                                          curve: Curves.easeOutCubic,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 20,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            gradient: sel
                                                ? LinearGradient(
                                                    colors: [
                                                      Colors.purpleAccent
                                                          .withValues(
                                                            alpha: 0.25,
                                                          ),
                                                      Colors.purpleAccent
                                                          .withValues(
                                                            alpha: 0.15,
                                                          ),
                                                    ],
                                                  )
                                                : LinearGradient(
                                                    colors: [
                                                      Theme.of(context)
                                                          .colorScheme
                                                          .surface
                                                          .withValues(
                                                            alpha: 0.8,
                                                          ),
                                                      Theme.of(context)
                                                          .colorScheme
                                                          .surface
                                                          .withValues(
                                                            alpha: 0.6,
                                                          ),
                                                    ],
                                                  ),
                                            borderRadius: BorderRadius.circular(
                                              22,
                                            ),
                                            border: Border.all(
                                              color: sel
                                                  ? Colors.purpleAccent
                                                        .withValues(alpha: 0.4)
                                                  : Theme.of(
                                                      context,
                                                    ).colorScheme.outline,
                                              width: sel ? 1.5 : 1,
                                            ),
                                            boxShadow: sel
                                                ? [
                                                    BoxShadow(
                                                      color: Colors.purpleAccent
                                                          .withValues(
                                                            alpha: 0.2,
                                                          ),
                                                      blurRadius: 12,
                                                      offset: const Offset(
                                                        0,
                                                        4,
                                                      ),
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                          child: Text(
                                            cat.toUpperCase(),
                                            style: GoogleFonts.outfit(
                                              color: sel
                                                  ? Colors.white
                                                  : Theme.of(context)
                                                        .colorScheme
                                                        .onSurface
                                                        .withValues(alpha: 0.8),
                                              fontSize: 13,
                                              fontWeight: sel
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.all(20),
                  sliver: _isLoading
                      ? SliverToBoxAdapter(
                          // A11Y-002: the async best-score load announces
                          // itself while the skeleton grid fills in.
                          child: Semantics(
                            liveRegion: true,
                            label: 'Loading games…',
                            excludeSemantics: true,
                            child: GridView.count(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisCount: 2,
                              mainAxisSpacing: 18,
                              crossAxisSpacing: 18,
                              childAspectRatio: 0.82,
                              children: List.generate(
                                6,
                                (_) => const GameCardShimmer(),
                              ),
                            ),
                          ),
                        )
                      : SliverGrid.count(
                          crossAxisCount: 2,
                          mainAxisSpacing: 18,
                          crossAxisSpacing: 18,
                          childAspectRatio: 0.82,
                          children: [
                            _GameCard(
                              title: 'Snake',
                              subtitle: 'Classic snake — eat, grow, survive',
                              icon: Icons.shuffle_rounded,
                              gradient: const [
                                LauncherColors.green,
                                Color(0xFF00897B),
                              ],
                              level: _level('snake'),
                              bestScore: _best('snake'),
                              onTap: () => Navigator.push(
                                context,
                                PremiumPageRoute(
                                  child: const SnakeGamePage(),
                                  style: RouteTransitionStyle.fadeScale,
                                ),
                              ),
                            ),
                            _GameCard(
                              title: 'Memory Match',
                              subtitle: 'Flip & match the anime pairs',
                              icon: Icons.grid_view_rounded,
                              gradient: const [
                                Color(0xFFAB47BC),
                                Color(0xFF7B1FA2),
                              ],
                              level: _level('memory_match'),
                              bestScore: _best('memory_match'),
                              onTap: () => Navigator.push(
                                context,
                                PremiumPageRoute(
                                  child: const MemoryMatchPage(),
                                  style: RouteTransitionStyle.fadeSlide,
                                ),
                              ),
                            ),
                            _GameCard(
                              title: 'Wordle',
                              subtitle:
                                  'Guess a hidden anime word. Green = right spot, Yellow = wrong spot',
                              icon: Icons.abc_rounded,
                              gradient: const [
                                Color(0xFF26C6DA),
                                Color(0xFF00838F),
                              ],
                              level: _level('wordle'),
                              bestScore: _best('wordle'),
                              onTap: () => Navigator.push(
                                context,
                                PremiumPageRoute(
                                  child: const AnimeWordlePage(),
                                  style: RouteTransitionStyle.fadeScale,
                                ),
                              ),
                            ),
                            _GameCard(
                              title: 'Anime Quiz',
                              subtitle: 'Test your anime knowledge!',
                              icon: Icons.quiz_rounded,
                              gradient: const [
                                Color(0xFFEC407A),
                                Color(0xFF880E4F),
                              ],
                              level: _level('anime_quiz'),
                              bestScore: _best('anime_quiz'),
                              onTap: () => Navigator.push(
                                context,
                                PremiumPageRoute(
                                  child: const AnimeQuizGamePage(),
                                  style: RouteTransitionStyle.fadeSlide,
                                ),
                              ),
                            ),
                            _GameCard(
                              title: 'Block Blast',
                              subtitle: 'Fill rows to clear the board!',
                              icon: Icons.view_quilt_rounded,
                              gradient: const [
                                Color(0xFFFF6F00),
                                Color(0xFFE65100),
                              ],
                              level: _level('block_blast'),
                              bestScore: _best('block_blast'),
                              onTap: () => Navigator.push(
                                context,
                                PremiumPageRoute(
                                  child: const BlockBlastPage(),
                                  style: RouteTransitionStyle.fadeScale,
                                ),
                              ),
                            ),
                            _GameCard(
                              title: 'Block Breaker',
                              subtitle: 'Break all bricks with the ball!',
                              icon: Icons.sports_tennis_rounded,
                              gradient: const [
                                Color(0xFF00B0FF),
                                Color(0xFF0D47A1),
                              ],
                              level: _level('block_breaker'),
                              bestScore: _best('block_breaker'),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const BlockBreakerPage(),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GameCard extends StatefulWidget {
  final String title, subtitle;
  final IconData icon;
  final List<Color> gradient;
  final VoidCallback onTap;
  final int level;
  final int bestScore;

  const _GameCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
    this.level = 1,
    this.bestScore = 0,
  });

  @override
  State<_GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<_GameCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ac;

  @override
  void initState() {
    super.initState();
    _ac = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // A11Y: each card is one playable button — title, subtitle and best
      // score travel together instead of as three stray nodes.
      button: true,
      excludeSemantics: true,
      label: 'Play ${widget.title}',
      value: widget.bestScore > 0 ? 'Best score ${widget.bestScore}' : null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            HapticFeedback.lightImpact();
            widget.onTap();
          },
          splashColor: widget.gradient.first.withValues(alpha: 0.1),
          highlightColor: widget.gradient.first.withValues(alpha: 0.05),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: widget.gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: widget.gradient.last.withValues(alpha: 0.3),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: widget.gradient.last.withValues(alpha: 0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                  spreadRadius: -2,
                ),
                BoxShadow(
                  color: widget.gradient.last.withValues(alpha: 0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                  spreadRadius: -1,
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.2),
                              Colors.white.withValues(alpha: 0.1),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withValues(alpha: 0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Icon(widget.icon, color: Colors.white, size: 26),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    widget.title,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (widget.bestScore > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      '🏆 ${widget.bestScore}',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
