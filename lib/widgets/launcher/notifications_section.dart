import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/widgets/launcher/launcher_card.dart';
import 'package:anime_waifu/widgets/launcher/section_header.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class NotificationsSection extends StatelessWidget {
  final List<NotificationInfo> notifications;
  final Set<int> dismissedNotifs;
  final Function(int)? onDismiss;
  final Function(int)? onUndoDismiss;

  const NotificationsSection({
    super.key,
    required this.notifications,
    required this.dismissedNotifs,
    this.onDismiss,
    this.onUndoDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          label: 'Recent',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${notifications.length}',
              style: GoogleFonts.orbitron(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...notifications.take(4).toList().asMap().entries.map((entry) {
          final index = entry.key;
          final notif = entry.value;
          if (dismissedNotifs.contains(index)) return const SizedBox.shrink();
          return Dismissible(
            key: ValueKey('notif_$index'),
            direction: DismissDirection.endToStart,
            onDismissed: (_) {
              HapticGate.run(HapticFeedback.mediumImpact);
              onDismiss?.call(index);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Notification dismissed',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                  backgroundColor: LauncherColors.surface,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  action: SnackBarAction(
                    label: 'Undo',
                    textColor: LauncherColors.accent,
                    onPressed: () {
                      onUndoDismiss?.call(index);
                    },
                  ),
                  duration: const Duration(seconds: 3),
                ),
              );
            },
            background: Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    LauncherColors.red.withValues(alpha: 0.3),
                    LauncherColors.red.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              child: Icon(
                Icons.delete_rounded,
                color: LauncherColors.red.withValues(alpha: 0.8),
                size: 20,
              ),
            ),
            child: LauncherCard(
              margin: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          LauncherColors.accent.withValues(alpha: 0.15),
                          LauncherColors.secondary.withValues(alpha: 0.15),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.notifications_active_rounded,
                      color: LauncherColors.accentSoft.withValues(alpha: 0.8),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          notif.title.isNotEmpty ? notif.title : notif.appName,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (notif.body.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            notif.body,
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.62),
                              fontSize: 11,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        if (notif.appName.isNotEmpty &&
                            notif.title.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            notif.appName,
                            style: GoogleFonts.outfit(
                              color: LauncherColors.accentSoft.withValues(
                                alpha: 0.85,
                              ),
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
