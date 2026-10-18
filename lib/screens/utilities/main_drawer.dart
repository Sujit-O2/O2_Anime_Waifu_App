import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/di/service_locator.dart';
import 'dart:io';
import 'dart:math' as math;

import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/screens/utilities/companion_selection_page.dart';
import 'package:anime_waifu/screens/utilities/companion_profiles_page.dart';

import 'package:anime_waifu/services/waifu_profile_applier.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Main drawer extracted from `part of main.dart` (#306).
///
/// Standalone widget — receives navigation state via constructor params and
/// reads shared state via Provider instead of `_ChatHomePageState` privates.
class MainDrawer extends StatefulWidget {
  final int navIndex;
  final ValueChanged<int> onNavChanged;
  final bool drawerOpen;
  final VoidCallback? onTriggerRebuild;

  const MainDrawer({
    super.key,
    required this.navIndex,
    required this.onNavChanged,
    this.drawerOpen = false,
    this.onTriggerRebuild,
  });

  @override
  State<MainDrawer> createState() => _MainDrawerState();
}

class _MainDrawerState extends State<MainDrawer> {
  SettingsProvider get _sp => context.read<SettingsProvider>();
  List<Map<String, dynamic>> get _customFavorites =>
      context.read<SettingsProvider>().customFavorites;

  ThemeData get materialTheme => Theme.of(context);
  ColorScheme get colors => materialTheme.colorScheme;
  AppDesignTokens get tokens => context.appTokens;
  Color get primary => colors.primary;

  String get _appIconImageAsset =>
      context.read<SettingsProvider>().appIconImageAsset;
  String? get _effectiveAppIconCustomPath =>
      context.read<SettingsProvider>().effectiveAppIconCustomPath;

  bool get _liteModeEnabled => _sp.liteModeEnabled;

  Future<void> _setPersona(String persona) async {
    try {
      await WaifuProfileApplier.apply(context, persona);
    } catch (_) {
      await PrefsCache.instance.setString('selected_persona_v1', persona);
      if (!mounted) return;
      context.read<SettingsProvider>();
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

  void updateState(void Function() fn) {
    if (mounted) setState(fn);
  }

  void _triggerRebuild() {
    if (mounted) setState(() {});
    widget.onTriggerRebuild?.call();
  }

  @override
  Widget build(BuildContext context) {
    return _buildDrawer();
  }

  Widget navItem(String label, IconData icon, int navIdx, {int? badgeCount}) {
    final selected = widget.navIndex == navIdx;

    return Semantics(
      // A11Y: the whole row is one tappable label; the unread badge becomes a
      // value instead of a stray child node.
      button: true,
      selected: selected,
      label: label,
      value: badgeCount != null && badgeCount > 0 ? '$badgeCount new' : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          HapticGate.run(HapticFeedback.lightImpact);
          HapticGate.run(HapticFeedback.lightImpact);
          widget.onNavChanged(navIdx);
          Navigator.pop(context);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: selected
                  ? LinearGradient(
                      colors: [
                        primary.withValues(alpha: 0.2),
                        primary.withValues(alpha: 0.08),
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    )
                  : null,
              border: selected
                  ? Border.all(color: primary.withValues(alpha: 0.3), width: 1)
                  : null,
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: primary.withValues(alpha: 0.15),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                splashColor: primary.withValues(alpha: 0.1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: selected
                              ? LinearGradient(
                                  colors: [
                                    primary.withValues(alpha: 0.25),
                                    primary.withValues(alpha: 0.1),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : LinearGradient(
                                  colors: [tokens.panelElevated, tokens.panel],
                                ),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: primary.withValues(alpha: 0.2),
                                    blurRadius: 12,
                                  ),
                                ]
                              : null,
                        ),
                        child: Icon(
                          icon,
                          color: selected ? primary : tokens.textMuted,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          label,
                          style: GoogleFonts.outfit(
                            color: selected
                                ? colors.onSurface
                                : tokens.textSoft,
                            fontSize: 14.5,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      if (badgeCount != null && badgeCount > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: LinearGradient(
                              colors: [
                                primary.withValues(alpha: 0.3),
                                primary.withValues(alpha: 0.15),
                              ],
                            ),
                          ),
                          child: Text(
                            '$badgeCount' /* TODO(i18n): extract string */,
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              color: colors.onSurface,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget drawerTile(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap, {
    String? badge,
  }) {
    return Semantics(
      // A11Y: row announces as one tappable sentence; the badge chip becomes
      // the node value instead of an extra text node.
      button: true,
      label: label,
      value: badge,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          HapticGate.run(HapticFeedback.lightImpact);
          Navigator.pop(context);
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              splashColor: color.withValues(alpha: 0.2),
              highlightColor: color.withValues(alpha: 0.1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    colors: [
                      tokens.panelElevated.withValues(alpha: 0.8),
                      tokens.panel.withValues(alpha: 0.6),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Premium glowing icon with pulse
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        gradient: LinearGradient(
                          colors: [
                            color.withValues(alpha: 0.4),
                            color.withValues(alpha: 0.15),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: color.withValues(alpha: 0.25),
                            blurRadius: 12,
                            spreadRadius: -1,
                          ),
                        ],
                      ),
                      child: Icon(icon, color: color, size: 16),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        label,
                        style: GoogleFonts.outfit(
                          color: colors.onSurface.withValues(alpha: 0.95),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    if (badge != null)
                      Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: LinearGradient(
                            colors: [
                              color.withValues(alpha: 0.2),
                              color.withValues(alpha: 0.1),
                            ],
                          ),
                        ),
                        child: Text(
                          badge,
                          style: GoogleFonts.jetBrainsMono(
                            color: color,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: color.withValues(alpha: 0.5),
                      size: 14,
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

  Widget hubAccordion(
    String title,
    IconData icon,
    Color color,
    List<Widget> children, {
    String? badge,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: [
            tokens.panel.withValues(alpha: 0.9),
            tokens.panelElevated.withValues(alpha: 0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: -2,
          ),
        ],
      ),
      child: Theme(
        data: materialTheme.copyWith(
          dividerColor: Colors.transparent,
          splashColor: color.withValues(alpha: 0.15),
          highlightColor: color.withValues(alpha: 0.08),
        ),
        child: ExpansionTile(
          collapsedIconColor: tokens.textMuted,
          iconColor: color,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          tilePadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          leading: Padding(
            padding: const EdgeInsets.all(4),
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: color.withValues(alpha: 0.1),
              ),
              child: Icon(icon, color: color, size: 14),
            ),
          ),
          title: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.outfit(
                      color: colors.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: LinearGradient(
                        colors: [
                          color.withValues(alpha: 0.3),
                          color.withValues(alpha: 0.1),
                        ],
                      ),
                      border: Border.all(
                        color: color.withValues(alpha: 0.4),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      badge,
                      style: GoogleFonts.outfit(
                        fontSize: 9,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          children: children
              .map(
                (child) => Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: DefaultTextStyle(
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: tokens.textSoft,
                    ),
                    child: child,
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  // ═══ STAT ITEM ═══
  Widget _statItem(IconData icon, String value, String label, Color color) {
    return Semantics(
      // A11Y: the readout announces as one honest sentence per stat.
      excludeSemantics: true,
      label: switch (label) {
        'Love' => '$value love points',
        'Streak' => '$value day streak',
        _ => 'Level $value',
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ExcludeSemantics(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: color.withValues(alpha: 0.15),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.outfit(
              color: colors.onSurface,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 10),
          ),
        ],
      ),
    );
  }

  // ═══ HELPER METHODS FOR CUSTOM FAVORITES ═══
  IconData _getIconFromString(String iconName) {
    final iconMap = {
      'call_rounded': Icons.call_rounded,
      'cloud_queue_rounded': Icons.cloud_queue_rounded,
      'menu_book_rounded': Icons.menu_book_rounded,
      'music_note_rounded': Icons.music_note_rounded,
      'favorite_rounded': Icons.favorite_rounded,
      'quiz_rounded': Icons.quiz_rounded,
      'travel_explore_rounded': Icons.travel_explore_rounded,
      'movie_rounded': Icons.movie_rounded,
      'sports_esports_rounded': Icons.sports_esports_rounded,
      'self_improvement_rounded': Icons.self_improvement_rounded,
      'psychology_rounded': Icons.psychology_rounded,
      'local_hospital_rounded': Icons.local_hospital_rounded,
      'spa_rounded': Icons.spa_rounded,
      'games_rounded': Icons.games_rounded,
      'chat_rounded': Icons.chat_rounded,
      'settings_rounded': Icons.settings_rounded,
      'person_rounded': Icons.person_rounded,
      'format_quote_rounded': Icons.format_quote_rounded,
      'book_rounded': Icons.book_rounded,
      'palette_rounded': Icons.palette_rounded,
      'auto_awesome_rounded': Icons.auto_awesome_rounded,
      'emoji_events_rounded': Icons.emoji_events_rounded,
      'account_balance_wallet_rounded': Icons.account_balance_wallet_rounded,
    };
    return iconMap[iconName] ?? Icons.star_rounded;
  }

  void _handleFavoriteAction(String action) {
    switch (action) {
      case 'cloud_videos':
        widget.onNavChanged(12);
        break;
      case 'themes':
        widget.onNavChanged(4);
        break;
      case 'explore':
        widget.onNavChanged(2);
        break;
      case 'manga':
        Navigator.pushNamed(context, '/manga-section');
        break;
      case 'music':
        Navigator.pushNamed(context, '/music-player');
        break;
      case 'favorites':
        Navigator.pushNamed(context, '/watchlist');
        break;
      case 'anime_quiz':
        Navigator.pushNamed(context, '/anime-quiz');
        break;
      case 'web_streamers':
        Navigator.pushNamed(context, '/web-streamers-hub');
        break;
      case 'games':
        Navigator.pushNamed(context, '/mini-games');
        break;
      case 'meditation':
        Navigator.pushNamed(context, '/meditation-guide');
        break;
      case 'story':
        Navigator.pushNamed(context, '/story-mode');
        break;
      case 'quotes':
        Navigator.pushNamed(context, '/quote-of-day');
        break;
      case 'diary':
        Navigator.pushNamed(context, '/zero-two-diary');
        break;
      case 'affirmation':
        Navigator.pushNamed(context, '/daily-affirmations');
        break;
      case 'horoscope':
        Navigator.pushNamed(context, '/daily-horoscope');
        break;
      case 'trivia':
        Navigator.pushNamed(context, '/daily-trivia');
        break;
      case 'challenge':
        Navigator.pushNamed(context, '/daily-challenge');
        break;
      case 'budget':
        Navigator.pushNamed(context, '/budget-coach');
        break;
      default:
        Navigator.pushNamed(context, action);
    }
  }

  // ═══ CUSTOM FAVORITES ═══
  List<Widget> _buildCustomFavoritesTiles() {
    final tiles = <Widget>[];
    for (var i = 0; i < _customFavorites.length; i++) {
      final fav = _customFavorites[i];
      final name = (fav['name'] as String?) ?? 'Unknown';
      final iconName = (fav['icon'] as String?) ?? 'star_rounded';
      final colorRaw = fav['color'];
      final colorVal = colorRaw is int
          ? colorRaw
          : int.tryParse(colorRaw?.toString() ?? '') ?? 0xFFFF9800;
      final color = Color(colorVal);
      final badge = fav['badge'] as String?;
      final action = (fav['action'] as String?) ?? '';

      if (action.isEmpty) continue;

      tiles.add(
        _favoriteTile(
          name: name,
          iconName: iconName,
          color: color,
          index: i,
          onTap: () => _handleFavoriteAction(action),
          badge: badge,
        ),
      );
    }
    if (tiles.isEmpty) {
      tiles.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Text(
            'No shortcuts added yet.\nTap below to customize!' /* TODO(i18n): extract string */,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              color: colors.onSurface.withValues(alpha: 0.5),
              fontSize: 13,
            ),
          ),
        ),
      );
    }
    return tiles;
  }

  Widget _favoriteTile({
    required String name,
    required String iconName,
    required Color color,
    required int index,
    required VoidCallback onTap,
    String? badge,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Semantics(
          // A11Y: row = one tappable sentence; the trailing remove control is
          // surfaced separately below.
          button: true,
          excludeSemantics: true,
          label: 'Open $name shortcut',
          child: Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: color.withValues(alpha: 0.08),
              border: Border.all(color: color.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Icon(_getIconFromString(iconName), color: color, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    name,
                    style: GoogleFonts.outfit(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
                if (badge != null && badge.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badge,
                      style: GoogleFonts.outfit(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                // A11Y: icon-only affordance — labelled as its action.
                Semantics(
                  button: true,
                  excludeSemantics: true,
                  label: 'Remove $name shortcut',
                  child: GestureDetector(
                    onTap: () async {
                      final currentFavs = List<Map<String, dynamic>>.from(
                        _customFavorites,
                      );
                      if (index >= 0 && index < currentFavs.length) {
                        currentFavs.removeAt(index);
                        await _sp.setCustomFavorites(currentFavs);
                        _triggerRebuild();
                      }
                    },
                    child: Icon(
                      Icons.close_rounded,
                      color: Colors.redAccent.withValues(alpha: 0.6),
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _availableFeatureChip(
    String name,
    IconData icon,
    Color color,
    String action, {
    bool isAdded = false,
    required void Function() onChanged,
  }) {
    return Semantics(
      // A11Y: the chip announces as its action, not as an emoji tile.
      button: true,
      excludeSemantics: true,
      selected: isAdded ? true : null,
      label: isAdded
          ? '$name, shortcut added. Tap to remove'
          : 'Add $name shortcut',
      child: GestureDetector(
        onTap: () {
          HapticGate.run(HapticFeedback.lightImpact);
          final currentFavs = List<Map<String, dynamic>>.from(_customFavorites);
          if (isAdded) {
            currentFavs.removeWhere((f) => f['action'] == action);
          } else {
            currentFavs.add({
              'name': name,
              'icon': icon.toString().split('.').last,
              'color': color.value.toString(),
              'action': action,
            });
          }
          _sp.setCustomFavorites(currentFavs);
          onChanged();
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: isAdded
                ? LinearGradient(
                    colors: [
                      color.withValues(alpha: 0.2),
                      color.withValues(alpha: 0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            border: Border.all(
              color: color.withValues(alpha: isAdded ? 0.5 : 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isAdded ? color : color.withValues(alpha: 0.6),
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                name,
                style: GoogleFonts.outfit(
                  color: isAdded ? colors.onSurface : tokens.textMuted,
                  fontSize: 10,
                  fontWeight: isAdded ? FontWeight.w600 : FontWeight.w400,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (isAdded) ...[
                const SizedBox(height: 2),
                Icon(Icons.check_circle, color: color, size: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showFavoritesCustomizationDialog(BuildContext context) {
    final availableFeatures = [
      {
        'name': 'Videos',
        'icon': 'cloud_queue_rounded',
        'color': '0xFF2196F3',
        'action': 'cloud_videos',
      },
      {
        'name': 'Manga',
        'icon': 'menu_book_rounded',
        'color': '0xFF9C27B0',
        'action': 'manga',
      },
      {
        'name': 'Music',
        'icon': 'music_note_rounded',
        'color': '0xFFE91E63',
        'action': 'music',
      },
      {
        'name': 'Watchlist',
        'icon': 'favorite_rounded',
        'color': '0xFFFF5722',
        'action': 'favorites',
      },
      {
        'name': 'Budget',
        'icon': 'account_balance_wallet_rounded',
        'color': '0xFF00E676',
        'action': 'budget',
      },
      {
        'name': 'Quiz',
        'icon': 'quiz_rounded',
        'color': '0xFF00BCD4',
        'action': 'anime_quiz',
      },
      {
        'name': 'Explore',
        'icon': 'travel_explore_rounded',
        'color': '0xFF8BC34A',
        'action': 'explore',
      },

      {
        'name': 'Games',
        'icon': 'sports_esports_rounded',
        'color': '0xFF673AB7',
        'action': 'games',
      },
      {
        'name': 'Meditation',
        'icon': 'self_improvement_rounded',
        'color': '0xFF009688',
        'action': 'meditation',
      },
      {
        'name': 'Story',
        'icon': 'psychology_rounded',
        'color': '0xFFCDDC39',
        'action': 'story',
      },
      {
        'name': 'Quotes',
        'icon': 'format_quote_rounded',
        'color': '0xFFFFEB3B',
        'action': 'quotes',
      },
      {
        'name': 'Diary',
        'icon': 'book_rounded',
        'color': '0xFFF44336',
        'action': 'diary',
      },
      {
        'name': 'Themes',
        'icon': 'palette_rounded',
        'color': '0xFFE91E63',
        'action': 'themes',
      },
      {
        'name': 'Affirmation',
        'icon': 'self_improvement_rounded',
        'color': '0xFF4CAF50',
        'action': 'affirmation',
      },
      {
        'name': 'Horoscope',
        'icon': 'auto_awesome_rounded',
        'color': '0xFF9C27B0',
        'action': 'horoscope',
      },
      {
        'name': 'Trivia',
        'icon': 'quiz_rounded',
        'color': '0xFF2196F3',
        'action': 'trivia',
      },
      {
        'name': 'Challenge',
        'icon': 'emoji_events_rounded',
        'color': '0xFFFF5722',
        'action': 'challenge',
      },
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: BoxDecoration(
            color: tokens.panel,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.textMuted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Text(
                      'Customize Favorites' /* TODO(i18n): extract string */,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(Icons.close, color: tokens.textMuted),
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 1.1,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: availableFeatures.length,
                  itemBuilder: (ctx, i) {
                    final feat = availableFeatures[i];
                    final name = feat['name'] as String;
                    final iconName = feat['icon'] as String;
                    final colorVal =
                        int.tryParse(feat['color'] as String) ?? 0xFFFF9800;
                    final color = Color(colorVal);
                    final action = feat['action'] as String;
                    final isAdded = _customFavorites.any(
                      (f) => f['action'] == action,
                    );

                    return _availableFeatureChip(
                      name,
                      _getIconFromString(iconName),
                      color,
                      action,
                      isAdded: isAdded,
                      onChanged: () {
                        setModalState(() {});
                        _triggerRebuild();
                      },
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

  Widget _customizeFavoritesBtn() {
    return Semantics(
      // A11Y: the row announces as one tappable button; the visible label
      // below is duplicated here so the whole row reads as one node.
      button: true,
      excludeSemantics: true,
      label: 'Customize favorites',
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => _showFavoritesCustomizationDialog(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: primary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.add_circle_outline, color: primary, size: 18),
                    const SizedBox(width: 10),
                    Text(
                      'Customize Favorites' /* TODO(i18n): extract string */,
                      style: GoogleFonts.outfit(
                        color: primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.edit_rounded,
                      color: primary.withValues(alpha: 0.6),
                      size: 16,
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

  Widget seeAllFeaturesButton() {
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: 'See all features, explore everything the app offers',
      child: GestureDetector(
        onTap: () {
          HapticGate.run(HapticFeedback.lightImpact);
          Navigator.pop(context);
          widget.onNavChanged(2);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [
                  primary.withValues(alpha: 0.18),
                  colors.tertiary.withValues(alpha: 0.14),
                ],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.explore_rounded, color: primary, size: 18),
                const SizedBox(width: 8),
                Text(
                  'See All Features' /* TODO(i18n): extract string */,
                  style: GoogleFonts.outfit(
                    color: colors.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: tokens.textMuted,
                  size: 14,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer() {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final drawerWidth = (screenWidth * 0.82).clamp(0.0, 320.0);
    return Drawer(
      width: drawerWidth,
      backgroundColor: materialTheme.scaffoldBackgroundColor,
      child: TickerMode(
        enabled: widget.drawerOpen,
        child: Stack(
          children: [
            // Simple gradient background (no GIF for performance)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      materialTheme.scaffoldBackgroundColor.withValues(
                        alpha: 0.92,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // ── ULTRA-PREMIUM FULL-BLEED "SEXY" HEADER ───────────────────────
            /*
           We remove SafeArea from wrapping the entire drawer so the banner
           can dynamically extend all the way under the status bar, creating
           a stunning, edge-to-edge "sexy" immersive gaming aesthetic.
        */
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 180, // Restored, slightly more compact
                  child: RepaintBoundary(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Static cover image to keep drawer motion smooth
                        ExcludeSemantics(
                          child: Image.asset(
                            WaifuProfiles.current.sidebarTop,
                            cacheWidth: 300,
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.low,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),

                        // Deep Vignette + Fade to Black (seamless merge)
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(
                                  alpha: 0.2,
                                ), // Top edge shading
                                Colors.transparent,
                                const Color(0xFF0F1014).withValues(alpha: 0.6),
                                const Color(
                                  0xFF0F1014,
                                ), // Exactly matches drawer BG
                              ],
                              stops: const [0.0, 0.4, 0.8, 1.0],
                            ),
                          ),
                        ),

                        // Top-right dynamic ambient quote
                        // Avatar & Stats directly overlaid on the fade
                        Positioned(
                          left: 20,
                          right: 20,
                          bottom: 0,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  // Scaled down Avatar
                                  // Decorative: the persona name is announced
                                  // next to it, so skip the picture itself.
                                  ExcludeSemantics(
                                    child: Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: primary.withValues(alpha: 0.8),
                                          width: 2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: primary.withValues(
                                              alpha: 0.6,
                                            ),
                                            blurRadius: 16,
                                            spreadRadius: -2,
                                          ),
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.8,
                                            ),
                                            blurRadius: 8,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                        image: DecorationImage(
                                          image: _imageProviderFor(
                                            assetPath: _appIconImageAsset,
                                            customPath:
                                                _effectiveAppIconCustomPath,
                                          ),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          ShaderMask(
                                            shaderCallback: (bounds) =>
                                                LinearGradient(
                                                  colors: [
                                                    Colors.white,
                                                    tokens.glowColor.withValues(
                                                      alpha: 0.7,
                                                    ),
                                                  ],
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                ).createShader(bounds),
                                            child: Text(
                                              WaifuProfiles.current.aiLabel,
                                              style: GoogleFonts.outfit(
                                                color: Colors.white,
                                                fontSize: 22,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 3,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Row(
                                            children: [
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: const BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: Colors.greenAccent,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                'SYSTEM ONLINE' /* TODO(i18n): extract string */,
                                                style:
                                                    GoogleFonts.jetBrainsMono(
                                                      color: Colors.white
                                                          .withValues(
                                                            alpha: 0.7,
                                                          ),
                                                      fontSize: 9,
                                                      letterSpacing: 1.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── SCROLLING NAV LIST ─────────────────────────────────────────────
                // ── PINNED XP BAR (Does NOT scroll) ───────────────────────
                AnimatedBuilder(
                  animation: AffectionService.instance,
                  builder: (context, child) {
                    final srv = AffectionService.instance;
                    final Color color = srv.levelColor;
                    const barColor = Color(0xFFFF2D55);

                    int maxPts = 50;
                    if (srv.points >= 2500) {
                      maxPts = 9999;
                    } else if (srv.points >= 1500) {
                      maxPts = 2500;
                    } else if (srv.points >= 900) {
                      maxPts = 1500;
                    } else if (srv.points >= 500) {
                      maxPts = 900;
                    } else if (srv.points >= 200) {
                      maxPts = 500;
                    } else if (srv.points >= 50) {
                      maxPts = 200;
                    }

                    return Semantics(
                      // A11Y: the XP readout is summarised for screen readers:
                      // level name, percent progress and points to next level.
                      excludeSemantics: true,
                      label:
                          'Affection level ${srv.levelName}, '
                          '${(srv.levelProgress * 100).toInt()} percent, '
                          '${srv.points} of $maxPts XP to next level',
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(
                            colors: [
                              color.withValues(alpha: 0.12),
                              Colors.white.withValues(alpha: 0.03),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: Border.all(
                            color: color.withValues(alpha: 0.2),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: color.withValues(alpha: 0.15),
                              blurRadius: 24,
                              spreadRadius: -2,
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.auto_awesome_rounded,
                                      color: color,
                                      size: 12,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      srv.levelName.toUpperCase(),
                                      style: GoogleFonts.outfit(
                                        color: Colors.white.withValues(
                                          alpha: 0.95,
                                        ),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.8,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: color.withValues(alpha: 0.2),
                                      width: 0.5,
                                    ),
                                  ),
                                  child: Text(
                                    '${(srv.levelProgress * 100).toInt()}%' /* TODO(i18n): extract string */,
                                    style: GoogleFonts.jetBrainsMono(
                                      color: color,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  height: 6,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    color: Colors.black.withValues(alpha: 0.6),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.white.withValues(
                                          alpha: 0.02,
                                        ),
                                        offset: const Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                ),
                                FractionallySizedBox(
                                  widthFactor: srv.levelProgress,
                                  child: Container(
                                    height: 6,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      gradient: LinearGradient(
                                        colors: [
                                          barColor.withValues(alpha: 0.6),
                                          barColor,
                                        ],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: barColor.withValues(
                                            alpha: 0.5,
                                          ),
                                          blurRadius: 12,
                                          spreadRadius: 1,
                                        ),
                                        BoxShadow(
                                          color: barColor.withValues(
                                            alpha: 0.3,
                                          ),
                                          blurRadius: 2,
                                          spreadRadius: -1,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${srv.points} / $maxPts XP TO NEXT LEVEL' /* TODO(i18n): extract string */,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.jetBrainsMono(
                                color: Colors.white.withValues(alpha: 0.24),
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 8),

                        // ═══ COOL HEADER ═══
                        Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: LinearGradient(
                              colors: [
                                primary.withValues(alpha: 0.2),
                                primary.withValues(alpha: 0.05),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            border: Border.all(
                              color: primary.withValues(alpha: 0.2),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: primary.withValues(alpha: 0.15),
                                blurRadius: 20,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  gradient: LinearGradient(
                                    colors: [
                                      primary.withValues(alpha: 0.4),
                                      primary.withValues(alpha: 0.15),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: primary.withValues(alpha: 0.3),
                                      blurRadius: 12,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.favorite_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'O2-WAIFU' /* TODO(i18n): extract string */,
                                      style: GoogleFonts.outfit(
                                        color: colors.onSurface,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 2,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Neural Companion' /* TODO(i18n): extract string */,
                                      style: GoogleFonts.outfit(
                                        color: tokens.textMuted,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      color: primary.withValues(alpha: 0.2),
                                    ),
                                    child: Text(
                                      sl<AppConfig>().appVersion,
                                      style: GoogleFonts.jetBrainsMono(
                                        color: primary,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // A11Y: icon-only toggle states its role and
                                  // current state for assistive technology.
                                  Semantics(
                                    button: true,
                                    excludeSemantics: true,
                                    label: _liteModeEnabled
                                        ? 'Performance mode is on, tap to turn off'
                                        : 'Performance mode is off, tap to turn on',
                                    child: GestureDetector(
                                      onTap: () {
                                        HapticGate.run(
                                          HapticFeedback.lightImpact,
                                        );
                                        _sp.liteModeEnabled = !_liteModeEnabled;
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              _sp.liteModeEnabled
                                                  ? 'Performance Mode: ON'
                                                  : 'Performance Mode: OFF',
                                            ),
                                            duration: const Duration(
                                              seconds: 1,
                                            ),
                                          ),
                                        );
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 300,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          color: _liteModeEnabled
                                              ? Colors.amber.withValues(
                                                  alpha: 0.15,
                                                )
                                              : tokens.panelElevated,
                                          border: Border.all(
                                            color: _liteModeEnabled
                                                ? Colors.amber.withValues(
                                                    alpha: 0.3,
                                                  )
                                                : Colors.transparent,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _liteModeEnabled
                                                  ? Icons.flash_on_rounded
                                                  : Icons.flash_off_rounded,
                                              color: _liteModeEnabled
                                                  ? Colors.amber
                                                  : tokens.textMuted,
                                              size: 14,
                                            ),
                                            if (_liteModeEnabled) ...[
                                              const SizedBox(width: 4),
                                              Text(
                                                'LITE' /* TODO(i18n): extract string */,
                                                style:
                                                    GoogleFonts.jetBrainsMono(
                                                      color: Colors.amber,
                                                      fontSize: 9,
                                                      fontWeight:
                                                          FontWeight.bold,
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
                            ],
                          ),
                        ),

                        const SizedBox(height: 8),

                        // ═══ USER STATS ═══
                        Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: LinearGradient(
                              colors: [
                                tokens.panelElevated.withValues(alpha: 0.8),
                                tokens.panel.withValues(alpha: 0.6),
                              ],
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _statItem(
                                Icons.favorite_rounded,
                                '${AffectionService.instance.affection}',
                                'Love',
                                tokens.glowColor,
                              ),
                              _statItem(
                                Icons.local_fire_department_rounded,
                                '${AffectionService.instance.streakDays}',
                                'Streak',
                                Colors.orangeAccent,
                              ),
                              _statItem(
                                Icons.emoji_events_rounded,
                                '${AffectionService.instance.level}',
                                'Level',
                                Colors.amberAccent,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        _DrawerStaggerItem(
                          index: 0,
                          child: navItem('Chat', Icons.chat_bubble_outline, 0),
                        ),
                        const SizedBox(height: 4),
                        _DrawerStaggerItem(
                          index: 1,
                          child: seeAllFeaturesButton(),
                        ),

                        const SizedBox(height: 12),

                        // ═══ SWITCH COMPANION ═══
                        _DrawerStaggerItem(
                          index: 2,
                          child: drawerTile(
                            'Switch Companion',
                            Icons.theater_comedy_rounded,
                            Colors.cyanAccent,
                            () async {
                              final newId = await Navigator.push<String>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const CompanionSelectionPage(
                                    isStandalone: true,
                                  ),
                                ),
                              );
                              if (newId != null && mounted) {
                                await _setPersona(newId);
                              }
                            },
                            badge: WaifuProfiles.current.name,
                          ),
                        ),

                        const SizedBox(height: 4),
                        _DrawerStaggerItem(
                          index: 3,
                          child: drawerTile(
                            'Companion Profiles',
                            Icons.manage_accounts_rounded,
                            Colors.pinkAccent,
                            () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const CompanionProfilesPage(),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 4),
                        Divider(
                          color: Colors.white.withValues(alpha: 0.06),
                          height: 1,
                          indent: 20,
                          endIndent: 20,
                        ),
                        const SizedBox(height: 12),

                        // ── ⚙️ SETTINGS ─────────────────────────────────────────
                        _DrawerStaggerItem(
                          index: 15,
                          child: hubAccordion(
                            'Settings',
                            Icons.settings_rounded,
                            Colors.blueGrey,
                            [
                              drawerTile(
                                'App Settings',
                                Icons.settings_rounded,
                                Colors.white.withValues(alpha: 0.7),
                                () => widget.onNavChanged(3),
                              ),
                              drawerTile(
                                'Themes',
                                Icons.palette_rounded,
                                tokens.glowColor,
                                () => widget.onNavChanged(4),
                              ),
                              drawerTile(
                                'Geofence Settings',
                                Icons.map_rounded,
                                Colors.tealAccent,
                                () => Navigator.pushNamed(
                                  context,
                                  '/geofencing-settings',
                                ),
                                badge: 'GPS',
                              ),
                              drawerTile(
                                'My Profile',
                                Icons.person_rounded,
                                Colors.blueAccent,
                                () => Navigator.pushNamed(context, '/profile'),
                              ),
                              drawerTile(
                                'Achievements',
                                Icons.emoji_events_rounded,
                                Colors.amberAccent,
                                () => Navigator.pushNamed(
                                  context,
                                  '/achievements',
                                ),
                              ),
                              drawerTile(
                                'App Icons',
                                Icons.app_shortcut_rounded,
                                Colors.deepPurpleAccent,
                                () => Navigator.pushNamed(
                                  context,
                                  '/app-icon-picker',
                                ),
                                badge: 'ART',
                              ),
                              drawerTile(
                                'Dev Config',
                                Icons.terminal_rounded,
                                Colors.greenAccent,
                                () => widget.onNavChanged(5),
                              ),
                              drawerTile(
                                'Debug Panel',
                                Icons.bug_report_rounded,
                                Colors.orangeAccent,
                                () => widget.onNavChanged(6),
                                badge: 'DEV',
                              ),
                              drawerTile(
                                'About App',
                                Icons.info_outline_rounded,
                                Colors.grey,
                                () => widget.onNavChanged(7),
                              ),
                            ],
                            badge: 'Config',
                          ),
                        ),

                        // ── SEE ALL FEATURES BUTTON ─────────────────────────────
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
                // ── STATIC BOTTOM STATUS STRIP (always visible) ──────────
                const _DrawerStatusFooter(),
                const SizedBox(height: 16),
              ],
            ),
            // Stack children end
          ],
        ),
      ),
    );
  }
}

// ── CUSTOM ANIMATION WIDGETS ─────────────────────────────────────────────────

/// Staggered slide+fade entrance for drawer items.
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
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    // Stagger the animation based on widget.index
    final delay = widget.index * 0.08; // 80ms between each item
    _controller.value = math.min(1.0, delay);

    _slideAnimation = Tween<double>(begin: 0.1, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(delay, delay + 0.3, curve: Curves.easeOutCubic),
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(delay, delay + 0.4, curve: Curves.easeOut),
      ),
    );

    // Start the animation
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
            offset: Offset(0, _slideAnimation.value * 20),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Animated bottom footer shown at the bottom of the drawer.
class _DrawerStatusFooter extends StatefulWidget {
  const _DrawerStatusFooter();
  @override
  State<_DrawerStatusFooter> createState() => _DrawerStatusFooterState();
}

class _DrawerStatusFooterState extends State<_DrawerStatusFooter>
    with SingleTickerProviderStateMixin {
  late AnimationController _glow;

  @override
  void initState() {
    super.initState();
    _glow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _glow,
        builder: (_, _) {
          final t = _glow.value;
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: tokens.glowColor.withValues(alpha: 0.2),
              ),
              gradient: LinearGradient(
                colors: [
                  tokens.glowColor.withValues(alpha: 0.06 + 0.03 * t),
                  tokens.tertiary.withValues(alpha: 0.04),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: tokens.glowColor.withValues(alpha: 0.08 + 0.06 * t),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Row(
              children: [
                // Pulsing status dot
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.greenAccent,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.greenAccent.withValues(
                          alpha: 0.3 + 0.5 * t,
                        ),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CORE ONLINE' /* TODO(i18n): extract string */,
                        style: GoogleFonts.jetBrainsMono(
                          color: Colors.greenAccent.withValues(alpha: 0.8),
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      Text(
                        '${WaifuProfiles.current.aiLabel}  002' /* TODO(i18n): extract string */,
                        style: GoogleFonts.jetBrainsMono(
                          color: Colors.white.withValues(alpha: 0.30),
                          fontSize: 8,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '❤️ MY DARLING' /* TODO(i18n): extract string */,
                  style: GoogleFonts.outfit(
                    color: tokens.glowColor.withValues(alpha: 0.6 + 0.3 * t),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class BreathingPulse extends StatefulWidget {
  final Color color;
  final double size;
  const BreathingPulse({super.key, required this.color, this.size = 8.0});

  @override
  State<BreathingPulse> createState() => _BreathingPulseState();
}

class _BreathingPulseState extends State<BreathingPulse>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _anim = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutSine));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.color,
          boxShadow: [BoxShadow(color: widget.color, blurRadius: widget.size)],
        ),
      ),
    );
  }
}

class _XPShimmerOverlay extends StatefulWidget {
  const _XPShimmerOverlay();
  @override
  State<_XPShimmerOverlay> createState() => _XPShimmerOverlayState();
}

class _XPShimmerOverlayState extends State<_XPShimmerOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        return FractionalTranslation(
          translation: Offset(_ctrl.value * 2 - 1, 0),
          child: Container(
            width: 100,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0),
                  Colors.white.withValues(alpha: 0.3),
                  Colors.white.withValues(alpha: 0),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
        );
      },
    );
  }
}
