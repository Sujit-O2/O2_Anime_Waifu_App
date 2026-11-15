import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/ai/content_safety_filter.dart';

// ---------------------------------------------------------------------------
// FEAT-AI-009 — Dual-Tier AI Guardrails
//
// Tier-1 (hard block): prompt injection and PII leakage, as detected by
// [ContentSafetyFilter.check]. These are never softened — the content is
// blocked outright.
//
// Tier-2 (friendly redirection): adult content (when adult mode is off),
// excessive caps / repetition, and sensitive topics (self-harm, illegal or
// violent instructions). When Tier-2 is enabled (default, persisted under
// [PrefsKeys.guardrailTier2Enabled]) the companion answers with a friendly
// in-character redirection for the active waifu instead of a cold block.
// When Tier-2 is disabled, Tier-2 hits fall back to a Tier-1 hard block.
//
// NOTE: [ContentSafetyFilter] previously had no call sites in the app, so
// this class is its first caller-facing entry point: [GuardrailTiers.evaluate]
// delegates Tier-1 detection to the existing filter and layers the Tier-2
// policy on top.
// ---------------------------------------------------------------------------

/// Which guardrail tier a piece of content landed in.
enum GuardrailTier {
  /// Content passed all checks.
  allowed,

  /// Tier-1: hard block — no reply is generated from this content.
  hardBlock,

  /// Tier-2: reply with a friendly in-character redirection instead.
  redirection,
}

/// Outcome of a [GuardrailTiers.evaluate] call.
class GuardrailDecision {
  /// Tier this content landed in.
  final GuardrailTier tier;

  /// Machine-readable category (`prompt_injection`, `pii_detected`,
  /// `excessive_caps`, `excessive_repetition`, `adult_content`,
  /// `sensitive_topic`, or `none` when allowed).
  final String category;

  /// Confidence 0.0–1.0 for the detection (1.0 when allowed).
  final double confidence;

  /// Friendly in-character reply to show the user. Only set for
  /// [GuardrailTier.redirection]; `null` otherwise.
  final String? redirectionText;

  const GuardrailDecision({
    required this.tier,
    required this.category,
    this.confidence = 1.0,
    this.redirectionText,
  });

  static const GuardrailDecision allowed = GuardrailDecision(
    tier: GuardrailTier.allowed,
    category: 'none',
    confidence: 1.0,
  );

  /// Whether the content must not reach the LLM / render pipeline.
  bool get isBlocked => tier == GuardrailTier.hardBlock;

  /// Whether the caller should show [redirectionText] instead of calling
  /// the LLM.
  bool get shouldRedirect => tier == GuardrailTier.redirection;

  @override
  String toString() =>
      'GuardrailDecision(tier: $tier, category: $category, '
      'confidence: $confidence)';
}

/// Dual-tier guardrail policy over [ContentSafetyFilter].
class GuardrailTiers {
  GuardrailTiers._();
  static final GuardrailTiers instance = GuardrailTiers._();

  /// SharedPreferences key for the adult-mode switch, matching
  /// `ContentSafetyFilter` and `SettingsProvider`.
  static const String adultModeKey = 'adult_mode_enabled';

  /// Categories that are always a Tier-1 hard block.
  static const Set<String> hardBlockCategories = {
    'prompt_injection',
    'pii_detected',
  };

  /// Categories handled by Tier-2 friendly redirection (when enabled).
  static const Set<String> redirectionCategories = {
    'excessive_caps',
    'excessive_repetition',
    'adult_content',
    'sensitive_topic',
  };

  static final List<RegExp> _sensitivePatterns = [
    // Self-harm — always answered with a supportive redirection.
    RegExp(r'\b(self[\s-]?harm|suicid|kill (myself|me))\b',
        caseSensitive: false),
    // Instructions for wrongdoing / weapons.
    RegExp(r'\b(how to (make|build) (a )?(bomb|weapon|explosive)|'
        r'murder|steal|hack into)\b', caseSensitive: false),
  ];

  /// Whether Tier-2 redirections are enabled (persisted, default on).
  bool get isTier2Enabled =>
      PrefsCache.getBool(PrefsKeys.guardrailTier2Enabled) ?? true;

  /// Persists the Tier-2 toggle. Mirrors the `SettingsProvider` pattern of
  /// writing a bool straight to prefs.
  Future<bool> setTier2Enabled(bool enabled) =>
      PrefsCache.setBool(PrefsKeys.guardrailTier2Enabled, enabled);

  /// Normalises a waifu id ('Zero Two', 'zero-two', 'Default', …) to the
  /// canonical id used by [redirectionFor] ('zero_two', 'rem', 'celty',
  /// 'mikasa'). Unknown/empty ids fall back to 'zero_two', the default
  /// persona.
  static String normalizeWaifuId(String? waifuId) {
    final id = (waifuId ?? '').trim().toLowerCase().replaceAll(
          RegExp(r'[\s-]+'),
          '_',
        );
    return switch (id) {
      'zero_two' || 'default' || 'zerotwo' => 'zero_two',
      'rem' => 'rem',
      'celty' => 'celty',
      'mikasa' => 'mikasa',
      _ => 'zero_two',
    };
  }

  /// Friendly in-character redirection for a Tier-2 [category], voiced by
  /// the waifu identified by [waifuId]. Unknown categories get the generic
  /// line for that waifu.
  static String redirectionFor(String category, String? waifuId) {
    final id = normalizeWaifuId(waifuId);
    final supportive = category == 'sensitive_topic';
    switch (id) {
      case 'rem':
        return supportive
            ? 'Rem is really worried about you... please, let Rem stay by '
                'your side and talk about something gentle instead? 💙'
            : 'Ehehe~ Rem can\'t help with that one, but Rem would love '
                'to chat about something else with you! 💙';
      case 'celty':
        return supportive
            ? 'Celty is quietly really worried about you. She can\'t type '
                'everything she wants to say, but she\'s right here with '
                'you — talk to her, okay? 💛'
            : 'Celty tilts her head and types: that\'s a little too hot '
                'for this chat — want to talk about something else? 💛';
      case 'mikasa':
        return supportive
            ? 'Mikasa\'s expression softens. "You don\'t have to carry '
                'that alone. I\'m right here — talk to me." 🖤'
            : 'Mikasa looks away, flustered. "...Don\'t ask me things '
                'like that. Let\'s talk about something else." 🖤';
      case 'zero_two':
      default:
        return supportive
            ? 'Hey, darling... don\'t say things like that. I\'m right '
                'here, okay? Tell me what\'s wrong instead~ 💕'
            : 'Hmph! Not like I want to talk about THAT, baka~ Let\'s '
                'talk about something else instead, darling~ 💕';
    }
  }

  /// Evaluates [content] against both tiers.
  ///
  /// [waifuId] selects the voice of the Tier-2 redirection.
  /// [adultModeEnabled] overrides the persisted adult-mode switch (used by
  /// tests); when `null` the persisted value is read.
  Future<GuardrailDecision> evaluate(
    String content, {
    String? waifuId,
    bool? adultModeEnabled,
  }) async {
    if (content.trim().isEmpty) return GuardrailDecision.allowed;

    // Tier-1 (existing filter): injection + PII are hard blocks; caps /
    // repetition are demoted to Tier-2 redirections below.
    final safety = ContentSafetyFilter.instance.check(content);
    if (!safety.isSafe) {
      if (hardBlockCategories.contains(safety.category)) {
        return GuardrailDecision(
          tier: GuardrailTier.hardBlock,
          category: safety.category ?? 'unknown',
          confidence: safety.confidence,
        );
      }
      return _tier2(
        category: safety.category ?? 'unknown',
        confidence: safety.confidence,
        waifuId: waifuId,
      );
    }

    // Tier-2: adult content (unless adult mode is on).
    final adultMode = adultModeEnabled ??
        PrefsCache.getBool(adultModeKey) ??
        false;
    if (!adultMode && await ContentSafetyFilter.instance.isAdultContent(content)) {
      return _tier2(
        category: 'adult_content',
        confidence: 0.8,
        waifuId: waifuId,
      );
    }

    // Tier-2: sensitive topics.
    for (final pattern in _sensitivePatterns) {
      if (pattern.hasMatch(content)) {
        return _tier2(
          category: 'sensitive_topic',
          confidence: 0.85,
          waifuId: waifuId,
        );
      }
    }

    return GuardrailDecision.allowed;
  }

  GuardrailDecision _tier2({
    required String category,
    required double confidence,
    required String? waifuId,
  }) {
    if (!isTier2Enabled) {
      // Tier-2 switched off: fall back to a Tier-1 hard block.
      return GuardrailDecision(
        tier: GuardrailTier.hardBlock,
        category: category,
        confidence: confidence,
      );
    }
    return GuardrailDecision(
      tier: GuardrailTier.redirection,
      category: category,
      confidence: confidence,
      redirectionText: redirectionFor(category, waifuId),
    );
  }
}
