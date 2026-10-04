import 'package:flutter/material.dart';
import 'package:anime_waifu/widgets/launcher/pressable_action.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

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
        color: LauncherColors.accent,
        onTap: onSpeak ?? () {},
      ),
      QuickAction(
        icon: Icons.chat_rounded,
        label: 'Chat',
        color: LauncherColors.secondary,
        onTap: onChat ?? () {},
      ),
      QuickAction(
        icon: Icons.search_rounded,
        label: 'Search',
        color: LauncherColors.cyan,
        onTap: onSearch ?? () {},
      ),
      QuickAction(
        icon: Icons.notifications_rounded,
        label: 'Notifs',
        color: LauncherColors.gold,
        onTap: onNotifications ?? () {},
      ),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: actions.map((action) {
        return PressableAction(action: action);
      }).toList(),
    );
  }
}
