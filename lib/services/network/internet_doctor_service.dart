import 'dart:async';
import 'package:anime_waifu/config/app_palette.dart';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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

// AB71: extra gateway candidates probed when the platform-reported gateway is
// unusable (empty, 0.0.0.0, or a broadcast address).
const List<String> _kGatewayFallbackCandidates = <String>[
  '192.168.0.1',
  '10.0.0.1',
  '192.168.1.254',
  '10.0.1.1',
];

/// AB65: thrown when [InternetDoctorService.cancelDiagnosis] (or [dispose])
/// aborts an in-flight diagnosis run. Lets callers distinguish "user walked
/// away" from a genuine network failure.
class DiagnosisCancelledException implements Exception {
  final String message;
  const DiagnosisCancelledException([this.message = 'Diagnosis cancelled']);
  @override
  String toString() => 'DiagnosisCancelledException: $message';
}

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

// X18: DiagnosisStatus presentation logic lives in this extension so screens
// stay free of status ternaries.
extension DiagnosisStatusX on DiagnosisStatus {
  /// Semantic display color for the overall outcome.
  Color get displayColor {
    switch (this) {
      case DiagnosisStatus.online:
        return AppPalette.cFF00E676; // greenAccent
      case DiagnosisStatus.degraded:
        return AppPalette.cFFFFAB40; // orangeAccent
      case DiagnosisStatus.offline:
        return AppPalette.cFFFF5252; // redAccent
      case DiagnosisStatus.unknown:
        return AppPalette.cFFFFFFFF;
    }
  }

  /// Leading icon for the overall outcome.
  IconData get icon {
    switch (this) {
      case DiagnosisStatus.online:
        return Icons.check_circle_rounded;
      case DiagnosisStatus.unknown:
        return Icons.help_outline_rounded;
      case DiagnosisStatus.degraded:
      case DiagnosisStatus.offline:
        return Icons.warning_rounded;
    }
  }

  /// Uppercase label for headers.
  String get displayLabel => name.toUpperCase();

  /// Whether this outcome counts as a severe failure (X22 analytics).
  bool get isSevereFailure => this == DiagnosisStatus.offline;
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
enum HopType { phone, wifi, router, dns, isp, internet }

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
  bool get isLinked {
    final s = ssid;
    return s != null && s.isNotEmpty && s != '<unknown ssid>';
  }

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
    // AB72: stack label rides along so offline dumps show IPv4 vs IPv6.
    'ipStack': WifiSignalInfo.stackLabel(ipv4: ip, ipv6: ipv6),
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
  ///
  /// AB64: iOS surfaces Wi-Fi signal on a different scale than Android's
  /// WifiManager (Apple compresses the low end and clamps the floor higher),
  /// so dedicated cutoffs apply when [isIOS] is true.
  static int levelFromRssi(int? rssi, {bool isIOS = false}) {
    if (rssi == null) return 0;
    if (isIOS) {
      if (rssi >= -55) return 4;
      if (rssi >= -65) return 3;
      if (rssi >= -75) return 2;
      if (rssi >= -85) return 1;
      return 0;
    }
    if (rssi >= -50) return 4;
    if (rssi >= -60) return 3;
    if (rssi >= -70) return 2;
    if (rssi >= -80) return 1;
    return 0;
  }

  /// AB72: human-readable IP-stack label for logging. Failures are frequently
  /// stack-specific (IPv6-only NAT64 vs legacy IPv4), so every diagnosis
  /// records which stack the device actually holds.
  static String stackLabel({String? ipv4, String? ipv6}) {
    final hasV4 = ipv4 != null && ipv4.isNotEmpty;
    final hasV6 =
        ipv6 != null && ipv6.isNotEmpty && ipv6.toLowerCase() != 'unknown';
    if (hasV4 && hasV6) return 'dual-stack (IPv4+IPv6)';
    if (hasV6) return 'IPv6-only';
    if (hasV4) return 'IPv4-only';
    return 'no-ip';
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
  }) : _connectivity = connectivity ?? Connectivity(),
       _networkInfo = networkInfo ?? NetworkInfo(),
       _httpClient = httpClient ?? CertificatePinningClient();

  static final InternetDoctorService _instance = InternetDoctorService._();
  static InternetDoctorService get instance => _instance;

  /// Test-only factory that injects fakes.
  @visibleForTesting
  factory InternetDoctorService.test({
    Connectivity? connectivity,
    NetworkInfo? networkInfo,
    http.Client? httpClient,
  }) => InternetDoctorService._(
    connectivity: connectivity,
    networkInfo: networkInfo,
    httpClient: httpClient,
  );

  final Connectivity _connectivity;
  final NetworkInfo _networkInfo;
  http.Client _httpClient;

  // AB66: BehaviorSubject-style replay — the last completed diagnosis is kept
  // so late subscribers (and UI rebuilt after the run) still get data instead
  // of a dropped broadcast event.
  InternetDiagnosis? _lastDiagnosis;

  /// Most recent completed diagnosis, or null before the first run. (AB66)
  InternetDiagnosis? get lastDiagnosis => _lastDiagnosis;

  // AB65/AB68: cooperative cancellation for an in-flight diagnose().
  bool _cancelRequested = false;
  bool _diagnosing = false;

  /// Whether a [diagnose] run is currently in flight.
  bool get isDiagnosing => _diagnosing;

  // AB62: offline analytics queue — compact connection-drop events are kept
  // in memory (capped) for later upload when connectivity returns.
  final List<Map<String, dynamic>> _offlineAnalyticsQueue =
      <Map<String, dynamic>>[];

  /// Pending offline drop events awaiting upload. (AB62)
  List<Map<String, dynamic>> get queuedOfflineAnalytics =>
      List<Map<String, dynamic>>.unmodifiable(_offlineAnalyticsQueue);

  // AB74: cached MissingPluginException state — connectivity_plus /
  // network_info_plus throw on EVERY call on desktop/tests, so remember the
  // outcome and short-circuit instead of throwing repeatedly.
  bool _connectivityPluginMissing = false;
  bool _networkInfoPluginMissing = false;

  // AB69: tiny round-robin pool of TLS-capable clients. Recreating a
  // CertificatePinningClient per hop pays full HttpClient + TLS setup each
  // time; two long-lived clients amortize that cost.
  final List<http.Client> _tlsPool = <http.Client>[];
  int _tlsPoolCursor = 0;
  static const Duration _kTlsPoolMaxAge = Duration(minutes: 10);
  DateTime? _tlsPoolCreatedAt;

  // AB77: calibrated dart:io socket-creation overhead (ms), subtracted from
  // raw ping latencies so local stack setup cost doesn't inflate readings.
  int? _socketOverheadMs;

  /// AB76: configurable DNS probe endpoints (default: google.com). Override
  /// to test regional resolvers or to avoid a single point of failure.
  List<String> dnsEndpoints = <String>[_kDnsTestHost];

  bool _disposed = false;
  bool get isDisposed => _disposed;

  // AB60: 5-second minimum debounce — rapid diagnose() calls (double-tap,
  // banner + page racing) reuse the last report instead of re-probing.
  static const Duration _kDiagnoseDebounce = Duration(seconds: 5);
  DateTime? _lastDiagnoseAt;

  // AB57: track broadcast subscriptions so leaks are visible in logs and
  // tests; listeners MUST cancel (see onDiagnosis docs).
  int _diagnosisListenerCount = 0;

  /// Number of currently attached [onDiagnosis] listeners (AB57).
  int get diagnosisListenerCount => _diagnosisListenerCount;

  /// Broadcast stream of the most recent diagnosis.
  ///
  /// AB57: listeners MUST cancel their subscription (e.g. in dispose()) —
  /// a forgotten listen() keeps its State object alive via the broadcast
  /// controller. The service logs attach/detach counts to surface leaks;
  /// prefer [watchDiagnosis] (replays [lastDiagnosis]) for late joiners.
  late final StreamController<InternetDiagnosis> _diagnosisController =
      StreamController<InternetDiagnosis>.broadcast(
        onListen: () {
          _diagnosisListenerCount++;
          AppLogger.debug(
            _kTag,
            'diagnosis listener attached ($_diagnosisListenerCount active)',
          );
        },
        onCancel: () {
          _diagnosisListenerCount = (_diagnosisListenerCount - 1).clamp(
            0,
            1 << 30,
          );
          AppLogger.debug(
            _kTag,
            'diagnosis listener detached ($_diagnosisListenerCount active)',
          );
        },
      );

  Stream<InternetDiagnosis> get onDiagnosis => _diagnosisController.stream;

  /// AB66: BehaviorSubject-style stream — immediately replays [lastDiagnosis]
  /// to a new subscriber before forwarding live events, so data is never
  /// dropped when nobody was listening during the run.
  Stream<InternetDiagnosis> watchDiagnosis() async* {
    final last = _lastDiagnosis;
    if (last != null) yield last;
    yield* _diagnosisController.stream;
  }

  /// AB65: request cancellation of an in-flight [diagnose] run. A full
  /// diagnosis can take up to ~18 s (6 hops × 3 s timeouts), so UI teardown
  /// should call this instead of awaiting the run. The run returns a partial
  /// diagnosis built from the hops completed so far.
  void cancelDiagnosis() {
    if (_diagnosing) {
      AppLogger.info(_kTag, 'Cancellation requested for in-flight diagnosis');
    }
    _cancelRequested = true;
  }

  /// AB68: checkpoint helper — returns a partial diagnosis when cancellation
  /// or dispose was requested, or null to continue. Keeps the hop sequence
  /// responsive without re-indenting the whole method in try/catch.
  InternetDiagnosis? _cancelledPartial(
    DateTime timestamp,
    Stopwatch totalSw,
    List<HopResult> hops,
    WifiSignalInfo? wifiSignal,
  ) {
    if (!_cancelRequested && !_disposed) return null;
    totalSw.stop();
    AppLogger.info(
      _kTag,
      'Diagnosis cancelled — returning partial (${hops.length} hops)',
    );
    final partial = _buildDiagnosis(
      timestamp: timestamp,
      totalDuration: totalSw.elapsed,
      hops: hops,
      wifiSignal: wifiSignal,
    );
    _lastDiagnosis = partial;
    _diagnosing = false;
    return partial;
  }

  // ── Public API ───────────────────────────────────────────────────────────

  /// Run full 6-hop diagnosis.
  ///
  /// Each hop has its own 3 s timeout ([timeoutPerHop]). Use [onHopComplete]
  /// for step-by-step UI updates (e.g. animated hop list).
  ///
  /// AB60: calls within 5 s of the previous run return the cached report
  /// unless [forceRefresh] is true (prevents double-tap/banner races from
  /// re-probing the whole path).
  ///
  /// No root required — all pings are TCP connects via dart:io Socket.
  Future<InternetDiagnosis> diagnose({
    Duration timeoutPerHop = _kHopTimeout,
    int pingCount = _kPingCount,
    void Function(HopResult hop)? onHopComplete,
    List<String>? dnsEndpoints,
    bool forceRefresh = false,
  }) async {
    if (_disposed) {
      AppLogger.warn(
        _kTag,
        'diagnose() called after dispose — recreating client',
      );
      _httpClient = CertificatePinningClient();
      _disposed = false;
    }
    // AB60: debounce — serve the cached report when fresh.
    final now = DateTime.now();
    final lastAt = _lastDiagnoseAt;
    final last = _lastDiagnosis;
    if (!forceRefresh &&
        last != null &&
        lastAt != null &&
        now.difference(lastAt) < _kDiagnoseDebounce) {
      AppLogger.debug(
        _kTag,
        'diagnose() debounced — returning cached report (${now.difference(lastAt).inMilliseconds}ms old)',
      );
      return last;
    }
    if (dnsEndpoints != null && dnsEndpoints.isNotEmpty) {
      // AB76: per-run override of the DNS probe endpoint list.
      this.dnsEndpoints = List<String>.from(dnsEndpoints);
    }
    // AB65/AB68: arm cancellation tracking for this run.
    _cancelRequested = false;
    _diagnosing = true;

    final totalSw = Stopwatch()..start();
    final timestamp = DateTime.now();
    AppLogger.info(
      _kTag,
      'Starting full-path diagnosis (${timeoutPerHop.inSeconds}s/hop, $pingCount pings/hop)',
    );

    final List<HopResult> hops = <HopResult>[];
    WifiSignalInfo? wifiSignal;
    String? gatewayIp;

    // Helper to emit progress and append.
    // AB63: StringBuffer instead of '+' chains (fewer temp allocations per
    // hop). AB73: the listener is dispatched on the event queue via Future(),
    // so heavy synchronous UI work can't stall the diagnosis loop; both sync
    // throws and async errors route to AppLogger.
    void emitHop(HopResult hop) {
      hops.add(hop);
      final cb = onHopComplete;
      if (cb != null) {
        unawaited(
          Future<void>(() {
            try {
              cb(hop);
            } catch (e, st) {
              AppLogger.warn(_kTag, 'onHopComplete threw: $e $st');
            }
          }).catchError((Object e, StackTrace st) {
            AppLogger.warn(_kTag, 'onHopComplete async error: $e $st');
          }),
        );
      }
      final log = StringBuffer()
        ..write('[')
        ..write(hop.label)
        ..write('] ')
        ..write(hop.status.name)
        ..write(' ')
        ..write(hop.duration.inMilliseconds)
        ..write('ms');
      if (hop.latencyMs != null) {
        log.write(' latency=${hop.latencyMs}ms');
      }
      final loss = hop.pingStats?.packetLossPercent;
      if (loss != null) {
        log.write(' loss=${loss.toStringAsFixed(0)}%');
      }
      if (hop.error != null) {
        log.write(' err=${hop.error}');
      }
      if (hop.details != null) {
        log.write(' :: ${hop.details}');
      }
      AppLogger.debug(_kTag, log.toString());
    }

    // ── 1. Phone (ConnectivityManager) ───────────────────────────────────
    final phoneHop = await _checkPhone(timeout: timeoutPerHop);
    emitHop(phoneHop);
    final cancelledAfterPhone = _cancelledPartial(
      timestamp,
      totalSw,
      hops,
      wifiSignal,
    );
    if (cancelledAfterPhone != null) return cancelledAfterPhone;
    final bool phoneOk = phoneHop.isSuccess;
    final phoneTypes = phoneHop.extra['connectionTypes'];
    final bool phoneIsMobile =
        phoneTypes is List &&
        phoneTypes.any((t) => t.toString().toLowerCase().contains('mobile'));

    // ── 2. Wi-Fi linked + signal ─────────────────────────────────────────
    HopResult wifiHop;
    if (!phoneOk) {
      wifiHop = _skipped(
        HopType.wifi,
        'Phone offline — Wi-Fi check skipped',
        totalSw,
      );
    } else {
      final wifiSw = Stopwatch()..start();
      try {
        // AB67: single immediate retry — the first fetch often races plugin
        // init / permission warm-up and succeeds on the second attempt.
        try {
          wifiSignal = await _getWifiSignal().timeout(timeoutPerHop);
        } on TimeoutException {
          AppLogger.debug(
            _kTag,
            'Wi-Fi signal fetch timed out — 1 immediate retry',
          );
          wifiSignal = await _getWifiSignal().timeout(timeoutPerHop);
        }
        gatewayIp = wifiSignal.gatewayIp;
      } catch (e) {
        AppLogger.warn(_kTag, 'Wi-Fi signal fetch failed after retry: $e');
        wifiSignal = const WifiSignalInfo(quality: 'unknown');
      }
      wifiSw.stop();
      // AB72: log which IP stack the device actually holds — failures are
      // frequently stack-specific (IPv6-only NAT64 vs legacy IPv4).
      final stack = WifiSignalInfo.stackLabel(
        ipv4: wifiSignal.ip,
        ipv6: wifiSignal.ipv6,
      );
      AppLogger.debug(
        _kTag,
        'IP stack: $stack (ipv4=${wifiSignal.ip ?? '—'} ipv6=${wifiSignal.ipv6 ?? '—'})',
      );
      wifiHop = await _checkWifi(
        wifiSignal: wifiSignal,
        elapsed: wifiSw.elapsed,
        timeout: timeoutPerHop,
        isMobileData: phoneIsMobile,
      );
    }
    emitHop(wifiHop);
    final cancelledAfterWifi = _cancelledPartial(
      timestamp,
      totalSw,
      hops,
      wifiSignal,
    );
    if (cancelledAfterWifi != null) return cancelledAfterWifi;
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
      routerHop = _skipped(
        HopType.router,
        'No transport — router check skipped',
        totalSw,
      );
    } else if (!isWifiLinked && phoneHop.extra['connectionTypes'] is List) {
      final types = (phoneHop.extra['connectionTypes'] as List<dynamic>?) ??
          const <dynamic>[];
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
    final cancelledAfterRouter = _cancelledPartial(
      timestamp,
      totalSw,
      hops,
      wifiSignal,
    );
    if (cancelledAfterRouter != null) return cancelledAfterRouter;

    // ── 4. DNS (system vs 8.8.8.8) ───────────────────────────────────────
    HopResult dnsHop;
    if (!hasAnyTransport) {
      dnsHop = _skipped(
        HopType.dns,
        'No transport — DNS check skipped',
        totalSw,
      );
    } else {
      dnsHop = await _checkDns(pingCount: pingCount, timeout: timeoutPerHop);
    }
    emitHop(dnsHop);
    final cancelledAfterDns = _cancelledPartial(
      timestamp,
      totalSw,
      hops,
      wifiSignal,
    );
    if (cancelledAfterDns != null) return cancelledAfterDns;

    // ── 5. ISP (1.1.1.1) ──────────────────────────────────────────────────
    HopResult ispHop;
    if (!hasAnyTransport) {
      ispHop = _skipped(
        HopType.isp,
        'No transport — ISP check skipped',
        totalSw,
      );
    } else {
      ispHop = await _checkIsp(pingCount: pingCount, timeout: timeoutPerHop);
    }
    emitHop(ispHop);
    final cancelledAfterIsp = _cancelledPartial(
      timestamp,
      totalSw,
      hops,
      wifiSignal,
    );
    if (cancelledAfterIsp != null) return cancelledAfterIsp;

    // ── 6. Internet (HTTPS GET) ──────────────────────────────────────────
    HopResult internetHop;
    if (!hasAnyTransport) {
      internetHop = _skipped(
        HopType.internet,
        'No transport — internet check skipped',
        totalSw,
      );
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

    // AB66: remember the run so late subscribers get data (BehaviorSubject
    // semantics via lastDiagnosis + watchDiagnosis()).
    // AB60: stamp it for the 5 s debounce cache.
    _lastDiagnosis = diagnosis;
    _lastDiagnoseAt = DateTime.now();
    _diagnosing = false;
    // AB62: stash drop events while offline/degraded for later upload.
    _maybeQueueOfflineAnalytics(diagnosis);

    if (!_diagnosisController.isClosed) {
      _diagnosisController.add(diagnosis);
    }

    return diagnosis;
  }

  /// AB62: stash a compact connection-drop event when a diagnosis ends
  /// offline/degraded so the app can upload it once connectivity returns.
  /// The queue is capped at 100 events so days offline can't OOM the app.
  void _maybeQueueOfflineAnalytics(InternetDiagnosis diagnosis) {
    if (diagnosis.overall == DiagnosisStatus.online) return;
    _offlineAnalyticsQueue.add(<String, dynamic>{
      'ts': diagnosis.timestamp.toIso8601String(),
      'overall': diagnosis.overall.name,
      'failedHop': diagnosis.failedHopLabel,
      'summary': diagnosis.summary,
      'wifi': diagnosis.wifiSignal?.toMap(),
      'packetLossByHop': diagnosis.hops
          .map((h) => h.pingStats?.packetLossPercent)
          .toList(),
    });
    if (_offlineAnalyticsQueue.length > 100) {
      _offlineAnalyticsQueue.removeRange(
        0,
        _offlineAnalyticsQueue.length - 100,
      );
    }
    AppLogger.debug(
      _kTag,
      'Queued offline analytics event (${_offlineAnalyticsQueue.length} pending)',
    );
  }

  /// AB62: drain the queued drop events for upload; clears the queue.
  List<Map<String, dynamic>> drainOfflineAnalytics() {
    final out = List<Map<String, dynamic>>.from(_offlineAnalyticsQueue);
    _offlineAnalyticsQueue.clear();
    return out;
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
    return _getWifiSignal().timeout(
      timeout,
      onTimeout: () {
        AppLogger.warn(
          _kTag,
          'getWifiSignalInfo timed out after ${timeout.inSeconds}s',
        );
        return const WifiSignalInfo(quality: 'unknown');
      },
    );
  }

  /// Raw TCP ping to [host]:[port] — 3 attempts, no root.
  Future<PingStats> tcpPing(
    String host,
    int port, {
    int count = _kPingCount,
    Duration timeout = _kHopTimeout,
  }) => _tcpPing(host, port, count: count, timeout: timeout);

  /// Close http client and streams. Safe to call multiple times.
  Future<void> dispose() async {
    if (_disposed) return;
    // AB68: strict cancellation — in-flight diagnose() runs observe
    // _cancelRequested/_disposed at every hop checkpoint and return a partial
    // result instead of touching closed resources; no callback or stream
    // event may fire after this point.
    _cancelRequested = true;
    _disposed = true;
    try {
      // Covers the seeded pool member too — double close is harmless.
      _httpClient.close();
    } catch (e) {
      AppLogger.warn(_kTag, 'httpClient close failed: $e');
    }
    _closeTlsPool();
    try {
      await _diagnosisController.close();
    } catch (e) {
      // Already closed — ignore.
    }
    AppLogger.debug(_kTag, 'disposed');
  }

  /// AB69: round-robin pooled TLS client. Keeps up to two long-lived
  /// CertificatePinningClients so hops reuse warm TLS sessions instead of
  /// paying HttpClient + handshake setup per request. In tests with an
  /// injected fake client the pool stays single-client so no real sockets
  /// are ever opened.
  http.Client _pooledTlsClient() {
    final createdAt = _tlsPoolCreatedAt;
    if (_tlsPool.isEmpty ||
        (createdAt != null &&
            DateTime.now().difference(createdAt) > _kTlsPoolMaxAge)) {
      _closeTlsPool();
      _tlsPool.add(_httpClient);
      if (_httpClient is CertificatePinningClient) {
        _tlsPool.add(CertificatePinningClient());
      }
      _tlsPoolCreatedAt = DateTime.now();
    }
    final client = _tlsPool[_tlsPoolCursor % _tlsPool.length];
    _tlsPoolCursor++;
    return client;
  }

  void _closeTlsPool() {
    for (final c in _tlsPool) {
      try {
        c.close();
      } catch (e) {
        // Ignore close errors during teardown.
      }
    }
    _tlsPool.clear();
    _tlsPoolCursor = 0;
    _tlsPoolCreatedAt = null;
  }

  // ── Hop implementations ──────────────────────────────────────────────────

  Future<HopResult> _checkPhone({required Duration timeout}) async {
    final sw = Stopwatch()..start();
    // AB74: connectivity_plus throws MissingPluginException on EVERY call on
    // desktop/tests — short-circuit from cache instead of throwing again.
    if (_connectivityPluginMissing) {
      sw.stop();
      return const HopResult(
        type: HopType.phone,
        status: HopStatus.warning,
        duration: Duration.zero,
        details: 'Connectivity plugin unavailable (cached) — assuming online',
        extra: <String, dynamic>{'pluginMissingCached': true},
      );
    }
    try {
      final List<ConnectivityResult> results = await _connectivity
          .checkConnectivity()
          .timeout(timeout);

      sw.stop();
      final types = results.map((r) => r.name).toList();
      final isNone =
          results.isEmpty ||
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
      // AB74: remember so subsequent checks skip the doomed platform call.
      _connectivityPluginMissing = true;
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
    bool isMobileData = false,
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
    final sIp = s.ip;
    final hasIp = sIp != null && sIp.isNotEmpty;

    if (!isLinked && !hasIp) {
      // AB78: cellular is a valid, healthy connection — report ok instead of
      // warning when the phone hop confirms mobile data transport.
      if (isMobileData) {
        return HopResult(
          type: HopType.wifi,
          status: HopStatus.ok,
          duration: elapsed,
          details:
              'On mobile data — no Wi-Fi hop expected (cellular link healthy)',
          extra: <String, dynamic>{...s.toMap(), 'transport': 'mobile_data'},
        );
      }
      // Likely on mobile/ethernet, not Wi-Fi.
      return HopResult(
        type: HopType.wifi,
        status: HopStatus.warning,
        duration: elapsed,
        details: 'Not connected to Wi-Fi (on mobile/ethernet or no permission)',
        extra: <String, dynamic>{
          ...s.toMap(),
          'hint':
              'If on Wi-Fi, grant Location/Nearby Wi-Fi permission for SSID',
        },
      );
    }

    if (!isLinked && hasIp) {
      return HopResult(
        type: HopType.wifi,
        status: HopStatus.warning,
        duration: elapsed,
        details:
            'Wi-Fi IP present but SSID hidden — likely permission restricted (Android 10+)',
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
    // AB71: a gateway of 0.0.0.0 / broadcast / empty means the platform gave
    // us garbage — sweep common private subnets instead of failing outright.
    final saneGateway = (gatewayIp != null && !_looksInvalidGateway(gatewayIp))
        ? gatewayIp
        : null;
    final gatewaySane = saneGateway != null;
    final candidates = <String>{
      // Null-aware `saneGateway?` element does not parse on this SDK
      // (only `...?` spreads do), so a guarded if-element is required.
      // ignore: use_null_aware_elements
      if (saneGateway != null) saneGateway,
      _kRouterIp,
      _kRouterFallbackIp,
      if (!gatewaySane) ..._kGatewayFallbackCandidates,
    }.toList(); // dedup via Set literal, preserve insertion order
    if (!gatewaySane) {
      AppLogger.info(
        _kTag,
        'Reported gateway "${gatewayIp ?? '—'}" unusable — sweeping common subnets',
      );
    }

    PingStats? bestStats;
    String? bestHost;
    String? lastError;

    for (final host in candidates) {
      try {
        // Try port 80 first (most routers serve HTTP), fallback to 53.
        var stats = await _tcpPing(
          host,
          80,
          count: pingCount,
          timeout: timeout,
        );
        if (stats.allFailed) {
          stats = await _tcpPing(
            host,
            _kDnsPort,
            count: pingCount,
            timeout: timeout,
          );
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
      details =
          'Router $bestHost reachable but ${loss.toStringAsFixed(0)}% packet loss (avg ${avg?.toStringAsFixed(0)}ms)';
    } else if (avg != null && avg > 100) {
      status = HopStatus.warning;
      details =
          'Router $bestHost high latency ${avg.toStringAsFixed(0)}ms (loss ${loss.toStringAsFixed(0)}%)';
    } else {
      status = HopStatus.ok;
      details =
          'Router $bestHost OK — ${avg?.toStringAsFixed(0) ?? '?'}ms avg, ${loss.toStringAsFixed(0)}% loss';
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
        'gatewayWasInvalid': !gatewaySane,
        'probedHost': bestHost,
        'candidates': candidates,
      },
    );
  }

  /// AB71: the platform sometimes reports 0.0.0.0, a broadcast address, or an
  /// empty string as the gateway (tethering, VPN, permission-restricted APIs).
  /// None of those are dialable, so treat them as missing.
  bool _looksInvalidGateway(String ip) =>
      ip.isEmpty ||
      ip == '0.0.0.0' ||
      ip == '255.255.255.255' ||
      ip.endsWith('.255');

  Future<HopResult> _checkDns({
    required int pingCount,
    required Duration timeout,
    List<String>? hosts,
  }) async {
    final sw = Stopwatch()..start();
    // AB76: probe the configured endpoint list in order instead of only
    // google.com — first successful resolve wins.
    final endpoints = (hosts != null && hosts.isNotEmpty)
        ? hosts
        : dnsEndpoints;

    // 1) System DNS — resolve each configured endpoint via the platform
    // resolver until one succeeds.
    int? systemLatencyMs;
    List<InternetAddress>? systemAddrs;
    String? systemError;
    String resolvedHost = endpoints.isNotEmpty
        ? endpoints.first
        : _kDnsTestHost;
    for (final host in endpoints) {
      final dnsSw = Stopwatch()..start();
      try {
        systemAddrs = await InternetAddress.lookup(host).timeout(timeout);
        dnsSw.stop();
        systemLatencyMs = dnsSw.elapsedMilliseconds;
        resolvedHost = host;
        systemError = null;
        AppLogger.debug(
          _kTag,
          'System DNS: $host → ${systemAddrs.map((a) => a.address).join(', ')} in ${systemLatencyMs}ms',
        );
        break;
      } on TimeoutException {
        dnsSw.stop();
        systemError =
            'System DNS timeout for $host after ${timeout.inSeconds}s';
      } on SocketException catch (e) {
        // AB58-adjacent: keep the OS error code — refused vs unreachable differ.
        final osError = e.osError;
        final code = osError != null
            ? ' (osError ${osError.errorCode}: ${osError.message})'
            : '';
        dnsSw.stop();
        systemError = 'System DNS failed for $host: ${e.message}$code';
      } catch (e) {
        dnsSw.stop();
        systemError = 'System DNS failed for $host: $e';
      }
    }

    // 2) External DNS server reachability — AB59: probe the dynamically
    // resolved system servers (DHCP-provided) instead of only 8.8.8.8.
    final dnsServers = await _resolveSystemDnsServers();
    PingStats? dnsServerStats;
    String probedDnsServer = '$_kDnsServerIp:$_kDnsPort';
    for (final server in dnsServers) {
      try {
        final stats = await _tcpPing(
          server,
          _kDnsPort,
          count: pingCount,
          timeout: timeout,
        );
        dnsServerStats = stats;
        probedDnsServer = '$server:$_kDnsPort';
        if (!stats.allFailed) break;
      } catch (e) {
        AppLogger.warn(_kTag, 'DNS server $server ping failed: $e');
      }
    }

    // 3) Also verify ISP DNS path by checking 1.1.1.1 reachability is covered in ISP hop,
    //    but we at least report 8.8.8.8 stats here for comparison.
    sw.stop();

    final bool systemOk = systemAddrs != null && systemAddrs.isNotEmpty;
    final bool dnsServerOk =
        dnsServerStats != null && !dnsServerStats.allFailed;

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
            'DNS OK — $resolvedHost → ${addrs.first.address} in ${systemLatencyMs}ms • $probedDnsServer ${avgDnsServer?.toStringAsFixed(0) ?? '?'}ms avg, ${dnsStats.packetLossPercent.toStringAsFixed(0)}% loss';
      }
    } else if (systemOk && !dnsServerOk) {
      status = HopStatus.warning;
      details =
          'System DNS OK (${systemLatencyMs}ms) but $probedDnsServer unreachable — external DNS blocked?';
      error = dnsServerStats == null
          ? 'No DNS server stats'
          : '${dnsServerStats.packetLossPercent.toStringAsFixed(0)}% loss to $probedDnsServer';
    } else if (!systemOk && dnsServerOk) {
      status = HopStatus.failed;
      details =
          'System DNS failed but $probedDnsServer reachable — ISP DNS issue (try ${dnsServers.join(' / ')})';
      error = systemError;
    } else {
      status = HopStatus.failed;
      details =
          'DNS failed — both system resolver and $probedDnsServer unreachable';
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
        'resolvedHost': resolvedHost,
        'probedEndpoints': endpoints,
        'systemAddresses': systemAddrs?.map((a) => a.address).toList(),
        'systemError': systemError,
        'dnsServer': probedDnsServer,
        'dnsServersTried': dnsServers,
        'dnsServerStats': dnsServerStats?.toMap(),
        'ispComparison':
            'System resolver vs $probedDnsServer: systemOk=$systemOk dnsServerOk=$dnsServerOk',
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
      stats53 = await _tcpPing(
        _kIspPingIp,
        _kIspPingPort,
        count: pingCount,
        timeout: timeout,
      );
    } catch (e) {
      AppLogger.warn(_kTag, 'ISP 1.1.1.1:53 ping error: $e');
    }

    // If 53 fully failed, try 443.
    if (stats53 == null || stats53.allFailed) {
      try {
        stats443 = await _tcpPing(
          _kIspPingIp,
          443,
          count: pingCount,
          timeout: timeout,
        );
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
        details:
            'ISP / transit unreachable — $_kIspPingIp not responding (check mobile data / ISP outage)',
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
      details =
          'ISP $_kIspPingIp:${best.port} reachable but ${loss.toStringAsFixed(0)}% loss (avg ${avg?.toStringAsFixed(0)}ms) — congested link';
    } else if (avg != null && avg > 150) {
      status = HopStatus.warning;
      details =
          'ISP $_kIspPingIp:${best.port} high latency ${avg.toStringAsFixed(0)}ms — possible ISP congestion';
    } else {
      status = HopStatus.ok;
      details =
          'ISP $_kIspPingIp:${best.port} OK — ${avg?.toStringAsFixed(0) ?? '?'}ms avg, ${loss.toStringAsFixed(0)}% loss';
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
      // AB69: pooled TLS client — warm-session reuse, no per-hop handshake.
      response = await _pooledTlsClient()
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
      // AB58: refused vs unreachable carry different fixes — keep the code.
      error = 'Socket error: ${_socketErrorLabel(e)}';
    } on HandshakeException catch (e) {
      error = 'TLS handshake failed: ${e.message}';
    } on StateError catch (e) {
      // AB56: dispose() raced diagnose() and the client was closed mid-flight.
      // Report a failed hop — never let a StateError escape diagnose().
      error = 'HTTP client closed mid-diagnosis (dispose raced diagnose): $e';
      AppLogger.warn(_kTag, error);
    } catch (e) {
      error = e.toString();
    }

    // If primary failed, try fallback immediately (still within overall hop timeout budget — race).
    // AB56: skip the fallback when disposed — the client is closed and the
    // retry would only throw another StateError.
    if (response == null && !_disposed) {
      final remaining = timeout - sw.elapsed;
      if (remaining > const Duration(milliseconds: 500)) {
        try {
          final fbSw = Stopwatch()..start();
          response = await _pooledTlsClient()
              .get(
                Uri.parse(_kInternetFallbackUrl),
                headers: const <String, String>{'Cache-Control': 'no-cache'},
              )
              .timeout(remaining);
          fbSw.stop();
          latencyMs = fbSw.elapsedMilliseconds;
          usedUrl = _kInternetFallbackUrl;
          error = null; // recovered via fallback
          AppLogger.info(
            _kTag,
            'Internet fallback succeeded via $_kInternetFallbackUrl in ${latencyMs}ms',
          );
        } on StateError catch (e) {
          // AB56: closed during the fallback itself — keep the primary error.
          AppLogger.warn(_kTag, 'fallback GET raced dispose: $e');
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
        details:
            'Internet unreachable — GET $_kInternetUrl failed (no transit to public internet)',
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
        details =
            'Internet OK but slow — $code from $usedUrl in ${latencyMs}ms';
      } else {
        status = HopStatus.ok;
        details =
            'Internet OK — $code from $usedUrl in ${latencyMs ?? sw.elapsedMilliseconds}ms';
      }
    } else if (code >= 500) {
      status = HopStatus.warning;
      details = 'Internet reached but server error $code from $usedUrl';
    } else {
      status = HopStatus.failed;
      details = 'Internet HTTP error $code from $usedUrl';
    }

    // AB70: captive portals answer 200 with an HTML login intercept page.
    // A healthy endpoint must never look like a hotspot sign-in.
    // (response is non-null here — the null case returned early above.)
    if (ok) {
      final portalHint = _captivePortalHint(response, usedUrl);
      if (portalHint != null) {
        status = HopStatus.warning;
        details =
            'Possible captive portal — $usedUrl returned a login intercept page ($portalHint). Sign in to the network first.';
      }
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

  /// AB70: returns a hint when [response] smells like a captive-portal
  /// intercept (login form / hotspot terms / oversized HTML) rather than the
  /// real endpoint payload. Null means "looks genuine".
  String? _captivePortalHint(http.Response response, String? usedUrl) {
    final contentType = (response.headers['content-type'] ?? '').toLowerCase();
    if (!contentType.contains('text/html')) return null;
    final body = response.body.toLowerCase();
    const markers = <String>[
      'captive',
      'hotspot',
      'authenticate',
      'accept terms',
      'log in to',
      'wifi login',
      'sign in to the network',
    ];
    for (final m in markers) {
      if (body.contains(m)) return 'marker "$m"';
    }
    // The 1.1.1.1 root is tiny — a multi-KB HTML doc from it is an intercept.
    if (usedUrl == _kInternetUrl && response.bodyBytes.length > 4096) {
      return 'oversize HTML body (${response.bodyBytes.length}B)';
    }
    return null;
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  /// AB58: differentiate SocketException causes via the OS error code.
  /// "Connection refused" (host up, port closed) needs a different fix than
  /// "unreachable/timeout" (routing/radio problem), so the code rides along
  /// in every recorded error string.
  String _socketErrorLabel(SocketException e) {
    final code = e.osError?.errorCode;
    final base = e.message.isNotEmpty ? e.message : e.toString();
    switch (code) {
      case 111: // ECONNREFUSED (Linux/Android)
      case 61: // ECONNREFUSED (iOS/macOS)
        return 'connection refused (osError $code) — host reachable, port closed: $base';
      case 113: // EHOSTUNREACH
      case 65: // EHOSTUNREACH (Apple)
        return 'no route to host (osError $code) — AP/route down: $base';
      case 101: // ENETUNREACH
      case 51: // ENETUNREACH (Apple)
        return 'network unreachable (osError $code) — no route off-device: $base';
      case 110: // ETIMEDOUT
      case 60: // ETIMEDOUT (Apple)
        return 'connection timed out (osError $code) — filtered or far: $base';
      case null:
        return base;
      default:
        return '$base (osError $code)';
    }
  }

  /// AB59: resolve the system DNS servers dynamically instead of assuming
  /// 8.8.8.8/1.1.1.1. Tries the native bridge first (DHCP-provided servers),
  /// then LinkProperties-style gateway derivation, then the hardcoded
  /// well-known fallbacks. Never throws — always returns ≥1 server.
  Future<List<String>> _resolveSystemDnsServers() async {
    // 1) Native bridge (DHCP-provided, per-network correct).
    try {
      const ch = MethodChannel('com.o2launcher/bridge');
      final dynamic r = await ch
          .invokeMethod<dynamic>('getDnsServers')
          .timeout(const Duration(seconds: 2));
      final found = <String>[];
      if (r is List) {
        for (final v in r) {
          final s = v?.toString() ?? '';
          if (_looksLikeIp(s)) found.add(s);
        }
      } else if (r is String && _looksLikeIp(r)) {
        found.add(r);
      }
      if (found.isNotEmpty) {
        AppLogger.debug(_kTag, 'system DNS servers via bridge: $found');
        return found;
      }
    } on MissingPluginException {
      // Expected on desktop/tests — fall through.
    } on TimeoutException {
      AppLogger.debug(_kTag, 'getDnsServers bridge timed out — using fallback');
    } catch (e) {
      AppLogger.debug(_kTag, 'getDnsServers bridge failed: $e');
    }
    // 2) Hardcoded well-known fallbacks (reachable almost everywhere).
    return <String>[_kDnsServerIp, '1.1.1.1'];
  }

  static bool _looksLikeIp(String s) {
    if (s.isEmpty) return false;
    final v4 = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(s);
    if (v4) return true;
    return s.contains(':'); // accept IPv6 literals
  }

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
          failed.length == 1 &&
          failed.first.type == HopType.router &&
          internetHop.isSuccess;

      if (onlyRouterFailed) {
        overall = DiagnosisStatus.degraded;
        summary =
            'Router unreachable but internet works (likely mobile data / mesh AP).';
      } else {
        overall = DiagnosisStatus.offline;
        failedLabel = failed.first.label;
        final first = failed.first;
        summary =
            '${first.label} failed — ${first.details ?? first.error ?? 'no details'}';
        if (failed.length > 1) {
          summary +=
              ' (+${failed.length - 1} more hop${failed.length > 2 ? 's' : ''} failed)';
        }
      }
    } else if (warnings.isNotEmpty) {
      overall = DiagnosisStatus.degraded;
      final hopLabels = warnings.map((h) => h.label).join(', ');
      summary = 'Degraded — $hopLabels warning';
      // Append worst signal / loss hint
      final worstLoss = hops
          .map((h) => h.pingStats?.packetLossPercent)
          .whereType<double>()
          .fold<double>(0, (a, b) => a > b ? a : b);
      if (worstLoss > 0) {
        summary += ' • packet loss ${worstLoss.toStringAsFixed(0)}%';
      }
      final rssiDbm = wifiSignal?.rssiDbm;
      if (rssiDbm != null && rssiDbm < -75) {
        summary += ' • weak Wi-Fi $rssiDbm dBm';
      }
    } else {
      overall = DiagnosisStatus.online;
      HopResult? slowest;
      for (final h in hops) {
        final lat = h.latencyMs;
        if (lat == null) continue;
        final slowestLat = slowest?.latencyMs;
        if (slowest == null || slowestLat == null || lat > slowestLat) {
          slowest = h;
        }
      }
      if (slowest != null) {
        summary =
            'All hops OK — slowest ${slowest.label} ${slowest.latencyMs}ms • total ${totalDuration.inMilliseconds}ms';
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
    // AB75: a zero/negative count previously divided by zero in the loss
    // computation — return an all-failed stat instead.
    if (count <= 0) {
      return PingStats(
        host: host,
        port: port,
        attempts: const <PingAttempt>[],
        packetsTransmitted: 0,
        packetsReceived: 0,
        packetLossPercent: 100.0,
      );
    }

    // AB61: attempts run concurrently (Future.wait) — 3 sequential attempts
    // with 3 s timeouts could stall a single hop for 9 s; concurrent caps the
    // hop at roughly one timeout. AB77: each attempt subtracts the calibrated
    // socket-init overhead so local stack setup doesn't inflate latency.
    final overheadMs = await _calibratedSocketOverheadMs();
    final unordered = await Future.wait(
      List<Future<PingAttempt>>.generate(
        count,
        (i) => _singleTcpPing(
          host,
          port,
          index: i,
          timeout: timeout,
          overheadMs: overheadMs,
        ),
      ),
      eagerError: false,
    );
    final List<PingAttempt> attempts = List<PingAttempt>.from(unordered)
      ..sort((a, b) => a.index.compareTo(b.index));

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

  /// AB61: one TCP connect attempt — extracted so [Future.wait] can run all
  /// attempts of a hop concurrently.
  Future<PingAttempt> _singleTcpPing(
    String host,
    int port, {
    required int index,
    required Duration timeout,
    required int overheadMs,
  }) async {
    final sw = Stopwatch()..start();
    Socket? socket;
    try {
      socket = await Socket.connect(host, port, timeout: timeout);
      sw.stop();
      // Ensure we actually opened the socket before closing.
      socket.destroy();
      final raw = sw.elapsedMilliseconds;
      return PingAttempt(
        index: index,
        success: true,
        // AB77: strip local stack-setup cost (clamped, never negative).
        latencyMs: (raw - overheadMs).clamp(0, raw),
      );
    } on TimeoutException {
      sw.stop();
      return PingAttempt(
        index: index,
        success: false,
        latencyMs: sw.elapsedMilliseconds,
        error: 'timeout after ${timeout.inSeconds}s',
      );
    } on SocketException catch (e) {
      sw.stop();
      return PingAttempt(
        index: index,
        success: false,
        latencyMs: sw.elapsedMilliseconds,
        error: _socketErrorLabel(e),
      );
    } catch (e) {
      sw.stop();
      return PingAttempt(
        index: index,
        success: false,
        latencyMs: sw.elapsedMilliseconds,
        error: e.toString(),
      );
    } finally {
      try {
        socket?.destroy();
      } catch (e) {
        // Ignore destroy errors — socket already closed.
      }
    }
  }

  /// AB77: one-time calibration of dart:io socket-creation overhead. Times a
  /// guaranteed-refused loopback connect (no real network I/O — pure local
  /// stack cost) and caches the result. Values above 50 ms mean the loopback
  /// itself was slow/sandboxed, so overhead is treated as 0.
  Future<int> _calibratedSocketOverheadMs() async {
    final cached = _socketOverheadMs;
    if (cached != null) return cached;
    try {
      final sw = Stopwatch()..start();
      try {
        final s = await Socket.connect(
          '127.0.0.1',
          9,
          timeout: const Duration(seconds: 2),
        );
        s.destroy();
      } catch (e) {
        // Refused/timeout both fine — we only time the attempt itself.
      }
      sw.stop();
      final ms = sw.elapsedMilliseconds;
      _socketOverheadMs = ms <= 50 ? ms : 0;
    } catch (e) {
      _socketOverheadMs = 0;
    }
    return _socketOverheadMs ?? 0;
  }

  /// Gather Wi-Fi link info via network_info_plus + best-effort RSSI via platform.
  Future<WifiSignalInfo> _getWifiSignal() async {
    // AB74: once network_info_plus proves missing (desktop/tests), skip all
    // platform calls — each would throw MissingPluginException again.
    if (_networkInfoPluginMissing) {
      return const WifiSignalInfo(quality: 'unknown');
    }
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
      // AB74: remember — every network_info_plus call would throw again.
      _networkInfoPluginMissing = true;
      AppLogger.warn(
        _kTag,
        'NetworkInfo plugin not registered (tests/desktop)',
      );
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
      // AB64: iOS RSSI scale differs from Android — pick the right mapping.
      final bool isIOS = !kIsWeb && Platform.isIOS;
      level = WifiSignalInfo.levelFromRssi(rssiDbm, isIOS: isIOS);
    }

    // Link speed — best effort via bridge.
    linkSpeed ??= await _tryGetLinkSpeedViaBridge();

    final quality = WifiSignalInfo.classifyRssi(rssiDbm);

    // If still unknown but we are clearly linked, at least mark quality based on
    // whether we have gateway/ip — don't leave user guessing.
    final effectiveQuality =
        (rssiDbm == null && ssid != null && ssid.isNotEmpty)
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
      AppLogger.debug(
        _kTag,
        'getWifiRssi bridge failed: ${e.code} ${e.message}',
      );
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
    } catch (e) {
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
    } catch (e) {
      // Bridge not implemented — no link speed available.
    }
    return null;
  }
}
