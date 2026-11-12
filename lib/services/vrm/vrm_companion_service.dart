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
  static const String _vrmAssetPath = 'assets/vrm/o2_waifu.vrm';

  InAppLocalhostServer? _server;
  bool _started = false;

  Future<void> _ensureServerStarted() async {
    if (_started) return;
    _server = InAppLocalhostServer(port: _port);
    await _server!.start();
    _started = true;
    AppLogger.info('VrmService', 'Localhost server started on port $_port');
  }

  /// Returns an HTTP URL to the VRM file served from the local asset server.
  /// fetch() works with http:// on Android WebView.
  Future<String?> getVrmFileUri() async {
    try {
      await _ensureServerStarted();
      const uri = 'http://localhost:$_port/$_vrmAssetPath';
      AppLogger.info('VrmService', 'VRM URI: $uri');
      return uri;
    } catch (e, st) {
      AppLogger.error('VrmService', 'Failed to start localhost server', e, st);
      return null;
    }
  }

  bool get isCached => _started;
  String? get cachedPath =>
      _started ? 'http://localhost:$_port/$_vrmAssetPath' : null;
}
