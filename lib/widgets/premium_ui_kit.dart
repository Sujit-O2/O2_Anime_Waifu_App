import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';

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
  }) =>
      outfit.copyWith(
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
    this.borderRadius = 20,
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
    final tokens = context.appTokens;
    final theme = Theme.of(context);
    final effectiveGlow = glowColor ?? theme.colorScheme.primary;
    final effectivePadding =
        padding ?? EdgeInsets.all(tokens.padCard);

    final card = Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: tokens.glassGradient,
        border: Border.all(
          color: tokens.outlineStrong,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor,
            blurRadius: 16,
            offset: const Offset(0, 8),
            spreadRadius: -6,
          ),
          if (glow)
            BoxShadow(
              color: effectiveGlow.withValues(alpha: 0.15),
              blurRadius: 24,
              spreadRadius: 0,
            ),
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

/// Premium Button with consistent styling and haptic feedback
class PremiumButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final isDisabled = onPressed == null || isLoading;

    final backgroundColor = isDestructive
        ? theme.colorScheme.error
        : isSecondary
            ? Colors.transparent
            : theme.colorScheme.primary;

    final foregroundColor =
        isSecondary ? theme.colorScheme.onSurface : theme.colorScheme.onPrimary;

    final kRadius = tokens.radiusButton;
    const kIconSize = 18.0;
    final kGap = tokens.gapIcon;

    return SizedBox(
      width: width,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isDisabled ? null : onPressed,
          borderRadius: BorderRadius.circular(kRadius),
          splashColor: theme.colorScheme.primary.withValues(alpha: 0.2),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 44),
            padding: padding ??
                EdgeInsets.symmetric(horizontal: 24, vertical: tokens.padButtonV),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: isSecondary
                  ? null
                  : LinearGradient(
                      colors: [
                        backgroundColor,
                        backgroundColor.withValues(alpha: 0.85),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
              border: isSecondary
                  ? Border.all(color: tokens.outlineStrong, width: 1.5)
                  : null,
              borderRadius: BorderRadius.circular(kRadius),
              boxShadow: isSecondary || isDisabled
                  ? null
                  : [
                      BoxShadow(
                        color: backgroundColor.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                        spreadRadius: -2,
                      ),
                    ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (isLoading)
                  SizedBox(
                    width: kIconSize,
                    height: kIconSize,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(foregroundColor),
                    ),
                  )
                else if (icon != null)
                  Icon(icon, size: kIconSize, color: foregroundColor),
                if ((isLoading || icon != null) && text.isNotEmpty)
                  SizedBox(width: kGap),
                if (text.isNotEmpty)
                  Text(
                    text,
                    style: (textStyle ??
                            theme.textTheme.labelLarge ??
                            KitTypography.outfit)
                        .copyWith(
                      color: foregroundColor,
                      fontSize: fontSize ??
                          textStyle?.fontSize ??
                          theme.textTheme.labelLarge?.fontSize ??
                          _defaultFontSize,
                      fontWeight: fontWeight ??
                          textStyle?.fontWeight ??
                          _defaultFontWeight,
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
    final tokens = context.appTokens;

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
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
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
          borderSide: BorderSide(
            color: theme.colorScheme.error,
            width: 1.6,
          ),
        ),
        hintStyle: KitTypography.style(
          color: tokens.textSoft,
          fontSize: 14,
        ),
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
    final tokens = context.appTokens;

    return Padding(
      padding: padding ??
          EdgeInsets.fromLTRB(20, 20, 20, tokens.spaceSection),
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
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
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
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing!,
          ],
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
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.radiusTile),
        splashColor: theme.colorScheme.primary.withValues(alpha: 0.08),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: EdgeInsets.symmetric(
              horizontal: tokens.padTile, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (leadingIcon != null || leading != null) ...[
                leading ??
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
                    ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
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
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: KitTypography.style(
                          color: tokens.textMuted,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 12),
                trailing!,
              ] else if (showChevron) ...[
                const SizedBox(width: 12),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: tokens.textSoft,
                ),
              ],
            ],
          ),
        ),
      ),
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
    _anim = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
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
          child: Opacity(
            opacity: 1.0 - (value * 0.2),
            child: child,
          ),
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
    final tokens = context.appTokens;

    if (hasGradient) {
      return Container(
        height: height,
        margin: margin,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.transparent,
              tokens.outline,
              Colors.transparent,
            ],
          ),
        ),
      );
    }

    return Container(
      height: height,
      margin: margin,
      color: tokens.outline,
    );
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
    final tokens = context.appTokens;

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
              child: Icon(
                icon,
                size: 36,
                color: tokens.textMuted,
              ),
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
            if (actionText != null && onAction != null) ...[
              const SizedBox(height: 24),
              PremiumButton(
                text: actionText!,
                onPressed: onAction,
              ),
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
          const Icon(Icons.local_fire_department_rounded,
              size: 16, color: Colors.orange),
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
