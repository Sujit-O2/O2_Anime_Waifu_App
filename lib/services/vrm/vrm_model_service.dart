import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// VRM Model Service - Manages VRM model loading and caching
class VrmModelService {
  VrmModelService._();
  static final VrmModelService instance = VrmModelService._();

  static const String _tag = 'VrmModelService';

  // Bundled model
  static const String _bundledModelAsset = 'assets/vrm/o2_waifu.vrm';
  String? _bundledModelPath;

  // Custom model cache
  final Map<String, String> _customModelCache = {};

  /// Initialize - copies bundled model to cache directory
  Future<void> initialize() async {
    try {
      final dir = await getApplicationSupportDirectory();
      final outPath = '${dir.path}/o2_waifu.vrm';
      final existing = File(outPath);
      if (await existing.exists() && await existing.length() > 1024) {
        _bundledModelPath = outPath;
        AppLogger.info(_tag, 'Bundled VRM model already cached');
        return;
      }
      _bundledModelPath = await _copyBundledModel();
      AppLogger.info(_tag, 'Bundled VRM model initialized');
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to initialize bundled model', e, st);
    }
  }

  /// Get bundled model path
  Future<String?> getBundledModelPath() async {
    if (_bundledModelPath != null && await File(_bundledModelPath!).exists()) {
      return _bundledModelPath;
    }
    try {
      _bundledModelPath = await _copyBundledModel();
      return _bundledModelPath;
    } catch (e) {
      return null;
    }
  }

  /// Copy bundled model from assets to app cache
  Future<String> _copyBundledModel() async {
    final data = await rootBundle.load(_bundledModelAsset);
    final dir = await getApplicationSupportDirectory();
    final outPath = '${dir.path}/o2_waifu.vrm';
    final file = File(outPath);
    await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
    return outPath;
  }

  /// Check if custom model exists at path
  Future<bool> hasCustomModel(String path) async {
    try {
      final file = File(path);
      return await file.exists();
    } catch (e) {
      return false;
    }
  }

  /// Get custom model path from cache or copy
  Future<String?> getCustomModelPath(String sourcePath) async {
    if (_customModelCache.containsKey(sourcePath)) {
      final cachedPath = _customModelCache[sourcePath];
      if (cachedPath != null && await File(cachedPath).exists()) {
        return cachedPath;
      }
    }
    
    try {
      final file = File(sourcePath);
      if (!await file.exists()) return null;
      
      final dir = await getApplicationSupportDirectory();
      final fileName = sourcePath.split('/').last;
      final outPath = '${dir.path}/custom_$fileName';
      await file.copy(outPath);
      _customModelCache[sourcePath] = outPath;
      return outPath;
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to copy custom model', e, st);
      return null;
    }
  }

  /// Get available VRM models
  Future<List<VrmModelInfo>> getAvailableModels() async {
    final models = <VrmModelInfo>[];
    
    // Bundled model
    final bundledPath = await getBundledModelPath();
    if (bundledPath != null) {
      models.add(VrmModelInfo(
        id: 'bundled',
        name: 'O2 Waifu',
        path: bundledPath,
        isBundled: true,
      ));
    }

    // Add custom models from cache
    for (final entry in _customModelCache.entries) {
      final path = entry.value;
      if (await File(path).exists()) {
        models.add(VrmModelInfo(
          id: path,
          name: path.split('/').last.replaceAll('custom_', '').replaceAll('.vrm', ''),
          path: path,
          isBundled: false,
        ));
      }
    }

    return models;
  }

  /// Clear custom model cache
  Future<void> clearCustomModels() async {
    for (final path in _customModelCache.values) {
      try {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (e) {
        AppLogger.error(_tag, 'Failed to delete cached model', e);
      }
    }
    _customModelCache.clear();
  }

  /// Remove specific custom model
  Future<bool> removeCustomModel(String sourcePath) async {
    if (!_customModelCache.containsKey(sourcePath)) return false;
    
    final cachedPath = _customModelCache[sourcePath];
    if (cachedPath == null) return false;
    
    try {
      final file = File(cachedPath);
      if (await file.exists()) {
        await file.delete();
      }
      _customModelCache.remove(sourcePath);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get default model (bundled)
  Future<String?> getDefaultModelPath() => getBundledModelPath();
}

/// VRM Model information
class VrmModelInfo {
  final String id;
  final String name;
  final String path;
  final bool isBundled;

  VrmModelInfo({
    required this.id,
    required this.name,
    required this.path,
    this.isBundled = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'path': path,
    'isBundled': isBundled,
  };

  factory VrmModelInfo.fromJson(Map<String, dynamic> json) {
    return VrmModelInfo(
      id: json['id'] as String,
      name: json['name'] as String,
      path: json['path'] as String,
      isBundled: json['isBundled'] as bool? ?? false,
    );
  }
}
