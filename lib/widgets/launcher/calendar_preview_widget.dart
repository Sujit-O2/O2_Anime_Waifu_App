import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/widgets/launcher/launcher_widget_spacing.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';

/// Compact, interactive month view styled for the launcher dashboard.
class CalendarPreviewWidget extends StatefulWidget {
  const CalendarPreviewWidget({super.key});

  @override
  State<CalendarPreviewWidget> createState() => _CalendarPreviewWidgetState();
}

class _CalendarPreviewWidgetState extends State<CalendarPreviewWidget> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDay;

  List<DateTime> _daysForMonth() {
    final first = DateTime(_focusedMonth.year, _focusedMonth.month);
    final start = first.subtract(Duration(days: first.weekday % 7));
    return List.generate(42, (index) => start.add(Duration(days: index)));
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String get _monthLabel =>
      '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}';

  static const _monthNames = [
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

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = _daysForMonth();

    return PremiumGlassCard(
      accentColor: LauncherColors.secondary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: GlassCardHeader(
                  title: 'Calendar',
                  icon: Icons.calendar_month_rounded,
                  accentColor: LauncherColors.secondary,
                ),
              ),
              _MonthButton(
                icon: Icons.chevron_left_rounded,
                onTap: () => setState(() {
                  _focusedMonth = DateTime(
                    _focusedMonth.year,
                    _focusedMonth.month - 1,
                  );
                }),
              ),
              const SizedBox(width: 4),
              _MonthButton(
                icon: Icons.chevron_right_rounded,
                onTap: () => setState(() {
                  _focusedMonth = DateTime(
                    _focusedMonth.year,
                    _focusedMonth.month + 1,
                  );
                }),
              ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.small),
          Text(
            _monthLabel,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: LauncherWidgetSpacing.fontTitle,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: LauncherWidgetSpacing.small),
          Row(
            children: [
              for (final label in ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                Expanded(child: _WeekdayLabel(label)),
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: days.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 3,
              crossAxisSpacing: 3,
            ),
            itemBuilder: (context, index) {
              final day = days[index];
              final inMonth = day.month == _focusedMonth.month;
              final selectedDay = _selectedDay;
              final selected =
                  selectedDay != null && _sameDay(day, selectedDay);
              final isToday = _sameDay(day, today);
              return Semantics(
                button: true,
                label: '${day.day} ${_monthNames[day.month - 1]}',
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => setState(() => _selectedDay = day),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? LauncherColors.secondary
                          : isToday
                          ? LauncherColors.accent.withValues(alpha: 0.22)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      border: isToday && !selected
                          ? Border.all(
                              color: LauncherColors.accent.withValues(
                                alpha: 0.52,
                              ),
                            )
                          : null,
                    ),
                    child: Text(
                      '${day.day}',
                      style: GoogleFonts.outfit(
                        fontSize: LauncherWidgetSpacing.fontSmall,
                        fontWeight: selected || isToday
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: !inMonth
                            ? Colors.white.withValues(alpha: 0.18)
                            : selected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.68),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MonthButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MonthButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white.withValues(alpha: 0.06),
    borderRadius: BorderRadius.circular(9),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(
        height: 28,
        width: 28,
        child: Icon(
          icon,
          size: 17,
          color: Colors.white.withValues(alpha: 0.72),
        ),
      ),
    ),
  );
}

class _WeekdayLabel extends StatelessWidget {
  final String label;
  const _WeekdayLabel(this.label);

  @override
  Widget build(BuildContext context) => Center(
    child: Text(
      label,
      style: GoogleFonts.outfit(
        fontSize: 9,
        fontWeight: FontWeight.w700,
        color: Colors.white.withValues(alpha: 0.35),
      ),
    ),
  );
}
