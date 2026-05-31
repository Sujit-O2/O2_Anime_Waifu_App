// Merged with optimized_performance.dart — use O2PerformanceConfig for new code

import 'package:flutter/material.dart';

/// ⚡ PERFORMANCE OPTIMIZATION CONFIG
/// Central configuration for app-wide performance settings

class O2PerformanceConfig {
  // ── Particle System ──────────────────────────────────────────
  static const int maxParticlesRain = 3;
  static const int maxParticlesSnow = 4;
  static const int maxParticlesStars = 5;
  static const int maxParticlesBubbles = 4;
  static const int maxParticlesDefault = 6;
  
  // ── Animation Frame Budgets ──────────────────────────────────
  static const int targetFPS = 60;
  static const int frameTimeMs = 16; // 60fps = 16ms per frame
  static const int maxFrameTimeMs = 24; // Allow some slack for low-end devices
  
  // ── Image Caching ────────────────────────────────────────────
  static const int imageCacheWidth = 800;
  static const int imageCacheHeight = 800;
  static const FilterQuality defaultFilterQuality = FilterQuality.low;
  
  // ── Audio ────────────────────────────────────────────────────
  static const double bgmVolume = 0.6;
  static const double sfxVolume = 0.8;
  static const int audioInitDelayMs = 100;
  
  // ── List Performance ─────────────────────────────────────────
  static const int listCacheExtent = 250;
  static const bool addRepaintBoundaries = true;
  
  // ── Network ──────────────────────────────────────────────────
  static const Duration networkTimeout = Duration(seconds: 10);
  static const int maxConcurrentRequests = 2;
  
  // ── Memory ───────────────────────────────────────────────────
  static const int maxCachedImages = 30;
  static const int maxChatMessages = 50;
  
  // ── Debounce/Throttle ────────────────────────────────────────
  static const Duration searchDebounce = Duration(milliseconds: 300);
  static const Duration scrollThrottle = Duration(milliseconds: 100);
  static const Duration interactionThrottle = Duration(milliseconds: 33); // ~30fps
}
