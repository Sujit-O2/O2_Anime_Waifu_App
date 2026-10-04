import 'dart:async';
import 'dart:math' as math;

import 'package:anime_waifu/services/launcher/android_bridge.dart';

/// A single privacy-local telemetry snapshot recorded by the native
/// "Phone Black Box" foreground service.
class BlackBoxSnapshot {
  final int t;
  final int bat; // %
  final int chg; // 0 none, 1 charging, 3 full
  final double btemp; // °C
  final int memU; // MB used
  final int memT; // MB total
  final double cpu; // %
  final int rx; // total bytes
  final int tx; // total bytes
  final String net; // wifi/mobile/none
  final int bt; // bluetooth state int or -1
  final int stFree; // MB
  final int stTot; // MB
  final int scr; // 1 on / 0 off
  final String fg; // foreground package
  final bool low; // low memory
  final String ev; // event tag

  const BlackBoxSnapshot({
    required this.t,
    required this.bat,
    required this.chg,
    required this.btemp,
    required this.memU,
    required this.memT,
    required this.cpu,
    required this.rx,
    required this.tx,
    required this.net,
    required this.bt,
    required this.stFree,
    required this.stTot,
    required this.scr,
    required this.fg,
    required this.low,
    required this.ev,
  });

  factory BlackBoxSnapshot.fromMap(Map<String, dynamic> m) => BlackBoxSnapshot(
        t: (m['t'] as num?)?.toInt() ?? 0,
        bat: (m['bat'] as num?)?.toInt() ?? -1,
        chg: (m['chg'] as num?)?.toInt() ?? 0,
        btemp: (m['btemp'] as num?)?.toDouble() ?? 0,
        memU: (m['memU'] as num?)?.toInt() ?? 0,
        memT: (m['memT'] as num?)?.toInt() ?? 0,
        cpu: (m['cpu'] as num?)?.toDouble() ?? 0,
        rx: (m['rx'] as num?)?.toInt() ?? -1,
        tx: (m['tx'] as num?)?.toInt() ?? -1,
        net: (m['net'] as String?) ?? 'none',
        bt: (m['bt'] as num?)?.toInt() ?? -1,
        stFree: (m['stFree'] as num?)?.toInt() ?? 0,
        stTot: (m['stTot'] as num?)?.toInt() ?? 0,
        scr: (m['scr'] as num?)?.toInt() ?? 1,
        fg: (m['fg'] as String?) ?? '',
        low: (m['low'] as bool?) ?? false,
        ev: (m['ev'] as String?) ?? '',
      );

  double get memPct => memT > 0 ? memU * 100.0 / memT : 0.0;
  bool get charging => chg != 0;

  Map<String, dynamic> toMap() => {
        't': t,
        'bat': bat,
        'chg': chg,
        'btemp': btemp,
        'memU': memU,
        'memT': memT,
        'cpu': cpu,
        'rx': rx,
        'tx': tx,
        'net': net,
        'bt': bt,
        'stFree': stFree,
        'stTot': stTot,
        'scr': scr,
        'fg': fg,
        'low': low,
        'ev': ev,
      };
}

class BlackBoxTimelinePoint {
  final int t;
  final String title;
  final String detail;
  const BlackBoxTimelinePoint(this.t, this.title, this.detail);
}

class BlackBoxInsight {
  final String kind; // 'anomaly' | 'prediction' | 'info'
  final String text;
  const BlackBoxInsight(this.kind, this.text);
}

/// Result of backward root-cause analysis.
class BlackBoxAnalysis {
  final int targetMs;
  final String symptom; // memory | cpu | network | battery | none
  final String probableCause;
  final List<BlackBoxTimelinePoint> timeline;
  final Map<String, double> stats; // human-readable extra stats
  final bool empty;

  const BlackBoxAnalysis({
    required this.targetMs,
    required this.symptom,
    required this.probableCause,
    required this.timeline,
    required this.stats,
    this.empty = false,
  });

  factory BlackBoxAnalysis.empty(String msg) => BlackBoxAnalysis(
        targetMs: 0,
        symptom: 'none',
        probableCause: msg,
        timeline: const [],
        stats: const {},
        empty: true,
      );
}

/// Dart-side controller for the Phone Black Box: start/stop, live stream,
/// queries, and root-cause analysis.
class BlackBoxService {
  BlackBoxService._();
  static final BlackBoxService instance = BlackBoxService._();

  final _live = StreamController<BlackBoxSnapshot>.broadcast();
  Stream<BlackBoxSnapshot> get live => _live.stream;
  bool _subscribed = false;

  void _ensureSubscription() {
    if (_subscribed) return;
    _subscribed = true;
    // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.events.listen((e) {
      if (e.type == 'black_box') {
        _live.add(BlackBoxSnapshot.fromMap(e.data));
      }
    });
  }

  Future<void> ensureLive() async => _ensureSubscription();

  Future<bool> start() => // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.startBlackBox();
  Future<bool> stop() => // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.stopBlackBox();
  Future<bool> isRunning() => // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.isBlackBoxRunning();
  Future<BlackBoxSnapshot?> last() async {
    final m = await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.getBlackBoxLast();
    if (m.isEmpty) return null;
    return BlackBoxSnapshot.fromMap(m);
  }

  Future<List<BlackBoxSnapshot>> query({
    required int fromMs,
    required int toMs,
    int maxPoints = 600,
  }) async {
    final raw = await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.queryBlackBox(
      fromMs: fromMs,
      toMs: toMs,
      maxPoints: maxPoints,
    );
    return raw.map(BlackBoxSnapshot.fromMap).toList()
      ..sort((a, b) => a.t.compareTo(b.t));
  }

  Future<bool> clear() => // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.clearBlackBox();

  /// Learns the phone's normal behavior from recent telemetry and reports
  /// anomalies (vs the learned baseline) plus simple predictions
  /// (storage trend, abnormal battery drain, repeated memory pressure).
  Future<List<BlackBoxInsight>> insights() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final snaps = await query(
      fromMs: now - 48 * 3600000,
      toMs: now,
      maxPoints: 1400,
    );
    if (snaps.length < 10) {
      return const [
        BlackBoxInsight(
          'info',
          'Not enough data yet. Keep the Black Box running for a few hours '
          'to learn your phone\'s normal behavior.',
        )
      ];
    }
    final out = <BlackBoxInsight>[];
    final ramVals = snaps.map((s) => s.memPct).toList()..sort();
    final cpuVals = snaps.map((s) => s.cpu).toList()..sort();
    final medRam = _median(ramVals);
    final medCpu = _median(cpuVals);

    // Battery drain rate while NOT charging.
    double drainSum = 0;
    int drainN = 0;
    for (int i = 1; i < snaps.length; i++) {
      final a = snaps[i - 1];
      final b = snaps[i];
      if (a.charging || b.charging) continue;
      final dt = (b.t - a.t) / 3600000.0;
      if (dt > 0 && a.bat >= 0 && b.bat >= 0) {
        final d = a.bat - b.bat;
        if (d > 0) {
          drainSum += d / dt;
          drainN++;
        }
      }
    }
    final drainHr = drainN > 0 ? drainSum / drainN : 0.0;

    final last = snaps.last;
    if (last.memPct > medRam + 15) {
      out.add(BlackBoxInsight(
        'anomaly',
        'RAM at ${last.memPct.toStringAsFixed(0)}% — unusually high vs your '
        '~${medRam.toStringAsFixed(0)}% baseline.',
      ));
    }
    if (last.cpu > medCpu + 25) {
      out.add(BlackBoxInsight(
        'anomaly',
        'CPU at ${last.cpu.toStringAsFixed(0)}% — above your '
        '~${medCpu.toStringAsFixed(0)}% baseline.',
      ));
    }
    if (last.btemp >= 40) {
      out.add(BlackBoxInsight(
        'anomaly',
        'Device is hot: ${last.btemp.toStringAsFixed(1)}°C.',
      ));
    }
    if (drainHr > 0 && last.bat >= 0) {
      BlackBoxSnapshot? hourAgo;
      for (final s in snaps) {
        if (s.t >= last.t - 3600000) {
          hourAgo = s;
          break;
        }
      }
      if (hourAgo != null && !hourAgo.charging && !last.charging) {
        final dropped = hourAgo.bat - last.bat;
        final dtH = (last.t - hourAgo.t) / 3600000.0;
        if (dtH > 0 && dropped > drainHr * dtH * 2) {
          out.add(BlackBoxInsight(
            'anomaly',
            'Battery drained ~${dropped.toStringAsFixed(0)}% in the last '
            '${(dtH * 60).toStringAsFixed(0)} min — faster than your usual '
            '${drainHr.toStringAsFixed(1)}%/hr.',
          ));
        }
      }
    }

    // Storage trend prediction.
    if (snaps.length >= 2) {
      final f = snaps.first;
      final l = snaps.last;
      final dtH = (l.t - f.t) / 3600000.0;
      if (dtH > 0.5) {
        final slopeMbPerHr = (f.stFree - l.stFree) / dtH;
        if (slopeMbPerHr > 50) {
          final days = l.stFree / (slopeMbPerHr * 24);
          out.add(BlackBoxInsight(
            'prediction',
            'Storage shrinking ~${(slopeMbPerHr / 1024).toStringAsFixed(2)} GB/hr. '
            'At this rate it hits critical in ~${days.toStringAsFixed(0)} days.',
          ));
        }
      }
    }

    final lowCount = snaps.where((s) => s.low).length;
    if (lowCount > 5) {
      out.add(BlackBoxInsight(
        'prediction',
        'Memory-pressure fired $lowCount times recently — something is using '
        'a lot of RAM in the background.',
      ));
    }

    if (out.isEmpty) {
      out.add(const BlackBoxInsight(
        'info',
        'All metrics are within your learned baseline. No anomalies detected.',
      ));
    }
    return out;
  }

  double _median(List<double> xs) {
    if (xs.isEmpty) return 0;
    final m = xs.length ~/ 2;
    return xs.length.isOdd ? xs[m] : (xs[m - 1] + xs[m]) / 2;
  }

  /// Picks a likely "incident" time in the last [windowHrs] hours: the moment
  /// memory pressure or CPU peaked (or a low-memory flag fired).
  Future<int> suggestIncidentTarget({int windowHrs = 6}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final snaps = await query(
      fromMs: now - windowHrs * 3600000,
      toMs: now,
      maxPoints: 800,
    );
    if (snaps.isEmpty) return now;
    int best = snaps.last.t;
    double bestScore = -1;
    for (final s in snaps) {
      final score = s.memPct + s.cpu * 0.5 + (s.low ? 100 : 0);
      if (score > bestScore) {
        bestScore = score;
        best = s.t;
      }
    }
    return best;
  }

  // ── Root-cause analysis ────────────────────────────────────────────────────

  Future<BlackBoxAnalysis> analyze(int targetMs, {int windowMin = 30}) async {
    _ensureSubscription();
    final from = targetMs - windowMin * 60000;
    final to = targetMs + 120000;
    final snaps = await query(fromMs: from, toMs: to, maxPoints: 900);
    if (snaps.length < 3) {
      return BlackBoxAnalysis.empty(
          'Not enough telemetry in this window. Keep the Black Box running, '
          'then investigate again.');
    }

    final n = snaps.length;
    _snapsRef = snaps;
    final mem = snaps.map((s) => s.memPct).toList();
    final cpu = snaps.map((s) => s.cpu).toList();
    final net = List<double>.filled(n, 0.0);
    for (int i = 1; i < n; i++) {
      final dt = (snaps[i].t - snaps[i - 1].t) / 60000.0;
      if (dt > 0) {
        var d = (snaps[i].rx - snaps[i - 1].rx) +
            (snaps[i].tx - snaps[i - 1].tx);
        if (d < 0) d = 0;
        net[i] = d / (1024 * 1024) / dt; // MB/min
      }
    }

    final baseEnd = (n * 0.4).round().clamp(1, n);
    double mean(List<double> xs) =>
        xs.isEmpty ? 0 : xs.reduce((a, b) => a + b) / xs.length;
    double stdDev(List<double> xs, double m) {
      if (xs.length < 2) return 0;
      final v = xs.map((x) => (x - m) * (x - m)).reduce((a, b) => a + b) / xs.length;
      return math.sqrt(v);
    }

    int _lastPeakIdx = baseEnd;
    String? pickMetric() {
      final candidates = <String, List<double>>{
        'memory': mem,
        'cpu': cpu,
        'network': net,
      };
      String? bestKey;
      double bestZ = 2.0; // require at least 2σ deviation
      int bestIdx = baseEnd;
      for (final entry in candidates.entries) {
        final series = entry.value;
        final base = mean(series.sublist(0, baseEnd));
        final sd = stdDev(series.sublist(0, baseEnd), base);
        for (int i = baseEnd; i < n; i++) {
          final z = (series[i] - base) / (sd + 1e-6);
          if (z > bestZ) {
            bestZ = z;
            bestKey = entry.key;
            bestIdx = i;
          }
        }
      }
      _lastPeakIdx = bestIdx;
      return bestKey;
    }

    final symptom = pickMetric();

    // Build a backward timeline.
    final timeline = <BlackBoxTimelinePoint>[];
    String fmt(int ms) {
      final d = DateTime.fromMillisecondsSinceEpoch(ms);
      final hh = d.hour.toString().padLeft(2, '0');
      final mm = d.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    }

    final first = snaps.first;
    timeline.add(BlackBoxTimelinePoint(
      first.t,
      '${fmt(first.t)} — Baseline normal',
      'Mem ${first.memPct.toStringAsFixed(0)}% · CPU ${first.cpu.toStringAsFixed(0)}% · '
      'Bat ${first.bat}%',
    ));

    // Notable events in the window.
    for (final s in snaps) {
      if (s.ev.isNotEmpty) {
        final label = switch (s.ev) {
          'screen_on' => 'Screen turned on',
          'screen_off' => 'Screen turned off',
          'charging_on' => 'Charging started',
          'charging_off' => 'Charging stopped',
          'start' => 'Recording (re)started',
          _ => s.ev,
        };
        timeline.add(BlackBoxTimelinePoint(s.t, fmt(s.t), label));
      }
    }

    String probableCause;
    final stats = <String, double>{};
    if (symptom == 'memory') {
      final onset = _findOnset(mem, baseEnd, mem.sublist(0, baseEnd));
      final peak = snaps[_lastPeakIdx];
      final fg = _appAt(snaps, onset);
      final mins = ((peak.t - onset.t) / 60000.0).clamp(0, 9999).round();
      timeline.add(BlackBoxTimelinePoint(
        onset.t,
        '${fmt(onset.t)} — Memory began rising',
        'RAM climbed from ~${first.memPct.toStringAsFixed(0)}% baseline',
      ));
      timeline.add(BlackBoxTimelinePoint(
        peak.t,
        '${fmt(peak.t)} — Memory peaked',
        'RAM ${peak.memPct.toStringAsFixed(0)}% used'
            '${peak.low ? ' · system low-memory fired' : ''}',
      ));
      final who = fg.isEmpty ? 'An app' : fg;
      probableCause = '$who began consuming unusually high memory '
          '~$mins min before the slowdown (peaked at ${peak.memPct.toStringAsFixed(0)}% RAM).';
      stats['peakMemPct'] = peak.memPct;
      if (peak.low) stats['lowMemory'] = 1;
    } else if (symptom == 'cpu') {
      final onset = _findOnset(cpu, baseEnd, cpu.sublist(0, baseEnd));
      final peak = snaps[_lastPeakIdx];
      final fg = _appAt(snaps, onset);
      final mins = ((peak.t - onset.t) / 60000.0).clamp(0, 9999).round();
      timeline.add(BlackBoxTimelinePoint(
        onset.t,
        '${fmt(onset.t)} — CPU load began rising',
        'CPU ${cpu.first.toStringAsFixed(0)}% → climbing',
      ));
      timeline.add(BlackBoxTimelinePoint(
        peak.t,
        '${fmt(peak.t)} — CPU peaked',
        'CPU ${peak.cpu.toStringAsFixed(0)}%',
      ));
      final who = fg.isEmpty ? 'An app' : fg;
      probableCause = '$who drove CPU up to ${peak.cpu.toStringAsFixed(0)}% '
          '~$mins min before the slowdown — heavy background work / compute.';
      stats['peakCpu'] = peak.cpu;
    } else if (symptom == 'network') {
      final peak = snaps[_lastPeakIdx];
      timeline.add(BlackBoxTimelinePoint(
        peak.t,
        '${fmt(peak.t)} — Network spike',
        '~${net[_lastPeakIdx].toStringAsFixed(1)} MB/min over ${peak.net}',
      ));
      probableCause = 'A large network transfer (~'
          '${net[_lastPeakIdx].toStringAsFixed(1)} MB/min) was detected around '
          '${fmt(peak.t)} — likely a background sync/backup, not the cause of slowness '
          'but a notable event.';
      stats['peakNetMBmin'] = net[_lastPeakIdx];
    } else {
      // No strong anomaly — generic "slowness" report.
      final last = snaps.last;
      timeline.add(BlackBoxTimelinePoint(
        last.t,
        '${fmt(last.t)} — Investigated moment',
        'Mem ${last.memPct.toStringAsFixed(0)}% · CPU ${last.cpu.toStringAsFixed(0)}%',
      ));
      probableCause = 'No strong anomaly (CPU/memory/network) stands out in the '
          'surrounding window. The slowdown may be from a transient GPU/UI hitch '
          'or an app the Black Box could not attribute.';
    }

    timeline.add(BlackBoxTimelinePoint(
      targetMs,
      '${fmt(targetMs)} — Reported issue',
      'Investigated from here backward',
    ));

    // Battery drain note (independent signal).
    final drainHr = _batteryDrainPerHr(snaps);
    if (drainHr > 0) stats['batDrainPerHr'] = drainHr;
    if (drainHr > 8 && !snaps.any((s) => s.charging)) {
      timeline.add(BlackBoxTimelinePoint(
        snaps.last.t,
        'Battery drain',
        '~${drainHr.toStringAsFixed(1)}%/hr — faster than typical idle',
      ));
    }

    timeline.sort((a, b) => a.t.compareTo(b.t));
    return BlackBoxAnalysis(
      targetMs: targetMs,
      symptom: symptom ?? 'none',
      probableCause: probableCause,
      timeline: timeline,
      stats: stats,
    );
  }

  BlackBoxSnapshot _findOnset(
    List<double> series,
    int baseEnd,
    List<double> base,
  ) {
    final m = base.isEmpty ? 0 : base.reduce((a, b) => a + b) / base.length;
    var sd = 0.0;
    if (base.length >= 2) {
      sd = math.sqrt(base.map((x) => (x - m) * (x - m)).reduce((a, b) => a + b) /
          base.length);
    }
    for (int i = baseEnd; i < series.length; i++) {
      if (series[i] > m + 2 * (sd + 1e-6)) return _snapsRef[i];
    }
    return _snapsRef[baseEnd];
  }

  // Note: _findOnset needs the snapshots list; we stash it via a field set in analyze.
  late List<BlackBoxSnapshot> _snapsRef;

  String _appAt(List<BlackBoxSnapshot> snaps, BlackBoxSnapshot at) {
    // Foreground app at, or just before, the onset.
    BlackBoxSnapshot? best;
    for (final s in snaps) {
      if (s.t <= at.t && s.fg.isNotEmpty) best = s;
    }
    return best?.fg ?? '';
  }

  double _batteryDrainPerHr(List<BlackBoxSnapshot> snaps) {
    final a = snaps.first;
    final b = snaps.last;
    if (a.bat < 0 || b.bat < 0) return 0;
    final dtHr = (b.t - a.t) / 3600000.0;
    if (dtHr <= 0) return 0;
    final drop = a.bat - b.bat;
    if (drop <= 0) return 0;
    return drop / dtHr;
  }
}
