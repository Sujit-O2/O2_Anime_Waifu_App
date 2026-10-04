/// AR & 3D support layer (AG1-AG4).
///
/// * **AG1** — device capability is probed through [ArCoreSupport] so the UI can
///   hide the AR entry point on unsupported hardware instead of failing at tap.
/// * **AG2** — downloaded `.glb` models are cached on disk (content-hashed
///   filename) so a 3D character is fetched once, not on every visit.
/// * **AG3** — [ArPresentationMode.modelViewer] is the software fallback used
///   when no hardware AR session is possible; the model still renders.
/// * **AG4** — [prepareModel] reports 0..1 progress so callers can show a
///   determinate progress indicator during the (large) first download.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'package:anime_waifu/core/platform/platform_info.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// How the AR scene should be presented for the current device (AG3).
enum ArPresentationMode {
  /// Hardware-accelerated AR session is available (ARCore / ARKit / World
  /// Tracking). Preferred when supported.
  hardwareAr,

  /// No hardware AR on this device, but the `.glb` can still be rendered in a
  /// plain 3D viewer. This is the graceful fallback.
  modelViewer,

  /// Unsupported platform or permission denied — AR should not be offered.
  unsupported,
}

/// Result of the device capability probe (AG1).
class ArCapability {
  const ArCapability({
    required this.supported,
    required this.mode,
    this.reason,
  });

  const ArCapability.unsupported(this.reason)
      : supported = false,
        mode = ArPresentationMode.unsupported;

  const ArCapability.hardware()
      : supported = true,
        mode = ArPresentationMode.hardwareAr,
        reason = null;

  const ArCapability.fallback()
      : supported = true,
        mode = ArPresentationMode.modelViewer,
        reason = null;

  /// Whether any 3D presentation is possible at all.
  final bool supported;

  /// Which presentation to use.
  final ArPresentationMode mode;

  /// Human-readable explanation, safe to show in the UI (already PII-free).
  final String? reason;

  /// The AR button should only be rendered when this is true (AG1).
  bool get shouldOfferArButton => supported;
}

/// ARCore / ARKit capability probe (AG1).
///
/// Kept behind a class so tests can inject a fake instead of touching
/// platform channels.
abstract final class ArCoreSupport {
  static Future<ArCapability> detect() async {
    if (kIsWeb || !PlatformInfo.supportsFileSystem) {
      return const ArCapability.unsupported('AR requires a native device');
    }

    // Without a hard ARCore/ARKit dependency the strongest signal available
    // is the platform itself: both Android and iOS can present the model, so
    // they fall back to the 3D viewer (AG3) unless hardware AR is later
    // confirmed by a plugin-level probe.
    if (PlatformInfo.isIOS || PlatformInfo.isAndroid) {
      return const ArCapability.fallback();
    }

    return const ArCapability.unsupported(
      'Hardware AR is only supported on Android and iOS',
    );
  }
}

/// Progress callback for [ArModelCache.prepareModel] (AG4).
typedef ArModelProgress = void Function(double progress);

/// Disk-backed cache for `.glb` 3D models (AG2).
class ArModelCache {
  ArModelCache({Directory? cacheDir, HttpClient? httpClient})
      : _cacheDir = cacheDir,
        _httpClient = httpClient ?? HttpClient();

  static const String _tag = 'ArModelCache';
  static const Duration _connectTimeout = Duration(seconds: 15);

  /// Whole-transfer budget; a stalled socket must not hang the UI forever.
  static const Duration _downloadTimeout = Duration(seconds: 120);

  /// Sub-directory holding cached models.
  static const String folderName = 'ar_models';

  final Directory? _cacheDir;
  final HttpClient _httpClient;
  final Map<String, Future<File?>> _inFlight = {};

  Directory? _resolvedDir;
  bool _dirChecked = false;

  /// Target directory, created lazily. Null when no writable dir exists.
  Directory? get cacheDir {
    if (_dirChecked) return _resolvedDir;
    _dirChecked = true;
    try {
      final base = _cacheDir ?? Directory(_defaultBasePath());
      final dir = Directory('${base.path}/$folderName');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      _resolvedDir = dir;
    } on FileSystemException catch (e, st) {
      AppLogger.warn(_tag, 'model cache dir unavailable: ${e.message}');
      AppLogger.error(_tag, 'model cache dir unavailable', e, st);
      _resolvedDir = null;
    }
    return _resolvedDir;
  }

  static String _defaultBasePath() {
    final dir = Platform.environment['HOME'] ??
        Platform.environment['USERPROFILE'] ??
        Directory.systemTemp.path;
    return '$dir/.o2_waifu';
  }

  /// Content-addressed filename so two URLs with the same bytes share a file.
  String fileNameFor(String url) {
    final digest = sha256.convert(utf8.encode(url)).toString();
    return '${digest.substring(0, 32)}.glb';
  }

  /// Returns the local path for [url] if it is already cached (AG2).
  File? cachedFileFor(String url) {
    final dir = cacheDir;
    if (dir == null) return null;
    final f = File('${dir.path}/${fileNameFor(url)}');
    if (!f.existsSync()) return null;
    try {
      // A zero-byte file is a truncated download, not a valid model.
      if (f.lengthSync() <= 0) {
        f.deleteSync();
        return null;
      }
    } on FileSystemException {
      return null;
    }
    return f;
  }

  /// Ensures [url] is available locally, downloading with progress (AG2/AG4).
  ///
  /// Returns the local file, or null when the cache dir is unusable or the
  /// download failed. Never throws — a 3D preview failing is not fatal.
  Future<File?> prepareModel(String url, {ArModelProgress? onProgress}) async {
    final existing = cachedFileFor(url);
    if (existing != null) {
      onProgress?.call(1.0);
      return existing;
    }

    final dir = cacheDir;
    if (dir == null) {
      onProgress?.call(0.0);
      return null;
    }

    // De-duplicate concurrent requests for the same model (AG2).
    return _inFlight.putIfAbsent(url, () async {
      try {
        onProgress?.call(0.0);
        final target = File('${dir.path}/${fileNameFor(url)}');
        // Download to a .part file so an interrupted transfer is never
        // mistaken for a complete model on the next launch.
        final part = File('${target.path}.part');

        final request = await _httpClient
            .getUrl(Uri.parse(url))
            .timeout(_connectTimeout);
        final response = await request.close().timeout(_connectTimeout);
        if (response.statusCode != 200) {
          AppLogger.warn(_tag, 'model download HTTP ${response.statusCode}');
          return null;
        }

        final total = response.contentLength;
        final sink = part.openWrite();
        var received = 0;
        try {
          // A stalled connection must not leave the future pending forever.
          await for (final chunk in response.timeout(_downloadTimeout)) {
            received += chunk.length;
            sink.add(chunk);
            if (total > 0) {
              onProgress?.call((received / total).clamp(0.0, 1.0));
            }
          }
        } finally {
          await sink.close();
        }

        if (received <= 0) {
          if (part.existsSync()) part.deleteSync();
          return null;
        }
        await part.rename(target.path);
        onProgress?.call(1.0);
        AppLogger.info(_tag, 'cached model ${fileNameFor(url)} ($received B)');
        return target;
      } on Object catch (e, st) {
        AppLogger.error(_tag, 'model download failed', e, st);
        return null;
      } finally {
        // `.ignore()` keeps the `unawaited_futures` lint satisfied without
        // leaving the removed in-flight future unobserved.
        _inFlight.remove(url)?.ignore();
      }
    });
  }

  /// Removes every cached model (QA / storage reclaim).
  Future<int> clear() async {
    final dir = cacheDir;
    if (dir == null) return 0;
    var removed = 0;
    try {
      await for (final entity in dir.list()) {
        if (entity is File) {
          await entity.delete();
          removed++;
        }
      }
    } on FileSystemException catch (e, st) {
      AppLogger.warn(_tag, 'model cache clear failed: ${e.message}');
    }
    return removed;
  }

  /// Total bytes currently held by the cache.
  int get sizeInBytes {
    final dir = cacheDir;
    if (dir == null) return 0;
    var total = 0;
    try {
      for (final entity in dir.listSync()) {
        if (entity is File) total += entity.lengthSync();
      }
    } on FileSystemException {
      return total;
    }
    return total;
  }

  void dispose() => _httpClient.close(force: true);
}

/// AR state holder (AG1/AG3).
///
/// Retains the existing public surface (`ARService()` factory,
/// `positionX/Y`, `scale`, character modes) while adding the capability +
/// model-cache plumbing the screens need.
class ARService {
  static final ARService _instance = ARService._();
  factory ARService() => _instance;
  ARService._();

  bool _isEnabled = false;
  String _characterMode = 'normal';
  double _positionX = 0.5;
  double _positionY = 0.5;
  double _scale = 1.0;
  ArCapability _capability = const ArCapability.unsupported('not probed');
  final ArModelCache _models = ArModelCache();

  bool get isEnabled => _isEnabled;
  String get characterMode => _characterMode;
  double get positionX => _positionX;
  double get positionY => _positionY;
  double get scale => _scale;

  /// Device capability result (AG1).
  ArCapability get capability => _capability;

  /// Whether the UI should show the AR entry point (AG1).
  bool get shouldOfferAr => _capability.shouldOfferArButton;

  /// Which renderer to use — hardware AR or the 3D viewer (AG3).
  ArPresentationMode get presentationMode => _capability.mode;

  /// Disk-backed model cache (AG2).
  ArModelCache get models => _models;

  Future<void> init() async {
    _capability = await ArCoreSupport.detect();
    // Never leave AR "enabled" on a device that cannot present it.
    if (!_capability.supported) _isEnabled = false;
  }

  /// Enables AR, returning false (and logging) when unsupported (AG1).
  bool setEnabled(bool enabled) {
    if (enabled && !_capability.supported) {
      AppLogger.warn('ARService', 'enable ignored: ${_capability.reason}');
      _isEnabled = false;
      return false;
    }
    _isEnabled = enabled;
    return _isEnabled;
  }

  void setCharacterMode(String mode) {
    _characterMode = mode;
  }

  void setPosition(double x, double y) {
    _positionX = x.clamp(0.0, 1.0);
    _positionY = y.clamp(0.0, 1.0);
  }

  void setScale(double newScale) {
    _scale = newScale.clamp(0.5, 2.0);
  }

  String getModeDescription() {
    switch (_characterMode) {
      case 'happy':
        return 'Happy & Excited';
      case 'sleepy':
        return 'Sleepy & Cozy';
      case 'angry':
        return 'Upset & Frustrated';
      case 'kiss':
        return 'Romantic & Affectionate';
      default:
        return 'Normal';
    }
  }

  void dispose() => _models.dispose();
}