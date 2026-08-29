import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/core/launcher_colors.dart';

/// UpcomingEventsWidget — Countdown to next calendar event with animated timeline.
///
/// Shows a timeline view of upcoming events with time-remaining countdown.
class UpcomingEventsWidget extends StatefulWidget {
  const UpcomingEventsWidget({super.key});

  @override
  State<UpcomingEventsWidget> createState() => _UpcomingEventsWidgetState();
}

class _UpcomingEventsWidgetState extends State<UpcomingEventsWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  List<CalendarEvent> _events = [];
  bool _isLoading = true;
  bool _permissionDenied = false;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..forward();
    _loadEvents();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _loadEvents() async {
    try {
      // Calendar events need runtime permission — without it the native
      // query returns nothing and the widget looks empty/broken.
      final status = await Permission.calendarFullAccess.request();
      if (!status.isGranted) {
        if (mounted) {
          setState(() {
            _permissionDenied = true;
            _isLoading = false;
          });
        }
        return;
      }

      final events = await AndroidBridge.instance.getTodayEvents();
      if (mounted) {
        // Filter to upcoming only
        final now = DateTime.now();
        final upcoming = events
            .where((e) => e.start.isAfter(now))
            .take(3)
            .toList();
        setState(() {
          _events = upcoming;
          _permissionDenied = false;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _timeUntil(DateTime eventTime) {
    final diff = eventTime.difference(DateTime.now());
    if (diff.inDays > 0) return '${diff.inDays}d';
    if (diff.inHours > 0) return '${diff.inHours}h';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m';
    return 'now';
  }

  Color _eventColor(int index) {
    const colors = [
      LauncherColors.accent,
      LauncherColors.secondary,
      LauncherColors.cyan,
      LauncherColors.gold,
    ];
    return colors[index % colors.length];
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.purple,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: LauncherColors.secondary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.event_rounded,
                  color: LauncherColors.secondary.withValues(alpha: 0.8),
                  size: 13,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'UPCOMING',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              if (_events.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${_events.length}',
                    style: GoogleFonts.orbitron(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_isLoading)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: LauncherColors.secondary.withValues(alpha: 0.5),
                  ),
                ),
              ),
            )
          else if (_permissionDenied)
            GestureDetector(
              onTap: () async {
                HapticFeedback.lightImpact();
                final s = await Permission.calendarFullAccess.request();
                if (s.isPermanentlyDenied) {
                  await openAppSettings();
                } else if (s.isGranted && mounted) {
                  setState(() => _isLoading = true);
                  _loadEvents();
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Icon(Icons.lock_open_rounded,
                        color: LauncherColors.secondary.withValues(alpha: 0.7),
                        size: 15),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tap to grant calendar access',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_events.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No upcoming events today ✨',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.35),
                    fontSize: 12,
                  ),
                ),
              ),
            )
          else
            ...List.generate(_events.length, (i) {
              final event = _events[i];
              final color = _eventColor(i);
              final timeStr =
                  '${event.start.hour.toString().padLeft(2, '0')}:${event.start.minute.toString().padLeft(2, '0')}';
              final countdown = _timeUntil(event.start);

              return AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = Curves.easeOutCubic.transform(
                    (_controller.value - i * 0.15).clamp(0.0, 1.0),
                  );
                  return Opacity(
                    opacity: t,
                    child: Transform.translate(
                      offset: Offset(12 * (1 - t), 0),
                      child: Padding(
                        padding: EdgeInsets.only(bottom: i < _events.length - 1 ? 8 : 0),
                        child: Row(
                          children: [
                            // Timeline dot + line
                            SizedBox(
                              width: 20,
                              child: Column(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: color,
                                      boxShadow: [
                                        BoxShadow(
                                          color: color.withValues(alpha: 0.4),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (i < _events.length - 1)
                                    Container(
                                      width: 1,
                                      height: 16,
                                      color: Colors.white.withValues(alpha: 0.08),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            // Event info
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    event.title,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(alpha: 0.85),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    event.description.isNotEmpty
                                        ? event.description
                                        : 'No description',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(alpha: 0.35),
                                      fontSize: 11,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Time + countdown
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  timeStr,
                                  style: GoogleFonts.orbitron(
                                    color: color.withValues(alpha: 0.8),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    countdown,
                                    style: GoogleFonts.outfit(
                                      color: color.withValues(alpha: 0.7),
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            }),
        ],
      ),
    );
  }
}
