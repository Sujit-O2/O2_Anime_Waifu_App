import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_themes.dart';

class CalendarPreviewWidget extends StatefulWidget {
  const CalendarPreviewWidget({super.key});

  @override
  State<CalendarPreviewWidget> createState() => _CalendarPreviewWidgetState();
}

class _CalendarPreviewWidgetState extends State<CalendarPreviewWidget> {
  DateTime _focusedDay = DateTime.now();
  final Set<DateTime> _events = {};

  List<List<DateTime>> _getDaysInMonth(DateTime month) {
    final List<List<DateTime>> weeks = [];
    final firstDay = DateTime(month.year, month.month, 1);
    final lastDay = DateTime(month.year, month.month + 1, 0);
    final firstWeekday = firstDay.weekday;
    final daysBefore = firstWeekday - 1;
    final totalDays = lastDay.day;

    DateTime start = firstDay.subtract(Duration(days: daysBefore));
    for (int i = 0; i < (totalDays + daysBefore + 6) ~/ 7; i++) {
      weeks.add([
        for (int j = 0; j < 7; j++)
          start.add(Duration(days: i * 7 + j))
      ]);
    }
    return weeks;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final weeks = _getDaysInMonth(_focusedDay);
    const monthName = TextStyle(fontSize: 16, fontWeight: FontWeight.bold);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [Colors.indigo.withAlpha(50), Colors.blue.withAlpha(30)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
        children: [
          Row(
            
            children: [
              IconButton(icon: const Icon(Icons.chevron_left), onPressed: () {
                setState(() => _focusedDay = DateTime(_focusedDay.year, _focusedDay.month - 1, 1));
              }),
              Text('${DateTime.now().month}/${DateTime.now().year}', style: monthName),
              IconButton(icon: const Icon(Icons.chevron_right), onPressed: () {
                setState(() => _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + 1, 1));
              }),
            ],
          ),
          Table(
            children: [
              const TableRow(children: [
                TableCell(child: Center(child: Text('Su', style: TextStyle(fontWeight: FontWeight.bold)))),
                TableCell(child: Center(child: Text('M', style: TextStyle(fontWeight: FontWeight.bold)))),
                TableCell(child: Center(child: Text('T', style: TextStyle(fontWeight: FontWeight.bold)))),
                TableCell(child: Center(child: Text('W', style: TextStyle(fontWeight: FontWeight.bold)))),
                TableCell(child: Center(child: Text('T', style: TextStyle(fontWeight: FontWeight.bold)))),
                TableCell(child: Center(child: Text('F', style: TextStyle(fontWeight: FontWeight.bold)))),
                TableCell(child: Center(child: Text('S', style: TextStyle(fontWeight: FontWeight.bold)))),
              ]),
              ...weeks.map((week) => TableRow(
                children: week.map((day) => TableCell(
                  child: Center(
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _events.contains(day) ? tokens.glowColor : null,
                      ),
                      child: Center(child: Text('${day.day}')),
                    ),
                  ),
                )).toList(),
              )),
            ],
          ),
          const SizedBox(height: 8),
          const Text('Tap + to add events', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}