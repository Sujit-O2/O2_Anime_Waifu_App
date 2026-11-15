import 'dart:math';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

List<String> get o2GameBackgroundAssets {
  final p = WaifuProfiles.current;
  return [p.outfit, ...p.backgrounds];
}

String get o2GameFallbackAsset => WaifuProfiles.current.avatar;

String randomO2GameBackground([Random? rng]) {
  final random = rng ?? Random();
  return o2GameBackgroundAssets[random.nextInt(o2GameBackgroundAssets.length)];
}

class GameBackdrop extends StatelessWidget {
  final String asset;
  final Color glowColor;
  final Color surfaceTint;
  const GameBackdrop({
    super.key,
    required this.asset,
    required this.glowColor,
    required this.surfaceTint,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              asset,
              cacheWidth: 300,
              fit: BoxFit.cover,
              opacity: const AlwaysStoppedAnimation(0.24),
              errorBuilder: (_, _, _) => Image.asset(
                o2GameFallbackAsset,
                cacheWidth: 300,
                fit: BoxFit.cover,
                opacity: const AlwaysStoppedAnimation(0.24),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    surfaceTint.withValues(alpha: 0.58),
                    surfaceTint.withValues(alpha: 0.76),
                    Colors.black.withValues(alpha: 0.90),
                  ],
                ),
              ),
            ),
            Positioned(
              top: -36,
              right: -24,
              child: BackdropOrb(
                size: 170,
                color: glowColor.withValues(alpha: 0.22),
              ),
            ),
            Positioned(
              bottom: 110,
              left: -34,
              child: BackdropOrb(
                size: 140,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            Positioned(
              top: 180,
              right: 24,
              child: BackdropOrb(
                size: 90,
                color: glowColor.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BackdropOrb extends StatelessWidget {
  final double size;
  final Color color;
  const BackdropOrb({super.key, required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0.0)]),
        boxShadow: [
          BoxShadow(
            color: color,
            blurRadius: size * 0.38,
            spreadRadius: size * 0.06,
          ),
        ],
      ),
    );
  }
}

class GameCardShimmer extends StatelessWidget {
  const GameCardShimmer({super.key});
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade800,
      highlightColor: Colors.grey.shade700,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.grey.shade800, Colors.grey.shade700],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.grey[600],
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              const Spacer(),
              Container(
                width: double.infinity,
                height: 17,
                color: Colors.grey[600],
              ),
              const SizedBox(height: 4),
              Container(width: 100, height: 11, color: Colors.grey[600]),
            ],
          ),
        ),
      ),
    );
  }
}
