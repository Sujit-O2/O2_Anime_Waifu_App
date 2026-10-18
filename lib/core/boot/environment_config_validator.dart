import 'package:flutter/foundation.dart';

/// An issue detected during environment configuration validation.
class EnvironmentIssue {
  final String code;
  final String key;
  final String message;

  const EnvironmentIssue({
    required this.code,
    required this.key,
    required this.message,
  });

  @override
  String toString() => '[$code] $key: $message';
}

/// Result of environment configuration validation.
class EnvironmentValidationResult {
  final bool isValid;
  final List<EnvironmentIssue> issues;

  const EnvironmentValidationResult({
    required this.isValid,
    required this.issues,
  });

  String get summary => issues.map((i) => i.toString()).join('\n');
}

/// Validates runtime environment configuration and prevents dev endpoints/test credentials
/// from entering production release builds (BOOT-006, BOOT-007).
class EnvironmentConfigValidator {
  EnvironmentConfigValidator._();

  static const List<String> _forbiddenReleasePatterns = [
    'localhost',
    '127.0.0.1',
    '10.0.2.2',
    'test_secret',
    'mock_api_key',
    'staging-api.example.internal',
  ];

  /// Validates environment configuration [config] or [env].
  static EnvironmentValidationResult validate({
    Map<String, String>? config,
    Map<String, String>? env,
    bool isRelease = kReleaseMode,
  }) {
    final activeConfig = config ?? env ?? const {};
    final issues = <EnvironmentIssue>[];

    if (isRelease) {
      for (final entry in activeConfig.entries) {
        final val = entry.value.toLowerCase();
        for (final forbidden in _forbiddenReleasePatterns) {
          if (val.contains(forbidden)) {
            final code = forbidden.contains('secret') || forbidden.contains('key')
                ? 'test_credential_in_release'
                : 'dev_endpoint_in_release';
            issues.add(EnvironmentIssue(
              code: code,
              key: entry.key,
              message: 'Security violation (BOOT-007): Development value "$forbidden" found in configuration key "${entry.key}" during release build',
            ));
          }
        }
      }
    }

    return EnvironmentValidationResult(
      isValid: issues.isEmpty,
      issues: issues,
    );
  }

  /// Checks if an endpoint URL is valid for production release.
  static bool isProductionSafeUrl(String url, {bool isRelease = kReleaseMode}) {
    if (!isRelease) return true;
    final lower = url.toLowerCase();
    for (final forbidden in _forbiddenReleasePatterns) {
      if (lower.contains(forbidden)) return false;
    }
    return lower.startsWith('https://');
  }
}
