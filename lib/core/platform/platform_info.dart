/// AL32 — Web-safe platform abstraction over `dart:io`.
///
/// `dart:io` (`Platform`, `File`, `Directory`) does not compile to Web.
/// All OS checks go through [PlatformInfo], which is implemented on top of
/// Flutter's [defaultTargetPlatform] (web-safe) instead of `dart:io`'s
/// `Platform` (not web-safe). Call sites must never import `dart:io`
/// for OS detection.
library;

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Web-safe platform queries replacing direct `dart:io Platform` use (AL32).
abstract final class PlatformInfo {
  /// True on Android. Always false on Web.
  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// True on iOS. Always false on Web.
  static bool get isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// True when running as Web — file-system features are unavailable.
  static bool get isWeb => kIsWeb;

  /// True when local file access is supported (non-Web).
  static bool get supportsFileSystem => !kIsWeb;

  /// True on desktop (Linux/macOS/Windows). Always false on Web.
  static bool get isDesktop =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows);
}
