/// App-lifetime, memoised access to the platform [PackageInfo].
///
/// `PackageInfo.fromPlatform()` costs a platform-channel round-trip the first
/// time it is awaited, and callers such as the navigation drawer used to run
/// that await every time they opened. This cache keeps exactly one in-flight
/// or completed lookup for the whole process:
///
/// * [warmAppInfo] is called once during startup (see `main()`) so the value is
///   usually already resolved by the time any UI asks for it.
/// * [appPackageInfo] returns the shared future to any number of listeners.
/// * A failing platform channel never propagates: the error is logged once and
///   a placeholder [PackageInfo] with an empty version is returned, so callers
///   can render "no version available" instead of crashing.
library;

import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:package_info_plus/package_info_plus.dart';

import 'package:anime_waifu/utils/app_logger.dart';

const String _kLogTag = 'AppInfoCache';

Future<PackageInfo>? _pending;

/// The memoised package information for this app run.
///
/// Never completes with an error — see [_fallbackInfo].
Future<PackageInfo> appPackageInfo() => _pending ??= _loadOnce();

/// Kicks off the lookup without awaiting it so the value is resolved during
/// startup instead of on the first frame that needs it. Safe to call more than
/// once; only the first call performs work.
void warmAppInfo() {
  unawaited(appPackageInfo());
}

/// Drops the memoised value. Intended for tests and for a hot restart of the
/// widget tree in debug tooling; production code never needs it.
@visibleForTesting
void resetAppInfoCacheForTesting() => _pending = null;

Future<PackageInfo> _loadOnce() async {
  try {
    return await PackageInfo.fromPlatform();
  } catch (e, st) {
    AppLogger.warn(
      _kLogTag,
      'PackageInfo.fromPlatform() failed; using placeholder metadata',
      e,
      st,
    );
    return _fallbackInfo();
  }
}

/// Placeholder used when the platform channel is unavailable (unit tests, headless
/// environments, an unsupported desktop target). The empty version lets callers
/// keep rendering their "version unknown" state instead of showing a bogus value.
PackageInfo _fallbackInfo() => PackageInfo(
      appName: 'Anime Waifu',
      packageName: 'anime_waifu',
      version: '',
      buildNumber: '',
    );