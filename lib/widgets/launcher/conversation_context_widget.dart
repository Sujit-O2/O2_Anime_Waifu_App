import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/user_profile/relationship_progression_service.dart';
import 'package:anime_waifu/services/ai_personalization/mood_service.dart';

class ConversationContextWidget extends StatefulWidget {
  const ConversationContextWidget({super.key});

  @override
  State<ConversationContextWidget> createState() =>
      _ConversationContextWidgetState();
}

class _ConversationContextWidgetState
    extends State<ConversationContextWidget> {
  String _affectionLabel = 'Level 1 - Acquaintance';
  String _moodLabel = '\u{2600}\u{FE0F} Energetic';
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loadContext();
      _loaded = true;
    }
  }

  void _loadContext() {
    try {
      final affectionService = context.read<AffectionService>();
      final stage = RelationshipProgressionService.instance.currentStage;
      final stages = RelationshipProgressionService.stages;
      final level = stages.indexOf(stage) + 1;
      final affectionLevel = (affectionService.points / 1000.0).clamp(0.0, 1.0);
      _affectionLabel = 'Level $level - ${stage.name} (${(affectionLevel * 100).round()}%)';
    } catch (_) {
      _affectionLabel = 'Level 1 - Acquaintance';
    }
    try {
      final mood = MoodService().currentMood.value;
      _moodLabel = MoodService.moodDisplay(mood);
    } catch (_) {
      _moodLabel = '\u{2600}\u{FE0F} Energetic';
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.cyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF06B6D4),
                      const Color(0xFF0EA5E9),
                    ],
                  ),
                ),
                child: const Center(
                  child: Icon(Icons.psychology_rounded,
                      size: 14, color: Colors.white),
                ),
              ),
              const SizedBox(width: 10),
              Text('AI Context',
                  style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          _contextRow(
            Icons.person_outline_rounded,
            'Persona',
            'Zero Two',
          ),
          const SizedBox(height: 8),
          _contextRow(
            Icons.favorite_outline_rounded,
            'Affection',
            _affectionLabel,
          ),
          const SizedBox(height: 8),
          _contextRow(
            Icons.mood_outlined,
            'Mood',
            _moodLabel,
          ),
        ],
      ),
    );
  }

  String _getMoodLabel() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Energetic \u2728';
    if (hour < 17) return 'Playful \ud83c\udfb6';
    if (hour < 21) return 'Affectionate \u2764\ufe0f';
    return 'Calm \ud83c\udf19';
  }

  Widget _contextRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 14, color: const Color(0xFF06B6D4)),
        const SizedBox(width: 8),
        Text(label,
            style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 11)),
        const Spacer(),
        Text(value,
            style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 11,
                fontWeight: FontWeight.w500)),
      ],
    );
  }
}
