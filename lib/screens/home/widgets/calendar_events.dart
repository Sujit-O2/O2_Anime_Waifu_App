import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class CalendarEventsWidget extends StatelessWidget {
  final List<CalendarEvent> events;
  final VoidCallback? onTap;

  const CalendarEventsWidget({
    super.key,
    this.events = const [],
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final displayEvents = events.isEmpty ? _defaultEvents : events;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'TODAY',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.3),
                  letterSpacing: 1.5,
                ),
              ),
              const Spacer(),
              if (onTap != null)
                GestureDetector(
                  onTap: onTap,
                  child: Text(
                    'View All',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      color: const Color(0xFFFF0057).withValues(alpha: 0.6),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ...displayEvents.take(3).map((event) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  // TODO: Open calendar
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.white.withValues(alpha: 0.05),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Row(
                    children: [
                      // Time indicator
                      Container(
                        width: 3,
                        height: 32,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(1.5),
                          color: event.color ?? const Color(0xFFFF0057),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              event.timeRange,
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (event.location != null)
                        Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
          if (displayEvents.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'No events today',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static const _defaultEvents = [
    CalendarEvent(
      title: 'No events scheduled',
      timeRange: 'Enjoy your day!',
      color: Color(0xFF4CAF50),
    ),
  ];
}

class CalendarEvent {
  final String title;
  final String timeRange;
  final String? location;
  final Color? color;

  const CalendarEvent({
    required this.title,
    required this.timeRange,
    this.location,
    this.color,
  });
}
