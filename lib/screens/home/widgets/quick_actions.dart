import 'package:anime_waifu/screens/home/widgets/notification_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class QuickActions extends StatelessWidget {
  final VoidCallback? onVoiceTap;
  final VoidCallback? onChatTap;
  final VoidCallback? onAppsTap;
  final VoidCallback? onNotificationsTap;
  final int notificationCount;
  final bool isListening;

  const QuickActions({
    super.key,
    this.onVoiceTap,
    this.onChatTap,
    this.onAppsTap,
    this.onNotificationsTap,
    this.notificationCount = 0,
    this.isListening = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          Expanded(
            child: _ActionChip(
              icon: isListening ? Icons.mic : Icons.mic_rounded,
              label: isListening ? 'Listening...' : 'Voice',
              onTap: onVoiceTap,
              isActive: isListening,
              activeColor: const Color(0xFFFF0057),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ActionChip(
              icon: Icons.chat_bubble_rounded,
              label: 'Chat',
              onTap: onChatTap,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ActionChip(
              icon: Icons.grid_view_rounded,
              label: 'Apps',
              onTap: onAppsTap,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: NotificationBadge(
              count: notificationCount,
              child: _ActionChip(
                icon: Icons.notifications_rounded,
                label: 'Alerts',
                onTap: onNotificationsTap,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool isActive;
  final Color activeColor;

  const _ActionChip({
    required this.icon,
    required this.label,
    this.onTap,
    this.isActive = false,
    this.activeColor = const Color(0xFFFF0057),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap?.call();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isActive
                ? [
                    activeColor.withValues(alpha: 0.25),
                    activeColor.withValues(alpha: 0.1),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.08),
                    Colors.white.withValues(alpha: 0.03),
                  ],
          ),
          border: Border.all(
            color: isActive
                ? activeColor.withValues(alpha: 0.35)
                : Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive
                  ? activeColor
                  : Colors.white.withValues(alpha: 0.8),
              size: 22,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: isActive
                    ? activeColor
                    : Colors.white.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
