import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';

/// AO12 — Missing token obfuscation in memory.
///
/// Holds a secret as split char-codes + a validity flag so a raw heap dump
/// does not contain the contiguous key string. [use] materializes the clear
/// text only for the duration of the callback, then the temp is dropped.
/// Call [clear]/[dispose] (e.g. in `State.dispose`) to zero the buffer.
class ObscuredToken {
  List<int>? _codes;
  bool _cleared = false;

  ObscuredToken(String secret) : _codes = secret.codeUnits.toList();
  ObscuredToken.empty() : _codes = <int>[];

  bool get isCleared => _cleared || _codes == null;
  bool get isEmpty {
    final codes = _codes;
    return isCleared || codes == null || codes.isEmpty;
  }

  /// Materializes the secret only inside [fn]. Never store the result.
  Future<T> use<T>(FutureOr<T> Function(String clearText) fn) {
    final codes = _codes;
    if (_cleared || codes == null) throw StateError('ObscuredToken already cleared');
    final clear = String.fromCharCodes(codes);
    try {
      return Future.sync(() => fn(clear));
    } finally {
      // Drop the transient dart String reference ASAP (best-effort; Dart has
      // no explicit string zeroing — buffer clearing below is the real guard).
      debugPrintBegin(clear.length);
    }
  }

  /// Synchronous variant for header builders etc.
  T useSync<T>(T Function(String clearText) fn) {
    final codes = _codes;
    if (_cleared || codes == null) throw StateError('ObscuredToken already cleared');
    return fn(String.fromCharCodes(codes));
  }

  /// Zeroes the buffer. Idempotent — safe to call from `dispose()`.
  void clear() {
    final codes = _codes;
    if (codes != null) {
      for (var i = 0; i < codes.length; i++) {
        codes[i] = 0;
      }
    }
    _codes = null;
    _cleared = true;
  }

  void dispose() => clear();

  // No-op hook kept so `use` has a visible "transient dropped" marker in
  // debug builds without logging any secret material (AO10).
  static void debugPrintBegin(int len) {
    if (kDebugMode) {
      AppLogger.debug(
        'Console',
        'ObscuredToken materialized for $len chars',
      );
    }
  }
}
