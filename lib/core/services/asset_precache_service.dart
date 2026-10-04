/// AL16 — Pre-caching strategy for heavy animation assets.
///
/// [AssetPrecacheService] warms the image cache for persona outfits,
/// backgrounds, and celebration art with a bounded concurrency of 2 so
/// startup stays smooth. Called once from [AppLockWrapper.didChangeDependencies]
/// (first frame with a valid [BuildContext]); everything else is lazy.
library;

import 'package:flutter/material.dart';

import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Warms the image cache for heavy assets before animations need them (AL16).
abstract final class AssetPrecacheService {
  static bool _coreWarmed = false;

  /// Pre-caches the current persona outfit + splash-critical art.
  ///
  /// Idempotent within a process lifetime. Failures are swallowed: a cache
  /// miss later just decodes on demand.
  static Future<void> precacheCoreAssets(BuildContext context) async {
    if (_coreWarmed) return;
    _coreWarmed = true;
    final assets = <String>{
      WaifuProfiles.current.outfit,
      ...WaifuProfiles.all
          .take(3)
          .map((profile) => profile.outfit),
    };
    // Bounded concurrency: 2 at a time so decode doesn't jank first paint.
    final queue = assets.toList();
    Future<void> worker() async {
      while (queue.isNotEmpty) {
        final asset = queue.removeLast();
        try {
          await precacheImage(AssetImage(asset), context);
        } catch (e, st) {
          AppLogger.warn(
              'AssetPrecache', 'precache failed for $asset: $e');
        }
      }
    }

    await Future.wait(<Future<void>>[worker(), worker()]);
  }

  /// Pre-caches an arbitrary asset list (celebration art, onboarding).
  static Future<void> precacheAll(
    BuildContext context,
    Iterable<String> assets,
  ) async {
    for (final asset in assets) {
      try {
        await precacheImage(AssetImage(asset), context);
      } catch (e, st) {
        AppLogger.warn('AssetPrecache', 'precache failed for $asset: $e');
      }
    }
  }

  /// Test-only reset of the idempotency guard.
  static void resetForTests() {
    _coreWarmed = false;
  }
}
