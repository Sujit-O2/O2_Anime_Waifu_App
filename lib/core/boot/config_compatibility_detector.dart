import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// BOOT-014: Documented feature flag definition with safe defaults and descriptions.
class FeatureFlagDefinition<T> {
  final String key;
  final T defaultValue;
  final String description;
  final String fallbackRationale;

  const FeatureFlagDefinition({
    required this.key,
    required this.defaultValue,
    required this.description,
    required this.fallbackRationale,
  });
}

/// Catalog of all feature flags with documented offline defaults.
class FeatureFlagRegistry {
  static const enableVoiceSynthesis = FeatureFlagDefinition<bool>(
    key: 'enable_voice_synthesis',
    defaultValue: true,
    description: 'Enables elevenlabs or edge TTS for voice replies.',
    fallbackRationale: 'Default to true so core character voice interaction is available offline/cached.',
  );

  static const enableCloudSync = FeatureFlagDefinition<bool>(
    key: 'enable_cloud_sync',
    defaultValue: false,
    description: 'Synchronizes conversation and profile data to Firebase/backend.',
    fallbackRationale: 'Default to false when remote config is unreachable to prevent sync failures.',
  );

  static const enableHighQualityMedia = FeatureFlagDefinition<bool>(
    key: 'enable_high_quality_media',
    defaultValue: false,
    description: 'Preloads HD images and animations instead of optimized standard variants.',
    fallbackRationale: 'Default to false to conserve bandwidth and prevent memory pressure.',
  );

  static const offlineOnlyMode = FeatureFlagDefinition<bool>(
    key: 'offline_only_mode',
    defaultValue: false,
    description: 'Forces all operations to run strictly on-device without remote calls.',
    fallbackRationale: 'Default to false so standard network features can initialize unless configured.',
  );

  static const maxConcurrentDownloads = FeatureFlagDefinition<int>(
    key: 'max_concurrent_downloads',
    defaultValue: 2,
    description: 'Upper bound on concurrent media asset download requests.',
    fallbackRationale: 'Safe default of 2 avoids saturating cellular connections and thread pools.',
  );

  static const cacheRetentionDays = FeatureFlagDefinition<int>(
    key: 'cache_retention_days',
    defaultValue: 14,
    description: 'Number of days to retain cached media assets before LRU eviction.',
    fallbackRationale: 'Safe standard duration balancing disk storage vs repeated downloads.',
  );

  static const allFlags = <FeatureFlagDefinition>[
    enableVoiceSynthesis,
    enableCloudSync,
    enableHighQualityMedia,
    offlineOnlyMode,
    maxConcurrentDownloads,
    cacheRetentionDays,
  ];

  /// Resolves flag value from remote values map, falling back to documented default.
  static T resolve<T>(FeatureFlagDefinition<T> definition, Map<String, dynamic>? remoteValues) {
    if (remoteValues == null || !remoteValues.containsKey(definition.key)) {
      return definition.defaultValue;
    }
    final raw = remoteValues[definition.key];
    if (raw is T) return raw;
    return definition.defaultValue;
  }
}

/// Description of an incompatible configuration conflict.
class ConfigConflict {
  final String ruleName;
  final String description;
  final Map<String, dynamic> conflictingValues;
  final String resolutionApplied;

  const ConfigConflict({
    required this.ruleName,
    required this.description,
    required this.conflictingValues,
    required this.resolutionApplied,
  });

  @override
  String toString() => 'ConfigConflict($ruleName: $description -> Resolved: $resolutionApplied)';
}

/// BOOT-013: Detects unsupported configuration combinations and provides safe resolutions.
class ConfigCompatibilityDetector {
  /// Analyzes runtime configuration flags and device characteristics,
  /// detecting conflicts and producing sanitized config values.
  static ConfigCompatibilityResult evaluate({
    required Map<String, dynamic> activeConfig,
    bool isLowMemoryDevice = false,
    bool isNetworkConnected = true,
    bool isAnonymousUser = false,
  }) {
    final conflicts = <ConfigConflict>[];
    final sanitized = Map<String, dynamic>.from(activeConfig);

    // Rule 1: Offline Mode vs Cloud Sync
    final isOffline = sanitized['offline_only_mode'] == true || !isNetworkConnected;
    final isCloudSync = sanitized['enable_cloud_sync'] == true;
    if (isOffline && isCloudSync) {
      conflicts.add(const ConfigConflict(
        ruleName: 'offline_cloud_sync_mismatch',
        description: 'Cloud sync was requested while operating in offline mode.',
        conflictingValues: {'offline_only_mode': true, 'enable_cloud_sync': true},
        resolutionApplied: 'Disabled enable_cloud_sync to avoid connection timeouts.',
      ));
      sanitized['enable_cloud_sync'] = false;
    }

    // Rule 2: Low-memory device vs HD Media preloading
    final isHighQualityMedia = sanitized['enable_high_quality_media'] == true;
    if (isLowMemoryDevice && isHighQualityMedia) {
      conflicts.add(const ConfigConflict(
        ruleName: 'low_memory_hd_media_conflict',
        description: 'High quality media requested on low memory device profile.',
        conflictingValues: {'isLowMemoryDevice': true, 'enable_high_quality_media': true},
        resolutionApplied: 'Downgraded enable_high_quality_media to false to prevent OOM crashes.',
      ));
      sanitized['enable_high_quality_media'] = false;
    }

    // Rule 3: Anonymous auth vs Cloud Backup
    final isBackupEnabled = sanitized['enable_remote_backup'] == true;
    if (isAnonymousUser && isBackupEnabled) {
      conflicts.add(const ConfigConflict(
        ruleName: 'anonymous_remote_backup_conflict',
        description: 'Remote backup is not supported for unauthenticated/guest accounts.',
        conflictingValues: {'isAnonymousUser': true, 'enable_remote_backup': true},
        resolutionApplied: 'Disabled enable_remote_backup until user links an identity.',
      ));
      sanitized['enable_remote_backup'] = false;
    }

    // Rule 4: Download concurrency bounds
    final maxDownloads = sanitized['max_concurrent_downloads'] as int? ?? 2;
    if (maxDownloads < 1 || maxDownloads > 8) {
      conflicts.add(ConfigConflict(
        ruleName: 'invalid_concurrent_downloads',
        description: 'max_concurrent_downloads ($maxDownloads) out of safe bounds (1-8).',
        conflictingValues: {'max_concurrent_downloads': maxDownloads},
        resolutionApplied: 'Clamped max_concurrent_downloads to safe bounds.',
      ));
      sanitized['max_concurrent_downloads'] = maxDownloads.clamp(1, 8);
    }

    if (conflicts.isNotEmpty) {
      AppLogger.warn('ConfigCompatibility', 'Detected ${conflicts.length} configuration conflicts:\n'
          '${conflicts.map((c) => c.toString()).join('\n')}');
    }

    return ConfigCompatibilityResult(
      isValid: conflicts.isEmpty,
      conflicts: conflicts,
      sanitizedConfig: sanitized,
    );
  }
}

/// Result of evaluating configuration compatibility.
class ConfigCompatibilityResult {
  final bool isValid;
  final List<ConfigConflict> conflicts;
  final Map<String, dynamic> sanitizedConfig;

  const ConfigCompatibilityResult({
    required this.isValid,
    required this.conflicts,
    required this.sanitizedConfig,
  });

  T get<T>(FeatureFlagDefinition<T> def) {
    if (sanitizedConfig.containsKey(def.key)) {
      final val = sanitizedConfig[def.key];
      if (val is T) return val;
    }
    return def.defaultValue;
  }
}
