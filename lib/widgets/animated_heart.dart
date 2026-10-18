import 'package:flutter/material.dart';

class AnimatedHeart extends StatefulWidget {
  const AnimatedHeart({super.key});
  @override
  State<AnimatedHeart> createState() => _AnimatedHeartState();
}

class _AnimatedHeartState extends State<AnimatedHeart>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final AnimationController _glowCtrl;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _opacityAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();

    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.22), weight: 18),
      TweenSequenceItem(tween: Tween(begin: 1.22, end: 1.0), weight: 14),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.13), weight: 13),
      TweenSequenceItem(tween: Tween(begin: 1.13, end: 1.0), weight: 55),
    ]).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _opacityAnim = Tween<double>(
      begin: 0.30,
      end: 0.75,
    ).animate(CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _glowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseCtrl, _glowCtrl]),
      builder: (_, _) => Transform.scale(
        scale: _scaleAnim.value,
        child: Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: _opacityAnim.value * 0.55),
                blurRadius: 20.0,
                spreadRadius: 2.0,
              ),
            ],
            gradient: RadialGradient(
              colors: [
                primary.withValues(alpha: 0.22),
                primary.withValues(alpha: 0.04),
              ],
            ),
            border: Border.all(
              color: primary.withValues(alpha: _opacityAnim.value * 0.65),
              width: 1.8,
            ),
          ),
          child: Icon(
            Icons.favorite_rounded,
            color: primary.withValues(alpha: 0.88),
            size: 38,
          ),
        ),
      ),
    );
  }
}
