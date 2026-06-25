import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/screens/launcher/app_drawer_page.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';
import 'package:anime_waifu/services/launcher/launcher_selection_helper.dart';
import 'package:anime_waifu/services/launcher/launcher_search_service.dart';
import 'package:anime_waifu/widgets/launcher/gesture_controller.dart';
import 'package:anime_waifu/widgets/launcher/wallpaper_engine.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';
import 'package:anime_waifu/widgets/launcher/launcher_search_bar.dart';
import 'package:anime_waifu/widgets/launcher/quick_settings_panel.dart';
import 'package:anime_waifu/widgets/launcher/pomodoro_timer_widget.dart';
import 'package:anime_waifu/widgets/launcher/world_clock_widget.dart';
import 'package:anime_waifu/widgets/launcher/magic_eight_ball.dart';
import 'package:anime_waifu/widgets/launcher/daily_quote_widget.dart';
import 'package:anime_waifu/widgets/launcher/quick_notes_widget.dart';
import 'package:anime_waifu/widgets/launcher/battery_tips_widget.dart';

/// O2 Launcher Home Screen — the AI-first Android home screen replacement.
///
/// Replaces the traditional app grid with a conversational interface.
/// Features: animated AI orb, greeting, quick actions, suggestions, dock.
class O2LauncherHome extends StatefulWidget {
  const O2LauncherHome({super.key});

  @override
  State<O2LauncherHome> createState() => _O2LauncherHomeState();
}

class _O2LauncherHomeState extends State<O2LauncherHome>
    with TickerProviderStateMixin {
  // ── Animation Controllers ──────────────────────────────────────────────
  late final AnimationController _orbController;
  late final AnimationController _pulseController;
  late final AnimationController _fadeController;

  // ── State ──────────────────────────────────────────────────────────────
  List<InstalledApp> _recentApps = [];
  BatteryInfo _batteryInfo = const BatteryInfo(level: -1, isCharging: false);
  List<CalendarEvent> _todayEvents = [];
  List<NotificationInfo> _recentNotifs = [];
  bool _isLoading = true;
  String _greeting = '';
  String _userName = '';
  String _weatherText = '';
  final List<String> _suggestions = [];
  DateTime _now = DateTime.now();
  Timer? _clockTimer;
  int _notificationCount = 0;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadData();
    _startClock();
    _generateGreeting();
    _checkLauncherSelection();
    _initMemoryService();
  }

  void _initMemoryService() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await LauncherMemoryService.instance.initialize();
      } catch (_) {}
    });
  }

  void _checkLauncherSelection() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) {
        await LauncherSelectionHelper.instance.showIfNeeded(context);
      }
    });
  }

  void _initAnimations() {
    _orbController = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    )..repeat();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _fadeController.forward();
  }

  void _startClock() {
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  void _generateGreeting() {
    final hour = _now.hour;
    if (hour < 5) {
      _greeting = 'Good Night';
    } else if (hour < 12) {
      _greeting = 'Good Morning';
    } else if (hour < 17) {
      _greeting = 'Good Afternoon';
    } else if (hour < 21) {
      _greeting = 'Good Evening';
    } else {
      _greeting = 'Good Night';
    }
    _userName = UserProfileService.instance.name.isNotEmpty
        ? UserProfileService.instance.name
        : '';
    _suggestions.addAll([
      'Open WhatsApp',
      'Check notifications',
      'Continue coding',
      'What\'s the weather?',
      'Play music',
      'Set a reminder',
    ]);
  }

  Future<void> _loadData() async {
    try {
      final bridge = AndroidBridge.instance;
      final results = await Future.wait([
        bridge.getInstalledApps(includeSystem: false),
        bridge.getBatteryInfo(),
        bridge.getTodayEvents(),
        bridge.getRecentNotifications(limit: 10),
      ]);

      // Load weather
      String weather = '';
      try {
        if (WeatherService.isConfigured) {
          weather = await WeatherService.getFormattedWeather();
        }
      } catch (_) {}

      if (mounted) {
        setState(() {
          _recentApps = (results[0] as List<InstalledApp>)
              .take(6)
              .toList();
          _batteryInfo = results[1] as BatteryInfo;
          _todayEvents = results[2] as List<CalendarEvent>;
          _recentNotifs = results[3] as List<NotificationInfo>;
          _notificationCount = _recentNotifs.length;
          _weatherText = weather;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _orbController.dispose();
    _pulseController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final topPadding = MediaQuery.of(context).padding.top;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          // Launcher intercepts back — do nothing (stays on home)
          // Show exit dialog on double back
          _showExitDialog();
        }
      },
      child: GestureController(
      onDoubleTap: _onOrbTap,
      onSwipeLeft: _onOrbTap,
      onSwipeRight: _openAppDrawer,
      onLongPress: _openAppDrawer,
      child: Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // ── Blurred Background ────────────────────────────────────────
          _buildBackground(size),

          // ── Main Content ──────────────────────────────────────────────
          FadeTransition(
            opacity: _fadeController,
            child: SafeArea(
              child: Column(
                children: [
                  // Top Bar (clock, battery, notification badge)
                  _buildTopBar(),

                  // Main scrollable area
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 16),

                          // Greeting
                          _buildGreeting(),

                          const SizedBox(height: 24),

                          // AI Orb (center)
                          _buildAiOrb(),

                          const SizedBox(height: 24),

                          // Quick Action Tiles
                          _buildQuickActions(),

                          const SizedBox(height: 24),

                          // Suggestions
                          _buildSuggestions(),

                          const SizedBox(height: 24),

                          // Today's Events
                          if (_todayEvents.isNotEmpty) ...[
                            _buildTodaySection(),
                            const SizedBox(height: 24),
                          ],

                          // Quick Settings + World Clock row
                          Row(
                            children: [
                              Expanded(child: _buildQuickSettingsButton()),
                              const SizedBox(width: 12),
                              const Expanded(child: WorldClockWidget()),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // Battery Tips + Quick Notes row
                          Row(
                            children: [
                              const Expanded(child: BatteryTipsWidget()),
                              const SizedBox(width: 12),
                              const Expanded(child: QuickNotesWidget()),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // Pomodoro + Quote row
                          Row(
                            children: [
                              const Expanded(child: PomodoroTimerWidget()),
                              const SizedBox(width: 12),
                              const Expanded(child: DailyQuoteWidget()),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // Magic 8-Ball
                          const MagicEightBall(),

                          const SizedBox(height: 16),

                          // Recent Notifications
                          if (_recentNotifs.isNotEmpty) ...[
                            _buildNotificationsSection(),
                            const SizedBox(height: 24),
                          ],

                          const SizedBox(height: 80),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Dock
                  _buildDock(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Background ───────────────────────────────────────────────────────

  Widget _buildBackground(Size size) {
    return Positioned.fill(
      child: WallpaperEngine(
        style: WallpaperStyle.cosmic,
        primaryColor: const Color(0xFF0A0015),
        secondaryColor: const Color(0xFF2D0A4E),
        enableParticles: true,
        child: const SizedBox.expand(),
      ),
    );
  }

  // ── Top Bar ──────────────────────────────────────────────────────────

  Widget _buildTopBar() {
    final timeStr =
        '${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}';
    final dateStr =
        '${_now.day}/${_now.month}/${_now.year}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Row(
        children: [
          // Clock
          Text(
            timeStr,
            style: GoogleFonts.orbitron(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            dateStr,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 11,
            ),
          ),

          const Spacer(),

          // Weather
          if (_weatherText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                _weatherText,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 11,
                ),
              ),
            ),

          // Battery
          if (_batteryInfo.level >= 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _batteryInfo.isCharging
                        ? Icons.battery_charging_full_rounded
                        : Icons.battery_std_rounded,
                    size: 14,
                    color: _batteryInfo.level > 20
                        ? Colors.greenAccent
                        : Colors.redAccent,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${_batteryInfo.level}%',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),

          // Notification badge
          if (_notificationCount > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFFF2D6F).withValues(alpha: 0.9),
                shape: BoxShape.circle,
              ),
              child: Text(
                '$_notificationCount',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Greeting ─────────────────────────────────────────────────────────

  Widget _buildGreeting() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$_greeting${_userName.isNotEmpty ? ', $_userName' : ''}',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'How can I help you?',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.45),
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }

  // ── AI Orb ───────────────────────────────────────────────────────────

  Widget _buildAiOrb() {
    return Center(
      child: GestureDetector(
        onTap: _onOrbTap,
        onLongPress: _onOrbLongPress,
        child: AnimatedBuilder(
          animation: Listenable.merge([_orbController, _pulseController]),
          builder: (context, child) {
            final pulseValue = _pulseController.value;
            final orbSize = 120.0 + (pulseValue * 8);

            return Container(
              width: orbSize,
              height: orbSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFFF2D6F).withValues(alpha: 0.6 + pulseValue * 0.2),
                    const Color(0xFF6B21A8).withValues(alpha: 0.4),
                    const Color(0xFF0A0015).withValues(alpha: 0.8),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF2D6F)
                        .withValues(alpha: 0.3 + pulseValue * 0.2),
                    blurRadius: 40 + pulseValue * 20,
                    spreadRadius: -5,
                  ),
                  BoxShadow(
                    color: const Color(0xFF6B21A8)
                        .withValues(alpha: 0.2 + pulseValue * 0.1),
                    blurRadius: 60 + pulseValue * 30,
                    spreadRadius: -10,
                  ),
                ],
              ),
              child: Center(
                child: Container(
                  width: orbSize * 0.5,
                  height: orbSize * 0.5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.8),
                        const Color(0xFFFF2D6F).withValues(alpha: 0.6),
                      ],
                    ),
                  ),
                  child: Icon(
                    Icons.mic_rounded,
                    color: Colors.white.withValues(alpha: 0.9),
                    size: 30,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _onOrbTap() {
    HapticFeedback.mediumImpact();
    // Navigate to chat
    Navigator.of(context).pushNamed('/launcher-chat');
  }

  void _onOrbLongPress() {
    HapticFeedback.heavyImpact();
    // Start voice mode — trigger wake word listening
    Navigator.of(context).pushNamed('/launcher-chat', arguments: {'voiceMode': true});
  }

  // ── Quick Actions ────────────────────────────────────────────────────

  Widget _buildQuickActions() {
    final actions = [
      _QuickAction(icon: Icons.mic_rounded, label: 'Speak', color: const Color(0xFFFF2D6F), onTap: _onOrbLongPress),
      _QuickAction(icon: Icons.chat_rounded, label: 'Chat', color: const Color(0xFF8B5CF6), onTap: _onOrbTap),
      _QuickAction(icon: Icons.search_rounded, label: 'Search', color: const Color(0xFF06B6D4), onTap: _openSearch),
      _QuickAction(icon: Icons.notifications_rounded, label: 'Notifs', color: const Color(0xFFF59E0B), onTap: _openNotifications),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: actions.map((action) {
        return GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            action.onTap();
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: action.color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: action.color.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(
                  action.icon,
                  color: action.color,
                  size: 24,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                action.label,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ── Suggestions ──────────────────────────────────────────────────────

  Widget _buildSuggestions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SUGGESTIONS',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.35),
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _suggestions.map((s) {
            return GestureDetector(
              onTap: () => _handleSuggestion(s),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Text(
                  s,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ── Today Section ────────────────────────────────────────────────────

  Widget _buildTodaySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'TODAY',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.35),
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 10),
        ..._todayEvents.take(3).map((event) {
          final timeStr =
              '${event.start.hour.toString().padLeft(2, '0')}:${event.start.minute.toString().padLeft(2, '0')}';
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B5CF6),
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
                            color: Colors.white.withValues(alpha: 0.4),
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
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ── Notifications Section ────────────────────────────────────────────

  Widget _buildNotificationsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'RECENT',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.35),
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 2,
              ),
            ),
            const Spacer(),
            Text(
              '${_recentNotifs.length} notifications',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.3),
                fontSize: 10,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ..._recentNotifs.take(4).map((notif) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.notifications_active_rounded,
                    color: Colors.white.withValues(alpha: 0.5),
                    size: 16,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${notif.appName} • ${notif.title}',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        notif.body,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.4),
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
          );
        }),
      ],
    );
  }

  // ── Bottom Dock ──────────────────────────────────────────────────────

  Widget _buildDock() {
    final dockApps = _recentApps.take(5).toList();

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.06),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Phone
          _DockIcon(
            icon: Icons.phone_rounded,
            color: Colors.greenAccent,
            onTap: () => AndroidBridge.instance.openApp('com.android.dialer'),
          ),
          // Messages
          _DockIcon(
            icon: Icons.chat_bubble_rounded,
            color: const Color(0xFF06B6D4),
            onTap: () => AndroidBridge.instance.openApp('com.android.mms'),
          ),
          // AI Center (larger)
          GestureDetector(
            onTap: _onOrbTap,
            onLongPress: _onOrbLongPress,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF2D6F), Color(0xFF8B5CF6)],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF2D6F).withValues(alpha: 0.4),
                    blurRadius: 16,
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
          // Browser
          _DockIcon(
            icon: Icons.language_rounded,
            color: const Color(0xFFF59E0B),
            onTap: () => AndroidBridge.instance.openApp('com.android.chrome'),
          ),
          // Camera
          _DockIcon(
            icon: Icons.camera_alt_rounded,
            color: Colors.white70,
            onTap: () => AndroidBridge.instance.openApp('com.android.camera'),
          ),
        ],
      ),
    );
  }

  // ── Actions ──────────────────────────────────────────────────────────

  void _openAppDrawer() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const AppDrawerPage(),
        transitionsBuilder: (_, animation, __, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  void _openNotifications() {
    // Navigate to notifications section
  }

  void _openSearch() {
    HapticFeedback.lightImpact();
    LauncherSearchBar.show(context);
  }

  void _openQuickSettings() {
    HapticFeedback.lightImpact();
    QuickSettingsPanel.show(context);
  }

  Widget _buildQuickSettingsButton() {
    return GestureDetector(
      onTap: _openQuickSettings,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.tune_rounded,
              color: Colors.white.withValues(alpha: 0.5),
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              'Settings',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleSuggestion(String suggestion) {
    HapticFeedback.lightImpact();
    // Send to chat with the suggestion as the initial message
    Navigator.of(context).pushNamed(
      '/launcher-chat',
      arguments: {'initialMessage': suggestion},
    );
  }

  DateTime? _lastBackPress;

  void _showExitDialog() {
    final now = DateTime.now();
    if (_lastBackPress != null && now.difference(_lastBackPress!) < const Duration(seconds: 2)) {
      // Double back within 2 seconds — exit
      SystemNavigator.pop();
    } else {
      _lastBackPress = now;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Press back again to exit',
            style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.8)),
          ),
          backgroundColor: const Color(0xFF1A0030),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Helper Models & Widgets
// ═══════════════════════════════════════════════════════════════════════════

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

class _DockIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _DockIcon({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}
