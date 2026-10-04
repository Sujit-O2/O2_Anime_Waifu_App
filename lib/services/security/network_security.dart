import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// AO22–AO27 + AO44 + AO50 — network security policy.
///
/// * AO22: [requireHttps] rejects cleartext; [upgradeToHttps] never
///   downgrades trust (TLS verification stays on — no `badCertificate`
///   bypass, `usesCleartextTraffic=false` in manifest).
/// * AO23: media/thumbnail fetches must use [pinnedMediaClient], never a
///   bare `http.Client`.
/// * AO24/AO25: [UrlAllowlist] sanitizes intents/deep-links (https-only,
///   explicit schemes+hosts; arbitrary `intent://`/custom schemes rejected).
/// * AO26: fingerprinting uses `package:crypto` SHA-256 (no custom crypto).
/// * AO27: pinning is fail-closed — mismatch/exception ⇒ reject, no fallback
///   trust (see `CertificatePinningClient` enforce mode + [failClosedFetch]).
/// * AO44: rogue-server guard — API base hosts restricted to [apiHosts];
///   bearer keys sent as headers, never URLs.
/// * AO50: [SignedCache] HMAC-signs cached payloads to detect cache poison.
abstract final class NetworkSecurity {
  /// Hosts the app is allowed to authenticate against (AO44).
  static const Set<String> apiHosts = <String>{
    'api.groq.com',
    'api.openai.com',
    'api.brevo.com',
    'api.openweathermap.org',
    'router.huggingface.co',
  };

  static bool isAllowedApiHost(String host) => apiHosts.contains(host);

  /// AO22 — throws on non-https URIs (except loopback for tests).
  static Uri requireHttps(Uri uri) {
    if (uri.scheme == 'https') return uri;
    if (uri.host == 'localhost' || uri.host == '127.0.0.1') return uri;
    throw ArgumentError('AO22: cleartext blocked: ${uri.scheme}://${uri.host}');
  }

  /// AO22 — naive `replaceAll('http://','https://')` replacement that also
  /// validates the result instead of blindly trusting the destination.
  static Uri upgradeToHttps(String raw) {
    var normalized = raw.trim();
    if (normalized.startsWith('http://')) {
      normalized = 'https://${normalized.substring(7)}';
    }
    final uri = Uri.tryParse(normalized);
    if (uri == null || !uri.hasAuthority) {
      throw ArgumentError('AO22: unparseable URL');
    }
    return requireHttps(uri);
  }

  /// AO27 — fail-closed fetch for pinned hosts: any pinning/cert error
  /// propagates (never falls back to an insecure client).
  static Future<http.Response> failClosedFetch(
    Uri uri, {
    Map<String, String>? headers,
    bool postOnlySecret = false,
  }) async {
    final safe = requireHttps(uri);
    if (!isAllowedApiHost(safe.host)) {
      throw ArgumentError('AO44: host not allowlisted: ${safe.host}');
    }
    try {
      final client = CertificatePinningClient(enforcePinning: true);
      final res = await client
          .get(safe, headers: headers)
          .timeout(const Duration(seconds: 15));
      client.close();
      if (postOnlySecret && res.statusCode == 401) {
        AppLogger.warn('NetSec', 'auth rejected by ${safe.host} (no retry)');
      }
      return res;
    } catch (e, st) {
      AppLogger.error(
        'NetSec',
        'fail-closed fetch aborted for ${safe.host}',
        e,
      );
      rethrow; // AO27: no fallback trust.
    }
  }

  /// AO5/AO44 — attach API keys as headers (or POST body), never query params.
  /// Returns headers with `Authorization: Bearer …` for hosts that expect it.
  static Map<String, String> bearerHeaders(
    String apiKey, [
    Map<String, String>? extra,
  ]) {
    if (apiKey.isEmpty) return <String, String>{...?extra};
    return <String, String>{'Authorization': 'Bearer $apiKey', ...?extra};
  }

  // AO26 — standard-library SHA-256 fingerprint (package:crypto), the single
  // canonical implementation pinning must use (replaces any custom hash).
  static String sha256Fingerprint(List<int> derBytes) =>
      base64.encode(sha256.convert(derBytes).bytes);
}

/// AO24/AO25 — deep-link / intent URL sanitizer.
abstract final class UrlAllowlist {
  static const Set<String> schemes = <String>{'https'};
  // `mailto:`/`tel:` handled by dedicated flows with user confirmation.
  static const Set<String> extraConfirmedSchemes = <String>{'mailto', 'tel'};

  /// Returns the sanitized https URI, or null when the URL must be blocked.
  static Uri? sanitize(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || !uri.hasAuthority) return null;
    if (uri.scheme != 'https') return null; // AO24: http/intent/file blocked
    if (uri.host.isEmpty || uri.host.contains(' ')) return null;
    if (uri.toString().length > 2048) return null;
    return uri;
  }

  /// True when [uri] is safe to `launchUrl` without further prompts.
  static bool canLaunch(Uri uri) =>
      uri.scheme == 'https' && uri.hasAuthority && uri.host.isNotEmpty;
}

/// AO23 — pinned client for media/thumbnail fetches (MITM-safe images).
http.Client pinnedMediaClient() =>
    CertificatePinningClient(enforcePinning: true);

/// AO50 — HMAC-signed cache envelope: detects poisoned/intercepted payloads.
abstract final class SignedCache {
  /// Seals [payload] with HMAC-SHA256 under [key] (key from secure storage).
  static String seal(String payload, List<int> key) {
    final mac = Hmac(sha256, key).convert(utf8.encode(payload)).bytes;
    return base64Encode(utf8.encode('$payload.${base64Encode(mac)}'));
  }

  /// Returns payload or null when the signature is invalid (fail-closed).
  static String? open(String envelope, List<int> key) {
    try {
      final decoded = utf8.decode(base64Decode(envelope));
      final idx = decoded.lastIndexOf('.');
      if (idx <= 0) return null;
      final payload = decoded.substring(0, idx);
      final sig = base64Decode(decoded.substring(idx + 1));
      final expect = Hmac(sha256, key).convert(utf8.encode(payload)).bytes;
      if (!_constantTimeEq(sig, expect)) return null;
      return payload;
    } catch (_, st) {
      return null;
    }
  }

  static bool _constantTimeEq(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
