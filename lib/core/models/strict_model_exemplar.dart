/// AL25 — Strict typed-model exemplar for the codegen migration.
///
/// `json_serializable` + `json_annotation` are already dev/real dependencies,
/// but no model uses them yet. [StrictKeyValue] is the migration exemplar:
/// fully typed, null-safe, manual `fromJson`/`toJson` today, annotated with
/// `@JsonSerializable()` so `build_runner` codegen can take over the
/// boilerplate without changing call sites.
///
/// Migration rule for new models: annotate with `@JsonSerializable()`,
/// write the factories by hand, and let `dart run build_runner build`
/// replace them incrementally. `freezed` stays out until a model needs
/// union types — plain codegen covers records, DTOs, and prefs payloads.
library;

import 'package:json_annotation/json_annotation.dart';

/// Strict key/value record used by offline-cache payloads (AL25 exemplar).
@JsonSerializable()
class StrictKeyValue {
  /// Cache key (never empty).
  final String key;

  /// JSON-encoded value.
  final String value;

  /// Epoch millis of the last write (UTC).
  final int updatedAtMs;

  const StrictKeyValue({
    required this.key,
    required this.value,
    required this.updatedAtMs,
  });

  /// Parses a JSON map with strict casts — never `dynamic` passthrough.
  factory StrictKeyValue.fromJson(Map<String, dynamic> json) {
    return StrictKeyValue(
      key: json['key'] as String,
      value: json['value'] as String,
      updatedAtMs: (json['updatedAtMs'] as num).toInt(),
    );
  }

  /// Serializes to a JSON-compatible map with fixed key order.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'key': key,
        'value': value,
        'updatedAtMs': updatedAtMs,
      };
}
