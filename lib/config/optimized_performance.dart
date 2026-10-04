import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show debugProfilePaintsEnabled;

// #261/#292: Debouncer/Throttler live in lib/utils/o2_async_utils.dart. The
// duplicate copies that used to be defined here were removed; this re-export
// keeps existing `optimized_performance.dart` imports working.
export 'package:anime_waifu/utils/o2_async_utils.dart' show Debouncer, Throttler;

/// ═══════════════════════════════════════════════════════════════════════════
/// PERFORMANCE OPTIMIZATION CONFIG
/// ═══════════════════════════════════════════════════════════════════════════

class PerformanceConfig {
  // ── Animation Durations ────────────────────────────────────────────────
  static const Duration fastAnimation = Duration(milliseconds: 100);
  static const Duration normalAnimation = Duration(milliseconds: 200);
  static const Duration slowAnimation = Duration(milliseconds: 300);

  // ── Frame Budget ───────────────────────────────────────────────────────
  static const int targetFPS = 60;
  static const Duration frameBudget = Duration(milliseconds: 16); // 60fps

  // ── Particle System ────────────────────────────────────────────────────
  static const int maxParticles = 15; // Reduced from 30
  static const int particlePoolSize = 25;
  static const bool enableParticles = true;
  static const bool enableParticlePhysics = true;

  // ── Image Caching ──────────────────────────────────────────────────────
  static const int imageCacheSize = 30; // MB - reduced from 100
  static const int imageCacheCount = 200; // reduced from 1000
  static const Duration imageCacheExpiry = Duration(days: 3);

  // ── List Performance ───────────────────────────────────────────────────
  static const double listCacheExtent = 250.0; // reduced from 500
  static const int maxChatMessagesInMemory = 80; // reduced from 200
  static const int chatMessagesPerPage = 30; // reduced from 50

  // ── Input Debounce/Throttle ────────────────────────────────────────────
  static const Duration searchDebounce = Duration(milliseconds: 300);
  static const Duration scrollThrottle = Duration(milliseconds: 100);

  // ── Blur Performance ───────────────────────────────────────────────────
  static const double maxBlurSigma = 8.0; // reduced from 12
  static const bool enableBackdropFilter = true;
  static const bool enableGlassmorphism = true;

  // ── Animation Performance ──────────────────────────────────────────────
  static const bool enableHeroAnimations = false; // disable hero for speed
  static const bool enablePageTransitions = true;
  static const bool enableMicroAnimations = false; // disable micro-anims for speed

  // ── Debug Settings ─────────────────────────────────────────────────────
  static const bool showPerformanceOverlay = false;
  static const bool debugPaintSizeEnabled = false;
  static const bool debugPaintLayerBordersEnabled = false;

  /// Initialize performance optimizations
  static void initialize() {
    configureImageCache();

    // Enable performance optimizations
    debugProfilePaintsEnabled = false;
  }

  /// Get optimized scroll physics
  static ScrollPhysics getScrollPhysics() {
    return const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    );
  }

  /// Get optimized page transition
  static PageTransitionsBuilder getPageTransition() {
    return const FadeUpwardsPageTransitionsBuilder();
  }

  /// Device capability tier, derived from CPU core count and screen workload.
  ///
  /// #254: pixel count alone is misleading — a cheap high-resolution phone has
  /// *more* pixels but less CPU/GPU headroom than a flagship. Core count is a
  /// cheap, sync proxy for the device tier and is combined with the render
  /// workload below.
  static DeviceTier deviceTier(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final totalPixels = size.width * size.height * pixelRatio * pixelRatio;
    final cores = Platform.numberOfProcessors;

    // Accessibility/battery setting always wins.
    if (MediaQuery.disableAnimationsOf(context)) return DeviceTier.low;

    if (cores <= 4) return DeviceTier.low;
    if (cores >= 8 && totalPixels <= 6000000) return DeviceTier.high;
    if (cores >= 8) return DeviceTier.medium;
    return totalPixels <= 3000000 ? DeviceTier.medium : DeviceTier.low;
  }

  /// Check if device can handle heavy animations.
  static bool canHandleHeavyAnimations(BuildContext context) {
    return deviceTier(context) != DeviceTier.low;
  }

  /// Get adaptive blur sigma based on device capability
  static double getAdaptiveBlurSigma(BuildContext context) {
    return canHandleHeavyAnimations(context) ? maxBlurSigma : maxBlurSigma * 0.6;
  }

  /// Get adaptive particle count based on device capability
  static int getAdaptiveParticleCount(BuildContext context) {
    switch (deviceTier(context)) {
      case DeviceTier.high:
        return maxParticles;
      case DeviceTier.medium:
        return (maxParticles * 0.7).round();
      case DeviceTier.low:
        return maxParticles ~/ 2;
    }
  }

  // ── Image cache (single source of truth — see #244) ─────────────────────
  /// Applies the image-cache limits declared above to the running engine.
  static void configureImageCache() {
    // TODO(Architecture): Migrate PaintingBinding.instance to DI
PaintingBinding.instance.imageCache.maximumSize = imageCacheCount;
    // TODO(Architecture): Migrate PaintingBinding.instance to DI
PaintingBinding.instance.imageCache.maximumSizeBytes =
        imageCacheSize * 1024 * 1024;
  }
}

/// Coarse device capability buckets used for adaptive effects (#254).
enum DeviceTier { low, medium, high }

/// Optimized RepaintBoundary wrapper
class OptimizedRepaintBoundary extends StatelessWidget {
  final Widget child;
  final bool enabled;

  const OptimizedRepaintBoundary({
    super.key,
    required this.child,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return RepaintBoundary(child: child);
  }
}

/// Optimized AnimatedBuilder with frame budget
class OptimizedAnimatedBuilder extends StatelessWidget {
  final Animation<double> animation;
  final Widget Function(BuildContext, double) builder;

  const OptimizedAnimatedBuilder({
    super.key,
    required this.animation,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) => builder(context, animation.value),
    );
  }
}

/// Lazy loading wrapper for expensive widgets.
///
/// #265: the initial placeholder delay was a fixed 100ms, which wastes frames
/// on capable devices and still janks on weak ones. The default is now derived
/// from the device capability [DeviceTier] so fast devices mount the child
/// almost immediately while low-tier devices get a longer grace period. The
/// [delay] can still be overridden for callers that know better.
class LazyLoadWidget extends StatefulWidget {
  final Widget child;
  final Duration? delay;

  const LazyLoadWidget({
    super.key,
    required this.child,
    this.delay,
  });

  @override
  State<LazyLoadWidget> createState() => _LazyLoadWidgetState();
}

class _LazyLoadWidgetState extends State<LazyLoadWidget> {
  bool _loaded = false;

  Duration get _delay {
    final override = widget.delay;
    if (override != null) return override;
    // `context` is available once initState runs, but deviceTier needs a
    // context; fall back to a medium delay if not yet mounted.
    if (!mounted) return const Duration(milliseconds: 60);
    switch (PerformanceConfig.deviceTier(context)) {
      case DeviceTier.high:
        return Duration.zero;
      case DeviceTier.medium:
        return const Duration(milliseconds: 60);
      case DeviceTier.low:
        return const Duration(milliseconds: 120);
    }
  }

  @override
  void initState() {
    super.initState();
    Future.delayed(_delay, () {
      if (mounted) setState(() => _loaded = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    return widget.child;
  }
}

/// Optimized list view builder
class OptimizedListView extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final ScrollController? controller;
  final EdgeInsetsGeometry? padding;
  final bool reverse;

  const OptimizedListView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.padding,
    this.reverse = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: controller,
      padding: padding,
      reverse: reverse,
      physics: PerformanceConfig.getScrollPhysics(),
      cacheExtent: PerformanceConfig.listCacheExtent,
      itemCount: itemCount,
      itemBuilder: (context, index) {
        return OptimizedRepaintBoundary(
          child: itemBuilder(context, index),
        );
      },
    );
  }
}
