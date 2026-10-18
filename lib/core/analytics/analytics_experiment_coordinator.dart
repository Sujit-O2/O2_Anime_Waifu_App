import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Event stream categories separating product from diagnostic events (ANALYTICS-006).
enum EventCategory {
  product,
  diagnostic,
  crash,
}

/// User privacy consent levels (ANALYTICS-003).
enum ConsentLevel {
  optedOut,
  diagnosticOnly,
  fullAnalytics,
}

/// Analytics role-based access control for exports (ANALYTICS-015).
enum AnalyticsRole {
  viewer,
  analyst,
  admin,
}

/// Versioned schema specification for an analytics event (ANALYTICS-001).
class AnalyticsEventSchema {
  final String eventName;
  final int schemaVersion;
  final String ownerTeam;
  final EventCategory category;
  final Set<String> requiredProperties;
  final Set<String> optionalProperties;
  final Map<String, String> propertyTypes; // 'string', 'int', 'double', 'bool'

  const AnalyticsEventSchema({
    required this.eventName,
    required this.schemaVersion,
    required this.ownerTeam,
    this.category = EventCategory.product,
    this.requiredProperties = const {},
    this.optionalProperties = const {},
    this.propertyTypes = const {},
  });
}

/// Record of an analytics event (ANALYTICS-001, ANALYTICS-006).
class AnalyticsEvent {
  final String eventName;
  final EventCategory category;
  final Map<String, dynamic> properties;
  final DateTime timestamp;
  final String? userId;

  const AnalyticsEvent({
    required this.eventName,
    this.category = EventCategory.product,
    required this.properties,
    required this.timestamp,
    this.userId,
  });

  Map<String, dynamic> toJson() => {
        'eventName': eventName,
        'category': category.name,
        'properties': properties,
        'timestamp': timestamp.toIso8601String(),
        'userId': userId,
      };
}

/// Guardrail and success metrics definition for an experiment (ANALYTICS-012).
class ExperimentGuardrailSpec {
  final String experimentId;
  final String targetMetric;
  final Map<String, double> maxGuardrailThresholds; // metricName -> maxAllowedValue

  const ExperimentGuardrailSpec({
    required this.experimentId,
    required this.targetMetric,
    required this.maxGuardrailThresholds,
  });

  List<String> verifyGuardrails(Map<String, double> observedMetrics) {
    final violations = <String>[];
    maxGuardrailThresholds.forEach((metric, maxThreshold) {
      final current = observedMetrics[metric];
      if (current != null && current > maxThreshold) {
        violations.add(
            'Guardrail breached for $metric in experiment $experimentId: current $current > max $maxThreshold');
      }
    });
    return violations;
  }
}

/// Definition of an A/B or multivariate experiment (ANALYTICS-010, ANALYTICS-011).
class ExperimentDefinition {
  final String experimentId;
  final List<String> variants; // e.g. ['control', 'treatment_a']
  final List<int> weights; // e.g. [50, 50]
  final List<String> mutuallyExclusiveWith; // Conflict protection (ANALYTICS-011)
  final ExperimentGuardrailSpec? guardrailSpec; // Guardrails (ANALYTICS-012)
  final bool isEnabled;

  const ExperimentDefinition({
    required this.experimentId,
    required this.variants,
    this.weights = const [50, 50],
    this.mutuallyExclusiveWith = const [],
    this.guardrailSpec,
    this.isEnabled = true,
  });
}

/// Active funnel state tracking (ANALYTICS-008).
class FunnelState {
  final String funnelName;
  final String userId;
  final List<String> steps;
  final int currentStepIndex;
  final DateTime startedAt;

  const FunnelState({
    required this.funnelName,
    required this.userId,
    required this.steps,
    required this.currentStepIndex,
    required this.startedAt,
  });

  FunnelState copyWith({int? currentStepIndex}) {
    return FunnelState(
      funnelName: funnelName,
      userId: userId,
      steps: steps,
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
      startedAt: startedAt,
    );
  }
}

/// Production-ready coordinator for analytics quality, privacy & experimentation (ANALYTICS-001..ANALYTICS-015).
class AnalyticsExperimentCoordinator extends ChangeNotifier {
  static const String _tag = 'AnalyticsExperimentCoordinator';

  ConsentLevel _consentLevel; // Privacy consent gate (ANALYTICS-003)
  final Map<String, AnalyticsEventSchema> _schemaRegistry = {}; // Versioned schema (ANALYTICS-001)
  final Map<String, ExperimentDefinition> _experimentRegistry = {}; // Experiments (ANALYTICS-010)

  // Deduplication window tracking (ANALYTICS-005)
  final Map<String, int> _recentEventFingerprints = {};
  final Duration deduplicationWindow;

  // Dedicated sinks for product, diagnostic, and crash events (ANALYTICS-006)
  final List<AnalyticsEvent> _productEvents = [];
  final List<AnalyticsEvent> _diagnosticEvents = [];
  final List<AnalyticsEvent> _crashEvents = [];

  // Active funnels: userId:funnelName -> FunnelState (ANALYTICS-008)
  final Map<String, FunnelState> _activeFunnels = {};

  // Logged experiment exposures to avoid duplicate exposure events (ANALYTICS-011)
  final Set<String> _recordedExposures = {};

  // Schema drift anomalies log (ANALYTICS-009)
  final List<String> _driftAnomalies = [];

  AnalyticsExperimentCoordinator({
    ConsentLevel consentLevel = ConsentLevel.fullAnalytics,
    this.deduplicationWindow = const Duration(milliseconds: 1000),
  }) : _consentLevel = consentLevel;

  ConsentLevel get consentLevel => _consentLevel;
  List<AnalyticsEvent> get productEvents => List.unmodifiable(_productEvents);
  List<AnalyticsEvent> get diagnosticEvents => List.unmodifiable(_diagnosticEvents);
  List<AnalyticsEvent> get crashEvents => List.unmodifiable(_crashEvents);
  List<String> get driftAnomalies => List.unmodifiable(_driftAnomalies);
  Set<String> get recordedExposures => Set.unmodifiable(_recordedExposures);

  void updateConsentLevel(ConsentLevel level) {
    _consentLevel = level;
    AppLogger.info(_tag, 'Consent level updated to: $level (ANALYTICS-003)');
    notifyListeners();
  }

  // ===========================================================================
  // ANALYTICS-001: Versioned event schema registry
  // ===========================================================================
  void registerSchema(AnalyticsEventSchema schema) {
    _schemaRegistry[schema.eventName] = schema;
  }

  AnalyticsEventSchema? getSchema(String eventName) => _schemaRegistry[eventName];

  // ===========================================================================
  // ANALYTICS-002: PII and sensitive text redaction
  // ===========================================================================
  static final RegExp _emailRegex = RegExp(r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}');
  static final RegExp _phoneRegex = RegExp(r'\b(?:\+?\d{1,3}[-.\s]?)?\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}\b');
  static final RegExp _creditCardRegex = RegExp(r'\b(?:\d{4}[-\s]?){3}\d{4}\b');
  static final RegExp _bearerTokenRegex = RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false);

  static const Set<String> _sensitiveKeyPatterns = {
    'password',
    'token',
    'secret',
    'chat_message',
    'user_prompt',
    'ai_response',
    'raw_transcription',
    'private_note',
  };

  /// Deeply sanitizes payload removing sensitive conversation text and PII (ANALYTICS-002).
  Map<String, dynamic> redactSensitiveData(Map<String, dynamic> rawPayload) {
    final clean = <String, dynamic>{};

    rawPayload.forEach((key, value) {
      final normalizedKey = key.toLowerCase();
      if (_sensitiveKeyPatterns.any(normalizedKey.contains)) {
        clean[key] = '[REDACTED_SENSITIVE_TEXT]';
      } else if (value is String) {
        clean[key] = _redactPiiString(value);
      } else if (value is Map<String, dynamic>) {
        clean[key] = redactSensitiveData(value);
      } else {
        clean[key] = value;
      }
    });

    return clean;
  }

  String _redactPiiString(String text) {
    var result = text;
    result = result.replaceAll(_emailRegex, '[REDACTED_EMAIL]');
    result = result.replaceAll(_phoneRegex, '[REDACTED_PHONE]');
    result = result.replaceAll(_creditCardRegex, '[REDACTED_CARD]');
    result = result.replaceAll(_bearerTokenRegex, 'Bearer [REDACTED_TOKEN]');
    return result;
  }

  // ===========================================================================
  // ANALYTICS-003 & ANALYTICS-004 & ANALYTICS-005 & ANALYTICS-006 & ANALYTICS-013:
  // Event dispatching pipeline: consent check, validation, deduplication, outage-resilient
  // ===========================================================================
  /// Track an event safely and asynchronously without blocking user actions (ANALYTICS-013).
  Future<bool> trackEvent({
    required String eventName,
    EventCategory category = EventCategory.product,
    Map<String, dynamic> rawProperties = const {},
    String? userId,
    DateTime? eventTime,
  }) async {
    // 1. Consent Gate (ANALYTICS-003)
    if (_consentLevel == ConsentLevel.optedOut) {
      return false; // Silently drop when opted out
    }
    if (_consentLevel == ConsentLevel.diagnosticOnly &&
        category == EventCategory.product) {
      return false; // Only allow diagnostic and crash when diagnosticOnly
    }

    try {
      final now = eventTime ?? DateTime.now();

      // 2. PII Redaction (ANALYTICS-002)
      final redacted = redactSensitiveData(rawProperties);

      // 3. Payload Validation and Safe Dropping (ANALYTICS-004 & ANALYTICS-009)
      final validatedProperties = _validateAndSanitizePayload(eventName, redacted);

      // 4. Event Deduplication (ANALYTICS-005)
      final fingerprint = _computeFingerprint(eventName, userId, validatedProperties);
      final nowMs = now.millisecondsSinceEpoch;
      if (_recentEventFingerprints.containsKey(fingerprint)) {
        final lastSeenMs = _recentEventFingerprints[fingerprint]!;
        if (nowMs - lastSeenMs < deduplicationWindow.inMilliseconds) {
          AppLogger.warn(_tag, 'Suppressed duplicate event: $eventName (ANALYTICS-005)');
          return false;
        }
      }
      _recentEventFingerprints[fingerprint] = nowMs;

      // 5. Partition into separate streams (ANALYTICS-006)
      final event = AnalyticsEvent(
        eventName: eventName,
        category: category,
        properties: validatedProperties,
        timestamp: now,
        userId: userId,
      );

      switch (category) {
        case EventCategory.product:
          _productEvents.add(event);
          break;
        case EventCategory.diagnostic:
          _diagnosticEvents.add(event);
          break;
        case EventCategory.crash:
          _crashEvents.add(event);
          break;
      }

      notifyListeners();
      return true;
    } catch (e, st) {
      // Outage resilience: Never rethrow or crash caller (ANALYTICS-013)
      AppLogger.error(_tag, 'Outage resilience caught error tracking $eventName: $e', e, st);
      return false;
    }
  }

  Map<String, dynamic> _validateAndSanitizePayload(
      String eventName, Map<String, dynamic> properties) {
    final sanitized = <String, dynamic>{};
    final schema = _schemaRegistry[eventName];

    properties.forEach((key, value) {
      // Drop fields exceeding 1024 characters (ANALYTICS-004)
      if (value is String && value.length > 1024) {
        AppLogger.warn(_tag, 'Dropping oversized field $key (${value.length} chars) in $eventName');
        return;
      }

      // Check schema drift if schema is registered (ANALYTICS-009)
      if (schema != null) {
        final isKnown = schema.requiredProperties.contains(key) ||
            schema.optionalProperties.contains(key);
        if (!isKnown) {
          final drift = 'Schema drift: Unknown property "$key" for event "$eventName"';
          _driftAnomalies.add(drift);
          AppLogger.warn(_tag, drift);
        }

        // Validate types if specified
        final expectedType = schema.propertyTypes[key];
        if (expectedType != null && !_typeMatches(value, expectedType)) {
          final typeDrift =
              'Type drift: Field "$key" in "$eventName" expected $expectedType, got ${value.runtimeType}';
          _driftAnomalies.add(typeDrift);
          return; // Drop invalid type field (ANALYTICS-004)
        }
      }

      sanitized[key] = value;
    });

    // Check for missing required fields (ANALYTICS-009)
    if (schema != null) {
      for (final req in schema.requiredProperties) {
        if (!sanitized.containsKey(req)) {
          _driftAnomalies.add('Missing required property "$req" in event "$eventName"');
        }
      }
    }

    return sanitized;
  }

  bool _typeMatches(dynamic value, String expected) {
    switch (expected) {
      case 'string':
        return value is String;
      case 'int':
        return value is int;
      case 'double':
        return value is num;
      case 'bool':
        return value is bool;
      default:
        return true;
    }
  }

  String _computeFingerprint(
      String eventName, String? userId, Map<String, dynamic> props) {
    final sortedKeys = props.keys.toList()..sort();
    final parts = [eventName, userId ?? 'anonymous'];
    for (final k in sortedKeys) {
      parts.add('$k:${props[k]}');
    }
    return parts.join('|');
  }

  // ===========================================================================
  // ANALYTICS-007: Retention and deletion behavior
  // ===========================================================================
  /// Clears events older than specified cutoff for each category (ANALYTICS-007).
  void purgeExpiredEvents({
    Duration productRetention = const Duration(days: 90),
    Duration diagnosticRetention = const Duration(days: 14),
    Duration crashRetention = const Duration(days: 30),
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();

    _productEvents.removeWhere(
        (e) => current.difference(e.timestamp) > productRetention);
    _diagnosticEvents.removeWhere(
        (e) => current.difference(e.timestamp) > diagnosticRetention);
    _crashEvents.removeWhere(
        (e) => current.difference(e.timestamp) > crashRetention);

    notifyListeners();
  }

  /// Erases all user-associated events on privacy deletion request (GDPR/CCPA) (ANALYTICS-007).
  void deleteUserData(String userId) {
    AppLogger.info(_tag, 'Purging all analytics data for user: $userId (ANALYTICS-007)');
    _productEvents.removeWhere((e) => e.userId == userId);
    _diagnosticEvents.removeWhere((e) => e.userId == userId);
    _crashEvents.removeWhere((e) => e.userId == userId);
    _activeFunnels.removeWhere((k, v) => v.userId == userId);
    notifyListeners();
  }

  // ===========================================================================
  // ANALYTICS-008: Funnel tracking (start, step, completion, abandonment)
  // ===========================================================================
  void startFunnel({
    required String funnelName,
    required String userId,
    required List<String> steps,
  }) {
    final key = '$userId:$funnelName';
    _activeFunnels[key] = FunnelState(
      funnelName: funnelName,
      userId: userId,
      steps: steps,
      currentStepIndex: 0,
      startedAt: DateTime.now(),
    );

    trackEvent(
      eventName: '${funnelName}_started',
      category: EventCategory.product,
      userId: userId,
      rawProperties: {
        'funnelName': funnelName,
        'step': steps.firstOrNull ?? '',
        'stepIndex': 0,
      },
    );
  }

  void progressFunnelStep({
    required String funnelName,
    required String userId,
    required String stepName,
  }) {
    final key = '$userId:$funnelName';
    final funnel = _activeFunnels[key];
    if (funnel == null) return;

    final nextIndex = funnel.steps.indexOf(stepName);
    if (nextIndex < 0) return;

    _activeFunnels[key] = funnel.copyWith(currentStepIndex: nextIndex);

    trackEvent(
      eventName: '${funnelName}_step',
      category: EventCategory.product,
      userId: userId,
      rawProperties: {
        'funnelName': funnelName,
        'step': stepName,
        'stepIndex': nextIndex,
      },
    );

    // If reached last step, complete funnel
    if (nextIndex == funnel.steps.length - 1) {
      completeFunnel(funnelName: funnelName, userId: userId);
    }
  }

  void completeFunnel({required String funnelName, required String userId}) {
    final key = '$userId:$funnelName';
    final funnel = _activeFunnels.remove(key);
    if (funnel == null) return;

    final durationMs = DateTime.now().difference(funnel.startedAt).inMilliseconds;
    trackEvent(
      eventName: '${funnelName}_completed',
      category: EventCategory.product,
      userId: userId,
      rawProperties: {
        'funnelName': funnelName,
        'durationMs': durationMs,
      },
    );
  }

  void abandonFunnel({
    required String funnelName,
    required String userId,
    String? reason,
  }) {
    final key = '$userId:$funnelName';
    final funnel = _activeFunnels.remove(key);
    if (funnel == null) return;

    final durationMs = DateTime.now().difference(funnel.startedAt).inMilliseconds;
    trackEvent(
      eventName: '${funnelName}_abandoned',
      category: EventCategory.product,
      userId: userId,
      rawProperties: {
        'funnelName': funnelName,
        'lastStep': funnel.steps[funnel.currentStepIndex],
        'lastStepIndex': funnel.currentStepIndex,
        'durationMs': durationMs,
        'reason': reason ?? 'unknown',
      },
    );
  }

  // ===========================================================================
  // ANALYTICS-010 & ANALYTICS-011: Stable experiment assignment & conflict protection
  // ===========================================================================
  void registerExperiment(ExperimentDefinition experiment) {
    _experimentRegistry[experiment.experimentId] = experiment;
  }

  /// Stably computes experiment variant using SHA-256 hash modulo 100 (ANALYTICS-010).
  String getAssignedVariant({
    required String experimentId,
    required String userId,
  }) {
    final exp = _experimentRegistry[experimentId];
    if (exp == null || !exp.isEnabled || exp.variants.isEmpty) {
      return 'control';
    }

    // Deterministic hashing
    final hashInput = utf8.encode('$experimentId:$userId');
    final digest = sha256.convert(hashInput);
    // Take first 4 bytes as unsigned int
    final bytes = digest.bytes;
    final int value = (bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3];
    final bucket = value.abs() % 100; // 0..99

    int cumulative = 0;
    for (int i = 0; i < exp.variants.length; i++) {
      cumulative += exp.weights[i];
      if (bucket < cumulative) {
        return exp.variants[i];
      }
    }

    return exp.variants.first;
  }

  /// Logs experiment exposure only once upon actual UI interaction/exposure (ANALYTICS-011).
  bool recordExposure({
    required String experimentId,
    required String userId,
  }) {
    final exp = _experimentRegistry[experimentId];
    if (exp == null || !exp.isEnabled) return false;

    // Check mutually exclusive conflict protection (ANALYTICS-011)
    for (final conflictId in exp.mutuallyExclusiveWith) {
      final conflictExposureKey = '$conflictId:$userId';
      if (_recordedExposures.contains(conflictExposureKey)) {
        AppLogger.warn(_tag, 'Experiment conflict: User $userId is already exposed to conflicting experiment $conflictId');
        return false;
      }
    }

    final exposureKey = '$experimentId:$userId';
    if (_recordedExposures.contains(exposureKey)) {
      return false; // Already exposed, do not fire duplicate exposure event
    }

    _recordedExposures.add(exposureKey);
    final variant = getAssignedVariant(experimentId: experimentId, userId: userId);

    trackEvent(
      eventName: 'experiment_exposure',
      category: EventCategory.product,
      userId: userId,
      rawProperties: {
        'experimentId': experimentId,
        'variant': variant,
      },
    );

    return true;
  }

  // ===========================================================================
  // ANALYTICS-014: Dashboard auditing against schema definitions
  // ===========================================================================
  List<String> auditDashboardQueries(
      Map<String, List<String>> dashboardQueries) {
    final auditIssues = <String>[];

    dashboardQueries.forEach((queryName, referencedFields) {
      final eventSchema = _schemaRegistry[queryName];
      if (eventSchema == null) {
        auditIssues.add('Dashboard references unregistered event: "$queryName"');
      } else {
        for (final field in referencedFields) {
          final isKnown = eventSchema.requiredProperties.contains(field) ||
              eventSchema.optionalProperties.contains(field);
          if (!isKnown) {
            auditIssues.add('Dashboard query "$queryName" references undeclared property: "$field"');
          }
        }
      }
    });

    return auditIssues;
  }

  // ===========================================================================
  // ANALYTICS-015: Role-based data access controls for exports
  // ===========================================================================
  List<Map<String, dynamic>> exportEventData({
    required AnalyticsRole role,
    EventCategory category = EventCategory.product,
  }) {
    final source = category == EventCategory.product
        ? _productEvents
        : category == EventCategory.diagnostic
            ? _diagnosticEvents
            : _crashEvents;

    return source.map((event) {
      final data = event.toJson();
      if (role == AnalyticsRole.viewer || role == AnalyticsRole.analyst) {
        // Mask user ID for non-admin exports
        if (data['userId'] != null) {
          data['userId'] = 'anon_${sha256.convert(utf8.encode(data['userId'] as String)).toString().substring(0, 10)}';
        }
      }
      return data;
    }).toList();
  }
}
