import 'package:flutter/material.dart';
import 'package:anime_waifu/services/utilities_core/adaptive_performance_engine.dart';

/// Wraps a widget and rebuilds when the performance tier changes.
///
/// Moved out of
/// `lib/services/utilities_core/adaptive_performance_engine.dart`
/// per TODO #133 so the service stays pure logic. The service file
/// re-exports these widgets for backward compatibility.
class AdaptiveWidget extends StatelessWidget {
  final Widget Function(BuildContext context, PerformanceProfile profile)
      builder;

  const AdaptiveWidget({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AdaptivePerformanceEngine(),
      builder: (ctx, _) =>
          builder(ctx, AdaptivePerformanceEngine().profile),
    );
  }
}

/// Renders particles only when performance tier allows it.
class BatteryAwareParticles extends StatelessWidget {
  final Widget Function(int count) builder;
  final Widget? fallback;

  const BatteryAwareParticles({
    super.key,
    required this.builder,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    return AdaptiveWidget(
      builder: (ctx, profile) {
        if (!profile.enableParticles || profile.particleCount == 0) {
          return fallback ?? const SizedBox.shrink();
        }
        return builder(profile.particleCount);
      },
    );
  }
}
