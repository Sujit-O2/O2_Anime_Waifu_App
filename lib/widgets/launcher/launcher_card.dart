import 'package:flutter/material.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

class LauncherCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? accentColor;
  final VoidCallback? onTap;
  final double borderRadius;

  const LauncherCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.accentColor,
    this.onTap,
    this.borderRadius = 14,
  });

  @override
  State<LauncherCard> createState() => _LauncherCardState();
}

class _LauncherCardState extends State<LauncherCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scaleController;
  late final Animation<double> _scaleAnim;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails d) {
    if (widget.onTap == null) return;
    setState(() => _pressed = true);
    _scaleController.forward();
  }

  void _handleTapUp(TapUpDetails d) {
    if (!_pressed) return;
    _scaleController.reverse();
    setState(() => _pressed = false);
  }

  void _handleTapCancel() {
    if (!_pressed) return;
    _scaleController.reverse();
    setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor ?? LauncherColors.accent;
    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      margin: widget.margin,
      constraints: const BoxConstraints(minHeight: 72),
      decoration: BoxDecoration(
        gradient: LauncherColors.glassGradient,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(
          color: accent.withValues(alpha: _pressed ? 0.42 : 0.20),
          width: _pressed ? 1.1 : 0.8,
        ),
        boxShadow: LauncherColors.glassShadow(
          accent,
          opacity: _pressed ? 0.18 : 0.07,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            onTapDown: _handleTapDown,
            onTapUp: _handleTapUp,
            onTapCancel: _handleTapCancel,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            splashColor: accent.withValues(alpha: 0.08),
            highlightColor: accent.withValues(alpha: 0.04),
            child: Padding(
              padding: widget.padding ?? const EdgeInsets.all(16),
              child: widget.child,
            ),
          ),
        ),
      ),
    );

    if (widget.onTap == null) return card;

    return AnimatedBuilder(
      animation: _scaleAnim,
      builder: (context, _) =>
          Transform.scale(scale: _scaleAnim.value, child: card),
    );
  }
}
