import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class SuggestionCards extends StatelessWidget {
  final List<String> suggestions;
  final Function(String)? onSuggestionTap;

  const SuggestionCards({
    super.key,
    this.suggestions = const [],
    this.onSuggestionTap,
  });

  static const _defaultSuggestions = [
    'Open WhatsApp',
    'Continue LeetCode',
    'Play Music',
    'Check Calendar',
    'Summarize Notifications',
    'What\'s the weather?',
  ];

  @override
  Widget build(BuildContext context) {
    final items = suggestions.isEmpty ? _defaultSuggestions : suggestions;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Suggestions',
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.4),
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((s) {
              return GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  onSuggestionTap?.call(s);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: Colors.white.withValues(alpha: 0.06),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Text(
                    s,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
