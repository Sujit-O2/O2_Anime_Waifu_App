import 'dart:async' show unawaited;
import 'package:anime_waifu/config/app_palette.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/widgets/app_cached_image.dart';
import 'package:anime_waifu/widgets/shimmer_loading.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

const String _tag = 'AnimeCalendar';

/// Anime Calendar v2 — Weekly airing schedule with dark glass cards,
/// today indicator, score badges, staggered animations, and haptics.
class AnimeCalendarPage extends StatefulWidget {
  const AnimeCalendarPage({super.key});
  @override
  State<AnimeCalendarPage> createState() => _AnimeCalendarPageState();
}

class _AnimeCalendarPageState extends State<AnimeCalendarPage>
    with TickerProviderStateMixin {
  late final TabController _tabCtrl;
  late final AnimationController _entranceCtrl;
  final Map<String, List<Map<String, dynamic>>> _schedule = {};
  bool _loading = true;

  /// True from [dispose] onwards. Every async continuation checks it before
  /// touching state, so a response that lands after the page is gone is
  /// dropped instead of calling setState on a dead State.
  bool _disposed = false;

  /// Monotonic id of the newest [_loadSchedule] run. Incremented by both
  /// [_loadSchedule] and [dispose] so a late reply from a superseded run
  /// (e.g. the refresh button while the first load is still in flight) can
  /// never overwrite fresher data.
  int _requestId = 0;

  static const _days = [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ];
  static const _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _dayEmojis = ['🌙', '🔥', '💧', '🌿', '⚡', '🌸', '☀️'];

  /// Today's weekday mapped onto [_days]. Clamped against the *real* list
  /// length (not a hardcoded 6) so a timezone/DST/locale shift can never push
  /// the index past the end of the tab controller, with an explicit fallback
  /// for an empty list.
  int get _todayIndex {
    if (_days.isEmpty) return 0;
    return (DateTime.now().weekday - 1).clamp(0, _days.length - 1);
  }

  @override
  void initState() {
    super.initState();
    // Usage telemetry must never break the page (and never surfaces an
    // unhandled async error when the local DB is unavailable).
    unawaited(
      AppDB.instance.recordUsage('anime_calendar').catchError((Object e) {
        AppLogger.debug(_tag, 'recordUsage failed: $e');
      }),
    );
    _tabCtrl = TabController(
      length: _days.length,
      vsync: this,
      initialIndex: _todayIndex,
    );
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
    _loadSchedule();
  }

  @override
  void dispose() {
    _disposed = true;
    // Invalidate anything still in flight for this run.
    _requestId++;
    _tabCtrl.dispose();
    _entranceCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSchedule() async {
    final requestId = ++_requestId;
    if (mounted) setState(() => _loading = true);
    try {
      // Fetch all days in parallel with staggered delays for Jikan rate limit
      await Future.wait(<Future<void>>[
        for (var i = 0; i < _days.length; i++) _loadDay(i, _days[i], requestId),
      ]);
    } catch (e, st) {
      AppLogger.warn(_tag, 'schedule load failed: $e', e, st);
    }
    // A newer run (or a dispose) superseded this one — leave its state alone.
    if (!mounted || requestId != _requestId) return;
    setState(() => _loading = false);
    // S5: the route transition already fades the whole page in, so a fade
    // that started at mount would stack two fades. The controller stays at
    // 0 while the skeleton is up and is only started here, i.e. once the
    // schedule arrives (long after the route fade has completed) — so
    // exactly one fade is ever on screen at a time, and the skeleton→content
    // swap is the only other transition.
    _entranceCtrl.forward(from: 0);
  }

  /// Fetches one weekday. [requestId] identifies the run this belongs to;
  /// every await point re-checks it so cancelled/superseded work is dropped.
  Future<void> _loadDay(int index, String day, int requestId) async {
    await Future.delayed(Duration(milliseconds: index * 350));
    if (_disposed || requestId != _requestId) return;
    try {
      final resp = await secureHttpClient
          .get(
            Uri.parse(
              'https://api.jikan.moe/v4/schedules?filter=$day&limit=20',
            ),
            headers: const {'User-Agent': 'AnimeWaifuApp/3.0'},
          )
          .timeout(const Duration(seconds: 10));
      // The page may have been disposed, or a refresh started, while this
      // request was in flight.
      if (_disposed || requestId != _requestId) return;
      if (resp.statusCode == 200) {
        final dynamic parsed = jsonDecode(resp.body);
        final data = (parsed is Map && parsed['data'] is List)
            ? parsed['data'] as List
            : const [];
        _schedule[day] = data
            .whereType<Map<dynamic, dynamic>>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        if (mounted) setState(() {});
      }
    } catch (e, st) {
      AppLogger.error('Error in anime_calendar_page.dart', '', e, st);
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[AnimeCalendar] _loadSchedule day fetch failed: $e',
        );
    }
  }

  int get _totalAiring =>
      _schedule.values.fold(0, (sum, list) => sum + list.length);

  @override
  Widget build(BuildContext context) {
    final todayIndex = _todayIndex;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: WaifuBackground(
        opacity: 0.06,
        tint: AppPalette.cFF060A14,
        child: SafeArea(
          child: Column(
            children: [
              // ── Header ──
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white.withValues(alpha: 0.60),
                          size: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ANIME CALENDAR',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                          Text(
                            '$_totalAiring anime airing this week',
                            style: GoogleFonts.outfit(
                              color: Colors.indigoAccent.withValues(alpha: 0.7),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        HapticGate.run(HapticFeedback.lightImpact);
                        _loadSchedule();
                      },
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Icon(
                          Icons.refresh,
                          color: Colors.white.withValues(alpha: 0.60),
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Day Tabs ──
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TabBar(
                  controller: _tabCtrl,
                  isScrollable: true,
                  indicatorColor: Colors.indigoAccent,
                  indicatorWeight: 3,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white.withValues(alpha: 0.38),
                  labelStyle: GoogleFonts.outfit(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  tabs: List.generate(
                    _days.length,
                    (i) => Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${_dayEmojis[i]} ${_dayLabels[i]}'),
                          if (i == todayIndex)
                            Container(
                              margin: const EdgeInsets.only(left: 4),
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Colors.greenAccent,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // ── Content ──
              Expanded(
                child: _loading
                    ? _buildSkeleton()
                    : TabBarView(
                        controller: _tabCtrl,
                        children: _days
                            .map((day) => _buildDayList(day))
                            .toList(),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Skeleton with the exact shape of a real tile (same list padding, tile
  /// padding, 50×70 cover, three text rows and the trailing 32×32 badge) so
  /// the layout does not jump when the schedule arrives.
  Widget _buildSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: 6,
      itemBuilder: (_, _) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: ShimmerLoading(
          child: Container(
            padding: const EdgeInsets.all(10),
            child: const Row(
              children: [
                ShimmerBox(width: 50, height: 70, borderRadius: 10),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(height: 13),
                      SizedBox(height: 8),
                      ShimmerBox(height: 12, width: 96),
                      SizedBox(height: 8),
                      ShimmerBox(height: 10, width: 150),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                ShimmerBox(width: 32, height: 32, borderRadius: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDayList(String day) {
    final anime = _schedule[day] ?? [];
    if (anime.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('📺', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(
              'No anime scheduled',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.30),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Check other days~',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.24),
                fontSize: 11,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: anime.length,
      itemBuilder: (_, i) {
        final a = anime[i];
        final cover = a['images']?['jpg']?['image_url'] ?? '';
        final title = a['title'] as String? ?? 'Unknown';
        final score = a['score']?.toString() ?? '';
        final eps = a['episodes']?.toString() ?? '?';
        final genres =
            (a['genres'] as List?)
                ?.map((g) => g['name']?.toString() ?? '')
                .take(2)
                .join(', ') ??
            '';

        return _EntranceFade(
          animation: _entranceCtrl,
          index: i,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.indigoAccent.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.indigoAccent.withValues(alpha: 0.15),
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: cover.isNotEmpty
                      ? AppCachedImage(
                          url: cover,
                          width: 50,
                          height: 70,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          width: 50,
                          height: 70,
                          color: Colors.grey.shade900,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (score.isNotEmpty && score != 'null') ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.amberAccent.withValues(
                                  alpha: 0.15,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.star,
                                    color: Colors.amberAccent,
                                    size: 10,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    score,
                                    style: GoogleFonts.outfit(
                                      color: Colors.amberAccent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            '$eps ep',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.38),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      if (genres.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          genres,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.24),
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.indigoAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.live_tv,
                    color: Colors.indigoAccent,
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Staggered entrance for one schedule tile.
///
/// S2: the fade is a [FadeTransition] driven by a single state-level
/// [AnimationController] (shared by every tile) instead of a per-item
/// [TweenAnimationBuilder] wrapping an [Opacity] widget. That means one
/// controller for the whole day instead of one per item, and the opacity is
/// applied by the render layer instead of rebuilding the tile subtree on every
/// frame. The staggered curve is built once per tile (not per build) so the
/// [FadeTransition] never has to re-subscribe to its animation.
class _EntranceFade extends StatefulWidget {
  const _EntranceFade({
    required this.animation,
    required this.index,
    required this.child,
  });

  final Animation<double> animation;
  final int index;
  final Widget child;

  /// Items beyond this share the last slot, so a 20-item day still finishes
  /// its stagger inside the controller duration.
  static const int _slots = 10;

  /// Share of the duration used by the stagger ramp; the remainder is the
  /// per-item fade window.
  static const double _spread = 0.55;

  @override
  State<_EntranceFade> createState() => _EntranceFadeState();
}

class _EntranceFadeState extends State<_EntranceFade> {
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _bindAnimation();
  }

  @override
  void didUpdateWidget(covariant _EntranceFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index ||
        oldWidget.animation != widget.animation) {
      _bindAnimation();
    }
  }

  void _bindAnimation() {
    final slot = widget.index.clamp(0, _EntranceFade._slots - 1);
    final start = (slot / _EntranceFade._slots) * _EntranceFade._spread;
    _fade = CurvedAnimation(
      parent: widget.animation,
      curve: Interval(
        start,
        start + (1 - _EntranceFade._spread),
        curve: Curves.easeOut,
      ),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(_fade);
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
