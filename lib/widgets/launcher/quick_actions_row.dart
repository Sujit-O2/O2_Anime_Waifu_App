import 'package:flutter/material.dart';
import 'package:anime_waifu/widgets/launcher/pressable_action.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

class QuickActionsRow extends StatelessWidget {
  final VoidCallback? onSpeak;
  final VoidCallback? onChat;

  const QuickActionsRow({
    super.key,
    this.onSpeak,
    this.onChat,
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
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: actions.map((action) {
        return PressableAction(action: action);
      }).toList(),
    );
  }
}
