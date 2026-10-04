// lib/core/platform/platform_utils.dart
// AL32 — Abstracts dart:io platform checks behind an interface for eventual
//          Web compilation compatibility.
//
// dart:io is not available on Flutter Web. Use these helpers instead of
// calling Platform.isAndroid directly.

import 'package:flutter/foundation.dart';

/// Platform detection utilities that work on all Flutter targets including Web.
///
/// Usage:
///   if (PlatformUtils.isAndroid) { … }
///   if (PlatformUtils.isMobile) { … }
abstract class PlatformUtils {
  PlatformUtils._();

  /// [true] on Android.
  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// [true] on iOS.
  static bool get isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// [true] on Linux.
  static bool get isLinux =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

  /// [true] on macOS.
  static bool get isMacOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  /// [true] on Windows.
  static bool get isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  /// [true] when running in a web browser.
  static bool get isWeb => kIsWeb;

  /// [true] on Android or iOS.
  static bool get isMobile => isAndroid || isIOS;

  /// [true] on Linux, macOS, or Windows.
  static bool get isDesktop => isLinux || isMacOS || isWindows;

  /// [true] in debug mode.
  static bool get isDebug => kDebugMode;

  /// [true] in release mode.
  static bool get isRelease => kReleaseMode;

  /// [true] in profile mode.
  static bool get isProfile => kProfileMode;

  /// Returns a human-readable platform name.
  static String get name {
    if (isWeb) return 'Web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android';
      case TargetPlatform.iOS:
        return 'iOS';
      case TargetPlatform.linux:
        return 'Linux';
      case TargetPlatform.macOS:
        return 'macOS';
      case TargetPlatform.windows:
        return 'Windows';
      case TargetPlatform.fuchsia:
        return 'Fuchsia';
    }
  }

  /// Returns [true] if the device supports vibration/haptics.
  ///
  /// Web and desktop platforms do not support haptic feedback.
  static bool get supportsHaptics => isMobile;

  /// Returns [true] if the device supports file system access via dart:io paths.
  ///
  /// Web uses different APIs (browser storage) — this flag guards dart:io usage.
  static bool get supportsFileSystem => !isWeb;

  /// Returns [true] if platform supports background foreground services.
  static bool get supportsForegroundService => isAndroid;
}
