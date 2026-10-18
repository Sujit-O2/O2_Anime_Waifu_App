import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'premium_glass_card.dart';
import 'launcher_widget_spacing.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// MiniCalendarWidget — Compact month view with today highlighted.
///
/// Shows current month grid with today marked and upcoming events dots.
class MiniCalendarWidget extends StatefulWidget {
  const MiniCalendarWidget({super.key});

  @override
  State<MiniCalendarWidget> createState() => _MiniCalendarWidgetState();
}

class _MiniCalendarWidgetState extends State<MiniCalendarWidget> {
  late DateTime _currentMonth;
  late DateTime _today;

  @override
  void initState() {
    super.initState();
    _today = DateTime.now();
    _currentMonth = DateTime(_today.year, _today.month);
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month + 1,
      0,
    ).day;
    final firstDayOfWeek = DateTime(
      _currentMonth.year,
      _currentMonth.month,
      1,
    ).weekday;
    // Monday = 1, so offset for Sunday-start calendar
    final startOffset = (firstDayOfWeek % 7);

    final monthName = _getMonthName(_currentMonth.month);

    return PremiumGlassCard(
      accentColor: GlassAccents.purple,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row: icon + month label + prev/next buttons
          Row(
            children: [
              GlassCardHeader(
                title: '$monthName ${_currentMonth.year}',
                icon: Icons.calendar_month_rounded,
                accentColor: GlassAccents.purple,
              ),
              const Spacer(),
              // Prev month
              GestureDetector(
                onTap: () {
                  HapticGate.run(HapticFeedback.lightImpact);
                  setState(() {
                    _currentMonth = DateTime(
                      _currentMonth.year,
                      _currentMonth.month - 1,
                    );
                  });
                },
                child: Container(
                  width: LauncherWidgetSpacing.iconContainerSmall,
                  height: LauncherWidgetSpacing.iconContainerSmall,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(
                      LauncherWidgetSpacing.radiusTiny,
                    ),
                  ),
                  child: Icon(
                    Icons.chevron_left_rounded,
                    color: Colors.white.withValues(alpha: 0.4),
                    size: LauncherWidgetSpacing.iconMedium,
                  ),
                ),
              ),
              const SizedBox(width: LauncherWidgetSpacing.tiny),
              // Next month
              GestureDetector(
                onTap: () {
                  HapticGate.run(HapticFeedback.lightImpact);
                  setState(() {
                    _currentMonth = DateTime(
                      _currentMonth.year,
                      _currentMonth.month + 1,
                    );
                  });
                },
                child: Container(
                  width: LauncherWidgetSpacing.iconContainerSmall,
                  height: LauncherWidgetSpacing.iconContainerSmall,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(
                      LauncherWidgetSpacing.radiusTiny,
                    ),
                  ),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.4),
                    size: LauncherWidgetSpacing.iconMedium,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
          // Day names header row
          Row(
            children: ['S', 'M', 'T', 'W', 'T', 'F', 'S'].map((day) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.25),
                      fontSize: LauncherWidgetSpacing.fontTiny,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: LauncherWidgetSpacing.tiny),
          // Calendar grid — compact with tight aspect ratio
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 1,
              crossAxisSpacing: 0,
              childAspectRatio: 1.3,
            ),
            itemCount: startOffset + daysInMonth,
            itemBuilder: (context, index) {
              if (index < startOffset) return const SizedBox();
              final day = index - startOffset + 1;
              final isToday =
                  _currentMonth.year == _today.year &&
                  _currentMonth.month == _today.month &&
                  day == _today.day;
              final isPast =
                  _currentMonth.isBefore(DateTime(_today.year, _today.month)) ||
                  (_currentMonth.year == _today.year &&
                      _currentMonth.month == _today.month &&
                      day < _today.day);

              return Center(
                child: isToday
                    ? Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              LauncherColors.accent,
                              LauncherColors.secondary,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(
                            LauncherWidgetSpacing.radiusSmall,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: LauncherColors.accent.withValues(
                                alpha: 0.3,
                              ),
                              blurRadius: 8,
                              spreadRadius: -2,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            '$day',
                            style: GoogleFonts.orbitron(
                              color: Colors.white,
                              fontSize: LauncherWidgetSpacing.fontMedium,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      )
                    : Text(
                        '$day',
                        style: GoogleFonts.outfit(
                          color: isPast
                              ? Colors.white.withValues(alpha: 0.15)
                              : Colors.white.withValues(alpha: 0.5),
                          fontSize: LauncherWidgetSpacing.fontMedium,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
              );
            },
          ),
        ],
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month];
  }
}
