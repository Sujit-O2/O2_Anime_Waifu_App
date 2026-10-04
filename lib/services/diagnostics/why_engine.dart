import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/utils/app_logger.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Why Engine — "Why is my phone doing this?" diagnostics service.
//
// Collects battery, CPU (RAM), network, screen time, BG processes, BT, GPS,
// temperature every 5 min, stores in sqflite why_snapshots.db, correlates
// batteryΔ with each signal over a 1 h window via Pearson r + severity,
// ranks by |r|*severity, linear regression for "GPS caused ~11%".
//
// Quality guarantees: Timer/Subscription disposed, liteMode aware, weekly prune,
// isolate for heavy compute, permissions handled gracefully, no memory leaks,
// PrefsCache + AppLogger used throughout.
// ─────────────────────────────────────────────────────────────────────────────

const String _kTag = 'WhyEngine';
const String _kDbName = 'why_snapshots.db';
const String _kTable = 'why_snapshots';
// AB55: index on timestampMs for fast range filtering (hot path for
// getRecentSnapshots + 7-day training windows).
const String _kIdxTs = 'idx_why_snapshots_ts';
// AB55: v2 backfills the timestamp index on pre-existing v1 databases.
const int _kDbVersion = 2;
const String _kLiteModeKey = 'lite_mode_enabled_v1';
const String _kLastPruneKey = 'why_engine_last_prune_ms';
const Duration _kCollectInterval = Duration(minutes: 5);
const Duration _kPruneKeep = Duration(days: 7);
const Duration _kExplainWindow = Duration(hours: 1);
const int _kMinSnapshotsForExplain = 4;

/// Snapshot of all signals at one point in time.
class WhySnapshot {
  final int? id;
  final int timestampMs;
  final int batteryLevel;
  final bool isCharging;
  final double cpuPercent;
  final String networkType;
  final bool isConnected;
  final int screenTimeMs;
  final int bgProcessCount;
  final bool bluetoothEnabled;
  final bool gpsEnabled;
  final double temperatureC;

  const WhySnapshot({
    this.id,
    required this.timestampMs,
    required this.batteryLevel,
    required this.isCharging,
    required this.cpuPercent,
    required this.networkType,
    required this.isConnected,
    required this.screenTimeMs,
    required this.bgProcessCount,
    required this.bluetoothEnabled,
    required this.gpsEnabled,
    required this.temperatureC,
  });

  DateTime get timestamp => DateTime.fromMillisecondsSinceEpoch(timestampMs);

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'timestampMs': timestampMs,
        'batteryLevel': batteryLevel,
        'isCharging': isCharging ? 1 : 0,
        'cpuPercent': cpuPercent,
        'networkType': networkType,
        'isConnected': isConnected ? 1 : 0,
        'screenTimeMs': screenTimeMs,
        'bgProcessCount': bgProcessCount,
        'bluetoothEnabled': bluetoothEnabled ? 1 : 0,
        'gpsEnabled': gpsEnabled ? 1 : 0,
        'temperatureC': temperatureC,
      };

  factory WhySnapshot.fromMap(Map<String, dynamic> m) => WhySnapshot(
        id: m['id'] as int?,
        timestampMs: (m['timestampMs'] as num).toInt(),
        batteryLevel: (m['batteryLevel'] as num).toInt(),
        isCharging: (m['isCharging'] as num).toInt() == 1,
        cpuPercent: (m['cpuPercent'] as num).toDouble(),
        networkType: m['networkType'] as String? ?? 'unknown',
        isConnected: (m['isConnected'] as num).toInt() == 1,
        screenTimeMs: (m['screenTimeMs'] as num).toInt(),
        bgProcessCount: (m['bgProcessCount'] as num).toInt(),
        bluetoothEnabled: (m['bluetoothEnabled'] as num).toInt() == 1,
        gpsEnabled: (m['gpsEnabled'] as num).toInt() == 1,
        temperatureC: (m['temperatureC'] as num).toDouble(),
      );
}

/// Single correlated cause.
class WhyCause {
  final String signal;
  final String label;
  final double correlation;
  final double severity;
  final double rankScore;
  final double contributionPercent;
  final double slope;
  final double intercept;

  const WhyCause({
    required this.signal,
    required this.label,
    required this.correlation,
    required this.severity,
    required this.rankScore,
    required this.contributionPercent,
    required this.slope,
    required this.intercept,
  });

  Map<String, dynamic> toMap() => <String, dynamic>{
        'signal': signal,
        'label': label,
        'correlation': correlation,
        'severity': severity,
        'rankScore': rankScore,
        'contributionPercent': contributionPercent,
        'slope': slope,
        'intercept': intercept,
      };

  factory WhyCause.fromMap(Map<String, dynamic> m) => WhyCause(
        signal: m['signal'] as String,
        label: m['label'] as String? ?? m['signal'] as String,
        correlation: (m['correlation'] as num).toDouble(),
        severity: (m['severity'] as num).toDouble(),
        rankScore: (m['rankScore'] as num).toDouble(),
        contributionPercent: (m['contributionPercent'] as num).toDouble(),
        slope: (m['slope'] as num).toDouble(),
        intercept: (m['intercept'] as num).toDouble(),
      );
}

/// Full explanation for a drain window.
class WhyExplanation {
  final int totalBatteryDrop;
  final Duration window;
  final List<WhyCause> causes;
  final DateTime generatedAt;
  final int snapshotCount;

  const WhyExplanation({
    required this.totalBatteryDrop,
    required this.window,
    required this.causes,
    required this.generatedAt,
    required this.snapshotCount,
  });

  bool get hasDrain => totalBatteryDrop > 0;

  String get summary {
    if (!hasDrain) return 'No battery drain in the last hour.';
    if (causes.isEmpty) return 'Battery dropped $totalBatteryDrop% — not enough data to explain.';
    final top = causes.first;
    return '${top.label} caused ~${top.contributionPercent.toStringAsFixed(0)}% of the $totalBatteryDrop% drop (r=${top.correlation.toStringAsFixed(2)})';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'totalBatteryDrop': totalBatteryDrop,
        'windowMs': window.inMilliseconds,
        'causes': causes.map((c) => c.toMap()).toList(),
        'generatedAt': generatedAt.toIso8601String(),
        'snapshotCount': snapshotCount,
        'summary': summary,
      };
}

// ─────────────────────────────────────────────────────────────────────────────
// Pure helpers — also used inside isolate (must be pure, no AppLogger).
// ─────────────────────────────────────────────────────────────────────────────

const Map<String, String> _kSignalLabels = <String, String>{
  'cpu': 'CPU / RAM load',
  'network': 'Network activity',
  'screenTime': 'Screen time',
  'bgProcesses': 'Background processes',
  'bluetooth': 'Bluetooth',
  'gps': 'GPS / Location',
  'temperature': 'Temperature',
};

double _pearson(List<double> xs, List<double> ys) {
  if (xs.length != ys.length || xs.length < 3) return 0.0;
  final n = xs.length;
  double mx = 0;
  double my = 0;
  for (int i = 0; i < n; i++) {
    mx += xs[i];
    my += ys[i];
  }
  mx /= n;
  my /= n;
  double num = 0;
  double denX = 0;
  double denY = 0;
  for (int i = 0; i < n; i++) {
    final dx = xs[i] - mx;
    final dy = ys[i] - my;
    num += dx * dy;
    denX += dx * dx;
    denY += dy * dy;
  }
  final den = math.sqrt(denX * denY);
  if (den == 0) return 0.0;
  return (num / den).clamp(-1.0, 1.0);
}

Map<String, double> _linearRegression(List<double> xs, List<double> ys) {
  if (xs.length != ys.length || xs.length < 2) {
    return <String, double>{'slope': 0.0, 'intercept': 0.0};
  }
  final n = xs.length;
  double mx = 0;
  double my = 0;
  for (int i = 0; i < n; i++) {
    mx += xs[i];
    my += ys[i];
  }
  mx /= n;
  my /= n;
  double cov = 0;
  double varX = 0;
  for (int i = 0; i < n; i++) {
    final dx = xs[i] - mx;
    cov += dx * (ys[i] - my);
    varX += dx * dx;
  }
  final slope = varX == 0 ? 0.0 : cov / varX;
  final intercept = my - slope * mx;
  return <String, double>{'slope': slope, 'intercept': intercept};
}

double _severityFor(String signal, List<double> xs) {
  if (xs.isEmpty) return 0.0;
  double sum = 0;
  double maxV = xs.first;
  double minV = xs.first;
  for (final v in xs) {
    sum += v;
    if (v > maxV) maxV = v;
    if (v < minV) minV = v;
  }
  final mean = sum / xs.length;
  switch (signal) {
    case 'cpu':
      return (mean / 100.0).clamp(0.0, 1.0);
    case 'network':
      return mean.clamp(0.0, 1.0);
    case 'screenTime':
      // xs here is delta per 5 min in ms; 5 min = 300000 ms full usage
      return (mean / 300000.0).clamp(0.0, 1.0);
    case 'bgProcesses':
      return (mean / 20.0).clamp(0.0, 1.0);
    case 'bluetooth':
      return (mean * 0.7).clamp(0.0, 0.7);
    case 'gps':
      return (mean * 0.95).clamp(0.0, 0.95);
    case 'temperature':
      return ((mean - 30.0) / 15.0).clamp(0.0, 1.0) * 0.8;
    default:
      final range = (maxV - minV).abs();
      return (range / (mean.abs() + 1.0)).clamp(0.0, 1.0);
  }
}

double _valueFor(WhySnapshot s, String signal, int prevScreenMs) {
  switch (signal) {
    case 'cpu':
      return s.cpuPercent;
    case 'network':
      return s.isConnected ? 1.0 : 0.0;
    case 'screenTime':
      // Will be replaced by delta outside; placeholder
      return s.screenTimeMs.toDouble();
    case 'bgProcesses':
      return s.bgProcessCount.toDouble();
    case 'bluetooth':
      return s.bluetoothEnabled ? 1.0 : 0.0;
    case 'gps':
      return s.gpsEnabled ? 1.0 : 0.0;
    case 'temperature':
      return s.temperatureC;
    default:
      return 0.0;
  }
}

// Isolate entry — must be top-level.
@pragma('vm:entry-point')
List<Map<String, dynamic>> _computeCausesIsolate(Map<String, dynamic> args) {
  final List<dynamic> raw = args['snapshots'] as List<dynamic>;
  final snaps = raw
      .map((e) => WhySnapshot.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList()
    ..sort((a, b) => a.timestampMs.compareTo(b.timestampMs));

  if (snaps.length < _kMinSnapshotsForExplain) return <Map<String, dynamic>>[];

  // Build battery deltas (negative = drain). Align with signal at i.
  final List<double> batteryDeltas = <double>[];
  for (int i = 1; i < snaps.length; i++) {
    batteryDeltas.add((snaps[i].batteryLevel - snaps[i - 1].batteryLevel).toDouble());
  }
  if (batteryDeltas.isEmpty) return <Map<String, dynamic>>[];

  final double totalDrop = (snaps.first.batteryLevel - snaps.last.batteryLevel).toDouble();
  final double meanDelta = batteryDeltas.reduce((a, b) => a + b) / batteryDeltas.length;

  const signals = <String>[
    'cpu',
    'network',
    'screenTime',
    'bgProcesses',
    'bluetooth',
    'gps',
    'temperature',
  ];

  final List<Map<String, dynamic>> out = <Map<String, dynamic>>[];

  for (final sig in signals) {
    final List<double> xs = <double>[];
    for (int i = 1; i < snaps.length; i++) {
      if (sig == 'screenTime') {
        final delta = (snaps[i].screenTimeMs - snaps[i - 1].screenTimeMs).toDouble();
        // clamp negative (midnight reset) to 0
        xs.add(delta < 0 ? 0.0 : delta);
      } else {
        xs.add(_valueFor(snaps[i], sig, snaps[i - 1].screenTimeMs));
      }
    }

    final r = _pearson(xs, batteryDeltas);
    final severity = _severityFor(sig, xs);
    final rankScore = r.abs() * severity;
    final reg = _linearRegression(xs, batteryDeltas);
    final slope = reg['slope'] ?? 0.0;
    // Estimate contribution: slope * meanX relative to meanDelta
    double meanX = 0;
    for (final v in xs) {
      meanX += v;
    }
    meanX = xs.isEmpty ? 0 : meanX / xs.length;
    final predictedAtMean = slope * meanX;
    double contrib = 0;
    if (meanDelta.abs() > 1e-9 && totalDrop > 0) {
      contrib = (predictedAtMean.abs() / (meanDelta.abs() + 1e-9) * 100.0).clamp(0.0, 100.0);
      // Scale by severity so low-severity signals don't dominate via spurious slope
      contrib *= (0.5 + severity * 0.5);
      // If correlation is weak, dampen
      contrib *= (0.2 + r.abs() * 0.8);
    } else if (totalDrop <= 0) {
      contrib = 0;
    } else {
      contrib = (r.abs() * severity * 100.0).clamp(0.0, 100.0);
    }

    out.add(<String, dynamic>{
      'signal': sig,
      'label': _kSignalLabels[sig] ?? sig,
      'correlation': r,
      'severity': severity,
      'rankScore': rankScore,
      'contributionPercent': contrib.clamp(0.0, 100.0),
      'slope': slope,
      'intercept': reg['intercept'] ?? 0.0,
    });
  }

  out.sort((a, b) => (b['rankScore'] as double).compareTo(a['rankScore'] as double));
  return out;
}

// ─────────────────────────────────────────────────────────────────────────────
// WhyEngine service
// ─────────────────────────────────────────────────────────────────────────────

class WhyEngine {
  WhyEngine._();
  static final WhyEngine instance = WhyEngine._();

  Database? _db;
  Completer<Database>? _dbCompleter;
  Timer? _pollTimer;
  bool _initialized = false;
  bool _disposed = false;
  bool _collecting = false;
  // AB31: shared init future (lock) — concurrent init() calls await one open.
  Future<void>? _initFuture;
  // AB45: cached liteMode value — ticks read this instead of PrefsCache.
  bool? _liteModeCache;

  bool get isInitialized => _initialized;
  bool get isDisposed => _disposed;

  bool get _isLiteMode {
    // AB45: prefer the listener-pushed value; read PrefsCache at most once
    // per process until notifyLiteModeChanged() pushes a fresh value.
    final cached = _liteModeCache;
    if (cached != null) return cached;
    try {
      final v = // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getBool(_kLiteModeKey) ?? false;
      _liteModeCache = v;
      return v;
    } catch (_, st) {
      return false;
    }
  }

  /// AB45: value-listener entry point — call when liteMode toggles (see
  /// SettingsProvider.toggleLiteMode) so poll ticks never re-read PrefsCache.
  Future<void> notifyLiteModeChanged(bool enabled) async {
    _liteModeCache = enabled;
    await onLiteModeChanged(refreshCache: false);
  }

  Future<Database> get _database async {
    if (_db != null) return _db!;
    _dbCompleter ??= Completer<Database>();
    if (!_dbCompleter!.isCompleted) {
      try {
        _db = await _initDb();
        _dbCompleter!.complete(_db);
      } catch (e, st) {
        if (!_dbCompleter!.isCompleted) {
          _dbCompleter!.completeError(e, st);
        }
        rethrow;
      }
    }
    return _dbCompleter!.future;
  }

  Future<Database> _initDb({bool retriedCorruption = false}) async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, _kDbName);
    try {
      final db = await openDatabase(
        path,
        version: _kDbVersion,
        onCreate: (Database db, int version) async {
          await db.execute('''
          CREATE TABLE $_kTable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            timestampMs INTEGER NOT NULL,
            batteryLevel INTEGER NOT NULL,
            isCharging INTEGER NOT NULL,
            cpuPercent REAL NOT NULL,
            networkType TEXT NOT NULL,
            isConnected INTEGER NOT NULL,
            screenTimeMs INTEGER NOT NULL,
            bgProcessCount INTEGER NOT NULL,
            bluetoothEnabled INTEGER NOT NULL,
            gpsEnabled INTEGER NOT NULL,
            temperatureC REAL NOT NULL
          )
        ''');
          await db.execute(
              'CREATE INDEX IF NOT EXISTS $_kIdxTs ON $_kTable(timestampMs)');
        },
        onUpgrade: (Database db, int oldVersion, int newVersion) async {
          // AB55: v1 databases predate the timestamp index — backfill it.
          if (oldVersion < 2) {
            await db.execute(
                'CREATE INDEX IF NOT EXISTS $_kIdxTs ON $_kTable(timestampMs)');
          }
        },
      );
      // AB55: belt-and-braces for any DB that missed both callbacks.
      try {
        await db.execute(
            'CREATE INDEX IF NOT EXISTS $_kIdxTs ON $_kTable(timestampMs)');
      } catch (e, st) {
        AppLogger.debug(_kTag, 'ensure timestamp index skipped: $e');
      }
      return db;
    } on DatabaseException catch (e, st) {
      // AB42: SQLite corruption recovery — a corrupt page (failed OTA, killed
      // write) must not brick diagnostics forever. Delete + rebuild once.
      if (!retriedCorruption && _looksCorrupt(e)) {
        AppLogger.error(_kTag, 'why_snapshots.db corrupt — rebuilding', e);
        try {
          await deleteDatabase(path);
        } catch (delErr, st) {
          AppLogger.warn(_kTag, 'corrupt db delete failed: $delErr');
        }
        // Reset the completer so the retry opens fresh.
        _db = null;
        _dbCompleter = null;
        return _initDb(retriedCorruption: true);
      }
      rethrow;
    }
  }

  /// AB42: matches sqflite corruption signatures. Note "database is locked"
  /// is contention, NOT corruption — never rebuild on that.
  static bool _looksCorrupt(DatabaseException e) {
    final msg = e.toString().toLowerCase();
    return msg.contains('corrupt') ||
        msg.contains('malformed') ||
        msg.contains('not a database');
  }

  /// Initialize DB, prune if needed, and start periodic collection.
  /// AB31: concurrent init() calls share one future (lock) — no double
  /// polling timers or double DB opens.
  Future<void> init() async {
    if (_initialized || _disposed) return;
    final pending = _initFuture;
    if (pending != null) {
      await pending;
      return;
    }
    final fut = _initInner();
    _initFuture = fut;
    try {
      await fut;
    } finally {
      _initFuture = null;
    }
  }

  Future<void> _initInner() async {
    try {
      await _database;
      _initialized = true;
      AppLogger.debug(_kTag, 'initialized');

      await _maybePrune();

      if (_isLiteMode) {
        AppLogger.debug(_kTag, 'liteMode enabled — polling paused');
        return;
      }

      await _startPolling();

      // Immediate first snapshot without blocking init.
      unawaited(collectSnapshot());
    } catch (e, st) {
      AppLogger.error(_kTag, 'init failed', e, st);
    }
  }

  Future<void> _startPolling() async {
    _pollTimer?.cancel();
    if (_disposed) return;
    if (_isLiteMode) {
      AppLogger.debug(_kTag, 'liteMode — not starting poll');
      return;
    }
    _pollTimer = Timer.periodic(_kCollectInterval, (_) async {
      if (_isLiteMode) {
        AppLogger.debug(_kTag, 'liteMode active — skipping tick');
        return;
      }
      await collectSnapshot();
      await _maybePrune();
    });
    AppLogger.debug(_kTag, 'polling every ${_kCollectInterval.inMinutes} min');
  }

  /// Collect one snapshot from all signals and persist it.
  Future<WhySnapshot?> collectSnapshot() async {
    if (_disposed) {
      AppLogger.warn(_kTag, 'collectSnapshot called after dispose');
      return null;
    }
    if (_isLiteMode) {
      AppLogger.debug(_kTag, 'collectSnapshot skipped — liteMode');
      return null;
    }
    if (_collecting) {
      AppLogger.debug(_kTag, 'collect already in progress — skipping');
      return null;
    }
    _collecting = true;
    try {
      final snap = await _gatherSnapshot();
      await _insertSnapshot(snap);
      AppLogger.debug(
        _kTag,
        'snapshot @${snap.timestampMs} batt=${snap.batteryLevel}% '
        'cpu=${snap.cpuPercent.toStringAsFixed(1)}% '
        'net=${snap.networkType} bt=${snap.bluetoothEnabled} '
        'gps=${snap.gpsEnabled} bg=${snap.bgProcessCount} '
        'temp=${snap.temperatureC.toStringAsFixed(1)}C',
      );
      return snap;
    } catch (e, st) {
      AppLogger.error(_kTag, 'collectSnapshot failed', e, st);
      return null;
    } finally {
      _collecting = false;
    }
  }

  Future<WhySnapshot> _gatherSnapshot() async {
    final results = await Future.wait<dynamic>(<Future<dynamic>>[
      _safeBattery(),
      _safeCpu(),
      _safeNetwork(),
      _safeScreenTime(),
      _safeBgProcesses(),
      _safeBluetooth(),
      _safeGps(),
      _safeTemperature(),
    ]);

    final BatteryInfo batt = results[0] as BatteryInfo;
    final double cpu = results[1] as double;
    final Map<String, dynamic> net = results[2] as Map<String, dynamic>;
    final int screenMs = results[3] as int;
    final int bgCount = results[4] as int;
    final bool bt = results[5] as bool;
    final bool gps = results[6] as bool;
    final double temp = results[7] as double;

    return WhySnapshot(
      timestampMs: DateTime.now().millisecondsSinceEpoch,
      batteryLevel: batt.level < 0 ? 0 : batt.level.clamp(0, 100),
      isCharging: batt.isCharging,
      cpuPercent: cpu.clamp(0.0, 100.0),
      networkType: net['type'] as String? ?? 'unknown',
      isConnected: net['connected'] as bool? ?? false,
      screenTimeMs: screenMs < 0 ? 0 : screenMs,
      bgProcessCount: bgCount < 0 ? 0 : bgCount,
      bluetoothEnabled: bt,
      gpsEnabled: gps,
      temperatureC: temp.isNaN ? 0.0 : temp,
    );
  }

  // ── Safe collectors (permission graceful) ──────────────────────────────────

  Future<BatteryInfo> _safeBattery() async {
    // AB53: on iOS, UIDevice.batteryMonitoringEnabled must be ON or every
    // read returns -1/unknown. battery_plus enables monitoring for us; if it
    // still yields nothing we log explicitly instead of silently storing 0%.
    if (Platform.isIOS) {
      try {
        final plus = Battery();
        final level = await plus.batteryLevel
            .timeout(const Duration(seconds: 3));
        BatteryState state = BatteryState.unknown;
        try {
          state = await plus.onBatteryStateChanged.first
              .timeout(const Duration(seconds: 2));
        } catch (e, st) { AppLogger.error("Error", error: e, stackTrace: st); }
        if (level < 0) {
          AppLogger.warn(_kTag,
              'iOS battery monitoring disabled (UIDevice.batteryMonitoringEnabled=NO) — level unknown');
          return const BatteryInfo(level: -1, isCharging: false);
        }
        return BatteryInfo(
          level: level.clamp(0, 100),
          isCharging: state == BatteryState.charging ||
              state == BatteryState.full,
        );
      } catch (e, st) {
        AppLogger.warn(_kTag, 'iOS battery read failed: $e');
      }
    }
    try {
      return await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.getBatteryInfo();
    } catch (e, st) {
      AppLogger.warn(_kTag, 'battery unavailable: $e');
      return const BatteryInfo(level: -1, isCharging: false);
    }
  }

  Future<double> _safeCpu() async {
    try {
      final info = await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.getRamInfo();
      final v = info['usedPercent'];
      if (v is num) return v.toDouble();
      final avail = info['availableMb'];
      final total = info['totalMb'];
      if (avail is num && total is num && total > 0) {
        return ((1 - avail / total) * 100).clamp(0.0, 100.0);
      }
      final used = info['usedMb'];
      if (used is num && total is num && total > 0) {
        return (used / total * 100).clamp(0.0, 100.0);
      }
      return 0.0;
    } catch (e, st) {
      AppLogger.warn(_kTag, 'cpu/ram unavailable: $e');
      return 0.0;
    }
  }

  Future<Map<String, dynamic>> _safeNetwork() async {
    try {
      final c = await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.getConnectivityInfo();
      // Bridge returns isConnected/type in different shapes across builds
      // Normalize to {connected: bool, type: String}
      return <String, dynamic>{
        'connected': c.isConnected,
        'type': c.type,
      };
    } catch (e, st) {
      AppLogger.warn(_kTag, 'network unavailable: $e');
      return <String, dynamic>{'connected': false, 'type': 'unknown'};
    }
  }

  Future<int> _safeScreenTime() async {
    try {
      final data = await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.getUsageStats();
      if (!data.hasPermission) {
        AppLogger.debug(_kTag, 'usage stats permission not granted');
        return 0;
      }
      return data.todayMs;
    } catch (e, st) {
      AppLogger.warn(_kTag, 'screen time unavailable: $e');
      return 0;
    }
  }

  Future<int> _safeBgProcesses() async {
    try {
      final apps = await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.getRecentApps(limit: 20);
      return apps.length;
    } catch (e, st) {
      AppLogger.warn(_kTag, 'bg processes unavailable: $e');
      return 0;
    }
  }

  Future<bool> _safeBluetooth() async {
    try {
      return await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.isBluetoothEnabled();
    } catch (e, st) {
      AppLogger.warn(_kTag, 'bluetooth check failed: $e');
      return false;
    }
  }

  Future<bool> _safeGps() async {
    try {
      const ch = MethodChannel('com.o2launcher/bridge');
      final r = await ch.invokeMethod<bool>('isGpsEnabled');
      if (r != null) return r;
    } catch (_, st) {
      // Method not implemented on older Bridge.kt — not an error.
    }
    // Fallback: treat gpsEnabled as false when permission or method missing.
    return false;
  }

  Future<double> _safeTemperature() async {
    try {
      const ch = MethodChannel('com.o2launcher/bridge');
      final r = await ch.invokeMethod<dynamic>('getBatteryTemperature');
      if (r is num) {
        // Native may return tenth-degree C (e.g. 342 = 34.2C)
        // Heuristic: >100 => divide by 10.
        final v = r.toDouble();
        return v > 100 ? v / 10.0 : v;
      }
      if (r is String) {
        final v = double.tryParse(r) ?? 0.0;
        return v > 100 ? v / 10.0 : v;
      }
    } catch (_, st) {
      // Not implemented — graceful.
    }
    return 0.0;
  }

  Future<void> _insertSnapshot(WhySnapshot s) async {
    try {
      final db = await _database;
      await db.insert(
        _kTable,
        s.toMap()..remove('id'),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e, st) {
      AppLogger.error(_kTag, 'insert snapshot failed', e, st);
    }
  }

  /// Recent snapshots within [window] (default 1 h), ascending by time.
  Future<List<WhySnapshot>> getRecentSnapshots({
    Duration window = _kExplainWindow,
    int? limit,
  }) async {
    try {
      final db = await _database;
      final since = DateTime.now().millisecondsSinceEpoch - window.inMilliseconds;
      final rows = await db.query(
        _kTable,
        where: 'timestampMs >= ?',
        whereArgs: <Object?>[since],
        orderBy: 'timestampMs ASC',
        limit: limit,
      );
      return rows.map(WhySnapshot.fromMap).toList();
    } catch (e, st) {
      AppLogger.error(_kTag, 'getRecentSnapshots failed', e, st);
      return <WhySnapshot>[];
    }
  }

  /// All snapshots (for debug/export), newest first.
  Future<List<WhySnapshot>> getAllSnapshots({int limit = 200}) async {
    try {
      final db = await _database;
      final rows = await db.query(
        _kTable,
        orderBy: 'timestampMs DESC',
        limit: limit,
      );
      return rows.map(WhySnapshot.fromMap).toList();
    } catch (e, st) {
      AppLogger.error(_kTag, 'getAllSnapshots failed', e, st);
      return <WhySnapshot>[];
    }
  }

  /// Count snapshots in DB.
  Future<int> getSnapshotCount() async {
    try {
      final db = await _database;
      final r = await db.rawQuery('SELECT COUNT(*) as c FROM $_kTable');
      return (r.first['c'] as num?)?.toInt() ?? 0;
    } catch (e, st) {
      AppLogger.warn(_kTag, 'count failed: $e');
      return 0;
    }
  }

  /// Explain battery drop over [window] using Pearson + severity + regression.
  /// Returns null when not enough data or no drain.
  Future<WhyExplanation?> explainBatteryDrop({
    Duration window = _kExplainWindow,
  }) async {
    try {
      if (_isLiteMode) {
        AppLogger.debug(_kTag, 'explainBatteryDrop in liteMode — still computing');
      }
      final snaps = await getRecentSnapshots(window: window);
      if (snaps.length < _kMinSnapshotsForExplain) {
        AppLogger.debug(
          _kTag,
          'not enough snapshots (${snaps.length} < $_kMinSnapshotsForExplain)',
        );
        return WhyExplanation(
          totalBatteryDrop: 0,
          window: window,
          causes: const <WhyCause>[],
          generatedAt: DateTime.now(),
          snapshotCount: snaps.length,
        );
      }

      final totalDrop = (snaps.first.batteryLevel - snaps.last.batteryLevel)
          .clamp(0, 100)
          .toInt();

      // Offload heavy stats to isolate via compute.
      final payload = <String, dynamic>{
        'snapshots': snaps.map((s) => s.toMap()).toList(),
      };

      final List<Map<String, dynamic>> rawCauses =
          await compute(_computeCausesIsolate, payload);

      final causes = rawCauses.map(WhyCause.fromMap).toList();

      AppLogger.debug(
        _kTag,
        'explain: $totalDrop% drop over ${window.inMinutes}m, '
        '${snaps.length} samples, top=${causes.isNotEmpty ? causes.first.signal : 'none'}',
      );

      return WhyExplanation(
        totalBatteryDrop: totalDrop,
        window: window,
        causes: causes,
        generatedAt: DateTime.now(),
        snapshotCount: snaps.length,
      );
    } catch (e, st) {
      AppLogger.error(_kTag, 'explainBatteryDrop failed', e, st);
      return null;
    }
  }

  /// One-liner human summary for UI (e.g. "GPS caused ~11%").
  Future<String> explainBatteryDropSummary({
    Duration window = _kExplainWindow,
  }) async {
    final exp = await explainBatteryDrop(window: window);
    if (exp == null) return 'Unable to explain battery usage right now.';
    return exp.summary;
  }

  // ── Pruning ─────────────────────────────────────────────────────────────────

  Future<void> _maybePrune() async {
    try {
      final prefs = PrefsCache.instance;
      final last = prefs.getInt(_kLastPruneKey) ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - last < _kPruneKeep.inMilliseconds) return;
      await pruneOldSnapshots();
      await prefs.setInt(_kLastPruneKey, now);
    } catch (e, st) {
      AppLogger.warn(_kTag, 'maybePrune check failed: $e');
      // Fallback: still try prune once if check fails.
      try {
        await pruneOldSnapshots();
      } catch (e, st) { AppLogger.warn('WhyEngine', 'Caught: $e', e, st); }
    }
  }

  /// Delete snapshots older than [_kPruneKeep] (weekly prune).
  Future<int> pruneOldSnapshots() async {
    try {
      final db = await _database;
      final cutoff = DateTime.now().millisecondsSinceEpoch - _kPruneKeep.inMilliseconds;
      final n = await db.delete(
        _kTable,
        where: 'timestampMs < ?',
        whereArgs: <Object?>[cutoff],
      );
      if (n > 0) {
        AppLogger.info(_kTag, 'pruned $n snapshots older than 7 days');
      }
      // Vacuum-like: also cap at 3000 rows to bound storage.
      final count = await getSnapshotCount();
      if (count > 3000) {
        final toDelete = count - 3000;
        await db.delete(
          _kTable,
          where: 'id IN (SELECT id FROM $_kTable ORDER BY timestampMs ASC LIMIT ?)',
          whereArgs: <Object?>[toDelete],
        );
        AppLogger.info(_kTag, 'capped at 3000, removed $toDelete oldest');
      }
      return n;
    } catch (e, st) {
      AppLogger.error(_kTag, 'prune failed', e, st);
      return 0;
    }
  }

  /// Clear all snapshots — for settings / tests.
  Future<void> clearAll() async {
    try {
      final db = await _database;
      await db.delete(_kTable);
      AppLogger.info(_kTag, 'cleared all snapshots');
    } catch (e, st) {
      AppLogger.error(_kTag, 'clearAll failed', e, st);
    }
  }

  /// Called when liteMode toggles — pause/resume polling without restart.
  /// Prefer [notifyLiteModeChanged] (pushes the value); the legacy no-arg
  /// call re-reads prefs once (not per tick) when [refreshCache] is true.
  Future<void> onLiteModeChanged({bool refreshCache = true}) async {
    if (refreshCache) {
      try {
        _liteModeCache =
            // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getBool(_kLiteModeKey) ?? _liteModeCache ?? false;
      } catch (e, st) { AppLogger.error("Error", error: e, stackTrace: st); }
    }
    if (_isLiteMode) {
      _pollTimer?.cancel();
      _pollTimer = null;
      AppLogger.debug(_kTag, 'liteMode ON — polling stopped');
    } else {
      if (_initialized && _pollTimer == null && !_disposed) {
        await _startPolling();
      }
    }
  }

  /// Proper disposal — cancels timer, closes DB handle.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _pollTimer?.cancel();
    _pollTimer = null;
    _initialized = false;
    try {
      if (_db != null) {
        await _db!.close();
        _db = null;
        _dbCompleter = null;
      }
    } catch (e, st) {
      AppLogger.warn(_kTag, 'dispose db close failed: $e');
    }
    AppLogger.debug(_kTag, 'disposed');
  }
}

// Helper to avoid warnings about unawaited futures without importing pedantic.
void unawaited(Future<void> f) {}
