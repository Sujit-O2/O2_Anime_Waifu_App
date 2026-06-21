// Merged with optimized_performance.dart — O2PerformanceConfig is kept for
// backward compatibility but all constants are duplicated from PerformanceConfig.
// NEW CODE: Use PerformanceConfig from optimized_performance.dart instead.

import 'package:flutter/material.dart';
import 'package:anime_waifu/config/optimized_performance.dart';

/// DEPRECATED: Use [PerformanceConfig] from optimized_performance.dart instead.
/// This class re-exports PerformanceConfig constants under the old name
/// to avoid breaking any remaining imports.
@Deprecated('Use PerformanceConfig from optimized_performance.dart instead')
class O2PerformanceConfig {
  // ── Re-export from PerformanceConfig ─────────────────────────
  static int get maxParticles => PerformanceConfig.maxParticles;
  static int get targetFPS => PerformanceConfig.targetFPS;
  static double get listCacheExtent => PerformanceConfig.listCacheExtent;
  static int get maxChatMessagesInMemory => PerformanceConfig.maxChatMessagesInMemory;
  static const int listCacheExtentInt = 250; // for callers that expect int
  static Duration get searchDebounce => PerformanceConfig.searchDebounce;
  static Duration get scrollThrottle => PerformanceConfig.scrollThrottle;

  // ── Particle System (supplementary constants) ────────────────
  static const int maxParticlesRain = 3;
  static const int maxParticlesSnow = 4;
  static const int maxParticlesStars = 5;
  static const int maxParticlesBubbles = 4;
  static const int maxParticlesDefault = 6;

  // ── Animation Frame Budgets ──────────────────────────────────
  static const int frameTimeMs = 16; // 60fps = 16ms per frame
  static const int maxFrameTimeMs = 24;

  // ── Image Caching ────────────────────────────────────────────
  static const int imageCacheWidth = 800;
  static const int imageCacheHeight = 800;
  static const FilterQuality defaultFilterQuality = FilterQuality.low;

  // ── Audio ────────────────────────────────────────────────────
  static const double bgmVolume = 0.6;
  static const double sfxVolume = 0.8;
  static const int audioInitDelayMs = 100;

  // ── List Performance ─────────────────────────────────────────
  static const bool addRepaintBoundaries = true;

  // ── Network ──────────────────────────────────────────────────
  static const Duration networkTimeout = Duration(seconds: 10);
  static const int maxConcurrentRequests = 2;

  // ── Memory ───────────────────────────────────────────────────
  static const int maxCachedImages = 30;

  // ── Debounce/Throttle ────────────────────────────────────────
  static const Duration interactionThrottle = Duration(milliseconds: 33);
}
