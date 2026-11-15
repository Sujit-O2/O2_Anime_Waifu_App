import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/providers/theme_provider.dart';
import 'package:anime_waifu/services/user_profile/custom_theme_service.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// ThemesPage — Premium theme gallery with live preview cards
/// ─────────────────────────────────────────────────────────────────────────────
class ThemesPage extends StatefulWidget {
  const ThemesPage({super.key});
  @override
  State<ThemesPage> createState() => _ThemesPageState();
}

class _ThemesPageState extends State<ThemesPage> {
  final CustomThemeService _customThemeService = CustomThemeService();

  static const _themeDescriptions = <AppThemeMode, String>{
    AppThemeMode.zeroTwo:
        'Blood crimson & sakura pink — her signature aesthetic',
    AppThemeMode.cyberPhantom:
        'Electric cyan & violet — neon-drenched cyberpunk',
    AppThemeMode.velvetNoir: 'Rose gold & champagne — luxury dark elegance',
    AppThemeMode.toxicVenom: 'Acid green & lime — terminal hacker aesthetic',
    AppThemeMode.astralDream: 'Lavender & aurora pink — ethereal cosmic dream',
    AppThemeMode.infernoCore: 'Molten orange & lava red — volcanic intensity',
    AppThemeMode.arcticBlade: 'Ice blue & frost white — minimal arctic blade',
    AppThemeMode.goldenEmperor: '24K gold & bronze — royal opulence',
    AppThemeMode.phantomViolet: 'Deep purple & magenta — dark mystery',
    AppThemeMode.oceanAbyss: 'Bioluminescent teal — deep sea glow',
  };

  static const _themeEmojis = <AppThemeMode, String>{
    AppThemeMode.zeroTwo: '🩸',
    AppThemeMode.cyberPhantom: '⚡',
    AppThemeMode.velvetNoir: '🥀',
    AppThemeMode.toxicVenom: '☠️',
    AppThemeMode.astralDream: '✨',
    AppThemeMode.infernoCore: '🌋',
    AppThemeMode.arcticBlade: '❄️',
    AppThemeMode.goldenEmperor: '👑',
    AppThemeMode.phantomViolet: '🔮',
    AppThemeMode.oceanAbyss: '🌊',
  };

  @override
  void initState() {
    super.initState();
    unawaited(_customThemeService.initialize());
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<ThemeProvider>();
    final currentMode = tp.mode;
    final themes = ThemeProvider.activeThemeModes.toList();
    final theme = Theme.of(context);
    final tokens = context.appTokens;

    return SafeArea(
      top: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        cacheExtent: 250,
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(height: MediaQuery.paddingOf(context).top + 60),
          ),
          // ── Header ────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Column(
                children: [
                  Text(
                    'ATMOSPHERE',
                    style: GoogleFonts.outfit(
                      color: theme.colorScheme.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '10 premium themes with unique fonts, effects & vibes',
                    style: GoogleFonts.outfit(
                      color: tokens.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: _buildVisualModeSwitcher(tp),
            ),
          ),

          // ── Current Theme Hero ─────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: _buildCurrentThemeHero(currentMode),
            ),
          ),

          // ── Theme Grid ────────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.78,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _buildThemeCard(themes[i], currentMode, tp),
                childCount: themes.length,
                addAutomaticKeepAlives: false,
                addRepaintBoundaries: true,
              ),
            ),
          ),

          // ── Custom Theme Creation Section ──────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CREATE CUSTOM',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: _showCreateThemeDialog,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: 0.06),
                            Colors.white.withValues(alpha: 0.02),
                          ],
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.18),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withValues(alpha: 0.05),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                            spreadRadius: 0,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_circle_outline_rounded,
                            color: Colors.white.withValues(alpha: 0.54),
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Create New Theme',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.54),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Your Custom Themes ─────────────────────────────────────────
          FutureBuilder<List<CustomTheme>>(
            future: _customThemeService.getAllCustomThemes(),
            builder: (ctx, snap) {
              final customThemes = snap.data;
              if (customThemes == null || customThemes.isEmpty) {
                return const SliverToBoxAdapter(child: SizedBox.shrink());
              }
              return SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'YOUR CUSTOM THEMES (${customThemes.length})',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 120,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: customThemes.length,
                          itemBuilder: (ctx, i) =>
                              _buildCustomThemePreview(customThemes[i]),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 30)),
        ],
      ),
    );
  }

  Widget _buildVisualModeSwitcher(ThemeProvider tp) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: tokens.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.outline),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor,
            blurRadius: 18,
            offset: const Offset(0, 10),
            spreadRadius: -12,
          ),
        ],
      ),
      child: Row(
        children: ThemeVisualMode.values.map((mode) {
          final selected = tp.visualMode == mode;
          return Expanded(
            child: GestureDetector(
              onTap: () => tp.setVisualMode(mode),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: selected
                      ? LinearGradient(
                          colors: [
                            theme.colorScheme.primary.withValues(alpha: 0.18),
                            theme.colorScheme.tertiary.withValues(alpha: 0.10),
                          ],
                        )
                      : null,
                  border: Border.all(
                    color: selected
                        ? theme.colorScheme.primary.withValues(alpha: 0.24)
                        : Colors.transparent,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      switch (mode) {
                        ThemeVisualMode.system => Icons.brightness_auto_rounded,
                        ThemeVisualMode.light => Icons.light_mode_rounded,
                        ThemeVisualMode.dark => Icons.dark_mode_rounded,
                      },
                      size: 18,
                      color: selected
                          ? theme.colorScheme.primary
                          : tokens.textMuted,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      switch (mode) {
                        ThemeVisualMode.system => 'System',
                        ThemeVisualMode.light => 'Light',
                        ThemeVisualMode.dark => 'Dark',
                      },
                      style: GoogleFonts.outfit(
                        color: selected
                            ? theme.colorScheme.onSurface
                            : tokens.textMuted,
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _showCreateThemeDialog() {
    final tokens = Theme.of(context).extension<AppDesignTokens>() ?? AppDesignTokens.fallback();
    final nameCtrl = TextEditingController();
    final primaryColorNotifier = ValueNotifier<Color>(Colors.red);
    final accentColorNotifier = ValueNotifier<Color>(tokens.glowColor);
    final backgroundColorNotifier = ValueNotifier<Color>(Colors.black);
    final secondaryColorNotifier = ValueNotifier<Color>(Colors.grey);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF12121A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Create New Theme',
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        content: StatefulBuilder(
          builder: (dialogCtx, setState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Theme name',
                    hintStyle: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.30),
                    ),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ValueListenableBuilder<Color>(
                  valueListenable: primaryColorNotifier,
                  builder: (_, pc, _) => _colorPickerRow('Primary', pc, (c) {
                    primaryColorNotifier.value = c;
                    setState(() {});
                  }),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<Color>(
                  valueListenable: accentColorNotifier,
                  builder: (_, ac, _) => _colorPickerRow('Accent', ac, (c) {
                    accentColorNotifier.value = c;
                    setState(() {});
                  }),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<Color>(
                  valueListenable: backgroundColorNotifier,
                  builder: (_, bc, _) => _colorPickerRow('Background', bc, (c) {
                    backgroundColorNotifier.value = c;
                    setState(() {});
                  }),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<Color>(
                  valueListenable: secondaryColorNotifier,
                  builder: (_, sc, _) => _colorPickerRow('Secondary', sc, (c) {
                    secondaryColorNotifier.value = c;
                    setState(() {});
                  }),
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder<Color>(
                  valueListenable: primaryColorNotifier,
                  builder: (_, pc, _) => ValueListenableBuilder<Color>(
                    valueListenable: accentColorNotifier,
                    builder: (_, ac, _) => ValueListenableBuilder<Color>(
                      valueListenable: backgroundColorNotifier,
                      builder: (_, bc, _) => ValueListenableBuilder<Color>(
                        valueListenable: secondaryColorNotifier,
                        builder: (_, sc, _) => Container(
                          height: 72,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [bc, sc.withValues(alpha: 0.6)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: pc.withValues(alpha: 0.6),
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              nameCtrl.text.trim().isEmpty
                                  ? 'Preview'
                                  : nameCtrl.text.trim(),
                              style: GoogleFonts.outfit(
                                color: pc,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.54)),
            ),
          ),
          TextButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isNotEmpty) {
                String hexColor(Color c) =>
                    '#${c.value.toRadixString(16).substring(2).toUpperCase()}';

                final theme = CustomTheme(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameCtrl.text.trim(),
                  primaryColor: hexColor(primaryColorNotifier.value),
                  accentColor: hexColor(accentColorNotifier.value),
                  backgroundColor: hexColor(backgroundColorNotifier.value),
                  secondaryColor: hexColor(secondaryColorNotifier.value),
                );
                await _customThemeService.createCustomTheme(theme);
                if (mounted) {
                  setState(() {});
                  if (mounted) {
                    Navigator.pop(context);
                  }
                }
              }
            },
            child: const Text(
              'Create',
              style: TextStyle(color: Colors.greenAccent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _colorPickerRow(String label, Color color, Function(Color) onChanged) {
    final tokens = Theme.of(context).extension<AppDesignTokens>() ?? AppDesignTokens.fallback();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 12,
          ),
        ),
        GestureDetector(
          onTap: () {
            final colors = [
              Colors.red,
              Colors.pinkAccent,
              Colors.deepPurpleAccent,
              Colors.blue,
              Colors.cyanAccent,
              Colors.tealAccent,
              Colors.green,
              Colors.limeAccent,
              Colors.amber,
              Colors.orange,
              Colors.deepOrangeAccent,
              tokens.glowColor,
              Colors.white,
              Colors.black,
            ];
            int currentIndex = 0;
            for (int i = 0; i < colors.length; i++) {
              if (colors[i].value == color.value) {
                currentIndex = i;
                break;
              }
            }
            final nextColor = colors[(currentIndex + 1) % colors.length];
            onChanged(nextColor);
          },
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomThemePreview(CustomTheme theme) {
    return Container(
      width: 100,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
        color: Colors.white.withValues(alpha: 0.03),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,

        children: [
          Text(
            theme.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _swatch(
                Color(int.parse(theme.primaryColor.replaceFirst('#', '0xff'))),
                12,
              ),
              const SizedBox(width: 4),
              _swatch(
                Color(int.parse(theme.accentColor.replaceFirst('#', '0xff'))),
                10,
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () async {
                  // Apply custom theme
                  if (kDebugMode)
                    AppLogger.debug(
                      'Auto',
                      'Applying custom theme: ${theme.name}',
                    );
                },
                child: const Icon(
                  Icons.check_circle_outline,
                  color: Colors.greenAccent,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () async {
                  await _customThemeService.deleteCustomTheme(theme.id);
                  if (!mounted) return;
                  setState(() {});
                },
                child: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                  size: 16,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentThemeHero(AppThemeMode mode) {
    final td = AppThemes.getTheme(mode);
    final primary = td.colorScheme.primary;
    final gradient = AppThemes.getGradient(mode);
    final name = AppThemes.getThemeName(mode);
    final emoji = _themeEmojis[mode] ?? '🎨';
    final theme = Theme.of(context);
    final tokens = context.appTokens;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: gradient.take(3).toList(),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: primary.withValues(alpha: 0.5), width: 2),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.25),
            blurRadius: 30,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 36)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ACTIVE THEME',
                  style: GoogleFonts.outfit(
                    color: primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name,
                  style: GoogleFonts.outfit(
                    color: theme.colorScheme.onSurface,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _themeDescriptions[mode] ?? '',
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 11,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeCard(
    AppThemeMode mode,
    AppThemeMode current,
    ThemeProvider tp,
  ) {
    final isActive = mode == current;
    final td = AppThemes.getRawTheme(mode);
    final primary = td.colorScheme.primary;
    final secondary = td.colorScheme.secondary;
    final accent = td.colorScheme.tertiary;
    final gradient = AppThemes.getGradient(mode);
    final name = AppThemes.getThemeName(mode);
    final emoji = _themeEmojis[mode] ?? '🎨';
    final particle = AppThemes.getParticleType(mode);
    final style = AppThemes.getStyle(mode);
    final theme = Theme.of(context);
    final tokens = context.appTokens;

    return RepaintBoundary(
      child: GestureDetector(
        onTap: () async {
          await tp.setMode(mode);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              colors: [
                gradient[0],
                gradient[1],
                gradient[2],
                gradient.length > 3 ? gradient[3] : gradient[2],
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: isActive ? primary.withValues(alpha: 0.8) : tokens.outline,
              width: isActive ? 2.5 : 1,
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.45),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: primary.withValues(alpha: 0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                      spreadRadius: -2,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: tokens.shadowColor,
                      blurRadius: 16,
                      offset: const Offset(0, 10),
                      spreadRadius: -10,
                    ),
                  ],
          ),
          child: Stack(
            children: [
              // Content
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Emoji + active badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(emoji, style: const TextStyle(fontSize: 28)),
                        if (isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  primary.withValues(alpha: 0.4),
                                  primary.withValues(alpha: 0.2),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: primary.withValues(alpha: 0.7),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: primary.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              'ACTIVE',
                              style: GoogleFonts.outfit(
                                color: primary,
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),

                    // Theme name
                    Text(
                      name,
                      style: GoogleFonts.outfit(
                        color: theme.colorScheme.onSurface,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Description
                    Text(
                      _themeDescriptions[mode] ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        color: tokens.textMuted,
                        fontSize: 9.5,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Color swatches
                    Row(
                      children: [
                        _swatch(primary, 18),
                        const SizedBox(width: 4),
                        _swatch(secondary, 14),
                        const SizedBox(width: 4),
                        _swatch(accent, 14),
                        const Spacer(),
                        // Style badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.panelMuted,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _particleName(particle),
                            style: GoogleFonts.outfit(
                              color: tokens.textSoft,
                              fontSize: 8,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Font preview
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        color: tokens.panelMuted,
                        child: Text(
                          style.hintText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: style.font(9, tokens.textSoft),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _swatch(Color c, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c,
        boxShadow: [BoxShadow(color: c.withValues(alpha: 0.4), blurRadius: 6)],
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
    );
  }

  String _particleName(ParticleType t) {
    switch (t) {
      case ParticleType.sakura:
        return '🌸 sakura';
      case ParticleType.rain:
        return '🌧 rain';
      case ParticleType.circles:
        return '○ circles';
      case ParticleType.lines:
        return '║ lines';
      case ParticleType.stars:
        return '★ stars';
      case ParticleType.embers:
        return '🔥 embers';
      case ParticleType.snow:
        return '❄ snow';
      case ParticleType.squares:
        return '◆ squares';
      case ParticleType.bubbles:
        return '○ bubbles';
      case ParticleType.leaves:
        return '🍃 leaves';
    }
  }
}
