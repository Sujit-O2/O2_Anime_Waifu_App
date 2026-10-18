import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_chat_bubble.dart'
    show kWaifuTypingSemanticsLabel;
import 'package:flutter/material.dart';

class TypingIndicator extends StatefulWidget {
  final String sender;
  final Color? bgColor;

  const TypingIndicator({super.key, required this.sender, this.bgColor});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

/// L20 — one [AnimationController] + one [ListenableBuilder] drive all three
/// dots.
///
/// The previous implementation ran three separate `AnimatedBuilder`s, each with
/// its own `math.sin` phase offset computed per frame. The stagger now lives in
/// three [Interval]-based [CurvedAnimation]s computed once per cycle, and a
/// single builder paints the row — one rebuild per frame instead of three.
class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  static const Duration _cycle = Duration(milliseconds: 1100);
  static const int _dotCount = 3;

  late final AnimationController _controller;

  /// Sine-wave bounces, one per dot, pre-wrapped as staggered [Interval]s so no
  /// index maths runs inside the builder.
  late final List<Animation<double>> _dotBounces;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _cycle);
    _dotBounces = _buildDotBounces(_controller);
  }

  static List<Animation<double>> _buildDotBounces(Animation<double> parent) {
    const span = 1.0 / _dotCount;
    return List<Animation<double>>.generate(_dotCount, (index) {
      // Each dot animates over its own third of the cycle, offset by its index:
      // the classic travelling typing-dots wave, expressed declaratively.
      final start = index * span;
      return CurvedAnimation(
        parent: parent,
        curve: Interval(start, start + span, curve: Curves.easeOutCubic),
      );
    });
  }

  /// L20 — "reduce motion" / disabled animations get a static indicator rather
  /// than a loop the user asked the platform not to run. Reads MediaQuery from
  /// [didChangeDependencies] (never [initState], which cannot depend on
  /// inherited widgets).
  void _syncMotionPreference() {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      if (_controller.isAnimating) {
        _controller.stop();
        _controller.value = 0;
      }
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotionPreference();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    // L21: announce the indicator once as a live region; the three animated
    // dots are decoration and must not be exposed as separate nodes.
    return Semantics(
      label: kWaifuTypingSemanticsLabel,
      liveRegion: true,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Glass avatar
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tokens.glowColor.withValues(alpha: 0.5),
                      tokens.tertiary.withValues(alpha: 0.4),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.glowColor.withValues(alpha: 0.35),
                      blurRadius: 10,
                      spreadRadius: -2,
                    ),
                  ],
                ),
                // L20: the `BackdropFilter` is intentionally kept. Its
                // backdrop is the avatar's own (opaque) gradient circle, so it
                // genuinely softens/tints that circle — removing it would be a
                // visible change on a 34px element.
                child: ClipOval(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                    child: Container(
                      color: Colors.white.withValues(alpha: 0.06),
                      child: const Icon(
                        Icons.favorite_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Glass bubble with animated dots
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(22),
                  topRight: Radius.circular(22),
                  bottomLeft: Radius.circular(6),
                  bottomRight: Radius.circular(22),
                ),
                // L20: kept as well — the chat page paints this indicator over
                // the animated aurora background, so the 16px blur is
                // load-bearing glassmorphism, not redundant overdraw.
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 15,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.1),
                          Colors.white.withValues(alpha: 0.05),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: -2,
                        ),
                      ],
                    ),
                    child: ListenableBuilder(
                      listenable: _controller,
                      builder: (context, _) => Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List<Widget>.generate(_dotCount, (index) {
                          // `sin(π·t)` over the dot's own interval gives the
                          // rise-and-fall bounce; pre-wrapped above as a curve.
                          final t = reduceMotion
                              ? 0.5
                              : _dotBounces[index].value;
                          final bounce = math
                              .sin(t * math.pi)
                              .clamp(0.0, 1.0)
                              .toDouble();
                          return Padding(
                            padding: EdgeInsets.only(
                              right: index == _dotCount - 1 ? 0 : 6,
                            ),
                            child: Transform.translate(
                              offset: Offset(0, -5.0 * bounce),
                              child: Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      tokens.glowColor.withValues(
                                        alpha: 0.7 + 0.3 * bounce,
                                      ),
                                      tokens.tertiary.withValues(alpha: 0.6),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    width: 0.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: tokens.glowColor.withValues(
                                        alpha: 0.4 * bounce,
                                      ),
                                      blurRadius: 8,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
