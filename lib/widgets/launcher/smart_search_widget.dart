import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'premium_glass_card.dart';

/// SmartSearchWidget — AI-powered search with quick suggestions.
class SmartSearchWidget extends StatelessWidget {
  const SmartSearchWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      ),
      accentColor: GlassAccents.cyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.search_rounded, color: GlassAccents.cyan, size: 16),
              const SizedBox(width: 8),
              Text('SMART SEARCH', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.4), fontSize: 10, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 0.5),
            ),
            child: Row(
              children: [
                Icon(Icons.search, color: Colors.white.withValues(alpha: 0.3), size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text('Search apps, notes, or ask AI...', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.4), fontSize: 12))),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _buildSuggestion('Weather'),
              _buildSuggestion('News'),
              _buildSuggestion('Crypto prices'),
              _buildSuggestion('Notes'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestion(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF06B6D4).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF06B6D4).withValues(alpha: 0.3), width: 0.5),
      ),
      child: Text(label, style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.8), fontSize: 10)),
    );
  }
}