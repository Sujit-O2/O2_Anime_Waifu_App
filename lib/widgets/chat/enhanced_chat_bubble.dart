import 'package:flutter/material.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/widgets/chat/reaction_emoji_picker.dart';

class EnhancedChatBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isOutgoing;
  
  const EnhancedChatBubble({super.key, required this.message, this.isOutgoing = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return GestureDetector(
      onLongPress: isOutgoing ? null : () => _showReactions(context, message.id),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: isOutgoing
                ? [theme.primaryColor, theme.colorScheme.secondary]
                : [theme.colorScheme.surface, theme.colorScheme.onSurface.withAlpha(10)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(30),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.content,
              style: TextStyle(
                color: isOutgoing ? Colors.white : theme.colorScheme.onSurface,
                fontSize: 16,
              ),
            ),
            if (message.imageUrl != null) ... [
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(message.imageUrl!, height: 100, fit: BoxFit.cover),
              ),
            ],
          ],
        ),
      ),
    );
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