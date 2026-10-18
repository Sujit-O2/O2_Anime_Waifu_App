import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config/app_themes.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

const _reactions = ['❤️', '😂', '😮', '😢', '🔥', '👏', '💕', '✨'];

Future<void> showReactionPicker(
  BuildContext context, {
  required ChatMessage msg,
  required VoidCallback onReactionChanged,
  required VoidCallback onAffectionGained,
}) async {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final tokens = context.appTokens;
  await showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => Container(
      margin: const EdgeInsets.all(12),
      child: GlassCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        glow: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'React to this message',
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pick a quick response for this assistant reply.',
              style: TextStyle(color: tokens.textMuted, fontSize: 11.5),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _reactions.map((emoji) {
                final isSelected = msg.reaction == emoji;
                return GestureDetector(
                  onTap: () async {
                    Navigator.pop(context);
                    final isHeart = emoji == '❤️';
                    final isNew = msg.reaction != emoji;
                    // #255: immutable model — use copyWith and update provider lists
                    final updated = msg.copyWith(
                      reaction: isSelected ? null : emoji,
                    );
                    try {
                      final cp = Provider.of<ChatProvider>(
                        context,
                        listen: false,
                      );
                      final idx = cp.messages.indexWhere((m) => m.id == msg.id);
                      if (idx != -1) cp.messages[idx] = updated;
                      final pIdx = cp.pastMessages.indexWhere(
                        (m) => m.id == msg.id,
                      );
                      if (pIdx != -1) cp.pastMessages[pIdx] = updated;
                    } catch (e, st) {
                      AppLogger.warn(
                        'ReactionPickerSheet',
                        'Caught: $e',
                        e,
                        st,
                      );
                    }
                    onReactionChanged();
                    if (isHeart && isNew && msg.role == 'assistant') {
                      await AffectionService.instance.addPoints(5);
                      onAffectionGained();
                    }
                    HapticGate.run(HapticFeedback.lightImpact);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? tokens.heroGradient
                          : LinearGradient(
                              colors: <Color>[
                                tokens.panelElevated,
                                tokens.panelMuted,
                              ],
                            ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? colors.primary.withValues(alpha: 0.42)
                            : tokens.outline,
                      ),
                      boxShadow: isSelected
                          ? <BoxShadow>[
                              BoxShadow(
                                color: colors.primary.withValues(alpha: 0.22),
                                blurRadius: 18,
                                spreadRadius: -2,
                              ),
                            ]
                          : null,
                    ),
                    child: Text(emoji, style: const TextStyle(fontSize: 26)),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}
