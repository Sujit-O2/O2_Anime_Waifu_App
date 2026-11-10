import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'premium_glass_card.dart';
import 'launcher_widget_spacing.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// AnalyticsDashboard — shows widget interaction analytics.
///
/// Displays top-tapped widgets, frequency bars, and usage trend indicators.
class AnalyticsDashboardWidget extends StatefulWidget {
  const AnalyticsDashboardWidget({super.key});

  @override
  State<AnalyticsDashboardWidget> createState() =>
      _AnalyticsDashboardWidgetState();
}

class _AnalyticsDashboardWidgetState extends State<AnalyticsDashboardWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  Map<String, int> _tapSummary = {};
  List<Map<String, dynamic>> _recentAnalytics = [];
  bool _isLoading = true;
  bool _expanded = false;

  // Friendly names for widget IDs
  static const Map<String, String> _widgetNames = {
    'ai_orb': 'AI Orb',
    'search': 'Search',
    'notifications': 'Notifications',
    'suggestion': 'Suggestions',
    'quick_actions': 'Quick Actions',
    'pomodoro': 'Pomodoro',
    'world_clock': 'World Clock',
    'magic_8ball': 'Magic 8-Ball',
    'daily_quote': 'Daily Quote',
    'quick_notes': 'Quick Notes',
    'battery': 'Battery Tips',
    'music': 'Music Player',
    'activity_rings': 'Activity Rings',
    'habit_tracker': 'Habit Tracker',
    'clock_face': 'Clock',
    'focus_mode': 'Focus Mode',
    'screen_time': 'Screen Time',
  };

  // Colors for each widget category
  static const Map<String, Color> _widgetColors = {
    'ai_orb': LauncherColors.accent,
    'search': LauncherColors.cyan,
    'notifications': LauncherColors.gold,
    'suggestion': LauncherColors.secondary,
    'quick_actions': LauncherColors.green,
    'pomodoro': LauncherColors.red,
    'world_clock': AppPalette.cFF3B82F6,
    'magic_8ball': AppPalette.cFFA855F7,
    'daily_quote': AppPalette.cFFEC4899,
    'quick_notes': AppPalette.cFF14B8A6,
    'battery': AppPalette.cFF22C55E,
    'music': AppPalette.cFFF97316,
    'activity_rings': LauncherColors.accent,
    'habit_tracker': LauncherColors.cyan,
    'clock_face': LauncherColors.secondary,
    'focus_mode': LauncherColors.gold,
    'screen_time': AppPalette.cFFEC4899,
  };

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..forward();
    _loadAnalytics();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadAnalytics() async {
    try {
      final summary = await LauncherMemoryService.instance
          .getWidgetTapSummary();
      final recent = await LauncherMemoryService.instance.getWidgetAnalytics(
        limit: 10,
      );
      if (mounted) {
        setState(() {
          _tapSummary = summary;
          _recentAnalytics = recent;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _friendlyName(String id) {
    if (id.startsWith('suggestion:')) return 'Suggestions';
    return _widgetNames[id] ?? id.replaceAll('_', ' ').toUpperCase();
  }

  Color _widgetColor(String id) {
    final base = id.startsWith('suggestion:') ? 'suggestion' : id;
    return _widgetColors[base] ?? LauncherColors.secondary;
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.pink,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: LauncherWidgetSpacing.cardPaddingHorizontal,
          vertical: LauncherWidgetSpacing.cardPaddingVertical,
        ),
        child: _isLoading ? _buildLoading() : _buildContent(),
      ),
    );
  }

  Widget _buildLoading() {
    return SizedBox(
      height: 80,
      child: Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: LauncherColors.accent.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_tapSummary.isEmpty) {
      return _buildEmptyState();
    }

    final sorted = _tapSummary.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topWidgets = sorted.take(_expanded ? sorted.length : 4).toList();
    final maxCount = topWidgets.isNotEmpty ? topWidgets.first.value : 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row with tap count badge and expand toggle
        Row(
          children: [
            const GlassCardHeader(
              title: 'WIDGET ANALYTICS',
              icon: Icons.analytics_rounded,
              accentColor: LauncherColors.accent,
            ),
            const Spacer(),
            // Total taps badge
            Text(
              '${_tapSummary.values.fold(0, (a, b) => a + b)} taps',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.35),
                fontSize: LauncherWidgetSpacing.fontTiny,
              ),
            ),
            if (_tapSummary.length > 4) ...[
              const SizedBox(width: LauncherWidgetSpacing.tiny),
              GestureDetector(
                onTap: () {
                  HapticGate.run(HapticFeedback.lightImpact);
                  setState(() => _expanded = !_expanded);
                },
                child: Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: Colors.white.withValues(alpha: 0.4),
                  size: LauncherWidgetSpacing.iconMedium + 2,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: LauncherWidgetSpacing.headerSpacing),

        // Top widgets bar chart
        ...topWidgets.asMap().entries.map((entry) {
          final idx = entry.key;
          final item = entry.value;
          final fraction = maxCount > 0 ? item.value / maxCount : 0.0;
          final color = _widgetColor(item.key);
          final name = _friendlyName(item.key);

          return AnimatedBuilder(
            animation: _animController,
            builder: (context, _) {
              final delay = (idx * 0.15).clamp(0.0, 0.6);
              final progress = Curves.easeOutCubic.transform(
                ((_animController.value - delay) / (1.0 - delay)).clamp(
                  0.0,
                  1.0,
                ),
              );
              return Padding(
                padding: const EdgeInsets.only(
                  bottom: LauncherWidgetSpacing.small,
                ),
                child: Row(
                  children: [
                    // Widget name label
                    SizedBox(
                      width: 72,
                      child: Text(
                        name,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: LauncherWidgetSpacing.fontSmall,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: LauncherWidgetSpacing.small),
                    // Progress bar
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return Stack(
                            children: [
                              // Background track
                              Container(
                                height: 14,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.04),
                                  borderRadius: BorderRadius.circular(
                                    LauncherWidgetSpacing.radiusTiny,
                                  ),
                                ),
                              ),
                              // Filled bar
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                height: 14,
                                width:
                                    constraints.maxWidth * fraction * progress,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      color.withValues(alpha: 0.4),
                                      color.withValues(alpha: 0.15),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    LauncherWidgetSpacing.radiusTiny,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: color.withValues(alpha: 0.2),
                                      blurRadius: 6,
                                      spreadRadius: -2,
                                    ),
                                  ],
                                ),
                              ),
                              // Count label
                              Positioned(
                                right: LauncherWidgetSpacing.small - 2,
                                top: 0,
                                bottom: 0,
                                child: Center(
                                  child: Text(
                                    '${item.value}',
                                    style: GoogleFonts.orbitron(
                                      color: Colors.white.withValues(
                                        alpha: 0.6,
                                      ),
                                      fontSize: LauncherWidgetSpacing.fontTiny,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        }),

        // Trend indicator
        if (_recentAnalytics.isNotEmpty) ...[
          const SizedBox(height: LauncherWidgetSpacing.small - 2),
          _buildTrendIndicator(),
        ],
      ],
    );
  }

  Widget _buildTrendIndicator() {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    int todayCount = 0;
    int yesterdayCount = 0;

    for (final entry in _recentAnalytics) {
      final lastTapped = (entry['last_tapped'] as num?)?.toInt() ?? 0;
      final tapCount = (entry['tap_count'] as num?)?.toInt() ?? 0;
      final date = DateTime.fromMillisecondsSinceEpoch(lastTapped);

      if (date.isAfter(todayStart)) {
        todayCount += tapCount;
      } else if (date.isAfter(todayStart.subtract(const Duration(days: 1)))) {
        yesterdayCount += tapCount;
      }
    }

    final isUp = todayCount >= yesterdayCount;
    final percent = yesterdayCount > 0
        ? ((todayCount - yesterdayCount) / yesterdayCount * 100).round()
        : 0;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LauncherWidgetSpacing.small + 2,
        vertical: LauncherWidgetSpacing.tiny + 2,
      ),
      decoration: BoxDecoration(
        color: (isUp ? LauncherColors.green : LauncherColors.red).withValues(
          alpha: 0.08,
        ),
        borderRadius: BorderRadius.circular(LauncherWidgetSpacing.radiusSmall),
        border: Border.all(
          color: (isUp ? LauncherColors.green : LauncherColors.red).withValues(
            alpha: 0.15,
          ),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isUp ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            color: (isUp ? LauncherColors.green : LauncherColors.red)
                .withValues(alpha: 0.7),
            size: LauncherWidgetSpacing.iconSmall - 1,
          ),
          const SizedBox(width: LauncherWidgetSpacing.tiny),
          Text(
            isUp ? '+$percent% from yesterday' : '$percent% from yesterday',
            style: GoogleFonts.outfit(
              color: (isUp ? LauncherColors.green : LauncherColors.red)
                  .withValues(alpha: 0.7),
              fontSize: LauncherWidgetSpacing.fontTiny,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return SizedBox(
      height: 80,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.touch_app_rounded,
              color: Colors.white.withValues(alpha: 0.15),
              size: LauncherWidgetSpacing.iconLarge + 4,
            ),
            const SizedBox(height: LauncherWidgetSpacing.small),
            Text(
              'Start interacting to see analytics',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.3),
                fontSize: LauncherWidgetSpacing.fontMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
