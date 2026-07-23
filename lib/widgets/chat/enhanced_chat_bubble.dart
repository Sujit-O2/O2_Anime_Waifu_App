import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/chat_message.dart';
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
        left: isOutgoing ? 52 : 0,
        right: isOutgoing ? 0 : 52,
        top: 3,
        bottom: 3,
      ),
      child: Row(
        mainAxisAlignment:
            isOutgoing ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // AI avatar (only for incoming)
          if (!isOutgoing) ...[
            _AvatarDot(tokens: tokens),
            const SizedBox(width: 8),
          ],

          // Bubble
          Flexible(
            child: GestureDetector(
              onLongPress:
                  isOutgoing ? null : () => _showReactions(context, message.id),
              child: Column(
                crossAxisAlignment: isOutgoing
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 11),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(20),
                        topRight: const Radius.circular(20),
                        bottomLeft: Radius.circular(isOutgoing ? 20 : 4),
                        bottomRight: Radius.circular(isOutgoing ? 4 : 20),
                      ),
                      gradient: isOutgoing
                          ? tokens.heroGradient
                          : null,
                      color: isOutgoing ? null : tokens.panelElevated,
                      border: isOutgoing
                          ? null
                          : Border.all(color: tokens.outline, width: 1.0),
                      boxShadow: [
                        BoxShadow(
                          color: isOutgoing
                              ? tokens.glowColor.withValues(alpha: 0.22)
                              : Colors.black.withValues(alpha: 0.14),
                          blurRadius: isOutgoing ? 14 : 8,
                          offset: const Offset(0, 3),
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
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            height: 1.45,
                          ),
                        ),
                        if (message.imageUrl != null) ...[
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(message.imageUrl!,
                                height: 140, fit: BoxFit.cover),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  // Timestamp
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      _formatTime(message.timestamp),
                      style: GoogleFonts.outfit(
                        color: tokens.textMuted.withValues(alpha: 0.65),
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Trailing space for outgoing
          if (isOutgoing) const SizedBox(width: 4),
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
          Navigator.pop(context);
        },
        onClose: () => Navigator.pop(context),
      ),
    );
  }
}

// ── Small avatar dot shown next to AI messages ───────────────────────────────
class _AvatarDot extends StatelessWidget {
  final AppDesignTokens tokens;
  const _AvatarDot({required this.tokens});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: tokens.heroGradient,
        boxShadow: [
          BoxShadow(
            color: tokens.glowColor.withValues(alpha: 0.3),
            blurRadius: 8,
            spreadRadius: -2,
          ),
        ],
      ),
      child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 15),
    );
  }
}