import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/core/providers/voice_provider.dart';
import 'package:anime_waifu/widgets/launcher/section_header.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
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
import 'package:anime_waifu/widgets/launcher/weather_forecast_widget.dart';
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
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class WidgetGrid extends StatelessWidget {
  final bool isCustomizing;
  final VoidCallback? onAddWidget;
  final Function(String, BuildContext)? onShowSizeMenu;

  const WidgetGrid({
    super.key,
    required this.isCustomizing,
    this.onAddWidget,
    this.onShowSizeMenu,
  });

  @override
  Widget build(BuildContext context) {
    final Map<String, Widget Function()> widgetRegistry = {
      'zero_two_companion': () => const ZeroTwoCompanionWidget(),
      'tasks': () => const TasksWidget(),
      'countdown': () => const CountdownWidget(),
      'quick_settings': () => const QuickSettingsGrid(),
      'ai_quick_actions': () => AiQuickActionsWidget(
        onOpenChat: context.read<VoiceProvider>().startManualMicCallback != null
            ? () {}
            : null,
        onVoiceActivate: () =>
            context.read<VoiceProvider>().startManualMicCallback?.call(),
        onCommand: null,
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
      'weather_forecast': () => const WeatherForecastWidget(),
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

    final sp = context.read<SettingsProvider>();
    final enabled = sp.launcherWidgetsEnabled;
    final order = sp.launcherWidgetOrder
        .where((k) => enabled[k] != false)
        .toList();
    final sizes = sp.launcherWidgetSizes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(label: 'Widgets'),
        ..._buildPackedWidgetRows(context, order, sizes, widgetRegistry, sp),
        if (isCustomizing)
          PremiumGlassCard(
            accentColor: GlassAccents.cyan,
            onTap: onAddWidget,
            child: const SizedBox(
              height: 80,
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_circle_outline,
                      color: Colors.white70,
                      size: 28,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Add Widget',
                      style: TextStyle(color: Colors.white70, fontSize: 15),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _buildPackedWidgetRows(
    BuildContext context,
    List<String> order,
    Map<String, String> sizes,
    Map<String, Widget Function()> registry,
    SettingsProvider sp,
  ) {
    Widget tile(String key, {double? height}) {
      final builder = registry[key];
      if (builder == null) return const SizedBox.shrink();
      final content = height != null
          ? SizedBox(height: height, child: builder())
          : builder();
      return GestureDetector(
        onLongPressStart: (_) {
          HapticGate.run(HapticFeedback.mediumImpact);
          onShowSizeMenu?.call(key, context);
        },
        child: content,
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
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: tile(pendingSmall[0])),
                const SizedBox(width: 12),
                Expanded(child: tile(pendingSmall[1])),
              ],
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
              child: tile(key, height: size == 'large' ? 280 : null),
            ),
          ),
        );
      }
    }
    flushSmall();
    return rows;
  }

  static void showAddWidgetMenu(BuildContext context) {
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
            const Text(
              'Add Widget',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (disabledWidgets.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'All widgets are already enabled!',
                  style: TextStyle(color: Colors.white54),
                ),
              )
            else
              ...disabledWidgets.map(
                (key) => ListTile(
                  leading: const Icon(Icons.widgets, color: Colors.white70),
                  title: Text(
                    key
                        .replaceAll('_', ' ')
                        .split(' ')
                        .map(
                          (w) => w.isNotEmpty
                              ? '${w[0].toUpperCase()}${w.substring(1)}'
                              : '',
                        )
                        .join(' '),
                  ),
                  onTap: () {
                    sp.toggleLauncherWidget(key);
                    Navigator.pop(ctx);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  static void showWidgetSizeMenu(BuildContext context, String widgetKey) {
    final sp = context.read<SettingsProvider>();
    showModalBottomSheet(
      context: context,
      backgroundColor: LauncherColors.surface,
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
                Text(
                  'Widget Size',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                _sizeOption(
                  ctx,
                  widgetKey,
                  'small',
                  'Small',
                  'Half width, single row',
                  sp,
                ),
                const SizedBox(height: 8),
                _sizeOption(
                  ctx,
                  widgetKey,
                  'medium',
                  'Medium',
                  'Full width, single row',
                  sp,
                ),
                const SizedBox(height: 8),
                _sizeOption(
                  ctx,
                  widgetKey,
                  'large',
                  'Large',
                  'Full width, double height',
                  sp,
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _sizeOption(
    BuildContext ctx,
    String widgetKey,
    String value,
    String label,
    String desc,
    SettingsProvider sp,
  ) {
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
              ? LauncherColors.accent.withValues(alpha: 0.1)
              : Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? LauncherColors.accent.withValues(alpha: 0.3)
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
                      color: Colors.white38,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle_rounded,
                color: LauncherColors.accent,
                size: 22,
              ),
          ],
        ),
      ),
    );
  }
}
