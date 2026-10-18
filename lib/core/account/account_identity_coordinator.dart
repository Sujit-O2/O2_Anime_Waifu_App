import 'dart:math';
import 'package:anime_waifu/utils/app_logger.dart';

/// Supported account recovery mechanisms (ACCNT-001).
enum AccountRecoveryMethod {
  backupEmail,
  recoveryCodes,
  trustedDevicePrompt,
  supportManualReview,
}

/// Recovery challenge state (ACCNT-001).
class AccountRecoveryChallenge {
  final String challengeId;
  final String targetIdentifier; // Non-PII or obfuscated
  final AccountRecoveryMethod method;
  final String verificationToken;
  final DateTime expiresAt;
  final int attemptCount;
  final bool isCompleted;

  const AccountRecoveryChallenge({
    required this.challengeId,
    required this.targetIdentifier,
    required this.method,
    required this.verificationToken,
    required this.expiresAt,
    this.attemptCount = 0,
    this.isCompleted = false,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  AccountRecoveryChallenge copyWith({
    int? attemptCount,
    bool? isCompleted,
  }) {
    return AccountRecoveryChallenge(
      challengeId: challengeId,
      targetIdentifier: targetIdentifier,
      method: method,
      verificationToken: verificationToken,
      expiresAt: expiresAt,
      attemptCount: attemptCount ?? this.attemptCount,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

/// Strategy for preserving guest account data when linking to a permanent account (ACCNT-002).
enum GuestLinkingStrategy {
  mergePreservingBoth,
  preferGuestData,
  preferTargetAccountData,
}

/// Result of guest account linking (ACCNT-002, ACCNT-012).
class GuestLinkingResult {
  final bool success;
  final String guestUserId;
  final String linkedUserId;
  final int transferredMemoriesCount;
  final int transferredChatCount;
  final Map<String, dynamic> mergedPreferences;
  final String auditMessage;

  const GuestLinkingResult({
    required this.success,
    required this.guestUserId,
    required this.linkedUserId,
    required this.transferredMemoriesCount,
    required this.transferredChatCount,
    required this.mergedPreferences,
    required this.auditMessage,
  });
}

/// Decision policy for sign-out when un-synced operations are pending (ACCNT-004).
enum PendingSyncSignOutPolicy {
  blockUntilSyncCompletes,
  discardPendingChanges,
  promptUserForConfirmation,
  stashPendingForNextLogin,
}

/// Account deletion lifecycle status (ACCNT-005).
enum AccountDeletionPhase {
  none,
  confirmationRequested,
  inGracePeriod,
  deletionProcessing,
  completedPurged,
  revokedAndRestored,
}

/// Account deletion record with unambiguous state and revocation deadline (ACCNT-005, ACCNT-006).
class AccountDeletionRecord {
  final String deletionId;
  final String userId;
  final AccountDeletionPhase phase;
  final DateTime requestedAt;
  final DateTime gracePeriodExpiresAt;
  final bool confirmationPinVerified;
  final String? revocationToken;

  const AccountDeletionRecord({
    required this.deletionId,
    required this.userId,
    required this.phase,
    required this.requestedAt,
    required this.gracePeriodExpiresAt,
    required this.confirmationPinVerified,
    this.revocationToken,
  });

  bool get canRevoke =>
      phase == AccountDeletionPhase.inGracePeriod &&
      DateTime.now().isBefore(gracePeriodExpiresAt);
}

/// Active user session token representation (ACCNT-006, ACCNT-011).
class DeviceSessionRecord {
  final String sessionId;
  final String userId;
  final String deviceLabel;
  final DateTime issuedAt;
  final DateTime lastActiveAt;
  final bool isRevoked;

  const DeviceSessionRecord({
    required this.sessionId,
    required this.userId,
    required this.deviceLabel,
    required this.issuedAt,
    required this.lastActiveAt,
    this.isRevoked = false,
  });

  DeviceSessionRecord copyWith({bool? isRevoked, DateTime? lastActiveAt}) {
    return DeviceSessionRecord(
      sessionId: sessionId,
      userId: userId,
      deviceLabel: deviceLabel,
      issuedAt: issuedAt,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      isRevoked: isRevoked ?? this.isRevoked,
    );
  }
}

/// Data boundary specification (ACCNT-008).
enum StorageLocationCategory {
  localOnly,
  cloudSyncedAccount,
}

class DataLocationBoundary {
  final String dataItemName;
  final StorageLocationCategory category;
  final String description;
  final bool persistsOnDeviceAcrossSignOut;

  const DataLocationBoundary({
    required this.dataItemName,
    required this.category,
    required this.description,
    required this.persistsOnDeviceAcrossSignOut,
  });
}

/// Action requiring recent authentication freshness (ACCNT-013).
enum ProtectedSensitiveAction {
  deleteAccount,
  changePasswordOrSecurityEmail,
  exportPersonalData,
  manageBillingAndPurchases,
  revokeAllSessions,
}

/// User intent preserved when intercepted mid-workflow by authentication requirement (ACCNT-014).
class DeferredWorkflowIntent {
  final String intentId;
  final String targetRoute;
  final Map<String, dynamic> routeArguments;
  final DateTime createdTimestamp;
  final Duration validityDuration;

  const DeferredWorkflowIntent({
    required this.intentId,
    required this.targetRoute,
    required this.routeArguments,
    required this.createdTimestamp,
    this.validityDuration = const Duration(minutes: 30),
  });

  bool get isExpired =>
      DateTime.now().isAfter(createdTimestamp.add(validityDuration));
}

/// Rate limit tracking record (ACCNT-010).
class AuthRateLimitWindow {
  final String targetKey; // IP, support ID, or deviceId
  final List<DateTime> attemptTimestamps;

  AuthRateLimitWindow(this.targetKey, [List<DateTime>? initial])
      : attemptTimestamps = initial ?? [];

  int cleanAndCountAttempts(Duration window) {
    final cutoff = DateTime.now().subtract(window);
    attemptTimestamps.removeWhere((ts) => ts.isBefore(cutoff));
    return attemptTimestamps.length;
  }
}

/// ACCNT-001 through ACCNT-015:
/// Account Identity and Recovery Coordinator.
class AccountIdentityCoordinator {
  static final AccountIdentityCoordinator instance = AccountIdentityCoordinator();

  // Recovery challenges (ACCNT-001)
  final Map<String, AccountRecoveryChallenge> _recoveryChallenges = {};

  // Active sessions across devices (ACCNT-006, ACCNT-011)
  final Map<String, List<DeviceSessionRecord>> _userSessions = {};

  // Deletion lifecycle tracking (ACCNT-005)
  final Map<String, AccountDeletionRecord> _deletionRecords = {};

  // Token refresh loop guards (ACCNT-007)
  final Map<String, int> _consecutiveRefreshFailures = {};
  final Map<String, DateTime> _lastRefreshAttempt = {};

  // Rate limiting tracker (ACCNT-010)
  final Map<String, AuthRateLimitWindow> _rateLimiters = {};

  // Intercepted mid-workflow intents (ACCNT-014)
  final Map<String, DeferredWorkflowIntent> _deferredWorkflowIntents = {};

  // In-memory cross-user purge listener hooks (ACCNT-003)
  final List<void Function(String previousUserId)> _cachePurgeHandlers = [];

  AccountIdentityCoordinator() {
    _initDataBoundaries();
  }

  // Pre-configured data boundaries (ACCNT-008)
  final List<DataLocationBoundary> _dataBoundaries = [];

  List<DataLocationBoundary> get dataBoundaries =>
      List.unmodifiable(_dataBoundaries);

  /// Registers custom cache purge callbacks (ACCNT-003).
  void registerCachePurgeHandler(void Function(String previousUserId) handler) {
    _cachePurgeHandlers.add(handler);
  }

  /// ACCNT-001: Initiates secondary account recovery when primary sign-in access is lost.
  AccountRecoveryChallenge initiateAccountRecovery({
    required String targetIdentifier,
    required AccountRecoveryMethod method,
    Duration validFor = const Duration(minutes: 15),
  }) {
    final rng = Random();
    final token = (100000 + rng.nextInt(900000)).toString();
    final challengeId = 'RCV-${DateTime.now().millisecondsSinceEpoch}';

    final challenge = AccountRecoveryChallenge(
      challengeId: challengeId,
      targetIdentifier: targetIdentifier,
      method: method,
      verificationToken: token,
      expiresAt: DateTime.now().add(validFor),
    );

    _recoveryChallenges[challengeId] = challenge;
    AppLogger.info('AccountIdentity', 'Initiated recovery challenge $challengeId via ${method.name}');
    return challenge;
  }

  /// ACCNT-001: Verifies the code provided for recovery challenge.
  bool verifyRecoveryChallenge(String challengeId, String candidateToken) {
    final challenge = _recoveryChallenges[challengeId];
    if (challenge == null) return false;
    if (challenge.isExpired || challenge.isCompleted) return false;

    if (challenge.attemptCount >= 5) {
      AppLogger.warn('AccountIdentity', 'Challenge $challengeId exceeded maximum attempt limits');
      return false;
    }

    if (challenge.verificationToken == candidateToken.trim()) {
      _recoveryChallenges[challengeId] = challenge.copyWith(isCompleted: true);
      AppLogger.info('AccountIdentity', 'Recovery challenge $challengeId verified successfully');
      return true;
    } else {
      _recoveryChallenges[challengeId] =
          challenge.copyWith(attemptCount: challenge.attemptCount + 1);
      return false;
    }
  }

  /// ACCNT-002: Links guest account data to authenticated account.
  GuestLinkingResult linkGuestAccount({
    required String guestUserId,
    required String targetUserId,
    required GuestLinkingStrategy strategy,
    required Map<String, dynamic> guestData,
    required Map<String, dynamic> targetData,
  }) {
    final guestMemories = (guestData['memories'] as List?)?.length ?? 0;
    final guestChats = (guestData['chatHistory'] as List?)?.length ?? 0;

    final merged = <String, dynamic>{};
    if (strategy == GuestLinkingStrategy.mergePreservingBoth) {
      merged.addAll(targetData);
      guestData.forEach((k, v) {
        if (!merged.containsKey(k)) {
          merged[k] = v;
        } else if (v is List && merged[k] is List) {
          merged[k] = [...merged[k] as List, ...v];
        }
      });
    } else if (strategy == GuestLinkingStrategy.preferGuestData) {
      merged.addAll(targetData);
      merged.addAll(guestData);
    } else {
      merged.addAll(guestData);
      merged.addAll(targetData);
    }

    AppLogger.info('AccountIdentity', 'Guest $guestUserId linked to $targetUserId with strategy ${strategy.name}');
    return GuestLinkingResult(
      success: true,
      guestUserId: guestUserId,
      linkedUserId: targetUserId,
      transferredMemoriesCount: guestMemories,
      transferredChatCount: guestChats,
      mergedPreferences: merged,
      auditMessage: 'Guest assets safely preserved and migrated to permanent account.',
    );
  }

  /// ACCNT-003, ACCNT-015: Enforces complete cache and memory purge on account switch.
  void switchAccount({
    required String previousUserId,
    required String newUserId,
    required Map<String, dynamic> inMemoryCache,
  }) {
    AppLogger.info('AccountIdentity', 'Switching account from $previousUserId to $newUserId');
    
    // Purge in-memory state
    inMemoryCache.clear();

    // Trigger all registered custom purgers
    for (final handler in _cachePurgeHandlers) {
      try {
        handler(previousUserId);
      } catch (e) {
        AppLogger.error('AccountIdentity', 'Error during cache purge handler: $e');
      }
    }
  }

  /// ACCNT-004: Evaluates pending sync items prior to user sign-out.
  PendingSyncSignOutPolicy evaluateSignOutWithPendingSync({
    required int pendingItemCount,
    required bool userRequestedForceSignOut,
  }) {
    if (pendingItemCount == 0) {
      return PendingSyncSignOutPolicy.blockUntilSyncCompletes; // Clean sign out
    }
    if (userRequestedForceSignOut) {
      return PendingSyncSignOutPolicy.stashPendingForNextLogin;
    }
    return PendingSyncSignOutPolicy.promptUserForConfirmation;
  }

  /// ACCNT-005: Initiates explicit account deletion with unambiguous confirmation & grace period.
  AccountDeletionRecord requestAccountDeletion({
    required String userId,
    Duration gracePeriod = const Duration(days: 14),
  }) {
    final now = DateTime.now();
    final deletionId = 'DEL-${now.millisecondsSinceEpoch}';
    final token = 'REV-${Random().nextInt(999999)}';

    final record = AccountDeletionRecord(
      deletionId: deletionId,
      userId: userId,
      phase: AccountDeletionPhase.confirmationRequested,
      requestedAt: now,
      gracePeriodExpiresAt: now.add(gracePeriod),
      confirmationPinVerified: false,
      revocationToken: token,
    );

    _deletionRecords[userId] = record;
    return record;
  }

  AccountDeletionRecord confirmAccountDeletion({
    required String userId,
    required bool userConfirmed,
  }) {
    final rec = _deletionRecords[userId];
    if (rec == null || !userConfirmed) {
      throw StateError('Cannot confirm deletion without active request and explicit consent');
    }

    final confirmed = AccountDeletionRecord(
      deletionId: rec.deletionId,
      userId: rec.userId,
      phase: AccountDeletionPhase.inGracePeriod,
      requestedAt: rec.requestedAt,
      gracePeriodExpiresAt: rec.gracePeriodExpiresAt,
      confirmationPinVerified: true,
      revocationToken: rec.revocationToken,
    );

    _deletionRecords[userId] = confirmed;
    // ACCNT-006: Invalidate active sessions immediately upon deletion confirmation
    invalidateAllSessions(userId, reason: 'Account deletion initiated');
    return confirmed;
  }

  bool revokeAccountDeletion({required String userId, required String revocationToken}) {
    final rec = _deletionRecords[userId];
    if (rec == null || !rec.canRevoke) return false;

    if (rec.revocationToken == revocationToken) {
      _deletionRecords[userId] = AccountDeletionRecord(
        deletionId: rec.deletionId,
        userId: rec.userId,
        phase: AccountDeletionPhase.revokedAndRestored,
        requestedAt: rec.requestedAt,
        gracePeriodExpiresAt: rec.gracePeriodExpiresAt,
        confirmationPinVerified: false,
      );
      return true;
    }
    return false;
  }

  AccountDeletionRecord? getDeletionRecord(String userId) => _deletionRecords[userId];

  /// ACCNT-006, ACCNT-011: Session registry and multi-device invalidation.
  void registerSession(String userId, String sessionId, String deviceLabel) {
    final sessions = _userSessions.putIfAbsent(userId, () => []);
    sessions.add(DeviceSessionRecord(
      sessionId: sessionId,
      userId: userId,
      deviceLabel: deviceLabel,
      issuedAt: DateTime.now(),
      lastActiveAt: DateTime.now(),
    ));
  }

  void invalidateAllSessions(String userId, {String reason = 'Sign-out all devices'}) {
    final sessions = _userSessions[userId];
    if (sessions != null) {
      _userSessions[userId] = sessions.map((s) => s.copyWith(isRevoked: true)).toList();
      AppLogger.info('AccountIdentity', 'All sessions invalidated for $userId. Reason: $reason');
    }
  }

  bool isSessionValid(String userId, String sessionId) {
    final sessions = _userSessions[userId];
    if (sessions == null) return false;
    final match = sessions.firstWhere(
      (s) => s.sessionId == sessionId,
      orElse: () => DeviceSessionRecord(
        sessionId: '',
        userId: '',
        deviceLabel: '',
        issuedAt: DateTime.now(),
        lastActiveAt: DateTime.now(),
        isRevoked: true,
      ),
    );
    return match.sessionId.isNotEmpty && !match.isRevoked;
  }

  /// ACCNT-007: Handles credential refresh without infinite redirect loops.
  bool recordTokenRefreshAttempt({required String userId, required bool succeeded}) {
    final now = DateTime.now();
    _lastRefreshAttempt[userId] = now;

    if (succeeded) {
      _consecutiveRefreshFailures[userId] = 0;
      return true;
    }

    final fails = (_consecutiveRefreshFailures[userId] ?? 0) + 1;
    _consecutiveRefreshFailures[userId] = fails;

    // Cap at 3 consecutive failed attempts, preventing infinite redirect loop
    if (fails >= 3) {
      AppLogger.warn('AccountIdentity', 'Token refresh loop terminated for $userId after $fails failures');
      return false; // Tells auth layer to force interactive login instead of looping
    }
    return true;
  }

  /// ACCNT-009: Provides recovery guidance for expired email verification or sign-in magic links.
  Map<String, dynamic> evaluateVerificationLink({
    required DateTime linkIssuedAt,
    Duration linkValidity = const Duration(minutes: 15),
  }) {
    final now = DateTime.now();
    final isExpired = now.isAfter(linkIssuedAt.add(linkValidity));

    if (isExpired) {
      return {
        'isValid': false,
        'status': 'expired',
        'guidance': 'This sign-in link expired after ${linkValidity.inMinutes} minutes. Request a new one to continue safely.',
        'canRequestResend': true,
      };
    }

    return {
      'isValid': true,
      'status': 'valid',
      'guidance': 'Link is valid. You may complete sign-in.',
      'canRequestResend': false,
    };
  }

  /// ACCNT-010: Protects auth & recovery endpoints from brute force and automated spam.
  bool checkRateLimit({
    required String targetKey,
    int maxAttempts = 5,
    Duration window = const Duration(minutes: 10),
  }) {
    final limiter = _rateLimiters.putIfAbsent(targetKey, () => AuthRateLimitWindow(targetKey));
    final count = limiter.cleanAndCountAttempts(window);

    if (count >= maxAttempts) {
      AppLogger.warn('AccountIdentity', 'Rate limit exceeded for $targetKey: $count attempts');
      return false; // Throttled
    }

    limiter.attemptTimestamps.add(DateTime.now());
    return true; // Allowed
  }

  /// ACCNT-013: Guards sensitive actions against stale authentication sessions.
  bool isReauthenticationRequired({
    required DateTime lastAuthenticatedAt,
    required ProtectedSensitiveAction action,
    Duration freshThreshold = const Duration(minutes: 5),
  }) {
    final now = DateTime.now();
    final age = now.difference(lastAuthenticatedAt);
    return age > freshThreshold;
  }

  /// ACCNT-014: Preserves user intent when authentication is requested mid-action.
  void preserveWorkflowIntent({
    required String intentId,
    required String targetRoute,
    required Map<String, dynamic> arguments,
  }) {
    _deferredWorkflowIntents[intentId] = DeferredWorkflowIntent(
      intentId: intentId,
      targetRoute: targetRoute,
      routeArguments: arguments,
      createdTimestamp: DateTime.now(),
    );
  }

  DeferredWorkflowIntent? consumeWorkflowIntent(String intentId) {
    final intent = _deferredWorkflowIntents.remove(intentId);
    if (intent != null && !intent.isExpired) {
      return intent;
    }
    return null;
  }

  /// ACCNT-015: Validates data isolation when a new account is registered or logged in.
  bool verifyAccountDataIsolation({
    required String previousUserId,
    required String newUserId,
    required Map<String, dynamic> activeStorage,
  }) {
    if (previousUserId == newUserId) return true;
    for (final key in activeStorage.keys) {
      if (key.contains(previousUserId)) {
        return false; // Leaked key detected
      }
    }
    return true;
  }

  void _initDataBoundaries() {
    _dataBoundaries.addAll([
      const DataLocationBoundary(
        dataItemName: 'TTS Voice Audio Cache',
        category: StorageLocationCategory.localOnly,
        description: 'Downloaded speech synthesis audio files stored locally to save bandwidth.',
        persistsOnDeviceAcrossSignOut: false,
      ),
      const DataLocationBoundary(
        dataItemName: 'Unsent Chat Drafts',
        category: StorageLocationCategory.localOnly,
        description: 'Draft messages written on this device that have not been sent.',
        persistsOnDeviceAcrossSignOut: false,
      ),
      const DataLocationBoundary(
        dataItemName: 'Companion Memories and Facts',
        category: StorageLocationCategory.cloudSyncedAccount,
        description: 'Learned companion facts, intimacy levels, and personality customizations.',
        persistsOnDeviceAcrossSignOut: true,
      ),
      const DataLocationBoundary(
        dataItemName: 'Purchased Outfits and Themes',
        category: StorageLocationCategory.cloudSyncedAccount,
        description: 'Entitlements, unlockables, and subscription active status.',
        persistsOnDeviceAcrossSignOut: true,
      ),
    ]);
  }
}
