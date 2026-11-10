/// FEAT-PERF-005 — top-level helpers for `compute()` isolate offloading.
///
/// `compute()` requires a top-level (or static) function whose argument and
/// result are sendable between isolates (Strings, numbers, Maps, Lists).
/// These helpers wrap the CPU-bound work that used to run on the UI thread
/// (JSON encode/decode of large cache payloads, SHA-256 hashing) so callers
/// can do:
///
/// ```dart
/// final map = await compute(decodeJsonObject, rawJson);
/// ```
///
/// Guidance: isolate spawn has a fixed cost (~ms), so only offload when the
/// payload is large. [kIsolateThresholdBytes] (32 KB) is the recommended
/// cutoff — below it, call `dart:convert` directly on the main thread.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Payload size above which JSON work should be moved to an isolate.
const int kIsolateThresholdBytes = 32 * 1024;

/// Whether [payload] is large enough to justify `compute()` overhead.
bool shouldOffloadToIsolate(String payload) =>
    payload.length > kIsolateThresholdBytes;

/// Decodes [raw] as a JSON object. Top-level for `compute()`.
Map<String, dynamic> decodeJsonObject(String raw) =>
    jsonDecode(raw) as Map<String, dynamic>;

/// Decodes [raw] as a JSON array. Top-level for `compute()`.
List<dynamic> decodeJsonList(String raw) => jsonDecode(raw) as List<dynamic>;

/// Decodes [raw] as any JSON value. Top-level for `compute()`.
dynamic decodeJsonValue(String raw) => jsonDecode(raw);

/// Encodes [value] to a JSON string. Top-level for `compute()`.
String encodeJsonValue(dynamic value) => jsonEncode(value);

/// Returns the hex SHA-256 of [input] (UTF-8). Top-level for `compute()`.
String sha256HexOf(String input) => sha256.convert(utf8.encode(input)).toString();
