import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/games_gamification/game_sounds_service.dart';
import 'package:anime_waifu/widgets/chat/reaction_emoji_picker.dart';

class EnhancedChatBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isOutgoing;

  const EnhancedChatBubble(
      {super.key, required this.message, this.isOutgoing = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;

    return Padding(
      padding: EdgeInsets.only(
        left: isOutgoing ? 56 : 0,
        right: isOutgoing ? 0 : 56,
        top: 4,
        bottom: 4,
      ),
      child: Row(
        mainAxisAlignment:
            isOutgoing ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // AI avatar (only for incoming)
          if (!isOutgoing) ...[
            _GlassAvatarDot(tokens: tokens),
            const SizedBox(width: 10),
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
                  // Glassmorphic bubble
                  ClipRRect(
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(22),
                      topRight: const Radius.circular(22),
                      bottomLeft: Radius.circular(isOutgoing ? 22 : 6),
                      bottomRight: Radius.circular(isOutgoing ? 6 : 22),
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(
                          sigmaX: isOutgoing ? 12 : 16,
                          sigmaY: isOutgoing ? 12 : 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 13),
                        decoration: BoxDecoration(
                          gradient: isOutgoing
                              ? LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    tokens.glowColor.withValues(alpha: 0.7),
                                    tokens.tertiary.withValues(alpha: 0.6),
                                  ],
                                )
                              : LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.white.withValues(alpha: 0.1),
                                    Colors.white.withValues(alpha: 0.05),
                                  ],
                                ),
                          border: isOutgoing
                              ? null
                              : Border.all(
                                  color:
                                      Colors.white.withValues(alpha: 0.12),
                                  width: 1,
                                ),
                          boxShadow: [
                            BoxShadow(
                              color: isOutgoing
                                  ? tokens.glowColor.withValues(alpha: 0.25)
                                  : Colors.black.withValues(alpha: 0.15),
                              blurRadius: isOutgoing ? 16 : 10,
                              offset: const Offset(0, 4),
                              spreadRadius: -2,
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message.content,
                              style: GoogleFonts.outfit(
                                color: isOutgoing
                                    ? Colors.white
                                    : theme.colorScheme.onSurface,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                height: 1.5,
                                letterSpacing: 0.2,
                              ),
                            ),
                            if (message.imageUrl != null) ...[
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.network(message.imageUrl!,
                                    height: 150, fit: BoxFit.cover),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Timestamp
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      _formatTime(message.timestamp),
                      style: GoogleFonts.outfit(
                        color: tokens.textMuted.withValues(alpha: 0.5),
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Trailing space for outgoing
          if (isOutgoing) const SizedBox(width: 6),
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

// ── Glassmorphic avatar dot shown next to AI messages ───────────────────────
class _GlassAvatarDot extends StatelessWidget {
  final AppDesignTokens tokens;
  const _GlassAvatarDot({required this.tokens});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.glowColor.withValues(alpha: 0.5),
            tokens.tertiary.withValues(alpha: 0.4),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: tokens.glowColor.withValues(alpha: 0.35),
            blurRadius: 10,
            spreadRadius: -2,
          ),
        ],
      ),
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: Container(
            color: Colors.white.withValues(alpha: 0.06),
            child: const Icon(
              Icons.favorite_rounded,
              color: Colors.white,
              size: 16,
            ),
          ),
        ),
      ),
    );
  }
}
