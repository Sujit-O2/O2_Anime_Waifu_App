import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Content style variant for home widgets (LAUNCH-007).
enum WidgetContentStyle {
  compact,
  standard,
  hero,
}

/// Configuration for an individual home-screen widget instance (LAUNCH-007).
class WidgetInstanceConfig {
  final int widgetId;
  final String characterId;
  final WidgetContentStyle style;
  final bool previewPrivacyEnabled;
  final String quoteCategory;
  final DateTime updatedAt;

  const WidgetInstanceConfig({
    required this.widgetId,
    this.characterId = 'zero_two',
    this.style = WidgetContentStyle.standard,
    this.previewPrivacyEnabled = false,
    this.quoteCategory = 'daily',
    required this.updatedAt,
  });

  WidgetInstanceConfig copyWith({
    String? characterId,
    WidgetContentStyle? style,
    bool? previewPrivacyEnabled,
    String? quoteCategory,
  }) {
    return WidgetInstanceConfig(
      widgetId: widgetId,
      characterId: characterId ?? this.characterId,
      style: style ?? this.style,
      previewPrivacyEnabled: previewPrivacyEnabled ?? this.previewPrivacyEnabled,
      quoteCategory: quoteCategory ?? this.quoteCategory,
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'widgetId': widgetId,
        'characterId': characterId,
        'style': style.name,
        'previewPrivacyEnabled': previewPrivacyEnabled,
        'quoteCategory': quoteCategory,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory WidgetInstanceConfig.fromJson(Map<String, dynamic> json) => WidgetInstanceConfig(
        widgetId: json['widgetId'] as int,
        characterId: json['characterId'] as String? ?? 'zero_two',
        style: WidgetContentStyle.values.firstWhere(
          (s) => s.name == json['style'],
          orElse: () => WidgetContentStyle.standard,
        ),
        previewPrivacyEnabled: json['previewPrivacyEnabled'] as bool? ?? false,
        quoteCategory: json['quoteCategory'] as String? ?? 'daily',
        updatedAt: json['updatedAt'] != null
            ? DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now()
            : DateTime.now(),
      );
}

/// LAUNCH-006, LAUNCH-007, LAUNCH-008: Manages active widget configurations,
/// pruning removed widgets and preserving settings across restores/updates.
class WidgetConfigManager {
  static final WidgetConfigManager instance = WidgetConfigManager();

  static const int schemaVersion = 1;
  final Map<int, WidgetInstanceConfig> _configs = {};

  int get registeredWidgetCount => _configs.length;
  List<WidgetInstanceConfig> get allConfigs => _configs.values.toList();

  /// Gets configuration for [widgetId], or creates default if not yet configured.
  WidgetInstanceConfig getConfig(int widgetId) {
    return _configs[widgetId] ??
        WidgetInstanceConfig(
          widgetId: widgetId,
          updatedAt: DateTime.now(),
        );
  }

  /// Saves or updates config for [widgetId] (LAUNCH-007).
  void saveConfig(WidgetInstanceConfig config) {
    _configs[config.widgetId] = config;
    AppLogger.info('WidgetConfigManager', 'Saved widget configuration for ID ${config.widgetId}');
  }

  /// Removes widget configuration when widget is uninstalled from launcher (LAUNCH-006).
  void onWidgetRemoved(int widgetId) {
    final removed = _configs.remove(widgetId);
    if (removed != null) {
      AppLogger.info('WidgetConfigManager', 'Cleaned up stale configuration for removed widget ID $widgetId');
    }
  }

  /// Reconciles active widget IDs reported by the platform against stored configs (LAUNCH-006).
  void reconcileActiveWidgets(Set<int> activeWidgetIds) {
    final staleIds = _configs.keys.where((id) => !activeWidgetIds.contains(id)).toList();
    for (final id in staleIds) {
      _configs.remove(id);
    }
    if (staleIds.isNotEmpty) {
      AppLogger.info('WidgetConfigManager', 'Pruned ${staleIds.length} stale widget configurations: $staleIds');
    }
  }

  /// Exports backup string for persistence across app updates / backup restore (LAUNCH-008).
  String exportBackupPayload() {
    return jsonEncode({
      'version': schemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'widgets': _configs.values.map((c) => c.toJson()).toList(),
    });
  }

  /// Restores widget configurations from backup payload (LAUNCH-008).
  bool restoreFromBackup(String jsonString) {
    try {
      final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
      final list = decoded['widgets'] as List<dynamic>? ?? [];
      for (final item in list) {
        final cfg = WidgetInstanceConfig.fromJson(item as Map<String, dynamic>);
        _configs[cfg.widgetId] = cfg;
      }
      AppLogger.info('WidgetConfigManager', 'Successfully restored ${_configs.length} widget configurations.');
      return true;
    } catch (e, st) {
      AppLogger.error('WidgetConfigManager', 'Failed to restore widget backup payload', e, st);
      return false;
    }
  }

  @visibleForTesting
  void reset() {
    _configs.clear();
  }
}
