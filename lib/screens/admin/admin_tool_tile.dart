import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';

import 'admin_tool_model.dart';

/// T1: Standalone, const-constructible stateless tile. The hub keys it with a
/// [ValueKey] of the tool id, so selecting a tool only rebuilds the pressed
/// tile instead of every row. T13: receives the cached [ColorScheme] + tokens
/// instead of re-resolving them in each row's builder closure. T15 skipped:
/// destination pages expose no matching Hero tag (see report).
class AdminTile extends StatelessWidget {
  const AdminTile({
    super.key,
    required this.tool,
    required this.colors,
    required this.tokens,
    required this.onTap,
  });

  final AdminToolModel tool;
  final ColorScheme colors;
  final AppDesignTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // T5: Semantics for screen readers; decorative icons excluded.
    return Semantics(
      button: true,
      enabled: true,
      label: tool.title,
      hint: tool.subtitle,
      child: GestureDetector(
        onTap: onTap,
        child: GlassCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.all(16),
          glow: true,
          child: Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: colors.primary.withValues(alpha: 0.15),
                        blurRadius: 8,
                        spreadRadius: -2,
                      ),
                    ],
                  ),
                  child: Icon(
                    tool.icon,
                    color: colors.primary,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tool.title,
                      style: GoogleFonts.outfit(
                        color: colors.onSurface,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tool.subtitle,
                      style: GoogleFonts.outfit(
                        color: tokens.textMuted,
                        fontSize: 11.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ExcludeSemantics(
                child: Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: tokens.textMuted,
                  size: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
