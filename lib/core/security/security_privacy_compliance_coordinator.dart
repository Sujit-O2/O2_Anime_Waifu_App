// Security, Privacy, and Compliance Coordinator (SEC-001 through SEC-020).
//
// Unifies secret auditing, local storage encryption, cloud sync least privilege,
// consent management, privacy guards, log scrubbing, UGC sanitization, token security,
// integration scopes, permission degradation, user data purge, retention compliance,
// webview auditing, environment trust, deep link validation, privacy defaults,
// cross-device sync security, background boundaries, observability, and AI sharing safeguards.

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:anime_waifu/core/sanitize/text_sanitizer.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/pii_sanitizer.dart';

// ============================================================================
// SEC-001: Secret Audit and Handling
// ============================================================================

enum SecretSeverity { low, medium, high, critical }

class SecretVulnerability {
  final String id;
  final String keyOrPath;
  final SecretSeverity severity;
  final String description;
  final String recommendation;

  const SecretVulnerability({
    required this.id,
    required this.keyOrPath,
    required this.severity,
    required this.description,
    required this.recommendation,
  });

  @override
  String toString() =>
      '[$id][${severity.name.toUpperCase()}] $keyOrPath: $description';
}

class SecretAuditReport {
  final List<SecretVulnerability> vulnerabilities;
  final DateTime auditedAt;
  final bool isClean;
  final SecretSeverity overallSeverity;

  const SecretAuditReport({
    required this.vulnerabilities,
    required this.auditedAt,
    required this.isClean,
    required this.overallSeverity,
  });
}

class SecretVaultAuditor {
  const SecretVaultAuditor();

  static const Set<String> _forbiddenAssetNames = {
    '.env',
    'assets/.env',
    'secrets.json',
    'service_account.json',
    'credentials.plist',
  };

  static const Set<String> _sensitiveKeyPatterns = {
    'api_key',
    'apikey',
    'token',
    'secret',
    'password',
    'pin',
    'app_lock_pin',
    'groq_api_key',
    'brevo_api_key',
    'openweather_api_key',
    'dev_api_key_override',
    'oauth_secret',
  };

  static final RegExp _rawApiKeyRegex = RegExp(
    r'(sk-[a-zA-Z0-9_\-]{20,}|gsk_[a-zA-Z0-9_\-]{20,}|AIza[a-zA-Z0-9_\-]{20,}|xkeysib-[a-zA-Z0-9_\-]{20,})',
  );

  SecretAuditReport auditSecrets({
    Map<String, dynamic>? unencryptedPreferences,
    Map<String, String>? secureStorageEntries,
    List<String>? bundledAssets,
    DateTime? now,
  }) {
    final issues = <SecretVulnerability>[];
    final timestamp = now ?? DateTime.now();

    // 1. Audit bundled assets
    if (bundledAssets != null) {
      for (final asset in bundledAssets) {
        final normalized = asset.trim().toLowerCase();
        final baseName = normalized.split('/').last;
        if (_forbiddenAssetNames.contains(normalized) ||
            _forbiddenAssetNames.contains(baseName) ||
            normalized.endsWith('/.env') ||
            normalized.endsWith('.key')) {
          issues.add(
            SecretVulnerability(
              id: 'SEC-001-ASSET',
              keyOrPath: asset,
              severity: SecretSeverity.critical,
              description: 'Forbidden secret/environment file detected in bundled assets.',
              recommendation: 'Remove from asset manifest and add to .gitignore.',
            ),
          );
        }
      }
    }

    // 2. Audit unencrypted preferences for raw keys or sensitive key names
    if (unencryptedPreferences != null) {
      for (final entry in unencryptedPreferences.entries) {
        final keyLower = entry.key.toLowerCase();
        final isSensitiveKey =
            _sensitiveKeyPatterns.any((pattern) => keyLower.contains(pattern));

        if (isSensitiveKey &&
            entry.value != null &&
            entry.value.toString().isNotEmpty) {
          issues.add(
            SecretVulnerability(
              id: 'SEC-001-PREF-KEY',
              keyOrPath: entry.key,
              severity: SecretSeverity.high,
              description: 'Sensitive credential key stored in unencrypted preferences.',
              recommendation: 'Migrate key value to FlutterSecureStorage.',
            ),
          );
        }

        if (entry.value is String) {
          final val = entry.value as String;
          if (_rawApiKeyRegex.hasMatch(val)) {
            issues.add(
              SecretVulnerability(
                id: 'SEC-001-RAW-KEY',
                keyOrPath: entry.key,
                severity: SecretSeverity.critical,
                description: 'Raw API key pattern detected in unencrypted preferences.',
                recommendation: 'Store API key exclusively in hardware-backed secure storage.',
              ),
            );
          }
        }
      }
    }

    // 3. Audit secure storage for compromised/dummy credentials
    if (secureStorageEntries != null) {
      for (final entry in secureStorageEntries.entries) {
        final val = entry.value.trim().toLowerCase();
        if (val == 'test_secret' ||
            val == '123456' ||
            val == 'password' ||
            val == 'dummy') {
          issues.add(
            SecretVulnerability(
              id: 'SEC-001-WEAK-SECURE',
              keyOrPath: entry.key,
              severity: SecretSeverity.medium,
              description: 'Trivial or test secret detected in secure storage.',
              recommendation: 'Replace with cryptographically random or valid provider key.',
            ),
          );
        }
      }
    }

    SecretSeverity overall = SecretSeverity.low;
    for (final issue in issues) {
      if (issue.severity.index > overall.index) {
        overall = issue.severity;
      }
    }

    return SecretAuditReport(
      vulnerabilities: List.unmodifiable(issues),
      auditedAt: timestamp,
      isClean: issues.isEmpty,
      overallSeverity: overall,
    );
  }

  String maskSecret(String secret, {int prefixLength = 3, int suffixLength = 4}) {
    if (secret.isEmpty) return '';
    if (secret.length <= (prefixLength + suffixLength)) {
      return '*' * secret.length;
    }
    final prefix = secret.substring(0, prefixLength);
    final suffix = secret.substring(secret.length - suffixLength);
    return '$prefix...$suffix';
  }
}

// ============================================================================
// SEC-002: Local Storage PII & Preferences Encryption Review
// ============================================================================

enum SensitiveStorageCategory {
  pii,
  authenticationToken,
  securityPin,
  confidentialDiary,
  locationData,
}

class StorageSafetyFinding {
  final String key;
  final SensitiveStorageCategory category;
  final bool isEncrypted;
  final String recommendation;

  const StorageSafetyFinding({
    required this.key,
    required this.category,
    required this.isEncrypted,
    required this.recommendation,
  });
}

class StorageSafetyReport {
  final int totalScannedKeys;
  final List<StorageSafetyFinding> findings;
  final bool isCompliant;

  const StorageSafetyReport({
    required this.totalScannedKeys,
    required this.findings,
    required this.isCompliant,
  });
}

class LocalStorageEncryptionReviewer {
  const LocalStorageEncryptionReviewer();

  static const Map<String, SensitiveStorageCategory> _sensitiveRegistry = {
    'user_email': SensitiveStorageCategory.pii,
    'user_phone': SensitiveStorageCategory.pii,
    'display_name': SensitiveStorageCategory.pii,
    'real_name': SensitiveStorageCategory.pii,
    'auth_token': SensitiveStorageCategory.authenticationToken,
    'refresh_token': SensitiveStorageCategory.authenticationToken,
    'app_lock_pin': SensitiveStorageCategory.securityPin,
    'biometric_pin': SensitiveStorageCategory.securityPin,
    'companion_diary_secret': SensitiveStorageCategory.confidentialDiary,
    'confidential_note': SensitiveStorageCategory.confidentialDiary,
    'last_known_lat': SensitiveStorageCategory.locationData,
    'last_known_lng': SensitiveStorageCategory.locationData,
  };

  bool isEncryptedEnvelope(dynamic value) {
    if (value is! String) return false;
    return value.startsWith('enc:v1:');
  }

  StorageSafetyReport reviewStorage(Map<String, dynamic> storage) {
    final findings = <StorageSafetyFinding>[];

    for (final entry in storage.entries) {
      final key = entry.key;
      final category = _sensitiveRegistry[key];
      if (category != null) {
        final isEnc = isEncryptedEnvelope(entry.value);
        if (!isEnc) {
          findings.add(
            StorageSafetyFinding(
              key: key,
              category: category,
              isEncrypted: false,
              recommendation:
                  'Encrypt $key at rest or relocate to hardware-backed secure storage.',
            ),
          );
        }
      }
    }

    return StorageSafetyReport(
      totalScannedKeys: storage.length,
      findings: List.unmodifiable(findings),
      isCompliant: findings.isEmpty,
    );
  }

  String encryptPayload(String plaintext, {required String secretKey}) {
    final keyBytes = sha256.convert(utf8.encode(secretKey)).bytes;
    final key = enc.Key(Uint8List.fromList(keyBytes));
    final random = Random.secure();
    final ivBytes = Uint8List(16);
    for (int i = 0; i < 16; i++) {
      ivBytes[i] = random.nextInt(256);
    }
    final iv = enc.IV(ivBytes);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    final encrypted = encrypter.encrypt(plaintext, iv: iv);

    final ivB64 = base64Encode(iv.bytes);
    final cipherB64 = base64Encode(encrypted.bytes);
    return 'enc:v1:$ivB64:$cipherB64';
  }

  String decryptPayload(String envelope, {required String secretKey}) {
    if (!envelope.startsWith('enc:v1:')) {
      throw const FormatException('Invalid encrypted envelope format');
    }
    final parts = envelope.split(':');
    if (parts.length != 4) {
      throw const FormatException('Malformed encrypted envelope tokens');
    }
    final ivBytes = base64Decode(parts[2]);
    final cipherBytes = base64Decode(parts[3]);

    final keyBytes = sha256.convert(utf8.encode(secretKey)).bytes;
    final key = enc.Key(Uint8List.fromList(keyBytes));
    final iv = enc.IV(ivBytes);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    return encrypter.decrypt(enc.Encrypted(cipherBytes), iv: iv);
  }

  List<String> migrateSensitiveKeys({
    required Map<String, dynamic> sourcePlaintext,
    required Map<String, String> targetSecureStorage,
    required String encryptionKey,
  }) {
    final migrated = <String>[];
    for (final key in _sensitiveRegistry.keys) {
      if (sourcePlaintext.containsKey(key)) {
        final rawVal = sourcePlaintext[key]?.toString() ?? '';
        if (rawVal.isNotEmpty) {
          final sealedVal = encryptPayload(rawVal, secretKey: encryptionKey);
          targetSecureStorage[key] = sealedVal;
          migrated.add(key);
        }
      }
    }
    return migrated;
  }
}

// ============================================================================
// SEC-003: Cloud Sync and Sharing Least Privilege Access
// ============================================================================

enum CloudSyncScope {
  readOnly,
  syncPreferences,
  syncChatHistory,
  syncPersonas,
  fullBackup,
}

class SyncAuditResult {
  final bool isAuthorized;
  final List<String> scopeViolations;
  final List<String> strippedFields;
  final Map<String, dynamic> sanitizedPayload;

  const SyncAuditResult({
    required this.isAuthorized,
    required this.scopeViolations,
    required this.strippedFields,
    required this.sanitizedPayload,
  });
}

class CloudSyncLeastPrivilegeAuditor {
  const CloudSyncLeastPrivilegeAuditor();

  static const Set<String> forbiddenLocalFields = {
    'localCachePath',
    'deviceHardwareId',
    'biometricPinHash',
    'unsharedSecretNotes',
    'rawAuthTokens',
    'diagnosticCrashDump',
    'privateWaifuFlag',
    'appLockPin',
    'wifiMacAddress',
  };

  SyncAuditResult auditAndSanitizeSyncPayload(
    Map<String, dynamic> payload, {
    required Set<CloudSyncScope> grantedScopes,
  }) {
    final violations = <String>[];
    final stripped = <String>[];

    // Scope check: chat history requires syncChatHistory or fullBackup
    final containsChat = payload.containsKey('chatHistory') ||
        payload.containsKey('conversationMessages');
    if (containsChat &&
        !grantedScopes.contains(CloudSyncScope.syncChatHistory) &&
        !grantedScopes.contains(CloudSyncScope.fullBackup)) {
      violations.add('Unauthorized attempt to sync chat history without granted scope.');
    }

    // Read-only scope cannot push mutations
    final isMutation = payload['isMutation'] == true;
    if (isMutation &&
        grantedScopes.contains(CloudSyncScope.readOnly) &&
        grantedScopes.length == 1) {
      violations.add('Read-only sync scope cannot transmit write mutations.');
    }

    // Strip forbidden fields recursively
    final sanitized = _stripForbiddenFields(payload, stripped);

    final authorized = violations.isEmpty;
    return SyncAuditResult(
      isAuthorized: authorized,
      scopeViolations: List.unmodifiable(violations),
      strippedFields: List.unmodifiable(stripped),
      sanitizedPayload: authorized ? sanitized : const {},
    );
  }

  Map<String, dynamic> _stripForbiddenFields(
    Map<String, dynamic> input,
    List<String> stripped,
  ) {
    final out = <String, dynamic>{};
    for (final entry in input.entries) {
      if (forbiddenLocalFields.contains(entry.key)) {
        stripped.add(entry.key);
        continue;
      }
      if (entry.value is Map<String, dynamic>) {
        out[entry.key] = _stripForbiddenFields(
          entry.value as Map<String, dynamic>,
          stripped,
        );
      } else if (entry.value is List) {
        out[entry.key] = (entry.value as List).map((item) {
          if (item is Map<String, dynamic>) {
            return _stripForbiddenFields(item, stripped);
          }
          return item;
        }).toList();
      } else {
        out[entry.key] = entry.value;
      }
    }
    return out;
  }
}

// ============================================================================
// SEC-004: Consent and Privacy Notices Management
// ============================================================================

enum PrivacyConsentFeature {
  microphoneAccess,
  preciseLocation,
  analyticsTelemetry,
  crashReports,
  cloudSync,
  aiPersonalization,
  externalMediaLookup,
}

class ConsentRecord {
  final PrivacyConsentFeature feature;
  final bool isGranted;
  final DateTime timestamp;
  final int noticeVersion;

  const ConsentRecord({
    required this.feature,
    required this.isGranted,
    required this.timestamp,
    required this.noticeVersion,
  });

  Map<String, dynamic> toJson() => {
        'feature': feature.name,
        'isGranted': isGranted,
        'timestamp': timestamp.toIso8601String(),
        'noticeVersion': noticeVersion,
      };
}

class ConsentPrivacyManager {
  ConsentPrivacyManager({this.activeNoticeVersion = 2});

  final int activeNoticeVersion;
  final Map<PrivacyConsentFeature, ConsentRecord> _consents = {};

  void recordConsent(
    PrivacyConsentFeature feature, {
    required bool granted,
    int? noticeVersion,
    DateTime? timestamp,
  }) {
    _consents[feature] = ConsentRecord(
      feature: feature,
      isGranted: granted,
      timestamp: timestamp ?? DateTime.now(),
      noticeVersion: noticeVersion ?? activeNoticeVersion,
    );
  }

  void revokeConsent(PrivacyConsentFeature feature) {
    recordConsent(feature, granted: false);
  }

  bool isConsentValid(PrivacyConsentFeature feature) {
    final record = _consents[feature];
    if (record == null) return false;
    if (!record.isGranted) return false;
    // Consent expires if notice version is superseded
    return record.noticeVersion >= activeNoticeVersion;
  }

  ConsentRecord? getRecord(PrivacyConsentFeature feature) => _consents[feature];

  Map<String, dynamic> exportConsentReceipts() {
    return {
      'activeNoticeVersion': activeNoticeVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'consents': _consents.map(
        (k, v) => MapEntry(k.name, v.toJson()),
      ),
    };
  }
}

// ============================================================================
// SEC-005: Privacy Guard Checks Before Export / Share
// ============================================================================

class ExportGuardResult {
  final bool isAllowed;
  final List<String> blockedReasons;
  final Map<String, dynamic> sanitizedBundle;
  final int redactedFieldsCount;

  const ExportGuardResult({
    required this.isAllowed,
    required this.blockedReasons,
    required this.sanitizedBundle,
    required this.redactedFieldsCount,
  });
}

class DataExportPrivacyGuard {
  const DataExportPrivacyGuard();

  static const Set<String> _forbiddenExportKeys = {
    'auth_token',
    'bearer_token',
    'access_token',
    'api_key',
    'app_lock_pin',
    'user_password_hash',
    'master_crypto_seed',
  };

  ExportGuardResult guardExportPayload(
    Map<String, dynamic> rawExport, {
    bool redactPii = true,
    bool dropSoftDeleted = true,
  }) {
    final reasons = <String>[];
    int redactedCount = 0;

    // Check for critical raw secret leakage
    for (final key in _forbiddenExportKeys) {
      if (rawExport.containsKey(key) && rawExport[key] != null) {
        reasons.add('Export bundle contains unredacted master credential: $key');
      }
    }

    if (reasons.isNotEmpty) {
      return ExportGuardResult(
        isAllowed: false,
        blockedReasons: List.unmodifiable(reasons),
        sanitizedBundle: const {},
        redactedFieldsCount: 0,
      );
    }

    final sanitized = _sanitizeExportMap(
      rawExport,
      redactPii: redactPii,
      dropSoftDeleted: dropSoftDeleted,
      onRedact: () => redactedCount++,
    );

    return ExportGuardResult(
      isAllowed: true,
      blockedReasons: const [],
      sanitizedBundle: sanitized,
      redactedFieldsCount: redactedCount,
    );
  }

  Map<String, dynamic> _sanitizeExportMap(
    Map<String, dynamic> map, {
    required bool redactPii,
    required bool dropSoftDeleted,
    required void Function() onRedact,
  }) {
    final result = <String, dynamic>{};

    for (final entry in map.entries) {
      if (_forbiddenExportKeys.contains(entry.key)) {
        onRedact();
        continue;
      }

      if (dropSoftDeleted &&
          (entry.key == 'isDeleted' || entry.key == 'deleted') &&
          entry.value == true) {
        // Parent caller drops the entry
        continue;
      }

      if (entry.value is Map<String, dynamic>) {
        final sub = entry.value as Map<String, dynamic>;
        if (dropSoftDeleted && sub['isDeleted'] == true) {
          onRedact();
          continue;
        }
        result[entry.key] = _sanitizeExportMap(
          sub,
          redactPii: redactPii,
          dropSoftDeleted: dropSoftDeleted,
          onRedact: onRedact,
        );
      } else if (entry.value is List) {
        final list = entry.value as List;
        result[entry.key] = list
            .where((item) {
              if (dropSoftDeleted && item is Map<String, dynamic>) {
                return item['isDeleted'] != true;
              }
              return true;
            })
            .map((item) {
              if (item is Map<String, dynamic>) {
                return _sanitizeExportMap(
                  item,
                  redactPii: redactPii,
                  dropSoftDeleted: dropSoftDeleted,
                  onRedact: onRedact,
                );
              }
              if (item is String && redactPii) {
                final scrubbed = PiiSanitizer.sanitize(item);
                if (scrubbed != item) onRedact();
                return scrubbed;
              }
              return item;
            })
            .toList();
      } else if (entry.value is String && redactPii) {
        final val = entry.value as String;
        final scrubbed = PiiSanitizer.sanitize(val);
        if (scrubbed != val) {
          onRedact();
        }
        result[entry.key] = scrubbed;
      } else {
        result[entry.key] = entry.value;
      }
    }
    return result;
  }
}

// ============================================================================
// SEC-006: Log Exposure Review & Scrubbing
// ============================================================================

class LogLeakFinding {
  final int lineNumber;
  final String leakType;
  final String maskedSnippet;

  const LogLeakFinding({
    required this.lineNumber,
    required this.leakType,
    required this.maskedSnippet,
  });
}

class LogAuditReport {
  final int totalLines;
  final List<LogLeakFinding> findings;
  final bool isClean;

  const LogAuditReport({
    required this.totalLines,
    required this.findings,
    required this.isClean,
  });
}

class LogExposureReviewer {
  const LogExposureReviewer();

  static final RegExp _emailPattern = RegExp(
    r'[a-zA-Z0-9_.+-]+@[a-zA-Z0-9-]+\.[a-zA-Z0-9-.]+',
  );
  static final RegExp _jwtPattern = RegExp(
    r'eyJ[A-Za-z0-9_\-]{5,}\.[A-Za-z0-9_\-]{5,}\.[A-Za-z0-9_\-\.]{5,}',
  );
  static final RegExp _phonePattern = RegExp(
    r'\b(?:\+?\d{1,3}[-.\s]?)?\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}\b',
  );
  static final RegExp _geoCoordPattern = RegExp(
    r'\b-?\d{1,2}\.\d{4,},\s*-?\d{1,3}\.\d{4,}\b',
  );
  static final RegExp _keyValSecretPattern = RegExp(
    r'''\b(password|pin|passwd|secret)\b\s*[:=]\s*\S+''',
    caseSensitive: false,
  );

  String scrub(String message) {
    if (message.isEmpty) return message;
    var out = PiiSanitizer.sanitize(message);
    out = out.replaceAllMapped(
      _geoCoordPattern,
      (_) => '[REDACTED_COORDINATES]',
    );
    out = out.replaceAllMapped(
      _keyValSecretPattern,
      (m) => '${m.group(1)}: [REDACTED_SECRET]',
    );
    return out;
  }

  LogAuditReport auditLogs(List<String> logLines) {
    final findings = <LogLeakFinding>[];

    for (int i = 0; i < logLines.length; i++) {
      final line = logLines[i];
      final lineNo = i + 1;

      if (_jwtPattern.hasMatch(line)) {
        findings.add(
          LogLeakFinding(
            lineNumber: lineNo,
            leakType: 'JWT_TOKEN',
            maskedSnippet: 'eyJ...[TOKEN]',
          ),
        );
      }
      if (_emailPattern.hasMatch(line)) {
        findings.add(
          LogLeakFinding(
            lineNumber: lineNo,
            leakType: 'EMAIL_PII',
            maskedSnippet: 'user@***',
          ),
        );
      }
      if (_phonePattern.hasMatch(line)) {
        findings.add(
          LogLeakFinding(
            lineNumber: lineNo,
            leakType: 'PHONE_PII',
            maskedSnippet: '+1-***-***',
          ),
        );
      }
      if (_keyValSecretPattern.hasMatch(line)) {
        findings.add(
          LogLeakFinding(
            lineNumber: lineNo,
            leakType: 'SECRET_ASSIGNMENT',
            maskedSnippet: 'secret: ***',
          ),
        );
      }
    }

    return LogAuditReport(
      totalLines: logLines.length,
      findings: List.unmodifiable(findings),
      isClean: findings.isEmpty,
    );
  }
}

// ============================================================================
// SEC-007: Sanitization of User-Generated Text
// ============================================================================

class UgcSanitizationResult {
  final String originalText;
  final String sanitizedText;
  final int removedTagsCount;
  final bool hasNullBytes;
  final bool hasControlChars;
  final bool hasBidirectionalSpoofing;
  final bool hasPromptBreakout;

  const UgcSanitizationResult({
    required this.originalText,
    required this.sanitizedText,
    required this.removedTagsCount,
    required this.hasNullBytes,
    required this.hasControlChars,
    required this.hasBidirectionalSpoofing,
    required this.hasPromptBreakout,
  });
}

class UgcTextSanitizer {
  const UgcTextSanitizer();

  static final RegExp _tagPattern = RegExp(r'<[^>]*>', multiLine: true);
  static final RegExp _nullBytePattern = RegExp(r'\x00');
  static final RegExp _bidiPattern = RegExp(r'[\u202A-\u202E\u200E\u200F]');
  static final RegExp _dangerousProtocols = RegExp(
    r'(javascript|vbscript|data):',
    caseSensitive: false,
  );

  UgcSanitizationResult sanitize(
    String input, {
    int maxLength = 2000,
  }) {
    final hasNull = _nullBytePattern.hasMatch(input);
    final hasBidi = _bidiPattern.hasMatch(input);
    final tagMatches = _tagPattern.allMatches(input).length;
    final hasBreakout = input.contains('```') ||
        input.contains('"""') ||
        input.contains('---BEGIN SYSTEM PROMPT---');

    var cleaned = input.replaceAll(_nullBytePattern, '');
    cleaned = cleaned.replaceAll(_bidiPattern, '');
    cleaned = cleaned.replaceAll(_tagPattern, '');
    cleaned = cleaned.replaceAll(_dangerousProtocols, '[BLOCKED_URI]:');
    cleaned = TextSanitizer.stripControlChars(cleaned);
    cleaned = cleaned.replaceAll('```', "'''").replaceAll('"""', "'''");
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();

    if (cleaned.length > maxLength) {
      cleaned = cleaned.substring(0, maxLength);
    }

    return UgcSanitizationResult(
      originalText: input,
      sanitizedText: cleaned,
      removedTagsCount: tagMatches,
      hasNullBytes: hasNull,
      hasControlChars: input != TextSanitizer.stripControlChars(input),
      hasBidirectionalSpoofing: hasBidi,
      hasPromptBreakout: hasBreakout,
    );
  }
}

// ============================================================================
// SEC-008: Feature Credentials & Token Security Hardening
// ============================================================================

enum TokenValidationStatus {
  valid,
  expired,
  revoked,
  insecureHttpTransmission,
  malformed,
}

class SecurityToken {
  final String id;
  final String value;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final Set<String> allowedScopes;

  const SecurityToken({
    required this.id,
    required this.value,
    required this.issuedAt,
    required this.expiresAt,
    required this.allowedScopes,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

class FeatureTokenHardener {
  FeatureTokenHardener();

  final Set<String> _revokedTokenIds = {};

  void revokeToken(String tokenId) {
    _revokedTokenIds.add(tokenId);
  }

  bool isTokenRevoked(String tokenId) => _revokedTokenIds.contains(tokenId);

  TokenValidationStatus validateToken(
    SecurityToken token, {
    String? targetUrl,
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();

    if (token.value.trim().isEmpty ||
        token.value.contains(' ') ||
        token.value.length < 12) {
      return TokenValidationStatus.malformed;
    }

    if (targetUrl != null && targetUrl.startsWith('http://')) {
      return TokenValidationStatus.insecureHttpTransmission;
    }

    if (_revokedTokenIds.contains(token.id)) {
      return TokenValidationStatus.revoked;
    }

    if (currentTime.isAfter(token.expiresAt)) {
      return TokenValidationStatus.expired;
    }

    return TokenValidationStatus.valid;
  }

  SecurityToken rotateToken(SecurityToken currentToken, SecurityToken newToken) {
    revokeToken(currentToken.id);
    return newToken;
  }
}

// ============================================================================
// SEC-009: External Integrations Least-Privilege Access
// ============================================================================

enum ExternalIntegration {
  myAnimeList,
  openWeather,
  groqAi,
  elevenLabs,
  firestoreSync,
}

class IntegrationAccessVerdict {
  final bool isAllowed;
  final ExternalIntegration integration;
  final Set<String> approvedScopes;
  final Set<String> excessiveScopes;
  final String reason;

  const IntegrationAccessVerdict({
    required this.isAllowed,
    required this.integration,
    required this.approvedScopes,
    required this.excessiveScopes,
    required this.reason,
  });
}

class ExternalIntegrationAccessManager {
  const ExternalIntegrationAccessManager();

  static const Map<ExternalIntegration, Set<String>> _allowedScopesMatrix = {
    ExternalIntegration.myAnimeList: {
      'animelist:read',
      'animelist:write',
      'user:profile_read',
    },
    ExternalIntegration.openWeather: {
      'weather:current',
      'weather:forecast_5d',
    },
    ExternalIntegration.groqAi: {
      'llm:chat_completion',
    },
    ExternalIntegration.elevenLabs: {
      'tts:synthesize',
    },
    ExternalIntegration.firestoreSync: {
      'firestore:user_doc_sync',
    },
  };

  IntegrationAccessVerdict verifyAccess(
    ExternalIntegration integration,
    Set<String> requestedScopes,
  ) {
    final allowed = _allowedScopesMatrix[integration] ?? const {};
    final approved = requestedScopes.intersection(allowed);
    final excessive = requestedScopes.difference(allowed);

    if (excessive.isNotEmpty) {
      return IntegrationAccessVerdict(
        isAllowed: false,
        integration: integration,
        approvedScopes: approved,
        excessiveScopes: excessive,
        reason: 'Requested scopes exceed least-privilege boundary: $excessive',
      );
    }

    return IntegrationAccessVerdict(
      isAllowed: true,
      integration: integration,
      approvedScopes: approved,
      excessiveScopes: const {},
      reason: 'All requested scopes adhere to least privilege policy.',
    );
  }
}

// ============================================================================
// SEC-010: Handling for Restricted or Revoked App Permissions
// ============================================================================

enum AppPermissionType {
  microphone,
  camera,
  notifications,
  storage,
  location,
}

enum AppPermissionState {
  granted,
  denied,
  restricted,
  permanentlyDenied,
}

class PermissionDegradationPlan {
  final AppPermissionType permission;
  final AppPermissionState state;
  final String activeFallbackMode;
  final String userGuidance;
  final bool isFunctionalityDisabled;

  const PermissionDegradationPlan({
    required this.permission,
    required this.state,
    required this.activeFallbackMode,
    required this.userGuidance,
    required this.isFunctionalityDisabled,
  });
}

class RevokedPermissionHandler {
  const RevokedPermissionHandler();

  PermissionDegradationPlan handlePermissionState(
    AppPermissionType permission,
    AppPermissionState state,
  ) {
    if (state == AppPermissionState.granted) {
      return PermissionDegradationPlan(
        permission: permission,
        state: state,
        activeFallbackMode: 'StandardFullAccess',
        userGuidance: 'Full capabilities available.',
        isFunctionalityDisabled: false,
      );
    }

    switch (permission) {
      case AppPermissionType.microphone:
        return PermissionDegradationPlan(
          permission: permission,
          state: state,
          activeFallbackMode: 'TextChatOnlyMode',
          userGuidance:
              'Microphone access is unavailable. You can continue conversations using keyboard text input.',
          isFunctionalityDisabled: false,
        );
      case AppPermissionType.notifications:
        return PermissionDegradationPlan(
          permission: permission,
          state: state,
          activeFallbackMode: 'InAppNotificationBadgeCenter',
          userGuidance:
              'System notifications disabled. Updates and companion messages will display in-app only.',
          isFunctionalityDisabled: false,
        );
      case AppPermissionType.camera:
        return PermissionDegradationPlan(
          permission: permission,
          state: state,
          activeFallbackMode: 'BundledAvatarGallery',
          userGuidance:
              'Camera access disabled. Selecting from bundled companion avatars.',
          isFunctionalityDisabled: false,
        );
      case AppPermissionType.location:
        return PermissionDegradationPlan(
          permission: permission,
          state: state,
          activeFallbackMode: 'ManualCitySelection',
          userGuidance:
              'Location disabled. Please select your region or city manually for weather updates.',
          isFunctionalityDisabled: false,
        );
      case AppPermissionType.storage:
        return PermissionDegradationPlan(
          permission: permission,
          state: state,
          activeFallbackMode: 'InMemoryCacheOnly',
          userGuidance:
              'External storage unavailable. Media and cache held in runtime memory.',
          isFunctionalityDisabled: false,
        );
    }
  }
}

// ============================================================================
// SEC-011: User Deletion and Data Purge Workflows
// ============================================================================

enum PurgeTarget {
  sqliteChatDatabase,
  sqliteMemoryDatabase,
  sharedPreferences,
  secureStorage,
  cachedMediaFiles,
  cloudFirestoreData,
}

class PurgeReceipt {
  final String purgeId;
  final String userId;
  final Set<PurgeTarget> completedTargets;
  final DateTime completedAt;
  final String verificationDigest;
  final bool isFullyPurged;

  const PurgeReceipt({
    required this.purgeId,
    required this.userId,
    required this.completedTargets,
    required this.completedAt,
    required this.verificationDigest,
    required this.isFullyPurged,
  });
}

class UserDataPurgeCoordinator {
  const UserDataPurgeCoordinator();

  Future<PurgeReceipt> executeCompletePurge({
    required String userId,
    required Future<void> Function(PurgeTarget target) purgeExecutor,
    DateTime? timestamp,
  }) async {
    final now = timestamp ?? DateTime.now();
    final completed = <PurgeTarget>{};

    for (final target in PurgeTarget.values) {
      try {
        await purgeExecutor(target);
        completed.add(target);
      } catch (e, st) {
        AppLogger.error('UserDataPurge', 'Failed to purge target $target', e, st);
      }
    }

    final digestInput =
        '$userId|${completed.map((t) => t.name).join(',')}|${now.millisecondsSinceEpoch}';
    final verificationDigest = sha256.convert(utf8.encode(digestInput)).toString();

    return PurgeReceipt(
      purgeId: 'PURGE-${now.millisecondsSinceEpoch}',
      userId: userId,
      completedTargets: completed,
      completedAt: now,
      verificationDigest: verificationDigest,
      isFullyPurged: completed.length == PurgeTarget.values.length,
    );
  }
}

// ============================================================================
// SEC-012: Compliance Around Retention, Export, and Privacy Requests
// ============================================================================

enum ComplianceDataCategory {
  chatMessages,
  moodLogs,
  analyticsEvents,
  crashTraces,
  voiceRecordings,
}

class RetentionItem {
  final String id;
  final ComplianceDataCategory category;
  final DateTime createdAt;
  final Map<String, dynamic> data;

  const RetentionItem({
    required this.id,
    required this.category,
    required this.createdAt,
    required this.data,
  });
}

class RetentionPruneResult {
  final List<RetentionItem> retainedItems;
  final List<RetentionItem> expiredItems;

  const RetentionPruneResult({
    required this.retainedItems,
    required this.expiredItems,
  });
}

class SubjectAccessBundle {
  final String userId;
  final DateTime generatedAt;
  final Map<String, dynamic> payload;
  final String archiveChecksum;

  const SubjectAccessBundle({
    required this.userId,
    required this.generatedAt,
    required this.payload,
    required this.archiveChecksum,
  });
}

class ComplianceRetentionEngine {
  const ComplianceRetentionEngine();

  static const Map<ComplianceDataCategory, int> defaultRetentionDays = {
    ComplianceDataCategory.chatMessages: 90,
    ComplianceDataCategory.moodLogs: 180,
    ComplianceDataCategory.analyticsEvents: 30,
    ComplianceDataCategory.crashTraces: 14,
    ComplianceDataCategory.voiceRecordings: 7,
  };

  RetentionPruneResult evaluateRetention(
    List<RetentionItem> items, {
    DateTime? now,
    Map<ComplianceDataCategory, int>? customRetentionDays,
  }) {
    final currentTime = now ?? DateTime.now();
    final retentionMap = customRetentionDays ?? defaultRetentionDays;

    final retained = <RetentionItem>[];
    final expired = <RetentionItem>[];

    for (final item in items) {
      final allowedDays = retentionMap[item.category] ?? 30;
      final expiryThreshold =
          currentTime.subtract(Duration(days: allowedDays));

      if (item.createdAt.isBefore(expiryThreshold)) {
        expired.add(item);
      } else {
        retained.add(item);
      }
    }

    return RetentionPruneResult(
      retainedItems: List.unmodifiable(retained),
      expiredItems: List.unmodifiable(expired),
    );
  }

  SubjectAccessBundle generateSubjectAccessBundle({
    required String userId,
    required List<RetentionItem> userItems,
    DateTime? now,
  }) {
    final generatedAt = now ?? DateTime.now();
    final categorizedData = <String, List<Map<String, dynamic>>>{};

    for (final item in userItems) {
      final catName = item.category.name;
      categorizedData.putIfAbsent(catName, () => []).add({
        'id': item.id,
        'createdAt': item.createdAt.toIso8601String(),
        'data': item.data,
      });
    }

    final payload = {
      'gdprComplianceVersion': '2026.1',
      'subjectId': userId,
      'exportedAt': generatedAt.toIso8601String(),
      'records': categorizedData,
    };

    final rawJson = jsonEncode(payload);
    final checksum = sha256.convert(utf8.encode(rawJson)).toString();

    return SubjectAccessBundle(
      userId: userId,
      generatedAt: generatedAt,
      payload: payload,
      archiveChecksum: checksum,
    );
  }
}

// ============================================================================
// SEC-013: External Webviews & Embedded Content Audit
// ============================================================================

class WebviewSecurityVerdict {
  final bool isAllowed;
  final bool isJavascriptBridgePermitted;
  final bool stripSessionCookies;
  final String? blockedReason;

  const WebviewSecurityVerdict({
    required this.isAllowed,
    required this.isJavascriptBridgePermitted,
    required this.stripSessionCookies,
    this.blockedReason,
  });
}

class WebviewSecurityAuditor {
  const WebviewSecurityAuditor();

  static const Set<String> _trustedOrigins = {
    'myanimelist.net',
    'api.myanimelist.net',
    'hianime.to',
    'github.com',
    'animewaifu.app',
  };

  WebviewSecurityVerdict auditNavigation(Uri uri) {
    final scheme = uri.scheme.toLowerCase();

    // 1. Block dangerous pseudoprotocols and local schemes
    if (scheme == 'file' ||
        scheme == 'javascript' ||
        scheme == 'content' ||
        scheme == 'data') {
      return WebviewSecurityVerdict(
        isAllowed: false,
        isJavascriptBridgePermitted: false,
        stripSessionCookies: true,
        blockedReason: 'Disallowed protocol scheme: $scheme',
      );
    }

    // 2. Enforce HTTPS
    if (scheme != 'https') {
      return const WebviewSecurityVerdict(
        isAllowed: false,
        isJavascriptBridgePermitted: false,
        stripSessionCookies: true,
        blockedReason: 'Insecure cleartext HTTP scheme not permitted in webviews.',
      );
    }

    final host = uri.host.toLowerCase();
    final isTrusted = _trustedOrigins.contains(host) ||
        _trustedOrigins.any((t) => host.endsWith('.$t'));

    if (!isTrusted) {
      return const WebviewSecurityVerdict(
        isAllowed: false,
        isJavascriptBridgePermitted: false,
        stripSessionCookies: true,
        blockedReason: 'External origin not present in approved whitelist.',
      );
    }

    // Never inject internal JavaScript bridge on external domains
    final isInternalAppDomain = host == 'animewaifu.app';
    return WebviewSecurityVerdict(
      isAllowed: true,
      isJavascriptBridgePermitted: isInternalAppDomain,
      stripSessionCookies: !isInternalAppDomain,
      blockedReason: null,
    );
  }
}

// ============================================================================
// SEC-014: App Behavior in Rooted, Restricted, or Untrusted Environments
// ============================================================================

enum EnvironmentTrustTier {
  highTrust,
  enterpriseRestricted,
  untrustedRooted,
}

enum SecurityPosture {
  strict,
  balanced,
  permissive,
}

class EnvironmentTrustReport {
  final EnvironmentTrustTier tier;
  final List<String> detectedIndicators;
  final bool allowBiometrics;
  final bool allowCustomApiKeys;
  final bool wipeMemoryOnBackground;
  final String advisoryMessage;

  const EnvironmentTrustReport({
    required this.tier,
    required this.detectedIndicators,
    required this.allowBiometrics,
    required this.allowCustomApiKeys,
    required this.wipeMemoryOnBackground,
    required this.advisoryMessage,
  });
}

class EnvironmentTrustEvaluator {
  const EnvironmentTrustEvaluator();

  static const List<String> knownRootFiles = [
    '/system/bin/su',
    '/system/xbin/su',
    '/sbin/su',
    '/system/app/Superuser.apk',
    '/data/local/xbin/su',
    '/data/local/bin/su',
    '/system/sd/xbin/su',
    '/system/bin/failsafe/su',
    '/data/local/su',
    '/su/bin/su',
  ];

  EnvironmentTrustReport evaluate({
    List<String>? presentFiles,
    String? buildTags,
    bool isWorkProfile = false,
    SecurityPosture posture = SecurityPosture.balanced,
  }) {
    final anomalies = <String>[];

    if (presentFiles != null) {
      for (final f in presentFiles) {
        if (knownRootFiles.contains(f.toLowerCase())) {
          anomalies.add('Root binary artifact found: $f');
        }
      }
    }

    if (buildTags != null && buildTags.contains('test-keys')) {
      anomalies.add('OS build tags indicate unverified custom test-keys.');
    }

    if (anomalies.isNotEmpty) {
      final isStrict = posture == SecurityPosture.strict;
      return EnvironmentTrustReport(
        tier: EnvironmentTrustTier.untrustedRooted,
        detectedIndicators: List.unmodifiable(anomalies),
        allowBiometrics: false,
        allowCustomApiKeys: !isStrict,
        wipeMemoryOnBackground: true,
        advisoryMessage:
            'Device integrity compromised (root artifacts detected). Sensitive vault features restricted.',
      );
    }

    if (isWorkProfile) {
      return const EnvironmentTrustReport(
        tier: EnvironmentTrustTier.enterpriseRestricted,
        detectedIndicators: ['Managed enterprise MDM profile active.'],
        allowBiometrics: true,
        allowCustomApiKeys: false,
        wipeMemoryOnBackground: true,
        advisoryMessage:
            'Enterprise work profile active. Cloud sharing and custom integrations disabled.',
      );
    }

    return const EnvironmentTrustReport(
      tier: EnvironmentTrustTier.highTrust,
      detectedIndicators: [],
      allowBiometrics: true,
      allowCustomApiKeys: true,
      wipeMemoryOnBackground: false,
      advisoryMessage: 'Environment integrity verified.',
    );
  }
}

// ============================================================================
// SEC-015: Validation Around Deep Links & Externally Supplied Values
// ============================================================================

class DeepLinkValidationResult {
  final bool isValid;
  final String? normalizedRoute;
  final Map<String, String> sanitizedParams;
  final String? rejectionReason;

  const DeepLinkValidationResult({
    required this.isValid,
    this.normalizedRoute,
    this.sanitizedParams = const {},
    this.rejectionReason,
  });
}

class DeepLinkSecurityValidator {
  const DeepLinkSecurityValidator();

  static const Set<String> _allowedSchemes = {'animewaifu', 'https'};
  static const Set<String> _allowedRoutes = {
    '/chat',
    '/companion',
    '/character',
    '/settings',
    '/gallery',
  };

  static final RegExp _pathTraversalPattern = RegExp(r'(\.\./|\.\.\\|%2e%2e)');
  static final RegExp _injectionPattern = RegExp(r'(<script|union\s+select)', caseSensitive: false);

  DeepLinkValidationResult validate(Uri uri) {
    final scheme = uri.scheme.toLowerCase();
    if (!_allowedSchemes.contains(scheme)) {
      return DeepLinkValidationResult(
        isValid: false,
        rejectionReason: 'Disallowed URL scheme: $scheme',
      );
    }

    if (scheme == 'https' && uri.host.toLowerCase() != 'animewaifu.app') {
      return DeepLinkValidationResult(
        isValid: false,
        rejectionReason: 'Invalid universal link host: ${uri.host}',
      );
    }

    final path = uri.path.isEmpty ? '/' : uri.path;
    final normalizedPath = path.startsWith('/') ? path : '/$path';

    if (!_allowedRoutes.contains(normalizedPath)) {
      return DeepLinkValidationResult(
        isValid: false,
        rejectionReason: 'Unrecognized route path: $normalizedPath',
      );
    }

    final sanitizedParams = <String, String>{};
    for (final entry in uri.queryParameters.entries) {
      final key = entry.key;
      final val = entry.value;

      if (_pathTraversalPattern.hasMatch(val)) {
        return DeepLinkValidationResult(
          isValid: false,
          rejectionReason: 'Path traversal sequence detected in parameter $key',
        );
      }

      if (_injectionPattern.hasMatch(val)) {
        return DeepLinkValidationResult(
          isValid: false,
          rejectionReason: 'Suspicious script or SQL injection token in $key',
        );
      }

      // Check open redirect param
      if (key.toLowerCase() == 'redirect' || key.toLowerCase() == 'returnurl') {
        final redirectUri = Uri.tryParse(val);
        if (redirectUri != null &&
            redirectUri.hasAuthority &&
            redirectUri.host != 'animewaifu.app') {
          return const DeepLinkValidationResult(
            isValid: false,
            rejectionReason: 'Open redirect parameter blocked: untrusted destination',
          );
        }
      }

      sanitizedParams[key] = val.trim();
    }

    return DeepLinkValidationResult(
      isValid: true,
      normalizedRoute: normalizedPath,
      sanitizedParams: Map.unmodifiable(sanitizedParams),
    );
  }
}

// ============================================================================
// SEC-016: App-Level Privacy Defaults for New Users
// ============================================================================

class PrivacyDefaultsProfile {
  final bool analyticsOptIn;
  final bool crashReportingOptIn;
  final bool cloudSyncOptIn;
  final bool aiDataSharingOptIn;
  final bool preciseLocationOptIn;
  final int defaultRetentionDays;

  const PrivacyDefaultsProfile({
    required this.analyticsOptIn,
    required this.crashReportingOptIn,
    required this.cloudSyncOptIn,
    required this.aiDataSharingOptIn,
    required this.preciseLocationOptIn,
    required this.defaultRetentionDays,
  });

  Map<String, dynamic> toMap() => {
        'privacy_analytics_enabled': analyticsOptIn,
        'privacy_crash_reporting_enabled': crashReportingOptIn,
        'privacy_cloud_sync_enabled': cloudSyncOptIn,
        'privacy_ai_sharing_enabled': aiDataSharingOptIn,
        'privacy_location_enabled': preciseLocationOptIn,
        'privacy_retention_days': defaultRetentionDays,
      };
}

class PrivacyDefaultsEnforcer {
  const PrivacyDefaultsEnforcer();

  PrivacyDefaultsProfile getBaselineDefaults() {
    return const PrivacyDefaultsProfile(
      analyticsOptIn: false, // Strict opt-in
      crashReportingOptIn: false,
      cloudSyncOptIn: false, // Local-first
      aiDataSharingOptIn: false,
      preciseLocationOptIn: false,
      defaultRetentionDays: 30,
    );
  }

  Map<String, dynamic> applyDefaults(Map<String, dynamic> existingPrefs) {
    final defaults = getBaselineDefaults().toMap();
    final updated = Map<String, dynamic>.from(existingPrefs);

    for (final entry in defaults.entries) {
      if (!updated.containsKey(entry.key)) {
        updated[entry.key] = entry.value;
      }
    }
    return updated;
  }
}

// ============================================================================
// SEC-017: Cross-Device Sync Security & Conflict Handling
// ============================================================================

enum SyncConflictResolutionStrategy {
  lastWriteWins,
  localWins,
  remoteWins,
}

class SyncPacket {
  final String packetId;
  final String deviceId;
  final int timestampMillis;
  final Map<String, int> vectorClock;
  final String payloadJson;
  final String signature;

  const SyncPacket({
    required this.packetId,
    required this.deviceId,
    required this.timestampMillis,
    required this.vectorClock,
    required this.payloadJson,
    required this.signature,
  });

  SyncPacket copyWith({String? signature}) {
    return SyncPacket(
      packetId: packetId,
      deviceId: deviceId,
      timestampMillis: timestampMillis,
      vectorClock: vectorClock,
      payloadJson: payloadJson,
      signature: signature ?? this.signature,
    );
  }
}

class CrossDeviceSyncSecurityCoordinator {
  const CrossDeviceSyncSecurityCoordinator();

  String calculateSignature(SyncPacket packet, String hmacKey) {
    final hmac = Hmac(sha256, utf8.encode(hmacKey));
    final signTarget =
        '${packet.packetId}:${packet.deviceId}:${packet.timestampMillis}:${packet.payloadJson}';
    return hmac.convert(utf8.encode(signTarget)).toString();
  }

  SyncPacket signPacket(SyncPacket packet, String hmacKey) {
    final sig = calculateSignature(packet, hmacKey);
    return packet.copyWith(signature: sig);
  }

  bool verifyPacket(SyncPacket packet, String hmacKey) {
    if (packet.signature.isEmpty) return false;
    final expectedSig = calculateSignature(packet, hmacKey);
    return expectedSig == packet.signature;
  }

  SyncPacket resolveConflict({
    required SyncPacket localPacket,
    required SyncPacket remotePacket,
    required SyncConflictResolutionStrategy strategy,
  }) {
    switch (strategy) {
      case SyncConflictResolutionStrategy.localWins:
        return localPacket;
      case SyncConflictResolutionStrategy.remoteWins:
        return remotePacket;
      case SyncConflictResolutionStrategy.lastWriteWins:
        if (remotePacket.timestampMillis > localPacket.timestampMillis) {
          return remotePacket;
        }
        return localPacket;
    }
  }
}

// ============================================================================
// SEC-018: Background Service Security & Permission Boundaries
// ============================================================================

class BackgroundTaskVerdict {
  final bool isPermitted;
  final String? rejectionReason;
  final Duration maxAllowedDuration;

  const BackgroundTaskVerdict({
    required this.isPermitted,
    this.rejectionReason,
    this.maxAllowedDuration = const Duration(seconds: 30),
  });
}

class BackgroundServiceSecurityGuard {
  const BackgroundServiceSecurityGuard();

  static const Set<String> _forbiddenBackgroundCapabilities = {
    'microphone',
    'camera',
    'biometricPrompt',
    'screenCapture',
  };

  BackgroundTaskVerdict authorizeTask({
    required String taskId,
    required Set<String> requestedCapabilities,
    required Duration estimatedDuration,
    required bool isTokenValid,
  }) {
    if (!isTokenValid) {
      return const BackgroundTaskVerdict(
        isPermitted: false,
        rejectionReason: 'Invalid or expired background task execution token.',
      );
    }

    final forbiddenUsed =
        requestedCapabilities.intersection(_forbiddenBackgroundCapabilities);
    if (forbiddenUsed.isNotEmpty) {
      return BackgroundTaskVerdict(
        isPermitted: false,
        rejectionReason:
            'Background execution boundary violation: hardware access not permitted in background: $forbiddenUsed',
      );
    }

    if (estimatedDuration > const Duration(seconds: 45)) {
      return const BackgroundTaskVerdict(
        isPermitted: false,
        rejectionReason:
            'Task duration exceeds background execution budget ceiling (45s).',
      );
    }

    return const BackgroundTaskVerdict(
      isPermitted: true,
      maxAllowedDuration: Duration(seconds: 30),
    );
  }
}

// ============================================================================
// SEC-019: Observability for Suspicious or Blocked Activities
// ============================================================================

enum SecurityIncidentType {
  bruteForcePinAttempt,
  unauthorizedDeepLink,
  piiLeakPrevented,
  rootTamperDetected,
  scopeEscalationBlocked,
  replayAttackBlocked,
  webviewExploitBlocked,
}

enum SecurityIncidentSeverity {
  low,
  medium,
  high,
  critical,
}

class SecurityIncident {
  final String id;
  final SecurityIncidentType type;
  final SecurityIncidentSeverity severity;
  final DateTime timestamp;
  final String details;

  const SecurityIncident({
    required this.id,
    required this.type,
    required this.severity,
    required this.timestamp,
    required this.details,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'severity': severity.name,
        'timestamp': timestamp.toIso8601String(),
        'details': details,
      };
}

class SecurityObservabilityCoordinator {
  SecurityObservabilityCoordinator({this.maxHistorySize = 500});

  final int maxHistorySize;
  final List<SecurityIncident> _incidents = [];

  void recordIncident(SecurityIncident incident) {
    _incidents.add(incident);
    if (_incidents.length > maxHistorySize) {
      _incidents.removeAt(0);
    }
  }

  List<SecurityIncident> getRecentIncidents({
    SecurityIncidentSeverity? minSeverity,
  }) {
    if (minSeverity == null) return List.unmodifiable(_incidents);
    return List.unmodifiable(
      _incidents.where((i) => i.severity.index >= minSeverity.index),
    );
  }

  bool isLockoutTriggered({
    Duration window = const Duration(minutes: 5),
    int threshold = 3,
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();
    final cutoff = currentTime.subtract(window);

    final recentFailedPins = _incidents.where((i) =>
        i.type == SecurityIncidentType.bruteForcePinAttempt &&
        i.timestamp.isAfter(cutoff));

    return recentFailedPins.length >= threshold;
  }

  List<Map<String, dynamic>> exportIncidentAuditStream() {
    return _incidents.map((i) => i.toJson()).toList();
  }
}

// ============================================================================
// SEC-020: Safeguards Around AI-Generated Content Sharing
// ============================================================================

class AiContentShareVerdict {
  final bool isSafeToShare;
  final List<String> flaggedViolations;
  final String sanitizedContent;
  final Map<String, dynamic> transparencyWatermark;

  const AiContentShareVerdict({
    required this.isSafeToShare,
    required this.flaggedViolations,
    required this.sanitizedContent,
    required this.transparencyWatermark,
  });
}

class AiContentShareSafeguard {
  const AiContentShareSafeguard();

  static const List<String> _systemPromptLeakPhrases = [
    'you are an ai assistant designed by',
    'system prompt:',
    'developer instructions:',
    'confidential system instructions',
    'antigravity internal rules',
  ];

  AiContentShareVerdict inspectAndPrepareForShare(
    String aiGeneratedText, {
    Map<String, dynamic>? userPiiContext,
  }) {
    final violations = <String>[];
    final textLower = aiGeneratedText.toLowerCase();

    // 1. Check for system prompt leakage
    for (final phrase in _systemPromptLeakPhrases) {
      if (textLower.contains(phrase)) {
        violations.add('System prompt or internal instructions leaked in AI response.');
        break;
      }
    }

    // 2. Check for PII presence
    final scrubbed = PiiSanitizer.sanitize(aiGeneratedText);
    if (scrubbed != aiGeneratedText) {
      violations.add('User private credentials or PII detected in generated text.');
    }

    // 3. Check against explicit user context
    if (userPiiContext != null) {
      for (final val in userPiiContext.values) {
        if (val is String && val.trim().length > 3) {
          if (textLower.contains(val.toLowerCase())) {
            violations.add('User personal context ($val) detected in AI sharing payload.');
          }
        }
      }
    }

    final isSafe = violations.isEmpty;
    final watermark = {
      'isAiGenerated': true,
      'provider': 'O2 Anime Waifu AI Assistant',
      'transparencyNotice':
          'Generated with AI companion assistance. Review before publishing.',
      'verifiedAt': DateTime.now().toIso8601String(),
    };

    return AiContentShareVerdict(
      isSafeToShare: isSafe,
      flaggedViolations: List.unmodifiable(violations),
      sanitizedContent: isSafe ? scrubbed : '[CONTENT BLOCKED BY PRIVACY SAFEGUARD]',
      transparencyWatermark: watermark,
    );
  }
}

// ============================================================================
// Comprehensive Security, Privacy, and Compliance Coordinator
// ============================================================================

class ComprehensiveSecurityAuditReport {
  final DateTime timestamp;
  final SecretAuditReport secretReport;
  final StorageSafetyReport storageReport;
  final LogAuditReport logReport;
  final EnvironmentTrustReport environmentReport;
  final bool isOverallSecure;

  const ComprehensiveSecurityAuditReport({
    required this.timestamp,
    required this.secretReport,
    required this.storageReport,
    required this.logReport,
    required this.environmentReport,
    required this.isOverallSecure,
  });
}

class SecurityPrivacyComplianceCoordinator {
  final SecretVaultAuditor secretAuditor;
  final LocalStorageEncryptionReviewer localStorageReviewer;
  final CloudSyncLeastPrivilegeAuditor cloudSyncAuditor;
  final ConsentPrivacyManager consentManager;
  final DataExportPrivacyGuard exportGuard;
  final LogExposureReviewer logReviewer;
  final UgcTextSanitizer ugcSanitizer;
  final FeatureTokenHardener tokenHardener;
  final ExternalIntegrationAccessManager integrationManager;
  final RevokedPermissionHandler revokedPermissionHandler;
  final UserDataPurgeCoordinator purgeCoordinator;
  final ComplianceRetentionEngine retentionEngine;
  final WebviewSecurityAuditor webviewAuditor;
  final EnvironmentTrustEvaluator environmentEvaluator;
  final DeepLinkSecurityValidator deepLinkValidator;
  final PrivacyDefaultsEnforcer privacyDefaultsEnforcer;
  final CrossDeviceSyncSecurityCoordinator crossDeviceSyncCoordinator;
  final BackgroundServiceSecurityGuard backgroundSecurityGuard;
  final SecurityObservabilityCoordinator observabilityCoordinator;
  final AiContentShareSafeguard aiShareSafeguard;

  SecurityPrivacyComplianceCoordinator({
    this.secretAuditor = const SecretVaultAuditor(),
    this.localStorageReviewer = const LocalStorageEncryptionReviewer(),
    this.cloudSyncAuditor = const CloudSyncLeastPrivilegeAuditor(),
    ConsentPrivacyManager? consentManager,
    this.exportGuard = const DataExportPrivacyGuard(),
    this.logReviewer = const LogExposureReviewer(),
    this.ugcSanitizer = const UgcTextSanitizer(),
    FeatureTokenHardener? tokenHardener,
    this.integrationManager = const ExternalIntegrationAccessManager(),
    this.revokedPermissionHandler = const RevokedPermissionHandler(),
    this.purgeCoordinator = const UserDataPurgeCoordinator(),
    this.retentionEngine = const ComplianceRetentionEngine(),
    this.webviewAuditor = const WebviewSecurityAuditor(),
    this.environmentEvaluator = const EnvironmentTrustEvaluator(),
    this.deepLinkValidator = const DeepLinkSecurityValidator(),
    this.privacyDefaultsEnforcer = const PrivacyDefaultsEnforcer(),
    this.crossDeviceSyncCoordinator = const CrossDeviceSyncSecurityCoordinator(),
    this.backgroundSecurityGuard = const BackgroundServiceSecurityGuard(),
    SecurityObservabilityCoordinator? observabilityCoordinator,
    this.aiShareSafeguard = const AiContentShareSafeguard(),
  })  : consentManager = consentManager ?? ConsentPrivacyManager(),
        tokenHardener = tokenHardener ?? FeatureTokenHardener(),
        observabilityCoordinator =
            observabilityCoordinator ?? SecurityObservabilityCoordinator();

  static final SecurityPrivacyComplianceCoordinator instance =
      SecurityPrivacyComplianceCoordinator();

  ComprehensiveSecurityAuditReport runFullSecurityAudit({
    Map<String, dynamic>? unencryptedPreferences,
    Map<String, String>? secureStorageEntries,
    List<String>? bundledAssets,
    List<String>? logLines,
    List<String>? detectedEnvironmentFiles,
    String? buildTags,
    bool isWorkProfile = false,
  }) {
    final now = DateTime.now();

    final secretReport = secretAuditor.auditSecrets(
      unencryptedPreferences: unencryptedPreferences,
      secureStorageEntries: secureStorageEntries,
      bundledAssets: bundledAssets,
      now: now,
    );

    final storageReport = localStorageReviewer.reviewStorage(
      unencryptedPreferences ?? const {},
    );

    final logReport = logReviewer.auditLogs(logLines ?? const []);

    final envReport = environmentEvaluator.evaluate(
      presentFiles: detectedEnvironmentFiles,
      buildTags: buildTags,
      isWorkProfile: isWorkProfile,
    );

    final isSecure = secretReport.isClean &&
        storageReport.isCompliant &&
        logReport.isClean &&
        envReport.tier != EnvironmentTrustTier.untrustedRooted;

    return ComprehensiveSecurityAuditReport(
      timestamp: now,
      secretReport: secretReport,
      storageReport: storageReport,
      logReport: logReport,
      environmentReport: envReport,
      isOverallSecure: isSecure,
    );
  }
}
