// lib/utils/json_utils.dart
// AC6 — Safe JSON parsing that returns null instead of throwing FormatException.
//
// Usage:
//   final map = jsonSafeDecode<Map<String, dynamic>>(raw);
//   final list = jsonSafeDecodeList(raw);

import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'JsonUtils';

/// Safely decodes a JSON string, returning [null] on any parse error.
///
/// [T] is the expected top-level type (e.g. `Map<String, dynamic>`,
/// `List<dynamic>`). If the decoded value cannot be cast to [T] the
/// method returns [null] rather than throwing.
T? jsonSafeDecode<T>(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is T) return decoded;
    AppLogger.warn(
      _tag,
      'jsonSafeDecode type mismatch: expected $T, got ${decoded.runtimeType}',
    );
    return null;
  } on FormatException catch (e, st) {
    AppLogger.warn(_tag, 'jsonSafeDecode FormatException', e, st);
    return null;
  } catch (e, st) {
    AppLogger.warn(_tag, 'jsonSafeDecode unexpected error', e, st);
    return null;
  }
}

/// Safely decodes a JSON string expected to be a [Map<String, dynamic>].
///
/// Returns [null] on parse errors or type mismatch.
Map<String, dynamic>? jsonSafeDecodeMap(String? raw) =>
    jsonSafeDecode<Map<String, dynamic>>(raw);

/// Safely decodes a JSON string expected to be a [List<dynamic>].
///
/// Returns an empty list on parse errors instead of null so callers can
/// always iterate without an extra null-check.
List<dynamic> jsonSafeDecodeList(String? raw) =>
    jsonSafeDecode<List<dynamic>>(raw) ?? const [];

/// Safely encodes an object to JSON, returning [null] on encode failure.
String? jsonSafeEncode(Object? value) {
  if (value == null) return null;
  try {
    return jsonEncode(value);
  } catch (e, st) {
    AppLogger.warn(_tag, 'jsonSafeEncode error', e, st);
    return null;
  }
}

/// Safely decodes and re-encodes JSON, normalising formatting.
///
/// Returns [null] if the input is not valid JSON.
String? jsonNormalize(String? raw) {
  final obj = jsonSafeDecode<Object>(raw);
  if (obj == null) return null;
  return jsonSafeEncode(obj);
}
