import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/ai_personalization/ai_copilot_service.dart';
import 'package:anime_waifu/services/ai_personalization/mood_service.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'premium_glass_card.dart';
import 'launcher_widget_spacing.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class AiQuickActionsWidget extends StatefulWidget {
  final VoidCallback? onOpenChat;
  final VoidCallback? onVoiceActivate;
  final Function(String)? onCommand;

  const AiQuickActionsWidget({
    super.key,
    this.onOpenChat,
    this.onVoiceActivate,
    this.onCommand,
  });

  @override
  State<AiQuickActionsWidget> createState() => _AiQuickActionsWidgetState();
}

class _AiQuickActionsWidgetState extends State<AiQuickActionsWidget> {
  List<_SuggestionAction> _suggestions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _generateSuggestions();
  }

  Future<void> _generateSuggestions() async {
    setState(() => _loading = true);
    try {
      final copilot = AICopilotService();
      final mood = MoodService().currentMood.value;
      final suggestion = await copilot.generateProactiveSuggestion(
        currentTime: DateTime.now(),
        currentMood: mood.name,
        currentActivity: '',
      );
      if (mounted) {
        setState(() {
          _suggestions = [
            _SuggestionAction(
              icon: Icons.access_time_rounded,
              label: suggestion.message.length > 30
                  ? '${suggestion.message.substring(0, 28)}...'
                  : suggestion.message,
              onTap: () => widget.onCommand?.call(suggestion.message),
              whyTooltip: suggestion.reason,
            ),
            _SuggestionAction(
              icon: Icons.mood_rounded,
              label: 'How are you?',
              onTap: () => widget.onOpenChat?.call(),
            ),
            _SuggestionAction(
              icon: Icons.mic_rounded,
              label: 'Voice Mode',
              onTap: () => widget.onVoiceActivate?.call(),
            ),
            _SuggestionAction(
              icon: Icons.tips_and_updates_rounded,
              label: 'What can you do?',
              onTap: () => widget.onCommand?.call('what can you do'),
            ),
          ];
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _suggestions = _getFallbackSuggestions();
          _loading = false;
        });
      }
    }
  }

  List<_SuggestionAction> _getFallbackSuggestions() {
    return [
      _SuggestionAction(
        icon: Icons.mood_rounded,
        label: 'How are you?',
        onTap: () => widget.onOpenChat?.call(),
      ),
      _SuggestionAction(
        icon: Icons.lightbulb_outline,
        label: 'Daily Tip',
        onTap: () => widget.onCommand?.call('give me a tip'),
      ),
      _SuggestionAction(
        icon: Icons.mic_rounded,
        label: 'Voice Mode',
        onTap: () => widget.onVoiceActivate?.call(),
      ),
      _SuggestionAction(
        icon: Icons.tips_and_updates_rounded,
        label: 'What can you do?',
        onTap: () => widget.onCommand?.call('what can you do'),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.pink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: GlassCardHeader(
                  title: 'QUICK ACTIONS',
                  icon: Icons.auto_awesome_rounded,
                  accentColor: GlassAccents.pink,
                ),
              ),
              if (_loading)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Semantics(
                  label: 'Refresh suggestions',
                  button: true,
                  child: GestureDetector(
                    onTap: _generateSuggestions,
                    child: Icon(
                      Icons.refresh_rounded,
                      size: LauncherWidgetSpacing.iconMedium,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
          if (_loading)
            const SizedBox(
              height: 30,
              child: Center(
                child: Text(
                  'Generating suggestions...',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: LauncherWidgetSpacing.fontMedium,
                  ),
                ),
              ),
            )
          else
            Wrap(
              spacing: LauncherWidgetSpacing.small,
              runSpacing: LauncherWidgetSpacing.small,
              children: _suggestions.map((action) {
                final chip = _ActionChip(
                  icon: action.icon,
                  label: action.label,
                  onTap: () {
                    HapticGate.run(HapticFeedback.lightImpact);
                    action.onTap.call();
                  },
                );
                final why = action.whyTooltip?.trim();
                if (why == null || why.isEmpty) return chip;
                // AI-019: provenance on tap-less long-press/hover.
                return Tooltip(
                  message: why,
                  triggerMode: TooltipTriggerMode.longPress,
                  child: chip,
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _SuggestionAction {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// AI-019 — optional "why was this suggested" text shown as a tooltip on
  /// the chip (present for copilot-generated suggestions only).
  final String? whyTooltip;

  _SuggestionAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.whyTooltip,
  });
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: LauncherWidgetSpacing.medium,
          vertical: LauncherWidgetSpacing.small,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(
            LauncherWidgetSpacing.radiusXLarge,
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: LauncherWidgetSpacing.iconMedium,
              color: LauncherColors.accent,
            ),
            const SizedBox(width: LauncherWidgetSpacing.small),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: LauncherWidgetSpacing.fontMedium,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
