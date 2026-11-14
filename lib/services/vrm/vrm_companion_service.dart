import 'dart:async';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Serves Flutter assets over a local HTTP server so that WebView's
/// fetch() / XMLHttpRequest can load them. GLTFLoader uses fetch() internally
/// and cannot load file:// URIs on Android WebView.
class VrmCompanionService {
  VrmCompanionService._();
  static final VrmCompanionService instance = VrmCompanionService._();

  static const int _port = 8095;
  /// documentRoot is the `assets/` folder so requests are:
  ///   /vrm/o2_waifu.vrm  → rootBundle key `assets/vrm/o2_waifu.vrm`
  ///   /web/three/three.min.js → `assets/web/three/three.min.js`
  static const String _documentRoot = 'assets';

  bool _started = false;
  Future<void>? _startFuture;

  /// Base URL of the local asset server (127.0.0.1 — never `localhost`/`::1`).
  String get baseUrl => 'http://127.0.0.1:$_port';

  Future<void> _ensureServerStarted() async {
    if (_started) return;
    // Memoize so concurrent overlay instances never race HttpServer.bind.
    final future = _startFuture ??= _startServer();
    try {
      await future;
    } catch (_) {
      if (identical(_startFuture, future)) {
        _startFuture = null;
      }
      rethrow;
    }
  }

  Future<void> _startServer() async {
    final server = InAppLocalhostServer(
      port: _port,
      documentRoot: _documentRoot,
      shared: true,
    );
    await server.start();
    _started = true;
    AppLogger.info('VrmService', 'Localhost server started on port $_port');
  }

  /// HTTP URL to the bundled VRM model.
  Future<String?> getVrmFileUri() async {
    try {
      await _ensureServerStarted();
      final uri = '$baseUrl/vrm/o2_waifu.vrm';
      AppLogger.info('VrmService', 'VRM URI: $uri');
      return uri;
    } catch (e, st) {
      AppLogger.error('VrmService', 'Failed to start localhost server', e, st);
      return null;
    }
  }

  /// HTTP URL for a web asset under `assets/web/...` (e.g. `three/three.min.js`).
  Future<String?> getWebAssetUri(String relativePathUnderWeb) async {
    try {
      await _ensureServerStarted();
      return '$baseUrl/web/$relativePathUnderWeb';
    } catch (_) {
      return null;
    }
  }

  bool get isCached => _started;
  String? get cachedPath => _started ? '$baseUrl/vrm/o2_waifu.vrm' : null;
}
