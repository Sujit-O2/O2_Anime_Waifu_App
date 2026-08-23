import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';
import 'package:anime_waifu/core/launcher_colors.dart';
import 'package:anime_waifu/widgets/launcher/launcher_card.dart';
import 'package:anime_waifu/widgets/launcher/section_header.dart';
import 'package:anime_waifu/widgets/launcher/now_card.dart';
import 'package:anime_waifu/widgets/launcher/launcher_search_bar.dart';
import 'package:anime_waifu/widgets/launcher/pomodoro_timer_widget.dart';
import 'package:anime_waifu/widgets/launcher/world_clock_widget.dart';
import 'package:anime_waifu/widgets/launcher/magic_eight_ball.dart';
import 'package:anime_waifu/widgets/launcher/daily_quote_widget.dart';
import 'package:anime_waifu/widgets/launcher/quick_notes_widget.dart';
import 'package:anime_waifu/widgets/launcher/battery_tips_widget.dart';
import 'package:anime_waifu/widgets/launcher/aurora_background.dart';
import 'package:anime_waifu/widgets/launcher/quick_settings_grid.dart';
import 'package:anime_waifu/widgets/launcher/music_player_widget.dart';
import 'package:anime_waifu/widgets/launcher/activity_rings_widget.dart';
import 'package:anime_waifu/widgets/launcher/weather_card_widget.dart';
import 'package:anime_waifu/widgets/launcher/news_headlines_widget.dart';
import 'package:anime_waifu/widgets/launcher/recent_apps_widget.dart';
import 'package:anime_waifu/widgets/launcher/smart_suggestions_widget.dart';
import 'package:anime_waifu/widgets/launcher/date_widget.dart';
import 'package:anime_waifu/widgets/launcher/system_stats_widget.dart';
import 'package:anime_waifu/widgets/launcher/quick_contacts_widget.dart';
import 'package:anime_waifu/widgets/launcher/mini_calendar_widget.dart';
import 'package:anime_waifu/widgets/launcher/upcoming_events_widget.dart';
import 'package:anime_waifu/widgets/launcher/focus_mode_widget.dart';
import 'package:anime_waifu/widgets/launcher/screen_time_widget.dart';
import 'package:anime_waifu/widgets/launcher/clock_face_widget.dart';
import 'package:anime_waifu/widgets/launcher/habit_tracker_widget.dart';
import 'package:anime_waifu/widgets/launcher/analytics_dashboard_widget.dart';
import 'package:anime_waifu/widgets/launcher/crypto_tracker_widget.dart';
import 'package:anime_waifu/widgets/launcher/ai_insights_widget.dart';
import 'package:anime_waifu/widgets/launcher/system_monitor_widget.dart';
import 'package:anime_waifu/widgets/launcher/notes_widget.dart';
import 'package:anime_waifu/widgets/launcher/smart_search_widget.dart';
import 'package:anime_waifu/widgets/launcher/ai_quick_actions_widget.dart';
import 'package:anime_waifu/widgets/launcher/conversation_context_widget.dart';

import 'package:anime_waifu/widgets/launcher/wellness_dashboard_widget.dart';
import 'package:anime_waifu/widgets/launcher/expense_tracker_widget.dart';
import 'package:anime_waifu/widgets/launcher/customizable_dock.dart';
import 'package:anime_waifu/widgets/launcher/zero_two_companion_widget.dart';
import 'package:anime_waifu/widgets/launcher/tasks_widget.dart';
import 'package:anime_waifu/widgets/launcher/countdown_widget.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/core/providers/voice_provider.dart';
import 'package:anime_waifu/services/launcher/suggestion_engine.dart';

/// O2 Launcher Home — premium AI-first Android home screen.
///
/// Designed to live inside [LauncherShell] (no own Scaffold).
class O2LauncherHome extends StatefulWidget {
  final VoidCallback? onOpenChat;
  final VoidCallback? onOpenAppsDrawer;
  final VoidCallback? onVoiceActivate;
  final Function(String)? onCommand;
  final bool isListening;

  const O2LauncherHome({
    super.key,
    this.onOpenChat,
    this.onOpenAppsDrawer,
    this.onVoiceActivate,
    this.onCommand,
    this.isListening = false,
  });

  @override
  State<O2LauncherHome> createState() => _O2LauncherHomeState();
}

class _O2LauncherHomeState extends State<O2LauncherHome>
    with TickerProviderStateMixin {
  // ── Animation Controllers ──────────────────────────────────────────
  late final AnimationController _orbSpinController;
  late final AnimationController _orbPulseController;
  late final AnimationController _fadeController;
  late final AnimationController _staggerController;
  late final AnimationController _ringController;
  late final AnimationController _colonController;

  // ── State ──────────────────────────────────────────────────────────
  BatteryInfo _batteryInfo = const BatteryInfo(level: -1, isCharging: false);
  List<CalendarEvent> _todayEvents = [];
  List<NotificationInfo> _recentNotifs = [];
  String get _greeting {
    final hour = _now.hour;
    if (hour < 5) return 'Good Night';
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    if (hour < 21) return 'Good Evening';
    return 'Good Night';
  }

  String _userName = '';
  final List<String> _suggestions = [];
  DateTime _now = DateTime.now();
  Timer? _clockTimer;
  int _notificationCount = 0;
  bool _showConfetti = false;
  final Set<int> _dismissedNotifs = {};
  bool _showScrollToTop = false;
  double _scrollOffset = 0;
  final ScrollController _scrollController = ScrollController();

  // ── Widget Order for Drag-to-Reorder ──────────────────────────────
  static const List<String> _defaultWidgetOrder = [
    'greeting',
    'search',
    'orb',
    'quick_actions',
    'suggested_apps',
    'suggestions',
    'now_card',
    'today',
    'date_weather',
    'widgets',
    'more',
    'focus',
    'screen_time',
    'analytics',
    'notifications',
  ];
  late List<String> _widgetOrder;
  final Set<String> _hiddenSections = {};
  late final AnimationController _confettiController;
  late final AnimationController _visualizerController;
  late final AnimationController _refreshController;

  @override
  void initState() {
    super.initState();
    _widgetOrder = List.from(_defaultWidgetOrder);
    _scrollController.addListener(_onScrollUpdate);
    _initAnimations();
    _loadData();
    _startClock();
    _generateSuggestions();
    _initMemoryService();
    _loadWidgetOrder();
    _loadHiddenSections();
  }

  void _initMemoryService() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await LauncherMemoryService.instance.initialize();
        if (mounted) await _loadSmartSuggestions();
      } catch (e) {
        debugPrint('O2LauncherHome._initMemoryService failed: $e');
      }
    });
  }

  Future<void> _loadWidgetOrder() async {
    final saved = await LauncherMemoryService.instance.getWidgetOrder();
    if (saved.isNotEmpty && mounted) {
      setState(() {
        _widgetOrder =
            saved.where((s) => _defaultWidgetOrder.contains(s)).toList();
        // Add any missing sections at the end
        for (final key in _defaultWidgetOrder) {
          if (!_widgetOrder.contains(key)) _widgetOrder.add(key);
        }
      });
    }
  }

  Future<void> _loadHiddenSections() async {
    final saved = await LauncherMemoryService.instance.getHiddenSections();
    if (saved.isNotEmpty && mounted) {
      setState(() => _hiddenSections.addAll(saved));
    }
  }

  void _initAnimations() {
    _orbSpinController = AnimationController(
      duration: const Duration(seconds: 12),
      vsync: this,
    )..repeat();

    _orbPulseController = AnimationController(
      duration: const Duration(milliseconds: 2200),
      vsync: this,
    )..repeat(reverse: true);

    _ringController = AnimationController(
      duration: const Duration(seconds: 6),
      vsync: this,
    )..repeat();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..value = 1.0; // Start fully visible — no black screen during init

    _staggerController = AnimationController(
      duration: const Duration(milliseconds: 1600),
      vsync: this,
    )..forward();

    _confettiController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _refreshController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _visualizerController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    _colonController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);
  }

  void _startClock() {
    // Tick every second but only rebuild when the minute actually changes —
    // the clock shows HH:MM and the colon blink has its own animation, so a
    // per-second full rebuild of the whole launcher was pure waste.
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final now = DateTime.now();
      if (now.minute != _now.minute || now.hour != _now.hour) {
        setState(() => _now = now);
      }
    });
  }

  void _generateSuggestions() {
    _suggestions
      ..clear()
      ..addAll(SuggestionEngine.generateDefaults());
    _userName = SuggestionEngine.resolveUserName();
  }

  Future<void> _loadSmartSuggestions() async {
    if (!mounted) return;

    final fresh = await SuggestionEngine.loadSmartSuggestions(
      notificationCount: _notificationCount,
    );

    if (!mounted) return;

    if (fresh.length >= 3) {
      setState(() {
        _suggestions
          ..clear()
          ..addAll(fresh);
      });
    }
  }

  Future<void> _loadData() async {
    try {
      final bridge = AndroidBridge.instance;
      final results = await Future.wait([
        bridge.getBatteryInfo(),
        bridge.getTodayEvents(),
        bridge.getRecentNotifications(limit: 10),
      ]);

      if (mounted) {
        setState(() {
          _batteryInfo = results[0] is BatteryInfo
              ? results[0] as BatteryInfo
              : const BatteryInfo(level: -1, isCharging: false);
          _todayEvents = results[1] is List
              ? (results[1] as List)
                  .cast<Map<String, dynamic>>()
                  .map((e) => CalendarEvent.fromMap(e))
                  .toList()
              : <CalendarEvent>[];
          _recentNotifs = results[2] is List
              ? (results[2] as List)
                  .cast<Map<String, dynamic>>()
                  .map((e) => NotificationInfo.fromMap(e))
                  .toList()
              : <NotificationInfo>[];
          _notificationCount = _recentNotifs.length;
        });
      }
    } catch (e) {
      debugPrint('O2LauncherHome._loadData failed: $e');
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _orbSpinController.dispose();
    _orbPulseController.dispose();
    _ringController.dispose();
    _fadeController.dispose();
    _staggerController.dispose();
    _colonController.dispose();
    _confettiController.dispose();
    _visualizerController.dispose();
    _refreshController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════════

  // Swipe-up vertical drag offset for app drawer gesture
  double _dragOffset = 0;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeController,
      child: Stack(
        children: [
          // Ambient aurora background
          Positioned.fill(
            child: AuroraBackground(
              scrollOffset: _scrollOffset,
              child: const SizedBox.expand(),
            ),
          ),
          // Zero Two character hero — anchored top, melts into the dashboard.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: ShaderMask(
                shaderCallback: (rect) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, Colors.white, Colors.transparent],
                  stops: [0.0, 0.5, 1.0],
                ).createShader(rect),
                blendMode: BlendMode.dstIn,
                child: Image.asset(
                  'assets/img/z2s.jpg',
                  height: MediaQuery.of(context).size.height * 0.52,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  // Moody darken so foreground text stays legible.
                  color: Colors.black.withValues(alpha: 0.32),
                  colorBlendMode: BlendMode.darken,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          // Pink wash tying the hero into the launcher's accent palette.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.52,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFFFF2D6F).withValues(alpha: 0.10),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Main content
          Column(
            children: [
              _buildTopBar(),
              Expanded(
                child: GestureDetector(
                  onVerticalDragUpdate: (details) {
                    if (details.primaryDelta != null &&
                        details.primaryDelta! < -8) {
                      _dragOffset += -details.primaryDelta!;
                      if (_dragOffset > 120) {
                        _dragOffset = 0;
                        _openAppDrawer();
                      }
                    }
                  },
                  onVerticalDragEnd: (_) => _dragOffset = 0,
                  child: RefreshIndicator(
                    onRefresh: _onRefresh,
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    color: context.appTokens.glowColor,
                    strokeWidth: 2.5,
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (notification) {
                        _onScrollHaptic(notification);
                        return false;
                      },
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: MediaQuery.sizeOf(context).width < 380 ? 16 : 20,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 760),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: 14),
                                ..._buildOrderedSections(),
                                // Bottom padding for dock
                                const SizedBox(height: 96),
                              ],
                            ),
                          ),
                        ), // close inner Column
                      ), // close SingleChildScrollView
                    ), // close NotificationListener
                  ), // close RefreshIndicator
                ), // close GestureDetector
              ), // close Expanded
              _buildDock(),
            ], // close Column children
          ), // close Column
          // Confetti overlay (on top of everything)
          if (_showConfetti)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _confettiController,
                  builder: (context, _) => CustomPaint(
                    painter: _ConfettiPainter(
                      progress: _confettiController.value,
                    ),
                  ),
                ),
              ),
            ),
          // Scroll-to-top button
          Positioned(
            right: 20,
            bottom: 100,
            child: AnimatedOpacity(
              opacity: _showScrollToTop ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: AnimatedScale(
                scale: _showScrollToTop ? 1.0 : 0.5,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                child: IgnorePointer(
                  ignoring: !_showScrollToTop,
                  child: GestureDetector(
                    onTap: _scrollToTop,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            const Color(0xFF8B5CF6).withValues(alpha: 0.3),
                            const Color(0xFFFF2D6F).withValues(alpha: 0.2),
                          ],
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF8B5CF6).withValues(alpha: 0.2),
                          width: 0.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:
                                const Color(0xFF8B5CF6).withValues(alpha: 0.2),
                            blurRadius: 16,
                            spreadRadius: -2,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.keyboard_arrow_up_rounded,
                        color: Colors.white.withValues(alpha: 0.8),
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Staggered entrance animation wrapper.
  Widget _stagger(int index, Widget child) {
    final start = (index * 0.1).clamp(0.0, 0.7);
    final end = (start + 0.3).clamp(0.0, 1.0);
    final animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _staggerController,
        curve: Interval(start, end, curve: Curves.easeOutCubic),
      ),
    );
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value.clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 24 * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // TOP BAR — frosted glass pill with animated colon
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildTopBar() {
    final hourStr = _now.hour.toString().padLeft(2, '0');
    final minStr = _now.minute.toString().padLeft(2, '0');
    final dateStr = '${_now.day}/${_now.month}/${_now.year}';
    final showCustomizeLabel = MediaQuery.sizeOf(context).width >= 380;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        MediaQuery.sizeOf(context).width < 380 ? 16 : 20,
        8,
        MediaQuery.sizeOf(context).width < 380 ? 16 : 20,
        0,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.05),
              Colors.white.withValues(alpha: 0.02),
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.12),
            width: 0.8,
          ),
        ),
        child: Row(
          children: [
            // Clock
            AnimatedBuilder(
              animation: _colonController,
              builder: (_, __) {
                final colonOpacity = 0.4 + _colonController.value * 0.6;
                return RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: '$hourStr:',
                        style: GoogleFonts.orbitron(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                        ),
                      ),
                      TextSpan(
                        text: minStr,
                        style: GoogleFonts.orbitron(
                          color: Colors.white
                              .withValues(alpha: colonOpacity * 0.9),
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(width: 8),
            Text(
              dateStr,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 11,
              ),
            ),

            const Spacer(),

            // Battery
            if (_batteryInfo.level >= 0)
              _FrostedPill(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 14,
                      child: CustomPaint(
                        painter: _BatteryPainter(
                          level: _batteryInfo.level / 100,
                          isCharging: _batteryInfo.isCharging,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${_batteryInfo.level}%',
                      style: GoogleFonts.orbitron(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

            // Notification badge
            if (_notificationCount > 0) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _openNotifications,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF2D6F), Color(0xFFFF6B9D)],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF2D6F).withValues(alpha: 0.5),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      _notificationCount > 9 ? '9+' : '$_notificationCount',
                      style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            // Customize launcher — opens the full catalog editor
            const SizedBox(width: 8),
            Tooltip(
              message:
                  'Hold & drag any section or widget to rearrange it. Tap to customize.',
              waitDuration: const Duration(milliseconds: 600),
              child: GestureDetector(
                onTap: _openCustomizeSheet,
                child: _FrostedPill(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.tune_rounded,
                        color: LauncherColors.secondary,
                        size: 13,
                      ),
                      const SizedBox(width: 5),
                      if (showCustomizeLabel)
                        Text(
                          'Customize',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // GREETING — gradient text with shimmer
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildGreeting() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // Time-aware greeting icon
            ShaderMask(
              shaderCallback: (bounds) => LinearGradient(
                colors: [
                  _greetingIconColor,
                  _greetingIconColor.withValues(alpha: 0.6)
                ],
              ).createShader(bounds),
              child: Icon(_greetingIcon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [
                    Color(0xFFE8E0FF),
                    Color(0xFFFF2D6F),
                    Color(0xFF8B5CF6)
                  ],
                ).createShader(bounds),
                child: Text(
                  '$_greeting, ${_userName.isNotEmpty ? _userName : 'Darling'}',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _waifuSubtitle,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.55),
            fontSize: 15,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  // Zero Two flavoured subtitle — gives the launcher personality.
  String get _waifuSubtitle {
    final hour = _now.hour;
    if (hour >= 5 && hour < 12) return 'Rise and shine, Darling ♡';
    if (hour >= 12 && hour < 17) return 'Missed me, Darling?';
    if (hour >= 17 && hour < 21) return 'Welcome home, Darling ♡';
    return 'Still awake, Darling?';
  }

  // Time-aware greeting icon
  IconData get _greetingIcon {
    final hour = _now.hour;
    if (hour >= 5 && hour < 12) return Icons.wb_sunny_rounded; // Morning sun
    if (hour >= 12 && hour < 17) return Icons.wb_sunny_outlined; // Afternoon
    if (hour >= 17 && hour < 21) return Icons.nights_stay_rounded; // Evening
    return Icons.bedtime_rounded; // Night
  }

  Color get _greetingIconColor {
    final hour = _now.hour;
    if (hour >= 5 && hour < 12) return const Color(0xFFF59E0B); // Gold sun
    if (hour >= 12 && hour < 17) return const Color(0xFFFF8C00); // Orange
    if (hour >= 17 && hour < 21)
      return const Color(0xFF8B5CF6); // Purple evening
    return const Color(0xFF6B7280); // Gray night
  }

  // ═══════════════════════════════════════════════════════════════════
  // GRADIENT DIVIDER — animated line between sections
  // ═══════════════════════════════════════════════════════════════════

  // ═══════════════════════════════════════════════════════════════════
  // AI ORB WITH VISUALIZER — orb + audio-reactive bars
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildAiOrbWithVisualizer() {
    return Column(
      children: [
        _buildAiOrb(),
        if (context.watch<VoiceProvider>().isAutoListening) ...[
          const SizedBox(height: 12),
          _buildAudioVisualizer(),
        ],
      ],
    );
  }

  Widget _buildAudioVisualizer() {
    return AnimatedBuilder(
      animation: _visualizerController,
      builder: (context, _) {
        final t = _visualizerController.value;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(7, (i) {
            final phase = (i * 0.3 + t * 2) % 1.0;
            final height = 4.0 + (math.sin(phase * math.pi) * 12 + 12);
            return Container(
              width: 3,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              height: height,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    const Color(0xFFFF2D6F).withValues(alpha: 0.6),
                    const Color(0xFF8B5CF6).withValues(alpha: 0.3),
                  ],
                ),
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // AI ORB — multi-layered with rotating rings and particle dots
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildAiOrb() {
    return Center(
      child: GestureDetector(
        onTap: _onOrbTap,
        onLongPress: _onOrbLongPress,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _orbSpinController,
            _orbPulseController,
            _ringController,
          ]),
          builder: (context, _) {
            final pulse = _orbPulseController.value;
            final ring = _ringController.value;
            final orbSize = 130.0 + (pulse * 10);

            return SizedBox(
              width: orbSize + 50,
              height: orbSize + 50,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Outer glow halo
                  Container(
                    width: orbSize + 40,
                    height: orbSize + 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFFFF2D6F)
                              .withValues(alpha: 0.08 + pulse * 0.06),
                          const Color(0xFF8B5CF6)
                              .withValues(alpha: 0.04 + pulse * 0.03),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),

                  // Rotating accent ring 1
                  Transform.rotate(
                    angle: ring * 2 * math.pi,
                    child: Container(
                      width: orbSize + 28,
                      height: orbSize + 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color:
                              const Color(0xFFFF2D6F).withValues(alpha: 0.12),
                          width: 1,
                        ),
                      ),
                    ),
                  ),

                  // Rotating accent ring 2 (counter)
                  Transform.rotate(
                    angle: -ring * 1.5 * math.pi,
                    child: Container(
                      width: orbSize + 18,
                      height: orbSize + 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF8B5CF6).withValues(alpha: 0.1),
                          width: 0.8,
                        ),
                      ),
                    ),
                  ),

                  // Main orb body
                  Container(
                    width: orbSize,
                    height: orbSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFFFF2D6F)
                              .withValues(alpha: 0.7 + pulse * 0.15),
                          const Color(0xFF9333EA).withValues(alpha: 0.5),
                          const Color(0xFF1E0030).withValues(alpha: 0.9),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF2D6F)
                              .withValues(alpha: 0.35 + pulse * 0.15),
                          blurRadius: 50 + pulse * 20,
                          spreadRadius: -5,
                        ),
                        BoxShadow(
                          color: const Color(0xFF8B5CF6)
                              .withValues(alpha: 0.25 + pulse * 0.1),
                          blurRadius: 70 + pulse * 25,
                          spreadRadius: -10,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Container(
                        width: orbSize * 0.42,
                        height: orbSize * 0.42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.9),
                              const Color(0xFFFF6B9D).withValues(alpha: 0.6),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white
                                  .withValues(alpha: 0.2 + pulse * 0.1),
                              blurRadius: 20,
                            ),
                          ],
                        ),
                        child: Icon(
                          widget.isListening
                              ? Icons.mic_rounded
                              : Icons.favorite_rounded,
                          color: Colors.white.withValues(alpha: 0.95),
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  DateTime? _lastOrbTap;
  int _orbTapCount = 0;

  void _onOrbTap() {
    HapticFeedback.mediumImpact();
    _trackInteraction('ai_orb', 'tap');
    final now = DateTime.now();
    if (_lastOrbTap != null &&
        now.difference(_lastOrbTap!).inMilliseconds < 400) {
      _orbTapCount++;
      if (_orbTapCount >= 2) {
        // Easter egg! Double-tap detected
        _triggerConfetti();
        _orbTapCount = 0;
        return;
      }
    } else {
      _orbTapCount = 1;
    }
    _lastOrbTap = now;
    context.read<VoiceProvider>().startManualMicCallback?.call();
  }

  void _triggerConfetti() {
    HapticFeedback.heavyImpact();
    setState(() => _showConfetti = true);
    _confettiController.forward(from: 0).then((_) {
      setState(() => _showConfetti = false);
    });
  }

  void _onOrbLongPress() {
    HapticFeedback.heavyImpact();
    _trackInteraction('ai_orb', 'long_press');
    _showOrbContextMenu();
  }

  void _showOrbContextMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF1A1025).withValues(alpha: 0.95),
              const Color(0xFF0A0012).withValues(alpha: 0.98),
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0xFF8B5CF6).withValues(alpha: 0.15),
            width: 0.5,
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              _orbMenuItem(
                icon: Icons.mic_rounded,
                label: 'Voice Command',
                color: const Color(0xFFFF2D6F),
                onTap: () {
                  Navigator.pop(context);
                  context.read<VoiceProvider>().startManualMicCallback?.call();
                },
              ),
              _orbMenuItem(
                icon: Icons.chat_rounded,
                label: 'Quick Chat',
                color: const Color(0xFF8B5CF6),
                onTap: () {
                  Navigator.pop(context);
                  widget.onOpenChat?.call();
                },
              ),
              _orbMenuItem(
                icon: Icons.camera_alt_rounded,
                label: 'Open Camera',
                color: const Color(0xFF06B6D4),
                onTap: () {
                  Navigator.pop(context);
                  AndroidBridge.instance.openApp('com.android.camera');
                },
              ),
              _orbMenuItem(
                icon: Icons.dark_mode_rounded,
                label: 'Night Mode',
                color: const Color(0xFFF59E0B),
                onTap: () {
                  Navigator.pop(context);
                  widget.onCommand?.call('toggle night mode');
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _orbMenuItem({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
      title: Text(
        label,
        style: GoogleFonts.outfit(
          color: Colors.white.withValues(alpha: 0.9),
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // QUICK ACTIONS — glow halos with press scale
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildQuickActions() {
    final actions = [
      _QuickAction(
          icon: Icons.mic_rounded,
          label: 'Speak',
          color: const Color(0xFFFF2D6F),
          onTap: _onOrbLongPress),
      _QuickAction(
          icon: Icons.chat_rounded,
          label: 'Chat',
          color: const Color(0xFF8B5CF6),
          onTap: () => widget.onOpenChat?.call()),
      _QuickAction(
          icon: Icons.search_rounded,
          label: 'Search',
          color: const Color(0xFF06B6D4),
          onTap: _openSearch),
      _QuickAction(
          icon: Icons.notifications_rounded,
          label: 'Notifs',
          color: const Color(0xFFF59E0B),
          onTap: _openNotifications),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: actions.map((action) {
        return _PressableAction(action: action);
      }).toList(),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // SUGGESTIONS — gradient border chips
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildSuggestions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(label: 'Suggestions'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _suggestions.map((s) {
            return _GradientChip(label: s, onTap: () => _handleSuggestion(s));
          }).toList(),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // TODAY SECTION
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildTodaySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(label: 'Today'),
        ..._todayEvents.take(3).map((event) {
          final timeStr =
              '${event.start.hour.toString().padLeft(2, '0')}:${event.start.minute.toString().padLeft(2, '0')}';
          return LauncherCard(
            margin: const EdgeInsets.only(bottom: 8),
            accentColor: LauncherColors.secondary,
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF8B5CF6), Color(0xFF6B21A8)],
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (event.description.isNotEmpty)
                        Text(
                          event.description,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.35),
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                Text(
                  timeStr,
                  style: GoogleFonts.orbitron(
                    color: const Color(0xFF8B5CF6).withValues(alpha: 0.8),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // WIDGET GRID — settings + clock + battery + notes + pomodoro + quote + 8ball
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildDateAndWeatherRow() {
    // NOTE: `start`, NOT `stretch`. This Row sits inside the scroll
    // view's unbounded-height Column, and CrossAxisAlignment.stretch with
    // an infinite maxHeight forces children to an infinite height
    // ("BoxConstraints forces an infinite height"). Cards size to their
    // intrinsic height instead.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 96),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: DateWidget()),
          SizedBox(width: 12),
          Expanded(child: WeatherCardWidget()),
        ],
      ),
    );
  }

  Widget _buildFocusModeSection() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(label: 'Focus'),
        FocusModeWidget(),
      ],
    );
  }

  Widget _buildAnalyticsSection() {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnalyticsDashboardWidget(),
        ],
      ),
    );
  }

  Widget _buildScreenTimeSection() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(label: 'Digital Wellbeing'),
        ScreenTimeTrackerWidget(),
      ],
    );
  }

  // Enhanced widget grid — all widgets now in dynamic _buildWidgetGrid
  Widget _buildEnhancedWidgetGrid() => const SizedBox.shrink();

  Widget _buildWidgetGrid() {
    final Map<String, Widget Function()> widgetRegistry = {
      'zero_two_companion': () => const ZeroTwoCompanionWidget(),
      'tasks': () => const TasksWidget(),
      'countdown': () => const CountdownWidget(),
      'quick_settings': () => const QuickSettingsGrid(),
      'ai_quick_actions': () => AiQuickActionsWidget(
            onOpenChat: widget.onOpenChat,
            onVoiceActivate: () => context.read<VoiceProvider>().startManualMicCallback?.call(),
            onCommand: widget.onCommand,
          ),
      'conversation_context': () => const ConversationContextWidget(),
      'wellness_dashboard': () => const WellnessDashboardWidget(),
      'music_player': () => const MusicPlayerWidget(),
      'activity_rings': () => const ActivityRingsWidget(),
      'world_clock': () => const WorldClockWidget(),
      'battery_tips': () => const BatteryTipsWidget(),
      'quick_notes': () => const QuickNotesWidget(),
      'pomodoro': () => const PomodoroTimerWidget(),
      'daily_quote': () => const DailyQuoteWidget(),
      'recent_apps': () => const RecentAppsWidget(),
      'magic_ball': () => const MagicEightBall(),
      'system_stats': () => const SystemStatsWidget(),
      'mini_calendar': () => const MiniCalendarWidget(),
      'quick_contacts': () => const QuickContactsWidget(),
      'upcoming_events': () => const UpcomingEventsWidget(),
      'clock_face': () => const ClockFaceWidget(),
      'habit_tracker': () => const HabitTrackerWidget(),
      // 'weather_forecast' removed — weather already shows in the Date+Weather
      // row above, so the forecast duplicate was the 3rd overlapping weather area.
      'news_headlines': () => const NewsHeadlinesWidget(),
      // 'weather_card' intentionally NOT in the grid — weather already shows in
      // the Date+Weather row above, so this removes the duplicate weather card.
      'focus_mode': () => const FocusModeWidget(),
      'screen_time': () => const ScreenTimeTrackerWidget(),
      'date': () => const DateWidget(),
      'analytics_dashboard': () => const AnalyticsDashboardWidget(),
      'crypto_tracker': () => const CryptoTrackerWidget(),
      'ai_insights': () => const AIInsightsWidget(),
      'expense_tracker': () => const ExpenseTrackerWidget(),
      'system_monitor': () => const SystemMonitorWidget(),
      'notes': () => const NotesWidget(),
      'smart_search': () => const SmartSearchWidget(),
    };

    final sp = context.read<SettingsProvider>();
    final enabled = sp.launcherWidgetsEnabled;
    final order =
        sp.launcherWidgetOrder.where((k) => enabled[k] != false).toList();
    final sizes = sp.launcherWidgetSizes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(label: 'Widgets'),
        if (order.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: GestureDetector(
              onTap: _openCustomizeSheet,
              child: Column(
                children: [
                  Icon(
                    Icons.add_circle_outline_rounded,
                    color: Colors.white.withValues(alpha: 0.35),
                    size: 26,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'All widgets hidden — tap to add some back',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ..._buildPackedWidgetRows(order, sizes, widgetRegistry, sp),
      ],
    );
  }

  /// Packs widgets into a tidy grid: two "small" widgets share a row,
  /// while "medium"/"large" span the full width. Removes the lopsided
  /// half-empty rows that made the grid look unbalanced. Long-press any
  /// tile to change its size.
  List<Widget> _buildPackedWidgetRows(
    List<String> order,
    Map<String, String> sizes,
    Map<String, Widget Function()> registry,
    SettingsProvider sp,
  ) {
    Widget tile(String key, {double? height}) {
      final builder = registry[key];
      if (builder == null) return const SizedBox.shrink();
      final content =
          height != null ? SizedBox(height: height, child: builder()) : builder();
      final accent =
          _catalogAccents[order.indexOf(key) % _catalogAccents.length];
      return LongPressDraggable<String>(
        data: _widgetDragId(key),
        delay: const Duration(milliseconds: 180),
        feedback: _dragFeedbackPill(
            _widgetLabels[key] ?? key,
            _widgetIcons[key] ?? Icons.widgets_rounded,
            accent),
        childWhenDragging: Opacity(opacity: 0.3, child: content),
        onDragStarted: () => HapticFeedback.mediumImpact(),
        child: DragTarget<String>(
          onWillAcceptWithDetails: (d) =>
              d.data.startsWith('wid:') && d.data != _widgetDragId(key),
          onAcceptWithDetails: (d) => _swapWidgetDrag(d.data, key, sp),
          builder: (context, candidate, rejected) {
            final hovering = candidate.isNotEmpty;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              decoration: hovering
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                          color: accent.withValues(alpha: 0.8), width: 1.6),
                      boxShadow: [
                        BoxShadow(
                            color: accent.withValues(alpha: 0.3),
                            blurRadius: 18),
                      ],
                    )
                  : null,
              child: content,
            );
          },
        ),
      );
    }

    final rows = <Widget>[];
    final pendingSmall = <String>[];

    void flushSmall() {
      if (pendingSmall.isEmpty) return;
      if (pendingSmall.length == 1) {
        // Lone small → span full width so there's no half-empty gap.
        rows.add(Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SizedBox(width: double.infinity, child: tile(pendingSmall[0])),
        ));
      } else {
        rows.add(Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: tile(pendingSmall[0])),
              const SizedBox(width: 12),
              Expanded(child: tile(pendingSmall[1])),
            ],
          ),
        ));
      }
      pendingSmall.clear();
    }

    for (final key in order) {
      if (!registry.containsKey(key)) continue;
      final size = sizes[key] ?? 'small';
      if (size == 'small') {
        pendingSmall.add(key);
        if (pendingSmall.length == 2) flushSmall();
      } else {
        flushSmall();
        rows.add(Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SizedBox(
            width: double.infinity,
            child: tile(key, height: size == 'large' ? 280 : null),
          ),
        ));
      }
    }
    flushSmall();
    return rows;
  }

  // ═══════════════════════════════════════════════════════════════════
  // NOTIFICATIONS
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildNotificationsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          label: 'Recent',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${_recentNotifs.length}',
              style: GoogleFonts.orbitron(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ..._recentNotifs.take(4).toList().asMap().entries.map((entry) {
          final index = entry.key;
          final notif = entry.value;
          if (_dismissedNotifs.contains(index)) return const SizedBox.shrink();
          return Dismissible(
            key: ValueKey('notif_$index'),
            direction: DismissDirection.endToStart,
            onDismissed: (_) {
              HapticFeedback.mediumImpact();
              setState(() => _dismissedNotifs.add(index));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Notification dismissed',
                    style:
                        GoogleFonts.outfit(color: Colors.white, fontSize: 12),
                  ),
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  action: SnackBarAction(
                    label: 'Undo',
                    textColor: const Color(0xFFFF2D6F),
                    onPressed: () {
                      setState(() => _dismissedNotifs.remove(index));
                    },
                  ),
                  duration: const Duration(seconds: 3),
                ),
              );
            },
            background: Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFFEF4444).withValues(alpha: 0.3),
                    const Color(0xFFEF4444).withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              child: Icon(
                Icons.delete_rounded,
                color: const Color(0xFFEF4444).withValues(alpha: 0.8),
                size: 20,
              ),
            ),
            child: LauncherCard(
              margin: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFFFF2D6F).withValues(alpha: 0.15),
                          const Color(0xFF8B5CF6).withValues(alpha: 0.15),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.notifications_active_rounded,
                      color: const Color(0xFFFF6B9D).withValues(alpha: 0.8),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${notif.appName} • ${notif.title}',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          notif.body,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.35),
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // ORDERED SECTIONS — renders sections based on _widgetOrder
  // ═══════════════════════════════════════════════════════════════════

  List<Widget> _buildOrderedSections() {
    final List<Widget> sections = [];
    int staggerIdx = 0;

    // Filter to visible sections
    final visibleOrder =
        _widgetOrder.where((k) => !_hiddenSections.contains(k)).toList();

    for (int i = 0; i < visibleOrder.length; i++) {
      final key = visibleOrder[i];
      Widget? section;

      switch (key) {
        case 'greeting':
          section = _buildGreeting();
          break;
        case 'search':
          section = _buildSearchBar();
          break;
        case 'orb':
          section = _buildAiOrbWithVisualizer();
          break;
        case 'quick_actions':
          section = _buildQuickActions();
          break;
        case 'suggested_apps':
          section = const SmartSuggestionsWidget();
          break;
        case 'suggestions':
          section = _buildSuggestions();
          break;
        case 'now_card':
          section = NowCard(
              suggestion: _suggestions.isNotEmpty ? _suggestions.first : null);
          break;
        case 'today':
          if (_todayEvents.isNotEmpty) section = _buildTodaySection();
          break;
        case 'date_weather':
          section = _buildDateAndWeatherRow();
          break;
        case 'widgets':
          section = _buildWidgetGrid();
          break;
        case 'more':
          section = _buildEnhancedWidgetGrid();
          break;
        case 'focus':
          section = _buildFocusModeSection();
          break;
        case 'screen_time':
          section = _buildScreenTimeSection();
          break;
        case 'analytics':
          section = _buildAnalyticsSection();
          break;
        case 'notifications':
          if (_recentNotifs.isNotEmpty) section = _buildNotificationsSection();
          break;
      }

      if (section != null) {
        sections.add(_stagger(
            staggerIdx++, _wrapSectionForDrag(section, key, i)));
        // Clean, consistent vertical rhythm between sections (no busy dividers).
        if (i < visibleOrder.length - 1) {
          sections.add(const SizedBox(height: 12));
        }
      }
    }
    return sections;
  }

  // ═══════════════════════════════════════════════════════════════════
  // SECTION REORDER — used by the Customize sheet
  // ═══════════════════════════════════════════════════════════════════

  /// Moves a section one step within the *visible* ordering, translating the
  /// swap back into the full [_widgetOrder] (hidden sections stay put).
  void _moveSectionRelative(String key, int dir) {
    final visible = _widgetOrder
        .where((k) => !_hiddenSections.contains(k))
        .toList();
    final from = visible.indexOf(key);
    final to = from + dir;
    if (from < 0 || to < 0 || to >= visible.length) return;
    HapticFeedback.lightImpact();
    setState(() {
      final a = _widgetOrder.indexOf(visible[from]);
      final b = _widgetOrder.indexOf(visible[to]);
      final tmp = _widgetOrder[a];
      _widgetOrder[a] = _widgetOrder[b];
      _widgetOrder[b] = tmp;
    });
    LauncherMemoryService.instance.saveWidgetOrder(_widgetOrder);
  }

  // ── Drag & Drop Reorder ────────────────────────────────────────────
  // Namespace the drag payloads so a section ('sec:…') can never be
  // dropped onto a grid widget ('wid:…') and vice-versa.

  String _sectionDragId(String key) => 'sec:$key';
  String _widgetDragId(String key) => 'wid:$key';

  /// Wraps a whole section so it can be long-pressed and dragged onto
  /// another section to swap their positions.
  Widget _wrapSectionForDrag(Widget child, String key, int index) {
    final accent = _catalogAccents[index % _catalogAccents.length];
    return LongPressDraggable<String>(
      data: _sectionDragId(key),
      delay: const Duration(milliseconds: 220),
      feedback: _dragFeedbackPill(
          _sectionLabels[key] ?? key,
          _sectionIcons[key] ?? Icons.grid_view_rounded,
          accent),
      childWhenDragging: Opacity(opacity: 0.3, child: child),
      onDragStarted: () => HapticFeedback.mediumImpact(),
      child: DragTarget<String>(
        onWillAcceptWithDetails: (d) =>
            d.data.startsWith('sec:') && d.data != _sectionDragId(key),
        onAcceptWithDetails: (d) => _swapSectionDrag(d.data, key),
        builder: (context, candidate, rejected) {
          final hovering = candidate.isNotEmpty;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            decoration: hovering
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: accent.withValues(alpha: 0.7), width: 1.6),
                    boxShadow: [
                      BoxShadow(
                          color: accent.withValues(alpha: 0.25),
                          blurRadius: 16),
                    ],
                  )
                : null,
            child: child,
          );
        },
      ),
    );
  }

  /// Drop handler for sections: swaps the dragged section with the
  /// section it was dropped onto (visible-relative, like the sheet arrows).
  void _swapSectionDrag(String dragId, String targetKey) {
    if (!dragId.startsWith('sec:')) return;
    final fromKey = dragId.substring(4);
    if (fromKey == targetKey) return;
    final visible =
        _widgetOrder.where((k) => !_hiddenSections.contains(k)).toList();
    final from = visible.indexOf(fromKey);
    final to = visible.indexOf(targetKey);
    if (from < 0 || to < 0) return;
    HapticFeedback.lightImpact();
    setState(() {
      final a = _widgetOrder.indexOf(visible[from]);
      final b = _widgetOrder.indexOf(visible[to]);
      final tmp = _widgetOrder[a];
      _widgetOrder[a] = _widgetOrder[b];
      _widgetOrder[b] = tmp;
    });
    LauncherMemoryService.instance.saveWidgetOrder(_widgetOrder);
  }

  /// Drop handler for grid widgets: swaps the dragged widget with the
  /// one it was dropped onto in the *full* order so hidden widgets keep
  /// their place in the list.
  void _swapWidgetDrag(String dragId, String targetKey, SettingsProvider sp) {
    if (!dragId.startsWith('wid:')) return;
    final fromKey = dragId.substring(4);
    if (fromKey == targetKey) return;
    HapticFeedback.lightImpact();
    setState(() {
      final order = sp.launcherWidgetOrder;
      final a = order.indexOf(fromKey);
      final b = order.indexOf(targetKey);
      if (a < 0 || b < 0) return;
      final tmp = order[a];
      order[a] = order[b];
      order[b] = tmp;
    });
    sp.setLauncherWidgetOrder(List.of(sp.launcherWidgetOrder));
  }

  /// Compact pill shown under the finger while dragging.
  Widget _dragFeedbackPill(String label, IconData icon, Color accent) {
    return Material(
      color: Colors.transparent,
      elevation: 10,
      shadowColor: accent.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A1440), Color(0xFF140A22)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.7), width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: accent, size: 18),
            const SizedBox(width: 10),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.drag_indicator_rounded,
                color: Colors.white.withValues(alpha: 0.4), size: 16),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // ANALYTICS — track widget interactions
  // ═══════════════════════════════════════════════════════════════════

  void _trackInteraction(String widgetId, [String action = 'tap']) {
    LauncherMemoryService.instance.trackWidgetInteraction(widgetId, action);
  }

  // ═══════════════════════════════════════════════════════════════════
  // ACTIONS
  // ═══════════════════════════════════════════════════════════════════

  void _openNotifications() {
    HapticFeedback.lightImpact();
    _trackInteraction('notifications', 'open');
    widget.onCommand?.call('summarize notifications');
  }

  void _openSearch() {
    HapticFeedback.lightImpact();
    _trackInteraction('search', 'open');
    LauncherSearchBar.show(context);
  }

  /// Opens the full launcher catalog editor: every section + grid widget,
  /// with toggles, reorder arrows, widget sizes and a "Hidden & Removed"
  /// group so anything removed can be re-added.
  void _openCustomizeSheet() {
    HapticFeedback.lightImpact();
    _trackInteraction('customize', 'open');
    final sp = context.read<SettingsProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (ctx) => _LauncherCustomizeSheet(
        sectionOrder: List.from(_widgetOrder),
        hiddenSections: Set.from(_hiddenSections),
        widgetEnabled: Map.from(sp.launcherWidgetsEnabled),
        widgetSizes: Map.from(sp.launcherWidgetSizes),
        widgetOrder: List.from(sp.launcherWidgetOrder),
        onToggleSection: (key) {
          setState(() {
            if (!_hiddenSections.remove(key)) _hiddenSections.add(key);
          });
          LauncherMemoryService.instance.saveHiddenSections(_hiddenSections);
        },
        onMoveSection: (key, up) => _moveSectionRelative(key, up ? -1 : 1),
        onToggleWidget: (key) => sp.toggleLauncherWidget(key),
        onSetWidgetSize: (key, size) => sp.setWidgetSize(key, size),
        onMoveWidget: (key, up) {
          final visible = sp.launcherWidgetOrder
              .where((k) => (sp.launcherWidgetsEnabled[k] ?? false))
              .toList();
          final from = visible.indexOf(key);
          final to = from + (up ? -1 : 1);
          if (from < 0 || to < 0 || to >= visible.length) return;
          final order = List.of(sp.launcherWidgetOrder);
          final a = order.indexOf(visible[from]);
          final b = order.indexOf(visible[to]);
          final tmp = order[a];
          order[a] = order[b];
          order[b] = tmp;
          sp.setLauncherWidgetOrder(order);
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // GLASS SEARCH BAR — iOS 18 Liquid Glass style
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildSearchBar() {
    return LauncherCard(
      onTap: _openSearch,
      borderRadius: 24,
      margin: const EdgeInsets.symmetric(horizontal: 0),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            color: Colors.white.withValues(alpha: 0.4),
            size: 20,
          ),
          const SizedBox(width: 12),
          Text(
            'Search apps, contacts, web...',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.35),
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          const Spacer(),
          Icon(
            Icons.mic_rounded,
            color: Colors.white.withValues(alpha: 0.3),
            size: 18,
          ),
        ],
      ),
    );
  }

  void _handleSuggestion(String suggestion) {
    HapticFeedback.lightImpact();
    _trackInteraction('suggestion', suggestion);
    final lower = suggestion.toLowerCase();
    if (lower.contains('notification')) {
      _openNotifications();
    } else if (lower.contains('weather')) {
      widget.onCommand?.call(suggestion);
    } else if (lower.contains('reminder')) {
      widget.onCommand?.call(suggestion);
    } else if (lower.contains('music')) {
      widget.onCommand?.call(suggestion);
    } else if (lower.startsWith('open ')) {
      widget.onCommand?.call(suggestion);
    } else {
      widget.onCommand?.call(suggestion);
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // SCROLL HAPTICS — subtle vibration on section crossings
  // ═══════════════════════════════════════════════════════════════════

  int _lastDividerIndex = -1;

  bool _scrollUpdatePending = false;

  void _onScrollUpdate() {
    if (_scrollUpdatePending) return;
    _scrollUpdatePending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollUpdatePending = false;
      if (mounted) {
        final offset = _scrollController.offset;
        if ((offset - _scrollOffset).abs() > 8) {
          setState(() => _scrollOffset = offset);
        }
        // Scroll-to-top visibility
        final shouldShow = offset > 200;
        if (shouldShow != _showScrollToTop) {
          setState(() => _showScrollToTop = shouldShow);
        }
      }
    });
  }

  void _scrollToTop() {
    HapticFeedback.lightImpact();
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
    );
  }

  void _onScrollHaptic(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification && notification.depth == 0) {
      final pixels = notification.metrics.pixels;
      const dividerSpacing = 200.0;
      final currentDivider = (pixels / dividerSpacing).floor();
      if (currentDivider != _lastDividerIndex && currentDivider >= 0) {
        _lastDividerIndex = currentDivider;
        HapticFeedback.selectionClick();
      }
    }
  }

  void _openAppDrawer() {
    HapticFeedback.mediumImpact();
    widget.onOpenAppsDrawer?.call();
  }

  // ═══════════════════════════════════════════════════════════════════
  // PULL TO REFRESH — custom orb spinner
  // ═══════════════════════════════════════════════════════════════════

  Future<void> _onRefresh() async {
    HapticFeedback.mediumImpact();
    _refreshController.repeat();
    await _loadData();
    await Future.delayed(const Duration(milliseconds: 800));
    _refreshController.stop();
  }

  Widget _buildDock() {
    return CustomizableDock(
      onVoiceActivate: () => context.read<VoiceProvider>().startManualMicCallback?.call(),
      onOpenChat: widget.onOpenChat,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// CUSTOMIZE SHEET — full launcher catalog editor
// ═══════════════════════════════════════════════════════════════════════

const Map<String, String> _sectionLabels = {
  'greeting': 'Greeting',
  'search': 'Search Bar',
  'orb': 'AI Orb',
  'quick_actions': 'Quick Actions',
  'suggested_apps': 'Smart Suggestions',
  'suggestions': 'Suggestions',
  'now_card': 'Now Card',
  'today': "Today's Events",
  'date_weather': 'Date & Weather',
  'widgets': 'Widget Grid',
  'more': 'More',
  'focus': 'Focus Mode',
  'screen_time': 'Digital Wellbeing',
  'analytics': 'Analytics',
  'notifications': 'Notifications',
};

const Map<String, IconData> _sectionIcons = {
  'greeting': Icons.waving_hand_rounded,
  'search': Icons.search_rounded,
  'orb': Icons.auto_awesome_rounded,
  'quick_actions': Icons.bolt_rounded,
  'suggested_apps': Icons.apps_rounded,
  'suggestions': Icons.tips_and_updates_rounded,
  'now_card': Icons.today_rounded,
  'today': Icons.event_rounded,
  'date_weather': Icons.wb_sunny_rounded,
  'widgets': Icons.grid_view_rounded,
  'more': Icons.more_horiz_rounded,
  'focus': Icons.center_focus_strong_rounded,
  'screen_time': Icons.insights_rounded,
  'analytics': Icons.bar_chart_rounded,
  'notifications': Icons.notifications_rounded,
};

const Map<String, String> _widgetLabels = {
  'zero_two_companion': 'Zero Two Companion',
  'tasks': 'Tasks',
  'countdown': 'Countdown',
  'quick_settings': 'Quick Settings',
  'ai_quick_actions': 'AI Quick Actions',
  'conversation_context': 'Conversation Context',
  'wellness_dashboard': 'Wellness Dashboard',
  'music_player': 'Music Player',
  'activity_rings': 'Activity Rings',
  'world_clock': 'World Clock',
  'battery_tips': 'Battery Tips',
  'quick_notes': 'Quick Notes',
  'pomodoro': 'Pomodoro',
  'daily_quote': 'Daily Quote',
  'recent_apps': 'Recent Apps',
  'magic_ball': 'Magic 8 Ball',
  'system_stats': 'System Stats',
  'mini_calendar': 'Mini Calendar',
  'quick_contacts': 'Quick Contacts',
  'upcoming_events': 'Upcoming Events',
  'clock_face': 'Clock Face',
  'habit_tracker': 'Habit Tracker',
  'weather_forecast': 'Weather Forecast',
  'news_headlines': 'News Headlines',
  'weather_card': 'Weather Card',
  'focus_mode': 'Focus Mode',
  'screen_time': 'Screen Time',
  'date': 'Date',
  'analytics_dashboard': 'Analytics Dashboard',
  'crypto_tracker': 'Crypto Tracker',
  'ai_insights': 'AI Insights',
  'expense_tracker': 'Expense Tracker',
  'system_monitor': 'System Monitor',
  'notes': 'Notes',
  'smart_search': 'Smart Search',
  'smart_home': 'Smart Home',
};

const Map<String, IconData> _widgetIcons = {
  'zero_two_companion': Icons.favorite_rounded,
  'tasks': Icons.checklist_rounded,
  'countdown': Icons.timer_rounded,
  'quick_settings': Icons.settings_rounded,
  'ai_quick_actions': Icons.auto_awesome_rounded,
  'conversation_context': Icons.forum_rounded,
  'wellness_dashboard': Icons.spa_rounded,
  'music_player': Icons.music_note_rounded,
  'activity_rings': Icons.donut_large_rounded,
  'world_clock': Icons.public_rounded,
  'battery_tips': Icons.battery_charging_full_rounded,
  'quick_notes': Icons.sticky_note_2_rounded,
  'pomodoro': Icons.timelapse_rounded,
  'daily_quote': Icons.format_quote_rounded,
  'recent_apps': Icons.history_rounded,
  'magic_ball': Icons.circle_rounded,
  'system_stats': Icons.memory_rounded,
  'mini_calendar': Icons.calendar_month_rounded,
  'quick_contacts': Icons.contacts_rounded,
  'upcoming_events': Icons.event_rounded,
  'clock_face': Icons.schedule_rounded,
  'habit_tracker': Icons.repeat_rounded,
  'weather_forecast': Icons.cloud_rounded,
  'news_headlines': Icons.newspaper_rounded,
  'weather_card': Icons.cloud_queue_rounded,
  'focus_mode': Icons.center_focus_strong_rounded,
  'screen_time': Icons.insights_rounded,
  'date': Icons.today_rounded,
  'analytics_dashboard': Icons.bar_chart_rounded,
  'crypto_tracker': Icons.currency_bitcoin_rounded,
  'ai_insights': Icons.psychology_rounded,
  'expense_tracker': Icons.account_balance_wallet_rounded,
  'system_monitor': Icons.monitor_heart_rounded,
  'notes': Icons.note_alt_rounded,
  'smart_search': Icons.travel_explore_rounded,
  'smart_home': Icons.home_rounded,
};

const List<Color> _catalogAccents = [
  Color(0xFFFF2D6F),
  Color(0xFF8B5CF6),
  Color(0xFF06B6D4),
  Color(0xFFFFC107),
  Color(0xFF10B981),
  Color(0xFFF97316),
];

/// Keys that can actually render in the widget grid (mirrors the registry in
/// [_buildWidgetGrid]). Legacy keys (smart_home, weather_card, weather_forecast)
/// are excluded so the editor never offers something that can't be shown.
const List<String> _gridWidgetKeys = [
  'zero_two_companion',
  'tasks',
  'countdown',
  'quick_settings',
  'ai_quick_actions',
  'conversation_context',
  'wellness_dashboard',
  'music_player',
  'activity_rings',
  'world_clock',
  'battery_tips',
  'quick_notes',
  'pomodoro',
  'daily_quote',
  'recent_apps',
  'magic_ball',
  'system_stats',
  'mini_calendar',
  'quick_contacts',
  'upcoming_events',
  'clock_face',
  'habit_tracker',
  'news_headlines',
  'focus_mode',
  'screen_time',
  'date',
  'analytics_dashboard',
  'crypto_tracker',
  'ai_insights',
  'expense_tracker',
  'system_monitor',
  'notes',
  'smart_search',
];

class _LauncherCustomizeSheet extends StatefulWidget {
  final List<String> sectionOrder;
  final Set<String> hiddenSections;
  final Map<String, bool> widgetEnabled;
  final Map<String, String> widgetSizes;
  final List<String> widgetOrder;
  final void Function(String key) onToggleSection;
  final void Function(String key, bool up) onMoveSection;
  final void Function(String key) onToggleWidget;
  final void Function(String key, String size) onSetWidgetSize;
  final void Function(String key, bool up) onMoveWidget;

  const _LauncherCustomizeSheet({
    required this.sectionOrder,
    required this.hiddenSections,
    required this.widgetEnabled,
    required this.widgetSizes,
    required this.widgetOrder,
    required this.onToggleSection,
    required this.onMoveSection,
    required this.onToggleWidget,
    required this.onSetWidgetSize,
    required this.onMoveWidget,
  });

  @override
  State<_LauncherCustomizeSheet> createState() =>
      _LauncherCustomizeSheetState();
}

class _LauncherCustomizeSheetState extends State<_LauncherCustomizeSheet> {
  late final Set<String> _hidden = Set.from(widget.hiddenSections);
  late final Map<String, bool> _enabled = Map.from(widget.widgetEnabled);
  late final Map<String, String> _sizes = Map.from(widget.widgetSizes);
  late final List<String> _sectionOrder = List.from(widget.sectionOrder);
  late final List<String> _widgetOrder = List.from(widget.widgetOrder);

  List<String> get _visibleSections =>
      _sectionOrder.where((k) => !_hidden.contains(k)).toList();

  List<String> get _hiddenSections =>
      _sectionOrder.where(_hidden.contains).toList();

  List<String> get _enabledWidgets => _widgetOrder
      .where((k) => _enabled[k] == true && _gridWidgetKeys.contains(k))
      .toList();

  List<String> get _disabledWidgets => _gridWidgetKeys
      .where((k) => (_enabled[k] ?? false) == false)
      .toList();

  void _toggleSection(String key) {
    setState(() {
      if (!_hidden.remove(key)) _hidden.add(key);
    });
    widget.onToggleSection(key);
  }

  void _toggleWidget(String key) {
    final nowEnabled = !(_enabled[key] ?? true);
    setState(() {
      _enabled[key] = nowEnabled;
      if (nowEnabled && !_widgetOrder.contains(key)) {
        _widgetOrder.add(key);
      }
    });
    widget.onToggleWidget(key);
  }

  void _setSize(String key, String size) {
    setState(() => _sizes[key] = size);
    widget.onSetWidgetSize(key, size);
  }

  void _moveSection(String key, bool up) {
    final visible = _visibleSections;
    final from = visible.indexOf(key);
    final to = from + (up ? -1 : 1);
    if (from < 0 || to < 0 || to >= visible.length) return;
    setState(() => _swap(_sectionOrder, visible[from], visible[to]));
    widget.onMoveSection(key, up);
  }

  void _moveWidget(String key, bool up) {
    final visible = _enabledWidgets;
    final from = visible.indexOf(key);
    final to = from + (up ? -1 : 1);
    if (from < 0 || to < 0 || to >= visible.length) return;
    setState(() => _swap(_widgetOrder, visible[from], visible[to]));
    widget.onMoveWidget(key, up);
  }

  void _swap(List<String> list, String a, String b) {
    final i = list.indexOf(a);
    final j = list.indexOf(b);
    final tmp = list[i];
    list[i] = list[j];
    list[j] = tmp;
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    return Container(
      height: screenH * 0.9,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF241032), Color(0xFF12071E)],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              children: [
                const Icon(
                  Icons.tune_rounded,
                  color: LauncherColors.secondary,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Customize Launcher',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Show, hide, reorder and resize anything',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.4),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      color: Colors.white.withValues(alpha: 0.7),
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Color(0x33FFFFFF), height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                _groupHeader('Sections', _visibleSections.length),
                for (final key in _visibleSections)
                  _sectionRow(key, index: _visibleSections.indexOf(key)),
                if (_hiddenSections.isNotEmpty ||
                    _disabledWidgets.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _groupHeader(
                    'Hidden & Removed',
                    _hiddenSections.length + _disabledWidgets.length,
                    color: LauncherColors.red,
                  ),
                  for (final key in _hiddenSections) _hiddenRow(key, isWidget: false),
                  for (final key in _disabledWidgets) _hiddenRow(key, isWidget: true),
                ],
                const SizedBox(height: 20),
                _groupHeader('Grid Widgets', _enabledWidgets.length),
                for (final key in _enabledWidgets)
                  _widgetRow(key, index: _enabledWidgets.indexOf(key)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _groupHeader(String label, int count, {Color color = LauncherColors.secondary}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 13,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 9),
          Text(
            label.toUpperCase(),
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: GoogleFonts.orbitron(
                color: Colors.white.withValues(alpha: 0.45),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _accentFor(int index) => _catalogAccents[index % _catalogAccents.length];

  Widget _sectionRow(String key, {required int index}) {
    final accent = _accentFor(index);
    final upEnabled = index > 0;
    final downEnabled = index < _visibleSections.length - 1;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          _iconChip(_sectionIcons[key] ?? Icons.widgets_rounded, accent),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _sectionLabels[key] ?? key,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _moveArrow(up: true, enabled: upEnabled, onTap: () => _moveSection(key, true)),
          _moveArrow(up: false, enabled: downEnabled, onTap: () => _moveSection(key, false)),
          _toggleSwitch(
            value: true,
            onChanged: () => _toggleSection(key),
            color: LauncherColors.red,
          ),
        ],
      ),
    );
  }

  Widget _widgetRow(String key, {required int index}) {
    final accent = _accentFor(index);
    final upEnabled = index > 0;
    final downEnabled = index < _enabledWidgets.length - 1;
    final size = _sizes[key] ?? 'small';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          _iconChip(_widgetIcons[key] ?? Icons.widgets_rounded, accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _widgetLabels[key] ?? key,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                GestureDetector(
                  onTap: () => _showSizeChooser(key, accent),
                  child: Text(
                    _sizeName(size),
                    style: GoogleFonts.outfit(
                      color: accent.withValues(alpha: 0.8),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _moveArrow(up: true, enabled: upEnabled, onTap: () => _moveWidget(key, true)),
          _moveArrow(up: false, enabled: downEnabled, onTap: () => _moveWidget(key, false)),
          _toggleSwitch(
            value: true,
            onChanged: () => _toggleWidget(key),
            color: LauncherColors.red,
          ),
        ],
      ),
    );
  }

  Widget _hiddenRow(String key, {required bool isWidget}) {
    const accent = LauncherColors.red;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        children: [
          Opacity(
            opacity: 0.4,
            child: _iconChip(
              isWidget
                  ? _widgetIcons[key] ?? Icons.widgets_rounded
                  : _sectionIcons[key] ?? Icons.widgets_rounded,
              accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isWidget
                  ? (_widgetLabels[key] ?? key)
                  : (_sectionLabels[key] ?? key),
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.35),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            isWidget ? _sizeName(_sizes[key] ?? 'small') : '',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.25),
              fontSize: 10,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              HapticFeedback.mediumImpact();
              if (isWidget) {
                _toggleWidget(key);
              } else {
                _toggleSection(key);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF2D6F), Color(0xFF8B5CF6)],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF2D6F).withValues(alpha: 0.35),
                    blurRadius: 12,
                    spreadRadius: -3,
                  ),
                ],
              ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_rounded,
                        color: Colors.white, size: 14),
                  const SizedBox(width: 4),
                  Text(
                    'Add back',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconChip(IconData icon, Color accent) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.2),
            accent.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: accent.withValues(alpha: 0.2)),
      ),
      child: Icon(icon, color: accent, size: 18),
    );
  }

  Widget _moveArrow({
    required bool up,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Icon(
          up ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
          color: enabled
              ? Colors.white.withValues(alpha: 0.5)
              : Colors.white.withValues(alpha: 0.1),
          size: 20,
        ),
      ),
    );
  }

  Widget _toggleSwitch({
    required bool value,
    required VoidCallback onChanged,
    required Color color,
  }) {
    return GestureDetector(
      onTap: onChanged,
      child: Container(
        width: 34,
        height: 20,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: value ? color.withValues(alpha: 0.25) : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: value
                ? color.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: value ? color : Colors.white.withValues(alpha: 0.4),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }

  String _sizeName(String size) {
    switch (size) {
      case 'medium':
        return 'Medium';
      case 'large':
        return 'Large';
      default:
        return 'Small';
    }
  }

  void _showSizeChooser(String key, Color accent) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C0F2B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Widget Size',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _widgetLabels[key] ?? key,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              for (final (value, label, desc) in [
                ('small', 'Small', 'Half width, single row'),
                ('medium', 'Medium', 'Full width, single row'),
                ('large', 'Large', 'Full width, double height'),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GestureDetector(
                    onTap: () {
                      _setSize(key, value);
                      Navigator.pop(ctx);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: (_sizes[key] ?? 'small') == value
                            ? accent.withValues(alpha: 0.12)
                            : Colors.white.withValues(alpha: 0.03),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (_sizes[key] ?? 'small') == value
                              ? accent.withValues(alpha: 0.35)
                              : Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  desc,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.38),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if ((_sizes[key] ?? 'small') == value)
                            Icon(Icons.check_circle_rounded,
                                color: accent, size: 22),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// PREMIUM GLASS UI COMPONENTS
// ═══════════════════════════════════════════════════════════════════════

class _FrostedPill extends StatelessWidget {
  final Widget child;
  const _FrostedPill({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.06),
            Colors.white.withValues(alpha: 0.03),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 0.5,
        ),
      ),
      child: child,
    );
  }
}

class _GradientChip extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  const _GradientChip({required this.label, this.onTap});

  @override
  State<_GradientChip> createState() => _GradientChipState();
}

class _GradientChipState extends State<_GradientChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _pressController.forward(),
      onTapUp: (_) {
        _pressController.reverse();
        HapticFeedback.lightImpact();
        widget.onTap?.call();
      },
      onTapCancel: () => _pressController.reverse(),
      child: AnimatedBuilder(
        animation: _pressController,
        builder: (context, _) {
          final t = _pressController.value;
          final scale = 1.0 - t * 0.06;
          return Transform.scale(
            scale: scale,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.06 + t * 0.04),
                    Colors.white.withValues(alpha: 0.03 + t * 0.02),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: LauncherColors.secondary
                      .withValues(alpha: 0.12 + t * 0.1),
                  width: 0.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: LauncherColors.secondary
                        .withValues(alpha: 0.05 + t * 0.05),
                    blurRadius: 8 + t * 4,
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: Text(
                widget.label,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.75 + t * 0.15),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// PRESSABLE ACTION — scale + glow on tap
// ═══════════════════════════════════════════════════════════════════════

class _PressableAction extends StatefulWidget {
  final _QuickAction action;
  const _PressableAction({required this.action});

  @override
  State<_PressableAction> createState() => _PressableActionState();
}

class _PressableActionState extends State<_PressableAction>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.action;
    return GestureDetector(
      onTapDown: (_) => _pressController.forward(),
      onTapUp: (_) {
        _pressController.reverse();
        HapticFeedback.lightImpact();
        a.onTap();
      },
      onTapCancel: () => _pressController.reverse(),
      child: AnimatedBuilder(
        animation: _pressController,
        builder: (context, _) {
          final t = _pressController.value;
          final scale = 1.0 - t * 0.08;
          return Transform.scale(
            scale: scale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        a.color.withValues(alpha: 0.15 + t * 0.1),
                        a.color.withValues(alpha: 0.05),
                      ],
                    ),
                    border: Border.all(
                      color: a.color.withValues(alpha: 0.2 + t * 0.15),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: a.color.withValues(alpha: 0.1 + t * 0.1),
                        blurRadius: 16 + t * 8,
                        spreadRadius: -4,
                      ),
                    ],
                  ),
                  child: Icon(a.icon, color: a.color, size: 24),
                ),
                const SizedBox(height: 8),
                Text(
                  a.label,
                  style: GoogleFonts.outfit(
                    color: a.color.withValues(alpha: 0.7 + t * 0.2),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// BATTERY CUSTOM PAINTER
// ═══════════════════════════════════════════════════════════════════════

class _BatteryPainter extends CustomPainter {
  final double level;
  final bool isCharging;

  _BatteryPainter({required this.level, required this.isCharging});

  @override
  void paint(Canvas canvas, Size size) {
    final bodyPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 2, size.width * 0.85, size.height - 4),
      const Radius.circular(2),
    );
    canvas.drawRRect(bodyRect, bodyPaint);

    // Tip
    final tipPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.88,
          size.height * 0.3,
          size.width * 0.1,
          size.height * 0.4,
        ),
        const Radius.circular(1),
      ),
      tipPaint,
    );

    // Fill
    final fillColor = level > 0.2
        ? (isCharging ? const Color(0xFF00E676) : Colors.greenAccent)
        : Colors.redAccent;
    final fillPaint = Paint()..color = fillColor;
    final fillWidth = (size.width * 0.82) * level.clamp(0.0, 1.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(1.5, 3.5, fillWidth, size.height - 7),
        const Radius.circular(1),
      ),
      fillPaint,
    );
  }

  @override
  bool shouldRepaint(_BatteryPainter old) =>
      old.level != level || old.isCharging != isCharging;
}

// ═══════════════════════════════════════════════════════════════════════
// HELPER MODELS
// ═══════════════════════════════════════════════════════════════════════

class _QuickAction {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}

// ═══════════════════════════════════════════════════════════════════════
// CONFETTI PAINTER — Easter egg particle burst
// ═══════════════════════════════════════════════════════════════════════

class _ConfettiPainter extends CustomPainter {
  final double progress;

  _ConfettiPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);
    final colors = [
      const Color(0xFFFF2D6F),
      const Color(0xFF8B5CF6),
      const Color(0xFF06B6D4),
      const Color(0xFFF59E0B),
      const Color(0xFF00E676),
      const Color(0xFFFF6B9D),
      const Color(0xFFA855F7),
    ];

    for (int i = 0; i < 40; i++) {
      final startX = size.width * 0.5;
      final startY = size.height * 0.35;
      final angle = (i / 40) * 2 * math.pi + random.nextDouble() * 0.5;
      final velocity = 100 + random.nextDouble() * 200;
      final gravity = 300 * progress * progress;
      final t = progress;

      final x = startX + math.cos(angle) * velocity * t;
      final y = startY + math.sin(angle) * velocity * t * 0.6 + gravity;
      final rotation = t * (random.nextDouble() * 6 - 3);
      final opacity = (1.0 - t) * 0.9;

      if (opacity <= 0) continue;

      final color = colors[i % colors.length];
      final particleSize = 3.0 + random.nextDouble() * 4;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rotation);

      final paint = Paint()
        ..color = color.withValues(alpha: opacity)
        ..style = PaintingStyle.fill;

      if (i % 3 == 0) {
        // Rectangle confetti
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: particleSize * 2,
              height: particleSize,
            ),
            const Radius.circular(1),
          ),
          paint,
        );
      } else if (i % 3 == 1) {
        // Circle confetti
        canvas.drawCircle(Offset.zero, particleSize / 2, paint);
      } else {
        // Triangle confetti
        final path = Path()
          ..moveTo(0, -particleSize / 2)
          ..lineTo(particleSize / 2, particleSize / 2)
          ..lineTo(-particleSize / 2, particleSize / 2)
          ..close();
        canvas.drawPath(path, paint);
      }

      // Glow effect
      if (i % 5 == 0) {
        final glowPaint = Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: opacity * 0.3),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(center: Offset.zero, radius: particleSize * 2),
          );
        canvas.drawCircle(Offset.zero, particleSize * 2, glowPaint);
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}
