import 'package:flutter/foundation.dart';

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

  /// Validates environment configuration [config].
  /// Throws [StateError] if release build contains dev endpoints or forbidden credentials.
  static void validate({
    required Map<String, String> config,
    bool isRelease = kReleaseMode,
  }) {
    if (!isRelease) return;

    for (final entry in config.entries) {
      final value = entry.value.toLowerCase();
      for (final forbidden in _forbiddenReleasePatterns) {
        if (value.contains(forbidden)) {
          throw StateError(
            'Security violation (BOOT-007): Development value "$forbidden" found in configuration key "${entry.key}" during release build',
          );
        }
      }
    }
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
