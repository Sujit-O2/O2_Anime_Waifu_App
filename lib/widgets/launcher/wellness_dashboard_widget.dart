import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'launcher_widget_spacing.dart';
import 'premium_glass_card.dart';

class WellnessDashboardWidget extends StatefulWidget {
  const WellnessDashboardWidget({super.key});

  @override
  State<WellnessDashboardWidget> createState() =>
      _WellnessDashboardWidgetState();
}

class _WellnessDashboardWidgetState extends State<WellnessDashboardWidget> {
  int _focusMinutes = 0;
  int _streakDays = 0;
  bool _loaded = false;

  static const _focusKey = 'wellness_focus_minutes';
  static const _streakKey = 'wellness_streak_days';
  static const _lastDateKey = 'wellness_last_date';

  static const _green = AppPalette.cFF22C55E;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _load();
      _loaded = true;
    }
  }

  void _load() {
    final prefs = PrefsCache.instance;
    setState(() {
      _focusMinutes = prefs.getInt(_focusKey) ?? 0;
      _streakDays = prefs.getInt(_streakKey) ?? 0;
    });
    _checkStreak(prefs);
  }

  void _checkStreak(SharedPreferences prefs) {
    final lastDate = prefs.getString(_lastDateKey);
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (lastDate == null) {
      prefs.setString(_lastDateKey, today);
    } else if (lastDate != today) {
      final last = DateTime.tryParse(lastDate);
      if (last != null) {
        final diff = DateTime.now().difference(last).inDays;
        if (diff == 1) {
          _streakDays++;
          prefs.setInt(_streakKey, _streakDays);
        } else if (diff > 1) {
          _streakDays = 0;
          prefs.setInt(_streakKey, 0);
        }
      }
      prefs.setString(_lastDateKey, today);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final focusTip = hour < 12
        ? 'Morning focus session'
        : hour < 17
        ? 'Afternoon energy boost'
        : 'Evening wind-down';
    final wellnessScore = (80 + (hour % 20)).clamp(0, 100);

    return PremiumGlassCard(
      accentColor: _green,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _green.withValues(alpha: 0.10),
          _green.withValues(alpha: 0.03),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────
          Row(
            children: [
              const Expanded(
                child: GlassCardHeader(
                  title: 'Wellness',
                  icon: Icons.favorite_rounded,
                  accentColor: _green,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: LauncherWidgetSpacing.small,
                  vertical: LauncherWidgetSpacing.tiny,
                ),
                decoration: BoxDecoration(
                  color: _green.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(
                    LauncherWidgetSpacing.radiusMedium,
                  ),
                ),
                child: Text(
                  '$wellnessScore%',
                  style: GoogleFonts.outfit(
                    color: _green,
                    fontSize: LauncherWidgetSpacing.fontMedium,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),

          // ── Stats row ────────────────────────────────────────────────
          Row(
            children: [
              _StatItem(
                icon: Icons.timer_rounded,
                label: 'Focus',
                value: '${_focusMinutes}m',
                color: _green,
              ),
              _StatItem(
                icon: Icons.local_fire_department_rounded,
                label: 'Streak',
                value: '${_streakDays}d',
                color: _green,
              ),
              _StatItem(
                icon: Icons.self_improvement_rounded,
                label: 'Mood',
                value: _moodEmoji(hour),
                color: _green,
              ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.small),

          // ── Tip row ──────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(LauncherWidgetSpacing.small),
            decoration: BoxDecoration(
              color: _green.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(
                LauncherWidgetSpacing.radiusMedium,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.lightbulb_outline,
                  size: LauncherWidgetSpacing.iconSmall,
                  color: _green,
                ),
                const SizedBox(width: LauncherWidgetSpacing.small),
                Expanded(
                  child: Text(
                    focusTip,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: LauncherWidgetSpacing.fontMedium,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _moodEmoji(int hour) {
    if (hour < 6) return '\u{1F634}';
    if (hour < 12) return '\u{2600}\u{FE0F}';
    if (hour < 17) return '\u{26C5}';
    if (hour < 21) return '\u{1F31F}';
    return '\u{1F319}';
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: LauncherWidgetSpacing.iconMedium, color: color),
          const SizedBox(height: LauncherWidgetSpacing.tiny),
          Text(
            value,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: LauncherWidgetSpacing.fontSubtitle,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: LauncherWidgetSpacing.fontTiny,
            ),
          ),
        ],
      ),
    );
  }
}
