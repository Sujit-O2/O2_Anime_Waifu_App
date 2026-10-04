import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class CosplayGuidePage extends StatefulWidget {
  const CosplayGuidePage({super.key});
  @override
  State<CosplayGuidePage> createState() => _CosplayGuidePageState();
}

class _CosplayGuidePageState extends State<CosplayGuidePage> {
  static final _characters = [
    {
      'name': WaifuProfiles.current.name,
      'anime': 'Darling in the Franxx',
      'color': 0xFFFF0057,
      'difficulty': 'Medium',
      'cost': '\$80-\$150',
      'parts': ['Pilot suit', 'Horns', 'Boots', 'Wig'],
    },
    {
      'name': 'Rem',
      'anime': 'Re:Zero',
      'color': 0xFF2196F3,
      'difficulty': 'Hard',
      'cost': '\$100-\$200',
      'parts': ['Maid dress', 'Blue wig', 'Headband', 'Apron'],
    },
    {
      'name': 'Miku',
      'anime': 'Vocaloid',
      'color': 0xFF00BCD4,
      'difficulty': 'Easy',
      'cost': '\$60-\$120',
      'parts': ['Tie', 'Skirt', 'Boots', 'Long teal wig'],
    },
    {
      'name': 'Hinata',
      'anime': 'Naruto',
      'color': 0xFFFF6D00,
      'difficulty': 'Easy',
      'cost': '\$50-\$100',
      'parts': ['Hoodie', 'Headband', 'Gloves', 'Sandals'],
    },
    {
      'name': 'Makise Kurisu',
      'anime': 'Steins;Gate',
      'color': 0xFFF44336,
      'difficulty': 'Medium',
      'cost': '\$70-\$130',
      'parts': ['Lab coat', 'Tie', 'Shorts', 'Brown wig'],
    },
    {
      'name': 'Mikasa',
      'anime': 'Attack on Titan',
      'color': 0xFF795548,
      'difficulty': 'Hard',
      'cost': '\$120-\$250',
      'parts': ['ODM gear', 'Cape', 'Harness', 'Scarf'],
    },
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tokens.panelMuted, tokens.panel, tokens.panelMuted],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildHeader(tokens, theme),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _characters.length,
                  itemBuilder: (_, i) {
                    return TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: Duration(milliseconds: 400 + i * 80),
                      curve: Curves.easeOutCubic,
                      builder: (_, opacity, child) => Opacity(
                        opacity: opacity,
                        child: Transform.translate(
                          offset: Offset(0, 20 * (1 - opacity)),
                          child: child,
                        ),
                      ),
                      child: _buildCharacterCard(_characters[i], tokens, theme),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: tokens.onSurface,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
            ),
            child: Icon(
              Icons.checkroom,
              color: theme.colorScheme.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Cosplay Guide',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCharacterCard(
    Map<String, dynamic> char,
    AppDesignTokens tokens,
    ThemeData theme,
  ) {
    final color = Color(char['color'] as int);
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      glow: true,
      glowColor: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    colors: [
                      color.withValues(alpha: 0.2),
                      color.withValues(alpha: 0.08),
                    ],
                  ),
                  border: Border.all(color: color.withValues(alpha: 0.3)),
                ),
                child: Center(
                  child: Text(
                    char['name'][0],
                    style: GoogleFonts.outfit(
                      color: color,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      char['name'] as String,
                      style: GoogleFonts.outfit(
                        color: tokens.onSurface,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      char['anime'] as String,
                      style: GoogleFonts.outfit(
                        color: tokens.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _infoChip('⚡ ${char['difficulty']}', color, tokens),
              _infoChip('💰 ${char['cost']}', color, tokens),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Parts needed:',
            style: GoogleFonts.outfit(
              color: tokens.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: (char['parts'] as List).map((p) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: color.withValues(alpha: 0.1),
                  border: Border.all(color: color.withValues(alpha: 0.2)),
                ),
                child: Text(
                  p as String,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: color,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _infoChip(String label, Color color, AppDesignTokens tokens) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: tokens.panelMuted,
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          color: tokens.textSoft,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
