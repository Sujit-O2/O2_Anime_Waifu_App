import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_themes.dart';

class TypingIndicator extends StatefulWidget {
  final String sender;
  final Color? bgColor;

  const TypingIndicator({super.key, required this.sender, this.bgColor});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1100),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // AI avatar
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: tokens.heroGradient,
              boxShadow: [
                BoxShadow(
                  color: tokens.glowColor.withValues(alpha: 0.3),
                  blurRadius: 8,
                  spreadRadius: -2,
                ),
              ],
            ),
            child: const Icon(Icons.favorite_rounded,
                color: Colors.white, size: 15),
          ),
          const SizedBox(width: 8),

          // Bubble with animated dots
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(20),
              ),
              color: widget.bgColor ?? tokens.panelElevated,
              border: Border.all(color: tokens.outline, width: 1.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                  spreadRadius: -2,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDot(tokens, 0),
                const SizedBox(width: 5),
                _buildDot(tokens, 1),
                const SizedBox(width: 5),
                _buildDot(tokens, 2),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDot(AppDesignTokens tokens, int index) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        // Staggered sine-wave bounce per dot
        final raw = _controller.value * 2 * math.pi - index * (math.pi / 2);
        final bounce = math.sin(raw).clamp(0.0, 1.0).toDouble();

        return Transform.translate(
          offset: Offset(0, -5.0 * bounce),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              gradient: tokens.heroGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: tokens.glowColor.withValues(alpha: 0.35 * bounce),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}