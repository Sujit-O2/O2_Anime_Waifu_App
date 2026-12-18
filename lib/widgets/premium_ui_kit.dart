import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/theme/o2_theme_facade.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// PREMIUM UI KIT — Production-Ready Components
/// ═══════════════════════════════════════════════════════════════════════════

/// Cached typography for the kit.
///
/// #239: `GoogleFonts.outfit(...)` performs a font-family lookup and allocates
/// a fresh [TextStyle] on *every* call. The kit renders many labels per frame,
/// so the base style is resolved once and reused via `copyWith`.
class KitTypography {
  const KitTypography._();

  /// Base Outfit style — resolved lazily on first use, then cached forever.
  static final TextStyle outfit = GoogleFonts.outfit();

  /// Convenience: base style with the given overrides.
  static TextStyle style({
    Color? color,
    double? fontSize,
    FontWeight? fontWeight,
    double? letterSpacing,
    double? height,
  }) => outfit.copyWith(
    color: color,
    fontSize: fontSize,
    fontWeight: fontWeight,
    letterSpacing: letterSpacing,
    height: height,
  );
}

/// Premium Glass Card with optimized blur and proper hit-testing
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool glow;
  final Color? glowColor;
  final VoidCallback? onTap;
  final double? width;
  final double? height;

  /// #226: the backdrop blur is barely visible at the default sigma but costs a
  /// full-screen render pass, so it is opt-out. Set to `false` in long lists or
  /// on low-end devices; tune the strength with [blurSigma].
  final bool blur;

  /// Blur strength used when [blur] is `true`.
  final double blurSigma;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = O2Radii.xl,
    this.glow = false,
    this.glowColor,
    this.onTap,
    this.width,
    this.height,
    this.blur = true,
    this.blurSigma = 4,
  });

  /// Wraps [content] in a [BackdropFilter] only when blurring is enabled.
  Widget _maybeBlur(Widget content) {
    if (!blur || blurSigma <= 0) return content;
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
      child: content,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.o2;
    final theme = Theme.of(context);
    final effectiveGlow = glowColor ?? theme.colorScheme.primary;
    final effectivePadding = padding ?? EdgeInsets.all(tokens.padCard);

    final card = Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: tokens.glassGradient,
        border: Border.all(color: tokens.outlineStrong, width: 1.2),
        boxShadow: [
          ...O2Elevation.glass(tokens.shadowColor),
          if (glow) ...O2Elevation.activeGlow(effectiveGlow),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: _maybeBlur(
          Container(
            padding: effectivePadding,
            decoration: BoxDecoration(
              color: tokens.panel.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            child: child,
          ),
        ),
      ),
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius),
          splashColor: theme.colorScheme.primary.withValues(alpha: 0.1),
          highlightColor: theme.colorScheme.primary.withValues(alpha: 0.05),
          child: card,
        ),
      );
    }

    return card;
  }
}

/// T18 — Standard Calm Surface Card
///
/// Default surface container for settings, profiles, feature items, lists.
/// Uses calm background without harsh gradients, reserving glow for active states.
class PremiumCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? borderRadius;
  final bool isSelected;
  final bool isElevated;
  final VoidCallback? onTap;
  final double? width;
  final double? height;

  const PremiumCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius,
    this.isSelected = false,
    this.isElevated = false,
    this.onTap,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.o2;
    final theme = Theme.of(context);
    final r = borderRadius ?? tokens.radiusCard;
    final decoration = (isSelected
            ? O2CardRules.active(
                surface: tokens.panel,
                accent: theme.colorScheme.primary,
              )
            : O2CardRules.calm(
                surface: tokens.panel,
                outline: tokens.outline,
                elevated: isElevated,
              ))
        .copyWith(borderRadius: BorderRadius.circular(r));

    final card = Container(
      width: width,
      height: height,
      margin: margin,
      padding: padding ?? EdgeInsets.all(tokens.padCard),
      decoration: decoration,
      child: child,
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(r),
          splashColor: theme.colorScheme.primary.withValues(alpha: 0.12),
          child: card,
        ),
      );
    }
    return card;
  }
}

/// Premium Button with consistent styling, loading state, and async support (T17)
class PremiumButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final Future<void> Function()? onAsyncPressed;
  final IconData? icon;
  final bool isLoading;
  final bool isSecondary;
  final bool isDestructive;
  final EdgeInsetsGeometry? padding;
  final double? width;

  /// #231: label typography is configurable instead of a fixed 14 / w700.
  /// Falls back to `theme.textTheme.labelLarge` and then to the kit defaults.
  final double? fontSize;
  final FontWeight? fontWeight;
  final TextStyle? textStyle;

  const PremiumButton({
    super.key,
    required this.text,
    this.onPressed,
    this.onAsyncPressed,
    this.icon,
    this.isLoading = false,
    this.isSecondary = false,
    this.isDestructive = false,
    this.padding,
    this.width,
    this.fontSize,
    this.fontWeight,
    this.textStyle,
  });

  static const double _defaultFontSize = 14;
  static const FontWeight _defaultFontWeight = FontWeight.w700;

  @override
  State<PremiumButton> createState() => _PremiumButtonState();
}

class _PremiumButtonState extends State<PremiumButton> {
  bool _isBusy = false;

  Future<void> _handleTap() async {
    if (widget.onAsyncPressed != null) {
      if (_isBusy) return;
      setState(() => _isBusy = true);
      try {
        await widget.onAsyncPressed!();
      } catch (_) {
        // best-effort: failure is non-critical
      } finally {
        if (mounted) setState(() => _isBusy = false);
      }
    } else {
      widget.onPressed?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.o2;
    final loading = widget.isLoading || _isBusy;
    final isDisabled = (widget.onPressed == null && widget.onAsyncPressed == null) || loading;

    final backgroundColor = widget.isDestructive
        ? theme.colorScheme.error
        : widget.isSecondary
        ? Colors.transparent
        : theme.colorScheme.primary;

    final foregroundColor = widget.isSecondary
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onPrimary;

    final kRadius = tokens.radiusButton;
    const kIconSize = O2Dimensions.iconMd;
    final kGap = tokens.gapIcon;

    return SizedBox(
      width: widget.width,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isDisabled ? null : _handleTap,
          borderRadius: BorderRadius.circular(kRadius),
          splashColor: theme.colorScheme.primary.withValues(alpha: 0.2),
          child: AnimatedContainer(
            duration: O2Motion.normal,
            curve: O2Motion.standard,
            constraints: const BoxConstraints(
              minHeight: O2Dimensions.buttonHeightMd,
            ),
            padding:
                widget.padding ??
                EdgeInsets.symmetric(
                  horizontal: O2Spacing.xl,
                  vertical: tokens.padButtonV,
                ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: widget.isSecondary
                  ? null
                  : LinearGradient(
                      colors: [
                        backgroundColor,
                        backgroundColor.withValues(alpha: 0.85),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
              border: widget.isSecondary
                  ? Border.all(color: tokens.outlineStrong, width: 1.5)
                  : null,
              borderRadius: BorderRadius.circular(kRadius),
              boxShadow: widget.isSecondary || isDisabled
                  ? null
                  : O2Elevation.activeGlow(backgroundColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (loading)
                  SizedBox(
                    width: kIconSize,
                    height: kIconSize,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(foregroundColor),
                    ),
                  )
                else if (widget.icon != null)
                  Icon(widget.icon, size: kIconSize, color: foregroundColor),
                if ((loading || widget.icon != null) && widget.text.isNotEmpty)
                  SizedBox(width: kGap),
                if (widget.text.isNotEmpty)
                  Text(
                    widget.text,
                    style:
                        (widget.textStyle ??
                                theme.textTheme.labelLarge ??
                                KitTypography.outfit)
                            .copyWith(
                              color: foregroundColor,
                              fontSize:
                                  widget.fontSize ??
                                  widget.textStyle?.fontSize ??
                                  theme.textTheme.labelLarge?.fontSize ??
                                  PremiumButton._defaultFontSize,
                              fontWeight:
                                  widget.fontWeight ??
                                  widget.textStyle?.fontWeight ??
                                  PremiumButton._defaultFontWeight,
                              letterSpacing: 0.3,
                              height: 1.2,
                            ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Premium Input Field with consistent styling
class PremiumTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? hintText;
  final String? labelText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final int? maxLines;
  final int? minLines;
  final Function(String)? onChanged;
  final Function(String)? onSubmitted;
  final bool enabled;
  final String? errorText;

  const PremiumTextField({
    super.key,
    this.controller,
    this.hintText,
    this.labelText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.o2;

    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      maxLines: maxLines,
      minLines: minLines,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      enabled: enabled,
      style: KitTypography.style(
        color: theme.colorScheme.onSurface,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        labelText: labelText,
        errorText: errorText,
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, size: 20, color: tokens.textMuted)
            : null,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: tokens.panelElevated,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: tokens.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: tokens.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: theme.colorScheme.primary.withValues(alpha: 0.7),
            width: 1.6,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: theme.colorScheme.error.withValues(alpha: 0.7),
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: theme.colorScheme.error, width: 1.6),
        ),
        hintStyle: KitTypography.style(color: tokens.textSoft, fontSize: 14),
        labelStyle: KitTypography.style(
          color: tokens.textMuted,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: KitTypography.style(
          color: theme.colorScheme.primary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// T28 — Unified Page Header Shell
///
/// Standard top bar used by Explore, All Features, Settings, Profile.
/// Provides consistent back button, title, subtitle, and action alignment.
class O2PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final VoidCallback? onBack;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  const O2PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.onBack,
    this.trailing,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final o2 = context.o2;
        final compact = constraints.maxWidth < 380;
        final sub = subtitle;
        final navigator = Navigator.maybeOf(context);

        Widget? backButton;
        if (leading != null) {
          backButton = leading;
        } else if (onBack != null || (navigator?.canPop() ?? false)) {
          backButton = Semantics(
            label: 'Back',
            button: true,
            child: IconButton(
              onPressed: onBack ?? () => navigator?.maybePop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
              color: o2.textPrimary,
              tooltip: 'Back',
            ),
          );
        }

        return Padding(
          padding:
              padding ??
              (compact
                  ? const EdgeInsets.fromLTRB(8, 6, 8, 6)
                  : const EdgeInsets.fromLTRB(12, 8, 16, 8)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (backButton != null) ...[
                backButton,
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: compact
                          ? O2Typography.section(color: o2.textPrimary)
                          : O2Typography.title(color: o2.textPrimary),
                    ),
                    if (!compact && sub != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: O2Typography.caption(color: o2.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing case final action?) ...[
                const SizedBox(width: 8),
                Flexible(child: action),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Premium Section Header
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.o2;

    return Padding(
      padding: padding ?? EdgeInsets.fromLTRB(20, 20, 20, tokens.spaceSection),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: KitTypography.style(
                    color: theme.colorScheme.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    height: 1.25,
                  ),
                ),
                if (subtitle case final sub?) ...[
                  const SizedBox(height: 4),
                  Text(
                    sub,
                    style: KitTypography.style(
                      color: tokens.textMuted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing case final trail?) ...[const SizedBox(width: 12), trail],
        ],
      ),
    );
  }
}

/// Premium List Tile with consistent styling
class PremiumListTile extends StatelessWidget {
  final IconData? leadingIcon;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  final bool showChevron;
  final String? semanticsLabel;

  const PremiumListTile({
    super.key,
    this.leadingIcon,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
    this.showChevron = false,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.o2;

    final leadingWidget = leadingIcon != null || leading != null
        ? (leading ??
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: (iconColor ?? theme.colorScheme.primary)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  leadingIcon,
                  size: 20,
                  color: iconColor ?? theme.colorScheme.primary,
                ),
              ))
        : null;

    final textBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          title,
          style: KitTypography.style(
            color: theme.colorScheme.onSurface,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
        ),
        if (subtitle case final sub?) ...[
          const SizedBox(height: 2),
          Text(
            sub,
            style: KitTypography.style(
              color: tokens.textMuted,
              fontSize: 12,
              height: 1.3,
            ),
          ),
        ],
      ],
    );

    final trailingWidget = trailing ??
        (showChevron
            ? Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: tokens.textSoft,
              )
            : null);

    final tile = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.radiusTile),
        splashColor: theme.colorScheme.primary.withValues(alpha: 0.08),
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: EdgeInsets.symmetric(
            horizontal: tokens.padTile,
            vertical: 12,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Stack the trailing widget under the text on narrow widths so
              // the title never collapses into a vertical letter column.
              if (constraints.maxWidth < 260) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (leadingWidget != null) ...[
                          leadingWidget,
                          const SizedBox(width: 14),
                        ],
                        Expanded(child: textBlock),
                      ],
                    ),
                    if (trailingWidget != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: trailingWidget,
                      ),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (leadingWidget != null) ...[
                    leadingWidget,
                    const SizedBox(width: 14),
                  ],
                  Expanded(child: textBlock),
                  if (trailingWidget != null) ...[
                    const SizedBox(width: 12),
                    trailingWidget,
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );

    if (onTap == null) return tile;

    return Semantics(
      button: true,
      label: semanticsLabel ?? (subtitle == null ? title : '$title, $subtitle'),
      child: tile,
    );
  }
}

/// Premium Badge
class PremiumBadge extends StatelessWidget {
  final String text;
  final Color? color;
  final IconData? icon;
  final bool isPulse;

  const PremiumBadge({
    super.key,
    required this.text,
    this.color,
    this.icon,
    this.isPulse = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveColor = color ?? theme.colorScheme.primary;

    Widget badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            effectiveColor.withValues(alpha: 0.25),
            effectiveColor.withValues(alpha: 0.15),
          ],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: effectiveColor.withValues(alpha: 0.4),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: effectiveColor.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: effectiveColor),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: KitTypography.style(
              color: effectiveColor,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );

    if (isPulse) {
      return _PulsingBadge(badge: badge);
    }

    return badge;
  }
}

class _PulsingBadge extends StatefulWidget {
  final Widget badge;
  const _PulsingBadge({required this.badge});

  @override
  State<_PulsingBadge> createState() => _PulsingBadgeState();
}

class _PulsingBadgeState extends State<_PulsingBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _anim = Tween(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) {
        final value = _anim.value;
        return Transform.scale(
          scale: 1.0 + (value * 0.05),
          child: Opacity(opacity: 1.0 - (value * 0.2), child: child),
        );
      },
      child: widget.badge,
    );
  }
}

/// Premium Divider
class PremiumDivider extends StatelessWidget {
  final double height;
  final double thickness;
  final EdgeInsetsGeometry? margin;
  final bool hasGradient;

  const PremiumDivider({
    super.key,
    this.height = 1,
    this.thickness = 1,
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
    this.hasGradient = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.o2;

    if (hasGradient) {
      return Container(
        height: height,
        margin: margin,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.transparent, tokens.outline, Colors.transparent],
          ),
        ),
      );
    }

    return Container(height: height, margin: margin, color: tokens.outline);
  }
}

/// Premium Empty State
class PremiumEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionText;
  final VoidCallback? onAction;

  const PremiumEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.o2;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary.withValues(alpha: 0.15),
                    theme.colorScheme.primary.withValues(alpha: 0.05),
                  ],
                ),
              ),
              child: Icon(icon, size: 36, color: tokens.textMuted),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: KitTypography.style(
                color: theme.colorScheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: KitTypography.style(
                color: tokens.textMuted,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            if (actionText case final actionLabel? when onAction != null) ...[
              const SizedBox(height: 24),
              PremiumButton(text: actionLabel, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

/// Streak Badge Widget (for AppBar)
class StreakBadge extends StatelessWidget {
  final int streak;

  const StreakBadge({super.key, required this.streak});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.orange.withValues(alpha: 0.25),
            Colors.deepOrange.withValues(alpha: 0.15),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.orange.withValues(alpha: 0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withValues(alpha: 0.3),
            blurRadius: 12,
            spreadRadius: -2,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            size: 16,
            color: Colors.orange,
          ),
          const SizedBox(width: 4),
          Text(
            '$streak',
            style: KitTypography.style(
              color: Colors.orange,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// T19 — Standardized Search Field with clear action and debounced callback
class PremiumSearchField extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onCleared;
  final EdgeInsetsGeometry? margin;
  final bool autofocus;

  const PremiumSearchField({
    super.key,
    this.controller,
    this.focusNode,
    this.hintText = 'Search...',
    this.onChanged,
    this.onSubmitted,
    this.onCleared,
    this.margin,
    this.autofocus = false,
  });

  @override
  State<PremiumSearchField> createState() => _PremiumSearchFieldState();
}

class _PremiumSearchFieldState extends State<PremiumSearchField> {
  late final TextEditingController _ctrl;
  late final FocusNode _focusNode;
  bool _ownsController = false;
  bool _ownsFocusNode = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _ctrl = widget.controller!;
    } else {
      _ctrl = TextEditingController();
      _ownsController = true;
    }
    if (widget.focusNode != null) {
      _focusNode = widget.focusNode!;
    } else {
      _focusNode = FocusNode();
      _ownsFocusNode = true;
    }
    _ctrl.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    if (_ownsController) {
      _ctrl.dispose();
    }
    if (_ownsFocusNode) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.o2;
    final focused = _focusNode.hasFocus;

    return Container(
      margin: widget.margin,
      height: 48,
      decoration: BoxDecoration(
        color: tokens.panelElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: focused ? theme.colorScheme.primary : tokens.outline,
          width: focused ? 1.6 : 1.0,
        ),
        boxShadow: focused
            ? O2Elevation.activeGlow(theme.colorScheme.primary, alpha: 0.18)
            : null,
      ),
      child: TextField(
        controller: _ctrl,
        focusNode: _focusNode,
        autofocus: widget.autofocus,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        textInputAction: TextInputAction.search,
        style: KitTypography.style(
          color: theme.colorScheme.onSurface,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: widget.hintText,
          hintStyle: KitTypography.style(color: tokens.textSoft, fontSize: 14),
          prefixIcon: Icon(Icons.search_rounded, size: 20, color: tokens.textMuted),
          suffixIcon: _ctrl.text.isNotEmpty
              ? Semantics(
                  label: 'Clear search',
                  button: true,
                  excludeSemantics: true,
                  child: IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: tokens.textMuted,
                    onPressed: () {
                      _ctrl.clear();
                      widget.onChanged?.call('');
                      widget.onCleared?.call();
                    },
                  ),
                )
              : null,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }
}

/// T20 & T23 — Standardized Switch Row with touch safety and semantic labels
class PremiumSwitchTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? leadingIcon;
  final Widget? leading;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeColor;
  final EdgeInsetsGeometry? padding;

  const PremiumSwitchTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leadingIcon,
    this.leading,
    required this.value,
    this.onChanged,
    this.activeColor,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.o2;

    final leadingWidget = leadingIcon != null || leading != null
        ? (leading ??
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: (activeColor ?? theme.colorScheme.primary).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  leadingIcon,
                  size: 20,
                  color: activeColor ?? theme.colorScheme.primary,
                ),
              ))
        : null;

    final textBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          title,
          style: KitTypography.style(
            color: theme.colorScheme.onSurface,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
        ),
        if (subtitle case final sub?) ...[
          const SizedBox(height: 2),
          Text(
            sub,
            style: KitTypography.style(
              color: tokens.textMuted,
              fontSize: 12,
              height: 1.3,
            ),
          ),
        ],
      ],
    );

    final switchWidget = Semantics(
      excludeSemantics: true,
      child: AbsorbPointer(
        child: Switch(
          value: value,
          onChanged: onChanged != null ? (_) {} : null,
          activeColor: activeColor ?? theme.colorScheme.primary,
        ),
      ),
    );

    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      label: subtitle == null ? title : '$title, $subtitle',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onChanged != null ? () => onChanged!(!value) : null,
          borderRadius: BorderRadius.circular(tokens.radiusTile),
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: padding ?? EdgeInsets.symmetric(horizontal: tokens.padTile, vertical: 8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Narrow widths (small windows, split screen, big display
                // size) cannot fit leading + text + switch side by side.
                // Stack the switch under the text instead of squeezing the
                // text into a one-letter-per-line column.
                if (constraints.maxWidth < 260) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (leadingWidget != null) ...[
                            leadingWidget,
                            const SizedBox(width: 14),
                          ],
                          Expanded(child: textBlock),
                        ],
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: switchWidget,
                      ),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (leadingWidget != null) ...[
                      leadingWidget,
                      const SizedBox(width: 14),
                    ],
                    Expanded(child: textBlock),
                    switchWidget,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// T20 — Segmented Control for tabs, modes, and filters
class PremiumSegmentedControl<T> extends StatelessWidget {
  final List<T> items;
  final T selectedItem;
  final ValueChanged<T> onSelected;
  final String Function(T) labelBuilder;
  final IconData? Function(T)? iconBuilder;
  final EdgeInsetsGeometry? margin;

  const PremiumSegmentedControl({
    super.key,
    required this.items,
    required this.selectedItem,
    required this.onSelected,
    required this.labelBuilder,
    this.iconBuilder,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.o2;

    return Container(
      margin: margin,
      height: O2Dimensions.minTouchTarget,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: tokens.panelElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.outline),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double intrinsicWidth = items.length * 96.0;
          final double availableWidth =
              constraints.hasBoundedWidth ? constraints.maxWidth : intrinsicWidth;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: math.max(availableWidth, intrinsicWidth),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: items.map((item) {
                  final isSelected = item == selectedItem;
                  final icon = iconBuilder?.call(item);
                  final label = labelBuilder(item);
                  return Expanded(
                    child: Semantics(
                      label: label,
                      selected: isSelected,
                      button: true,
                      excludeSemantics: true,
                      child: Tooltip(
                        message: label,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onSelected(item),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? theme.colorScheme.primary.withValues(alpha: 0.22)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                              border: isSelected
                                  ? Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.4))
                                  : null,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (icon != null) ...[
                                  Icon(
                                    icon,
                                    size: 14,
                                    color: isSelected ? theme.colorScheme.primary : tokens.textSoft,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  label,
                                  style: KitTypography.style(
                                    color: isSelected ? theme.colorScheme.primary : tokens.textSoft,
                                    fontSize: 12,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// T22 — Shared Loading State
class PremiumLoadingState extends StatelessWidget {
  final String? message;
  final double size;
  final String? label;
  final String? subtitle;
  final IconData? icon;

  const PremiumLoadingState({
    super.key,
    this.message,
    this.size = 28.0,
    this.label,
    this.subtitle,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.o2;
    final theme = Theme.of(context);
    final primaryLabel = label ?? message;
    final spinnerSize = icon != null ? 68.0 : size;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: spinnerSize,
                  height: spinnerSize,
                  child: CircularProgressIndicator(
                    strokeWidth: icon != null ? 3 : 2.5,
                    color: theme.colorScheme.primary,
                  ),
                ),
                if (icon case final glyph?) ...[
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: tokens.heroGradient,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      glyph,
                      color: theme.colorScheme.onPrimary,
                      size: 22,
                    ),
                  ),
                ],
              ],
            ),
            if (primaryLabel case final msg?) ...[
              const SizedBox(height: 16),
              Text(
                msg,
                textAlign: TextAlign.center,
                style: label != null
                    ? KitTypography.style(
                        color: theme.colorScheme.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      )
                    : KitTypography.style(
                        color: tokens.textMuted,
                        fontSize: 13,
                      ),
              ),
            ],
            if (subtitle case final sub?) ...[
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Text(
                  sub,
                  textAlign: TextAlign.center,
                  style: KitTypography.style(
                    color: tokens.textMuted,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// T22 — Shared Error State
class PremiumErrorState extends StatelessWidget {
  final String title;
  final String? message;
  final String retryText;
  final VoidCallback? onRetry;
  final IconData icon;

  const PremiumErrorState({
    super.key,
    this.title = 'Something went wrong',
    this.message,
    this.retryText = 'Try Again',
    this.onRetry,
    this.icon = Icons.error_outline_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.o2;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.error.withValues(alpha: 0.12),
              ),
              child: Icon(icon, size: 32, color: theme.colorScheme.error),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: KitTypography.style(
                color: theme.colorScheme.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (message case final msg?) ...[
              const SizedBox(height: 8),
              Text(
                msg,
                textAlign: TextAlign.center,
                style: KitTypography.style(
                  color: tokens.textMuted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              PremiumButton(
                text: retryText,
                isSecondary: true,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
