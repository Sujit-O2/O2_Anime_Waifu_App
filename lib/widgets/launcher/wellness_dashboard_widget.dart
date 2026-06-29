import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/core/constants.dart' show PrefsCache;

class WellnessDashboardWidget extends StatefulWidget {
  const WellnessDashboardWidget({super.key});

  @override
  State<WellnessDashboardWidget> createState() => _WellnessDashboardWidgetState();
}

class _WellnessDashboardWidgetState extends State<WellnessDashboardWidget> {
  int _focusMinutes = 0;
  int _streakDays = 0;
  bool _loaded = false;

  static const _focusKey = 'wellness_focus_minutes';
  static const _streakKey = 'wellness_streak_days';
  static const _lastDateKey = 'wellness_last_date';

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

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF22C55E).withValues(alpha: 0.06),
            const Color(0xFF22C55E).withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF22C55E).withValues(alpha: 0.1),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFF22C55E), Color(0xFF4ADE80)],
                  ),
                ),
                child: const Center(
                  child: Icon(Icons.favorite_rounded,
                      size: 14, color: Colors.white),
                ),
              ),
              const SizedBox(width: 10),
              Text('Wellness',
                  style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('$wellnessScore%',
                    style: GoogleFonts.outfit(
                        color: const Color(0xFF22C55E),
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _statItem(Icons.timer_rounded, 'Focus', '${_focusMinutes}m'),
              const SizedBox(width: 16),
              _statItem(Icons.local_fire_department_rounded, 'Streak', '${_streakDays}d'),
              const SizedBox(width: 16),
              _statItem(Icons.self_improvement_rounded, 'Mood', _moodEmoji(hour)),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF22C55E).withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.lightbulb_outline,
                    size: 14, color: Color(0xFF22C55E)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(focusTip,
                      style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 11)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statItem(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF22C55E)),
          const SizedBox(height: 4),
          Text(value,
              style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700)),
          Text(label,
              style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9)),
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
