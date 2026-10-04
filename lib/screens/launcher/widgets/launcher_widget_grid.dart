import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/widgets/launcher/section_header.dart';
import 'package:anime_waifu/widgets/launcher/zero_two_companion_widget.dart';
import 'package:anime_waifu/widgets/launcher/tasks_widget.dart';
import 'package:anime_waifu/widgets/launcher/countdown_widget.dart';
import 'package:anime_waifu/widgets/launcher/quick_settings_grid.dart';
import 'package:anime_waifu/widgets/launcher/ai_quick_actions_widget.dart';
import 'package:anime_waifu/widgets/launcher/conversation_context_widget.dart';
import 'package:anime_waifu/widgets/launcher/wellness_dashboard_widget.dart';
import 'package:anime_waifu/widgets/launcher/music_player_widget.dart';
import 'package:anime_waifu/widgets/launcher/activity_rings_widget.dart';
import 'package:anime_waifu/widgets/launcher/world_clock_widget.dart';
import 'package:anime_waifu/widgets/launcher/battery_tips_widget.dart';
import 'package:anime_waifu/widgets/launcher/quick_notes_widget.dart';
import 'package:anime_waifu/widgets/launcher/pomodoro_timer_widget.dart';
import 'package:anime_waifu/widgets/launcher/daily_quote_widget.dart';
import 'package:anime_waifu/widgets/launcher/recent_apps_widget.dart';
import 'package:anime_waifu/widgets/launcher/magic_eight_ball.dart';
import 'package:anime_waifu/widgets/launcher/system_stats_widget.dart';
import 'package:anime_waifu/widgets/launcher/mini_calendar_widget.dart';
import 'package:anime_waifu/widgets/launcher/quick_contacts_widget.dart';
import 'package:anime_waifu/widgets/launcher/upcoming_events_widget.dart';
import 'package:anime_waifu/widgets/launcher/clock_face_widget.dart';
import 'package:anime_waifu/widgets/launcher/habit_tracker_widget.dart';
import 'package:anime_waifu/widgets/launcher/news_headlines_widget.dart';
import 'package:anime_waifu/widgets/launcher/focus_mode_widget.dart';
import 'package:anime_waifu/widgets/launcher/screen_time_widget.dart';
import 'package:anime_waifu/widgets/launcher/date_widget.dart';
import 'package:anime_waifu/widgets/launcher/analytics_dashboard_widget.dart';
import 'package:anime_waifu/widgets/launcher/crypto_tracker_widget.dart';
import 'package:anime_waifu/widgets/launcher/ai_insights_widget.dart';
import 'package:anime_waifu/widgets/launcher/expense_tracker_widget.dart';
import 'package:anime_waifu/widgets/launcher/system_monitor_widget.dart';
import 'package:anime_waifu/widgets/launcher/notes_widget.dart';
import 'package:anime_waifu/widgets/launcher/smart_search_widget.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Widget grid extracted verbatim from `O2LauncherHome._buildWidgetGrid` +
/// `_buildPackedWidgetRows`.
///
/// Watches [SettingsProvider] for enabled/order/sizes (same as original),
/// builds the same registry, same packed rows, same drag-to-swap. Callbacks
/// ([onOpenChat], [onCommand], [onVoiceActivate], [onOpenCustomize]) are
/// forwarded via constructor. No logic changes — pure move.
class LauncherWidgetGrid extends StatelessWidget {
  final VoidCallback? onOpenChat;
  final Function(String)? onCommand;
  final VoidCallback? onVoiceActivate;
  final VoidCallback onOpenCustomize;

  const LauncherWidgetGrid({
    super.key,
    this.onOpenChat,
    this.onCommand,
    this.onVoiceActivate,
    required this.onOpenCustomize,
  });

  @override
  Widget build(BuildContext context) {
    final Map<String, Widget Function()> widgetRegistry = {
      'zero_two_companion': () => const ZeroTwoCompanionWidget(),
      'tasks': () => const TasksWidget(),
      'countdown': () => const CountdownWidget(),
      'quick_settings': () => const QuickSettingsGrid(),
      'ai_quick_actions': () => AiQuickActionsWidget(
        onOpenChat: onOpenChat,
        onVoiceActivate: onVoiceActivate,
        onCommand: onCommand,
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
      'news_headlines': () => const NewsHeadlinesWidget(),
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

    // Watch the configuration so add/remove/resize actions immediately
    // reflow the dashboard instead of leaving a stale, uneven grid behind.
    final sp = context.watch<SettingsProvider>();
    final enabled = sp.launcherWidgetsEnabled;
    final order = sp.launcherWidgetOrder
        .where((k) => enabled[k] != false)
        .toList();
    final sizes = sp.launcherWidgetSizes;

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            label: 'Widgets',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: LauncherColors.secondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: LauncherColors.secondary.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Text(
                    '${order.length}',
                    style: GoogleFonts.orbitron(
                      color: LauncherColors.secondary.withValues(alpha: 0.9),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onOpenCustomize,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          LauncherColors.accent.withValues(alpha: 0.14),
                          LauncherColors.secondary.withValues(alpha: 0.10),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.tune_rounded,
                          color: LauncherColors.secondary,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Edit',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.75),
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
          ),
          if (order.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.06),
                    Colors.white.withValues(alpha: 0.03),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 0.9,
                ),
                boxShadow: [
                  BoxShadow(
                    color: LauncherColors.secondary.withValues(alpha: 0.06),
                    blurRadius: 18,
                    spreadRadius: -10,
                  ),
                ],
              ),
              child: GestureDetector(
                onTap: onOpenCustomize,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            LauncherColors.accent.withValues(alpha: 0.16),
                            LauncherColors.secondary.withValues(alpha: 0.12),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                      ),
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white.withValues(alpha: 0.85),
                        size: 22,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No widgets yet',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap to add widgets — make it yours, ${WaifuProfiles.currentPetName} ♡',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.45),
                        fontSize: 11,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            LauncherColors.accent,
                            LauncherColors.secondary,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: LauncherColors.accent.withValues(
                              alpha: 0.28,
                            ),
                            blurRadius: 14,
                            spreadRadius: -4,
                          ),
                        ],
                      ),
                      child: Text(
                        'Add Widgets',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ..._packedRows(order, sizes, widgetRegistry, sp),
        ],
      ),
    );
  }

  List<Widget> _packedRows(
    List<String> order,
    Map<String, String> sizes,
    Map<String, Widget Function()> registry,
    SettingsProvider sp,
  ) {
    Widget tile(String key) {
      final builder = registry[key];
      if (builder == null) return const SizedBox.shrink();
      final content = builder();
      final accent =
          _catalogAccents[order.indexOf(key) % _catalogAccents.length];
      return LongPressDraggable<String>(
        data: _widgetDragId(key),
        delay: const Duration(milliseconds: 180),
        feedback: _dragFeedbackPill(
          _widgetLabels[key] ?? key,
          _widgetIcons[key] ?? Icons.widgets_rounded,
          accent,
        ),
        childWhenDragging: Opacity(opacity: 0.3, child: content),
        onDragStarted: () => HapticGate.run(HapticFeedback.mediumImpact),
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
                        color: accent.withValues(alpha: 0.8),
                        width: 1.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.3),
                          blurRadius: 18,
                        ),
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
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              width: double.infinity,
              child: tile(pendingSmall[0]),
            ),
          ),
        );
      } else {
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            // Match the height of paired cards. This keeps adjacent widgets
            // visually aligned even when one has a longer title or more data.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: tile(pendingSmall[0])),
                  const SizedBox(width: 12),
                  Expanded(child: tile(pendingSmall[1])),
                ],
              ),
            ),
          ),
        );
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
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              width: double.infinity,
              // A large widget is wide, not artificially padded to a fixed
              // height. Its content determines its height, avoiding dead
              // space in compact states and when data is unavailable.
              child: tile(key),
            ),
          ),
        );
      }
    }
    flushSmall();
    return rows;
  }
}

String _widgetDragId(String key) => 'wid:$key';

void _swapWidgetDrag(
  String dragId,
  String targetKey,
  SettingsProvider sp,
) {
  if (!dragId.startsWith('wid:')) return;
  final fromKey = dragId.substring(4);
  if (fromKey == targetKey) return;
  HapticGate.run(HapticFeedback.lightImpact);
  final order = sp.launcherWidgetOrder;
  final a = order.indexOf(fromKey);
  final b = order.indexOf(targetKey);
  if (a < 0 || b < 0) return;
  final tmp = order[a];
  order[a] = order[b];
  order[b] = tmp;
  sp.setLauncherWidgetOrder(List.of(sp.launcherWidgetOrder));
}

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
          colors: [LauncherColors.avatarFallback, Color(0xFF140A22)],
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.drag_indicator_rounded,
            color: Colors.white.withValues(alpha: 0.4),
            size: 16,
          ),
        ],
      ),
    ),
  );
}

final Map<String, String> _widgetLabels = {
  'zero_two_companion': '${WaifuProfiles.current.name} Companion',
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
  LauncherColors.accent,
  LauncherColors.secondary,
  LauncherColors.cyan,
  Color(0xFFFFC107),
  Color(0xFF10B981),
  Color(0xFFF97316),
];
