import 'dart:convert';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/models/companion_identity.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:equatable/equatable.dart';

class CustomPersona extends Equatable implements CompanionIdentity {
  @override
  final String id;
  @override
  final String name;
  final String gender;
  final String relationship;
  final List<String> traits;
  final String backstory;
  final String? avatarPath;
  final String? avatarUrl;

  /// Speech quirks appended to sentences, e.g. 'desu', 'baka'.
  /// Stored as a single string (comma-separated quirks are kept verbatim
  /// in the prompt) for backward-compatible JSON.
  final String speechQuirks;

  /// Catchphrases the persona occasionally uses.
  final List<String> catchphrases;

  /// Voice pitch multiplier, 0.5–2.0 (1.0 = natural).
  final double voicePitch;

  /// Speech rate multiplier, 0.5–2.0 (1.0 = natural).
  final double speechRate;

  const CustomPersona({
    required this.id,
    required this.name,
    required this.gender,
    required this.relationship,
    required this.traits,
    this.backstory = '',
    this.avatarPath,
    this.avatarUrl,
    this.speechQuirks = '',
    this.catchphrases = const <String>[],
    this.voicePitch = 1.0,
    this.speechRate = 1.0,
  });

  static double _clampVoice(double v) => v.clamp(0.5, 2.0).toDouble();

  /// The ONE shared prompt rule for custom personas.
  ///
  /// Byte-identical to the rule that used to be inlined in
  /// `SystemPromptBuilder.buildPrompt` (custom-persona branch); every builder
  /// (system_prompt_builder.dart, persona_provider.dart) now reads this getter
  /// so the wording can never drift between the two builders.
  ///
  /// When [speechQuirks]/[catchphrases] are set, extra clauses are appended
  /// after the base rule so the default (backward-compatible) prompt stays
  /// byte-identical.
  @override
  String get prompt {
    final base =
        'You are $name, my $relationship. Your gender is $gender. Your core personality traits are: ${traits.join(", ")}. $backstory Always stay in character. Never break the fourth wall. 10-20 words.';
    final quirks = speechQuirks.trim();
    final phrases = catchphrases
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (quirks.isEmpty && phrases.isEmpty) return base;
    final extra = StringBuffer();
    if (quirks.isNotEmpty) {
      extra.write(' Speech quirks: $quirks.');
    }
    if (phrases.isNotEmpty) {
      extra.write(' Catchphrases: ${phrases.join(", ")}.');
    }
    return '$base$extra';
  }

  /// Custom personas have no dedicated UI greeting line.
  @override
  String get greeting => '';

  /// Loads the saved custom-persona list from prefs.
  ///
  /// Previously this parsing lived inline inside `SystemPromptBuilder`;
  /// extracting it lets PersonaProvider resolve custom persona ids with the
  /// exact same guardrails (trim / defaults / FormatException logging).
  static List<CustomPersona> loadFromPrefs() {
    try {
      final saved = PrefsCache.instance.getString(PrefsKeys.customPersonasList);
      if (saved == null) return const <CustomPersona>[];
      final decoded = json.decode(saved) as List;
      return decoded
          .map((e) => CustomPersona.fromMap(e as Map<String, dynamic>))
          .toList();
    } on FormatException catch (e, st) {
      AppLogger.error(
        'SystemPrompt.build: Failed to parse custom personas',
        '',
        e,
        st,
      );
      return const <CustomPersona>[];
    } catch (e, st) {
      AppLogger.error(
        'SystemPrompt.build: Failed to load custom personas',
        '',
        e,
        st,
      );
      return const <CustomPersona>[];
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'gender': gender,
      'relationship': relationship,
      'traits': traits,
      'backstory': backstory,
      'avatarPath': avatarPath,
      'avatarUrl': avatarUrl,
      'speechQuirks': speechQuirks,
      'catchphrases': catchphrases,
      'voicePitch': voicePitch,
      'speechRate': speechRate,
    };
  }

  CustomPersona copyWith({
    String? id,
    String? name,
    String? gender,
    String? relationship,
    List<String>? traits,
    String? backstory,
    String? avatarPath,
    String? avatarUrl,
    bool clearAvatarUrl = false,
    String? speechQuirks,
    List<String>? catchphrases,
    double? voicePitch,
    double? speechRate,
  }) => CustomPersona(
    id: id ?? this.id,
    name: name ?? this.name,
    gender: gender ?? this.gender,
    relationship: relationship ?? this.relationship,
    traits: traits != null ? List<String>.unmodifiable(traits) : this.traits,
    backstory: backstory ?? this.backstory,
    avatarPath: avatarPath ?? this.avatarPath,
    avatarUrl: clearAvatarUrl ? null : avatarUrl ?? this.avatarUrl,
    speechQuirks: speechQuirks ?? this.speechQuirks,
    catchphrases: catchphrases != null
        ? List<String>.unmodifiable(catchphrases)
        : this.catchphrases,
    voicePitch: _clampVoice(voicePitch ?? this.voicePitch),
    speechRate: _clampVoice(speechRate ?? this.speechRate),
  );

  static double _parseDouble(dynamic v, double fallback) {
    if (v == null) return fallback;
    if (v is num) return _clampVoice(v.toDouble());
    final parsed = double.tryParse(v.toString());
    return parsed == null ? fallback : _clampVoice(parsed);
  }

  factory CustomPersona.fromMap(Map<String, dynamic> map) {
    return CustomPersona(
      id: (map['id'] ?? '').toString().trim(),
      name: (map['name'] ?? 'Custom Waifu').toString().trim(),
      gender: (map['gender'] ?? 'Female').toString().trim(),
      relationship: (map['relationship'] ?? 'Companion').toString().trim(),
      traits: List<String>.unmodifiable(
        (map['traits'] as List?)?.map((e) => e.toString()) ?? const [],
      ),
      backstory: (map['backstory'] ?? '').toString().trim(),
      avatarPath: map['avatarPath'] as String?,
      // Older saved personas do not contain avatarUrl.
      avatarUrl: map['avatarUrl']?.toString(),
      // Backward compat: old saved maps lack these keys → defaults.
      speechQuirks: (map['speechQuirks'] ?? '').toString().trim(),
      catchphrases: List<String>.unmodifiable(
        (map['catchphrases'] as List?)
                ?.map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty) ??
            const <String>[],
      ),
      voicePitch: _parseDouble(map['voicePitch'], 1.0),
      speechRate: _parseDouble(map['speechRate'], 1.0),
    );
  }

  String toJson() => json.encode(toMap());

  factory CustomPersona.fromJson(String source) =>
      CustomPersona.fromMap(json.decode(source));

  @override
  List<Object?> get props => [
    id,
    name,
    gender,
    relationship,
    traits,
    backstory,
    avatarPath,
    avatarUrl,
    speechQuirks,
    catchphrases,
    voicePitch,
    speechRate,
  ];
}
