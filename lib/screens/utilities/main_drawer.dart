import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/di/service_locator.dart';
import 'package:anime_waifu/core/providers/persona_provider.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/screens/utilities/companion_profiles_page.dart';
import 'package:anime_waifu/screens/utilities/companion_selection_page.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/waifu_profile_applier.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class MainDrawer extends StatefulWidget {
  final int navIndex;
  final ValueChanged<int> onNavChanged;
  final bool drawerOpen;

  const MainDrawer({
    super.key,
    required this.navIndex,
    required this.onNavChanged,
    this.drawerOpen = false,
  });

  @override
  State<MainDrawer> createState() => _MainDrawerState();
}

class _MainDrawerState extends State<MainDrawer> {
  bool _settingsExpanded = false;

  SettingsProvider get _sp => context.read<SettingsProvider>();
  ThemeData get materialTheme => Theme.of(context);
  ColorScheme get colors => materialTheme.colorScheme;
  AppDesignTokens get tokens => context.appTokens;
  Color get primary => colors.primary;

  String get _appIconImageAsset =>
      context.read<SettingsProvider>().appIconImageAsset;
  String? get _effectiveAppIconCustomPath =>
      context.read<SettingsProvider>().effectiveAppIconCustomPath;

  Future<void> _setPersona(String persona) async {
    try {
      await WaifuProfileApplier.apply(context, persona);
    } catch (_) {
      await PrefsCache.instance.setString('selected_persona_v1', persona);
    }
    if (mounted) setState(() {});
  }

  ImageProvider _imageProviderFor({
    required String assetPath,
    required String? customPath,
  }) {
    if (customPath != null && customPath.trim().isNotEmpty) {
      if (customPath.startsWith('assets/')) {
        return AssetImage(customPath);
      }
      return FileImage(File(customPath.trim()));
    }
    return AssetImage(assetPath);
  }

  void _navigateTo(int index) {
    widget.onNavChanged(index);
    Navigator.of(context).pop();
  }

  void _pushNamed(String route) {
    final router = GoRouter.maybeOf(context);
    final navigator = Navigator.of(context);
    navigator.pop();
    if (router != null) {
      router.push(route);
      return;
    }
    navigator.pushNamed(route);
  }

  Future<void> _openCompanionSelection() async {
    final navigator = Navigator.of(context);
    navigator.pop();
    final newId = await navigator.push<String>(
      MaterialPageRoute<String>(
        builder: (_) => const CompanionSelectionPage(isStandalone: true),
      ),
    );
    if (newId != null && mounted) {
      await _setPersona(newId);
    }
  }

  void _openCompanionProfiles() {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const CompanionProfilesPage()),
    );
  }

  void _toggleLiteMode(bool enabled) {
    HapticGate.run(HapticFeedback.lightImpact);
    _sp.liteModeEnabled = !enabled;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _sp.liteModeEnabled
              ? 'Performance Mode: ON'
              : 'Performance Mode: OFF',
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<PersonaProvider?>();
    context.watch<SettingsProvider?>();
    final screenWidth = MediaQuery.sizeOf(context).width;
    final drawerWidth = (screenWidth * 0.84).clamp(0.0, 320.0).toDouble();

    return Drawer(
      width: drawerWidth,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      child: ClipRRect(
        borderRadius: const BorderRadius.horizontal(right: Radius.circular(24)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: materialTheme.scaffoldBackgroundColor.withValues(
                alpha: 0.82,
              ),
              border: Border(
                right: BorderSide(
                  color: tokens.outline.withValues(alpha: 0.75),
                ),
              ),
            ),
            child: TickerMode(
              enabled: widget.drawerOpen,
              child: SafeArea(
                top: false,
                bottom: true,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              tokens.panelMuted.withValues(alpha: 0.96),
                              materialTheme.scaffoldBackgroundColor.withValues(
                                alpha: 0.9,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DrawerStaggerItem(
                          index: 0,
                          child: _buildProfileHeader(),
                        ),
                        _buildRelationshipSection(),
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _DrawerStaggerItem(
                                  index: 1,
                                  child: _buildBrandStrip(),
                                ),
                                _sectionLabel('PRIMARY'),
                                _DrawerStaggerItem(
                                  index: 2,
                                  child: _drawerTile(
                                    label: 'Chat',
                                    icon: Icons.chat_bubble_outline_rounded,
                                    accent: primary,
                                    selected: widget.navIndex == 0,
                                    onTap: () => _navigateTo(0),
                                  ),
                                ),
                                _DrawerStaggerItem(
                                  index: 3,
                                  child: _drawerTile(
                                    label: 'Notifications',
                                    icon: Icons.notifications_none_rounded,
                                    accent: Colors.amber,
                                    selected: widget.navIndex == 1,
                                    onTap: () => _navigateTo(1),
                                  ),
                                ),
                                _sectionLabel('EXPLORE'),
                                _DrawerStaggerItem(
                                  index: 4,
                                  child: _drawerTile(
                                    label: 'See All Features',
                                    icon: Icons.explore_outlined,
                                    accent: Colors.cyanAccent,
                                    selected: widget.navIndex == 2,
                                    onTap: () => _navigateTo(2),
                                  ),
                                ),
                                _sectionLabel('COMPANIONS'),
                                _DrawerStaggerItem(
                                  index: 5,
                                  child: _drawerTile(
                                    label: 'Switch Companion',
                                    icon: Icons.theater_comedy_outlined,
                                    accent: Colors.cyanAccent,
                                    subtitle: WaifuProfiles.current.name,
                                    onTap: _openCompanionSelection,
                                  ),
                                ),
                                _DrawerStaggerItem(
                                  index: 6,
                                  child: _drawerTile(
                                    label: 'Companion Profiles',
                                    icon: Icons.manage_accounts_outlined,
                                    accent: tokens.glowColor,
                                    onTap: _openCompanionProfiles,
                                  ),
                                ),
                                _sectionLabel('PREFERENCES'),
                                _DrawerStaggerItem(
                                  index: 7,
                                  child: _buildSettingsAccordion(),
                                ),
                                const SizedBox(height: 8),
                              ],
                            ),
                          ),
                        ),
                        const _DrawerStatusFooter(),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return SizedBox(
      height: 144,
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: Image.asset(
                WaifuProfiles.current.sidebarTop,
                cacheWidth: 280,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.low,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.32),
                    Colors.transparent,
                    materialTheme.scaffoldBackgroundColor.withValues(
                      alpha: 0.82,
                    ),
                    materialTheme.scaffoldBackgroundColor,
                  ],
                  stops: const [0.0, 0.32, 0.76, 1.0],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 10,
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: primary.withValues(alpha: 0.65),
                          width: 1.6,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: primary.withValues(alpha: 0.18),
                            blurRadius: 10,
                            spreadRadius: -2,
                          ),
                        ],
                        image: DecorationImage(
                          image: _imageProviderFor(
                            assetPath: _appIconImageAsset,
                            customPath: _effectiveAppIconCustomPath,
                          ),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          WaifuProfiles.current.aiLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            color: colors.onSurface,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const _DrawerStatusDot(),
                            const SizedBox(width: 6),
                            Text(
                              'ONLINE',
                              style: GoogleFonts.jetBrainsMono(
                                color: Colors.greenAccent.withValues(
                                  alpha: 0.82,
                                ),
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRelationshipSection() {
    return AnimatedBuilder(
      animation: AffectionService.instance,
      builder: (context, _) {
        final srv = AffectionService.instance;
        final progress = srv.levelProgress.clamp(0.0, 1.0).toDouble();
        final maxPoints = _xpCeiling(srv.points);

        return Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(tokens.radiusSmall),
                color: tokens.panelMuted.withValues(alpha: 0.42),
                border: Border.all(
                  color: tokens.outline.withValues(alpha: 0.55),
                ),
              ),
              child: Semantics(
                excludeSemantics: true,
                label:
                    'Affection level ${srv.levelName}, '
                    '${(progress * 100).toInt()} percent, '
                    '${srv.points} of $maxPoints XP',
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 12,
                          color: srv.levelColor,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            srv.levelName.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              color: tokens.textSoft,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                        Text(
                          '${(progress * 100).toInt()}%',
                          style: GoogleFonts.jetBrainsMono(
                            color: srv.levelColor,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: Colors.black.withValues(alpha: 0.62),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          tokens.glowColor.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${srv.points} / $maxPoints XP TO NEXT',
                      style: GoogleFonts.jetBrainsMono(
                        color: tokens.textMuted.withValues(alpha: 0.75),
                        fontSize: 7.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(tokens.radiusSmall),
                color: tokens.panelElevated.withValues(alpha: 0.38),
                border: Border.all(
                  color: tokens.outline.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _compactStat(
                      icon: Icons.favorite_rounded,
                      value: '${srv.affection}',
                      label: 'LOVE',
                      color: tokens.glowColor,
                      semantics: '${srv.affection} love points',
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 26,
                    color: tokens.outline.withValues(alpha: 0.6),
                  ),
                  Expanded(
                    child: _compactStat(
                      icon: Icons.local_fire_department_rounded,
                      value: '${srv.streakDays}',
                      label: 'STREAK',
                      color: Colors.orangeAccent,
                      semantics: '${srv.streakDays} day streak',
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 26,
                    color: tokens.outline.withValues(alpha: 0.6),
                  ),
                  Expanded(
                    child: _compactStat(
                      icon: Icons.emoji_events_outlined,
                      value: '${srv.level}',
                      label: 'LEVEL',
                      color: Colors.amberAccent,
                      semantics: 'Level ${srv.level}',
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  int _xpCeiling(int points) {
    if (points >= 2500) return 9999;
    if (points >= 1500) return 2500;
    if (points >= 900) return 1500;
    if (points >= 500) return 900;
    if (points >= 200) return 500;
    if (points >= 50) return 200;
    return 50;
  }

  Widget _compactStat({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required String semantics,
  }) {
    return Semantics(
      excludeSemantics: true,
      label: semantics,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 4),
              Text(
                value,
                style: GoogleFonts.outfit(
                  color: colors.onSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.jetBrainsMono(
              color: tokens.textMuted,
              fontSize: 7.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrandStrip() {
    final liteModeEnabled = context.watch<SettingsProvider>().liteModeEnabled;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Row(
        children: [
          Icon(Icons.bolt_rounded, size: 12, color: primary),
          const SizedBox(width: 6),
          Text(
            'O2-WAIFU',
            style: GoogleFonts.outfit(
              color: tokens.textSoft,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            sl<AppConfig>().appVersion,
            style: GoogleFonts.jetBrainsMono(
              color: tokens.textMuted,
              fontSize: 8,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          Semantics(
            button: true,
            excludeSemantics: true,
            label: liteModeEnabled
                ? 'Performance mode is on, tap to turn off'
                : 'Performance mode is off, tap to turn on',
            child: GestureDetector(
              onTap: () => _toggleLiteMode(liteModeEnabled),
              child: AnimatedContainer(
                duration: tokens.animFast,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: liteModeEnabled
                      ? Colors.amber.withValues(alpha: 0.12)
                      : tokens.panelElevated.withValues(alpha: 0.6),
                  border: Border.all(
                    color: liteModeEnabled
                        ? Colors.amber.withValues(alpha: 0.28)
                        : tokens.outline.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      liteModeEnabled
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      size: 11,
                      color: liteModeEnabled ? Colors.amber : tokens.textMuted,
                    ),
                    if (liteModeEnabled) ...[
                      const SizedBox(width: 4),
                      Text(
                        'LITE',
                        style: GoogleFonts.jetBrainsMono(
                          color: Colors.amber,
                          fontSize: 7.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 16, 4),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 1,
            color: primary.withValues(alpha: 0.5),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.jetBrainsMono(
              color: tokens.textMuted.withValues(alpha: 0.85),
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _drawerTile({
    required String label,
    required IconData icon,
    required Color accent,
    required VoidCallback onTap,
    String? subtitle,
    bool selected = false,
    double indent = 0,
    Widget? trailing,
  }) {
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: subtitle == null ? label : '$label, $subtitle',
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          HapticGate.run(HapticFeedback.lightImpact);
          onTap();
        },
        child: AnimatedContainer(
          duration: tokens.animFast,
          margin: EdgeInsets.fromLTRB(12 + indent, 2, 12, 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(tokens.radiusTile),
            color: selected
                ? primary.withValues(alpha: 0.1)
                : tokens.panel.withValues(alpha: 0.34),
            border: Border.all(
              color: selected
                  ? primary.withValues(alpha: 0.24)
                  : tokens.outline.withValues(alpha: 0.18),
            ),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(tokens.radiusTile),
            child: InkWell(
              borderRadius: BorderRadius.circular(tokens.radiusTile),
              splashColor: accent.withValues(alpha: 0.12),
              highlightColor: accent.withValues(alpha: 0.06),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        color: accent.withValues(alpha: selected ? 0.2 : 0.12),
                      ),
                      child: Icon(icon, size: 15, color: accent),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              color: selected
                                  ? colors.onSurface
                                  : tokens.textSoft,
                              fontSize: 12.5,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                color: tokens.textMuted,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                    ),
                    ?trailing,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsAccordion() {
    final chevron = AnimatedRotation(
      turns: _settingsExpanded ? 0.5 : 0,
      duration: tokens.animNormal,
      curve: Curves.easeOutCubic,
      child: Icon(
        Icons.keyboard_arrow_down_rounded,
        size: 16,
        color: tokens.textMuted,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _drawerTile(
          label: 'Settings',
          icon: Icons.settings_outlined,
          accent: tokens.tertiary,
          trailing: chevron,
          onTap: () => setState(() => _settingsExpanded = !_settingsExpanded),
        ),
        ClipRect(
          child: AnimatedSize(
            duration: tokens.animNormal,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _settingsExpanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 2),
                      _drawerTile(
                        label: 'App Settings',
                        icon: Icons.tune_rounded,
                        accent: tokens.textSoft,
                        indent: 14,
                        onTap: () => _navigateTo(3),
                      ),
                      _drawerTile(
                        label: 'Geofence Settings',
                        icon: Icons.map_outlined,
                        accent: Colors.cyanAccent,
                        indent: 14,
                        onTap: () => _pushNamed('/geofencing-settings'),
                      ),
                      _drawerTile(
                        label: 'App Icons',
                        icon: Icons.app_shortcut_outlined,
                        accent: Colors.deepPurpleAccent,
                        indent: 14,
                        onTap: () => _pushNamed('/app-icon-picker'),
                      ),
                      _drawerTile(
                        label: 'About App',
                        icon: Icons.info_outline_rounded,
                        accent: Colors.grey,
                        indent: 14,
                        onTap: () => _navigateTo(7),
                      ),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ),
      ],
    );
  }
}

class _DrawerStaggerItem extends StatefulWidget {
  final int index;
  final Widget child;

  const _DrawerStaggerItem({required this.index, required this.child});

  @override
  State<_DrawerStaggerItem> createState() => _DrawerStaggerItemState();
}

class _DrawerStaggerItemState extends State<_DrawerStaggerItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 620),
      vsync: this,
    );
    final delay = math.min(0.42, widget.index * 0.055);
    _controller.value = delay;
    _slideAnimation = Tween<double>(begin: 0.08, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(delay, delay + 0.3, curve: Curves.easeOutCubic),
      ),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(delay, delay + 0.36, curve: Curves.easeOut),
      ),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeAnimation.value,
          child: Transform.translate(
            offset: Offset(0, _slideAnimation.value * 14),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _DrawerStatusDot extends StatelessWidget {
  const _DrawerStatusDot();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.45, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.greenAccent.withValues(alpha: value),
            boxShadow: [
              BoxShadow(
                color: Colors.greenAccent.withValues(alpha: 0.16 * value),
                blurRadius: 5,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DrawerStatusFooter extends StatelessWidget {
  const _DrawerStatusFooter();

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: tokens.outline.withValues(alpha: 0.35)),
        ),
      ),
      child: Row(
        children: [
          const _DrawerStatusDot(),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'CORE ONLINE',
                  style: GoogleFonts.jetBrainsMono(
                    color: Colors.greenAccent.withValues(alpha: 0.78),
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'ZERO TWO 002',
                  style: GoogleFonts.jetBrainsMono(
                    color: tokens.textMuted.withValues(alpha: 0.7),
                    fontSize: 7.5,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
          Text(
            'MY DARLING',
            style: GoogleFonts.outfit(
              color: tokens.glowColor.withValues(alpha: 0.78),
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}
