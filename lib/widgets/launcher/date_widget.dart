import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/launcher_colors.dart';
import 'launcher_widget_spacing.dart';

/// Date & time widget — elegant calendar-style date display.
class DateWidget extends StatelessWidget {
  const DateWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dayName = _getDayName(now.weekday);
    final monthName = _getMonthName(now.month);
    final suffix = _getDaySuffix(now.day);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LauncherWidgetSpacing.cardPaddingHorizontal,
        vertical: LauncherWidgetSpacing.cardPaddingVertical,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            LauncherColors.secondary.withValues(alpha: 0.06),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        borderRadius:
            BorderRadius.circular(LauncherWidgetSpacing.radiusXLarge),
        border: Border.all(
          color: LauncherColors.secondary.withValues(alpha: 0.1),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: LauncherColors.secondary.withValues(alpha: 0.04),
            blurRadius: 12,
            spreadRadius: -4,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Row(
        children: [
          // Calendar icon block with abbreviated day + numeric date
          Container(
            width: LauncherWidgetSpacing.iconContainerLarge + 12,
            height: LauncherWidgetSpacing.iconContainerLarge + 12,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  LauncherColors.secondary.withValues(alpha: 0.2),
                  LauncherColors.secondaryDeep.withValues(alpha: 0.1),
                ],
              ),
              borderRadius:
                  BorderRadius.circular(LauncherWidgetSpacing.radiusLarge),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  dayName.substring(0, 3).toUpperCase(),
                  style: GoogleFonts.outfit(
                    color:
                        LauncherColors.secondary.withValues(alpha: 0.7),
                    fontSize: LauncherWidgetSpacing.fontTiny,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: LauncherWidgetSpacing.tiny / 2),
                Text(
                  '${now.day}',
                  style: GoogleFonts.orbitron(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: LauncherWidgetSpacing.fontLarge + 2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: LauncherWidgetSpacing.medium),
          // Full day name + long-form date
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dayName,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: LauncherWidgetSpacing.fontTitle,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: LauncherWidgetSpacing.tiny),
              Text(
                '$monthName ${now.day}$suffix, ${now.year}',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: LauncherWidgetSpacing.fontBody,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getDayName(int day) {
    const days = [
      '',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[day];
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

  String _getDaySuffix(int day) {
    if (day >= 11 && day <= 13) return 'th';
    switch (day % 10) {
      case 1:
        return 'st';
      case 2:
        return 'nd';
      case 3:
        return 'rd';
      default:
        return 'th';
    }
  }
}
