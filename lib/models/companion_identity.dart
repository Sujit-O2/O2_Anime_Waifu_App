/// ─────────────────────────────────────────────────────────────────────────────
/// CompanionIdentity — unified, read-only view of any chat companion.
///
/// Implementors, today:
///  • [WaifuProfile]        (lib/models/waifu_profile.dart)
///  • [CustomPersona]       (lib/models/custom_persona.dart)
///  • [CompanionPreset]     (lib/models/companion_presets.dart)
///  • SystemPromptBuilder's internal legacy persona adapters
///
/// The interface exists so prompt/reskin plumbing never has to care WHICH kind
/// of companion is active: `SystemPromptBuilder.buildPrompt` routes every
/// persona branch through [prompt], and `WaifuProfileApplier.applyAny` can
/// persist any implementor through the existing persona dual-write.
/// ─────────────────────────────────────────────────────────────────────────────
abstract interface class CompanionIdentity {
  /// Stable key persisted into `PrefsKeys.selectedPersona` /
  /// `PersonaProvider._personaPrefKey`. For waifus this is the canonical id
  /// ('rem' …) or the legacy personaKey ('Rem' …) depending on the applier
  /// path; for CustomPersona it is its unique id.
  String get id;

  /// Human-readable display name.
  String get name;

  /// Full persona system prompt for this companion. This is the ONE place
  /// prompt text is authored per companion — builders only read it.
  String get prompt;

  /// One-line greeting shown in the UI. Empty string when the companion has
  /// no dedicated greeting line.
  String get greeting;
}
