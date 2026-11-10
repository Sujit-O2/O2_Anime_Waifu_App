import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:anime_waifu/utils/app_logger.dart';

class VrmCompanionService {
  VrmCompanionService._();
  static final VrmCompanionService instance = VrmCompanionService._();

  static const String _assetPath = 'assets/vrm/o2_waifu.vrm';
  String? _cachedPath;
  bool _copying = false;

  /// Returns a file:// URI string to the VRM file in app cache.
  /// Copies from assets on first call (lazy, one-time).
  Future<String?> getVrmFileUri() async {
    if (_cachedPath != null && await File(_cachedPath!).exists()) {
      return 'file://$_cachedPath';
    }
    final expectedPath = await _expectedOutputPath();
    if (expectedPath != null) {
      final existing = File(expectedPath);
      if (await existing.exists() && await existing.length() > 1024) {
        _cachedPath = expectedPath;
        return 'file://$_cachedPath';
      }
    }
    if (_copying) {
      // Wait for in-progress copy
      while (_copying) {
        await Future.delayed(const Duration(milliseconds: 100));
      }
      if (_cachedPath != null && await File(_cachedPath!).exists()) {
        return 'file://$_cachedPath';
      }
      return null;
    }
    _copying = true;
    try {
      final data = await rootBundle.load(_assetPath);
      final dir = await getApplicationSupportDirectory();
      final outPath = '${dir.path}/o2_waifu.vrm';
      final file = File(outPath);
      await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
      _cachedPath = outPath;
      AppLogger.info('VrmService', 'VRM copied to $outPath');
      return 'file://$_cachedPath';
    } catch (e, st) {
      AppLogger.error('VrmService', 'Failed to copy VRM', e, st);
      return null;
    } finally {
      _copying = false;
    }
  }

  Future<String?> _expectedOutputPath() async {
    try {
      final dir = await getApplicationSupportDirectory();
      return '${dir.path}/o2_waifu.vrm';
    } catch (e) {
      return null;
    }
  }

  bool get isCached => _cachedPath != null;
  String? get cachedPath => _cachedPath;
}
