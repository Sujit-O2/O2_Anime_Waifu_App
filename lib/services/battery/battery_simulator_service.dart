import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';
import 'package:workmanager/workmanager.dart';

import 'package:anime_waifu/core/security/permission_request_queue.dart';
import 'package:anime_waifu/services/diagnostics/why_engine.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/utils/app_logger.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Battery What-if Simulator Service
//
// Model: Collect why_snapshots + battery 5-min samples
//   batteryΔ/h = β0 + β1*screen + β2*bt + β3*gps + β4*cpu
//   → predicts when toggling e.g. bt 1→0: Δh = |β2| / avgDrain
//   → range ±15% confidence band.
//
// Training data: why_engine's 5-min why_snapshots (battery, cpu, bt, gps,
//   screenTime). Needs 3 days history before "accurate"; falls back to
//   heuristic otherwise.
//
// Quality: why_engine reuse, isolate for OLS regression, permission-graceful,
//   PrefsCache + AppLogger, liteMode-aware, full dispose, no leaks.
// ─────────────────────────────────────────────────────────────────────────────

const String _kTag = 'BatterySimulator';
const String _kCoeffCacheKey = 'battery_sim_coeffs_v1';
const String _kLastTrainedKey = 'battery_sim_last_trained_ms';
const String _kWhyDbName = 'why_snapshots.db';
const String _kWhyTable = 'why_snapshots';

/// Minimum history for model to be considered accurate.
const Duration _kRequiredHistory = Duration(days: 3);
const int _kMinSamplesForAccurate =
    200; // ~ 16 h of perfect 5-min samples, but spaced → 3d heuristic
const int _kMinSamplesForTraining = 20; // absolute floor to even attempt OLS
const Duration _kHistoryWindow = Duration(days: 7);

/// AB31–AB60 hardening knobs (see ENHANCEMENT_PLAN.md).
const Duration _kIsolateTimeout = Duration(
  seconds: 15,
); // AB34: compute timeout
const int _kMaxGapMs = 3 * 3600 * 1000; // AB36: phone-off gap skewing baseline
const double _kBlipThreshold = 0.5; // AB41: +0.5% bump invalidates the window
const int _kMinWindowMs =
    3 * 60 * 1000; // AB43: min sample window (noise floor)
const int _kMaxWindowMs = 15 * 60 * 1000; // AB43: max window (doze/jitter cap)
const String _kHeuristicOverrideKey =
    'battery_sim_heuristic_override_v1'; // AB47: remote-config coeffs
const String _kBgTrainUniqueName = 'o2_battery_sim_train_6h'; // AB44
const String _kBgTrainTaskName =
    'com.o2launcher.task.BATTERY_SIM_TRAIN'; // AB44
const Duration _kMaxTrainBackoff = Duration(hours: 1); // AB50: backoff cap

/// Heuristic saving per hour when no history (% battery / h).
/// Used when <3 days history or regression fails / singular.
class _Heuristic {
  // Baseline idle drain + each feature contribution (magnitudes, positive).
  static const double baselinePerHour = 1.2; // %/h idle with everything off
  static const double screenPerHour = 4.5; // screen 1.0 → +4.5 %/h
  static const double btPerHour = 0.7; // bt on → +0.7 %/h
  static const double gpsPerHour = 1.4; // gps on → +1.4 %/h
  static const double cpuPerHour = 3.0; // cpu 1.0 (100%) → +3.0 %/h

  // Avg drain fallback if we have zero samples.
  static const double avgDrainFallback = 4.0; // %/h
}

// ─────────────────────────────────────────────────────────────────────────────
// Public models
// ─────────────────────────────────────────────────────────────────────────────

/// Feature names used in the regression. Keep stable strings for persistence.
class SimFeature {
  static const String screen = 'screen';
  static const String bluetooth = 'bluetooth';
  static const String gps = 'gps';
  static const String cpu = 'cpu';

  static const List<String> all = <String>[screen, bluetooth, gps, cpu];

  static String labelOf(String f) {
    switch (f) {
      case screen:
        return 'Screen';
      case bluetooth:
        return 'Bluetooth';
      case gps:
        return 'GPS / Location';
      case cpu:
        return 'CPU load';
      default:
        return f;
    }
  }
}

/// Coefficients for: y (%/h) = β0 + β1*screen + β2*bt + β3*gps + β4*cpu
/// y is negative when draining; betas are typically negative (more drain).
class RegressionCoefficients {
  final double beta0;
  final double beta1Screen;
  final double beta2Bt;
  final double beta3Gps;
  final double beta4Cpu;

  /// Avg drain magnitude (%/h, positive) computed from filtered samples.
  final double avgDrainPerHour;

  /// Number of samples used to fit.
  final int sampleCount;

  /// Duration of history covered (ms).
  final int historySpanMs;

  /// Whether these coeffs are from heuristic fallback (not OLS).
  final bool isHeuristic;

  /// When this model was trained.
  final DateTime trainedAt;

  /// Optional R² (0-1) if OLS produced it, else 0 for heuristic.
  final double rSquared;

  const RegressionCoefficients({
    required this.beta0,
    required this.beta1Screen,
    required this.beta2Bt,
    required this.beta3Gps,
    required this.beta4Cpu,
    required this.avgDrainPerHour,
    required this.sampleCount,
    required this.historySpanMs,
    required this.isHeuristic,
    required this.trainedAt,
    this.rSquared = 0.0,
  });

  double betaFor(String feature) {
    switch (feature) {
      case SimFeature.screen:
        return beta1Screen;
      case SimFeature.bluetooth:
        return beta2Bt;
      case SimFeature.gps:
        return beta3Gps;
      case SimFeature.cpu:
        return beta4Cpu;
      default:
        return 0.0;
    }
  }

  /// Saving per hour magnitude when toggling feature from→to.
  /// E.g. bt 1→0 with beta2=-0.7 → saving 0.7 %/h.
  double savingPerHour(String feature, double from, double to) {
    final beta = betaFor(feature);
    // y = ... + beta * x, so delta y = beta*(to - from)
    // saving = -delta y (positive when drain reduces)
    final deltaY = beta * (to - from);
    return -deltaY; // positive means saved
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'beta0': beta0,
    'beta1Screen': beta1Screen,
    'beta2Bt': beta2Bt,
    'beta3Gps': beta3Gps,
    'beta4Cpu': beta4Cpu,
    'avgDrainPerHour': avgDrainPerHour,
    'sampleCount': sampleCount,
    'historySpanMs': historySpanMs,
    'isHeuristic': isHeuristic,
    'trainedAtMs': trainedAt.millisecondsSinceEpoch,
    'rSquared': rSquared,
  };

  factory RegressionCoefficients.fromJson(Map<String, dynamic> j) =>
      RegressionCoefficients(
        beta0: (j['beta0'] as num).toDouble(),
        beta1Screen: (j['beta1Screen'] as num).toDouble(),
        beta2Bt: (j['beta2Bt'] as num).toDouble(),
        beta3Gps: (j['beta3Gps'] as num).toDouble(),
        beta4Cpu: (j['beta4Cpu'] as num).toDouble(),
        avgDrainPerHour: (j['avgDrainPerHour'] as num).toDouble(),
        sampleCount: (j['sampleCount'] as num).toInt(),
        historySpanMs: (j['historySpanMs'] as num).toInt(),
        isHeuristic: j['isHeuristic'] as bool? ?? false,
        trainedAt: DateTime.fromMillisecondsSinceEpoch(
          (j['trainedAtMs'] as num).toInt(),
        ),
        rSquared: (j['rSquared'] as num?)?.toDouble() ?? 0.0,
      );

  @override
  String toString() =>
      'Coeffs(β0=${beta0.toStringAsFixed(3)} β1=${beta1Screen.toStringAsFixed(3)} '
      'β2=${beta2Bt.toStringAsFixed(3)} β3=${beta3Gps.toStringAsFixed(3)} '
      'β4=${beta4Cpu.toStringAsFixed(3)} avgDrain=${avgDrainPerHour.toStringAsFixed(2)}%/h '
      'n=$sampleCount ${isHeuristic ? "[HEURISTIC]" : "R²=${rSquared.toStringAsFixed(2)}"})';
}

/// Result of a what-if simulation.
class WhatIfResult {
  /// Feature being toggled, e.g. 'bluetooth'.
  final String feature;

  /// Human label, e.g. 'Bluetooth'.
  final String featureLabel;

  /// From → to values (0/1 for bt/gps, 0-1 for screen/cpu).
  final double fromValue;
  final double toValue;

  /// Primary prediction: extra battery hours gained.
  /// Spec formula: Δh = savingPerHour / avgDrainPerHour
  final double deltaHours;

  /// ±15% confidence band.
  final double lowHours;
  final double highHours;

  /// Saving per hour magnitude (%/h).
  final double savingPerHour;

  /// Avg drain magnitude used as denominator (%/h, positive).
  final double avgDrainPerHour;

  /// Whether prediction used heuristic (true) or OLS model (false).
  final bool isHeuristic;

  /// Whether model has ≥3 days history (accurate) or fallback.
  final bool isAccurate;

  /// Extended life estimate if current battery level provided:
  ///   newLife = level/(avgDrain - saving) - level/avgDrain
  final double? extendedLifeHours;
  final double? extendedLow;
  final double? extendedHigh;

  /// Reason / note for UI.
  final String note;

  final RegressionCoefficients coefficients;

  const WhatIfResult({
    required this.feature,
    required this.featureLabel,
    required this.fromValue,
    required this.toValue,
    required this.deltaHours,
    required this.lowHours,
    required this.highHours,
    required this.savingPerHour,
    required this.avgDrainPerHour,
    required this.isHeuristic,
    required this.isAccurate,
    required this.coefficients,
    required this.note,
    this.extendedLifeHours,
    this.extendedLow,
    this.extendedHigh,
  });

  /// Human-readable summary for UI.
  String get summary {
    if (deltaHours.abs() < 0.01) {
      return 'No measurable change for ${featureLabel.toLowerCase()} toggle.';
    }
    final sign = deltaHours >= 0 ? '+' : '';
    final h = deltaHours.abs();
    final hrs = h >= 1
        ? '${h.toStringAsFixed(1)} h'
        : '${(h * 60).toStringAsFixed(0)} min';
    final range =
        '(${(lowHours.abs() * 60).toStringAsFixed(0)}–${(highHours.abs() * 60).toStringAsFixed(0)} min)';
    final acc = isAccurate ? 'model' : 'heuristic';
    final gainLoss = deltaHours >= 0 ? 'longer' : 'shorter';
    return '$sign$hrs $gainLoss $range • $acc';
  }

  /// Detailed description with both spec formula and extended life.
  String get detail {
    final buf = StringBuffer();
    final action = fromValue > toValue ? 'turning off' : 'turning on';
    buf.write(
      'Simulating $action ${featureLabel.toLowerCase()} (${fromValue.toStringAsFixed(1)}→${toValue.toStringAsFixed(1)}): ',
    );
    buf.write('saves ~${savingPerHour.toStringAsFixed(2)} %/h ');
    buf.write('at ${avgDrainPerHour.toStringAsFixed(2)} %/h avg drain → ');
    buf.write(
      'Δh = ${deltaHours.toStringAsFixed(2)} h '
      '[${lowHours.toStringAsFixed(2)} – ${highHours.toStringAsFixed(2)}] ±15%.',
    );
    final exLow = extendedLow;
    final exHigh = extendedHigh;
    if (extendedLifeHours case final lifeH?
        when exLow != null && exHigh != null) {
      buf.write(
        ' At current level, battery lasts ${lifeH.toStringAsFixed(2)} h longer '
        '[${exLow.toStringAsFixed(2)}–${exHigh.toStringAsFixed(2)}].',
      );
    }
    buf.write(isHeuristic ? ' (heuristic)' : ' (learned model)');
    return buf.toString();
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'feature': feature,
    'featureLabel': featureLabel,
    'fromValue': fromValue,
    'toValue': toValue,
    'deltaHours': deltaHours,
    'lowHours': lowHours,
    'highHours': highHours,
    'savingPerHour': savingPerHour,
    'avgDrainPerHour': avgDrainPerHour,
    'isHeuristic': isHeuristic,
    'isAccurate': isAccurate,
    'extendedLifeHours': extendedLifeHours,
    'extendedLow': extendedLow,
    'extendedHigh': extendedHigh,
    'note': note,
    'coefficients': coefficients.toJson(),
    'summary': summary,
  };
}

/// Status snapshot for settings/debug UI.
class BatterySimStatus {
  final int snapshotCount;
  final Duration historySpan;
  final bool isAccurate;
  final bool isHeuristic;
  final RegressionCoefficients? coefficients;
  final DateTime? lastTrainedAt;
  final Map<String, bool> permissions;

  const BatterySimStatus({
    required this.snapshotCount,
    required this.historySpan,
    required this.isAccurate,
    required this.isHeuristic,
    required this.coefficients,
    required this.lastTrainedAt,
    required this.permissions,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
    'snapshotCount': snapshotCount,
    'historySpanMs': historySpan.inMilliseconds,
    'historyDays': historySpan.inHours / 24.0,
    'isAccurate': isAccurate,
    'isHeuristic': isHeuristic,
    'coefficients': coefficients?.toJson(),
    'lastTrainedAt': lastTrainedAt?.toIso8601String(),
    'permissions': permissions,
  };
}

// ─────────────────────────────────────────────────────────────────────────────
// Isolate payload + pure regression
// ─────────────────────────────────────────────────────────────────────────────

/// Top-level isolate entry — must be pure, no AppLogger/PrefsCache.
@pragma('vm:entry-point')
Map<String, dynamic> _regressionIsolate(Map<String, dynamic> args) {
  // AB33: accept a single raw JSON string (one cheap port transfer) instead
  // of a List<Map> (N map copies across the isolate port). A Uint8List of the
  // same UTF-8 bytes would be equivalent; String keeps decoding trivial.
  // Legacy List<Map> payloads are still accepted for back-compat.
  final Object? payload = args['snapshotsJson'] ?? args['snapshots'];
  final List<dynamic> raw;
  if (payload is String) {
    raw = jsonDecode(payload) as List<dynamic>;
  } else {
    raw = payload as List<dynamic>;
  }
  final snaps =
      raw
          .map((e) => WhySnapshot.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList()
        ..sort((a, b) => a.timestampMs.compareTo(b.timestampMs));

  if (snaps.length < 2) {
    return _heuristicFallbackMap(
      sampleCount: snaps.length,
      historySpanMs: 0,
      rSquared: 0,
    );
  }

  final historySpanMs = snaps.last.timestampMs - snaps.first.timestampMs;

  // AB36: detect phone-off gaps. The wall-clock span includes time the phone
  // was off, which skews the baseline; surfaced via maxGapMs + isolateWarning
  // (AB38) so the main thread can log and discount it.
  int maxGapMs = 0;
  for (int i = 1; i < snaps.length; i++) {
    final gap = snaps[i].timestampMs - snaps[i - 1].timestampMs;
    if (gap > maxGapMs) maxGapMs = gap;
  }
  String? isolateWarning;
  if (maxGapMs > _kMaxGapMs) {
    isolateWarning =
        'time gap ${(maxGapMs / 3600000).toStringAsFixed(1)}h exceeds 3h '
        '(phone likely off); baseline span ${historySpanMs}ms is skewed';
  }

  // Build samples: y = batteryΔ/h, x1..x4
  final List<double> ys = <double>[];
  final List<List<double>> xs =
      <List<double>>[]; // each row: [screen, bt, gps, cpu]
  final List<double> drains = <double>[]; // for avgDrain magnitude

  for (int i = 1; i < snaps.length; i++) {
    final prev = snaps[i - 1];
    final curr = snaps[i];
    final dtMs = curr.timestampMs - prev.timestampMs;
    // AB43: accept only 3..15 min intervals — sub-3-min windows are mostly
    // quantization noise; >15 min spans doze/phone-off gaps (see AB36).
    if (dtMs < _kMinWindowMs || dtMs > _kMaxWindowMs) continue;
    // AB41: any plug-in event invalidates the window — charging flags can lag
    // the actual plug-in, so this runs before the blip filter below.
    if (curr.isCharging || prev.isCharging) continue;

    final dBattery = curr.batteryLevel - prev.batteryLevel; // negative = drain
    // Filter unrealistic jumps (e.g. battery recalibration)
    if (dBattery.abs() > 10) continue;
    // AB41: filter small charging blips — any +0.5% bump means the device was
    // briefly on power even if isCharging wasn't sampled as true.
    if (dBattery > _kBlipThreshold) continue;

    final y = dBattery * 3600000.0 / dtMs; // %/h, negative drain
    // Outlier: >30%/h drain impossible under normal use (except heavy gaming)
    if (y < -40 || y > 5) continue;

    // screen fraction 0..1 (deltaMs / dtMs)
    double screen = 0.0;
    final dScreen = curr.screenTimeMs - prev.screenTimeMs;
    if (dScreen >= 0 && dScreen <= dtMs + 2000) {
      screen = (dScreen / dtMs).clamp(0.0, 1.0);
    } else if (dScreen < 0) {
      // daily reset → 0
      screen = 0.0;
    } else {
      screen = (dScreen / dtMs).clamp(0.0, 1.0);
    }

    final bt = curr.bluetoothEnabled ? 1.0 : 0.0;
    final gps = curr.gpsEnabled ? 1.0 : 0.0;
    final cpu = (curr.cpuPercent / 100.0).clamp(0.0, 1.0);

    ys.add(y);
    xs.add(<double>[screen, bt, gps, cpu]);
    if (y < 0) drains.add(-y);
  }

  if (ys.length < _kMinSamplesForTraining) {
    return _heuristicFallbackMap(
      sampleCount: ys.length,
      historySpanMs: historySpanMs,
      rSquared: 0,
      warning: isolateWarning,
      maxGapMs: maxGapMs,
    );
  }

  final avgDrain = drains.isEmpty
      ? _Heuristic.avgDrainFallback
      : drains.reduce((a, b) => a + b) / drains.length;

  // OLS: X is n x p where p=5 (intercept + 4 features)
  // Solve (XᵀX) β = Xᵀy
  const pDim = 5;
  final n = ys.length;

  // Build XtX (p x p) and Xty (p)
  final xtx = List<List<double>>.generate(
    pDim,
    (_) => List<double>.filled(pDim, 0.0),
  );
  final xty = List<double>.filled(pDim, 0.0);

  for (int i = 0; i < n; i++) {
    final y = ys[i];
    final row = xs[i];
    // x vector with intercept
    final x = <double>[1.0, row[0], row[1], row[2], row[3]];
    for (int r = 0; r < pDim; r++) {
      xty[r] += x[r] * y;
      for (int c = 0; c < pDim; c++) {
        xtx[r][c] += x[r] * x[c];
      }
    }
  }

  // AB51: dynamic ridge parameterized by the XtX condition-number proxy
  // (max/min diagonal ratio). Colinear bt/gps columns inflate the ratio, so we
  // start higher on ill-conditioned matrices; a ladder retries with stronger
  // regularization before giving up to the heuristic fallback.
  double maxDiag = 0.0;
  double minDiag = double.infinity;
  for (int i = 0; i < pDim; i++) {
    final d = xtx[i][i].abs();
    if (d > maxDiag) maxDiag = d;
    if (d < minDiag) minDiag = d;
  }
  final condProxy = minDiag > 1e-12 ? maxDiag / minDiag : double.infinity;
  const ridgeLadder = <double>[1e-6, 1e-4, 1e-2, 1e-1];
  int startIdx = 0;
  if (condProxy > 1e9) {
    startIdx = 2;
  } else if (condProxy > 1e6) {
    startIdx = 1;
  }
  List<double>? beta;
  double ridgeUsed = ridgeLadder[startIdx];
  for (int k = startIdx; k < ridgeLadder.length && beta == null; k++) {
    ridgeUsed = ridgeLadder[k];
    final reg = List<List<double>>.generate(
      pDim,
      (r) => List<double>.from(xtx[r]),
    );
    for (int i = 0; i < pDim; i++) {
      reg[i][i] += ridgeUsed;
    }
    beta = _solveLinearSystem(reg, xty);
  }
  if (beta == null) {
    return _heuristicFallbackMap(
      sampleCount: n,
      historySpanMs: historySpanMs,
      avgDrain: avgDrain,
      rSquared: 0,
      warning:
          isolateWarning ??
          'singular XtX even at ridge $ridgeUsed '
              '(cond~${condProxy.toStringAsExponential(1)})',
      maxGapMs: maxGapMs,
    );
  }
  if (ridgeUsed > 1e-6) {
    isolateWarning =
        '${isolateWarning != null ? '$isolateWarning; ' : ''}'
        'elevated ridge $ridgeUsed (cond~${condProxy.toStringAsExponential(1)})';
  }

  // Clamp betas to plausible ranges to avoid wild extrapolation from noisy data
  // betas should be <=0 (more usage → more drain). Allow small positive noise but clamp.
  double clampBeta(double v, double minNeg, double maxPos) =>
      v.clamp(minNeg, maxPos);
  final b0 = clampBeta(beta[0], -10.0, 0.5);
  final b1 = clampBeta(beta[1], -12.0, 0.5);
  final b2 = clampBeta(beta[2], -5.0, 0.5);
  final b3 = clampBeta(beta[3], -5.0, 0.5);
  final b4 = clampBeta(beta[4], -8.0, 0.5);

  // R² computation (optional quality metric).
  // AB48: zero-variance datasets (ssTot == 0, e.g. flat idle drain) make R²
  // 0/0 → NaN. Guard explicitly: a perfectly flat prediction scores 1.0 so
  // callers don't misread NaN/0 as "bad fit".
  double r2 = 0.0;
  try {
    double yMean = 0;
    for (final v in ys) yMean += v;
    yMean /= n;
    double ssTot = 0;
    double ssRes = 0;
    for (int i = 0; i < n; i++) {
      final row = xs[i];
      final pred = b0 + b1 * row[0] + b2 * row[1] + b3 * row[2] + b4 * row[3];
      ssTot += (ys[i] - yMean) * (ys[i] - yMean);
      ssRes += (ys[i] - pred) * (ys[i] - pred);
    }
    if (ssTot <= 1e-9) {
      r2 = ssRes <= 1e-9 ? 1.0 : 0.0;
      isolateWarning =
          '${isolateWarning != null ? '$isolateWarning; ' : ''}'
          'zero-variance dataset (ssTot~0) — R²=${r2.toStringAsFixed(1)} by definition';
    } else {
      r2 = (1 - ssRes / ssTot).clamp(0.0, 1.0);
    }
  } catch (e) {
    r2 = 0.0;
  }

  // If model is nonsense (all coefficients ~0, R² ~0 and avgDrain tiny), fallback
  final allNearZero =
      [b1, b2, b3, b4].every((v) => v.abs() < 0.05) && r2 < 0.02;
  if (allNearZero && n < _kMinSamplesForAccurate) {
    return _heuristicFallbackMap(
      sampleCount: n,
      historySpanMs: historySpanMs,
      avgDrain: avgDrain,
      rSquared: r2,
    );
  }

  final result = <String, dynamic>{
    'beta0': b0,
    'beta1Screen': b1,
    'beta2Bt': b2,
    'beta3Gps': b3,
    'beta4Cpu': b4,
    'avgDrainPerHour': avgDrain.clamp(0.5, 30.0),
    'sampleCount': n,
    'historySpanMs': historySpanMs,
    'isHeuristic': false,
    'rSquared': r2,
    // AB36/AB38: gap size + human-readable isolate warnings for main-thread logs.
    'maxGapMs': maxGapMs,
  };
  final warning = isolateWarning;
  if (warning != null) {
    result['isolateWarning'] = warning;
  }
  return result;
}

Map<String, dynamic> _heuristicFallbackMap({
  required int sampleCount,
  required int historySpanMs,
  double avgDrain = _Heuristic.avgDrainFallback,
  double rSquared = 0.0,
  String? warning,
  int maxGapMs = 0,
}) {
  final result = <String, dynamic>{
    'beta0': -_Heuristic.baselinePerHour,
    'beta1Screen': -_Heuristic.screenPerHour,
    'beta2Bt': -_Heuristic.btPerHour,
    'beta3Gps': -_Heuristic.gpsPerHour,
    'beta4Cpu': -_Heuristic.cpuPerHour,
    'avgDrainPerHour': avgDrain,
    'sampleCount': sampleCount,
    'historySpanMs': historySpanMs,
    'isHeuristic': true,
    'rSquared': rSquared,
    'maxGapMs': maxGapMs,
  };
  final w = warning;
  if (w != null) {
    result['isolateWarning'] = w;
  }
  return result;
}

/// Gaussian elimination with partial pivoting for p×p symmetric positive-definite
/// (with ridge it always should be). Returns null if singular.
///
/// AB40 — vectorized-math note: p is fixed at 5, so a BLAS/vectorized
/// dependency (or dart:ffi LAPACK binding) would add binary size, isolate
/// spawn cost, and FFI overhead far beyond the ~125 flops this loop needs.
/// Hand-rolled elimination stays dependency-free and isolate-safe; revisit
/// only if the feature count grows past ~50.
///
/// AB52: the augmented matrix is pre-allocated once as a flat [Float64List]
/// (n×(n+1)) instead of N growable row lists — one allocation, no per-row
/// GC churn inside the isolate.
List<double>? _solveLinearSystem(List<List<double>> a, List<double> b) {
  final n = b.length;
  // Pre-allocated augmented matrix: m[row * stride + col], stride = n + 1.
  final stride = n + 1;
  final m = Float64List(n * stride);
  for (int i = 0; i < n; i++) {
    for (int j = 0; j < n; j++) {
      m[i * stride + j] = a[i][j];
    }
    m[i * stride + n] = b[i];
  }

  for (int col = 0; col < n; col++) {
    // Pivot
    int pivot = col;
    double maxAbs = m[col * stride + col].abs();
    for (int row = col + 1; row < n; row++) {
      final v = m[row * stride + col].abs();
      if (v > maxAbs) {
        maxAbs = v;
        pivot = row;
      }
    }
    if (maxAbs < 1e-12) return null;
    if (pivot != col) {
      for (int j = col; j < stride; j++) {
        final tmp = m[col * stride + j];
        m[col * stride + j] = m[pivot * stride + j];
        m[pivot * stride + j] = tmp;
      }
    }
    // Normalize pivot row
    final piv = m[col * stride + col];
    for (int j = col; j < stride; j++) {
      m[col * stride + j] /= piv;
    }
    // Eliminate other rows
    for (int row = 0; row < n; row++) {
      if (row == col) continue;
      final factor = m[row * stride + col];
      if (factor == 0) continue;
      for (int j = col; j < stride; j++) {
        m[row * stride + j] -= factor * m[col * stride + j];
      }
    }
  }

  return List<double>.generate(n, (i) => m[i * stride + n]);
}

// ─────────────────────────────────────────────────────────────────────────────
// Service
// ─────────────────────────────────────────────────────────────────────────────

class BatterySimulatorService {
  BatterySimulatorService._();
  static final BatterySimulatorService instance = BatterySimulatorService._();

  bool _initialized = false;
  bool _disposed = false;
  bool _isTraining = false;
  RegressionCoefficients? _cachedCoeffs;
  Timer? _refreshTimer;

  // AB31: shared init future — concurrent init() callers await the same
  // future (lock) instead of racing into double timers / double trains.
  Future<void>? _initFuture;
  // AB45: cached liteMode value — ticks read this instead of PrefsCache.
  bool? _liteModeCache;
  // AB49: reactive coefficient updates for UI.
  StreamController<RegressionCoefficients>? _coeffsController;
  // AB50: backoff for repeated training failures (corrupt-cache cold starts).
  int _trainFailures = 0;
  DateTime? _trainBackoffUntil;

  bool get isInitialized => _initialized;
  bool get isDisposed => _disposed;

  /// AB49: emits every newly trained (or fallback) coefficient set.
  Stream<RegressionCoefficients> get onCoefficients {
    _coeffsController ??= StreamController<RegressionCoefficients>.broadcast();
    return _coeffsController!.stream;
  }

  RegressionCoefficients? get latestCoefficients => _cachedCoeffs;

  bool get _isLiteMode {
    // AB45: prefer the listener-pushed value; read PrefsCache at most once
    // per process until notifyLiteModeChanged() pushes a fresh value.
    final cached = _liteModeCache;
    if (cached != null) return cached;
    try {
      final v = PrefsCache.instance.getBool('lite_mode_enabled_v1') ?? false;
      _liteModeCache = v;
      return v;
    } catch (e) {
      return false;
    }
  }

  /// AB45: value-listener entry point — call when liteMode toggles (see
  /// SettingsProvider.toggleLiteMode) so ticks never re-read PrefsCache.
  void notifyLiteModeChanged(bool enabled) {
    _liteModeCache = enabled;
    unawaited(_applyLiteModeChanged());
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  /// Initialize: load cached coeffs, optionally trigger background training
  /// if history exists. Safe to call multiple times, including concurrently
  /// (AB31: late callers await the in-flight init future).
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
      await _loadCachedCoeffs();
      _initialized = true;
      AppLogger.debug(
        _kTag,
        'init cached=${_cachedCoeffs != null} heuristic=${_cachedCoeffs?.isHeuristic}',
      );

      // Periodic refresh every 6h (respects liteMode)
      _refreshTimer?.cancel();
      if (!_isLiteMode) {
        _refreshTimer = Timer.periodic(const Duration(hours: 6), (_) async {
          if (_disposed || _isLiteMode || _isTraining) return;
          try {
            await trainModel();
          } catch (e) {
            AppLogger.debug(_kTag, 'periodic train failed: $e');
          }
        });
      }
      // AB44: Doze-safe background retraining; the Timer above stays as the
      // foreground fallback on platforms without Workmanager.
      unawaited(scheduleBackgroundTraining());

      // Kick off a training pass in background if we have no cache or cache is old (>12h)
      final cached = _cachedCoeffs;
      final needsTrain =
          cached == null ||
          DateTime.now().difference(cached.trainedAt).inHours > 12;
      if (needsTrain) {
        // Don't block init; train async.
        unawaited(
          trainModel().then((c) {
            AppLogger.debug(_kTag, 'background train done: $c');
          }),
        );
      }
    } catch (e, st) {
      AppLogger.error(_kTag, 'init failed', e, st);
    }
  }

  Future<void> _loadCachedCoeffs() async {
    try {
      final prefs = PrefsCache.instance;
      final raw = prefs.getString(_kCoeffCacheKey);
      if (raw == null || raw.isEmpty) return;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final coeffs = RegressionCoefficients.fromJson(j);

      // AB37: Maximum TTL of 7 days before falling back to heuristics.
      final age = DateTime.now().difference(coeffs.trainedAt);
      if (age.inDays > 7 && !coeffs.isHeuristic) {
        AppLogger.warn(
          _kTag,
          'cached coeffs expired (age: ${age.inDays} days). Falling back to heuristic/retrain.',
        );
        _cachedCoeffs = null;
        return;
      }

      _cachedCoeffs = coeffs;
      AppLogger.debug(_kTag, 'loaded cached coeffs: $_cachedCoeffs');
    } catch (e) {
      AppLogger.warn(_kTag, 'load cached coeffs failed: $e');
      _cachedCoeffs = null;
    }
  }

  Future<void> _saveCachedCoeffs(RegressionCoefficients c) async {
    int retryCount = 0;
    while (retryCount < 3) {
      try {
        final prefs = PrefsCache.instance;
        await prefs.setString(_kCoeffCacheKey, jsonEncode(c.toJson()));
        await prefs.setInt(
          _kLastTrainedKey,
          c.trainedAt.millisecondsSinceEpoch,
        );
        _cachedCoeffs = c;
        // AB49: push reactive update (guarded — controller may be closed).
        try {
          final ctrl = _coeffsController;
          if (ctrl != null && !ctrl.isClosed) ctrl.add(c);
        } catch (e, st) {
          AppLogger.error('Error', '', e, st);
        }
        return; // Success, exit
      } catch (e, st) {
        retryCount++;
        AppLogger.warn(
          _kTag,
          'save cached coeffs failed (attempt $retryCount): $e',
        );
        if (retryCount >= 3) {
          AppLogger.error(_kTag, 'save cached coeffs exhausted retries', e, st);
          throw Exception(
            'Failed to save cached battery coeffs after 3 attempts: $e',
          );
        }
        await Future.delayed(Duration(milliseconds: 500 * retryCount));
      }
    }
  }

  /// Called when liteMode toggles — pause/resume periodic training.
  /// Prefer [notifyLiteModeChanged] (pushes the value); this legacy entry
  /// point re-reads prefs once and then applies the same path.
  Future<void> onLiteModeChanged() async {
    if (_disposed) return;
    try {
      _liteModeCache =
          PrefsCache.instance.getBool('lite_mode_enabled_v1') ??
          _liteModeCache ??
          false;
    } catch (e, st) {
      AppLogger.error('Error', '', e, st);
    }
    await _applyLiteModeChanged();
  }

  Future<void> _applyLiteModeChanged() async {
    if (_disposed) return;
    if (_isLiteMode) {
      _refreshTimer?.cancel();
      _refreshTimer = null;
      AppLogger.debug(_kTag, 'liteMode ON — periodic train paused');
    } else if (_initialized && _refreshTimer == null) {
      _refreshTimer = Timer.periodic(const Duration(hours: 6), (_) async {
        if (_disposed || _isTraining) return;
        await trainModel();
      });
      AppLogger.debug(_kTag, 'liteMode OFF — periodic train resumed');
    }
  }

  /// AB44: schedule Doze-safe background retraining via Workmanager.
  /// The 6h foreground [Timer] remains the fallback; failures here never
  /// break init (Workmanager may be uninitialized on some flavors).
  /// NOTE: the task name must be claimed in the app's Workmanager
  /// callbackDispatcher to actually run; until then this is a no-op
  /// registration and the Timer path does the work.
  Future<void> scheduleBackgroundTraining() async {
    try {
      await Workmanager().registerPeriodicTask(
        _kBgTrainUniqueName,
        _kBgTrainTaskName,
        frequency: const Duration(hours: 6),
        constraints: Constraints(networkType: NetworkType.notRequired),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        initialDelay: const Duration(minutes: 20),
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 15),
      );
      AppLogger.info(_kTag, 'background training scheduled via Workmanager');
    } catch (e) {
      AppLogger.warn(
        _kTag,
        'Workmanager schedule failed — foreground Timer remains: $e',
      );
    }
  }

  /// AB44: cancel the Workmanager background task (e.g. on logout/dispose).
  Future<void> cancelBackgroundTraining() async {
    try {
      await Workmanager().cancelByUniqueName(_kBgTrainUniqueName);
    } catch (e) {
      AppLogger.debug(_kTag, 'cancel background training failed: $e');
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _initialized = false;
    _refreshTimer?.cancel();
    _refreshTimer = null;
    _cachedCoeffs = null;
    // AB46: never leave the training mutex held across dispose — a train
    // racing dispose must not wedge the singleton for the next init.
    _isTraining = false;
    _trainBackoffUntil = null;
    await cancelBackgroundTraining();
    try {
      await _coeffsController?.close();
    } catch (e, st) {
      AppLogger.error('Error', '', e, st);
    }
    _coeffsController = null;
    AppLogger.debug(_kTag, 'disposed');
  }

  // ── Permissions (graceful) ─────────────────────────────────────────────────

  /// Checks relevant permissions without prompting.
  /// Returns map of permission name → granted.
  Future<Map<String, bool>> checkPermissions() async {
    final out = <String, bool>{};
    try {
      // Battery / general
      out['battery'] = true; // always readable via AndroidBridge/battery_plus

      // Usage stats (screen time) — via AndroidBridge
      try {
        out['usageAccess'] = await AndroidBridge.instance.hasUsageAccess();
      } catch (e) {
        out['usageAccess'] = false;
      }

      // Location for GPS signal correlation
      try {
        final s = await Permission.locationWhenInUse.status;
        out['location'] = s.isGranted || s.isLimited;
      } catch (e) {
        out['location'] = false;
      }

      // Bluetooth (Android 12+ needs nearbyDevices / bluetoothConnect)
      try {
        // permission_handler exposes bluetoothConnect on Android
        final s = await Permission.bluetoothConnect.status;
        out['bluetooth'] = s.isGranted || s.isLimited;
      } catch (e, stackTrace) {
        AppLogger.warn(_kTag, 'bluetoothConnect check failed', e, stackTrace);
        // Fallback: try bluetooth permission name via AndroidBridge check
        try {
          out['bluetooth'] = await AndroidBridge.instance
              .isBluetoothEnabled()
              .then((_) => true);
        } catch (e, stackTrace) {
          AppLogger.warn(
            _kTag,
            'isBluetoothEnabled fallback failed',
            e,
            stackTrace,
          );
          out['bluetooth'] = true; // best-effort, don't block model
        }
      }

      // Notifications not needed for this service — skip.
    } catch (e) {
      AppLogger.warn(_kTag, 'checkPermissions failed: $e');
    }
    AppLogger.debug(_kTag, 'permissions: $out');
    return out;
  }

  /// Request missing permissions gracefully. Returns updated map.
  /// Never throws — AB39: failures yield [AppLogger.warn] entries (not silent
  /// debug logs) and the returned map tells the caller what's still missing.
  Future<Map<String, bool>> requestPermissions() async {
    final result = await checkPermissions();
    try {
      // Location
      if (result['location'] == false) {
        try {
          final s = await PermissionRequestQueue.run(
            () => Permission.locationWhenInUse.request(),
          );
          result['location'] = s.isGranted || s.isLimited;
        } catch (e) {
          // AB39: warn instead of swallowing — caller/UI can react.
          AppLogger.warn(_kTag, 'location permission request failed: $e');
        }
      }
      // Bluetooth
      if (result['bluetooth'] == false) {
        try {
          final s = await PermissionRequestQueue.run(
            () => Permission.bluetoothConnect.request(),
          );
          result['bluetooth'] = s.isGranted || s.isLimited;
        } catch (e) {
          // AB39: warn instead of swallowing.
          AppLogger.warn(_kTag, 'bluetooth permission request failed: $e');
        }
      }
      // Usage access has no runtime dialog — guide user to settings if needed.
      if (result['usageAccess'] == false) {
        AppLogger.warn(
          _kTag,
          'usageAccess requires system settings grant — screen-time signal degraded until enabled',
        );
        // Caller can invokeAndroidBridge.instance.openUsageAccessSettings() if desired.
      }
      // AB39: summarize anything still missing as a warning, not silence.
      final missing = result.entries
          .where((e) => e.value == false)
          .map((e) => e.key)
          .toList();
      if (missing.isNotEmpty) {
        AppLogger.warn(
          _kTag,
          'requestPermissions incomplete — still missing: ${missing.join(', ')}',
        );
      }
    } catch (e, st) {
      AppLogger.error(_kTag, 'requestPermissions failed', e, st);
    }
    return result;
  }

  /// Convenience: open system Usage Access settings (screen time).
  Future<void> openUsageAccessSettings() async {
    try {
      await AndroidBridge.instance.openUsageAccessSettings();
    } catch (e) {
      AppLogger.warn(_kTag, 'openUsageAccessSettings failed: $e');
    }
  }

  // ── History / accuracy ─────────────────────────────────────────────────────

  /// Number of snapshots currently stored (why_snapshots DB).
  Future<int> getSnapshotCount() async {
    try {
      // Prefer WhyEngine's count if initialized, else direct DB query.
      try {
        if (WhyEngine.instance.isInitialized) {
          return await WhyEngine.instance.getSnapshotCount();
        }
      } catch (e, st) {
        AppLogger.warn('BatterySimulator', 'Caught: $e', e, st);
      }
      return await _directSnapshotCount();
    } catch (e) {
      AppLogger.warn(_kTag, 'getSnapshotCount failed: $e');
      return 0;
    }
  }

  Future<int> _directSnapshotCount() async {
    try {
      final dir = await getDatabasesPath();
      final path = p.join(dir, _kWhyDbName);
      final db = await openDatabase(
        path,
        readOnly: true,
        singleInstance: false,
      );
      try {
        final r = await db.rawQuery('SELECT COUNT(*) as c FROM $_kWhyTable');
        return (r.first['c'] as num?)?.toInt() ?? 0;
      } finally {
        await db.close();
      }
    } catch (e) {
      return 0;
    }
  }

  Future<List<WhySnapshot>> _fetchSnapshots(Duration window) async {
    // Try WhyEngine API first (handles DB init, pruning, etc.)
    try {
      if (WhyEngine.instance.isInitialized) {
        final snaps = await WhyEngine.instance.getRecentSnapshots(
          window: window,
        );
        if (snaps.isNotEmpty) return snaps;
      }
    } catch (e) {
      AppLogger.debug(_kTag, 'WhyEngine fetch failed, trying direct DB: $e');
    }
    // Direct DB fallback
    try {
      final dir = await getDatabasesPath();
      final path = p.join(dir, _kWhyDbName);
      final db = await openDatabase(
        path,
        readOnly: true,
        singleInstance: false,
      );
      try {
        final since =
            DateTime.now().millisecondsSinceEpoch - window.inMilliseconds;
        final rows = await db.query(
          _kWhyTable,
          where: 'timestampMs >= ?',
          whereArgs: <Object?>[since],
          orderBy: 'timestampMs ASC',
        );
        return rows.map(WhySnapshot.fromMap).toList();
      } finally {
        await db.close();
      }
    } catch (e) {
      AppLogger.warn(_kTag, 'direct DB fetch failed: $e');
      return <WhySnapshot>[];
    }
  }

  /// Returns (count, span, isAccurate) for UI.
  Future<({int count, Duration span, bool isAccurate})> getHistoryInfo() async {
    try {
      final snaps = await _fetchSnapshots(_kHistoryWindow);
      if (snaps.isEmpty)
        return (count: 0, span: Duration.zero, isAccurate: false);
      snaps.sort((a, b) => a.timestampMs.compareTo(b.timestampMs));
      final span = Duration(
        milliseconds: snaps.last.timestampMs - snaps.first.timestampMs,
      );
      final isAccurate =
          span >= _kRequiredHistory && snaps.length >= _kMinSamplesForAccurate;
      return (count: snaps.length, span: span, isAccurate: isAccurate);
    } catch (e) {
      AppLogger.warn(_kTag, 'getHistoryInfo failed: $e');
      return (count: 0, span: Duration.zero, isAccurate: false);
    }
  }

  /// True when we have ≥3 days of history and enough samples for a trustworthy model.
  Future<bool> hasEnoughHistory() async {
    final info = await getHistoryInfo();
    return info.isAccurate;
  }

  // ── Training ───────────────────────────────────────────────────────────────

  /// Train (or retrain) the regression model.
  /// Returns coefficients (heuristic fallback if insufficient data or OLS fails).
  /// Uses isolate via [compute] for heavy math, never blocks UI.
  Future<RegressionCoefficients> trainModel({bool forceRefresh = false}) async {
    if (_disposed) {
      AppLogger.warn(_kTag, 'trainModel called after dispose');
      return _applyRemoteHeuristicOverrides(
        _heuristicCoeffs(historySpanMs: 0, sampleCount: 0),
      );
    }
    if (_isTraining) {
      AppLogger.debug(_kTag, 'train already in progress — returning cached');
      final c1 = _cachedCoeffs;
      if (c1 != null) return c1;
      // Wait briefly for in-flight training
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final c2 = _cachedCoeffs;
      if (c2 != null) return c2;
    }
    // AB50: back off after repeated failures (e.g. corrupt-cache cold start
    // boot loop). forceRefresh bypasses for explicit user retrain.
    final backoffUntil = _trainBackoffUntil;
    if (!forceRefresh &&
        backoffUntil != null &&
        DateTime.now().isBefore(backoffUntil)) {
      AppLogger.debug(
        _kTag,
        'train backoff active until $backoffUntil — returning cached/heuristic',
      );
      final c3 = _cachedCoeffs;
      if (c3 != null) return c3;
      return _applyRemoteHeuristicOverrides(
        _heuristicCoeffs(historySpanMs: 0, sampleCount: 0),
      );
    }
    _isTraining = true;
    try {
      // Respect liteMode: still allow training on demand, but log.
      if (_isLiteMode) {
        AppLogger.debug(
          _kTag,
          'trainModel in liteMode — will still compute but may be stale',
        );
      }

      final snaps = await _fetchSnapshots(_kHistoryWindow);
      AppLogger.debug(
        _kTag,
        'training with ${snaps.length} snapshots (window 7d)',
      );

      if (snaps.length < 2) {
        final h = _applyRemoteHeuristicOverrides(
          _heuristicCoeffs(historySpanMs: 0, sampleCount: snaps.length),
        );
        await _saveCachedCoeffs(h);
        return h;
      }

      // AB33: single JSON string transfer instead of List<Map> copies.
      final payload = <String, dynamic>{
        'snapshotsJson': jsonEncode(snaps.map((s) => s.toMap()).toList()),
      };

      Map<String, dynamic> raw;
      try {
        // AB34: bound isolate work — a crash or hang degrades to heuristic,
        // never to a stuck training mutex (finally below always releases).
        raw = await compute(
          _regressionIsolate,
          payload,
        ).timeout(_kIsolateTimeout);
      } on TimeoutException catch (e) {
        _noteTrainFailure();
        return await _fallbackHeuristic(
          snaps,
          'regression isolate timeout after ${_kIsolateTimeout.inSeconds}s ($e)',
        );
      } catch (e, st) {
        _noteTrainFailure();
        AppLogger.error(
          _kTag,
          'isolate regression failed, using heuristic',
          e,
          st,
        );
        return await _fallbackHeuristic(snaps, 'regression isolate crash: $e');
      }

      // AB38: surface isolate-side warning strings on the main thread.
      final isolateWarning = raw['isolateWarning'] as String?;
      if (isolateWarning != null && isolateWarning.isNotEmpty) {
        AppLogger.warn(_kTag, 'regression isolate: $isolateWarning');
      }
      // AB36: flag phone-off gaps that skew the baseline span.
      final maxGapMs = (raw['maxGapMs'] as num?)?.toInt() ?? 0;
      if (maxGapMs > _kMaxGapMs) {
        AppLogger.warn(
          _kTag,
          'battery history has ${(maxGapMs / 3600000).toStringAsFixed(1)}h gap — baseline may be skewed',
        );
      }

      var coeffs = RegressionCoefficients(
        beta0: (raw['beta0'] as num).toDouble(),
        beta1Screen: (raw['beta1Screen'] as num).toDouble(),
        beta2Bt: (raw['beta2Bt'] as num).toDouble(),
        beta3Gps: (raw['beta3Gps'] as num).toDouble(),
        beta4Cpu: (raw['beta4Cpu'] as num).toDouble(),
        avgDrainPerHour: (raw['avgDrainPerHour'] as num).toDouble().clamp(
          0.5,
          30.0,
        ),
        sampleCount: (raw['sampleCount'] as num).toInt(),
        historySpanMs: (raw['historySpanMs'] as num).toInt(),
        isHeuristic: raw['isHeuristic'] as bool? ?? false,
        trainedAt: DateTime.now(),
        rSquared: (raw['rSquared'] as num?)?.toDouble() ?? 0.0,
      );

      // AB47: remote-config overrides win for heuristic fallbacks.
      if (coeffs.isHeuristic) {
        coeffs = _applyRemoteHeuristicOverrides(coeffs);
      }

      // If history <3d but regression succeeded, we still mark model as not accurate
      // but keep learned coeffs. Caller checks isAccurate via history span.
      // Optionally blend with heuristic when confidence is low: if R² <0.05 and heuristic flag would be more stable,
      // we could keep OLS but note heuristic note in result.
      await _saveCachedCoeffs(coeffs);
      _trainFailures = 0;
      _trainBackoffUntil = null;
      AppLogger.info(_kTag, 'trained: $coeffs');
      return coeffs;
    } catch (e, st) {
      _noteTrainFailure();
      AppLogger.error(_kTag, 'trainModel failed', e, st);
      final h = _applyRemoteHeuristicOverrides(
        _heuristicCoeffs(historySpanMs: 0, sampleCount: 0),
      );
      try {
        await _saveCachedCoeffs(h);
      } catch (saveErr) {
        AppLogger.warn(_kTag, 'fallback heuristic cache save failed: $saveErr');
      }
      return h;
    } finally {
      // AB46: strict mutex release — always runs, even on isolate crash.
      _isTraining = false;
    }
  }

  /// AB34/AB47: shared heuristic fallback — logs the reason, applies
  /// remote-config overrides, and best-effort persists (never throws).
  Future<RegressionCoefficients> _fallbackHeuristic(
    List<WhySnapshot> snaps,
    String reason,
  ) async {
    AppLogger.warn(_kTag, 'trainModel fallback ($reason)');
    final span = snaps.isNotEmpty
        ? snaps.last.timestampMs - snaps.first.timestampMs
        : 0;
    final h = _applyRemoteHeuristicOverrides(
      _heuristicCoeffs(historySpanMs: span, sampleCount: snaps.length),
    );
    try {
      await _saveCachedCoeffs(h);
    } catch (e) {
      AppLogger.warn(_kTag, 'fallback heuristic cache save failed: $e');
    }
    return h;
  }

  /// AB50: exponential backoff 1m → 2m → … capped at 1h.
  void _noteTrainFailure() {
    _trainFailures++;
    final minutes = math.min(
      1 << math.min(_trainFailures, 6),
      _kMaxTrainBackoff.inMinutes,
    );
    _trainBackoffUntil = DateTime.now().add(Duration(minutes: minutes));
    AppLogger.warn(
      _kTag,
      'train failure #$_trainFailures — backing off until $_trainBackoffUntil',
    );
  }

  /// AB47: remote-config overrides for heuristic fallback coefficients.
  /// Ops can push e.g. {"beta2Bt": -0.9, "avgDrainPerHour": 4.2} via prefs /
  /// a remote-config bridge without an app release. Invalid JSON is ignored.
  RegressionCoefficients _applyRemoteHeuristicOverrides(
    RegressionCoefficients c,
  ) {
    if (!c.isHeuristic) return c;
    try {
      final raw = PrefsCache.instance.getString(_kHeuristicOverrideKey);
      if (raw == null || raw.isEmpty) return c;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      double pick(String k, double cur) {
        final v = j[k];
        return v is num ? v.toDouble() : cur;
      }

      final out = RegressionCoefficients(
        beta0: pick('beta0', c.beta0),
        beta1Screen: pick('beta1Screen', c.beta1Screen),
        beta2Bt: pick('beta2Bt', c.beta2Bt),
        beta3Gps: pick('beta3Gps', c.beta3Gps),
        beta4Cpu: pick('beta4Cpu', c.beta4Cpu),
        avgDrainPerHour: pick(
          'avgDrainPerHour',
          c.avgDrainPerHour,
        ).clamp(0.5, 30.0),
        sampleCount: c.sampleCount,
        historySpanMs: c.historySpanMs,
        isHeuristic: true,
        trainedAt: c.trainedAt,
        rSquared: c.rSquared,
      );
      AppLogger.info(_kTag, 'applied remote heuristic overrides');
      return out;
    } catch (e) {
      AppLogger.warn(
        _kTag,
        'remote heuristic overrides ignored (bad JSON): $e',
      );
      return c;
    }
  }

  RegressionCoefficients _heuristicCoeffs({
    required int historySpanMs,
    required int sampleCount,
    double avgDrain = _Heuristic.avgDrainFallback,
  }) {
    return RegressionCoefficients(
      beta0: -_Heuristic.baselinePerHour,
      beta1Screen: -_Heuristic.screenPerHour,
      beta2Bt: -_Heuristic.btPerHour,
      beta3Gps: -_Heuristic.gpsPerHour,
      beta4Cpu: -_Heuristic.cpuPerHour,
      avgDrainPerHour: avgDrain,
      sampleCount: sampleCount,
      historySpanMs: historySpanMs,
      isHeuristic: true,
      trainedAt: DateTime.now(),
      rSquared: 0.0,
    );
  }

  /// Get coefficients, using cache if fresh (<12h) or training if stale/missing.
  Future<RegressionCoefficients> getCoefficients({bool useCache = true}) async {
    final cached = _cachedCoeffs;
    if (useCache && cached != null) {
      final ageH = DateTime.now().difference(cached.trainedAt).inHours;
      if (ageH < 12) return cached;
    }
    // Try load from prefs if memory cache empty
    if (_cachedCoeffs == null) {
      await _loadCachedCoeffs();
      final freshLoaded = _cachedCoeffs;
      if (freshLoaded != null) {
        final ageH = DateTime.now().difference(freshLoaded.trainedAt).inHours;
        if (ageH < 12) return freshLoaded;
      }
    }
    return trainModel();
  }

  // ── Simulation ─────────────────────────────────────────────────────────────

  /// Core what-if simulation.
  ///
  /// Spec: `Δh = β_feature / avgDrain` when toggling feature 1→0.
  /// General form for arbitrary from→to: saving = -β*(to - from) (positive = saved),
  ///   Δh = saving / avgDrain. Range is ±15% confidence.
  ///
  /// Optionally provide [currentBatteryLevel] (0-100) to also compute extended
  /// total-life estimate: level/(avgDrain - saving) - level/avgDrain.
  Future<WhatIfResult> simulateWhatIf({
    required String feature,
    required double fromValue,
    required double toValue,
    double? currentBatteryLevel,
    RegressionCoefficients? coefficients,
  }) async {
    if (_disposed) {
      AppLogger.warn(_kTag, 'simulateWhatIf after dispose — using heuristic');
    }
    if (!SimFeature.all.contains(feature)) {
      throw ArgumentError.value(
        feature,
        'feature',
        'Must be one of ${SimFeature.all}',
      );
    }

    final coeffs = coefficients ?? await getCoefficients();
    final info = await getHistoryInfo();
    final isAccurate = info.isAccurate && !coeffs.isHeuristic;

    // Clamp feature values to valid ranges
    double clampForFeature(String f, double v) {
      switch (f) {
        case SimFeature.screen:
        case SimFeature.cpu:
          return v.clamp(0.0, 1.0);
        case SimFeature.bluetooth:
        case SimFeature.gps:
          return v.clamp(0.0, 1.0);
        default:
          return v;
      }
    }

    final from = clampForFeature(feature, fromValue);
    final to = clampForFeature(feature, toValue);
    final saving = coeffs.savingPerHour(feature, from, to); // %/h

    // avgDrain must be positive magnitude; guard against zero
    final avgDrain = coeffs.avgDrainPerHour > 0.1
        ? coeffs.avgDrainPerHour
        : _Heuristic.avgDrainFallback;

    // Spec formula: Δh = saving / avgDrain
    // saving is positive when drain reduces → positive Δh (more hours)
    final delta = saving / avgDrain;

    // ±15% confidence band
    const conf = 0.15;
    final low = delta * (1 - conf);
    final high = delta * (1 + conf);

    // Extended life if battery level given
    double? ext;
    double? extLow;
    double? extHigh;
    if (currentBatteryLevel != null) {
      final lvl = currentBatteryLevel.clamp(0.0, 100.0);
      if (lvl > 0 && avgDrain > 0.1) {
        // Current life at avgDrain
        final curLife = lvl / avgDrain;
        // New drain after toggle
        final newDrain = (avgDrain - saving).clamp(0.5, 40.0);
        final newLife = lvl / newDrain;
        ext = newLife - curLife;
        // Confidence scales similarly
        extLow = ext * (1 - conf);
        extHigh = ext * (1 + conf);
      }
    }

    final note = isAccurate
        ? 'Model trained on ${info.count} samples over ${(info.span.inHours / 24).toStringAsFixed(1)} days (R²=${coeffs.rSquared.toStringAsFixed(2)}).'
        : coeffs.isHeuristic
        ? 'Heuristic estimate — needs 3 days history for personalized model '
              '(${info.count} snapshots, ${(info.span.inHours / 24).toStringAsFixed(1)} days collected).'
        : 'Low-confidence model — only ${(info.span.inHours / 24).toStringAsFixed(1)} days history; '
              'range is wider than shown. Collect 3 days for accuracy.';

    final label = SimFeature.labelOf(feature);

    AppLogger.debug(
      _kTag,
      'simulate $feature $from→$to: saving=${saving.toStringAsFixed(3)}%/h '
      'avgDrain=${avgDrain.toStringAsFixed(2)} Δh=${delta.toStringAsFixed(3)} '
      '[${low.toStringAsFixed(3)}–${high.toStringAsFixed(3)}] heuristic=${coeffs.isHeuristic} accurate=$isAccurate',
    );

    return WhatIfResult(
      feature: feature,
      featureLabel: label,
      fromValue: from,
      toValue: to,
      deltaHours: delta,
      lowHours: math.min(low, high),
      highHours: math.max(low, high),
      savingPerHour: saving,
      avgDrainPerHour: avgDrain,
      isHeuristic: coeffs.isHeuristic,
      isAccurate: isAccurate,
      coefficients: coeffs,
      note: note,
      extendedLifeHours: ext,
      extendedLow: extLow,
      extendedHigh: extHigh,
    );
  }

  /// Shortcut: simulate toggling Bluetooth 1→0 (spec example).
  /// Returns extra hours gained by turning BT off.
  Future<WhatIfResult> simulateBluetoothOff({double? currentBatteryLevel}) {
    return simulateWhatIf(
      feature: SimFeature.bluetooth,
      fromValue: 1.0,
      toValue: 0.0,
      currentBatteryLevel: currentBatteryLevel,
    );
  }

  /// Generic toggle helper: read current state from WhyEngine snapshot? Caller
  /// provides current value; we simulate to opposite.
  Future<WhatIfResult> simulateToggle({
    required String feature,
    required double currentValue,
    double? currentBatteryLevel,
  }) {
    final target = currentValue > 0.5 ? 0.0 : 1.0;
    // For screen/cpu, toggling means 0.5 swing? For binary features, 1→0 or 0→1.
    // For continuous, interpret toggle as on→off.
    if (feature == SimFeature.screen || feature == SimFeature.cpu) {
      // Map: if currently high (>0.3), simulate turning off (→0); else turning on (→1)
      return simulateWhatIf(
        feature: feature,
        fromValue: currentValue.clamp(0.0, 1.0),
        toValue: target,
        currentBatteryLevel: currentBatteryLevel,
      );
    }
    return simulateWhatIf(
      feature: feature,
      fromValue: currentValue.clamp(0.0, 1.0),
      toValue: target,
      currentBatteryLevel: currentBatteryLevel,
    );
  }

  // Convenience wrappers for each feature
  Future<WhatIfResult> simulateScreenOff({
    double fromFraction = 1.0,
    double? currentBatteryLevel,
  }) => simulateWhatIf(
    feature: SimFeature.screen,
    fromValue: fromFraction,
    toValue: 0.0,
    currentBatteryLevel: currentBatteryLevel,
  );

  Future<WhatIfResult> simulateGpsOff({double? currentBatteryLevel}) =>
      simulateWhatIf(
        feature: SimFeature.gps,
        fromValue: 1.0,
        toValue: 0.0,
        currentBatteryLevel: currentBatteryLevel,
      );

  Future<WhatIfResult> simulateCpuReduction({
    double from = 1.0,
    double to = 0.3,
    double? currentBatteryLevel,
  }) => simulateWhatIf(
    feature: SimFeature.cpu,
    fromValue: from,
    toValue: to,
    currentBatteryLevel: currentBatteryLevel,
  );

  /// Simulate multiple toggles together (e.g. bt+gps off) — sums savings.
  /// Shows combined Δh and ±15% band.
  Future<WhatIfResult> simulateCombined(
    List<({String feature, double from, double to})> toggles, {
    double? currentBatteryLevel,
  }) async {
    if (toggles.isEmpty) throw ArgumentError('toggles must not be empty');
    final coeffs = await getCoefficients();
    final info = await getHistoryInfo();
    final isAccurate = info.isAccurate && !coeffs.isHeuristic;
    double totalSaving = 0;
    for (final t in toggles) {
      totalSaving += coeffs.savingPerHour(t.feature, t.from, t.to);
    }
    final avgDrain = coeffs.avgDrainPerHour.clamp(0.5, 30.0);
    final delta = totalSaving / avgDrain;
    const conf = 0.15;
    final low = delta * (1 - conf);
    final high = delta * (1 + conf);

    double? ext, extLow, extHigh;
    if (currentBatteryLevel != null) {
      final lvl = currentBatteryLevel.clamp(0.0, 100.0);
      final newDrain = (avgDrain - totalSaving).clamp(0.5, 40.0);
      ext = lvl / newDrain - lvl / avgDrain;
      extLow = ext * (1 - conf);
      extHigh = ext * (1 + conf);
    }

    final label = toggles.map((t) => SimFeature.labelOf(t.feature)).join(' + ');
    return WhatIfResult(
      feature: toggles.map((t) => t.feature).join('+'),
      featureLabel: label,
      fromValue: toggles.first.from,
      toValue: toggles.first.to,
      deltaHours: delta,
      lowHours: math.min(low, high),
      highHours: math.max(low, high),
      savingPerHour: totalSaving,
      avgDrainPerHour: avgDrain,
      isHeuristic: coeffs.isHeuristic,
      isAccurate: isAccurate,
      coefficients: coeffs,
      note: isAccurate
          ? 'Combined model on ${info.count} samples.'
          : 'Heuristic combined — 3 days needed for accuracy.',
      extendedLifeHours: ext,
      extendedLow: extLow,
      extendedHigh: extHigh,
    );
  }

  /// Full status for UI (snapshot count, span, accuracy, perms, coeffs).
  Future<BatterySimStatus> getStatus() async {
    final info = await getHistoryInfo();
    final coeffs = _cachedCoeffs ?? await _loadAndGetCache();
    final perms = await checkPermissions();
    return BatterySimStatus(
      snapshotCount: info.count,
      historySpan: info.span,
      isAccurate: info.isAccurate && !(coeffs?.isHeuristic ?? true),
      isHeuristic: coeffs?.isHeuristic ?? true,
      coefficients: coeffs,
      lastTrainedAt: coeffs?.trainedAt,
      permissions: perms,
    );
  }

  Future<RegressionCoefficients?> _loadAndGetCache() async {
    if (_cachedCoeffs != null) return _cachedCoeffs;
    await _loadCachedCoeffs();
    return _cachedCoeffs;
  }

  /// Clear cached model (for settings / testing).
  Future<void> clearCache() async {
    try {
      final prefs = PrefsCache.instance;
      await prefs.remove(_kCoeffCacheKey);
      await prefs.remove(_kLastTrainedKey);
      _cachedCoeffs = null;
      AppLogger.info(_kTag, 'cleared cached coeffs');
    } catch (e, st) {
      AppLogger.error(_kTag, 'clearCache failed', e, st);
    }
  }

  /// One-liner summary for quick UI display (mirrors WhyEngine.summary style).
  Future<String> getQuickSummary() async {
    try {
      final r = await simulateBluetoothOff();
      // e.g. "Turning off BT saves ~0.18 h (9–12 min) • model"
      final mins = (r.deltaHours.abs() * 60).toStringAsFixed(0);
      final lo = (r.lowHours.abs() * 60).toStringAsFixed(0);
      final hi = (r.highHours.abs() * 60).toStringAsFixed(0);
      final src = r.isAccurate ? 'model' : 'heuristic';
      if (r.deltaHours.abs() < 0.01) return 'No measurable BT saving ($src)';
      return 'BT off: +$mins min ($lo–$hi min) • $src';
    } catch (e) {
      AppLogger.warn(_kTag, 'getQuickSummary failed: $e');
      return 'Battery simulator unavailable';
    }
  }
}

// Helper to avoid import-of-pedantic unawaited
void unawaited(Future<void> f) {}
