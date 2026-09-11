import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:anime_waifu/services/utilities_core/quote_service.dart';
import 'package:anime_waifu/core/launcher_colors.dart';
import 'premium_glass_card.dart';
import 'launcher_widget_spacing.dart';

/// DailyQuoteWidget — Shows a random inspirational quote with premium glass UI.
class DailyQuoteWidget extends StatefulWidget {
  const DailyQuoteWidget({super.key});

  @override
  State<DailyQuoteWidget> createState() => _DailyQuoteWidgetState();
}

class _DailyQuoteWidgetState extends State<DailyQuoteWidget> {
  late String _currentQuoteText;
  final _random = Random();

  @override
  void initState() {
    super.initState();
    _currentQuoteText = QuoteService.getDailyQuote();
  }

  void _nextQuote() {
    HapticFeedback.lightImpact();
    setState(() {
      _currentQuoteText = _random.nextDouble() < 0.3
          ? QuoteService.getRandomZeroTwoQuote()
          : QuoteService.getDailyQuote();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.purple,
      onTap: _nextQuote,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────────
          Row(
            children: [
              const GlassCardHeader(
                title: 'Quote',
                icon: Icons.format_quote_rounded,
                accentColor: LauncherColors.secondary,
              ),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  Share.share(_currentQuoteText);
                },
                child: Container(
                  width: LauncherWidgetSpacing.iconContainerSmall,
                  height: LauncherWidgetSpacing.iconContainerSmall,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(
                      LauncherWidgetSpacing.radiusTiny,
                    ),
                  ),
                  child: Icon(
                    Icons.share_rounded,
                    color: Colors.white.withValues(alpha: 0.4),
                    size: LauncherWidgetSpacing.iconSmall,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),

          // ── Quote text ───────────────────────────────────────────────────
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Text(
              _currentQuoteText,
              key: ValueKey(_currentQuoteText),
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: LauncherWidgetSpacing.fontSubtitle,
                fontWeight: FontWeight.w500,
                height: 1.5,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),

          const SizedBox(height: LauncherWidgetSpacing.tiny),
        ],
      ),
    );
  }
}
