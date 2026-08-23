import 'package:flutter/material.dart';
import 'package:anime_waifu/widgets/launcher/pressable_action.dart';

class QuickActionsRow extends StatelessWidget {
  final VoidCallback? onSpeak;
  final VoidCallback? onChat;
  final VoidCallback? onSearch;
  final VoidCallback? onNotifications;

  const QuickActionsRow({
    super.key,
    this.onSpeak,
    this.onChat,
    this.onSearch,
    this.onNotifications,
  });

  @override
  Widget build(BuildContext context) {
    final actions = [
      QuickAction(
          icon: Icons.mic_rounded,
          label: 'Speak',
          color: const Color(0xFFFF2D6F),
          onTap: onSpeak ?? () {}),
      QuickAction(
          icon: Icons.chat_rounded,
          label: 'Chat',
          color: const Color(0xFF8B5CF6),
          onTap: onChat ?? () {}),
      QuickAction(
          icon: Icons.search_rounded,
          label: 'Search',
          color: const Color(0xFF06B6D4),
          onTap: onSearch ?? () {}),
      QuickAction(
          icon: Icons.notifications_rounded,
          label: 'Notifs',
          color: const Color(0xFFF59E0B),
          onTap: onNotifications ?? () {}),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: actions.map((action) {
        return PressableAction(action: action);
      }).toList(),
    );
  }
}
