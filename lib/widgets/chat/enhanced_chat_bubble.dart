import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/games_gamification/game_sounds_service.dart';
import 'package:anime_waifu/widgets/chat/reaction_emoji_picker.dart';
import 'package:anime_waifu/core/widgets/optimized_image.dart';

class EnhancedChatBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isOutgoing;

  const EnhancedChatBubble({
    super.key,
    required this.message,
    this.isOutgoing = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(
        left: isOutgoing ? 64 : 0,
        right: isOutgoing ? 0 : 64,
        top: 6,
        bottom: 6,
      ),
      child: Row(
        mainAxisAlignment: isOutgoing
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // AI avatar (only for incoming)
          if (!isOutgoing) ...[
            _ModernAvatarDot(tokens: tokens, isDark: isDark),
            const SizedBox(width: 12),
          ],

          // Bubble
          Flexible(
            child: GestureDetector(
              onTap: () {
                GameSoundsService.instance.playTap();
              },
              onLongPress: isOutgoing
                  ? null
                  : () {
                      GameSoundsService.instance.playReveal();
                      _showReactions(context, message.id);
                    },
              child: Column(
                crossAxisAlignment: isOutgoing
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  // Sleek bubble
                  ClipRRect(
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(20),
                      topRight: const Radius.circular(20),
                      bottomLeft: Radius.circular(isOutgoing ? 20 : 4),
                      bottomRight: Radius.circular(isOutgoing ? 4 : 20),
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: isOutgoing
                              ? tokens.glowColor.withValues(
                                  alpha: isDark ? 0.9 : 1.0,
                                )
                              : (isDark
                                    ? Colors.white.withValues(alpha: 0.1)
                                    : Colors.white.withValues(alpha: 0.9)),
                          border: Border.all(
                            color: isOutgoing
                                ? Colors.transparent
                                : (isDark
                                      ? Colors.white.withValues(alpha: 0.15)
                                      : Colors.black.withValues(alpha: 0.05)),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isOutgoing
                                  ? tokens.glowColor.withValues(alpha: 0.25)
                                  : Colors.black.withValues(alpha: 0.04),
                              blurRadius: 20,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message.content,
                              style: GoogleFonts.inter(
                                color: isOutgoing
                                    ? Colors.white
                                    : theme.colorScheme.onSurface,
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                height: 1.5,
                              ),
                            ),
                            if (message.imageUrl case final imageUrl?) ...[
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  imageUrl,
                                  cacheWidth: 300,
                                  height: 180,
                                  fit: BoxFit.cover,
                                  // AQ58: bound the decode to the rendered height.
                                  cacheHeight: ImageDecodeBudget.tile(
                                    180,
                                    MediaQuery.devicePixelRatioOf(context),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Timestamp
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      _formatTime(message.timestamp),
                      style: GoogleFonts.inter(
                        color: tokens.textSoft,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _showReactions(BuildContext context, String messageId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => ReactionEmojiPicker(
        onSelected: (emoji) {
          GameSoundsService.instance.playTap();
          Navigator.pop(context);
        },
        onClose: () => Navigator.pop(context),
      ),
    );
  }
}

// ── Modern avatar dot shown next to AI messages ───────────────────────
class _ModernAvatarDot extends StatelessWidget {
  final AppDesignTokens tokens;
  final bool isDark;

  const _ModernAvatarDot({required this.tokens, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tokens.glowColor.withValues(alpha: isDark ? 0.2 : 0.1),
        border: Border.all(
          color: tokens.glowColor.withValues(alpha: 0.5),
          width: 1.5,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.auto_awesome_rounded,
          color: tokens.glowColor,
          size: 18,
        ),
      ),
    );
  }
}
