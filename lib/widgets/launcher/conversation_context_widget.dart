import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/user_profile/relationship_progression_service.dart';
import 'package:anime_waifu/services/ai_personalization/mood_service.dart';
import 'package:anime_waifu/core/launcher_colors.dart';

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
      final affectionService = AffectionService.instance;
      final stage = RelationshipProgressionService.instance.currentStage;
      const stages = RelationshipProgressionService.stages;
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
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      LauncherColors.cyan,
                      Color(0xFF0EA5E9),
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

  Widget _contextRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 14, color: LauncherColors.cyan),
        const SizedBox(width: 8),
        Text(label,
            style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 11)),
        const Spacer(),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 11,
                fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}
