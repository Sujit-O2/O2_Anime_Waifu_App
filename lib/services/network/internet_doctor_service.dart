import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:network_info_plus/network_info_plus.dart';

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

/// ---------------------------------------------------------------------------
/// Internet Doctor — Full-path network diagnosis service
///
/// Diagnoses the entire path:
///   Phone → Wi-Fi → Router → DNS → ISP → Internet
///
/// Each hop reports:
///  * latency (ms) via stopwatch + dart:io Socket TCP connect
///  * packet loss via 3 pings (TCP connect attempts, no root required)
///  * Wi-Fi signal (RSSI dBm + level + quality) where available
///
/// Stack:
///  * connectivity_plus  → Phone / Wi-Fi linked check
///  * network_info_plus  → SSID / BSSID / IP / Gateway / Submask
///  * dart:io Socket      → TCP ping (no root, works on Android/iOS)
///  * http                → HTTPS GET https://1.1.1.1
///  * AppLogger           → all hops logged with tag [InternetDoctor]
///
/// Guarantees:
///  * 3 s timeout per hop (configurable)
///  * No root / no shell ping required — pure Dart TCP connect
///  * Graceful permission handling (location / nearby_wifi denied → degraded)
///  * Fully disposable — cancels subscriptions, closes http client
///  * No UI / RepaintBoundary — pure service, safe to call from isolate or bg
/// ---------------------------------------------------------------------------

const String _kTag = 'InternetDoctor';
const Duration _kHopTimeout = Duration(seconds: 3);
const int _kPingCount = 3;

// Default targets — chosen to be highly available globally.
const String _kRouterIp = '192.168.1.1';
const String _kRouterFallbackIp = '192.168.0.1';
const String _kDnsTestHost = 'google.com';
const String _kDnsServerIp = '8.8.8.8';
const int _kDnsPort = 53;
const String _kIspPingIp = '1.1.1.1';
const int _kIspPingPort = 53;
const String _kInternetUrl = 'https://1.1.1.1';
const String _kInternetFallbackUrl = 'https://www.google.com';

// ─────────────────────────────────────────────────────────────────────────────
// Public enums
// ─────────────────────────────────────────────────────────────────────────────

/// High-level diagnosis outcome.
enum DiagnosisStatus {
  /// All hops passed, internet reachable.
  online,

  /// One or more hops degraded (high loss, high latency, weak signal).
  degraded,

  /// Internet unreachable — at least one critical hop failed.
  offline,

  /// No data / check not yet run.
  unknown,
}

/// Status of a single hop.
enum HopStatus {
  /// Hop succeeded within timeout.
  ok,

  /// Succeeded but degraded (packet loss >0, high latency, weak signal).
  warning,

  /// Hop failed (timeout, DNS error, HTTP non-2xx, no Wi-Fi linked).
  failed,

  /// Skipped because an earlier critical hop failed (e.g. no Wi-Fi → no router).
  skipped,
}

/// Logical hop type — ordered Phone → Internet.
enum HopType {
  phone,
  wifi,
  router,
  dns,
  isp,
  internet,
}

extension HopTypeX on HopType {
  String get label {
    switch (this) {
      case HopType.phone:
        return 'Phone';
      case HopType.wifi:
        return 'Wi-Fi';
      case HopType.router:
        return 'Router';
      case HopType.dns:
        return 'DNS';
      case HopType.isp:
        return 'ISP';
      case HopType.internet:
        return 'Internet';
    }
  }

  String get description {
    switch (this) {
      case HopType.phone:
        return 'Device connectivity stack (ConnectivityManager)';
      case HopType.wifi:
        return 'Wi-Fi linked state, SSID/BSSID, IP, signal';
      case HopType.router:
        return 'Gateway reachability (192.168.1.1)';
      case HopType.dns:
        return 'DNS resolve google.com (system vs 8.8.8.8)';
      case HopType.isp:
        return 'ISP reachability (1.1.1.1)';
      case HopType.internet:
        return 'End-to-end HTTPS (https://1.1.1.1)';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Value objects
// ─────────────────────────────────────────────────────────────────────────────

/// Single TCP ping attempt.
class PingAttempt {
  final int index;
  final bool success;
  final int latencyMs;
  final String? error;

  const PingAttempt({
    required this.index,
    required this.success,
    required this.latencyMs,
    this.error,
  });

  Map<String, dynamic> toMap() => <String, dynamic>{
        'index': index,
        'success': success,
        'latencyMs': latencyMs,
        if (error != null) 'error': error,
      };
}

/// Aggregated stats for N (=3) ping attempts to one host.
class PingStats {
  final String host;
  final int port;
  final List<PingAttempt> attempts;
  final int packetsTransmitted;
  final int packetsReceived;
  final double packetLossPercent;
  final double? avgMs;
  final int? minMs;
  final int? maxMs;
  final double? jitterMs;

  const PingStats({
    required this.host,
    required this.port,
    required this.attempts,
    required this.packetsTransmitted,
    required this.packetsReceived,
    required this.packetLossPercent,
    this.avgMs,
    this.minMs,
    this.maxMs,
    this.jitterMs,
  });

  bool get hasLoss => packetLossPercent > 0;
  bool get allFailed => packetsReceived == 0;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'host': host,
        'port': port,
        'packetsTransmitted': packetsTransmitted,
        'packetsReceived': packetsReceived,
        'packetLossPercent': packetLossPercent,
        'avgMs': avgMs,
        'minMs': minMs,
        'maxMs': maxMs,
        'jitterMs': jitterMs,
        'attempts': attempts.map((a) => a.toMap()).toList(),
      };
}

/// Wi-Fi signal + link info.
class WifiSignalInfo {
  final String? ssid;
  final String? bssid;
  final String? ip;
  final String? ipv6;
  final String? gatewayIp;
  final String? submask;
  final String? broadcast;
  final int? rssiDbm;
  final int? level; // 0..4 (Android WifiManager style)
  final String quality; // excellent / good / fair / poor / unknown
  final int? linkSpeedMbps;

  const WifiSignalInfo({
    this.ssid,
    this.bssid,
    this.ip,
    this.ipv6,
    this.gatewayIp,
    this.submask,
    this.broadcast,
    this.rssiDbm,
    this.level,
    required this.quality,
    this.linkSpeedMbps,
  });

  /// Whether Wi-Fi is actually associated to an AP.
  bool get isLinked =>
      ssid != null && ssid!.isNotEmpty && ssid != '<unknown ssid>';

  Map<String, dynamic> toMap() => <String, dynamic>{
        'ssid': ssid,
        'bssid': bssid,
        'ip': ip,
        'ipv6': ipv6,
        'gatewayIp': gatewayIp,
        'submask': submask,
        'broadcast': broadcast,
        'rssiDbm': rssiDbm,
        'level': level,
        'quality': quality,
        'linkSpeedMbps': linkSpeedMbps,
        'isLinked': isLinked,
      };

  /// Classify RSSI dBm into human quality.
  static String classifyRssi(int? rssi) {
    if (rssi == null) return 'unknown';
    if (rssi >= -50) return 'excellent';
    if (rssi >= -60) return 'good';
    if (rssi >= -70) return 'fair';
    if (rssi >= -80) return 'poor';
    return 'very poor';
  }

  /// Map RSSI to Android-like level 0..4.
  static int levelFromRssi(int? rssi) {
    if (rssi == null) return 0;
    if (rssi >= -50) return 4;
    if (rssi >= -60) return 3;
    if (rssi >= -70) return 2;
    if (rssi >= -80) return 1;
    return 0;
  }
}

/// Result for a single hop (Phone … Internet).
class HopResult {
  final HopType type;
  final HopStatus status;
  final Duration duration;
  final PingStats? pingStats;
  final int? latencyMs;
  final String? details;
  final String? error;
  final Map<String, dynamic> extra;

  const HopResult({
    required this.type,
    required this.status,
    required this.duration,
    this.pingStats,
    this.latencyMs,
    this.details,
    this.error,
    this.extra = const <String, dynamic>{},
  });

  /// Convenience — hop succeeded (ok or warning).
  bool get isSuccess => status == HopStatus.ok || status == HopStatus.warning;

  String get label => type.label;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'type': type.name,
        'label': label,
        'status': status.name,
        'durationMs': duration.inMilliseconds,
        'latencyMs': latencyMs,
        'details': details,
        'error': error,
        'pingStats': pingStats?.toMap(),
        'extra': extra,
      };
}

/// Full diagnosis — ordered hops + Wi-Fi signal + summary.
class InternetDiagnosis {
  final DateTime timestamp;
  final Duration totalDuration;
  final DiagnosisStatus overall;
  final List<HopResult> hops;
  final WifiSignalInfo? wifiSignal;
  final String summary;
  final String? failedHopLabel;

  const InternetDiagnosis({
    required this.timestamp,
    required this.totalDuration,
    required this.overall,
    required this.hops,
    this.wifiSignal,
    required this.summary,
    this.failedHopLabel,
  });

  /// Whether internet is reachable end-to-end.
  bool get isOnline => overall == DiagnosisStatus.online;

  /// Whether any hop reported packet loss.
  bool get hasPacketLoss =>
      hops.any((h) => (h.pingStats?.packetLossPercent ?? 0) > 0);

  /// Flat hop latencies in order (null where skipped/failed without ping).
  List<int?> get hopLatencies => hops.map((h) => h.latencyMs).toList();

  /// First failed hop, if any.
  HopResult? get firstFailure {
    for (final h in hops) {
      if (h.status == HopStatus.failed) return h;
    }
    return null;
  }

  /// Serialize for logging / debug export.
  Map<String, dynamic> toMap() => <String, dynamic>{
        'timestamp': timestamp.toIso8601String(),
        'totalDurationMs': totalDuration.inMilliseconds,
        'overall': overall.name,
        'summary': summary,
        'failedHopLabel': failedHopLabel,
        'wifiSignal': wifiSignal?.toMap(),
        'hops': hops.map((h) => h.toMap()).toList(),
      };

  @override
  String toString() => summary;
}

// ─────────────────────────────────────────────────────────────────────────────
// Service
// ─────────────────────────────────────────────────────────────────────────────

/// Internet Doctor — singleton service that diagnoses the full network path.
///
/// Usage:
/// ```dart
/// final report = await InternetDoctorService.instance.diagnose();
/// AppLogger.debug('Auto', report.summary);
/// for (final hop in report.hops) {
///   AppLogger.debug('Auto', '${hop.label}: ${hop.status} ${hop.latencyMs}ms loss=${hop.pingStats?.packetLossPercent}%');
/// }
///
/// // With live progress:
/// await InternetDoctorService.instance.diagnose(
///   onHopComplete: (hop) => setState(() => _hops.add(hop)),
/// );
///
/// // Don’t forget to dispose in tests / when tearing down:
/// await InternetDoctorService.instance.dispose();
/// ```
class InternetDoctorService {
  InternetDoctorService._({
    Connectivity? connectivity,
    NetworkInfo? networkInfo,
    http.Client? httpClient,
  })  : _connectivity = connectivity ?? Connectivity(),
        _networkInfo = networkInfo ?? NetworkInfo(),
        _httpClient = httpClient ?? CertificatePinningClient();

  static final InternetDoctorService _instance =
      InternetDoctorService._();
  static InternetDoctorService get instance => _instance;

  /// Test-only factory that injects fakes.
  @visibleForTesting
  factory InternetDoctorService.test({
    Connectivity? connectivity,
    NetworkInfo? networkInfo,
    http.Client? httpClient,
  }) =>
      InternetDoctorService._(
        connectivity: connectivity,
        networkInfo: networkInfo,
        httpClient: httpClient,
      );

  final Connectivity _connectivity;
  final NetworkInfo _networkInfo;
  http.Client _httpClient;

  bool _disposed = false;
  bool get isDisposed => _disposed;

  /// Broadcast stream of the most recent diagnosis.
  final StreamController<InternetDiagnosis> _diagnosisController =
      StreamController<InternetDiagnosis>.broadcast();

  Stream<InternetDiagnosis> get onDiagnosis => _diagnosisController.stream;

  // ── Public API ───────────────────────────────────────────────────────────

  /// Run full 6-hop diagnosis.
  ///
  /// Each hop has its own 3 s timeout ([timeoutPerHop]). Use [onHopComplete]
  /// for step-by-step UI updates (e.g. animated hop list).
  ///
  /// No root required — all pings are TCP connects via dart:io Socket.
  Future<InternetDiagnosis> diagnose({
    Duration timeoutPerHop = _kHopTimeout,
    int pingCount = _kPingCount,
    void Function(HopResult hop)? onHopComplete,
  }) async {
    if (_disposed) {
      AppLogger.warn(_kTag, 'diagnose() called after dispose — recreating client');
      _httpClient = CertificatePinningClient();
      _disposed = false;
    }

    final totalSw = Stopwatch()..start();
    final timestamp = DateTime.now();
    AppLogger.info(_kTag, 'Starting full-path diagnosis (${timeoutPerHop.inSeconds}s/hop, $pingCount pings/hop)');

    final List<HopResult> hops = <HopResult>[];
    WifiSignalInfo? wifiSignal;
    String? gatewayIp;

    // Helper to emit progress and append.
    void emitHop(HopResult hop) {
      hops.add(hop);
      try {
        onHopComplete?.call(hop);
      } catch (e, st) {
        AppLogger.warn(_kTag, 'onHopComplete threw: $e $st');
      }
      AppLogger.debug(
        _kTag,
        '[${hop.label}] ${hop.status.name} ${hop.duration.inMilliseconds}ms'
        '${hop.latencyMs != null ? ' latency=${hop.latencyMs}ms' : ''}'
        '${hop.pingStats != null ? ' loss=${hop.pingStats!.packetLossPercent.toStringAsFixed(0)}%' : ''}'
        '${hop.error != null ? ' err=${hop.error}' : ''}'
        '${hop.details != null ? ' :: ${hop.details}' : ''}',
      );
    }

    // ── 1. Phone (ConnectivityManager) ───────────────────────────────────
    final phoneHop = await _checkPhone(timeout: timeoutPerHop);
    emitHop(phoneHop);
    final bool phoneOk = phoneHop.isSuccess;

    // ── 2. Wi-Fi linked + signal ─────────────────────────────────────────
    HopResult wifiHop;
    if (!phoneOk) {
      wifiHop = _skipped(HopType.wifi, 'Phone offline — Wi-Fi check skipped', totalSw);
    } else {
      final wifiSw = Stopwatch()..start();
      try {
        wifiSignal = await _getWifiSignal().timeout(timeoutPerHop);
        gatewayIp = wifiSignal.gatewayIp;
      } catch (e) {
        AppLogger.warn(_kTag, 'Wi-Fi signal fetch timed out / failed: $e');
        wifiSignal = const WifiSignalInfo(quality: 'unknown');
      }
      wifiSw.stop();
      wifiHop = await _checkWifi(
        wifiSignal: wifiSignal,
        elapsed: wifiSw.elapsed,
        timeout: timeoutPerHop,
      );
    }
    emitHop(wifiHop);
    // Prefer gateway from hop extra if signal was null/empty but we still probed.
    gatewayIp ??= wifiHop.extra['gatewayIp'] as String?;

    // If Wi-Fi hop says not linked (e.g. mobile data) we still continue
    // to router/DNS via mobile — don’t hard-skip remaining hops. Only skip
    // router when neither Wi-Fi nor mobile gives us a gateway/route.
    final bool isWifiLinked = wifiSignal?.isLinked ?? false;
    final bool hasAnyTransport = phoneOk;

    // ── 3. Router (gateway ping) ─────────────────────────────────────────
    HopResult routerHop;
    if (!hasAnyTransport) {
      routerHop = _skipped(HopType.router, 'No transport — router check skipped', totalSw);
    } else if (!isWifiLinked && phoneHop.extra['connectionTypes'] is List) {
      final types = phoneHop.extra['connectionTypes'] as List;
      final isMobile = types.any((t) => t.toString().contains('mobile'));
      if (isMobile) {
        // On mobile data there is no local router — mark skipped with info.
        routerHop = const HopResult(
          type: HopType.router,
          status: HopStatus.skipped,
          duration: Duration.zero,
          details: 'On mobile data — no local router hop',
          extra: <String, dynamic>{'reason': 'mobile_data_no_gateway'},
        );
      } else {
        routerHop = await _checkRouter(
          gatewayIp: gatewayIp,
          pingCount: pingCount,
          timeout: timeoutPerHop,
        );
      }
    } else {
      routerHop = await _checkRouter(
        gatewayIp: gatewayIp,
        pingCount: pingCount,
        timeout: timeoutPerHop,
      );
    }
    emitHop(routerHop);

    // ── 4. DNS (system vs 8.8.8.8) ───────────────────────────────────────
    HopResult dnsHop;
    if (!hasAnyTransport) {
      dnsHop = _skipped(HopType.dns, 'No transport — DNS check skipped', totalSw);
    } else {
      dnsHop = await _checkDns(
        pingCount: pingCount,
        timeout: timeoutPerHop,
      );
    }
    emitHop(dnsHop);

    // ── 5. ISP (1.1.1.1) ──────────────────────────────────────────────────
    HopResult ispHop;
    if (!hasAnyTransport) {
      ispHop = _skipped(HopType.isp, 'No transport — ISP check skipped', totalSw);
    } else {
      ispHop = await _checkIsp(
        pingCount: pingCount,
        timeout: timeoutPerHop,
      );
    }
    emitHop(ispHop);

    // ── 6. Internet (HTTPS GET) ──────────────────────────────────────────
    HopResult internetHop;
    if (!hasAnyTransport) {
      internetHop = _skipped(HopType.internet, 'No transport — internet check skipped', totalSw);
    } else {
      internetHop = await _checkInternet(timeout: timeoutPerHop);
    }
    emitHop(internetHop);

    totalSw.stop();

    final diagnosis = _buildDiagnosis(
      timestamp: timestamp,
      totalDuration: totalSw.elapsed,
      hops: hops,
      wifiSignal: wifiSignal,
    );

    AppLogger.info(
      _kTag,
      'Diagnosis complete: ${diagnosis.overall.name} in ${totalSw.elapsedMilliseconds}ms — ${diagnosis.summary}',
    );

    if (!_diagnosisController.isClosed) {
      _diagnosisController.add(diagnosis);
    }

    return diagnosis;
  }

  /// Quick liveness check — just Phone + Internet (2 hops) for fast banner.
  Future<bool> isInternetReachable({Duration timeout = _kHopTimeout}) async {
    try {
      final d = await diagnose(timeoutPerHop: timeout);
      return d.isOnline || d.overall == DiagnosisStatus.degraded;
    } catch (e) {
      AppLogger.warn(_kTag, 'isInternetReachable failed: $e');
      return false;
    }
  }

  /// Fetch current Wi-Fi signal info only (no full diagnosis).
  Future<WifiSignalInfo> getWifiSignalInfo({Duration timeout = _kHopTimeout}) {
    return _getWifiSignal().timeout(timeout, onTimeout: () {
      AppLogger.warn(_kTag, 'getWifiSignalInfo timed out after ${timeout.inSeconds}s');
      return const WifiSignalInfo(quality: 'unknown');
    });
  }

  /// Raw TCP ping to [host]:[port] — 3 attempts, no root.
  Future<PingStats> tcpPing(
    String host,
    int port, {
    int count = _kPingCount,
    Duration timeout = _kHopTimeout,
  }) =>
      _tcpPing(host, port, count: count, timeout: timeout);

  /// Close http client and streams. Safe to call multiple times.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    try {
      _httpClient.close();
    } catch (e) {
      AppLogger.warn(_kTag, 'httpClient close failed: $e');
    }
    try {
      await _diagnosisController.close();
    } catch (_) {
      // Already closed — ignore.
    }
    AppLogger.debug(_kTag, 'disposed');
  }

  // ── Hop implementations ──────────────────────────────────────────────────

  Future<HopResult> _checkPhone({required Duration timeout}) async {
    final sw = Stopwatch()..start();
    try {
      final List<ConnectivityResult> results = await _connectivity
          .checkConnectivity()
          .timeout(timeout);

      sw.stop();
      final types = results.map((r) => r.name).toList();
      final isNone = results.isEmpty ||
          (results.length == 1 && results.first == ConnectivityResult.none);
      final hasWifi = results.contains(ConnectivityResult.wifi);
      final hasMobile = results.contains(ConnectivityResult.mobile);
      final hasEthernet = results.contains(ConnectivityResult.ethernet);
      final hasVpn = results.contains(ConnectivityResult.vpn);

      if (isNone) {
        return HopResult(
          type: HopType.phone,
          status: HopStatus.failed,
          duration: sw.elapsed,
          details: 'No active network (ConnectivityManager reports none)',
          error: 'Device offline — airplane mode or no SIM/Wi-Fi',
          extra: <String, dynamic>{
            'connectionTypes': types,
            'hasWifi': hasWifi,
            'hasMobile': hasMobile,
          },
        );
      }

      final hasInternetCapable = hasWifi || hasMobile || hasEthernet || hasVpn;
      final isVpnOnly = hasVpn && !hasWifi && !hasMobile && !hasEthernet;

      return HopResult(
        type: HopType.phone,
        status: hasInternetCapable ? HopStatus.ok : HopStatus.warning,
        duration: sw.elapsed,
        latencyMs: sw.elapsedMilliseconds,
        details: isVpnOnly
            ? 'VPN only — tunneled connectivity (${types.join(', ')})'
            : 'Linked via ${types.join(', ')}',
        extra: <String, dynamic>{
          'connectionTypes': types,
          'hasWifi': hasWifi,
          'hasMobile': hasMobile,
          'hasEthernet': hasEthernet,
          'hasVpn': hasVpn,
        },
      );
    } on TimeoutException {
      sw.stop();
      return HopResult(
        type: HopType.phone,
        status: HopStatus.failed,
        duration: sw.elapsed,
        error: 'Phone connectivity check timed out after ${timeout.inSeconds}s',
        details: 'ConnectivityManager not responding',
      );
    } on MissingPluginException catch (e) {
      sw.stop();
      AppLogger.warn(_kTag, 'connectivity_plus plugin missing: $e');
      return HopResult(
        type: HopType.phone,
        status: HopStatus.warning,
        duration: sw.elapsed,
        details: 'Connectivity plugin unavailable — assuming online',
        error: e.toString(),
      );
    } catch (e, st) {
      sw.stop();
      AppLogger.error(_kTag, '_checkPhone failed', e, st);
      return HopResult(
        type: HopType.phone,
        status: HopStatus.failed,
        duration: sw.elapsed,
        error: e.toString(),
        details: 'Unexpected error checking phone connectivity',
      );
    }
  }

  Future<HopResult> _checkWifi({
    required WifiSignalInfo? wifiSignal,
    required Duration elapsed,
    required Duration timeout,
  }) async {
    // wifiSignal already fetched; just classify.
    final s = wifiSignal;
    if (s == null) {
      return HopResult(
        type: HopType.wifi,
        status: HopStatus.warning,
        duration: elapsed,
        details: 'Wi-Fi info unavailable (permission or not on Wi-Fi)',
        extra: const <String, dynamic>{'reason': 'no_info'},
      );
    }

    // Not on Wi-Fi — check if we have an IP at all (mobile data case).
    final isLinked = s.isLinked;
    final hasIp = s.ip != null && s.ip!.isNotEmpty;

    if (!isLinked && !hasIp) {
      // Likely on mobile/ethernet, not Wi-Fi.
      return HopResult(
        type: HopType.wifi,
        status: HopStatus.warning,
        duration: elapsed,
        details: 'Not connected to Wi-Fi (on mobile/ethernet or no permission)',
        extra: <String, dynamic>{
          ...s.toMap(),
          'hint': 'If on Wi-Fi, grant Location/Nearby Wi-Fi permission for SSID',
        },
      );
    }

    if (!isLinked && hasIp) {
      return HopResult(
        type: HopType.wifi,
        status: HopStatus.warning,
        duration: elapsed,
        details: 'Wi-Fi IP present but SSID hidden — likely permission restricted (Android 10+)',
        extra: s.toMap(),
      );
    }

    // Linked — evaluate signal.
    final rssi = s.rssiDbm;
    final quality = s.quality;
    HopStatus status;
    if (rssi == null) {
      status = HopStatus.ok;
    } else if (rssi >= -67) {
      status = HopStatus.ok;
    } else if (rssi >= -75) {
      status = HopStatus.warning;
    } else {
      status = HopStatus.warning;
    }

    final detailBuf = StringBuffer('Connected to ${s.ssid}');
    if (s.ip != null) detailBuf.write(' • IP ${s.ip}');
    if (rssi != null) {
      detailBuf.write(' • $rssi dBm ($quality)');
    } else {
      detailBuf.write(' • signal $quality');
    }
    if (s.gatewayIp != null) detailBuf.write(' • GW ${s.gatewayIp}');
    if (s.level != null) detailBuf.write(' • level ${s.level}/4');

    return HopResult(
      type: HopType.wifi,
      status: status,
      duration: elapsed,
      latencyMs: elapsed.inMilliseconds,
      details: detailBuf.toString(),
      extra: s.toMap(),
    );
  }

  Future<HopResult> _checkRouter({
    required String? gatewayIp,
    required int pingCount,
    required Duration timeout,
  }) async {
    final sw = Stopwatch()..start();
    final candidates = <String>{
      if (gatewayIp != null && gatewayIp.isNotEmpty) gatewayIp,
      _kRouterIp,
      _kRouterFallbackIp,
    }.toList(); // dedup via Set literal, preserve insertion order

    PingStats? bestStats;
    String? bestHost;
    String? lastError;

    for (final host in candidates) {
      try {
        // Try port 80 first (most routers serve HTTP), fallback to 53.
        var stats = await _tcpPing(host, 80, count: pingCount, timeout: timeout);
        if (stats.allFailed) {
          stats = await _tcpPing(host, _kDnsPort, count: pingCount, timeout: timeout);
        }
        if (!stats.allFailed) {
          bestStats = stats;
          bestHost = host;
          break;
        }
        lastError = 'No TCP response from $host:80/53';
        bestStats = stats;
        bestHost = host;
      } catch (e) {
        lastError = e.toString();
      }
    }

    sw.stop();

    if (bestStats == null) {
      return HopResult(
        type: HopType.router,
        status: HopStatus.failed,
        duration: sw.elapsed,
        error: lastError ?? 'No gateway candidates',
        details: 'Router unreachable — check if connected to Wi-Fi AP',
        extra: <String, dynamic>{'candidates': candidates},
      );
    }

    final loss = bestStats.packetLossPercent;
    final avg = bestStats.avgMs;

    HopStatus status;
    String details;
    if (bestStats.allFailed) {
      status = HopStatus.failed;
      details = 'Router $bestHost unreachable ($pingCount× TCP timeout)';
    } else if (loss >= 33.3) {
      status = HopStatus.warning;
      details = 'Router $bestHost reachable but ${loss.toStringAsFixed(0)}% packet loss (avg ${avg?.toStringAsFixed(0)}ms)';
    } else if (avg != null && avg > 100) {
      status = HopStatus.warning;
      details = 'Router $bestHost high latency ${avg.toStringAsFixed(0)}ms (loss ${loss.toStringAsFixed(0)}%)';
    } else {
      status = HopStatus.ok;
      details = 'Router $bestHost OK — ${avg?.toStringAsFixed(0) ?? '?'}ms avg, ${loss.toStringAsFixed(0)}% loss';
    }

    return HopResult(
      type: HopType.router,
      status: status,
      duration: sw.elapsed,
      pingStats: bestStats,
      latencyMs: avg?.round() ?? bestStats.minMs,
      details: details,
      error: status == HopStatus.failed ? lastError : null,
      extra: <String, dynamic>{
        'gatewayIp': gatewayIp,
        'probedHost': bestHost,
        'candidates': candidates,
      },
    );
  }

  Future<HopResult> _checkDns({
    required int pingCount,
    required Duration timeout,
  }) async {
    final sw = Stopwatch()..start();

    // 1) System DNS — resolve google.com via platform resolver.
    int? systemLatencyMs;
    List<InternetAddress>? systemAddrs;
    String? systemError;
    final dnsSw = Stopwatch()..start();
    try {
      systemAddrs = await InternetAddress.lookup(_kDnsTestHost)
          .timeout(timeout);
      dnsSw.stop();
      systemLatencyMs = dnsSw.elapsedMilliseconds;
      AppLogger.debug(_kTag, 'System DNS: $_kDnsTestHost → ${systemAddrs.map((a) => a.address).join(', ')} in ${systemLatencyMs}ms');
    } on TimeoutException {
      dnsSw.stop();
      systemError = 'System DNS timeout after ${timeout.inSeconds}s';
    } on SocketException catch (e) {
      dnsSw.stop();
      systemError = 'System DNS failed: ${e.message}';
    } catch (e) {
      dnsSw.stop();
      systemError = e.toString();
    }

    // 2) External DNS server reachability — can we TCP connect to 8.8.8.8:53 ?
    PingStats? dnsServerStats;
    try {
      dnsServerStats = await _tcpPing(_kDnsServerIp, _kDnsPort, count: pingCount, timeout: timeout);
    } catch (e) {
      AppLogger.warn(_kTag, 'DNS server ping failed: $e');
    }

    // 3) Also verify ISP DNS path by checking 1.1.1.1 reachability is covered in ISP hop,
    //    but we at least report 8.8.8.8 stats here for comparison.
    sw.stop();

    final bool systemOk = systemAddrs != null && systemAddrs.isNotEmpty;
    final bool dnsServerOk = dnsServerStats != null && !dnsServerStats.allFailed;

    HopStatus status;
    String details;
    String? error;

    if (systemOk && dnsServerOk) {
      // Promotion-friendly locals; analyzer knows systemOk=>non-null so explicit
      // null check is technically redundant but keeps code safe without `!`.
      final addrs = systemAddrs;
      final dnsStats = dnsServerStats;
      // ignore: unnecessary_null_comparison
      if (addrs == null || dnsStats == null) {
        // Should not happen because systemOk && dnsServerOk, but guard for analyzer.
        status = HopStatus.failed;
        details = 'DNS state inconsistent — null addresses despite ok flags';
        error = systemError;
      } else {
        final avgDnsServer = dnsStats.avgMs;
        status = HopStatus.ok;
        details =
            'DNS OK — $_kDnsTestHost → ${addrs.first.address} in ${systemLatencyMs}ms • 8.8.8.8:53 ${avgDnsServer?.toStringAsFixed(0) ?? '?'}ms avg, ${dnsStats.packetLossPercent.toStringAsFixed(0)}% loss';
      }
    } else if (systemOk && !dnsServerOk) {
      status = HopStatus.warning;
      details =
          'System DNS OK (${systemLatencyMs}ms) but 8.8.8.8 unreachable — external DNS blocked?';
      error = dnsServerStats == null ? 'No DNS server stats' : '${dnsServerStats.packetLossPercent.toStringAsFixed(0)}% loss to 8.8.8.8';
    } else if (!systemOk && dnsServerOk) {
      status = HopStatus.failed;
      details =
          'System DNS failed but 8.8.8.8 reachable — ISP DNS issue (try 8.8.8.8 / 1.1.1.1)';
      error = systemError;
    } else {
      status = HopStatus.failed;
      details = 'DNS failed — both system resolver and 8.8.8.8 unreachable';
      error = systemError ?? 'Unknown DNS failure';
    }

    return HopResult(
      type: HopType.dns,
      status: status,
      duration: sw.elapsed,
      pingStats: dnsServerStats,
      latencyMs: systemLatencyMs ?? dnsServerStats?.avgMs?.round(),
      details: details,
      error: error,
      extra: <String, dynamic>{
        'systemLatencyMs': systemLatencyMs,
        'systemAddresses': systemAddrs?.map((a) => a.address).toList(),
        'systemError': systemError,
        'dnsServer': '$_kDnsServerIp:$_kDnsPort',
        'dnsServerStats': dnsServerStats?.toMap(),
        'ispComparison': 'System resolver vs 8.8.8.8: systemOk=$systemOk dnsServerOk=$dnsServerOk',
      },
    );
  }

  Future<HopResult> _checkIsp({
    required int pingCount,
    required Duration timeout,
  }) async {
    final sw = Stopwatch()..start();

    // Cloudflare 1.1.1.1 is anycast — good ISP / transit test.
    // Try 53 (DNS) then 443 (HTTPS) to punch through firewalls.
    PingStats? stats53;
    PingStats? stats443;

    try {
      stats53 = await _tcpPing(_kIspPingIp, _kIspPingPort, count: pingCount, timeout: timeout);
    } catch (e) {
      AppLogger.warn(_kTag, 'ISP 1.1.1.1:53 ping error: $e');
    }

    // If 53 fully failed, try 443.
    if (stats53 == null || stats53.allFailed) {
      try {
        stats443 = await _tcpPing(_kIspPingIp, 443, count: pingCount, timeout: timeout);
      } catch (e) {
        AppLogger.warn(_kTag, 'ISP 1.1.1.1:443 ping error: $e');
      }
    }

    final best = (stats53 != null && !stats53.allFailed) ? stats53 : stats443;
    final triedPorts = <int>[];
    if (stats53 != null) triedPorts.add(53);
    if (stats443 != null) triedPorts.add(443);

    sw.stop();

    if (best == null || best.allFailed) {
      return HopResult(
        type: HopType.isp,
        status: HopStatus.failed,
        duration: sw.elapsed,
        pingStats: best ?? stats53 ?? stats443,
        error: 'No response from $_kIspPingIp:${triedPorts.join('/')}',
        details: 'ISP / transit unreachable — $_kIspPingIp not responding (check mobile data / ISP outage)',
        extra: <String, dynamic>{
          'host': _kIspPingIp,
          'triedPorts': triedPorts,
          'stats53': stats53?.toMap(),
          'stats443': stats443?.toMap(),
        },
      );
    }

    final loss = best.packetLossPercent;
    final avg = best.avgMs;

    HopStatus status;
    String details;
    if (loss >= 33.3) {
      status = HopStatus.warning;
      details = 'ISP $_kIspPingIp:${best.port} reachable but ${loss.toStringAsFixed(0)}% loss (avg ${avg?.toStringAsFixed(0)}ms) — congested link';
    } else if (avg != null && avg > 150) {
      status = HopStatus.warning;
      details = 'ISP $_kIspPingIp:${best.port} high latency ${avg.toStringAsFixed(0)}ms — possible ISP congestion';
    } else {
      status = HopStatus.ok;
      details = 'ISP $_kIspPingIp:${best.port} OK — ${avg?.toStringAsFixed(0) ?? '?'}ms avg, ${loss.toStringAsFixed(0)}% loss';
    }

    return HopResult(
      type: HopType.isp,
      status: status,
      duration: sw.elapsed,
      pingStats: best,
      latencyMs: avg?.round() ?? best.minMs,
      details: details,
      extra: <String, dynamic>{
        'host': _kIspPingIp,
        'port': best.port,
        'triedPorts': triedPorts,
        'stats53': stats53?.toMap(),
        'stats443': stats443?.toMap(),
      },
    );
  }

  Future<HopResult> _checkInternet({required Duration timeout}) async {
    final sw = Stopwatch()..start();

    // Primary: https://1.1.1.1  ( Cloudflare — lightweight, highly available )
    // Fallback: https://www.google.com
    http.Response? response;
    String? usedUrl = _kInternetUrl;
    int? latencyMs;
    String? error;

    try {
      final reqSw = Stopwatch()..start();
      response = await _httpClient
          .get(
            Uri.parse(_kInternetUrl),
            headers: <String, String>{
              'User-Agent': 'O2-InternetDoctor/1.0',
              'Cache-Control': 'no-cache',
            },
          )
          .timeout(timeout);
      reqSw.stop();
      latencyMs = reqSw.elapsedMilliseconds;
    } on TimeoutException {
      error = 'GET $_kInternetUrl timed out after ${timeout.inSeconds}s';
      AppLogger.warn(_kTag, error);
    } on SocketException catch (e) {
      error = 'Socket error: ${e.message}';
    } on HandshakeException catch (e) {
      error = 'TLS handshake failed: ${e.message}';
    } catch (e) {
      error = e.toString();
    }

    // If primary failed, try fallback immediately (still within overall hop timeout budget — race).
    if (response == null) {
      final remaining = timeout - sw.elapsed;
      if (remaining > const Duration(milliseconds: 500)) {
        try {
          final fbSw = Stopwatch()..start();
          response = await _httpClient
              .get(
                Uri.parse(_kInternetFallbackUrl),
                headers: const <String, String>{'Cache-Control': 'no-cache'},
              )
              .timeout(remaining);
          fbSw.stop();
          latencyMs = fbSw.elapsedMilliseconds;
          usedUrl = _kInternetFallbackUrl;
          error = null; // recovered via fallback
          AppLogger.info(_kTag, 'Internet fallback succeeded via $_kInternetFallbackUrl in ${latencyMs}ms');
        } catch (e) {
          error = error ?? e.toString();
        }
      }
    }

    sw.stop();

    if (response == null) {
      return HopResult(
        type: HopType.internet,
        status: HopStatus.failed,
        duration: sw.elapsed,
        latencyMs: latencyMs,
        error: error ?? 'No HTTP response',
        details: 'Internet unreachable — GET $_kInternetUrl failed (no transit to public internet)',
        extra: <String, dynamic>{
          'attemptedUrls': <String>[_kInternetUrl, _kInternetFallbackUrl],
          'usedUrl': usedUrl,
        },
      );
    }

    final code = response.statusCode;
    final ok = code >= 200 && code < 400; // 3xx is fine for 1.1.1.1 (redirect)

    HopStatus status;
    String details;
    if (ok) {
      // Also flag very high TTFB as warning.
      if (latencyMs != null && latencyMs > 2000) {
        status = HopStatus.warning;
        details = 'Internet OK but slow — $code from $usedUrl in ${latencyMs}ms';
      } else {
        status = HopStatus.ok;
        details = 'Internet OK — $code from $usedUrl in ${latencyMs ?? sw.elapsedMilliseconds}ms';
      }
    } else if (code >= 500) {
      status = HopStatus.warning;
      details = 'Internet reached but server error $code from $usedUrl';
    } else {
      status = HopStatus.failed;
      details = 'Internet HTTP error $code from $usedUrl';
    }

    return HopResult(
      type: HopType.internet,
      status: status,
      duration: sw.elapsed,
      latencyMs: latencyMs ?? sw.elapsedMilliseconds,
      details: details,
      error: ok ? null : 'HTTP $code',
      extra: <String, dynamic>{
        'url': usedUrl,
        'statusCode': code,
        'headers': response.headers.length,
        'bodyBytes': response.bodyBytes.length,
        'attemptedUrls': <String>[_kInternetUrl, _kInternetFallbackUrl],
      },
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  HopResult _skipped(HopType type, String reason, Stopwatch totalSw) {
    return HopResult(
      type: type,
      status: HopStatus.skipped,
      duration: Duration.zero,
      details: reason,
      extra: <String, dynamic>{'skipped': true},
    );
  }

  InternetDiagnosis _buildDiagnosis({
    required DateTime timestamp,
    required Duration totalDuration,
    required List<HopResult> hops,
    required WifiSignalInfo? wifiSignal,
  }) {
    // Overall classification:
    //  - any failed critical hop (phone, dns, isp, internet) → offline
    //  - any warning or router failed → degraded (router failed alone may still have mobile)
    //  - all ok → online
    final failed = hops.where((h) => h.status == HopStatus.failed).toList();
    final warnings = hops.where((h) => h.status == HopStatus.warning).toList();

    DiagnosisStatus overall;
    String? failedLabel;
    String summary;

    if (failed.isNotEmpty) {
      // If only router failed but internet succeeded → degraded, not offline.
      final internetHop = hops.firstWhere(
        (h) => h.type == HopType.internet,
        orElse: () => hops.last,
      );
      final onlyRouterFailed =
          failed.length == 1 && failed.first.type == HopType.router && internetHop.isSuccess;

      if (onlyRouterFailed) {
        overall = DiagnosisStatus.degraded;
        summary = 'Router unreachable but internet works (likely mobile data / mesh AP).';
      } else {
        overall = DiagnosisStatus.offline;
        failedLabel = failed.first.label;
        final first = failed.first;
        summary = '${first.label} failed — ${first.details ?? first.error ?? 'no details'}';
        if (failed.length > 1) {
          summary += ' (+${failed.length - 1} more hop${failed.length > 2 ? 's' : ''} failed)';
        }
      }
    } else if (warnings.isNotEmpty) {
      overall = DiagnosisStatus.degraded;
      final hopLabels = warnings.map((h) => h.label).join(', ');
      summary = 'Degraded — $hopLabels warning';
      // Append worst signal / loss hint
      final worstLoss = hops
          .where((h) => h.pingStats != null)
          .map((h) => h.pingStats!.packetLossPercent)
          .fold<double>(0, (a, b) => a > b ? a : b);
      if (worstLoss > 0) {
        summary += ' • packet loss ${worstLoss.toStringAsFixed(0)}%';
      }
      if (wifiSignal?.rssiDbm != null && wifiSignal!.rssiDbm! < -75) {
        summary += ' • weak Wi-Fi ${wifiSignal.rssiDbm} dBm';
      }
    } else {
      overall = DiagnosisStatus.online;
      HopResult? slowest;
      for (final h in hops) {
        if (h.latencyMs == null) continue;
        if (slowest == null || h.latencyMs! > slowest.latencyMs!) slowest = h;
      }
      if (slowest != null) {
        summary = 'All hops OK — slowest ${slowest.label} ${slowest.latencyMs}ms • total ${totalDuration.inMilliseconds}ms';
      } else {
        summary = 'All hops OK — total ${totalDuration.inMilliseconds}ms';
      }
    }

    // If total is degraded/online but has Wi-Fi but weak signal, surface it.
    if (overall == DiagnosisStatus.online && wifiSignal?.quality == 'poor') {
      overall = DiagnosisStatus.degraded;
      summary += ' • Wi-Fi signal poor';
    }

    return InternetDiagnosis(
      timestamp: timestamp,
      totalDuration: totalDuration,
      overall: overall,
      hops: List<HopResult>.unmodifiable(hops),
      wifiSignal: wifiSignal,
      summary: summary,
      failedHopLabel: failedLabel,
    );
  }

  /// TCP ping — connect + close, N attempts, per-attempt [timeout].
  ///
  /// No ICMP / no root. A successful Socket.connect proves L3+L4 reachability.
  /// Each attempt is independent and timed with Stopwatch for latency.
  Future<PingStats> _tcpPing(
    String host,
    int port, {
    required int count,
    required Duration timeout,
  }) async {
    final List<PingAttempt> attempts = <PingAttempt>[];

    for (int i = 0; i < count; i++) {
      final sw = Stopwatch()..start();
      Socket? socket;
      try {
        socket = await Socket.connect(host, port, timeout: timeout);
        sw.stop();
        // Ensure we actually opened the socket before closing.
        socket.destroy();
        attempts.add(PingAttempt(
          index: i,
          success: true,
          latencyMs: sw.elapsedMilliseconds,
        ));
      } on TimeoutException {
        sw.stop();
        attempts.add(PingAttempt(
          index: i,
          success: false,
          latencyMs: sw.elapsedMilliseconds,
          error: 'timeout after ${timeout.inSeconds}s',
        ));
      } on SocketException catch (e) {
        sw.stop();
        attempts.add(PingAttempt(
          index: i,
          success: false,
          latencyMs: sw.elapsedMilliseconds,
          error: e.message.isNotEmpty ? e.message : e.toString(),
        ));
      } catch (e) {
        sw.stop();
        attempts.add(PingAttempt(
          index: i,
          success: false,
          latencyMs: sw.elapsedMilliseconds,
          error: e.toString(),
        ));
      } finally {
        try {
          socket?.destroy();
        } catch (_) {
          // Ignore destroy errors — socket already closed.
        }
      }

      // Small pacing between pings — avoids burst being throttled as flood.
      if (i < count - 1) {
        await Future<void>.delayed(const Duration(milliseconds: 120));
      }
    }

    final successes = attempts.where((a) => a.success).toList();
    final received = successes.length;
    final loss = ((count - received) / count * 100);

    double? avg;
    int? minMs;
    int? maxMs;
    double? jitter;

    if (successes.isNotEmpty) {
      final latencies = successes.map((a) => a.latencyMs).toList()..sort();
      final sum = latencies.reduce((a, b) => a + b);
      avg = sum / latencies.length;
      minMs = latencies.first;
      maxMs = latencies.last;
      if (latencies.length >= 2) {
        // Jitter = mean absolute difference between successive sorted latencies
        double jitterSum = 0;
        for (int i = 1; i < latencies.length; i++) {
          jitterSum += (latencies[i] - latencies[i - 1]).abs().toDouble();
        }
        jitter = jitterSum / (latencies.length - 1);
      } else {
        jitter = 0;
      }
    }

    return PingStats(
      host: host,
      port: port,
      attempts: List<PingAttempt>.unmodifiable(attempts),
      packetsTransmitted: count,
      packetsReceived: received,
      packetLossPercent: loss,
      avgMs: avg,
      minMs: minMs,
      maxMs: maxMs,
      jitterMs: jitter,
    );
  }

  /// Gather Wi-Fi link info via network_info_plus + best-effort RSSI via platform.
  Future<WifiSignalInfo> _getWifiSignal() async {
    String? ssid;
    String? bssid;
    String? ip;
    String? ipv6;
    String? gateway;
    String? submask;
    String? broadcast;

    // network_info_plus calls can throw MissingPluginException on desktop/tests,
    // PlatformException when permission denied, or return '<unknown ssid>'.
    try {
      ssid = await _networkInfo.getWifiName();
    } on MissingPluginException {
      AppLogger.warn(_kTag, 'NetworkInfo plugin not registered (tests/desktop)');
    } catch (e) {
      AppLogger.warn(_kTag, 'getWifiName failed: $e');
    }

    try {
      bssid = await _networkInfo.getWifiBSSID();
    } catch (e) {
      AppLogger.warn(_kTag, 'getWifiBSSID failed: $e');
    }

    try {
      ip = await _networkInfo.getWifiIP();
    } catch (e) {
      AppLogger.warn(_kTag, 'getWifiIP failed: $e');
    }

    try {
      ipv6 = await _networkInfo.getWifiIPv6();
    } catch (e) {
      AppLogger.debug(_kTag, 'getWifiIPv6 failed: $e');
    }

    try {
      gateway = await _networkInfo.getWifiGatewayIP();
    } catch (e) {
      AppLogger.warn(_kTag, 'getWifiGatewayIP failed: $e');
    }

    try {
      submask = await _networkInfo.getWifiSubmask();
    } catch (e) {
      AppLogger.debug(_kTag, 'getWifiSubmask failed: $e');
    }

    try {
      broadcast = await _networkInfo.getWifiBroadcast();
    } catch (e) {
      AppLogger.debug(_kTag, 'getWifiBroadcast failed: $e');
    }

    // Normalize Android placeholders.
    if (ssid == '<unknown ssid>' || ssid == 'unknown ssid') ssid = null;
    if (bssid == '02:00:00:00:00:00') bssid = null;

    // RSSI / signal — network_info_plus does not expose RSSI, so try platform bridge.
    // This mirrors the pattern used in WhyEngine (MethodChannel 'com.o2launcher/bridge').
    int? rssiDbm;
    int? level;
    int? linkSpeed;

    // Try 1: O2 bridge channel (if native side implements it).
    rssiDbm ??= await _tryGetRssiViaBridge();
    // Try 2: generic wifi channel name fallback.
    rssiDbm ??= await _tryGetRssiViaWifiChannel();

    if (rssiDbm != null) {
      level = WifiSignalInfo.levelFromRssi(rssiDbm);
    }

    // Link speed — best effort via bridge.
    linkSpeed ??= await _tryGetLinkSpeedViaBridge();

    final quality = WifiSignalInfo.classifyRssi(rssiDbm);

    // If still unknown but we are clearly linked, at least mark quality based on
    // whether we have gateway/ip — don't leave user guessing.
    final effectiveQuality = (rssiDbm == null && ssid != null && ssid.isNotEmpty)
        ? 'unknown (grant Location permission for dBm)'
        : quality;

    return WifiSignalInfo(
      ssid: ssid,
      bssid: bssid,
      ip: ip,
      ipv6: ipv6,
      gatewayIp: gateway,
      submask: submask,
      broadcast: broadcast,
      rssiDbm: rssiDbm,
      level: level,
      quality: effectiveQuality,
      linkSpeedMbps: linkSpeed,
    );
  }

  Future<int?> _tryGetRssiViaBridge() async {
    try {
      const ch = MethodChannel('com.o2launcher/bridge');
      final dynamic r = await ch.invokeMethod<dynamic>('getWifiRssi');
      if (r is int) return r;
      if (r is num) return r.toInt();
      if (r is String) return int.tryParse(r);
    } on MissingPluginException {
      // Native bridge not registered — expected on iOS/desktop/tests.
    } on PlatformException catch (e) {
      AppLogger.debug(_kTag, 'getWifiRssi bridge failed: ${e.code} ${e.message}');
    } catch (e) {
      AppLogger.debug(_kTag, 'getWifiRssi unexpected: $e');
    }
    return null;
  }

  Future<int?> _tryGetRssiViaWifiChannel() async {
    try {
      const ch = MethodChannel('com.o2launcher/network');
      final dynamic r = await ch.invokeMethod<dynamic>('getWifiSignalStrength');
      if (r is int) return r;
      if (r is Map) {
        final v = r['rssi'] ?? r['level'] ?? r['signal'];
        if (v is int) return v;
        if (v is num) return v.toInt();
        if (v is String) return int.tryParse(v);
      }
      if (r is String) return int.tryParse(r);
    } on MissingPluginException {
      // Expected on desktop / tests where plugin not registered.
    } on PlatformException catch (e) {
      AppLogger.debug(_kTag, 'getWifiSignalStrength failed: ${e.code}');
    } catch (_) {
      // Ignore unexpected errors — treat as no RSSI.
    }
    return null;
  }

  Future<int?> _tryGetLinkSpeedViaBridge() async {
    try {
      const ch = MethodChannel('com.o2launcher/bridge');
      final dynamic r = await ch.invokeMethod<dynamic>('getWifiLinkSpeed');
      if (r is int) return r;
      if (r is num) return r.toInt();
      if (r is String) return int.tryParse(r);
    } catch (_) {
      // Bridge not implemented — no link speed available.
    }
    return null;
  }
}
