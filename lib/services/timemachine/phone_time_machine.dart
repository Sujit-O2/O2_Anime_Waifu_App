import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/security/permission_request_queue.dart';
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

// ─────────────────────────────────────────────────────────────────────────────
// WorkManager constants
// ─────────────────────────────────────────────────────────────────────────────

const String _kTimeMachineTaskName = 'phoneTimeMachineDaily';
const String _kTimeMachineUniqueName = 'phone-time-machine-daily-2am';
const String _kSnapshotsDir = 'timemachine_snapshots';
const int _kMaxSnapshots = 30;
const String _kPrefsLastSnapshotId = 'timemachine_last_snapshot_id';
const String _kPrefsLastHash = 'timemachine_last_hash';
const String _kPrefsLastSnapshotMs = 'timemachine_last_snapshot_ms';

// ─────────────────────────────────────────────────────────────────────────────
// Platform channel — mirrors Android: PackageManager / StatFs / MediaStore / AppOps
// ─────────────────────────────────────────────────────────────────────────────

const MethodChannel _kChannel = MethodChannel('com.o2waifu/phone_time_machine');

// ─────────────────────────────────────────────────────────────────────────────
// Background dispatcher (WorkManager isolate)
// ─────────────────────────────────────────────────────────────────────────────

@pragma('vm:entry-point')
void timeMachineCallbackDispatcher() {
  Workmanager().executeTask((
    String task,
    Map<String, dynamic>? inputData,
  ) async {
    if (task != _kTimeMachineTaskName) return true;
    try {
      // Background isolate has no PrefsCache binding — use SharedPreferences directly.
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final Directory dir = await _resolveSnapshotDir();
      final Map<String, dynamic> state = await _collectDeviceStateRaw();
      final String jsonStr = jsonEncode(state);
      final String hash = sha256.convert(utf8.encode(jsonStr)).toString();
      final String? prevHash = prefs.getString(_kPrefsLastHash);
      final bool changed = prevHash == null || prevHash != hash;

      final String fileName =
          'snapshot_${DateTime.now().millisecondsSinceEpoch}.json';
      final Map<String, dynamic> envelope = <String, dynamic>{
        'id': p.basenameWithoutExtension(fileName),
        'timestamp': DateTime.now().toIso8601String(),
        'hash': hash,
        'prevHash': prevHash,
        'changed': changed,
        'data': state,
      };
      final File file = File(p.join(dir.path, fileName));
      await file.writeAsString(jsonEncode(envelope), flush: true);
      await prefs.setString(_kPrefsLastHash, hash);
      await prefs.setString(_kPrefsLastSnapshotId, envelope['id'] as String);
      await prefs.setInt(
        _kPrefsLastSnapshotMs,
        DateTime.now().millisecondsSinceEpoch,
      );
      await _pruneSnapshotsStatic(dir);
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[PhoneTimeMachine bg] snapshot $fileName hash=$hash changed=$changed',
        );
      return true;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[PhoneTimeMachine bg] failed: $e');
      return false;
    }
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Isolate helpers — MUST be top-level for compute()
// ─────────────────────────────────────────────────────────────────────────────

/// Payload for [_deepDiffIsolate].
/// Using a plain map so it is transferable across isolates.
Map<String, dynamic> _deepDiffIsolate(Map<String, dynamic> args) {
  final Map<String, dynamic> prev = (args['prev'] as Map<dynamic, dynamic>)
      .cast<String, dynamic>();
  final Map<String, dynamic> curr = (args['curr'] as Map<dynamic, dynamic>)
      .cast<String, dynamic>();
  return _deepDiffSync(prev, curr);
}

Map<String, dynamic> _deepDiffSync(
  Map<String, dynamic> prev,
  Map<String, dynamic> curr,
) {
  // Unwrap envelope if needed — snapshots are {..., data: {...}}.
  final Map<String, dynamic> prevData =
      prev.containsKey('data') && prev['data'] is Map
      ? (prev['data'] as Map<dynamic, dynamic>).cast<String, dynamic>()
      : prev;
  final Map<String, dynamic> currData =
      curr.containsKey('data') && curr['data'] is Map
      ? (curr['data'] as Map<dynamic, dynamic>).cast<String, dynamic>()
      : curr;

  final List<dynamic> prevApps = (prevData['apps'] as List?) ?? <dynamic>[];
  final List<dynamic> currApps = (currData['apps'] as List?) ?? <dynamic>[];

  String appKey(dynamic e) {
    if (e is Map && e['package'] is String) return e['package'] as String;
    return e.toString();
  }

  final Set<String> prevSet = prevApps.map(appKey).toSet();
  final Set<String> currSet = currApps.map(appKey).toSet();

  final List<String> added = currSet.difference(prevSet).toList()..sort();
  final List<String> removed = prevSet.difference(currSet).toList()..sort();

  // Storage delta — StatFs
  final Map<String, dynamic> prevStorage =
      (prevData['storage'] as Map?)?.cast<String, dynamic>() ??
      <String, dynamic>{};
  final Map<String, dynamic> currStorage =
      (currData['storage'] as Map?)?.cast<String, dynamic>() ??
      <String, dynamic>{};
  final int prevFree = (prevStorage['availableBytes'] as num?)?.toInt() ?? 0;
  final int currFree = (currStorage['availableBytes'] as num?)?.toInt() ?? 0;
  final int prevTotal = (prevStorage['totalBytes'] as num?)?.toInt() ?? 0;
  final int currTotal = (currStorage['totalBytes'] as num?)?.toInt() ?? 0;
  final Map<String, dynamic> storageDelta = <String, dynamic>{
    'availableBytesDelta': currFree - prevFree,
    'totalBytesDelta': currTotal - prevTotal,
    'prevAvailable': prevFree,
    'currAvailable': currFree,
    'prevTotal': prevTotal,
    'currTotal': currTotal,
  };

  // Media delta — MediaStore
  final Map<String, dynamic> prevMedia =
      (prevData['media'] as Map?)?.cast<String, dynamic>() ??
      <String, dynamic>{};
  final Map<String, dynamic> currMedia =
      (currData['media'] as Map?)?.cast<String, dynamic>() ??
      <String, dynamic>{};
  final int prevCount = (prevMedia['fileCount'] as num?)?.toInt() ?? 0;
  final int currCount = (currMedia['fileCount'] as num?)?.toInt() ?? 0;
  final int prevSize = (prevMedia['totalSizeBytes'] as num?)?.toInt() ?? 0;
  final int currSize = (currMedia['totalSizeBytes'] as num?)?.toInt() ?? 0;
  final Map<String, dynamic> mediaDelta = <String, dynamic>{
    'fileCountDelta': currCount - prevCount,
    'totalSizeDelta': currSize - prevSize,
    'prevCount': prevCount,
    'currCount': currCount,
  };

  // Perm delta — AppOpsManager
  final Map<String, dynamic> prevPerms =
      (prevData['perms'] as Map?)?.cast<String, dynamic>() ??
      <String, dynamic>{};
  final Map<String, dynamic> currPerms =
      (currData['perms'] as Map?)?.cast<String, dynamic>() ??
      <String, dynamic>{};
  final Map<String, dynamic> permDelta = <String, dynamic>{};
  final Set<String> allPermPkgs = <String>{
    ...prevPerms.keys,
    ...currPerms.keys,
  };
  for (final String pkg in allPermPkgs) {
    final List<String> prevList =
        ((prevPerms[pkg] as List?) ?? <dynamic>[])
            .map((e) => e.toString())
            .toList()
          ..sort();
    final List<String> currList =
        ((currPerms[pkg] as List?) ?? <dynamic>[])
            .map((e) => e.toString())
            .toList()
          ..sort();
    final Set<String> pSet = prevList.toSet();
    final Set<String> cSet = currList.toSet();
    final List<String> granted = cSet.difference(pSet).toList();
    final List<String> revoked = pSet.difference(cSet).toList();
    if (granted.isNotEmpty || revoked.isNotEmpty) {
      permDelta[pkg] = <String, dynamic>{
        'granted': granted,
        'revoked': revoked,
      };
    }
  }
  // Packages added/removed already captured; surface perm changes for new installs too.
  for (final String pkg in added) {
    if (!permDelta.containsKey(pkg) && currPerms[pkg] != null) {
      permDelta[pkg] = <String, dynamic>{
        'granted': ((currPerms[pkg] as List).map((e) => e.toString()).toList()),
        'revoked': <String>[],
        'note': 'new_package',
      };
    }
  }

  // Generic deep key diff (top-level keys beyond the 4 pillars)
  final Map<String, dynamic> genericDelta = <String, dynamic>{};
  final Set<String> allKeys = <String>{...prevData.keys, ...currData.keys};
  for (final String k in allKeys) {
    if (k == 'apps' || k == 'storage' || k == 'media' || k == 'perms') continue;
    final dynamic pv = prevData[k];
    final dynamic cv = currData[k];
    if (!_deepEquals(pv, cv)) {
      genericDelta[k] = <String, dynamic>{'prev': pv, 'curr': cv};
    }
  }

  return <String, dynamic>{
    'addedApps': added,
    'removedApps': removed,
    // Back-compat aliases required by spec: +apps / -apps / storageΔ / permΔ
    '+apps': added,
    '-apps': removed,
    'storageΔ': storageDelta,
    'storageDelta': storageDelta,
    'permΔ': permDelta,
    'permDelta': permDelta,
    'mediaDelta': mediaDelta,
    'genericDelta': genericDelta,
    'prevTimestamp': prev['timestamp'],
    'currTimestamp': curr['timestamp'],
    'prevHash': prev['hash'],
    'currHash': curr['hash'],
  };
}

bool _deepEquals(dynamic a, dynamic b) {
  if (a == b) return true;
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final dynamic k in a.keys) {
      if (!b.containsKey(k) || !_deepEquals(a[k], b[k])) return false;
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (!_deepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  return false;
}

// ─────────────────────────────────────────────────────────────────────────────
// Static helpers shared with background isolate
// ─────────────────────────────────────────────────────────────────────────────

Future<Directory> _resolveSnapshotDir() async {
  final Directory base = await getApplicationDocumentsDirectory();
  final Directory dir = Directory(p.join(base.path, _kSnapshotsDir));
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  return dir;
}

Future<void> _pruneSnapshotsStatic(Directory dir) async {
  try {
    final List<FileSystemEntity> entities = await dir.list().toList();
    final List<File> files = entities
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();
    if (files.length <= _kMaxSnapshots) return;
    files.sort((File a, File b) => a.path.compareTo(b.path));
    final int toRemove = files.length - _kMaxSnapshots;
    for (int i = 0; i < toRemove; i++) {
      try {
        await files[i].delete();
      } catch (e, st) {
        AppLogger.warn('PhoneTimeMachine', 'Caught: $e', e, st);
      }
    }
  } catch (e, st) {
    AppLogger.warn('PhoneTimeMachine', 'Caught: $e', e, st);
  }
}

Future<Map<String, dynamic>> _collectDeviceStateRaw() async {
  final List<Map<String, dynamic>> apps = await _fetchInstalledApps();
  final Map<String, dynamic> storage = await _fetchStorageInfo();
  final Map<String, dynamic> media = await _fetchMediaInfo();
  final Map<String, dynamic> perms = await _fetchPermsInfo(apps);
  return <String, dynamic>{
    'collectedAt': DateTime.now().toIso8601String(),
    'apps': apps,
    'storage': storage,
    'media': media,
    'perms': perms,
  };
}

Future<List<Map<String, dynamic>>> _fetchInstalledApps() async {
  try {
    final dynamic result = await _kChannel.invokeMethod<dynamic>(
      'getInstalledApplications',
    );
    if (result is List) {
      return result.map<Map<String, dynamic>>((dynamic e) {
        if (e is Map) return e.cast<String, dynamic>();
        return <String, dynamic>{'package': e.toString()};
      }).toList();
    }
  } catch (e, st) {
    AppLogger.warn('PhoneTimeMachine', 'Caught: $e', e, st);
  }
  // Fallback — enumerate via Dart side (best-effort) to keep service functional
  // on iOS / when channel not registered.
  return <Map<String, dynamic>>[];
}

Future<Map<String, dynamic>> _fetchStorageInfo() async {
  try {
    final dynamic result = await _kChannel.invokeMethod<dynamic>(
      'getStorageInfo',
    );
    if (result is Map) return result.cast<String, dynamic>();
  } catch (e, st) {
    AppLogger.warn('PhoneTimeMachine', 'Caught: $e', e, st);
  }
  // Fallback via dart:io
  try {
    final Directory tmp = await getApplicationDocumentsDirectory();
    final FileStat stat = await tmp.stat();
    // FileStat does not expose StatFs; return placeholder that still honours schema.
    return <String, dynamic>{
      'totalBytes': 0,
      'availableBytes': 0,
      'usedBytes': 0,
      'source': 'dart:io-fallback',
      'statType': stat.type.toString(),
    };
  } catch (e) {
    return <String, dynamic>{
      'totalBytes': 0,
      'availableBytes': 0,
      'usedBytes': 0,
      'source': 'unavailable',
    };
  }
}

Future<Map<String, dynamic>> _fetchMediaInfo() async {
  try {
    final dynamic result = await _kChannel.invokeMethod<dynamic>(
      'getMediaStoreInfo',
    );
    if (result is Map) return result.cast<String, dynamic>();
  } catch (e, st) {
    AppLogger.warn('PhoneTimeMachine', 'Caught: $e', e, st);
  }
  return <String, dynamic>{
    'fileCount': 0,
    'totalSizeBytes': 0,
    'images': 0,
    'videos': 0,
    'audio': 0,
    'source': 'fallback',
  };
}

Future<Map<String, dynamic>> _fetchPermsInfo(
  List<Map<String, dynamic>> apps,
) async {
  try {
    final List<String> pkgs = apps.map((m) => m['package'].toString()).toList();
    final dynamic result = await _kChannel.invokeMethod<dynamic>(
      'getAppOpsPerms',
      <String, dynamic>{'packages': pkgs},
    );
    if (result is Map) return result.cast<String, dynamic>();
  } catch (e, st) {
    AppLogger.warn('PhoneTimeMachine', 'Caught: $e', e, st);
  }
  return <String, dynamic>{};
}

Duration _durationUntilNext2am() {
  final DateTime now = DateTime.now();
  DateTime next = DateTime(now.year, now.month, now.day, 2);
  if (!next.isAfter(now)) {
    next = next.add(const Duration(days: 1));
  }
  return next.difference(now);
}

// ─────────────────────────────────────────────────────────────────────────────
// Public models
// ─────────────────────────────────────────────────────────────────────────────

/// Immutable snapshot envelope as persisted on disk.
class PhoneSnapshot {
  final String id;
  final DateTime timestamp;
  final String hash;
  final String? prevHash;
  final bool changed;
  final Map<String, dynamic> data;

  const PhoneSnapshot({
    required this.id,
    required this.timestamp,
    required this.hash,
    required this.prevHash,
    required this.changed,
    required this.data,
  });

  factory PhoneSnapshot.fromJson(Map<String, dynamic> json) {
    return PhoneSnapshot(
      id: json['id'] as String? ?? '',
      timestamp:
          DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      hash: json['hash'] as String? ?? '',
      prevHash: json['prevHash'] as String?,
      changed: json['changed'] as bool? ?? true,
      data:
          (json['data'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{},
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'timestamp': timestamp.toIso8601String(),
    'hash': hash,
    'prevHash': prevHash,
    'changed': changed,
    'data': data,
  };
}

/// Timeline buckets required by spec: TODAY ← Yesterday ← 3d ← 1w
class TimeMachineTimeline {
  final PhoneSnapshot? today;
  final PhoneSnapshot? yesterday;
  final PhoneSnapshot? threeDaysAgo;
  final PhoneSnapshot? oneWeekAgo;

  const TimeMachineTimeline({
    required this.today,
    required this.yesterday,
    required this.threeDaysAgo,
    required this.oneWeekAgo,
  });

  Map<String, PhoneSnapshot?> toMap() => <String, PhoneSnapshot?>{
    'today': today,
    'yesterday': yesterday,
    '3d': threeDaysAgo,
    '1w': oneWeekAgo,
  };
}

// ─────────────────────────────────────────────────────────────────────────────
// PhoneTimeMachine — singleton service
// ─────────────────────────────────────────────────────────────────────────────

/// Phone Time Machine — Git for phone.
///
/// Captures daily snapshots of [PackageManager.getInstalledApplications],
/// [StatFs] storage, [MediaStore] file counts and [AppOpsManager] per-package
/// permissions. Each snapshot is JSON + sha256 and diffed vs its predecessor
/// on a background isolate via [compute]. Files live in
/// `getApplicationDocumentsDirectory()/timemachine_snapshots/` with a cap of
/// 30 (oldest pruned). Scheduling uses WorkManager (daily 02:00) plus a manual
/// entry point for `Settings → Time Machine` ([takeSnapshot]).
///
/// Usage:
/// ```dart
/// await PhoneTimeMachine.instance
/// PhoneTimeMachine.instance.init();
/// await PhoneTimeMachine.instance
/// PhoneTimeMachine.instance.takeSnapshot(manual: true);
/// final Map<String,dynamic> d = await PhoneTimeMachine.instance
/// PhoneTimeMachine.instance.getDiff(since: yesterday);
/// ```
class PhoneTimeMachine {
  PhoneTimeMachine._();

  static final PhoneTimeMachine instance = PhoneTimeMachine._();
  static PhoneTimeMachine get shared => instance;

  bool _initialized = false;
  bool _disposed = false;
  Directory? _snapDir;
  SharedPreferences? _prefs;

  bool get isInitialized => _initialized;
  bool get isDisposed => _disposed;

  // ── Lifecycle ───────────────────────────────────────────────────────────

  /// Initialises the service. Safe to call multiple times.
  ///
  /// * ensures [PrefsCache] is ready,
  /// * creates the snapshot directory,
  /// * initialises & schedules WorkManager for the 02:00 daily tick.
  Future<void> init() async {
    if (_initialized || _disposed) return;
    try {
      // PrefsCache — mirrors pattern in utilities_core/* (e.g. CrashReportingService).
      try {
        _prefs = PrefsCache.instance;
      } catch (e) {
        _prefs = await PrefsCache.ensureInitialized();
      }
    } catch (e) {
      // Fallback for background / tests where PrefsCache binding is absent.
      try {
        _prefs = await SharedPreferences.getInstance();
      } catch (e, st) {
        AppLogger.warn('PhoneTimeMachine', 'Caught: $e', e, st);
      }
    }

    _snapDir = await _resolveSnapshotDir();

    // WorkManager init is idempotent; guard against double init.
    try {
      await Workmanager().initialize(
        timeMachineCallbackDispatcher,
        isInDebugMode: kDebugMode,
      );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[PhoneTimeMachine] Workmanager init skipped: $e',
        );
    }

    await _scheduleDaily2am();

    _initialized = true;
    if (kDebugMode)
      AppLogger.debug(
        'Auto',
        '[PhoneTimeMachine] init — dir=${_snapDir!.path}',
      );
  }

  /// Releases resources. Call from app dispose.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _initialized = false;
    if (kDebugMode) AppLogger.debug('Auto', '[PhoneTimeMachine] disposed');
  }

  // ── Permissions ─────────────────────────────────────────────────────────

  /// Ensures the permissions required for a faithful snapshot.
  ///
  /// Returns `true` when the caller may proceed. Storage permission is
  /// requested if needed; other perms are inspected opportunistically via
  /// the platform channel (AppOps) and do not block snapshotting if denied.
  Future<bool> ensurePermissions() async {
    try {
      // Request storage/media permissions opportunistically — do not block.
      if (Platform.isAndroid) {
        final PermissionStatus photos = await Permission.photos.status;
        if (photos.isDenied) {
          await PermissionRequestQueue.run(() => Permission.photos.request());
        }
        final PermissionStatus storage = await Permission.storage.status;
        if (storage.isDenied) {
          await PermissionRequestQueue.run(() => Permission.storage.request());
        }
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[PhoneTimeMachine] ensurePermissions: $e');
    }
    return true;
  }

  // ── Snapshot ────────────────────────────────────────────────────────────

  /// Takes a snapshot now.
  ///
  /// If [manual] is true the call is treated as `Settings → Time Machine`
  /// manual trigger (logged differently, no throttle). Returns the persisted
  /// [PhoneSnapshot] or `null` on failure. Handles permissions internally and
  /// never throws — errors are logged and swallowed to keep the service robust
  /// (see `robustness_wrappers.dart` pattern).
  Future<PhoneSnapshot?> takeSnapshot({bool manual = false}) async {
    if (_disposed) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[PhoneTimeMachine] takeSnapshot ignored — disposed',
        );
      return null;
    }
    if (!_initialized) await init();

    try {
      await ensurePermissions();
      final Directory dir = _snapDir ?? await _resolveSnapshotDir();
      _snapDir = dir;

      final Map<String, dynamic> state = await _collectDeviceStateRaw();
      final String jsonStr = jsonEncode(state);
      final String hash = sha256.convert(utf8.encode(jsonStr)).toString();

      // sha256 diff vs previous
      final String? prevHash = _prefs?.getString(_kPrefsLastHash);
      final bool changed = prevHash == null || prevHash != hash;

      // Even when unchanged we still persist — caller can deduplicate via hash.
      // Spec: "JSON + sha256 diff vs previous"
      final String fileName =
          'snapshot_${DateTime.now().millisecondsSinceEpoch}.json';
      final Map<String, dynamic> envelope = <String, dynamic>{
        'id': p.basenameWithoutExtension(fileName),
        'timestamp': DateTime.now().toIso8601String(),
        'hash': hash,
        'prevHash': prevHash,
        'changed': changed,
        'trigger': manual ? 'manual' : 'scheduled',
        'data': state,
      };

      final File file = File(p.join(dir.path, fileName));
      await file.writeAsString(jsonEncode(envelope), flush: true);

      try {
        await _prefs?.setString(_kPrefsLastHash, hash);
        await _prefs?.setString(
          _kPrefsLastSnapshotId,
          envelope['id'] as String,
        );
        await _prefs?.setInt(
          _kPrefsLastSnapshotMs,
          DateTime.now().millisecondsSinceEpoch,
        );
      } catch (e, st) {
        AppLogger.warn('PhoneTimeMachine', 'Caught: $e', e, st);
      }

      await _pruneIfNeeded(dir);

      if (kDebugMode) {
        AppLogger.debug(
          'Auto',
          '[PhoneTimeMachine] snapshot $fileName hash=$hash changed=$changed manual=$manual',
        );
      }

      return PhoneSnapshot.fromJson(envelope);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[PhoneTimeMachine] takeSnapshot failed: $e');
      return null;
    }
  }

  /// Alias for manual Settings trigger — `Settings → Time Machine`.
  Future<PhoneSnapshot?> takeSnapshotManual() => takeSnapshot(manual: true);

  // ── Retrieval ───────────────────────────────────────────────────────────

  /// Returns all snapshots sorted newest-first.
  Future<List<PhoneSnapshot>> getSnapshots() async {
    final Directory dir = _snapDir ?? await _resolveSnapshotDir();
    try {
      final List<FileSystemEntity> entities = await dir.list().toList();
      final List<File> files =
          entities
              .whereType<File>()
              .where((f) => f.path.endsWith('.json'))
              .toList()
            ..sort((File a, File b) => b.path.compareTo(a.path));
      final List<PhoneSnapshot> out = <PhoneSnapshot>[];
      // Use Future.wait to parallelize file reading and isolate decoding
      final futures = files.map((f) async {
        try {
          final String raw = await f.readAsString();
          // AQ27: Offload heavy JSON parsing to isolate to prevent UI freezing
          final dynamic parsed = await Isolate.run(() => jsonDecode(raw));
          if (parsed is! Map) return null;
          return PhoneSnapshot.fromJson(Map<String, dynamic>.from(parsed));
        } catch (e) {
          if (kDebugMode)
            AppLogger.debug(
              'Auto',
              '[PhoneTimeMachine] skip corrupt ${f.path}: $e',
            );
          return null;
        }
      });

      final results = await Future.wait(futures);
      for (var res in results) {
        if (res != null) out.add(res);
      }
      return out;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[PhoneTimeMachine] getSnapshots failed: $e');
      return <PhoneSnapshot>[];
    }
  }

  /// Alias — mirrors naming in spec.
  Future<List<PhoneSnapshot>> listSnapshots() => getSnapshots();

  /// Returns snapshot by [id] or `null`.
  Future<PhoneSnapshot?> getSnapshot(String id) async {
    final Directory dir = _snapDir ?? await _resolveSnapshotDir();
    final File file = File(p.join(dir.path, '$id.json'));
    if (!await file.exists()) return null;
    try {
      final String raw = await file.readAsString();
      // AQ28: Offload heavy JSON parsing to isolate to prevent UI freezing
      final dynamic parsed = await Isolate.run(() => jsonDecode(raw));
      if (parsed is! Map) return null;
      return PhoneSnapshot.fromJson(Map<String, dynamic>.from(parsed));
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[PhoneTimeMachine] getSnapshot $id failed: $e',
        );
      return null;
    }
  }

  /// Latest snapshot or `null` if none.
  Future<PhoneSnapshot?> getLatestSnapshot() async {
    final List<PhoneSnapshot> all = await getSnapshots();
    return all.isEmpty ? null : all.first;
  }

  /// Legacy raw-map accessor — returns the inner `data` map.
  Future<Map<String, dynamic>?> getSnapshotData(String id) async {
    final PhoneSnapshot? s = await getSnapshot(id);
    return s?.data;
  }

  // ── Timeline ────────────────────────────────────────────────────────────

  /// Returns the timeline buckets `TODAY ← Yesterday ← 3d ← 1w`.
  ///
  /// Each bucket is the closest snapshot on or before that target date.
  Future<TimeMachineTimeline> getTimeline() async {
    final List<PhoneSnapshot> all = await getSnapshots();
    if (all.isEmpty) {
      return const TimeMachineTimeline(
        today: null,
        yesterday: null,
        threeDaysAgo: null,
        oneWeekAgo: null,
      );
    }
    // Snapshots are newest-first. Build date → snapshot index.
    PhoneSnapshot? nearest(DateTime target) {
      PhoneSnapshot? best;
      Duration bestDelta = const Duration(days: 365 * 100);
      for (final PhoneSnapshot s in all) {
        if (s.timestamp.isAfter(target.add(const Duration(days: 1)))) continue;
        final Duration d = target.difference(s.timestamp).abs();
        // Prefer snapshot on or before target, else nearest future.
        final bool candidate = !s.timestamp.isAfter(
          target.add(const Duration(hours: 23, minutes: 59)),
        );
        if (candidate && d < bestDelta) {
          bestDelta = d;
          best = s;
        }
      }
      // Fallback: nearest overall if bucket before was empty.
      if (best == null) {
        Duration fallbackDelta = const Duration(days: 365 * 100);
        for (final PhoneSnapshot s in all) {
          final Duration d = target.difference(s.timestamp).abs();
          if (d < fallbackDelta) {
            fallbackDelta = d;
            best = s;
          }
        }
      }
      return best;
    }

    final DateTime now = DateTime.now();
    final DateTime todayD = DateTime(now.year, now.month, now.day);
    final DateTime yest = todayD.subtract(const Duration(days: 1));
    final DateTime d3 = todayD.subtract(const Duration(days: 3));
    final DateTime w1 = todayD.subtract(const Duration(days: 7));

    return TimeMachineTimeline(
      today: nearest(todayD),
      yesterday: nearest(yest),
      threeDaysAgo: nearest(d3),
      oneWeekAgo: nearest(w1),
    );
  }

  // ── Diff — compute() isolate ────────────────────────────────────────────

  /// Deep diff between two decoded snapshot maps.
  ///
  /// Runs on a background isolate via [compute] to avoid jank — per spec
  /// `compute() isolate for diff`.
  /// Returns a map with `+apps`/`-apps`/`storageΔ`/`permΔ` (+ aliases).
  Future<Map<String, dynamic>> deepDiff(
    Map<String, dynamic> prev,
    Map<String, dynamic> curr,
  ) async {
    try {
      return await compute<Map<String, dynamic>, Map<String, dynamic>>(
        _deepDiffIsolate,
        <String, dynamic>{'prev': prev, 'curr': curr},
      );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[PhoneTimeMachine] deepDiff isolate failed, fallback sync: $e',
        );
      return _deepDiffSync(prev, curr);
    }
  }

  /// Synchronous fallback — same logic, runs on caller isolate.
  Map<String, dynamic> deepDiffSync(
    Map<String, dynamic> prev,
    Map<String, dynamic> curr,
  ) => _deepDiffSync(prev, curr);

  /// Diff since a reference point.
  ///
  /// Provide one of [sinceId], [since] or [prevSnapshot]. If none is given,
  /// the second-newest snapshot is used (i.e. latest vs previous). The right
  /// side is always the latest snapshot unless [currSnapshot] is supplied.
  /// Diff work is offloaded to an isolate.
  Future<Map<String, dynamic>> getDiff({
    DateTime? since,
    String? sinceId,
    Map<String, dynamic>? prevSnapshot,
    Map<String, dynamic>? currSnapshot,
    String? snapshotId,
  }) async {
    Map<String, dynamic>? prevMap = prevSnapshot;
    Map<String, dynamic>? currMap = currSnapshot;

    // Resolve curr (right) side
    if (currMap == null) {
      if (snapshotId != null) {
        final PhoneSnapshot? s = await getSnapshot(snapshotId);
        if (s != null) currMap = s.toJson();
      }
      currMap ??= (await getLatestSnapshot())?.toJson();
    }
    if (currMap == null) return <String, dynamic>{'error': 'no snapshots'};

    // Resolve prev (left) side
    if (prevMap == null) {
      if (sinceId != null) {
        final PhoneSnapshot? s = await getSnapshot(sinceId);
        if (s != null) prevMap = s.toJson();
      } else if (since != null) {
        final List<PhoneSnapshot> all = await getSnapshots();
        PhoneSnapshot? best;
        Duration bestDelta = const Duration(days: 365 * 100);
        for (final PhoneSnapshot s in all) {
          final Duration d = since.difference(s.timestamp).abs();
          if (d < bestDelta) {
            bestDelta = d;
            best = s;
          }
        }
        if (best != null) prevMap = best.toJson();
      } else {
        // Default: previous snapshot (second newest)
        final List<PhoneSnapshot> all = await getSnapshots();
        if (all.length >= 2) {
          prevMap = all[1].toJson();
        } else if (all.length == 1) {
          prevMap = <String, dynamic>{'data': <String, dynamic>{}};
        }
      }
    }
    if (prevMap == null)
      return <String, dynamic>{'error': 'prev snapshot not found'};

    return deepDiff(prevMap, currMap);
  }

  /// Convenience — diff between two snapshot IDs.
  Future<Map<String, dynamic>> getDiffBetween(
    String prevId,
    String currId,
  ) async {
    final PhoneSnapshot? a = await getSnapshot(prevId);
    final PhoneSnapshot? b = await getSnapshot(currId);
    if (a == null || b == null)
      return <String, dynamic>{'error': 'snapshot not found'};
    return deepDiff(a.toJson(), b.toJson());
  }

  // ── Maintenance ─────────────────────────────────────────────────────────

  /// Prunes oldest files until at most [_kMaxSnapshots] remain.
  Future<void> pruneOldSnapshots() async {
    final Directory dir = _snapDir ?? await _resolveSnapshotDir();
    await _pruneIfNeeded(dir);
  }

  Future<void> _pruneIfNeeded(Directory dir) async =>
      _pruneSnapshotsStatic(dir);

  /// Deletes snapshot [id].
  Future<bool> deleteSnapshot(String id) async {
    final Directory dir = _snapDir ?? await _resolveSnapshotDir();
    final File f = File(p.join(dir.path, '$id.json'));
    if (!await f.exists()) return false;
    try {
      await f.delete();
      return true;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[PhoneTimeMachine] delete $id failed: $e');
      return false;
    }
  }

  /// Clears all snapshots and resets prefs.
  Future<void> clearAll() async {
    final Directory dir = _snapDir ?? await _resolveSnapshotDir();
    try {
      final List<FileSystemEntity> ents = await dir.list().toList();
      for (final FileSystemEntity e in ents) {
        if (e is File && e.path.endsWith('.json')) {
          try {
            await e.delete();
          } catch (e, st) {
            AppLogger.warn('PhoneTimeMachine', 'Caught: $e', e, st);
          }
        }
      }
      await _prefs?.remove(_kPrefsLastHash);
      await _prefs?.remove(_kPrefsLastSnapshotId);
      await _prefs?.remove(_kPrefsLastSnapshotMs);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[PhoneTimeMachine] clearAll failed: $e');
    }
  }

  /// Number of stored snapshots.
  Future<int> getSnapshotCount() async => (await getSnapshots()).length;

  /// Last snapshot epoch ms (from prefs) or 0.
  int get lastSnapshotEpochMs => _prefs?.getInt(_kPrefsLastSnapshotMs) ?? 0;

  // ── Scheduling — WorkManager daily 02:00 ────────────────────────────────

  /// Schedules (or reschedules) the daily 02:00 snapshot.
  Future<void> scheduleDaily() => _scheduleDaily2am();

  /// Cancels the daily schedule.
  Future<void> cancelSchedule() async {
    try {
      await Workmanager().cancelByUniqueName(_kTimeMachineUniqueName);
      if (kDebugMode)
        AppLogger.debug('Auto', '[PhoneTimeMachine] schedule cancelled');
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[PhoneTimeMachine] cancelSchedule: $e');
    }
  }

  Future<void> _scheduleDaily2am() async {
    try {
      await Workmanager().cancelByUniqueName(_kTimeMachineUniqueName);
      final Duration initialDelay = _durationUntilNext2am();
      await Workmanager().registerPeriodicTask(
        _kTimeMachineUniqueName,
        _kTimeMachineTaskName,
        frequency: const Duration(hours: 24),
        initialDelay: initialDelay,
        constraints: Constraints(
          networkType: NetworkType.notRequired,
          requiresBatteryNotLow: false,
          requiresCharging: false,
          requiresDeviceIdle: false,
        ),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 15),
      );
      if (kDebugMode) {
        AppLogger.debug(
          'Auto',
          '[PhoneTimeMachine] scheduled daily 02:00 (initialDelay=$initialDelay)',
        );
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[PhoneTimeMachine] _scheduleDaily2am failed: $e',
        );
    }
  }

  // ── Helpers ─────────────────────────────────────────────────────────────

  /// Raw snapshot dir (public for tests).
  Future<Directory> getSnapshotDir() async =>
      _snapDir ?? await _resolveSnapshotDir();
}
