// Launcher notifications section — extracted from _O2LauncherHomeState.
//
// Renders the "Recent" notification cards with dismiss/undo behaviour.
// Pure presentation: the parent owns the data and the dismiss callbacks.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:flutter/services.dart';
import 'package:anime_waifu/widgets/launcher/section_header.dart';

/// Data for one notification card.
class LauncherNotification {
  const LauncherNotification({
    required this.appName,
    required this.title,
    required this.body,
  });

  final String appName;
  final String title;
  final String body;
}

/// Builds the recent-notifications section.
///
/// [notifications] is the full list; only the first four are shown.
/// [dismissedIndices] are hidden without being removed from the list.
/// [onDismiss] is called with the card index when the user swipes it away;
/// [onUndo] restores a dismissed card.
class LauncherNotificationsSection extends StatelessWidget {
  const LauncherNotificationsSection({
    super.key,
    required this.notifications,
    required this.dismissedIndices,
    required this.onDismiss,
    required this.onUndo,
  });

  final List<LauncherNotification> notifications;
  final Set<int> dismissedIndices;
  final ValueChanged<int> onDismiss;
  final ValueChanged<int> onUndo;

  @override
  Widget build(BuildContext context) {
    if (notifications.isEmpty) return const SizedBox.shrink();
    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            label: 'Recent',
            trailing: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
          const SizedBox(height: 2),
          ...notifications.take(4).toList().asMap().entries.map((entry) {
            final index = entry.key;
            final notif = entry.value;
            if (dismissedIndices.contains(index)) {
              return const SizedBox.shrink();
            }
            return Dismissible(
              key: ValueKey('notif_$index'),
              direction: DismissDirection.endToStart,
              onDismissed: (_) => onDismiss(index),
              background: Container(
                margin: const EdgeInsets.only(bottom: 12),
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
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.06),
                      Colors.white.withValues(alpha: 0.02),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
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
                        color:
                            LauncherColors.accentSoft.withValues(alpha: 0.8),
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
      ),
    );
  }
}

/// Haptic + snackbar feedback for a dismissed notification.
void showNotificationDismissedSnackBar(
  BuildContext context,
  VoidCallback onUndo,
) {
  HapticGate.run(HapticFeedback.mediumImpact);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        'Notification dismissed',
        style: GoogleFonts.outfit(color: Colors.white, fontSize: 12),
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      action: SnackBarAction(
        label: 'Undo',
        textColor: LauncherColors.accent,
        onPressed: onUndo,
      ),
      duration: const Duration(seconds: 3),
    ),
  );
}
