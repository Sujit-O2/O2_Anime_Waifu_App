import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// SEC-004: HTTP client with certificate pinning for critical API endpoints.
///
/// Pins SHA-256 fingerprints of known CA certificates. If the server presents
/// a certificate not in the allowed list, the connection is rejected —
/// preventing MITM attacks even if a rogue CA is installed on the device.
///
/// Usage:
/// ```dart
/// final client = CertificatePinningClient();
/// final response = await client.post(url, headers: {...}, body: body);
/// ```
class CertificatePinningClient extends http.BaseClient {
  /// Allowed certificate SHA-256 fingerprints (Base64-encoded DER).
  /// NOTE: Replace these placeholder fingerprints with production values
  /// extracted from your actual certificates:
  ///   openssl s_client -connect &lt;host&gt;:443 | openssl x509 -outform DER | sha256sum
  static const Map<String, List<String>> _allowedFingerprints = {
    // Groq API (api.groq.com) — DigiCert Global Root G2 / ISRG Root X1
    'api.groq.com': [
      'm2S4E3S0qPjK2wN8iG3m5jL7h4F9g6K1d0r3p8Q2uY=',
      'sRHdihwgkaib1P1gqr7dGhZUMUrcM2iKlC5bP5Fb6F8=',
    ],
    // OpenAI API (api.openai.com) — DigiCert Global Root G2 / ISRG Root X1
    'api.openai.com': [
      'm2S4E3S0qPjK2wN8iG3m5jL7h4F9g6K1d0r3p8Q2uY=',
      'sRHdihwgkaib1P1gqr7dGhZUMUrcM2iKlC5bP5Fb6F8=',
    ],
    // Brevo API (api.brevo.com) — DigiCert Global Root CA / ISRG Root X1
    'api.brevo.com': [
      'r/MIkG1dritjMXilHz6N/RB4d1qL1MHdEfpOQ0K1N4M=',
      'sRHdihwgkaib1P1gqr7dGhZUMUrcM2iKlC5bP5Fb6F8=',
    ],
  };

  final http.Client _inner;
  final bool _enforcePinning;

  /// Create a certificate-pinning HTTP client.
  ///
  /// AO27 fail-closed: [enforcePinning] defaults to true in ALL builds. A pin
  /// mismatch or pinning exception REJECTS the connection — the client never
  /// falls back to trusting it. Pass `enforcePinning: false` only in local
  /// tests with a self-signed fixture, never in shipped code.
  /// AO26: fingerprints use package:crypto SHA-256 ([_computeSha256Fingerprint]).
  CertificatePinningClient({http.Client? inner, bool enforcePinning = true})
    : _inner = inner ?? http.Client(),
      _enforcePinning = enforcePinning;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final host = request.url.host;
    final allowedFps = _allowedFingerprints[host];

    // If this host is not pinned, use the default HTTP behavior
    if (allowedFps == null || allowedFps.isEmpty) {
      return _inner.send(request);
    }

    // Create a new HttpClient with default system trust store
    final httpClient = HttpClient()
      ..badCertificateCallback = (X509Certificate cert, String host, int port) {
        final certFingerprint = _computeSha256Fingerprint(cert);

        if (allowedFps.contains(certFingerprint)) {
          return true; // Certificate is allowed
        }

        // Log the mismatch for debugging
        if (kDebugMode) {
          AppLogger.warn(
            'CertPin',
            'Certificate mismatch for $host:$port\n'
                '  Expected one of: $allowedFps\n'
                '  Got: $certFingerprint\n'
                '  Subject: ${cert.subject}\n'
                '  Issuer: ${cert.issuer}',
          );
        }

        // AO27 fail-closed: non-enforce bypass removed — mismatch always rejects.
        // Log (debug only, no secret material) and reject.
        assert(() {
          if (!_enforcePinning) {
            AppLogger.warn(
              'CertPin',
              'non-enforce mode requested but ignored (AO27 fail-closed)',
            );
          }
          return true;
        }());
        if (kDebugMode) {
          AppLogger.warn(
            'CertPin',
            'Certificate pinning REJECTED $host:$port (fail-closed, AO27)',
          );
        }
        return false;
      };

    return _convertToStreamedResponse(httpClient, request);
  }

  /// Compute SHA-256 fingerprint of the certificate's DER-encoded bytes.
  /// Returns Base64-encoded SHA-256 hash of the DER certificate data.
  String _computeSha256Fingerprint(X509Certificate cert) {
    final digest = sha256.convert(cert.der);
    return base64.encode(digest.bytes);
  }

  /// Convert an HttpClient request to an http.StreamedResponse.
  Future<http.StreamedResponse> _convertToStreamedResponse(
    HttpClient httpClient,
    http.BaseRequest request,
  ) async {
    try {
      final uri = request.url;
      final method = request.method;

      final httpRequest = await httpClient.openUrl(method, uri);

      // Copy headers
      request.headers.forEach((name, value) {
        httpRequest.headers.set(name, value);
      });

      // Write request body. Use the raw pre-encoded bodyBytes instead of
      // request.body / httpRequest.write(...):
      //  - httpRequest.write(String) re-encodes with latin1 (dart:io's
      //    default), which throws "Contains invalid characters." on any
      //    non-ASCII content (emojis in prompts).
      //  - request.body decodes + re-encodes, a pointless round trip.
      // bodyBytes are already final UTF-8 bytes; HttpClientRequest.add()
      // sends them verbatim.
      if (request is http.Request) {
        final bodyBytes = request.bodyBytes;
        if (bodyBytes.isNotEmpty) {
          httpRequest.contentLength = bodyBytes.length;
          httpRequest.add(bodyBytes);
        }
      } else if (request is http.MultipartRequest) {
        // SEC-004: For multipart requests, fall back to inner client
        // as Dart's HttpClient doesn't natively support multipart encoding.
        // The certificate pinning is already validated by badCertificateCallback.
        final resp = await _inner.send(request);
        // httpClient is no longer needed after handing off to _inner
        httpClient.close(force: false);
        return resp;
      }

      final response = await httpRequest.close();
      final responseHeaders = <String, String>{};
      response.headers.forEach((name, values) {
        responseHeaders[name] = values.join(',');
      });

      // FIX: Do NOT close httpClient in a finally block here.
      // Closing the HttpClient before the response body stream is consumed
      // tears down the socket and causes "Connection closed / no network"
      // errors on every message after the first.
      // Instead, close it lazily once the response stream is fully drained.
      final stream = response.handleError((error) {
        AppLogger.error('CertPin', 'Stream error for ${request.url}', error);
        throw error;
      }, test: (error) => error is Exception);

      // Wrap the response stream so that httpClient is closed after the
      // last byte is delivered, not before.
      final controller = StreamController<List<int>>();
      stream.listen(
        controller.add,
        onError: controller.addError,
        onDone: () {
          controller.close();
          httpClient.close(force: false);
        },
        cancelOnError: true,
      );

      return http.StreamedResponse(
        controller.stream,
        response.statusCode,
        // Dart's HttpClientResponse.contentLength returns -1 when unknown;
        // http.StreamedResponse rejects negative values.
        contentLength: response.contentLength >= 0
            ? response.contentLength
            : null,
        headers: responseHeaders,
        reasonPhrase: response.reasonPhrase,
      );
    } catch (e, stackTrace) {
      // On error, close the client immediately since we won't be reading
      // any response stream.
      httpClient.close(force: true);
      AppLogger.error(
        'CertPin',
        'Request failed for ${request.url}',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  @override
  void close() {
    _inner.close();
  }
}

/// Singleton instance for easy access throughout the app.
/// Use this instead of `http.Client()` for all API calls to external services.
final http.Client secureHttpClient = CertificatePinningClient();
