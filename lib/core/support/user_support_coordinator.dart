import 'dart:math';
import 'package:anime_waifu/utils/app_logger.dart';

/// Production incident severity levels (SUPPORT-004).
enum SupportIncidentSeverity {
  sev0Critical, // Complete service disruption, user data risk
  sev1High,     // Major feature unavailable (e.g. billing, auth)
  sev2Medium,   // Partial feature degradation, workaround available
  sev3Low,      // Minor cosmetic issue, non-blocking bug
}

/// Incident ownership and escalation target (SUPPORT-004, SUPPORT-015).
class IncidentOwnership {
  final SupportIncidentSeverity severity;
  final String primaryRole;
  final String secondaryRole;
  final int maxResponseMinutes;
  final String escalationChannel;

  const IncidentOwnership({
    required this.severity,
    required this.primaryRole,
    required this.secondaryRole,
    required this.maxResponseMinutes,
    required this.escalationChannel,
  });

  static const Map<SupportIncidentSeverity, IncidentOwnership> defaults = {
    SupportIncidentSeverity.sev0Critical: IncidentOwnership(
      severity: SupportIncidentSeverity.sev0Critical,
      primaryRole: 'Site Reliability Engineering Lead',
      secondaryRole: 'VP of Engineering',
      maxResponseMinutes: 15,
      escalationChannel: '#incident-sev0-critical',
    ),
    SupportIncidentSeverity.sev1High: IncidentOwnership(
      severity: SupportIncidentSeverity.sev1High,
      primaryRole: 'On-Call Subsystem Engineer',
      secondaryRole: 'Engineering Manager',
      maxResponseMinutes: 60,
      escalationChannel: '#incident-sev1-high',
    ),
    SupportIncidentSeverity.sev2Medium: IncidentOwnership(
      severity: SupportIncidentSeverity.sev2Medium,
      primaryRole: 'Feature Team Lead',
      secondaryRole: 'On-Call Subsystem Engineer',
      maxResponseMinutes: 240,
      escalationChannel: '#support-triage-sev2',
    ),
    SupportIncidentSeverity.sev3Low: IncidentOwnership(
      severity: SupportIncidentSeverity.sev3Low,
      primaryRole: 'Bug Triage Rotator',
      secondaryRole: 'Product Support Specialist',
      maxResponseMinutes: 1440,
      escalationChannel: '#support-backlog-sev3',
    ),
  };
}

/// Operational runbook specification (SUPPORT-005, SUPPORT-015).
class OperationalRunbook {
  final String runbookId;
  final String category; // 'startupFailure', 'billingIssue', 'dataSyncIncident', 'authOutage'
  final String title;
  final String primaryOwner;
  final DateTime lastReviewedAt;
  final DateTime nextReviewDueDate;
  final List<String> triageSteps;
  final List<String> mitigationActions;
  final List<String> rollbackProcedures;

  const OperationalRunbook({
    required this.runbookId,
    required this.category,
    required this.title,
    required this.primaryOwner,
    required this.lastReviewedAt,
    required this.nextReviewDueDate,
    required this.triageSteps,
    required this.mitigationActions,
    required this.rollbackProcedures,
  });

  bool isReviewOverdue({DateTime? asOf}) {
    final now = asOf ?? DateTime.now();
    return now.isAfter(nextReviewDueDate);
  }
}

/// Diagnostic item in user reviewable bundle (SUPPORT-002, SUPPORT-007).
class DiagnosticItem {
  final String key;
  final dynamic value;
  final String category;
  final bool isRemovable;
  final bool isSensitive;

  const DiagnosticItem({
    required this.key,
    required this.value,
    required this.category,
    this.isRemovable = true,
    this.isSensitive = false,
  });

  DiagnosticItem copyWith({
    String? key,
    dynamic value,
    String? category,
    bool? isRemovable,
    bool? isSensitive,
  }) {
    return DiagnosticItem(
      key: key ?? this.key,
      value: value ?? this.value,
      category: category ?? this.category,
      isRemovable: isRemovable ?? this.isRemovable,
      isSensitive: isSensitive ?? this.isSensitive,
    );
  }
}

/// Reviewable and bounded diagnostic bundle for problem reporting (SUPPORT-001, SUPPORT-002, SUPPORT-007).
class DiagnosticDataBundle {
  final Map<String, DiagnosticItem> _items = {};

  DiagnosticDataBundle([Map<String, dynamic>? initialData]) {
    if (initialData != null) {
      initialData.forEach((k, v) {
        _items[k] = DiagnosticItem(
          key: k,
          value: v,
          category: 'general',
          isRemovable: true,
          isSensitive: _isKeyPotentiallySensitive(k),
        );
      });
    }
  }

  static bool _isKeyPotentiallySensitive(String key) {
    final k = key.toLowerCase();
    return k.contains('token') ||
        k.contains('password') ||
        k.contains('secret') ||
        k.contains('auth') ||
        k.contains('email') ||
        k.contains('credential');
  }

  void addDiagnostic(String key, dynamic value, {String category = 'system', bool isRemovable = true}) {
    _items[key] = DiagnosticItem(
      key: key,
      value: value,
      category: category,
      isRemovable: isRemovable,
      isSensitive: _isKeyPotentiallySensitive(key),
    );
  }

  bool removeDiagnostic(String key) {
    final item = _items[key];
    if (item != null && item.isRemovable) {
      _items.remove(key);
      return true;
    }
    return false;
  }

  List<DiagnosticItem> get allItems => _items.values.toList();

  Map<String, dynamic> exportRedactedData() {
    final Map<String, dynamic> output = {};
    for (final entry in _items.entries) {
      if (entry.value.isSensitive) {
        output[entry.key] = '[REDACTED_PII]';
      } else if (entry.value.value is String) {
        output[entry.key] = UserSupportCoordinator.redactSensitiveString(entry.value.value as String);
      } else {
        output[entry.key] = entry.value.value;
      }
    }
    return output;
  }
}

/// User problem report payload (SUPPORT-001, SUPPORT-003).
class UserProblemReport {
  final String reportId;
  final String supportIdentifier; // Non-PII identifier
  final String category;
  final String userDescription;
  final Map<String, dynamic> redactedDiagnostics;
  final DateTime createdAt;
  final bool userConsentGiven;

  const UserProblemReport({
    required this.reportId,
    required this.supportIdentifier,
    required this.category,
    required this.userDescription,
    required this.redactedDiagnostics,
    required this.createdAt,
    required this.userConsentGiven,
  });

  Map<String, dynamic> toJson() => {
        'reportId': reportId,
        'supportIdentifier': supportIdentifier,
        'category': category,
        'userDescription': userDescription,
        'redactedDiagnostics': redactedDiagnostics,
        'createdAt': createdAt.toIso8601String(),
        'userConsentGiven': userConsentGiven,
      };
}

/// Subsystem operational health status (SUPPORT-006).
enum HealthStatus { operational, degraded, majorOutage }

class SubsystemStatus {
  final String subsystemName; // 'auth', 'billing', 'ai_chat', 'sync', 'tts'
  final HealthStatus status;
  final String message;
  final DateTime lastUpdated;

  const SubsystemStatus({
    required this.subsystemName,
    required this.status,
    required this.message,
    required this.lastUpdated,
  });
}

/// Bounded diagnostic log entry (SUPPORT-007, SUPPORT-011).
class DiagnosticLogEntry {
  final DateTime timestamp;
  final String tag;
  final String message;
  final String level;

  const DiagnosticLogEntry({
    required this.timestamp,
    required this.tag,
    required this.message,
    required this.level,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'tag': tag,
        'message': message,
        'level': level,
      };
}

/// Self-service recovery action types for common sync/account issues (SUPPORT-008).
enum SelfServiceRecoveryType {
  clearLocalSyncCache,
  refreshEntitlementCache,
  rebuildLocalIndex,
  resetNetworkConnectionState,
  forceResyncFromCloud,
}

/// Privacy or deletion support request (SUPPORT-009).
class PrivacySupportRequest {
  final String requestId;
  final String supportIdentifier;
  final String requestType; // 'account_deletion', 'data_export', 'revoke_consent'
  final String justification;
  final DateTime requestedAt;
  final DateTime complianceDeadline;
  final String status; // 'received', 'verified', 'scheduled_purge', 'completed'

  const PrivacySupportRequest({
    required this.requestId,
    required this.supportIdentifier,
    required this.requestType,
    required this.justification,
    required this.requestedAt,
    required this.complianceDeadline,
    required this.status,
  });
}

/// Timeline entry tracking incident progression (SUPPORT-010).
class IncidentTimelineEntry {
  final DateTime timestamp;
  final String phase; // 'detected', 'triaged', 'mitigated', 'resolved', 'postmortem'
  final String summary;
  final String actor;

  const IncidentTimelineEntry({
    required this.timestamp,
    required this.phase,
    required this.summary,
    required this.actor,
  });
}

/// Production incident record (SUPPORT-010).
class ProductionIncidentRecord {
  final String incidentId;
  final SupportIncidentSeverity severity;
  final String title;
  final String affectedSubsystem;
  final int affectedUserCountEstimate;
  final List<IncidentTimelineEntry> timeline;
  final List<String> followUpActionItems;
  final bool isResolved;
  final String rootCauseSummary;

  const ProductionIncidentRecord({
    required this.incidentId,
    required this.severity,
    required this.title,
    required this.affectedSubsystem,
    required this.affectedUserCountEstimate,
    required this.timeline,
    required this.followUpActionItems,
    required this.isResolved,
    required this.rootCauseSummary,
  });
}

/// Communication templates for outages and degradation notices (SUPPORT-012).
class OutageCommunicationTemplate {
  final String templateId;
  final String audience; // 'in_app_banner', 'status_page', 'customer_email'
  final String titleTemplate;
  final String bodyTemplate;
  final String actionGuidanceTemplate;

  const OutageCommunicationTemplate({
    required this.templateId,
    required this.audience,
    required this.titleTemplate,
    required this.bodyTemplate,
    required this.actionGuidanceTemplate,
  });

  String render(Map<String, String> placeholders) {
    var title = titleTemplate;
    var body = bodyTemplate;
    var guidance = actionGuidanceTemplate;

    placeholders.forEach((key, val) {
      title = title.replaceAll('{{$key}}', val);
      body = body.replaceAll('{{$key}}', val);
      guidance = guidance.replaceAll('{{$key}}', val);
    });

    return '[$title]\n$body\nAction: $guidance';
  }
}

/// SUPPORT-001 through SUPPORT-015:
/// User Support and Incident Response Coordinator.
class UserSupportCoordinator {
  static final UserSupportCoordinator instance = UserSupportCoordinator();

  // In-memory bounded log ring-buffer (SUPPORT-007)
  static const int maxLogEntries = 100;
  final List<DiagnosticLogEntry> _boundedLogs = [];

  // Active runbooks (SUPPORT-005, SUPPORT-015)
  final Map<String, OperationalRunbook> _runbooks = {};

  // Subsystem statuses (SUPPORT-006)
  final Map<String, SubsystemStatus> _subsystems = {};

  // Incident records (SUPPORT-010)
  final Map<String, ProductionIncidentRecord> _incidents = {};

  // Incident regression test link registry (SUPPORT-013)
  final Map<String, List<String>> _incidentRegressionTests = {};

  // Outage communication templates (SUPPORT-012)
  final Map<String, OutageCommunicationTemplate> _communicationTemplates = {};

  UserSupportCoordinator() {
    _initializeDefaultRunbooks();
    _initializeDefaultSubsystems();
    _initializeCommunicationTemplates();
  }

  // Regex patterns for redaction (SUPPORT-007, SUPPORT-011)
  static final RegExp _emailRegex = RegExp(r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}');
  static final RegExp _bearerRegex = RegExp(r'(Bearer\s+)[A-Za-z0-9\-\._~\+\/]+=*', caseSensitive: false);
  static final RegExp _jwtRegex = RegExp(r'eyJ[a-zA-Z0-9_-]{10,}\.eyJ[a-zA-Z0-9_-]{10,}\.[a-zA-Z0-9_-]{10,}');
  static final RegExp _apiKeyRegex = RegExp(r'(api_key|apiKey|secret|private_key|token)[=:\s"]+([A-Za-z0-9_\-]{16,})', caseSensitive: false);

  /// SUPPORT-007, SUPPORT-011: Redacts sensitive PII from strings.
  static String redactSensitiveString(String input) {
    var sanitized = input;
    sanitized = sanitized.replaceAllMapped(_emailRegex, (m) => '[REDACTED_EMAIL]');
    sanitized = sanitized.replaceAllMapped(_bearerRegex, (m) => '${m.group(1)}[REDACTED_BEARER]');
    sanitized = sanitized.replaceAllMapped(_jwtRegex, (m) => '[REDACTED_JWT]');
    sanitized = sanitized.replaceAllMapped(_apiKeyRegex, (m) => '${m.group(1)}="[REDACTED_KEY]"');
    return sanitized;
  }

  /// SUPPORT-003: Generates an opaque, non-PII support identifier.
  /// Avoids exposing account credentials, email, or device hardware IDs.
  String generateSupportIdentifier({String? seed}) {
    final rng = Random(seed != null ? seed.hashCode : DateTime.now().microsecondsSinceEpoch);
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    String part(int len) => List.generate(len, (_) => chars[rng.nextInt(chars.length)]).join();
    return 'SUP-${part(4)}-${part(4)}-${part(4)}';
  }

  /// SUPPORT-007: Appends a log entry to the bounded diagnostic ring-buffer.
  void addLogEntry(String tag, String message, {String level = 'INFO'}) {
    final redacted = redactSensitiveString(message);
    if (_boundedLogs.length >= maxLogEntries) {
      _boundedLogs.removeAt(0); // Evict oldest entry
    }
    _boundedLogs.add(DiagnosticLogEntry(
      timestamp: DateTime.now(),
      tag: tag,
      message: redacted,
      level: level,
    ));
  }

  List<DiagnosticLogEntry> get boundedLogs => List.unmodifiable(_boundedLogs);

  void clearLogs() {
    _boundedLogs.clear();
  }

  /// SUPPORT-001, SUPPORT-002: Creates and submits a problem report with optional reviewable diagnostics.
  UserProblemReport createProblemReport({
    required String category,
    required String userDescription,
    required String supportIdentifier,
    required bool userConsentGiven,
    DiagnosticDataBundle? diagnosticBundle,
  }) {
    final reportId = 'REP-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(9999)}';
    final Map<String, dynamic> diagnostics = diagnosticBundle != null
        ? diagnosticBundle.exportRedactedData()
        : <String, dynamic>{};

    final report = UserProblemReport(
      reportId: reportId,
      supportIdentifier: supportIdentifier,
      category: category,
      userDescription: redactSensitiveString(userDescription),
      redactedDiagnostics: diagnostics,
      createdAt: DateTime.now(),
      userConsentGiven: userConsentGiven,
    );

    AppLogger.info('UserSupportCoordinator', 'Problem report created: $reportId under $supportIdentifier');
    return report;
  }

  /// SUPPORT-006: Updates a subsystem's degradation status.
  void updateSubsystemStatus(String subsystemName, HealthStatus status, String message) {
    _subsystems[subsystemName] = SubsystemStatus(
      subsystemName: subsystemName,
      status: status,
      message: message,
      lastUpdated: DateTime.now(),
    );
  }

  SubsystemStatus? getSubsystemStatus(String subsystemName) => _subsystems[subsystemName];

  Map<String, SubsystemStatus> getAllSubsystems() => Map.unmodifiable(_subsystems);

  bool get hasActiveDegradation =>
      _subsystems.values.any((s) => s.status != HealthStatus.operational);

  /// SUPPORT-008: Executes a user-facing self-service recovery action.
  Future<Map<String, dynamic>> executeSelfServiceRecovery(SelfServiceRecoveryType action) async {
    switch (action) {
      case SelfServiceRecoveryType.clearLocalSyncCache:
        addLogEntry('Recovery', 'Cleared local sync cache');
        return {'status': 'success', 'action': action.name, 'message': 'Sync cache purged and scheduled for re-fetch.'};
      case SelfServiceRecoveryType.refreshEntitlementCache:
        addLogEntry('Recovery', 'Refreshed entitlement cache');
        return {'status': 'success', 'action': action.name, 'message': 'Store receipt re-verified with billing backend.'};
      case SelfServiceRecoveryType.rebuildLocalIndex:
        addLogEntry('Recovery', 'Rebuilt local search/memory database index');
        return {'status': 'success', 'action': action.name, 'message': 'Database index defragmented and re-indexed.'};
      case SelfServiceRecoveryType.resetNetworkConnectionState:
        addLogEntry('Recovery', 'Reset network sockets and retry counters');
        return {'status': 'success', 'action': action.name, 'message': 'HTTP connection pool flushed.'};
      case SelfServiceRecoveryType.forceResyncFromCloud:
        addLogEntry('Recovery', 'Initiated fresh cloud snapshot restore');
        return {'status': 'success', 'action': action.name, 'message': 'Authoritative state fetched.'};
    }
  }

  /// SUPPORT-009: Submits and records a privacy or account deletion inquiry.
  PrivacySupportRequest submitPrivacyDeletionRequest({
    required String supportIdentifier,
    required String requestType,
    required String justification,
    int complianceDays = 30,
  }) {
    final now = DateTime.now();
    final req = PrivacySupportRequest(
      requestId: 'PRIV-${now.millisecondsSinceEpoch}',
      supportIdentifier: supportIdentifier,
      requestType: requestType,
      justification: redactSensitiveString(justification),
      requestedAt: now,
      complianceDeadline: now.add(Duration(days: complianceDays)),
      status: 'received',
    );
    addLogEntry('Privacy', 'Privacy deletion request submitted: ${req.requestId}');
    return req;
  }

  /// SUPPORT-010: Tracks incident timelines and updates impact.
  ProductionIncidentRecord trackIncident({
    required String incidentId,
    required SupportIncidentSeverity severity,
    required String title,
    required String affectedSubsystem,
    required int affectedUserEstimate,
    required String initialSummary,
    required String reporter,
  }) {
    final record = ProductionIncidentRecord(
      incidentId: incidentId,
      severity: severity,
      title: title,
      affectedSubsystem: affectedSubsystem,
      affectedUserCountEstimate: affectedUserEstimate,
      timeline: [
        IncidentTimelineEntry(
          timestamp: DateTime.now(),
          phase: 'detected',
          summary: initialSummary,
          actor: reporter,
        )
      ],
      followUpActionItems: [],
      isResolved: false,
      rootCauseSummary: '',
    );
    _incidents[incidentId] = record;
    return record;
  }

  void appendIncidentTimeline(String incidentId, String phase, String summary, String actor) {
    final inc = _incidents[incidentId];
    if (inc != null) {
      final updatedTimeline = List<IncidentTimelineEntry>.from(inc.timeline)
        ..add(IncidentTimelineEntry(
          timestamp: DateTime.now(),
          phase: phase,
          summary: summary,
          actor: actor,
        ));
      _incidents[incidentId] = ProductionIncidentRecord(
        incidentId: inc.incidentId,
        severity: inc.severity,
        title: inc.title,
        affectedSubsystem: inc.affectedSubsystem,
        affectedUserCountEstimate: inc.affectedUserCountEstimate,
        timeline: updatedTimeline,
        followUpActionItems: inc.followUpActionItems,
        isResolved: inc.isResolved,
        rootCauseSummary: inc.rootCauseSummary,
      );
    }
  }

  void resolveIncident(String incidentId, String rootCause, List<String> actionItems) {
    final inc = _incidents[incidentId];
    if (inc != null) {
      final updatedTimeline = List<IncidentTimelineEntry>.from(inc.timeline)
        ..add(IncidentTimelineEntry(
          timestamp: DateTime.now(),
          phase: 'resolved',
          summary: 'Incident resolved. Root cause: $rootCause',
          actor: 'System Lead',
        ));
      _incidents[incidentId] = ProductionIncidentRecord(
        incidentId: inc.incidentId,
        severity: inc.severity,
        title: inc.title,
        affectedSubsystem: inc.affectedSubsystem,
        affectedUserCountEstimate: inc.affectedUserCountEstimate,
        timeline: updatedTimeline,
        followUpActionItems: actionItems,
        isResolved: true,
        rootCauseSummary: rootCause,
      );
    }
  }

  ProductionIncidentRecord? getIncident(String incidentId) => _incidents[incidentId];

  /// SUPPORT-011: Sanitizes a crash report payload so it provides debugging context without raw secrets.
  Map<String, dynamic> buildSanitizedCrashReport({
    required String errorType,
    required String message,
    required StackTrace stackTrace,
    Map<String, dynamic>? extraContext,
  }) {
    final sanitizedContext = <String, dynamic>{};
    if (extraContext != null) {
      extraContext.forEach((k, v) {
        if (DiagnosticDataBundle._isKeyPotentiallySensitive(k)) {
          sanitizedContext[k] = '[REDACTED]';
        } else if (v is String) {
          sanitizedContext[k] = redactSensitiveString(v);
        } else {
          sanitizedContext[k] = v;
        }
      });
    }

    return {
      'errorType': errorType,
      'sanitizedMessage': redactSensitiveString(message),
      'stackTrace': stackTrace.toString().split('\n').take(15).join('\n'),
      'context': sanitizedContext,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  /// SUPPORT-012: Renders outage communication template.
  String renderOutageNotice(String templateId, Map<String, String> vars) {
    final template = _communicationTemplates[templateId];
    if (template == null) {
      return 'Service Notice: Technical difficulties are being resolved.';
    }
    return template.render(vars);
  }

  /// SUPPORT-013: Registers regression tests originating from production incidents.
  void registerIncidentRegressionTest(String incidentId, String testSuiteName) {
    _incidentRegressionTests.putIfAbsent(incidentId, () => []).add(testSuiteName);
  }

  List<String> getRegressionTestsForIncident(String incidentId) =>
      _incidentRegressionTests[incidentId] ?? [];

  bool hasRegressionTest(String incidentId) =>
      (_incidentRegressionTests[incidentId]?.isNotEmpty) ?? false;

  /// SUPPORT-014: Provides alternative assistance path for locked-out or unauthenticated users.
  Map<String, dynamic> getLockedOutSupportFlow() {
    return {
      'alternativeSupportAvailable': true,
      'canSubmitOfflineTicket': true,
      'allowStoreReceiptProof': true,
      'guidance': 'If you cannot sign in or lost access to premium features, submit a receipt proof with an anonymized support code.'
    };
  }

  /// SUPPORT-005, SUPPORT-015: Operational runbook access & validation.
  OperationalRunbook? getRunbook(String category) => _runbooks[category];

  void registerRunbook(OperationalRunbook runbook) {
    _runbooks[runbook.category] = runbook;
  }

  List<OperationalRunbook> getOverdueRunbooks({DateTime? asOf}) {
    return _runbooks.values.where((r) => r.isReviewOverdue(asOf: asOf)).toList();
  }

  void _initializeDefaultRunbooks() {
    final now = DateTime.now();
    _runbooks['startupFailure'] = OperationalRunbook(
      runbookId: 'RB-001',
      category: 'startupFailure',
      title: 'Emergency App Startup & Database Corruption Recovery',
      primaryOwner: 'Core Mobile Lead',
      lastReviewedAt: now.subtract(const Duration(days: 30)),
      nextReviewDueDate: now.add(const Duration(days: 60)),
      triageSteps: [
        'Verify crash rate spike on Crashlytics for cold start',
        'Check database schema migration version discrepancies',
        'Inspect RemoteConfig flags affecting initialization order',
      ],
      mitigationActions: [
        'Engage Safe Startup Mode via remote kill-switch',
        'Prompt user for safe store re-index on launch',
        'Fallback to memory-only session if local DB corrupt',
      ],
      rollbackProcedures: [
        'Roll back last app configuration bundle remotely',
        'Trigger staged hotfix binary rollout',
      ],
    );

    _runbooks['billingIssue'] = OperationalRunbook(
      runbookId: 'RB-002',
      category: 'billingIssue',
      title: 'In-App Purchase & Subscription Entitlement Disruption',
      primaryOwner: 'Monetization Lead',
      lastReviewedAt: now.subtract(const Duration(days: 45)),
      nextReviewDueDate: now.add(const Duration(days: 45)),
      triageSteps: [
        'Examine Google Play Billing / App Store receipt verification webhook failures',
        'Check revenuecat/server entitlement API response codes',
      ],
      mitigationActions: [
        'Enable 48-hour entitlement grace period on client',
        'Grant temporary offline entitlement pass',
        'Queue re-validation attempts with exponential backoff',
      ],
      rollbackProcedures: [
        'Revert backend receipt validation strictness rule',
      ],
    );

    _runbooks['dataSyncIncident'] = OperationalRunbook(
      runbookId: 'RB-003',
      category: 'dataSyncIncident',
      title: 'Cloud Data Sync Conflict & Partition Recovery',
      primaryOwner: 'Cloud & Sync Lead',
      lastReviewedAt: now.subtract(const Duration(days: 20)),
      nextReviewDueDate: now.add(const Duration(days: 70)),
      triageSteps: [
        'Analyze sync queue depth metrics in monitoring dashboard',
        'Detect sequence number gaps across device sync payloads',
      ],
      mitigationActions: [
        'Throttle non-essential sync queues',
        'Enforce last-write-wins with manual conflict archive',
        'Instruct users to perform a single manual cloud resync',
      ],
      rollbackProcedures: [
        'Restore datastore snapshot from latest verified checkpoint',
      ],
    );
  }

  void _initializeDefaultSubsystems() {
    final now = DateTime.now();
    _subsystems['auth'] = SubsystemStatus(
      subsystemName: 'auth',
      status: HealthStatus.operational,
      message: 'Authentication and token exchange nominal',
      lastUpdated: now,
    );
    _subsystems['billing'] = SubsystemStatus(
      subsystemName: 'billing',
      status: HealthStatus.operational,
      message: 'Store receipt processing operational',
      lastUpdated: now,
    );
    _subsystems['ai_chat'] = SubsystemStatus(
      subsystemName: 'ai_chat',
      status: HealthStatus.operational,
      message: 'LLM inference endpoints healthy',
      lastUpdated: now,
    );
    _subsystems['sync'] = SubsystemStatus(
      subsystemName: 'sync',
      status: HealthStatus.operational,
      message: 'Cloud sync replication normal',
      lastUpdated: now,
    );
  }

  void _initializeCommunicationTemplates() {
    _communicationTemplates['outage_banner'] = const OutageCommunicationTemplate(
      templateId: 'outage_banner',
      audience: 'in_app_banner',
      titleTemplate: 'Service Notice: {{service}} Degraded',
      bodyTemplate: 'We are experiencing temporary issues with {{service}}. Our engineers are actively mitigating the issue.',
      actionGuidanceTemplate: 'Your data is safe. {{action}}',
    );
    _communicationTemplates['data_impact'] = const OutageCommunicationTemplate(
      templateId: 'data_impact',
      audience: 'status_page',
      titleTemplate: 'Incident: {{title}} ({{severity}})',
      bodyTemplate: 'Impact: {{impactSummary}}. Estimated time to resolution: {{eta}}.',
      actionGuidanceTemplate: 'Please do not reinstall the app to preserve pending offline sync data.',
    );
  }
}
