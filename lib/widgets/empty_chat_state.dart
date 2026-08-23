import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Empty Chat State Widget
/// Shows when there are no messages in chat
class EmptyChatState extends StatelessWidget {
  final VoidCallback? onStartChat;

  const EmptyChatState({super.key, this.onStartChat});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Zero Two illustration placeholder
            Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    Colors.pink.withValues(alpha: 0.3),
                    Colors.purple.withValues(alpha: 0.3),
                  ],
                ),
              ),
              child: const Icon(
                Icons.favorite,
                size: 80,
                color: Colors.pinkAccent,
              ),
            ),
            const SizedBox(height: 32),
            
            Text(
              'Start a Conversation',
              style: GoogleFonts.outfit(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            
            Text(
              'Zero Two is waiting to talk with you~ 💕',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 16,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 32),
            
            // Suggested starters
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _suggestedChip(context, '👋 Say hello'),
                _suggestedChip(context, '💭 Tell me about your day'),
                _suggestedChip(context, '🎵 Play some music'),
                _suggestedChip(context, '❤️ I love you'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _suggestedChip(BuildContext context, String text) {
    return ActionChip(
      label: Text(text),
      onPressed: onStartChat,
      backgroundColor: Colors.white.withValues(alpha: 0.1),
      labelStyle: GoogleFonts.outfit(
        color: Colors.white,
        fontSize: 14,
      ),
    );
  }
}
