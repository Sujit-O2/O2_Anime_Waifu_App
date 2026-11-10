import 'dart:math';
import 'package:anime_waifu/utils/app_logger.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/utils/full_bleed_image_resolution.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

enum WaifuBgType { sfw, action, waifuGif }

final _rng = Random();

class WaifuBackground extends StatefulWidget {
  const WaifuBackground({
    super.key,
    required this.child,
    this.type = WaifuBgType.sfw,
    this.opacity = 0.18,
    this.tint = Colors.black,
    this.animated = false,
    this.customAssetPaths,
  });

  final Widget child;
  final WaifuBgType type;
  final double opacity;
  final Color tint;
  final bool animated;
  final List<String>? customAssetPaths;

  @override
  State<WaifuBackground> createState() => _WaifuBackgroundState();
}

class _WaifuBackgroundState extends State<WaifuBackground>
    with SingleTickerProviderStateMixin {
  AnimationController? _pulseCtrl;

  static List<String> _sfwAssets(WaifuProfile p) => [
    p.outfit,
    ...p.backgrounds,
  ];

  static List<String> _actionAssets(WaifuProfile p) => [
    p.outfit,
    ...p.backgrounds,
  ];

  static List<String> _gifAssets(WaifuProfile p) => [p.sidebarBg, p.sidebarTop];

  @override
  void initState() {
    super.initState();
    if (widget.animated) {
      _pulseCtrl = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 16),
      )..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseCtrl?.dispose();
    super.dispose();
  }

  String _pickAsset(BuildContext context) {
    // 1. Check for explicit customAssetPaths from caller
    final customPaths = widget.customAssetPaths;
    if (customPaths != null && customPaths.isNotEmpty) {
      return customPaths[_rng.nextInt(customPaths.length)];
    }

    // 2. Check SettingsProvider for user-configured backgrounds
    try {
      final sp = context.read<SettingsProvider>();
      if (sp.effectiveBackgroundAssets.isNotEmpty) {
        final pool = sp.effectiveBackgroundAssets;
        if (sp.backgroundPickMode == 'single' &&
            sp.backgroundSingleAsset.isNotEmpty) {
          if (pool.contains(sp.backgroundSingleAsset))
            return sp.backgroundSingleAsset;
        }
        return pool[_rng.nextInt(pool.length)];
      }
    } catch (e, st) {
      AppLogger.warn('WaifuBackground', 'Caught: $e', e, st);
    }

    // 3. Active waifu's background pool — selecting Rem shows Rem pics,
    //    selecting Zero Two shows Zero Two pics, etc.
    try {
      final waifu = WaifuProfiles.current;
      final pool = waifu.backgrounds;
      if (pool.isNotEmpty) {
        // Keep gif-type requests on gif assets so layouts don't break.
        if (widget.type == WaifuBgType.waifuGif) {
          return waifu.sidebarBg;
        }
        return pool[_rng.nextInt(pool.length)];
      }
    } catch (e, st) {
      AppLogger.warn('WaifuBackground', 'Caught: $e', e, st);
    }

    // 4. Fall back to zero_two defaults
    const p = WaifuProfiles.zeroTwo;
    final pool = switch (widget.type) {
      WaifuBgType.action => _actionAssets(p),
      WaifuBgType.waifuGif => _gifAssets(p),
      WaifuBgType.sfw => _sfwAssets(p),
    };
    return pool[_rng.nextInt(pool.length)];
  }

  @override
  Widget build(BuildContext context) {
    final assetPath = _pickAsset(context);
    final pulseCtrl = _pulseCtrl;
    if (!widget.animated || pulseCtrl == null) {
      return _buildScene(context, 0.5, assetPath);
    }
    return AnimatedBuilder(
      animation: pulseCtrl,
      builder: (context, _) =>
          _buildScene(context, pulseCtrl.value, assetPath),
    );
  }

  Widget _buildScene(BuildContext context, double wave, String assetPath) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final isDark = theme.brightness == Brightness.dark;
    // Decode wallpapers near the display's physical resolution. The previous
    // 300px decode blurred every full-screen character image regardless of
    // how sharp the bundled source was.
    final decodeWidth = fullBleedImageCacheWidth(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(decoration: BoxDecoration(gradient: tokens.heroGradient)),
        Positioned(
          top: -80 + wave * 28,
          right: -50 + wave * 18,
          child: _Orb(
            size: 260,
            colors: [
              theme.colorScheme.primary.withValues(alpha: isDark ? 0.18 : 0.08),
              Colors.transparent,
            ],
          ),
        ),
        Positioned(
          left: -70 + (1 - wave) * 18,
          bottom: -60 + (1 - wave) * 22,
          child: _Orb(
            size: 240,
            colors: [
              theme.colorScheme.tertiary.withValues(
                alpha: isDark ? 0.16 : 0.08,
              ),
              Colors.transparent,
            ],
          ),
        ),
        Positioned(
          top: 80 - wave * 12,
          left: 40 + wave * 10,
          child: _Orb(
            size: 180,
            colors: [
              theme.colorScheme.secondary.withValues(
                alpha: isDark ? 0.10 : 0.06,
              ),
              Colors.transparent,
            ],
          ),
        ),
        Positioned.fill(
          child: RepaintBoundary(
            child: Opacity(
              opacity: widget.opacity,
              child: Image.asset(
                assetPath,
                cacheWidth: decodeWidth,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.05),
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  widget.tint.withValues(alpha: isDark ? 0.72 : 0.28),
                  widget.tint.withValues(alpha: isDark ? 0.52 : 0.10),
                  widget.tint.withValues(alpha: isDark ? 0.82 : 0.36),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.colorScheme.onSurface.withValues(
                      alpha: isDark ? 0.03 : 0.02,
                    ),
                    Colors.transparent,
                    theme.colorScheme.shadow.withValues(
                      alpha: isDark ? 0.12 : 0.04,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({required this.size, required this.colors});

  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: colors),
      ),
    );
  }
}
