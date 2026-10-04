import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/widgets/launcher/launcher_widget_spacing.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/user_profile/relationship_progression_service.dart';
import 'package:anime_waifu/services/ai_personalization/mood_service.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/models/waifu_profile.dart';

class ConversationContextWidget extends StatefulWidget {
  const ConversationContextWidget({super.key});

  @override
  State<ConversationContextWidget> createState() =>
      _ConversationContextWidgetState();
}

class _ConversationContextWidgetState
    extends State<ConversationContextWidget> {
  String _affectionLabel = 'Level 1 - Acquaintance';
  String _moodLabel = '☀️ Energetic';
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
      final stage =RelationshipProgressionService.instance.currentStage;
      const stages = RelationshipProgressionService.stages;
      final level = stages.indexOf(stage) + 1;
      final affectionLevel = (affectionService.points / 1000.0).clamp(0.0, 1.0);
      _affectionLabel = 'Level $level - ${stage.name} (${(affectionLevel * 100).round()}%)';
    } catch (_, st) {
      _affectionLabel = 'Level 1 - Acquaintance';
    }
    try {
      final mood = MoodService().currentMood.value;
      _moodLabel = MoodService.moodDisplay(mood);
    } catch (_, st) {
      _moodLabel = '☀️ Energetic';
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.cyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GlassCardHeader(
            title: 'AI CONTEXT',
            icon: Icons.psychology_rounded,
            accentColor: GlassAccents.cyan,
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
          _contextRow(
            Icons.person_outline_rounded,
            'Persona',
            WaifuProfiles.current.name,
          ),
          const SizedBox(height: LauncherWidgetSpacing.itemSpacing),
          _contextRow(
            Icons.favorite_outline_rounded,
            'Affection',
            _affectionLabel,
          ),
          const SizedBox(height: LauncherWidgetSpacing.itemSpacing),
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
        Icon(icon, size: LauncherWidgetSpacing.iconMedium, color: LauncherColors.cyan),
        const SizedBox(width: LauncherWidgetSpacing.small),
        Text(
          label,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: LauncherWidgetSpacing.fontMedium,
          ),
        ),
        const Spacer(),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: LauncherWidgetSpacing.fontMedium,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
