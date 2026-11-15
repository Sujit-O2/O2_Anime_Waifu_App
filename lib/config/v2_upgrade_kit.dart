import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
// ignore: unnecessary_import — RenderBox needed for visibility check
import 'package:flutter/rendering.dart' show RenderBox;
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/widgets/waifu_background.dart';

export '../widgets/waifu_background.dart';
export 'package:anime_waifu/core/snackbar_helpers.dart';

class V2Storage {
  V2Storage._();

  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs ??= PrefsCache.instance;
  }

  static SharedPreferences get prefs {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError(
        'V2Storage.init() must be awaited before accessing prefs.',
      );
    }
    return prefs;
  }

  static Map<String, Object?>? getMap(String key) {
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        return decoded;
      }
      if (decoded is Map) {
        return decoded.map(
          (mapKey, value) => MapEntry(mapKey.toString(), value),
        );
      }
    } on FormatException catch (e, stackTrace) {
      AppLogger.warn(
        'V2Storage',
        'getMap parse failed (bad format) for $key: $e',
        e,
        stackTrace,
      );
      if (kDebugMode) {
        AppLogger.debug('Auto', '[V2Storage] getMap parse failed: $e');
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.warn('V2Storage', 'getMap failed for $key: $e', e, stackTrace);
      if (kDebugMode) {
        AppLogger.debug('Auto', '[V2Storage] getMap parse failed: $e');
      }
      return null;
    }

    return null;
  }

  static Future<void> setMap(String key, Map<String, Object?> value) {
    return prefs.setString(key, jsonEncode(value));
  }

  static List<String> getList(String key) {
    return prefs.getStringList(key) ?? <String>[];
  }

  static Future<void> setList(String key, List<String> value) {
    return prefs.setStringList(key, value);
  }
}

class V2Theme {
  V2Theme._();

  // DONE(#37): Legacy colors now delegate to AppPalette (centralized tokens).
  // Keep consts for backward compat (used in const contexts), but expose
  // themed getters that delegate to AppDesignTokens when BuildContext is available.
  // New code should use primaryColorOf(context) / surfaceDarkOf(context) etc.
  static const Color primaryColor = AppPalette.cFFFF5B7F;
  static const Color secondaryColor = AppPalette.cFF5FE2FF;
  static const Color accentColor = AppPalette.cFFFFC857;
  static const Color surfaceDark = AppPalette.cFF090F18;
  static const Color surfaceLight = AppPalette.cFF141E2D;
  static const Color darkGlass = AppPalette.c66202A3D;
  static const Color borderGlow = AppPalette.c33FFFFFF;

  /// Themed accessors — prefer over hardcoded consts when BuildContext is available.
  /// These delegate to [AppDesignTokens] (via context.appTokens) or Theme.
  static Color primaryColorOf(BuildContext context) =>
      context.appTokens.tertiary;
  static Color secondaryColorOf(BuildContext context) =>
      context.appTokens.tertiary.withValues(alpha: 0.85);
  static Color accentColorOf(BuildContext context) =>
      Theme.of(context).colorScheme.tertiary;
  static Color surfaceDarkOf(BuildContext context) =>
      Theme.of(context).scaffoldBackgroundColor;
  static Color surfaceLightOf(BuildContext context) =>
      context.appTokens.panelElevated;
  static Color darkGlassOf(BuildContext context) =>
      context.appTokens.panel.withValues(alpha: 0.40);
  static Color borderGlowOf(BuildContext context) => context.appTokens.outline;

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[AppPalette.cFFFF5B7F, AppPalette.cFFFF8E53],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[AppPalette.cFF5FE2FF, AppPalette.cFF83F7B6],
  );

  static const LinearGradient glassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[AppPalette.c38FFFFFF, AppPalette.c0DFFFFFF, AppPalette.c05FFFFFF],
  );

  static final BoxDecoration glassDecoration = BoxDecoration(
    gradient: glassGradient,
    color: darkGlass,
    borderRadius: BorderRadius.circular(24),
    border: Border.all(color: borderGlow),
    boxShadow: <BoxShadow>[
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.28),
        blurRadius: 36,
        offset: const Offset(0, 18),
      ),
      BoxShadow(
        color: primaryColor.withValues(alpha: 0.08),
        blurRadius: 32,
        spreadRadius: -8,
      ),
    ],
  );
}

extension LinearGradientScaleX on LinearGradient {
  LinearGradient scale(double factor) {
    return LinearGradient(
      begin: begin,
      end: end,
      tileMode: tileMode,
      transform: transform,
      colors: colors
          .map((color) => color.withValues(alpha: color.a * factor))
          .toList(),
      stops: stops,
    );
  }
}

// showSuccessSnackbar removed — use snackbar_helpers.dart instead
// showUndoSnackbar removed — use snackbar_helpers.dart instead

class AnimatedEntry extends StatefulWidget {
  const AnimatedEntry({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = const Offset(0, 0.06),
    this.duration = const Duration(milliseconds: 420),
  });

  final Widget child;
  final int index;
  final Offset offset;
  final Duration duration;

  @override
  State<AnimatedEntry> createState() => _AnimatedEntryState();
}

class _AnimatedEntryState extends State<AnimatedEntry> {
  bool _visible = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // #56: Guard timer callback with mounted check to avoid setState after disposal.
    _timer = Timer(Duration(milliseconds: 70 * widget.index), () {
      if (!mounted) return;
      setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: widget.duration,
      curve: Curves.easeOutCubic,
      opacity: _visible ? 1 : 0,
      child: AnimatedSlide(
        duration: widget.duration,
        curve: Curves.easeOutCubic,
        offset: _visible ? Offset.zero : widget.offset,
        child: widget.child,
      ),
    );
  }
}

class GlassCard extends StatefulWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.glow = false,
  });

  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool glow;

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final compact = _useCompactTopSectionLayout(context);
    final ultraCompact = _useUltraCompactTopSectionLayout(context);
    final radius = ultraCompact ? 18.0 : (compact ? 20.0 : 24.0);
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final decoration = V2Theme.glassDecoration.copyWith(
      gradient: tokens.glassGradient,
      color: tokens.panel,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: tokens.outline),
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: tokens.shadowColor,
          blurRadius: ultraCompact ? 18 : 30,
          offset: const Offset(0, 14),
          spreadRadius: -12,
        ),
        if (widget.glow || _pressed)
          BoxShadow(
            color: tokens.glowColor.withValues(alpha: _pressed ? 0.38 : 0.22),
            blurRadius: _pressed
                ? (ultraCompact ? 30 : 42)
                : (ultraCompact ? 24 : 36),
            spreadRadius: _pressed ? 0 : -2,
          ),
      ],
    );

    final cardBody = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(
        // Solid fallback so BackdropFilter never renders pure black
        color: tokens.panel,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: ultraCompact ? 12 : 18,
            sigmaY: ultraCompact ? 12 : 18,
          ),
          child: Container(
            decoration: decoration,
            child: Stack(
              children: <Widget>[
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: <Color>[
                          theme.colorScheme.onSurface.withValues(alpha: 0.16),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: -30,
                  right: -20,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: <Color>[
                          theme.colorScheme.tertiary.withValues(alpha: 0.08),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(padding: widget.padding, child: widget.child),
              ],
            ),
          ),
        ),
      ),
    );

    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      margin: widget.onTap != null ? EdgeInsets.zero : widget.margin,
      child: cardBody,
    );

    if (widget.onTap == null) {
      return content;
    }

    return AnimatedScale(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      scale: _pressed ? 0.985 : 1,
      child: Padding(
        padding: widget.margin,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: _setPressed,
            borderRadius: BorderRadius.circular(radius),
            splashColor: theme.colorScheme.primary.withValues(alpha: 0.10),
            highlightColor: theme.colorScheme.primary.withValues(alpha: 0.04),
            child: cardBody,
          ),
        ),
      ),
    );
  }
}

const double _compactLayoutMaxHeight = 920;
const double _compactLayoutMaxWidth = 430;
const double _ultraCompactLayoutMaxHeight = 760;
const double _ultraCompactLayoutMaxWidth = 390;

bool _useCompactTopSectionLayout(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.height < _compactLayoutMaxHeight ||
      size.width < _compactLayoutMaxWidth;
}

bool _useUltraCompactTopSectionLayout(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.height < _ultraCompactLayoutMaxHeight ||
      size.width < _ultraCompactLayoutMaxWidth;
}

class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.progress,
    required this.child,
    this.size = 120,
    this.strokeWidth = 10,
    this.foreground = V2Theme.primaryColor,
    this.background = AppPalette.c1FFFFFFF,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color foreground;
  final Color background;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: clamped),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          return CustomPaint(
            painter: _ProgressRingPainter(
              progress: value,
              strokeWidth: strokeWidth,
              foreground: foreground,
              background: background,
            ),
            child: Center(child: child),
          );
        },
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  _ProgressRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.foreground,
    required this.background,
  });

  final double progress;
  final double strokeWidth;
  final Color foreground;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (size.width - strokeWidth) / 2;

    final basePaint = Paint()
      ..color = background
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..shader = const LinearGradient(
        colors: <Color>[V2Theme.primaryColor, V2Theme.secondaryColor],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, basePaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -1.5708,
      6.28318 * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.foreground != foreground ||
        oldDelegate.background != background;
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 12),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    return Padding(
      padding: padding,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle case final sub?) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    sub,
                    style: TextStyle(color: tokens.textMuted, fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class WaifuCommentary extends StatelessWidget {
  const WaifuCommentary({
    super.key,
    this.mood = 'neutral',
    this.text,
    this.themeColor,
  });

  final String mood;
  final String? text;
  final Color? themeColor;

  @override
  Widget build(BuildContext context) {
    var config = _commentary[mood] ?? _commentary['neutral'] ?? _commentary.values.first;
    final t = text;
    if (t != null) {
      final color = themeColor;
      config = _CommentaryConfig(
        icon: config.icon,
        title: config.title,
        message: t,
        gradient: color != null
            ? LinearGradient(
                colors: <Color>[
                  color,
                  color.withValues(alpha: 0.7),
                ],
              )
            : config.gradient,
      );
    }
    final compact = _useCompactTopSectionLayout(context);
    final ultraCompact = _useUltraCompactTopSectionLayout(context);
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    return GlassCard(
      glow: true,
      margin: EdgeInsets.zero,
      padding: EdgeInsets.all(ultraCompact ? 12 : (compact ? 14 : 18)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: ultraCompact ? 38 : (compact ? 42 : 52),
            height: ultraCompact ? 38 : (compact ? 42 : 52),
            decoration: BoxDecoration(
              gradient: config.gradient,
              borderRadius: BorderRadius.circular(
                ultraCompact ? 12 : (compact ? 14 : 18),
              ),
            ),
            child: Icon(
              config.icon,
              color: Colors.white,
              size: ultraCompact ? 18 : (compact ? 20 : 24),
            ),
          ),
          SizedBox(width: ultraCompact ? 8 : (compact ? 10 : 14)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  config.title,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: ultraCompact ? 13 : (compact ? 14 : 16),
                  ),
                ),
                SizedBox(height: ultraCompact ? 3 : (compact ? 4 : 6)),
                Text(
                  config.message,
                  maxLines: ultraCompact ? 1 : (compact ? 2 : null),
                  overflow: compact
                      ? TextOverflow.ellipsis
                      : TextOverflow.visible,
                  style: TextStyle(
                    color: tokens.textMuted,
                    height: 1.35,
                    fontSize: ultraCompact ? 11.5 : (compact ? 12.5 : 14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static final Map<String, _CommentaryConfig>
  _commentary = <String, _CommentaryConfig>{
    'achievement': _CommentaryConfig(
      icon: Icons.workspace_premium,
      title: '${WaifuProfiles.current.name} Is Impressed',
      message:
          'You have real momentum right now, ${WaifuProfiles.currentPetName}. Keep stacking wins while the spark is hot.',
      gradient: V2Theme.primaryGradient,
    ),
    'motivated': const _CommentaryConfig(
      icon: Icons.flash_on,
      title: 'Locked In',
      message:
          'Your focus is sharp. Protect this flow and let the distractions bounce off.',
      gradient: V2Theme.accentGradient,
    ),
    'relaxed': const _CommentaryConfig(
      icon: Icons.self_improvement,
      title: 'Soft Reset',
      message:
          'A slower day is still part of the journey. Recover well and come back stronger.',
      gradient: LinearGradient(
        colors: <Color>[AppPalette.cFF6DD5ED, AppPalette.cFF2193B0],
      ),
    ),
    'neutral': const _CommentaryConfig(
      icon: Icons.favorite,
      title: 'Tiny Steps Count',
      message:
          'You do not need a perfect streak to be improving. One thoughtful action already changes the day.',
      gradient: LinearGradient(
        colors: <Color>[AppPalette.cFFFF5B7F, AppPalette.cFFFF8E53],
      ),
    ),
  };
}

class _CommentaryConfig {
  const _CommentaryConfig({
    required this.icon,
    required this.title,
    required this.message,
    required this.gradient,
  });

  final IconData icon;
  final String title;
  final String message;
  final Gradient gradient;
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.buttonText,
    this.onButtonPressed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? buttonText;
  final VoidCallback? onButtonPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                gradient: V2Theme.accentGradient.scale(0.85),
                shape: BoxShape.circle,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: V2Theme.secondaryColor.withValues(alpha: 0.18),
                    blurRadius: 26,
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 42),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(color: tokens.textMuted, height: 1.4),
              ),
            ),
            if (buttonText case final text? when onButtonPressed != null) ...<Widget>[
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: V2Theme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                onPressed: onButtonPressed,
                child: Text(text),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class PremiumLoadingState extends StatelessWidget {
  const PremiumLoadingState({
    super.key,
    required this.label,
    this.subtitle,
    this.icon = Icons.auto_awesome_rounded,
  });

  final String label;
  final String? subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    return Center(
      child: GlassCard(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(22),
        glow: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Stack(
              alignment: Alignment.center,
              children: <Widget>[
                SizedBox(
                  width: 68,
                  height: 68,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      theme.colorScheme.primary,
                    ),
                  ),
                ),
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: tokens.heroGradient,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: theme.colorScheme.onPrimary,
                    size: 22,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (subtitle case final sub?) ...<Widget>[
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Text(
                  sub,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: tokens.textMuted, height: 1.45),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class PremiumErrorState extends StatelessWidget {
  const PremiumErrorState({
    super.key,
    required this.title,
    required this.subtitle,
    this.buttonText,
    this.onRetry,
    this.icon = Icons.cloud_off_rounded,
  });

  final String title;
  final String subtitle;
  final String? buttonText;
  final VoidCallback? onRetry;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    return Center(
      child: GlassCard(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withValues(alpha: 0.14),
                shape: BoxShape.circle,
                border: Border.all(
                  color: theme.colorScheme.error.withValues(alpha: 0.22),
                ),
              ),
              child: Icon(icon, color: theme.colorScheme.error, size: 28),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(color: tokens.textMuted, height: 1.45),
              ),
            ),
            if (buttonText case final text? when onRetry != null) ...<Widget>[
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(text),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class StatCard extends StatefulWidget {
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  State<StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<StatCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _hasAnimated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    // #47: Defer animation until widget is actually visible (post-frame + route check).
    // Previously animation started unconditionally in initState even when off-screen.
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeStartAnimation());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasAnimated) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _maybeStartAnimation(),
      );
    }
  }

  void _maybeStartAnimation() {
    if (!mounted || _hasAnimated) return;
    // Only animate when route is current / widget is in visible tree.
    // ModalRoute check covers tab/page visibility; fallback to mounted check.
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    // Ensure render object is attached and has size (visible in viewport).
    final obj = context.findRenderObject();
    if (obj is RenderBox && (!obj.hasSize || obj.size.isEmpty)) return;
    _hasAnimated = true;
    if (mounted) _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero)
          .animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
          ),
      child: FadeTransition(
        opacity: CurvedAnimation(parent: _controller, curve: Curves.easeOut),
        child: GlassCard(
          margin: const EdgeInsets.all(4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(widget.icon, color: widget.color, size: 18),
              ),
              const SizedBox(height: 8),
              Text(
                widget.value,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: tokens.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class V2FloatingActionButton extends StatelessWidget {
  const V2FloatingActionButton({
    super.key,
    required this.onPressed,
    this.icon = Icons.add,
    this.label,
    this.heroTag,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final String? label;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final lbl = label;
    if (lbl != null) {
      return FloatingActionButton.extended(
        heroTag: heroTag,
        onPressed: onPressed,
        backgroundColor: V2Theme.primaryColor,
        foregroundColor: Colors.white,
        icon: Icon(icon),
        label: Text(lbl),
      );
    }

    return FloatingActionButton(
      heroTag: heroTag,
      onPressed: onPressed,
      backgroundColor: V2Theme.primaryColor,
      foregroundColor: Colors.white,
      child: Icon(icon),
    );
  }
}

class V2SearchBar extends StatelessWidget {
  const V2SearchBar({
    super.key,
    required this.hintText,
    this.controller,
    this.initialValue,
    this.onChanged,
  });

  final String hintText;
  final TextEditingController? controller;
  final String? initialValue;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final compact = _useCompactTopSectionLayout(context);
    final ultraCompact = _useUltraCompactTopSectionLayout(context);
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    return TextFormField(
      controller: controller,
      initialValue: controller == null ? initialValue : null,
      onChanged: onChanged,
      style: TextStyle(
        color: theme.colorScheme.onSurface,
        fontSize: ultraCompact ? 12 : (compact ? 13 : 14),
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          color: tokens.textSoft,
          fontSize: ultraCompact ? 12 : (compact ? 13 : 14),
        ),
        prefixIcon: Icon(
          Icons.search,
          color: tokens.textSoft,
          size: ultraCompact ? 17 : (compact ? 18 : 22),
        ),
        filled: true,
        fillColor: tokens.panelMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            ultraCompact ? 14 : (compact ? 16 : 18),
          ),
          borderSide: BorderSide(color: tokens.outline),
        ),
        isDense: compact,
        contentPadding: EdgeInsets.symmetric(
          vertical: ultraCompact ? 11 : (compact ? 13 : 16),
        ),
      ),
    );
  }
}

class SwipeToDismissItem extends StatelessWidget {
  const SwipeToDismissItem({
    super.key,
    required this.child,
    required this.onDismissed,
    this.dismissText = 'Delete',
    this.dismissColor = Colors.redAccent,
    this.itemKey,
  });

  final Widget child;
  final VoidCallback onDismissed;
  final String dismissText;
  final Color dismissColor;
  final String? itemKey;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey<String>(
        itemKey ?? 'dismiss_${dismissText}_${child.hashCode}',
      ),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: V2Theme.surfaceLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
               AppLocalizations.of(context).confirmAction,
              style: const TextStyle(color: Colors.white),
            ),
            content: Text(
               AppLocalizations.of(context).thisWillRemoveTheItemFromTheList,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.72)),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text( AppLocalizations.of(context).cancel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: dismissColor),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(dismissText),
              ),
            ],
          );
        },
      ),
      onDismissed: (_) => onDismissed(),
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: dismissColor.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: dismissColor.withValues(alpha: 0.32)),
        ),
        alignment: Alignment.centerRight,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: <Widget>[
            Icon(Icons.delete_outline, color: dismissColor),
            const SizedBox(width: 8),
            Text(
              dismissText,
              style: TextStyle(
                color: dismissColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      child: child,
    );
  }
}

class FeaturePageV2 extends StatelessWidget {
  const FeaturePageV2({
    super.key,
    required this.title,
    this.subtitle,
    required this.onBack,
    required this.content,
    this.actions,
    this.bottomBar,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onBack;
  final Widget content;
  final List<Widget>? actions;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      bottomNavigationBar: bottomBar,
      body: WaifuBackground(
        opacity: 0.10,
        tint: theme.scaffoldBackgroundColor,
        child: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(child: _FeaturePageAura()),
            ),
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // BEAST Header — glass pill, never compressed
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            tokens.panel.withValues(alpha: 0.92),
                            tokens.panelElevated.withValues(alpha: 0.78),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.14,
                          ),
                          width: 0.9,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.08,
                            ),
                            blurRadius: 18,
                            spreadRadius: -8,
                            offset: const Offset(0, 8),
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 14,
                            spreadRadius: -10,
                          ),
                        ],
                      ),
                      child: Row(
                        children: <Widget>[
                          GestureDetector(
                            onTap: onBack,
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    theme.colorScheme.primary.withValues(
                                      alpha: 0.14,
                                    ),
                                    theme.colorScheme.primary.withValues(
                                      alpha: 0.06,
                                    ),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: theme.colorScheme.primary.withValues(
                                    alpha: 0.18,
                                  ),
                                  width: 0.8,
                                ),
                              ),
                              child: Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white.withValues(alpha: 0.85),
                                size: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.outfit(
                                    color: theme.colorScheme.onSurface,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.4,
                                  ),
                                ),
                                if (subtitle case final sub?)
                                  Text(
                                    sub,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      color: tokens.textMuted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (actions case final acts?) ...[
                            const SizedBox(width: 8),
                            ...acts,
                          ],
                        ],
                      ),
                    ),
                  ),
                  // Content
                  Expanded(child: content),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared depth layer for every FeaturePageV2. It adds visual atmosphere
/// without competing with the page's real content or consuming touch events.
class _FeaturePageAura extends StatelessWidget {
  const _FeaturePageAura();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      children: [
        Positioned(
          top: -130,
          right: -90,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  scheme.primary.withValues(alpha: 0.14),
                  scheme.primary.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -170,
          left: -120,
          child: Container(
            width: 360,
            height: 360,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  scheme.tertiary.withValues(alpha: 0.10),
                  scheme.tertiary.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
