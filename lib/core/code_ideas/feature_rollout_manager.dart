import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Lifecycle status of a feature flag (C119, C124).
enum FlagLifecycleStatus {
  experimental,
  activeRollout,
  graduated,
  deprecated,
}

/// Definition and configuration for a feature flag (C119, C124).
class FeatureFlag {
  final String key;
  final String description;
  final bool defaultValue;
  final int rolloutPercentage; // 0 to 100
  final bool killswitchActive;
  final FlagLifecycleStatus status;
  final Set<String> targetAudiences;
  final Set<String> allowedUserIds;
  final String? minAppVersion;
  final DateTime createdAt;
  final DateTime? deprecationDate;

  const FeatureFlag({
    required this.key,
    required this.description,
    this.defaultValue = false,
    this.rolloutPercentage = 0,
    this.killswitchActive = false,
    this.status = FlagLifecycleStatus.experimental,
    this.targetAudiences = const <String>{},
    this.allowedUserIds = const <String>{},
    this.minAppVersion,
    required this.createdAt,
    this.deprecationDate,
  });

  FeatureFlag copyWith({
    String? key,
    String? description,
    bool? defaultValue,
    int? rolloutPercentage,
    bool? killswitchActive,
    FlagLifecycleStatus? status,
    Set<String>? targetAudiences,
    Set<String>? allowedUserIds,
    String? minAppVersion,
    DateTime? createdAt,
    DateTime? deprecationDate,
  }) {
    return FeatureFlag(
      key: key ?? this.key,
      description: description ?? this.description,
      defaultValue: defaultValue ?? this.defaultValue,
      rolloutPercentage: rolloutPercentage ?? this.rolloutPercentage,
      killswitchActive: killswitchActive ?? this.killswitchActive,
      status: status ?? this.status,
      targetAudiences: targetAudiences ?? this.targetAudiences,
      allowedUserIds: allowedUserIds ?? this.allowedUserIds,
      minAppVersion: minAppVersion ?? this.minAppVersion,
      createdAt: createdAt ?? this.createdAt,
      deprecationDate: deprecationDate ?? this.deprecationDate,
    );
  }

  /// Whether this flag is considered stale based on lifecycle or age.
  bool isStale({DateTime? referenceDate, Duration staleThreshold = const Duration(days: 60)}) {
    final now = referenceDate ?? DateTime.now();
    if (status == FlagLifecycleStatus.deprecated) {
      return true;
    }
    if (status == FlagLifecycleStatus.graduated && rolloutPercentage >= 100) {
      final elapsed = now.difference(createdAt);
      if (elapsed > staleThreshold) {
        return true;
      }
    }
    if (deprecationDate != null && now.isAfter(deprecationDate!)) {
      return true;
    }
    return false;
  }
}

/// Evaluation context providing client and user properties (C119).
class FeatureEvaluationContext {
  final String? userId;
  final String? userTier;
  final String? appVersion;
  final String? platform;
  final Map<String, dynamic> customAttributes;

  const FeatureEvaluationContext({
    this.userId,
    this.userTier,
    this.appVersion,
    this.platform,
    this.customAttributes = const <String, dynamic>{},
  });
}

/// Audit report detailing stale flags and dead code paths (C124).
class FlagAuditReport {
  final int totalFlags;
  final int activeCount;
  final int graduatedCount;
  final int deprecatedCount;
  final int experimentalCount;
  final List<FeatureFlag> staleFlags;
  final List<String> deadCodeCandidates;
  final List<String> recommendations;

  const FlagAuditReport({
    required this.totalFlags,
    required this.activeCount,
    required this.graduatedCount,
    required this.deprecatedCount,
    required this.experimentalCount,
    required this.staleFlags,
    required this.deadCodeCandidates,
    required this.recommendations,
  });
}

/// Feature toggle & rollout manager supporting percentage rollouts,
/// deterministic bucketing, killswitches, and dead-code audits (C119, C124).
class FeatureRolloutManager {
  final Map<String, FeatureFlag> _flags = {};
  final String _hashingSalt;

  FeatureRolloutManager({String hashingSalt = 'anime_waifu_rollout_salt'})
      : _hashingSalt = hashingSalt;

  /// Register or update a feature flag.
  void registerFlag(FeatureFlag flag) {
    _flags[flag.key] = flag;
  }

  /// Emergency killswitch toggle (C119).
  void setKillswitch(String key, bool active) {
    final flag = _flags[key];
    if (flag != null) {
      _flags[key] = flag.copyWith(killswitchActive: active);
    }
  }

  /// Update rollout percentage (0-100) safely (C119).
  void updateRolloutPercentage(String key, int percentage) {
    final clamped = percentage.clamp(0, 100);
    final flag = _flags[key];
    if (flag != null) {
      _flags[key] = flag.copyWith(
        rolloutPercentage: clamped,
        status: clamped >= 100 ? FlagLifecycleStatus.graduated : flag.status,
      );
    }
  }

  /// Deterministically evaluates whether a feature is enabled for a given context (C119).
  bool evaluate(String key, {FeatureEvaluationContext? context}) {
    final flag = _flags[key];
    if (flag == null) {
      return false; // Safe default for unconfigured flags
    }

    // 1. Instant killswitch check
    if (flag.killswitchActive) {
      return false;
    }

    // 2. Deprecated flags evaluate to false
    if (flag.status == FlagLifecycleStatus.deprecated) {
      return false;
    }

    // 3. Whitelisted user overrides
    final userId = context?.userId;
    if (userId != null && flag.allowedUserIds.contains(userId)) {
      return true;
    }

    // 4. Target audience evaluation
    final userTier = context?.userTier;
    if (flag.targetAudiences.isNotEmpty) {
      if (userTier == null || !flag.targetAudiences.contains(userTier)) {
        return false;
      }
    }

    // 5. App version minimum threshold
    final appVersion = context?.appVersion;
    final minAppVersion = flag.minAppVersion;
    if (minAppVersion != null && appVersion != null) {
      if (_compareVersions(appVersion, minAppVersion) < 0) {
        return false;
      }
    }

    // 6. Rollout percentage check
    if (flag.rolloutPercentage <= 0) {
      return flag.defaultValue;
    }
    if (flag.rolloutPercentage >= 100) {
      return true;
    }

    // Deterministic cohort assignment via SHA-256
    final identifier = userId ?? 'anonymous_device';
    final bucket = _calculateBucket(flag.key, identifier);
    return bucket < flag.rolloutPercentage;
  }

  /// Audit stale flags and recommend dead code cleanup (C124).
  FlagAuditReport auditFeatureFlags({
    DateTime? referenceDate,
    Duration staleThreshold = const Duration(days: 60),
  }) {
    final stale = <FeatureFlag>[];
    final deadCandidates = <String>[];
    final recommendations = <String>[];

    int active = 0;
    int graduated = 0;
    int deprecated = 0;
    int experimental = 0;

    for (final flag in _flags.values) {
      switch (flag.status) {
        case FlagLifecycleStatus.activeRollout:
          active++;
          break;
        case FlagLifecycleStatus.graduated:
          graduated++;
          break;
        case FlagLifecycleStatus.deprecated:
          deprecated++;
          break;
        case FlagLifecycleStatus.experimental:
          experimental++;
          break;
      }

      if (flag.isStale(referenceDate: referenceDate, staleThreshold: staleThreshold)) {
        stale.add(flag);
        if (flag.status == FlagLifecycleStatus.graduated && flag.rolloutPercentage >= 100) {
          deadCandidates.add(flag.key);
          recommendations.add(
            'Flag "${flag.key}" has graduated to 100%. Safely remove toggle wrapper and adopt permanently.',
          );
        } else if (flag.status == FlagLifecycleStatus.deprecated || flag.killswitchActive) {
          deadCandidates.add(flag.key);
          recommendations.add(
            'Flag "${flag.key}" is deprecated or killed. Remove dead code path and fallback branch.',
          );
        }
      }
    }

    return FlagAuditReport(
      totalFlags: _flags.length,
      activeCount: active,
      graduatedCount: graduated,
      deprecatedCount: deprecated,
      experimentalCount: experimental,
      staleFlags: stale,
      deadCodeCandidates: deadCandidates,
      recommendations: recommendations,
    );
  }

  /// Retires a feature flag by removing it and providing safe permanent resolution (C124).
  void retireFlag(String key, {required bool permanentValue}) {
    final flag = _flags[key];
    if (flag != null) {
      _flags[key] = flag.copyWith(
        status: FlagLifecycleStatus.deprecated,
        defaultValue: permanentValue,
        rolloutPercentage: permanentValue ? 100 : 0,
        killswitchActive: !permanentValue,
      );
    }
  }

  /// Deterministic integer bucket 0..99 based on SHA-256 hash.
  int _calculateBucket(String flagKey, String identifier) {
    final input = '$_hashingSalt:$flagKey:$identifier';
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    // Use first 4 bytes as big-endian integer
    final value = (digest.bytes[0] << 24) |
        (digest.bytes[1] << 16) |
        (digest.bytes[2] << 8) |
        digest.bytes[3];
    return (value.abs() % 100);
  }

  /// Helper to compare semantic versions e.g. "1.2.3" vs "1.2.0".
  int _compareVersions(String v1, String v2) {
    final parts1 = v1.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final parts2 = v2.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (int i = 0; i < 3; i++) {
      final p1 = i < parts1.length ? parts1[i] : 0;
      final p2 = i < parts2.length ? parts2[i] : 0;
      if (p1 != p2) return p1.compareTo(p2);
    }
    return 0;
  }

  Map<String, FeatureFlag> get allFlags => Map.unmodifiable(_flags);

  void reset() {
    _flags.clear();
  }
}
