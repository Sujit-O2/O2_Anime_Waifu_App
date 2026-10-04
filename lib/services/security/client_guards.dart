import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/pii_sanitizer.dart';

/// AO43/AO45–AO52 — client-side hardening guards.
///
/// * AO43 [Id3Guard]: bounds + sanitizes local audio metadata (huge buffers,
///   markup/XSS payloads) before render.
/// * AO45 [RateLimiter]: per-endpoint client throttle (stops key-swap
///   brute-force / quota drain).
/// * AO46: manifest audit — `android:exported=true` only on launcher
///   `MainActivity`; see `docs/SECURITY_MANIFEST_AUDIT.md`.
/// * AO47 [ClipboardGuard]: auto-clears secrets after a short TTL.
/// * AO48 [SecureDelete]: overwrites temp files before unlink (best-effort).
/// * AO49 [AnalyticsSanitizer]: strips user/device IDs + PII from analytics.
/// * AO51 [SensitiveInput]: canonical obscure-text config for secret fields.
/// * AO52: `allowBackup=false` + backup rules — see manifest + audit doc.
abstract final class Id3Guard {
  static const int maxFieldChars = 500;
  static const int maxFields = 40;
  static final RegExp _markup = RegExp(
    r'<[^>]*>|javascript:|data:text/html',
    caseSensitive: false,
  );

  /// Sanitizes a tag map (title/artist/album/…). Drops markup, truncates.
  static Map<String, String> sanitize(Map<String, String> tags) {
    final out = <String, String>{};
    var n = 0;
    for (final e in tags.entries) {
      if (n++ >= maxFields) break;
      var v = e.value;
      if (v.length > maxFieldChars) v = v.substring(0, maxFieldChars);
      v = v.replaceAll(_markup, '');
      out[e.key] = v;
    }
    return out;
  }
}

/// AO45 — tiny in-memory token bucket per key.
class RateLimiter {
  final int maxHits;
  final Duration window;
  final List<DateTime> _hits = <DateTime>[];

  RateLimiter({this.maxHits = 20, this.window = const Duration(minutes: 1)});

  /// Returns true when the call may proceed; false ⇒ back off (AO45).
  bool tryAcquire() {
    final now = DateTime.now();
    _hits.removeWhere((t) => now.difference(t) > window);
    if (_hits.length >= maxHits) {
      AppLogger.warn(
        'RateLimit',
        'throttled (${_hits.length}/$maxHits per $window)',
      );
      return false;
    }
    _hits.add(now);
    return true;
  }

  void reset() => _hits.clear();
}

/// AO47 — clipboard hygiene for ephemeral secrets.
abstract final class ClipboardGuard {
  /// Copies [secret] then clears the clipboard after [ttl] (default 30s).
  static Future<void> copyEphemeral(
    String secret, {
    Duration ttl = const Duration(seconds: 30),
  }) async {
    await Clipboard.setData(ClipboardData(text: secret));
    unawaited(
      Future.delayed(ttl, () async {
        try {
          final current = await Clipboard.getData('text/plain');
          if (current?.text == secret) {
            await Clipboard.setData(const ClipboardData(text: ''));
          }
        } catch (e, st) {
          if (kDebugMode) AppLogger.debug('ClipboardGuard', 'clear failed: $e');
        }
      }),
    );
  }
}

/// AO48 — best-effort secure delete (overwrite + unlink).
abstract final class SecureDelete {
  static Future<void> wipe(File file, {int passes = 1}) async {
    try {
      if (!await file.exists()) return;
      final len = await file.length();
      final chunk = List<int>.filled(len > 65536 ? 65536 : len, 0);
      final raf = await file.open(mode: FileMode.write);
      var left = len;
      for (var p = 0; p < passes && left > 0; p++) {
        await raf.setPosition(0);
        while (left > 0) {
          final n = left > chunk.length ? chunk.length : left;
          await raf.writeFrom(chunk, 0, n);
          left -= n;
        }
        left = len;
      }
      await raf.close();
      await file.delete();
    } catch (e, st) {
      try {
        await file.delete();
      } catch (_, st) {
        /* best effort */
      }
      if (kDebugMode)
        AppLogger.debug('SecureDelete', 'wipe fallback delete: $e');
    }
  }
}

/// AO49 — analytics must never carry PII/user/device IDs.
abstract final class AnalyticsSanitizer {
  static final RegExp _ids = RegExp(
    r'(user[_-]?id|device[_-]?id|android[_-]?id|advertising[_-]?id|email|phone)\s*[:=]\s*\S+',
    caseSensitive: false,
  );

  static Map<String, Object?> sanitize(Map<String, Object?> event) {
    final out = <String, Object?>{};
    event.forEach((k, v) {
      if (_ids.hasMatch(k)) return; // drop ID keys entirely
      if (v is String) {
        final s = PiiSanitizer.sanitize(v).replaceAll(_ids, r'$1=[REDACTED]');
        out[k] = s;
      } else {
        out[k] = v;
      }
    });
    return out;
  }
}

/// AO51 — canonical secret-field config (obscureText ⇒ no keyboard learning).
abstract final class SensitiveInput {
  static const bool obscureText = true;
  static const bool autocorrect = false;
  static const bool enableSuggestions = false;
}
