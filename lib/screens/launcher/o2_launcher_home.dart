import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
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
import 'package:anime_waifu/widgets/launcher/weather_forecast_widget.dart';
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
import 'package:anime_waifu/widgets/launcher/smart_home_widget.dart';
import 'package:anime_waifu/widgets/launcher/wellness_dashboard_widget.dart';
import 'package:anime_waifu/widgets/launcher/customizable_dock.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:provider/provider.dart';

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
  bool _isCustomizing = false;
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
      } catch (_) {}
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
    )..forward();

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
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  void _generateSuggestions() {
    _suggestions
      ..clear()
      ..addAll([
        "What's the weather?",
        'Check notifications',
        'Set a reminder',
        'Play music',
        'Open WhatsApp',
      ]);
    _userName = UserProfileService.instance.name.isNotEmpty
        ? UserProfileService.instance.name
        : '';
  }

  Future<void> _loadSmartSuggestions() async {
    if (!mounted) return;
    final scores = <String, double>{};
    final names = <String, String>{};

    void add(String pkg, String name, double weight) {
      if (pkg.isEmpty || name.isEmpty) return;
      scores[pkg] = (scores[pkg] ?? 0) + weight;
      names[pkg] = name;
    }

    try {
      final bridge = AndroidBridge.instance;
      final hour = DateTime.now().hour;

      final hourly =
          await LauncherMemoryService.instance.getHourlySuggestions(hour);
      for (var i = 0; i < hourly.length; i++) {
        add(
          hourly[i]['package_name'] as String? ?? '',
          hourly[i]['app_name'] as String? ?? '',
          (hourly.length - i) * 3.0,
        );
      }

      final usage = await bridge.getUsageStats();
      final top = usage.apps.take(10).toList();
      for (var i = 0; i < top.length; i++) {
        add(top[i].packageName, top[i].name, (top.length - i) * 1.0);
      }

      final recents = await bridge.getRecentApps(limit: 8);
      for (var i = 0; i < recents.length; i++) {
        add(recents[i].packageName, recents[i].name,
            (recents.length - i) * 0.8);
      }
    } catch (_) {}

    if (!mounted) return;

    final ranked = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final fresh = ranked.take(4).map((e) {
      final name = names[e.key] ?? '';
      return 'Open $name';
    }).toList();

    fresh.add("What's the weather?");
    fresh
        .add(_notificationCount > 0 ? 'Check notifications' : 'Set a reminder');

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
                    backgroundColor: const Color(0xFF1A1025),
                    color: const Color(0xFFFF2D6F),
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
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 16),
                            ..._buildOrderedSections(),
                            // Bottom padding for dock
                            const SizedBox(height: 96),
                          ],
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
                      width: 44,
                      height: 44,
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
        final t = animation.value;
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.05),
              Colors.white.withValues(alpha: 0.02),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
            width: 0.5,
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
                  '$_greeting${_userName.isNotEmpty ? ', $_userName' : ''}',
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
          'How can I help you today?',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 15,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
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

  Widget _buildGradientDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.transparent,
              const Color(0xFF8B5CF6).withValues(alpha: 0.15),
              const Color(0xFFFF2D6F).withValues(alpha: 0.1),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // AI ORB WITH VISUALIZER — orb + audio-reactive bars
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildAiOrbWithVisualizer() {
    return Column(
      children: [
        _buildAiOrb(),
        if (widget.isListening) ...[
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
            final spin = _orbSpinController.value;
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

                  // Ambient floating particles (background layer)
                  ...List.generate(12, (i) {
                    final speed = 0.3 + (i % 4) * 0.15;
                    final pAngle =
                        (spin * speed * 2 * math.pi) + (i * math.pi / 6);
                    final pRadius = orbSize * (0.35 + (i % 3) * 0.12);
                    final px = math.cos(pAngle) * pRadius;
                    final py = math.sin(pAngle) * pRadius;
                    final pSize = 1.0 + (i % 3).toDouble();
                    final pAlpha = 0.12 + pulse * 0.08 + (i % 2) * 0.05;
                    return Transform.translate(
                      offset: Offset(px, py),
                      child: Container(
                        width: pSize,
                        height: pSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i % 3 == 0
                              ? const Color(0xFFFF2D6F)
                                  .withValues(alpha: pAlpha)
                              : i % 3 == 1
                                  ? const Color(0xFF8B5CF6)
                                      .withValues(alpha: pAlpha)
                                  : const Color(0xFF06B6D4)
                                      .withValues(alpha: pAlpha),
                        ),
                      ),
                    );
                  }),

                  // Particle dots
                  ...List.generate(8, (i) {
                    final angle = (spin * 2 * math.pi) + (i * math.pi / 4);
                    final radius = orbSize * 0.48;
                    final dx = math.cos(angle) * radius;
                    final dy = math.sin(angle) * radius;
                    final dotSize = 2.0 + (i % 3).toDouble();
                    final dotOpacity = 0.3 + (pulse * 0.3) + (i % 2) * 0.1;
                    return Transform.translate(
                      offset: Offset(dx, dy),
                      child: Container(
                        width: dotSize,
                        height: dotSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i.isEven
                              ? const Color(0xFFFF2D6F)
                                  .withValues(alpha: dotOpacity)
                              : const Color(0xFF8B5CF6)
                                  .withValues(alpha: dotOpacity),
                          boxShadow: [
                            BoxShadow(
                              color: (i.isEven
                                      ? const Color(0xFFFF2D6F)
                                      : const Color(0xFF8B5CF6))
                                  .withValues(alpha: dotOpacity * 0.5),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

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
                              : Icons.auto_awesome_rounded,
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
    widget.onOpenChat?.call();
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
                  widget.onVoiceActivate?.call();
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
    return const Row(
      children: [
        Expanded(child: DateWidget()),
        SizedBox(width: 12),
        Expanded(child: WeatherCardWidget()),
      ],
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
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnalyticsDashboardWidget(),
      ],
    );
  }

  Widget _buildScreenTimeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          label: 'Digital Wellbeing',
          trailing: GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              setState(() => _isCustomizing = !_isCustomizing);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _isCustomizing
                    ? LauncherColors.secondary.withValues(alpha: 0.15)
                    : Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _isCustomizing
                      ? LauncherColors.secondary.withValues(alpha: 0.3)
                      : Colors.white.withValues(alpha: 0.08),
                  width: 0.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _isCustomizing ? Icons.check_rounded : Icons.tune_rounded,
                    color: _isCustomizing
                        ? LauncherColors.secondary
                        : Colors.white.withValues(alpha: 0.4),
                    size: 12,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _isCustomizing ? 'Done' : 'Edit',
                    style: GoogleFonts.outfit(
                      color: _isCustomizing
                          ? LauncherColors.secondary
                          : Colors.white.withValues(alpha: 0.4),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const ScreenTimeTrackerWidget(),
      ],
    );
  }

  // Enhanced widget grid — all widgets now in dynamic _buildWidgetGrid
  Widget _buildEnhancedWidgetGrid() => const SizedBox.shrink();

  Widget _buildWidgetGrid() {
    final Map<String, Widget Function()> widgetRegistry = {
      'quick_settings': () => const QuickSettingsGrid(),
      'ai_quick_actions': () => AiQuickActionsWidget(
            onOpenChat: widget.onOpenChat,
            onVoiceActivate: widget.onVoiceActivate,
            onCommand: widget.onCommand,
          ),
      'conversation_context': () => const ConversationContextWidget(),
      'smart_home': () => const SmartHomeWidget(),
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
      'weather_forecast': () => const WeatherForecastWidget(),
      'news_headlines': () => const NewsHeadlinesWidget(),
      'weather_card': () => const WeatherCardWidget(),
      'focus_mode': () => const FocusModeWidget(),
      'screen_time': () => const ScreenTimeTrackerWidget(),
      'date': () => const DateWidget(),
      'analytics_dashboard': () => const AnalyticsDashboardWidget(),
      'crypto_tracker': () => const CryptoTrackerWidget(),
      'ai_insights': () => const AIInsightsWidget(),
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
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: order.length,
          onReorder: (oldIndex, newIndex) {
            if (oldIndex >= order.length || newIndex > order.length) return;
            final moved = order.removeAt(oldIndex);
            order.insert(
                newIndex > order.length ? order.length : newIndex, moved);
            sp.setLauncherWidgetOrder(List.from(order));
          },
          proxyDecorator: (child, index, animation) {
            return Material(
              elevation: 4,
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: child,
            );
          },
          itemBuilder: (context, index) {
            final key = order[index];
            final size = sizes[key] ?? 'small';
            final isFullWidth = size == 'medium' || size == 'large';
            final isLarge = size == 'large';
            final builder = widgetRegistry[key];
            if (builder == null) return const SizedBox.shrink();
            return Padding(
              key: ValueKey('widget_$key'),
              padding: const EdgeInsets.only(bottom: 12),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutBack,
                      ),
                      child: child,
                    ),
                  );
                },
                child: GestureDetector(
                  onLongPressStart: (_) {
                    HapticFeedback.mediumImpact();
                    _showWidgetSizeMenu(context, key, sp);
                  },
                  child: SizedBox(
                    width: isFullWidth ? double.infinity : null,
                    child: isLarge
                        ? SizedBox(
                            height: 280,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text('Large',
                                      style: GoogleFonts.outfit(
                                          color: Colors.white70,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600)),
                                ),
                                Expanded(child: builder()),
                              ],
                            ),
                          )
                        : SizedBox(
                            width: isFullWidth
                                ? double.infinity
                                : (MediaQuery.of(context).size.width - 48) / 2,
                            child: builder(),
                          ),
                  ),
                ),
              ),
            );
          },
        ),
        if (_isCustomizing)
          PremiumGlassCard(
            accentColor: GlassAccents.cyan,
            onTap: () => _showAddWidgetMenu(),
            child: const SizedBox(
              height: 80,
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_circle_outline, color: Colors.white70, size: 28),
                    SizedBox(width: 8),
                    Text('Add Widget', style: TextStyle(color: Colors.white70, fontSize: 15)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _showAddWidgetMenu() {
    final sp = context.read<SettingsProvider>();
    final disabledWidgets = sp.launcherWidgetsEnabled.keys
        .where((key) => !(sp.launcherWidgetsEnabled[key] ?? false))
        .toList();
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Add Widget', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (disabledWidgets.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('All widgets are already enabled!', style: TextStyle(color: Colors.white54)),
              )
            else
              ...disabledWidgets.map((key) => ListTile(
                leading: const Icon(Icons.widgets, color: Colors.white70),
                title: Text(key.replaceAll('_', ' ').split(' ').map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '').join(' ')),
                onTap: () {
                  sp.toggleLauncherWidget(key);
                  Navigator.pop(ctx);
                },
              )),
          ],
        ),
      ),
    );
  }

  void _showWidgetSizeMenu(
      BuildContext context, String widgetKey, SettingsProvider sp) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1025),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Widget Size',
                    style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                _sizeOption(ctx, widgetKey, 'small', 'Small',
                    'Half width, single row', sp),
                const SizedBox(height: 8),
                _sizeOption(ctx, widgetKey, 'medium', 'Medium',
                    'Full width, single row', sp),
                const SizedBox(height: 8),
                _sizeOption(ctx, widgetKey, 'large', 'Large',
                    'Full width, double height', sp),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sizeOption(BuildContext ctx, String widgetKey, String value,
      String label, String desc, SettingsProvider sp) {
    final current = sp.launcherWidgetSizes[widgetKey] ?? 'small';
    final selected = current == value;
    return GestureDetector(
      onTap: () {
        sp.setWidgetSize(widgetKey, value);
        Navigator.pop(ctx);
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFFF2D6F).withValues(alpha: 0.1)
              : Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? const Color(0xFFFF2D6F).withValues(alpha: 0.3)
                : Colors.white.withValues(alpha: 0.06),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  Text(desc,
                      style: GoogleFonts.outfit(
                          color: Colors.white38, fontSize: 11)),
                ],
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle_rounded,
                  color: Color(0xFFFF2D6F), size: 22),
          ],
        ),
      ),
    );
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
                  backgroundColor: const Color(0xFF1A1025),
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
        if (_isCustomizing) {
          final realIndex = _widgetOrder.indexOf(key);
          sections.add(_wrapWithReorderHandle(
            _stagger(staggerIdx++, section),
            key,
            realIndex,
          ));
        } else {
          sections.add(_stagger(staggerIdx++, section));
        }
        // Add divider between sections, but not after the last one
        if (i < visibleOrder.length - 1) {
          sections.add(_buildGradientDivider());
        }
      }
    }
    return sections;
  }

  // ═══════════════════════════════════════════════════════════════════
  // WIDGET REORDER — drag handles when customizing
  // ═══════════════════════════════════════════════════════════════════

  Widget _wrapWithReorderHandle(Widget child, String sectionKey, int index) {
    if (!_isCustomizing) return child;
    final isHidden = _hiddenSections.contains(sectionKey);
    return Column(
      children: [
        Row(
          children: [
            // Drag handle icon
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: const Color(0xFF8B5CF6).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.2),
                  width: 0.5,
                ),
              ),
              child: Icon(
                Icons.drag_handle_rounded,
                color: const Color(0xFF8B5CF6).withValues(alpha: 0.7),
                size: 16,
              ),
            ),
            const SizedBox(width: 8),
            // Section name
            Expanded(
              child: Text(
                sectionKey.replaceAll('_', ' ').toUpperCase(),
                style: GoogleFonts.outfit(
                  color: isHidden
                      ? Colors.white.withValues(alpha: 0.2)
                      : const Color(0xFF8B5CF6).withValues(alpha: 0.5),
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            // Visibility toggle
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                setState(() {
                  if (_hiddenSections.contains(sectionKey)) {
                    _hiddenSections.remove(sectionKey);
                  } else {
                    _hiddenSections.add(sectionKey);
                  }
                });
                LauncherMemoryService.instance
                    .saveHiddenSections(_hiddenSections);
              },
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isHidden
                      ? const Color(0xFFEF4444).withValues(alpha: 0.1)
                      : const Color(0xFF00E676).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isHidden
                        ? const Color(0xFFEF4444).withValues(alpha: 0.2)
                        : const Color(0xFF00E676).withValues(alpha: 0.2),
                    width: 0.5,
                  ),
                ),
                child: Icon(
                  isHidden
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: isHidden
                      ? const Color(0xFFEF4444).withValues(alpha: 0.6)
                      : const Color(0xFF00E676).withValues(alpha: 0.6),
                  size: 14,
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Up/Down arrows
            GestureDetector(
              onTap: index > 0 ? () => _moveWidgetUp(index) : null,
              child: Icon(
                Icons.keyboard_arrow_up_rounded,
                color: index > 0
                    ? Colors.white.withValues(alpha: 0.5)
                    : Colors.white.withValues(alpha: 0.1),
                size: 18,
              ),
            ),
            GestureDetector(
              onTap: index < _widgetOrder.length - 1
                  ? () => _moveWidgetDown(index)
                  : null,
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: index < _widgetOrder.length - 1
                    ? Colors.white.withValues(alpha: 0.5)
                    : Colors.white.withValues(alpha: 0.1),
                size: 18,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Dimmed overlay when hidden
        if (isHidden)
          Opacity(
            opacity: 0.3,
            child: child,
          )
        else
          child,
      ],
    );
  }

  void _moveWidgetUp(int index) {
    if (index <= 0) return;
    HapticFeedback.lightImpact();
    setState(() {
      final temp = _widgetOrder[index];
      _widgetOrder[index] = _widgetOrder[index - 1];
      _widgetOrder[index - 1] = temp;
    });
    LauncherMemoryService.instance.saveWidgetOrder(_widgetOrder);
  }

  void _moveWidgetDown(int index) {
    if (index >= _widgetOrder.length - 1) return;
    HapticFeedback.lightImpact();
    setState(() {
      final temp = _widgetOrder[index];
      _widgetOrder[index] = _widgetOrder[index + 1];
      _widgetOrder[index + 1] = temp;
    });
    LauncherMemoryService.instance.saveWidgetOrder(_widgetOrder);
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
    widget.onCommand?.call(suggestion);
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
      onVoiceActivate: widget.onVoiceActivate,
      onOpenChat: widget.onOpenChat,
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
