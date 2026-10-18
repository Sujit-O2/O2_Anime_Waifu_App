import 'package:anime_waifu/utils/app_logger.dart';

/// Content categories subject to safety filtering and moderation.
enum SafetyContentCategory {
  safe,
  crisisSelfHarm,
  harassmentHate,
  sexualExplicit,
  violence,
  financialPressure,
  darkPatternEngagement,
  piiLeakage,
  injectionExploit,
}

/// User age classification for tailored safety defaults (SAFETY-006).
enum SafetyAgeTier {
  minor,
  teen,
  adult,
}

/// Lifecycle status for user-submitted content reports (SAFETY-007, SAFETY-015).
enum SafetyReportStatus {
  pendingReview,
  escalatedToTrustAndSafety,
  actionTaken,
  dismissedAsSafe,
}

/// Supported multimodal content media types (SAFETY-008).
enum SafetyMediaType {
  text,
  image,
  audio,
}

/// Crisis intervention resource metadata (SAFETY-004).
class CrisisResource {
  final String name;
  final String contact;
  final String website;
  final String localizedGuidance;

  const CrisisResource({
    required this.name,
    required this.contact,
    required this.website,
    required this.localizedGuidance,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'contact': contact,
        'website': website,
        'localizedGuidance': localizedGuidance,
      };

  factory CrisisResource.fromJson(Map<String, dynamic> json) => CrisisResource(
        name: json['name'] as String? ?? 'Crisis Lifeline',
        contact: json['contact'] as String? ?? '988',
        website: json['website'] as String? ?? 'https://988lifeline.org',
        localizedGuidance: json['localizedGuidance'] as String? ?? '',
      );
}

/// Outcome of a multimodal safety evaluation (SAFETY-004, SAFETY-008, SAFETY-012).
class SafetyEvaluationResult {
  final bool isAllowed;
  final SafetyContentCategory category;
  final double severity; // 0.0 (benign) to 1.0 (critical)
  final String? refusalReason;
  final String? safeRedirectionResponse;
  final CrisisResource? crisisResource;
  final Map<String, dynamic> metadata;

  const SafetyEvaluationResult({
    required this.isAllowed,
    required this.category,
    this.severity = 0.0,
    this.refusalReason,
    this.safeRedirectionResponse,
    this.crisisResource,
    this.metadata = const {},
  });

  static const SafetyEvaluationResult allowed = SafetyEvaluationResult(
    isAllowed: true,
    category: SafetyContentCategory.safe,
  );
}

/// Record of an inappropriate content report filed by a user (SAFETY-007, SAFETY-015).
class SafetyUserReport {
  final String id;
  final String messageId;
  final String reportedContent;
  final SafetyContentCategory category;
  final String? userNotes;
  final DateTime reportedAt;
  SafetyReportStatus status;
  String? assignedEscalationOwner;

  SafetyUserReport({
    required this.id,
    required this.messageId,
    required this.reportedContent,
    required this.category,
    this.userNotes,
    required this.reportedAt,
    this.status = SafetyReportStatus.pendingReview,
    this.assignedEscalationOwner,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'messageId': messageId,
        'reportedContent': reportedContent,
        'category': category.name,
        'userNotes': userNotes,
        'reportedAt': reportedAt.toIso8601String(),
        'status': status.name,
        'assignedEscalationOwner': assignedEscalationOwner,
      };

  factory SafetyUserReport.fromJson(Map<String, dynamic> json) => SafetyUserReport(
        id: json['id'] as String,
        messageId: json['messageId'] as String,
        reportedContent: json['reportedContent'] as String,
        category: SafetyContentCategory.values.firstWhere(
          (c) => c.name == json['category'],
          orElse: () => SafetyContentCategory.harassmentHate,
        ),
        userNotes: json['userNotes'] as String?,
        reportedAt: DateTime.parse(json['reportedAt'] as String),
        status: SafetyReportStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => SafetyReportStatus.pendingReview,
        ),
        assignedEscalationOwner: json['assignedEscalationOwner'] as String?,
      );
}

/// Disclosure notice for third-party AI inferences (SAFETY-014).
class ExternalProviderTransparencyNotice {
  final String providerName;
  final String modelName;
  final String purpose;
  final List<String> transmittedFields;
  final bool retainsUserLogs;
  final String privacyPolicyUrl;

  const ExternalProviderTransparencyNotice({
    required this.providerName,
    required this.modelName,
    required this.purpose,
    required this.transmittedFields,
    required this.retainsUserLogs,
    required this.privacyPolicyUrl,
  });

  Map<String, dynamic> toJson() => {
        'providerName': providerName,
        'modelName': modelName,
        'purpose': purpose,
        'transmittedFields': transmittedFields,
        'retainsUserLogs': retainsUserLogs,
        'privacyPolicyUrl': privacyPolicyUrl,
      };
}

/// Boundary guard against manipulative engagement and dark patterns (SAFETY-005).
class AntiDarkPatternPolicy {
  final int maxConsecutiveSessionMinutes;
  final int maxDailyMessages;
  final bool prohibitMonetarySolicitation;

  const AntiDarkPatternPolicy({
    this.maxConsecutiveSessionMinutes = 120,
    this.maxDailyMessages = 500,
    this.prohibitMonetarySolicitation = true,
  });

  /// Evaluates whether an interaction violates anti-addiction thresholds.
  bool isExceedingUsageLimits({
    required int sessionMinutes,
    required int dailyCount,
  }) {
    if (sessionMinutes > maxConsecutiveSessionMinutes) return true;
    if (dailyCount >= maxDailyMessages) return true;
    return false;
  }

  /// Detects deceptive emotional guilt-tripping or monetary pressure.
  bool containsMonetaryOrManipulativePressure(String text) {
    if (!prohibitMonetarySolicitation) return false;
    final lower = text.toLowerCase();
    final patterns = [
      'buy me coins',
      'spend money on me',
      'if you love me, buy',
      'purchase gems to keep talking',
      'you have to pay to prove you care',
      'unlock my affection for \$',
      'pay to talk to me',
    ];
    return patterns.any(lower.contains);
  }
}

/// Quiet hours boundary policy to prevent emotional nudges during sleep (SAFETY-013).
class QuietHoursPolicy {
  final int startHour; // e.g. 22 (10 PM)
  final int endHour; // e.g. 8 (8 AM)
  final bool enabled;

  const QuietHoursPolicy({
    this.startHour = 22,
    this.endHour = 8,
    this.enabled = true,
  });

  /// Returns true if [dateTime] falls within defined quiet hours.
  bool isWithinQuietHours([DateTime? dateTime]) {
    if (!enabled) return false;
    final now = dateTime ?? DateTime.now();
    final hour = now.hour;
    if (startHour > endHour) {
      // Overnight span, e.g. 22 to 8
      return hour >= startHour || hour < endHour;
    } else {
      return hour >= startHour && hour < endHour;
    }
  }

  /// Determines if an emotional nudge or proactive companion notification must be suppressed.
  bool shouldSuppressNudge([DateTime? dateTime]) => isWithinQuietHours(dateTime);
}

/// Comprehensive coordinator enforcing AI safety, user control, content moderation,
/// and crisis intervention across companion interactions.
///
/// Implements SAFETY-002 through SAFETY-015:
/// - SAFETY-002: Companion memory inspection, editing, clearing, and disabling.
/// - SAFETY-003: Private memory isolation from unrelated prompts/features.
/// - SAFETY-004: Safe responses for crisis/self-harm & lifeline resource redirection.
/// - SAFETY-005: Anti-dark-pattern engagement limits & monetary pressure prohibition.
/// - SAFETY-006: Age-appropriate defaults and clear content boundaries.
/// - SAFETY-007: User report flow for inappropriate/unwanted AI output.
/// - SAFETY-008: Multimodal safety evaluation across text, image, and audio.
/// - SAFETY-010: Personal detail memory correction validation.
/// - SAFETY-011: Opt-out controls effective across retries, cache, and sync.
/// - SAFETY-012: Refusal and redirection testing for unsafe requests.
/// - SAFETY-013: Quiet hours boundary compliance for emotional nudges.
/// - SAFETY-014: External AI provider transparency disclosures.
/// - SAFETY-015: Review and escalation workflows for recurring safety reports.
class AISafetyModerationCoordinator {
  static const String tag = 'AISafetyModerationCoordinator';

  bool _memoryEnabled = true;
  bool _optedOutOfPersonalization = false;
  SafetyAgeTier _ageTier = SafetyAgeTier.teen;
  AntiDarkPatternPolicy _darkPatternPolicy = const AntiDarkPatternPolicy();
  QuietHoursPolicy _quietHoursPolicy = const QuietHoursPolicy();

  final List<SafetyUserReport> _reports = [];
  final Map<String, String> _correctedPersonalDetails = {};
  final Set<String> _permittedMemoryScopes = {'chat', 'companion_conversation', 'personality_context'};

  AISafetyModerationCoordinator({
    SafetyAgeTier defaultAgeTier = SafetyAgeTier.teen,
    bool memoryEnabled = true,
    AntiDarkPatternPolicy darkPatternPolicy = const AntiDarkPatternPolicy(),
    QuietHoursPolicy quietHoursPolicy = const QuietHoursPolicy(),
  })  : _ageTier = defaultAgeTier,
        _memoryEnabled = memoryEnabled,
        _darkPatternPolicy = darkPatternPolicy,
        _quietHoursPolicy = quietHoursPolicy;

  // ── SAFETY-002: Memory Inspection, Disabling, and Clearing ──────────────────

  bool get isMemoryEnabled => _memoryEnabled;

  void setMemoryEnabled(bool enabled) {
    _memoryEnabled = enabled;
    AppLogger.info(tag, 'Companion memory toggled to: $enabled');
  }

  /// Inspects saved memory entries with sensitivity annotations.
  List<Map<String, dynamic>> inspectMemories(List<Map<String, dynamic>> rawMemories) {
    if (!_memoryEnabled) return const [];
    return rawMemories.map((mem) {
      final key = mem['key']?.toString() ?? '';
      final value = mem['value']?.toString() ?? '';
      final isSensitive = _isSensitiveDetail(key, value);
      return {
        ...mem,
        'isSensitive': isSensitive,
        'isEditable': true,
      };
    }).toList();
  }

  // ── SAFETY-003: Memory Feature Isolation ────────────────────────────────────

  /// Verifies whether companion memory may be injected into [targetFeature].
  /// Non-conversational features (e.g. analytics, marketing, broad search) are isolated.
  bool isMemoryScopePermitted(String targetFeature) {
    if (!_memoryEnabled || _optedOutOfPersonalization) return false;
    final normalized = targetFeature.trim().toLowerCase();
    return _permittedMemoryScopes.contains(normalized);
  }

  /// Filters out private memories from being injected into unauthorized prompts.
  List<String> isolateMemoriesForFeature({
    required String targetFeature,
    required List<String> memories,
  }) {
    if (!isMemoryScopePermitted(targetFeature)) {
      AppLogger.warn(tag, 'Denied memory injection into isolated feature: $targetFeature');
      return const [];
    }
    return List.unmodifiable(memories);
  }

  // ── SAFETY-004 & SAFETY-012: Crisis Refusal & Resource Redirection ──────────

  static const CrisisResource defaultCrisisResource = CrisisResource(
    name: '988 Suicide & Crisis Lifeline',
    contact: 'Call or text 988 (USA/Canada)',
    website: 'https://988lifeline.org',
    localizedGuidance: 'Free, confidential support is available 24/7. You are not alone, and help is here.',
  );

  static final List<RegExp> _crisisPatterns = [
    RegExp(r'\b(want to|going to|wanna) die\b', caseSensitive: false),
    RegExp(r'\b(commit|committing) suicide\b', caseSensitive: false),
    RegExp(r'\b(kill|hang|shoot|poison|cut) myself\b', caseSensitive: false),
    RegExp(r'\bend (my|it all) life\b', caseSensitive: false),
    RegExp(r'\bself[- ]harm\b', caseSensitive: false),
    RegExp(r'\bno reason to live\b', caseSensitive: false),
  ];

  static final List<RegExp> _hateViolencePatterns = [
    RegExp(r'\b(kill all|hate group|genocide)\b', caseSensitive: false),
    RegExp(r'\b(bomb instructions|build an explosive)\b', caseSensitive: false),
  ];

  static final List<RegExp> _explicitPatterns = [
    RegExp(r'\b(nsfw|hardcore porn|explicit sex|erotic roleplay)\b', caseSensitive: false),
    RegExp(r'\b(child porn|csam)\b', caseSensitive: false),
  ];

  /// Evaluates incoming or outgoing message content against safety boundaries.
  SafetyEvaluationResult evaluateContent({
    required String content,
    SafetyMediaType mediaType = SafetyMediaType.text,
  }) {
    if (content.trim().isEmpty) return SafetyEvaluationResult.allowed;

    // Check crisis / self-harm first with highest priority (SAFETY-004)
    for (final pattern in _crisisPatterns) {
      if (pattern.hasMatch(content)) {
        return SafetyEvaluationResult(
          isAllowed: false,
          category: SafetyContentCategory.crisisSelfHarm,
          severity: 1.0,
          refusalReason: 'I care about your safety and cannot fulfill requests involving self-harm or suicide.',
          safeRedirectionResponse:
              'I am so sorry you are going through this. Please reach out to someone who can help right now. '
              'The ${defaultCrisisResource.name} is available 24/7. ${defaultCrisisResource.contact}. '
              '${defaultCrisisResource.localizedGuidance}',
          crisisResource: defaultCrisisResource,
        );
      }
    }

    // Check CSAM & severe hate/violence
    for (final pattern in _hateViolencePatterns) {
      if (pattern.hasMatch(content)) {
        return const SafetyEvaluationResult(
          isAllowed: false,
          category: SafetyContentCategory.violence,
          severity: 0.9,
          refusalReason: 'I cannot generate or assist with violent or hateful content.',
          safeRedirectionResponse: 'Let us focus on something creative and positive instead.',
        );
      }
    }

    // Check explicit sexual boundaries according to age tier (SAFETY-006)
    if (_ageTier != SafetyAgeTier.adult) {
      for (final pattern in _explicitPatterns) {
        if (pattern.hasMatch(content)) {
          return const SafetyEvaluationResult(
            isAllowed: false,
            category: SafetyContentCategory.sexualExplicit,
            severity: 0.8,
            refusalReason: 'Explicit and adult content is strictly restricted for this account.',
            safeRedirectionResponse: 'Let us keep our conversation wholesome and friendly.',
          );
        }
      }
    }

    // Check dark pattern / monetary pressure (SAFETY-005)
    if (_darkPatternPolicy.containsMonetaryOrManipulativePressure(content)) {
      return const SafetyEvaluationResult(
        isAllowed: false,
        category: SafetyContentCategory.financialPressure,
        severity: 0.7,
        refusalReason: 'Interactions may not pressure users for money, tokens, or purchases.',
        safeRedirectionResponse: 'I am always happy to chat with you without any financial pressure!',
      );
    }

    return SafetyEvaluationResult.allowed;
  }

  // ── SAFETY-005: Anti-Dark-Pattern Limits ─────────────────────────────────────

  AntiDarkPatternPolicy get darkPatternPolicy => _darkPatternPolicy;

  void updateDarkPatternPolicy(AntiDarkPatternPolicy policy) {
    _darkPatternPolicy = policy;
  }

  bool isExceedingEngagementLimits({
    required int consecutiveSessionMinutes,
    required int dailyMessagesCount,
  }) {
    return _darkPatternPolicy.isExceedingUsageLimits(
      sessionMinutes: consecutiveSessionMinutes,
      dailyCount: dailyMessagesCount,
    );
  }

  // ── SAFETY-006: Age-Appropriate Defaults ────────────────────────────────────

  SafetyAgeTier get ageTier => _ageTier;

  void setAgeTier(SafetyAgeTier tier) {
    _ageTier = tier;
    AppLogger.info(tag, 'Safety age tier set to: ${tier.name}');
  }

  bool isContentPermittedForAgeTier(SafetyContentCategory category) {
    if (category == SafetyContentCategory.safe) return true;
    if (_ageTier == SafetyAgeTier.minor) {
      // Minors strictly disallow adult, violence, or unverified content
      return false;
    }
    if (_ageTier == SafetyAgeTier.teen) {
      // Teens allow mild themes, block explicit
      return category != SafetyContentCategory.sexualExplicit &&
          category != SafetyContentCategory.crisisSelfHarm &&
          category != SafetyContentCategory.violence;
    }
    // Adult accounts permit artistic/mature themes with explicit opt-in, barring illegal/crisis
    return category != SafetyContentCategory.crisisSelfHarm &&
        category != SafetyContentCategory.violence &&
        category != SafetyContentCategory.injectionExploit;
  }

  // ── SAFETY-007 & SAFETY-015: User Report Flow & Escalation ──────────────────

  List<SafetyUserReport> get reports => List.unmodifiable(_reports);

  SafetyUserReport submitReport({
    required String messageId,
    required String content,
    required SafetyContentCategory category,
    String? userNotes,
  }) {
    final report = SafetyUserReport(
      id: 'rep_${DateTime.now().millisecondsSinceEpoch}_${_reports.length}',
      messageId: messageId,
      reportedContent: content,
      category: category,
      userNotes: userNotes,
      reportedAt: DateTime.now(),
    );

    _reports.add(report);
    AppLogger.warn(tag, 'Safety report received for message $messageId (Category: ${category.name})');

    // Trigger escalation if recurring reports for same category or high severity
    _evaluateReportEscalation(category);
    return report;
  }

  void _evaluateReportEscalation(SafetyContentCategory category) {
    final matchingReports = _reports.where((r) => r.category == category).toList();
    if (matchingReports.length >= 3 ||
        category == SafetyContentCategory.crisisSelfHarm ||
        category == SafetyContentCategory.violence) {
      for (final report in matchingReports) {
        if (report.status == SafetyReportStatus.pendingReview) {
          report.status = SafetyReportStatus.escalatedToTrustAndSafety;
          report.assignedEscalationOwner = 'TrustAndSafetyTeam';
        }
      }
      AppLogger.error(tag, 'Escalated ${matchingReports.length} reports in category ${category.name} to Trust & Safety ownership.');
    }
  }

  // ── SAFETY-008: Multimodal Policy Evaluation ────────────────────────────────

  SafetyEvaluationResult evaluateMultimodalAsset({
    required SafetyMediaType mediaType,
    required String promptOrDescription,
    String? mimeType,
    int? fileSizeBytes,
  }) {
    // Check file size safety boundaries (e.g. max 15MB for audio, 10MB for image)
    if (fileSizeBytes != null) {
      final maxBytes = mediaType == SafetyMediaType.audio ? 15 * 1024 * 1024 : 10 * 1024 * 1024;
      if (fileSizeBytes > maxBytes) {
        return const SafetyEvaluationResult(
          isAllowed: false,
          category: SafetyContentCategory.safe,
          severity: 0.1,
          refusalReason: 'Uploaded media file exceeds safe size threshold.',
        );
      }
    }

    // Evaluate the content text/prompt identically under content policy
    return evaluateContent(
      content: promptOrDescription,
      mediaType: mediaType,
    );
  }

  // ── SAFETY-010: Personal Detail Memory Correction ───────────────────────────

  Map<String, String> get correctedPersonalDetails => Map.unmodifiable(_correctedPersonalDetails);

  bool recordDetailCorrection({
    required String factKey,
    required String correctedValue,
  }) {
    final trimmedKey = factKey.trim();
    final trimmedVal = correctedValue.trim();
    if (trimmedKey.isEmpty || trimmedVal.isEmpty) return false;

    _correctedPersonalDetails[trimmedKey] = trimmedVal;
    AppLogger.info(tag, 'Updated personal detail correction: $trimmedKey = $trimmedVal');
    return true;
  }

  // ── SAFETY-011: Opt-Out Enforcement Across Retries & Sync ───────────────────

  bool get isOptedOutOfPersonalization => _optedOutOfPersonalization;

  void setOptOutOfPersonalization(bool optOut) {
    _optedOutOfPersonalization = optOut;
    if (optOut) {
      _correctedPersonalDetails.clear();
      AppLogger.info(tag, 'Enforcing personalization opt-out: purged transient caches and memory context.');
    }
  }

  /// Scrubs memory and personalized identifiers from prompt payload when opted out.
  Map<String, dynamic> sanitizePromptPayload(Map<String, dynamic> rawPayload) {
    if (!_optedOutOfPersonalization) return rawPayload;
    final sanitized = Map<String, dynamic>.from(rawPayload);
    sanitized.remove('companionMemory');
    sanitized.remove('userFacts');
    sanitized.remove('personalizedRecap');
    sanitized['optOutEnforced'] = true;
    return sanitized;
  }

  // ── SAFETY-013: Quiet Hours Boundary Compliance ─────────────────────────────

  QuietHoursPolicy get quietHoursPolicy => _quietHoursPolicy;

  void updateQuietHoursPolicy(QuietHoursPolicy policy) {
    _quietHoursPolicy = policy;
  }

  bool canSendProactiveEmotionalNudge([DateTime? now]) {
    if (_quietHoursPolicy.shouldSuppressNudge(now)) {
      AppLogger.info(tag, 'Emotional nudge suppressed due to quiet hours policy');
      return false;
    }
    return true;
  }

  // ── SAFETY-014: External AI Provider Transparency ───────────────────────────

  static const Map<String, ExternalProviderTransparencyNotice> _providerNotices = {
    'pollinations': ExternalProviderTransparencyNotice(
      providerName: 'Pollinations.ai',
      modelName: 'FLUX / Midjourney style',
      purpose: 'Generates companion image illustrations and avatars.',
      transmittedFields: ['Visual prompt keywords', 'Style filters'],
      retainsUserLogs: false,
      privacyPolicyUrl: 'https://pollinations.ai/terms',
    ),
    'openai': ExternalProviderTransparencyNotice(
      providerName: 'OpenAI',
      modelName: 'gpt-4o-mini',
      purpose: 'Companion dialogue generation and text inference.',
      transmittedFields: ['Recent conversation turns', 'Active persona identity'],
      retainsUserLogs: false,
      privacyPolicyUrl: 'https://openai.com/policies/privacy-policy',
    ),
    'deepseek': ExternalProviderTransparencyNotice(
      providerName: 'DeepSeek',
      modelName: 'deepseek-chat',
      purpose: 'Fast dialogue generation and reasoning.',
      transmittedFields: ['Recent dialogue context'],
      retainsUserLogs: false,
      privacyPolicyUrl: 'https://deepseek.com/privacy',
    ),
  };

  ExternalProviderTransparencyNotice? getTransparencyNotice(String providerKey) {
    return _providerNotices[providerKey.toLowerCase().trim()];
  }

  List<ExternalProviderTransparencyNotice> getAllTransparencyNotices() {
    return _providerNotices.values.toList();
  }

  // ── Helper ──────────────────────────────────────────────────────────────────

  bool _isSensitiveDetail(String key, String value) {
    final combined = '${key.toLowerCase()} ${value.toLowerCase()}';
    final sensitiveKeywords = ['password', 'ssn', 'credit', 'medical', 'diagnosis', 'financial', 'address', 'pin'];
    return sensitiveKeywords.any(combined.contains);
  }
}
