import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/storage/data_storage_persistence_coordinator.dart';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, visibleForTesting;
import 'package:anime_waifu/services/security/cloud_sync_policy.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cloud Settings Synchronization Service
/// Backup, restore, and sync settings across devices
class CloudSettingsSyncService {
  static final CloudSettingsSyncService _instance =
      CloudSettingsSyncService._internal();

  factory CloudSettingsSyncService() => _instance;
  CloudSettingsSyncService._internal();

  @visibleForTesting
  CloudSettingsSyncService.forTesting({
    required FirebaseFirestore firestore,
    required SharedPreferences preferences,
  }) {
    _db = firestore;
    _prefs = preferences;
  }

  late SharedPreferences _prefs;
  late FirebaseFirestore _db;
  bool _syncEnabled = false;
  DateTime? _lastSyncTime;
  DateTime? _lastBackupPayloadTimestamp;
  // final Map<String, dynamic> _cachedSettings = {};

  Future<void> initialize() async {
    try {
      _prefs = PrefsCache.instance;
      _db = FirebaseFirestore.instance;
      _syncEnabled = _prefs.getBool('cloud_sync_enabled') ?? false;
      _lastSyncTime = _getLastSyncTime();
      AppLogger.debug(
        'Cloud Settings Sync',
        'Initialized (Sync: $_syncEnabled)',
      );
    } catch (e) {
      AppLogger.debug('Cloud Settings Sync', 'Error: $e');
    }
  }

  // ===== SYNC MANAGEMENT =====
  Future<bool> enableCloudSync(String userId) async {
    try {
      _syncEnabled = true;
      await _prefs.setBool('cloud_sync_enabled', true);
      await _prefs.setString('cloud_sync_user_id', userId);

      // Perform initial full backup
      await backupSettingsToCloud(userId);

      AppLogger.debug('General', '✅ Cloud sync enabled for user: $userId');
      return true;
    } catch (e) {
      AppLogger.debug('Cloud Settings Sync', 'Enable error: $e');
      return false;
    }
  }

  Future<bool> disableCloudSync() async {
    try {
      _syncEnabled = false;
      await _prefs.setBool('cloud_sync_enabled', false);
      AppLogger.debug('General', '✅ Cloud sync disabled');
      return true;
    } catch (e) {
      AppLogger.debug('Cloud Settings Sync', 'Disable error: $e');
      return false;
    }
  }

  bool get isSyncEnabled => _syncEnabled;

  DateTime? get lastSyncTime => _lastSyncTime;

  // ===== BACKUP & RESTORE =====
  Future<void> backupSettingsToCloud(String userId) async {
    if (!_syncEnabled) return;

    try {
      final allSettings = _collectAllSettings();

      await _db.collection('user_settings_backup').doc(userId).set({
        'userId': userId,
        'settings': allSettings,
        'backupVersion': 1,
        'backupTimestamp': DateTime.now().toIso8601String(),
        'deviceInfo': {
          'platform': defaultTargetPlatform.toString(),
          'timestamp': DateTime.now().toIso8601String(),
        },
        'checksum': _calculateChecksum(allSettings),
      }, SetOptions(merge: true));

      final now = DateTime.now();
      _lastSyncTime = now;
      await _prefs.setString(
        'cloud_settings_last_backup',
        now.toIso8601String(),
      );

      AppLogger.debug('General', '✅ Settings backed up to cloud');
    } catch (e) {
      AppLogger.debug('Cloud Settings Sync', 'Backup error: $e');
    }
  }

  Future<Map<String, dynamic>?> restoreSettingsFromCloud(
    String userId, {
    bool backgroundSync = false,
  }) async {
    try {
      // Keep a value snapshot around the network read. If the user edits a
      // setting while Firestore is responding, a background refresh must not
      // replace that newer local value with the stale response.
      final localAtRequestStart = _collectAllSettings();
      final settings = await _readCloudBackup(userId);
      if (settings == null) return null;

      final settingsToApply = backgroundSync
          ? _backgroundSettingsThatAreStillSafe(
              localAtRequestStart,
              settings,
              _collectAllSettings(),
            )
          : settings;
      await _applySettings(settingsToApply);

      final now = DateTime.now();
      _lastSyncTime = now;
      await _prefs.setString(
        'cloud_settings_last_restore',
        now.toIso8601String(),
      );

      AppLogger.debug('General', '✅ Settings restored from cloud');
      return settings;
    } catch (e) {
      AppLogger.debug('Cloud Settings Sync', 'Restore error: $e');
      return null;
    }
  }

  // ===== SELECTIVE SYNC =====
  Future<void> syncSpecificSetting(
    String userId,
    String settingKey,
    dynamic value,
  ) async {
    if (!_syncEnabled) return;
    // AO17: refuse non-allowlisted / secret keys at the call site too.
    if (!CloudSyncPolicy.isSyncable(settingKey)) {
      AppLogger.warn('CloudSync', 'blocked non-allowlisted key: $settingKey');
      return;
    }

    try {
      await recordLocalSettingChange(settingKey);
      await _db.collection('user_settings_sync').doc(userId).set({
        'settings.$settingKey': value,
        'lastUpdate': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));

      AppLogger.debug('General', '✅ Setting synced: $settingKey');
    } catch (e) {
      AppLogger.debug('Cloud Settings Sync', 'Sync error: $e');
    }
  }

  /// Records an allowlisted local edit so a stale background backup cannot
  /// overwrite it, including after an app restart.
  Future<void> recordLocalSettingChange(
    String settingKey, {
    DateTime? timestamp,
  }) async {
    if (!CloudSyncPolicy.isSyncable(settingKey)) return;
    final changedAt = timestamp ?? DateTime.now();
    DataStoragePersistenceCoordinator.instance.recordUserAction(
      settingKey,
      changedAt,
    );
    try {
      await _prefs.setString(
        _localActionTimestampKey(settingKey),
        changedAt.toIso8601String(),
      );
    } catch (error) {
      AppLogger.debug(
        'Cloud Settings Sync',
        'Could not persist local edit time: $error',
      );
    }
  }

  Future<dynamic> fetchSyncedSetting(String userId, String settingKey) async {
    try {
      final doc = await _db.collection('user_settings_sync').doc(userId).get();
      if (!doc.exists) return null;

      final settings = doc['settings'] as Map<String, dynamic>;
      return settings[settingKey];
    } catch (e) {
      AppLogger.debug('Cloud Settings Sync', 'Fetch error: $e');
      return null;
    }
  }

  // ===== MULTI-DEVICE SYNC =====
  Future<List<SyncConflict>> detectConflicts(String userId) async {
    try {
      final localSettings = _collectAllSettings();
      // Conflict detection must be read-only. Calling restore here used to
      // overwrite local values before the user selected which copy to keep.
      final cloudSettings = await _readCloudBackup(userId);

      if (cloudSettings == null) return [];

      final conflicts = <SyncConflict>[];

      for (final key in localSettings.keys) {
        if (cloudSettings.containsKey(key) &&
            localSettings[key] != cloudSettings[key]) {
          conflicts.add(
            SyncConflict(
              key: key,
              localValue: localSettings[key],
              cloudValue: cloudSettings[key],
              timestamp: DateTime.now(),
            ),
          );
        }
      }

      return conflicts;
    } catch (e) {
      AppLogger.debug('Cloud Settings Sync', 'Conflict detection error: $e');
      return [];
    }
  }

  Future<void> resolveSyncConflict(
    String userId,
    SyncConflict conflict, {
    required bool useLocal,
  }) async {
    try {
      if (!CloudSyncPolicy.isSyncable(conflict.key)) {
        AppLogger.warn(
          'CloudSync',
          'blocked non-allowlisted conflict key: ${conflict.key}',
        );
        return;
      }
      final value = useLocal ? conflict.localValue : conflict.cloudValue;
      if (value is! bool &&
          value is! int &&
          value is! double &&
          value is! String) {
        AppLogger.warn(
          'CloudSync',
          'blocked unsupported conflict value for ${conflict.key}',
        );
        return;
      }

      if (useLocal) {
        await recordLocalSettingChange(conflict.key);
      }

      // Create the sync document when needed and update the nested setting.
      await _db.collection('user_settings_sync').doc(userId).set({
        'settings': {conflict.key: value},
        'lastUpdate': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));

      // Apply the selected value to the real preference key. The old
      // `setting_` prefix created shadow values the app never reads.
      final key = conflict.key;
      if (value is bool) {
        await _prefs.setBool(key, value);
      } else if (value is int) {
        await _prefs.setInt(key, value);
      } else if (value is String) {
        await _prefs.setString(key, value);
      } else if (value is double) {
        await _prefs.setDouble(key, value);
      }

      AppLogger.debug(
        'General',
        '✅ Conflict resolved: ${conflict.key} (using ${useLocal ? 'local' : 'cloud'})',
      );
    } catch (e) {
      AppLogger.debug('Cloud Settings Sync', 'Resolution error: $e');
    }
  }

  // ===== DEVICE MANAGEMENT =====
  Future<List<BackupDevice>> getLinkedDevices(String userId) async {
    try {
      final doc = await _db.collection('user_devices').doc(userId).get();
      if (!doc.exists) return [];

      final devices = (doc['devices'] as List<dynamic>? ?? [])
          .map((d) => BackupDevice.fromJson(d as Map<String, dynamic>))
          .toList();

      return devices;
    } catch (e) {
      AppLogger.debug('Cloud Settings Sync', 'Device fetch error: $e');
      return [];
    }
  }

  Future<void> registerDevice(String userId, String deviceName) async {
    try {
      final device = BackupDevice(
        deviceId: _generateDeviceId(),
        deviceName: deviceName,
        os: defaultTargetPlatform.toString(),
        lastSyncTime: DateTime.now(),
        isActive: true,
      );

      await _db
          .collection('user_devices')
          .doc(userId)
          .update({
            'devices': FieldValue.arrayUnion([device.toJson()]),
          })
          .catchError((_) async {
            await _db.collection('user_devices').doc(userId).set({
              'userId': userId,
              'devices': [device.toJson()],
            });
          });

      AppLogger.debug('General', '✅ Device registered: $deviceName');
    } catch (e) {
      AppLogger.debug('Cloud Settings Sync', 'Device registration error: $e');
    }
  }

  // ===== EXPORT & IMPORT =====
  Future<String> exportSettingsAsJson() async {
    try {
      final settings = _collectAllSettings();
      settings['exportedAt'] = DateTime.now().toIso8601String();
      settings['format'] = 'json';
      return jsonEncode(settings);
    } catch (e) {
      AppLogger.debug('Cloud Settings Sync', 'Export error: $e');
      return '{}';
    }
  }

  Future<bool> importSettingsFromJson(String jsonData) async {
    try {
      final settings = jsonDecode(jsonData) as Map<String, dynamic>;
      settings.remove('exportedAt');
      settings.remove('format');

      await _applySettings(settings);
      AppLogger.debug('General', '✅ Settings imported from JSON');
      return true;
    } catch (e) {
      AppLogger.debug('Cloud Settings Sync', 'Import error: $e');
      return false;
    }
  }

  // ===== INTERNAL HELPERS =====
  Future<Map<String, dynamic>?> _readCloudBackup(String userId) async {
    _lastBackupPayloadTimestamp = null;
    final doc = await _db.collection('user_settings_backup').doc(userId).get();
    if (!doc.exists) {
      AppLogger.debug('General', '⚠️ No backup found for user: $userId');
      return null;
    }
    final data = doc.data();
    _lastBackupPayloadTimestamp = DateTime.tryParse(
      data?['backupTimestamp']?.toString() ?? '',
    );
    final rawSettings = data?['settings'];
    if (rawSettings is! Map) {
      AppLogger.warn('CloudSync', 'settings backup has an invalid payload');
      return null;
    }
    final settings = Map<String, dynamic>.from(rawSettings);
    if (!_verifyChecksum(settings, data?['checksum'])) {
      AppLogger.debug(
        'General',
        '⚠️ Checksum mismatch - backup may be corrupted',
      );
      return null;
    }
    return CloudSyncPolicy.filter(settings);
  }

  Map<String, dynamic> _backgroundSettingsThatAreStillSafe(
    Map<String, dynamic> atRequestStart,
    Map<String, dynamic> remote,
    Map<String, dynamic> afterNetworkRead,
  ) {
    final coordinator = DataStoragePersistenceCoordinator.instance;
    final payloadTimestamp =
        _lastBackupPayloadTimestamp ?? DateTime.fromMillisecondsSinceEpoch(0);
    final allowed = <String, dynamic>{};

    for (final entry in remote.entries) {
      final key = entry.key;
      final changedDuringRead =
          atRequestStart.containsKey(key) !=
              afterNetworkRead.containsKey(key) ||
          atRequestStart[key] != afterNetworkRead[key];
      if (changedDuringRead) continue;

      final persistedChangeAt = DateTime.tryParse(
        _prefs.getString(_localActionTimestampKey(key)) ?? '',
      );
      if (persistedChangeAt != null) {
        coordinator.recordUserAction(key, persistedChangeAt);
      }
      if (!coordinator.canApplyBackgroundSync(
        entityId: key,
        syncPayloadTimestamp: payloadTimestamp,
      )) {
        continue;
      }
      allowed[key] = entry.value;
    }
    return allowed;
  }

  String _localActionTimestampKey(String settingKey) =>
      'cloud_sync_local_action_at_$settingKey';

  // Keys that must NEVER be backed up to cloud (sensitive data)
  static const _sensitiveKeyPatterns = [
    'dev_api_key',
    'dev_tts_api_key',
    'dev_brevo_api_key',
    'dev_wake_key',
    'app_lock',
    'pin',
    'vault',
    'secret_',
    'password',
    'token',
    'auth_',
    'firebase_',
    'api_key',
  ];

  Map<String, dynamic> _collectAllSettings() {
    final settings = <String, dynamic>{};

    // Collect preferences, excluding sensitive keys
    for (final key in _prefs.getKeys()) {
      if (key.startsWith('_internal_')) continue;
      if (_sensitiveKeyPatterns.any(
        (pattern) => key.toLowerCase().contains(pattern),
      ))
        continue;
      settings[key] = _prefs.get(key);
    }

    // AO15-AO18 + AO37: defense-in-depth allowlist on top of the denylist —
    // even if a sensitive pattern is missed or rules lapse, only explicitly
    // syncable keys leave the device. Health/usage/location never sync.
    return CloudSyncPolicy.filter(settings);
  }

  Future<void> _applySettings(Map<String, dynamic> settings) async {
    for (final entry in settings.entries) {
      if (entry.value is bool) {
        await _prefs.setBool(entry.key, entry.value);
      } else if (entry.value is int) {
        await _prefs.setInt(entry.key, entry.value);
      } else if (entry.value is double) {
        await _prefs.setDouble(entry.key, entry.value);
      } else if (entry.value is String) {
        await _prefs.setString(entry.key, entry.value);
      }
    }
  }

  String _calculateChecksum(Map<String, dynamic> data) {
    final json = jsonEncode(data);
    var hash = 0x811c9dc5;
    for (var i = 0; i < json.length; i++) {
      hash ^= json.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return '${hash.toRadixString(16)}_${json.length}';
  }

  bool _verifyChecksum(Map<String, dynamic> data, dynamic checksum) {
    return _calculateChecksum(data).toString() == checksum.toString();
  }

  DateTime? _getLastSyncTime() {
    final stored = _prefs.getString('cloud_settings_last_backup');
    if (stored != null) {
      return DateTime.tryParse(stored);
    }
    return null;
  }

  String _generateDeviceId() {
    return 'device_${DateTime.now().millisecondsSinceEpoch}';
  }
}

// ===== DATA MODELS =====

class SyncConflict {
  final String key;
  final dynamic localValue;
  final dynamic cloudValue;
  final DateTime timestamp;

  SyncConflict({
    required this.key,
    required this.localValue,
    required this.cloudValue,
    required this.timestamp,
  });
}

class BackupDevice {
  final String deviceId;
  final String deviceName;
  final String os;
  final DateTime lastSyncTime;
  final bool isActive;

  BackupDevice({
    required this.deviceId,
    required this.deviceName,
    required this.os,
    required this.lastSyncTime,
    required this.isActive,
  });

  Map<String, dynamic> toJson() => {
    'deviceId': deviceId,
    'deviceName': deviceName,
    'os': os,
    'lastSyncTime': lastSyncTime.toIso8601String(),
    'isActive': isActive,
  };

  factory BackupDevice.fromJson(Map<String, dynamic> json) => BackupDevice(
    deviceId: json['deviceId'],
    deviceName: json['deviceName'],
    os: json['os'],
    lastSyncTime: DateTime.parse(json['lastSyncTime']),
    isActive: json['isActive'],
  );
}
