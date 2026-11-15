import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/widgets/launcher/launcher_widget_spacing.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/core/security/permission_request_queue.dart';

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
      final status = await PermissionRequestQueue.run(
        () => Permission.calendarFullAccess.request(),
      );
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
    } catch (e) {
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
          // Header row: icon + label + optional event count badge
          Row(
            children: [
              const GlassCardHeader(
                title: 'UPCOMING',
                icon: Icons.event_rounded,
                accentColor: GlassAccents.purple,
              ),
              const Spacer(),
              if (_events.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LauncherWidgetSpacing.small - 2,
                    vertical: LauncherWidgetSpacing.tiny / 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(
                      LauncherWidgetSpacing.radiusSmall,
                    ),
                  ),
                  child: Text(
                    '${_events.length}',
                    style: GoogleFonts.orbitron(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: LauncherWidgetSpacing.fontTiny,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.medium),
          if (_isLoading)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: LauncherWidgetSpacing.large,
                ),
                child: SizedBox(
                  width: LauncherWidgetSpacing.iconLarge,
                  height: LauncherWidgetSpacing.iconLarge,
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
                HapticGate.run(HapticFeedback.lightImpact);
                final s = await PermissionRequestQueue.run(
                  () => Permission.calendarFullAccess.request(),
                );
                if (s.isPermanentlyDenied) {
                  await openAppSettings();
                } else if (s.isGranted && mounted) {
                  setState(() => _isLoading = true);
                  await _loadEvents();
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: LauncherWidgetSpacing.medium,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_open_rounded,
                      color: LauncherColors.secondary.withValues(alpha: 0.7),
                      size: LauncherWidgetSpacing.iconSmall + 2,
                    ),
                    const SizedBox(width: LauncherWidgetSpacing.small),
                    Expanded(
                      child: Text(
                        'Tap to grant calendar access',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: LauncherWidgetSpacing.fontBody,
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
                padding: const EdgeInsets.symmetric(
                  vertical: LauncherWidgetSpacing.medium,
                ),
                child: Text(
                  'No upcoming events today ✨',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.35),
                    fontSize: LauncherWidgetSpacing.fontBody,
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
              final isLast = i == _events.length - 1;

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
                        padding: EdgeInsets.only(
                          bottom: isLast
                              ? 0
                              : LauncherWidgetSpacing.itemSpacing,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Timeline dot + connector line
                            SizedBox(
                              width: LauncherWidgetSpacing.iconLarge,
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
                                  if (!isLast)
                                    Container(
                                      width: 1,
                                      height: LauncherWidgetSpacing.large,
                                      color: Colors.white.withValues(
                                        alpha: 0.08,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: LauncherWidgetSpacing.small),
                            // Event title + description
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    event.title,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      fontSize:
                                          LauncherWidgetSpacing.fontSubtitle,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(
                                    height: LauncherWidgetSpacing.tiny,
                                  ),
                                  Text(
                                    event.description.isNotEmpty
                                        ? event.description
                                        : 'No description',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.35,
                                      ),
                                      fontSize:
                                          LauncherWidgetSpacing.fontMedium,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: LauncherWidgetSpacing.small),
                            // Time + countdown badge
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  timeStr,
                                  style: GoogleFonts.orbitron(
                                    color: color.withValues(alpha: 0.8),
                                    fontSize: LauncherWidgetSpacing.fontMedium,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(
                                  height: LauncherWidgetSpacing.tiny,
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: LauncherWidgetSpacing.small - 2,
                                    vertical: LauncherWidgetSpacing.tiny / 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(
                                      LauncherWidgetSpacing.radiusTiny,
                                    ),
                                  ),
                                  child: Text(
                                    countdown,
                                    style: GoogleFonts.outfit(
                                      color: color.withValues(alpha: 0.7),
                                      fontSize: LauncherWidgetSpacing.fontTiny,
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
