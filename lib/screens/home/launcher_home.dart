import 'dart:async';

import 'package:anime_waifu/main.dart' show themeNotifier;
import 'package:anime_waifu/screens/home/widgets/ai_greeting.dart';
import 'package:anime_waifu/screens/home/widgets/ai_mood_indicator.dart';
import 'package:anime_waifu/screens/home/widgets/ai_orb.dart';
import 'package:anime_waifu/screens/home/widgets/ascii_art.dart';
import 'package:anime_waifu/screens/home/widgets/battery_tips.dart';
import 'package:anime_waifu/screens/home/widgets/bottom_dock.dart';
import 'package:anime_waifu/screens/home/widgets/calendar_events.dart';
import 'package:anime_waifu/screens/home/widgets/clipboard_manager.dart';
import 'package:anime_waifu/screens/home/widgets/daily_quote.dart';
import 'package:anime_waifu/screens/home/widgets/device_info.dart';
import 'package:anime_waifu/screens/home/widgets/favorite_contacts.dart';
import 'package:anime_waifu/screens/home/widgets/habit_tracker.dart';
import 'package:anime_waifu/screens/home/widgets/launcher_search_bar.dart';
import 'package:anime_waifu/screens/home/widgets/large_clock.dart';
import 'package:anime_waifu/screens/home/widgets/music_player_widget.dart';
import 'package:anime_waifu/screens/home/widgets/network_speed.dart';
import 'package:anime_waifu/screens/home/widgets/pomodoro_timer.dart';
import 'package:anime_waifu/screens/home/widgets/placeholder_image.dart';
import 'package:anime_waifu/screens/home/widgets/quick_actions.dart';
import 'package:anime_waifu/screens/home/widgets/quick_notes.dart';
import 'package:anime_waifu/screens/home/widgets/quick_settings.dart';
import 'package:anime_waifu/screens/home/widgets/quick_tools_grid.dart';
import 'package:anime_waifu/screens/home/widgets/random_decision_maker.dart';
import 'package:anime_waifu/screens/home/widgets/recent_apps_row.dart';
import 'package:anime_waifu/screens/home/widgets/status_bar.dart';
import 'package:anime_waifu/screens/home/widgets/suggestion_cards.dart';
import 'package:anime_waifu/screens/home/widgets/system_info.dart';
import 'package:anime_waifu/screens/home/widgets/tip_calculator.dart';
import 'package:anime_waifu/screens/home/widgets/word_of_the_day.dart';
import 'package:anime_waifu/screens/home/widgets/world_clock.dart';
import 'package:device_apps/device_apps.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LauncherHome extends StatefulWidget {
  final VoidCallback? onOpenChat;
  final VoidCallback? onOpenFeatures;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenAppsDrawer;
  final VoidCallback? onVoiceActivate;
  final Function(String)? onCommand;
  final bool isListening;

  const LauncherHome({
    super.key,
    this.onOpenChat,
    this.onOpenFeatures,
    this.onOpenSettings,
    this.onOpenAppsDrawer,
    this.onVoiceActivate,
    this.onCommand,
    this.isListening = false,
  });

  @override
  State<LauncherHome> createState() => _LauncherHomeState();
}

class _LauncherHomeState extends State<LauncherHome>
    with SingleTickerProviderStateMixin {
  List<RecentApp> _recentApps = [];
  List<DockApp> _dockApps = [];
  bool _isLoadingApps = true;
  late AnimationController _fadeController;
  double _dragExtent = 0;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
    _loadApps();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadApps() async {
    try {
      final apps = await DeviceApps.getInstalledApplications(
        includeAppIcons: true,
        onlyAppsWithLaunchIntent: true,
      );

      apps.sort((a, b) => a.appName.compareTo(b.appName));

      final dockPackages = [
        'com.android.dialer',
        'com.android.mms',
        'com.android.chrome',
        'com.whatsapp',
      ];

      final dockItems = <DockApp>[];
      for (final pkg in dockPackages) {
        final match = apps.where((a) => a.packageName == pkg);
        if (match.isNotEmpty) {
          final app = match.first;
          dockItems.add(DockApp(
            name: app.appName,
            packageName: app.packageName,
            icon: app is ApplicationWithIcon ? app.icon : null,
          ));
        }
      }

      if (dockItems.length < 4) {
        for (final app in apps) {
          if (dockItems.length >= 4) break;
          if (dockItems.any((d) => d.packageName == app.packageName)) continue;
          dockItems.add(DockApp(
            name: app.appName,
            packageName: app.packageName,
            icon: app is ApplicationWithIcon ? app.icon : null,
          ));
        }
      }

      final recent = apps.take(8).map((a) => RecentApp(
        name: a.appName,
        packageName: a.packageName,
        icon: a is ApplicationWithIcon ? a.icon : null,
      )).toList();

      if (mounted) {
        setState(() {
          _dockApps = dockItems;
          _recentApps = recent;
          _isLoadingApps = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingApps = false);
      }
    }
  }

  void _handleSuggestion(String suggestion) {
    final lower = suggestion.toLowerCase();
    if (lower.contains('whatsapp') || lower.contains('message')) {
      _launchApp('com.whatsapp');
    } else if (lower.contains('leetcode')) {
      _launchApp('com.leetcode');
    } else if (lower.contains('music') || lower.contains('spotify')) {
      _launchApp('com.spotify.music');
    } else if (lower.contains('calendar')) {
      _launchApp('com.google.android.calendar');
    } else if (lower.contains('notification')) {
      widget.onCommand?.call('summarize notifications');
    } else if (lower.contains('weather')) {
      widget.onCommand?.call('what is the weather');
    } else {
      widget.onCommand?.call(suggestion);
    }
  }

  Future<void> _launchApp(String packageName) async {
    try {
      await DeviceApps.openApp(packageName);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final accent = themeNotifier.value.index == 0
        ? const Color(0xFFFF0057)
        : const Color(0xFF00D1FF);

    return Scaffold(
      backgroundColor: const Color(0xFF05000A),
      body: Stack(
        children: [
          // Subtle gradient background
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.3),
                radius: 1.5,
                colors: [
                  accent.withValues(alpha: 0.06),
                  const Color(0xFF05000A),
                ],
              ),
            ),
          ),

          // Content with swipe-up gesture for app drawer
          GestureDetector(
            onVerticalDragUpdate: (details) {
              _dragExtent = details.primaryDelta ?? 0;
            },
            onVerticalDragEnd: (details) {
              if (_dragExtent < -80) {
                widget.onOpenAppsDrawer?.call();
              }
              _dragExtent = 0;
            },
            child: FadeTransition(
              opacity: _fadeController,
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Status bar
                          const StatusBar(
                            weatherText: '28°C',
                            weatherIcon: Icons.wb_sunny_rounded,
                          ),

                          const SizedBox(height: 8),

                          // Large clock
                          const LargeClock(),

                          const SizedBox(height: 8),

                          // AI personality greeting
                          const AiGreeting(),

                          const SizedBox(height: 28),

                          // AI Orb centered
                          Center(
                            child: AiOrb(
                              accentColor: accent,
                              isListening: widget.isListening,
                              onTap: () => widget.onOpenChat?.call(),
                              onLongPress: () => widget.onVoiceActivate?.call(),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Functional search bar
                          LauncherSearchBar(
                            onOpenChat: () => widget.onOpenChat?.call(),
                            onCommand: (cmd) => widget.onCommand?.call(cmd),
                          ),

                          const SizedBox(height: 24),

                          // Quick settings toggles
                          const QuickSettings(),

                          const SizedBox(height: 24),

                          // Quick actions with notification count
                          QuickActions(
                            isListening: widget.isListening,
                            onVoiceTap: () => widget.onVoiceActivate?.call(),
                            onChatTap: () => widget.onOpenChat?.call(),
                            onAppsTap: () => widget.onOpenAppsDrawer?.call(),
                            onNotificationsTap: () =>
                                widget.onCommand?.call('summarize notifications'),
                          ),

                          const SizedBox(height: 24),

                          // AI Mood Indicator
                          const AiMoodIndicator(),

                          const SizedBox(height: 20),

                          // Calendar events
                          const CalendarEventsWidget(),

                          const SizedBox(height: 20),

                          // Music player
                          const MusicPlayerWidget(),

                          const SizedBox(height: 20),

                          // Daily quote
                          const DailyQuote(),

                          const SizedBox(height: 20),

                          // Quick notes
                          const QuickNotes(),

                          const SizedBox(height: 20),

                          // Favorite contacts
                          const FavoriteContacts(),

                          const SizedBox(height: 20),

                          // Word of the day
                          const WordOfDay(),

                          const SizedBox(height: 20),

                          // Battery tips
                          const BatteryTips(),

                          const SizedBox(height: 20),

                          // Quick tools grid
                          const QuickToolsGrid(),

                          const SizedBox(height: 20),

                          // Pomodoro timer
                          const PomodoroTimer(),

                          const SizedBox(height: 20),

                          // Habit tracker
                          const HabitTracker(),

                          const SizedBox(height: 20),

                          // Random decision maker
                          const RandomDecisionMaker(),

                          const SizedBox(height: 20),

                          // Clipboard manager
                          const ClipboardManager(),

                          const SizedBox(height: 20),

                          // Device info
                          const DeviceInfoWidget(),

                          const SizedBox(height: 20),

                          // Network speed
                          const NetworkSpeedIndicator(),

                          const SizedBox(height: 20),

                          // World clock
                          const WorldClock(),

                          const SizedBox(height: 20),

                          // Tip calculator
                          const TipCalculator(),

                          const SizedBox(height: 20),

                          // Placeholder image
                          const PlaceholderImageGenerator(),

                          const SizedBox(height: 20),

                          // ASCII art
                          const AsciiArtWidget(),

                          const SizedBox(height: 20),

                          // System info
                          const SystemInfoWidget(),

                          const SizedBox(height: 20),

                          // Suggestions
                          SuggestionCards(
                            onSuggestionTap: _handleSuggestion,
                          ),

                          const SizedBox(height: 20),

                          // Recent apps
                          if (!_isLoadingApps)
                            RecentAppsRow(
                              apps: _recentApps,
                              onAppTap: (app) => _launchApp(app.packageName),
                            ),

                          const SizedBox(height: 120),

                          // Swipe up hint
                          Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.keyboard_arrow_up_rounded,
                                  color: Colors.white.withValues(alpha: 0.2),
                                  size: 20,
                                ),
                                Text(
                                  'Swipe up for apps',
                                  style: GoogleFonts.outfit(
                                    fontSize: 10,
                                    color: Colors.white.withValues(alpha: 0.15),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),

                  // Bottom dock
                  if (!_isLoadingApps)
                    BottomDock(
                      apps: _dockApps,
                      onAppTap: (app) => _launchApp(app.packageName),
                      onDrawerTap: () => widget.onOpenAppsDrawer?.call(),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
