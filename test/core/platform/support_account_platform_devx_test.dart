import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/support/user_support_coordinator.dart';
import 'package:anime_waifu/core/account/account_identity_coordinator.dart';
import 'package:anime_waifu/core/platform/device_integration_coordinator.dart';
import 'package:anime_waifu/core/devx/developer_workflow_coordinator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('UserSupportCoordinator (SUPPORT-001 through SUPPORT-015)', () {
    late UserSupportCoordinator coordinator;

    setUp(() {
      coordinator = UserSupportCoordinator();
    });

    test('SUPPORT-001 & SUPPORT-002: Create problem report and review diagnostic data', () {
      final bundle = DiagnosticDataBundle({'device': 'Pixel 8', 'authToken': 'secret123', 'screen': 'chat'});
      bundle.addDiagnostic('customLog', 'Sensitive email user@example.com logged in');

      // Review & remove non-relevant diagnostic item
      expect(bundle.allItems.length, 4);
      final removed = bundle.removeDiagnostic('screen');
      expect(removed, isTrue);

      final exported = bundle.exportRedactedData();
      expect(exported['authToken'], equals('[REDACTED_PII]'));
      expect(exported['customLog'], contains('[REDACTED_EMAIL]'));

      final report = coordinator.createProblemReport(
        category: 'sync',
        userDescription: 'Sync failed for user@example.com with Bearer eyJhbGciOi.token',
        supportIdentifier: 'SUP-TEST-1234',
        userConsentGiven: true,
        diagnosticBundle: bundle,
      );

      expect(report.reportId, startsWith('REP-'));
      expect(report.supportIdentifier, equals('SUP-TEST-1234'));
      expect(report.userDescription, contains('[REDACTED_EMAIL]'));
      expect(report.userDescription, contains('[REDACTED_BEARER]'));
      expect(report.userConsentGiven, isTrue);
    });

    test('SUPPORT-003: Non-PII support identifier generation', () {
      final id1 = coordinator.generateSupportIdentifier();
      final id2 = coordinator.generateSupportIdentifier();

      expect(id1, matches(r'^SUP-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}$'));
      expect(id2, matches(r'^SUP-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}$'));
      expect(id1, isNot(equals(id2)));
    });

    test('SUPPORT-004: Severity levels and incident ownership', () {
      final sev0 = IncidentOwnership.defaults[SupportIncidentSeverity.sev0Critical]!;
      expect(sev0.maxResponseMinutes, equals(15));
      expect(sev0.primaryRole, contains('Site Reliability'));

      final sev2 = IncidentOwnership.defaults[SupportIncidentSeverity.sev2Medium]!;
      expect(sev2.maxResponseMinutes, equals(240));
    });

    test('SUPPORT-005 & SUPPORT-015: Operational runbooks and review schedules', () {
      final startupRb = coordinator.getRunbook('startupFailure');
      expect(startupRb, isNotNull);
      expect(startupRb!.triageSteps, isNotEmpty);
      expect(startupRb.mitigationActions, isNotEmpty);
      expect(startupRb.isReviewOverdue(), isFalse);

      final overdueList = coordinator.getOverdueRunbooks(asOf: DateTime.now().add(const Duration(days: 120)));
      expect(overdueList, isNotEmpty);
    });

    test('SUPPORT-006: Service degradation status', () {
      expect(coordinator.hasActiveDegradation, isFalse);
      coordinator.updateSubsystemStatus('billing', HealthStatus.degraded, 'Play Store latency spike');
      expect(coordinator.hasActiveDegradation, isTrue);
      final billing = coordinator.getSubsystemStatus('billing');
      expect(billing?.status, equals(HealthStatus.degraded));
    });

    test('SUPPORT-007 & SUPPORT-011: Bounded diagnostic logs with automatic redaction', () {
      coordinator.clearLogs();
      for (int i = 0; i < 120; i++) {
        coordinator.addLogEntry('Test', 'User pass: secret_pass_$i and email test$i@test.com');
      }

      // Max entries capped at 100
      expect(coordinator.boundedLogs.length, equals(UserSupportCoordinator.maxLogEntries));
      // Oldest entries evicted
      expect(coordinator.boundedLogs.first.message, contains('[REDACTED_EMAIL]'));

      final crash = coordinator.buildSanitizedCrashReport(
        errorType: 'FormatException',
        message: 'Error with apiKey=ABCDEF1234567890XYZ',
        stackTrace: StackTrace.current,
        extraContext: {'token': 'secret_jwt', 'os': 'Android 14'},
      );
      expect(crash['sanitizedMessage'], contains('[REDACTED_KEY]'));
      expect((crash['context'] as Map)['token'], equals('[REDACTED]'));
    });

    test('SUPPORT-008: User-facing self-service recovery actions', () async {
      final res = await coordinator.executeSelfServiceRecovery(SelfServiceRecoveryType.clearLocalSyncCache);
      expect(res['status'], equals('success'));
      expect(res['action'], equals('clearLocalSyncCache'));
    });

    test('SUPPORT-009: Privacy and deletion requests tracking', () {
      final priv = coordinator.submitPrivacyDeletionRequest(
        supportIdentifier: 'SUP-USER-ABCD',
        requestType: 'account_deletion',
        justification: 'GDPR right to be forgotten for user@domain.com',
      );
      expect(priv.requestId, startsWith('PRIV-'));
      expect(priv.justification, contains('[REDACTED_EMAIL]'));
      expect(priv.complianceDeadline.difference(priv.requestedAt).inDays, equals(30));
    });

    test('SUPPORT-010: Incident timeline and impact tracking', () {
      coordinator.trackIncident(
        incidentId: 'INC-2026-01',
        severity: SupportIncidentSeverity.sev1High,
        title: 'Auth latency spike',
        affectedSubsystem: 'auth',
        affectedUserEstimate: 450,
        initialSummary: '504 Gateway Timeouts reported',
        reporter: 'OpsBot',
      );

      coordinator.appendIncidentTimeline('INC-2026-01', 'mitigated', 'Traffic rerouted to secondary cluster', 'SRE Lead');
      coordinator.resolveIncident('INC-2026-01', 'Connection pool saturation', ['Increase max pool size']);

      final inc = coordinator.getIncident('INC-2026-01');
      expect(inc, isNotNull);
      expect(inc!.isResolved, isTrue);
      expect(inc.timeline.length, equals(3));
      expect(inc.followUpActionItems, contains('Increase max pool size'));
    });

    test('SUPPORT-012: Outage communication templates', () {
      final rendered = coordinator.renderOutageNotice('outage_banner', {
        'service': 'Cloud Sync',
        'action': 'Your offline edits remain securely stored.',
      });
      expect(rendered, contains('[Service Notice: Cloud Sync Degraded]'));
      expect(rendered, contains('Your offline edits remain securely stored.'));
    });

    test('SUPPORT-013 & SUPPORT-014: Incident regressions and locked-out flow', () {
      coordinator.registerIncidentRegressionTest('INC-2026-01', 'AuthTimeoutRegressionTest');
      expect(coordinator.hasRegressionTest('INC-2026-01'), isTrue);
      expect(coordinator.hasRegressionTest('INC-NONE'), isFalse);

      final lockedOut = coordinator.getLockedOutSupportFlow();
      expect(lockedOut['alternativeSupportAvailable'], isTrue);
      expect(lockedOut['allowStoreReceiptProof'], isTrue);
    });
  });

  group('AccountIdentityCoordinator (ACCNT-001 through ACCNT-015)', () {
    late AccountIdentityCoordinator coordinator;

    setUp(() {
      coordinator = AccountIdentityCoordinator();
    });

    test('ACCNT-001: Secondary account recovery challenge and verification', () {
      final challenge = coordinator.initiateAccountRecovery(
        targetIdentifier: 'recovery_user@mail.com',
        method: AccountRecoveryMethod.backupEmail,
      );
      expect(challenge.verificationToken.length, equals(6));
      expect(challenge.isExpired, isFalse);

      final wrongAttempt = coordinator.verifyRecoveryChallenge(challenge.challengeId, '000000');
      expect(wrongAttempt, isFalse);

      final correctAttempt = coordinator.verifyRecoveryChallenge(challenge.challengeId, challenge.verificationToken);
      expect(correctAttempt, isTrue);
    });

    test('ACCNT-002: Guest account linking preserving memories and chats', () {
      final guestData = {
        'memories': ['Prefers green tea', 'Birthday in April'],
        'chatHistory': ['Hello waifu', 'Good morning!'],
        'theme': 'sakura_bloom',
      };
      final targetData = {
        'memories': ['Likes jazz music'],
        'accountTier': 'premium',
      };

      final result = coordinator.linkGuestAccount(
        guestUserId: 'guest_999',
        targetUserId: 'user_auth_123',
        strategy: GuestLinkingStrategy.mergePreservingBoth,
        guestData: guestData,
        targetData: targetData,
      );

      expect(result.success, isTrue);
      expect(result.transferredMemoriesCount, equals(2));
      expect(result.transferredChatCount, equals(2));
      expect(result.mergedPreferences['accountTier'], equals('premium'));
      expect((result.mergedPreferences['memories'] as List).length, equals(3));
    });

    test('ACCNT-003: Account switch purges previous user cache', () {
      final cache = {'user_old': 'data_old', 'session_token': 'xyz'};
      bool customPurged = false;

      coordinator.registerCachePurgeHandler((prevId) {
        if (prevId == 'user_old') customPurged = true;
      });

      coordinator.switchAccount(
        previousUserId: 'user_old',
        newUserId: 'user_new',
        inMemoryCache: cache,
      );

      expect(cache.isEmpty, isTrue);
      expect(customPurged, isTrue);
    });

    test('ACCNT-004: Sign-out decision with pending sync operations', () {
      expect(
        coordinator.evaluateSignOutWithPendingSync(pendingItemCount: 0, userRequestedForceSignOut: false),
        equals(PendingSyncSignOutPolicy.blockUntilSyncCompletes),
      );
      expect(
        coordinator.evaluateSignOutWithPendingSync(pendingItemCount: 5, userRequestedForceSignOut: false),
        equals(PendingSyncSignOutPolicy.promptUserForConfirmation),
      );
      expect(
        coordinator.evaluateSignOutWithPendingSync(pendingItemCount: 5, userRequestedForceSignOut: true),
        equals(PendingSyncSignOutPolicy.stashPendingForNextLogin),
      );
    });

    test('ACCNT-005 & ACCNT-006: Account deletion states and multi-device invalidation', () {
      coordinator.registerSession('user_to_delete', 'sess_phone', 'Pixel 8');
      coordinator.registerSession('user_to_delete', 'sess_tablet', 'Galaxy Tab');
      expect(coordinator.isSessionValid('user_to_delete', 'sess_phone'), isTrue);

      final req = coordinator.requestAccountDeletion(userId: 'user_to_delete');
      expect(req.phase, equals(AccountDeletionPhase.confirmationRequested));

      final confirmed = coordinator.confirmAccountDeletion(userId: 'user_to_delete', userConfirmed: true);
      expect(confirmed.phase, equals(AccountDeletionPhase.inGracePeriod));
      expect(confirmed.canRevoke, isTrue);

      // Sessions invalidated immediately upon confirmation
      expect(coordinator.isSessionValid('user_to_delete', 'sess_phone'), isFalse);
      expect(coordinator.isSessionValid('user_to_delete', 'sess_tablet'), isFalse);

      // Revocation within grace period
      final revoked = coordinator.revokeAccountDeletion(
        userId: 'user_to_delete',
        revocationToken: confirmed.revocationToken!,
      );
      expect(revoked, isTrue);
      expect(coordinator.getDeletionRecord('user_to_delete')?.phase, equals(AccountDeletionPhase.revokedAndRestored));
    });

    test('ACCNT-007: Token refresh loop guard caps consecutive failures', () {
      expect(coordinator.recordTokenRefreshAttempt(userId: 'user1', succeeded: false), isTrue);
      expect(coordinator.recordTokenRefreshAttempt(userId: 'user1', succeeded: false), isTrue);
      // 3rd failure terminates loop to avoid infinite redirects
      expect(coordinator.recordTokenRefreshAttempt(userId: 'user1', succeeded: false), isFalse);

      // Success resets failure count
      expect(coordinator.recordTokenRefreshAttempt(userId: 'user1', succeeded: true), isTrue);
    });

    test('ACCNT-008: Local vs cloud-synced data boundaries', () {
      final boundaries = coordinator.dataBoundaries;
      expect(boundaries.any((b) => b.category == StorageLocationCategory.localOnly), isTrue);
      expect(boundaries.any((b) => b.category == StorageLocationCategory.cloudSyncedAccount), isTrue);
    });

    test('ACCNT-009: Expired magic link recovery guidance', () {
      final expired = coordinator.evaluateVerificationLink(
        linkIssuedAt: DateTime.now().subtract(const Duration(minutes: 20)),
      );
      expect(expired['isValid'], isFalse);
      expect(expired['canRequestResend'], isTrue);

      final valid = coordinator.evaluateVerificationLink(
        linkIssuedAt: DateTime.now().subtract(const Duration(minutes: 5)),
      );
      expect(valid['isValid'], isTrue);
    });

    test('ACCNT-010: Rate limiting against automated requests', () {
      const key = 'device_ip_192_168_1_1';
      for (int i = 0; i < 5; i++) {
        expect(coordinator.checkRateLimit(targetKey: key, maxAttempts: 5), isTrue);
      }
      expect(coordinator.checkRateLimit(targetKey: key, maxAttempts: 5), isFalse);
    });

    test('ACCNT-013: Stale authentication guards for protected actions', () {
      final freshAuth = DateTime.now().subtract(const Duration(minutes: 2));
      final staleAuth = DateTime.now().subtract(const Duration(minutes: 10));

      expect(coordinator.isReauthenticationRequired(
        lastAuthenticatedAt: freshAuth,
        action: ProtectedSensitiveAction.deleteAccount,
      ), isFalse);

      expect(coordinator.isReauthenticationRequired(
        lastAuthenticatedAt: staleAuth,
        action: ProtectedSensitiveAction.deleteAccount,
      ), isTrue);
    });

    test('ACCNT-014: Mid-workflow deferred intent preservation', () {
      coordinator.preserveWorkflowIntent(
        intentId: 'intent_purchase_theme',
        targetRoute: '/checkout',
        arguments: {'themeId': 'summer_kimono'},
      );

      final consumed = coordinator.consumeWorkflowIntent('intent_purchase_theme');
      expect(consumed, isNotNull);
      expect(consumed!.targetRoute, equals('/checkout'));
      expect(consumed.routeArguments['themeId'], equals('summer_kimono'));

      expect(coordinator.consumeWorkflowIntent('intent_purchase_theme'), isNull);
    });

    test('ACCNT-015: Account data isolation verification', () {
      final storageWithLeak = {'user_alice_settings': 'ok', 'user_bob_cached_note': 'secret'};
      expect(coordinator.verifyAccountDataIsolation(
        previousUserId: 'user_bob',
        newUserId: 'user_alice',
        activeStorage: storageWithLeak,
      ), isFalse);

      final storageClean = {'user_alice_settings': 'ok'};
      expect(coordinator.verifyAccountDataIsolation(
        previousUserId: 'user_bob',
        newUserId: 'user_alice',
        activeStorage: storageClean,
      ), isTrue);
    });
  });

  group('DeviceIntegrationCoordinator (PLATFORM-001 through PLATFORM-015)', () {
    late DeviceIntegrationCoordinator coordinator;

    setUp(() {
      coordinator = DeviceIntegrationCoordinator();
    });

    test('PLATFORM-001: Android back navigation precedence', () {
      // 1. Modal dialog active -> dismiss modal
      final r1 = coordinator.handleBackPress(
        hasActiveModalDialog: true,
        routeStackDepth: 3,
        isImmersiveFullscreen: true,
      );
      expect(r1.action, equals(BackPressAction.dismissModalDialog));
      expect(r1.willExitApp, isFalse);

      // 2. Immersive mode active -> exit immersive
      final r2 = coordinator.handleBackPress(
        hasActiveModalDialog: false,
        routeStackDepth: 3,
        isImmersiveFullscreen: true,
      );
      expect(r2.action, equals(BackPressAction.exitImmersiveFullscreen));
      expect(r2.willExitApp, isFalse);

      // 3. Nested route in stack -> pop route
      final r3 = coordinator.handleBackPress(
        hasActiveModalDialog: false,
        routeStackDepth: 2,
        isImmersiveFullscreen: false,
      );
      expect(r3.action, equals(BackPressAction.popNestedRoute));
      expect(r3.willExitApp, isFalse);

      // 4. Root stack -> exit/minimize app
      final r4 = coordinator.handleBackPress(
        hasActiveModalDialog: false,
        routeStackDepth: 1,
        isImmersiveFullscreen: false,
      );
      expect(r4.action, equals(BackPressAction.minimizeOrExitApp));
      expect(r4.willExitApp, isTrue);
    });

    test('PLATFORM-002: App link routing and deferred authentication handling', () {
      // Authenticated link
      final resAuth = coordinator.resolveAppLink(
        Uri.parse('https://app.animewaifu.ai/chat/companion_1'),
        isAuthenticated: true,
        isColdStart: true,
      );
      expect(resAuth.destinationRoute, equals('/chat/companion_1'));
      expect(resAuth.requiresAuthDeferral, isFalse);

      // Unauthenticated protected link
      final resUnauth = coordinator.resolveAppLink(
        Uri.parse('https://app.animewaifu.ai/profile?tab=memories'),
        isAuthenticated: false,
        isColdStart: false,
      );
      expect(resUnauth.destinationRoute, equals('/auth/login'));
      expect(resUnauth.requiresAuthDeferral, isTrue);

      final deferred = coordinator.popDeferredAppLink();
      expect(deferred?.path, equals('/profile'));
    });

    test('PLATFORM-003: Launcher shortcuts reconciliation', () {
      coordinator.reconcileLauncherShortcuts(
        appVersion: 104,
        activeFeatureKeys: {'chat', 'voice'},
      );
      final active = coordinator.activeShortcuts;
      expect(active.any((s) => s.id == 'chat'), isTrue);
      expect(active.any((s) => s.id == 'voice'), isTrue);
      expect(active.any((s) => s.id == 'routines'), isFalse);
    });

    test('PLATFORM-004 & PLATFORM-005: Widget reboot wake and safe intent execution', () async {
      final reboot = await coordinator.handleRebootOrForceStopWake();
      expect(reboot['status'], equals('reconciled'));
      expect((reboot['rescheduledWidgets'] as List).length, equals(2));

      bool fallbackInvoked = false;
      final launched = await coordinator.safeLaunchIntent(
        intentAction: 'android.intent.action.VIEW',
        targetUri: Uri.parse('market://details?id=com.missing.app'),
        hasHandlerAvailable: false,
        fallbackAction: () async {
          fallbackInvoked = true;
        },
      );
      expect(launched, isFalse);
      expect(fallbackInvoked, isTrue);
    });

    test('PLATFORM-006: Runtime permission revocation handling', () {
      bool teardownTriggered = false;
      String notice = '';

      coordinator.handleRuntimePermissionChange(
        permission: 'android.permission.RECORD_AUDIO',
        isGranted: false,
        onFeatureTeardown: () {
          teardownTriggered = true;
        },
        onUserNotice: (msg) {
          notice = msg;
        },
      );

      expect(teardownTriggered, isTrue);
      expect(notice, contains('RECORD_AUDIO'));
    });

    test('PLATFORM-007: Foreground service compliance check', () {
      const compliantSpec = ForegroundServiceSpec(
        serviceType: 'microphone',
        notificationTitle: 'Voice Companion Active',
        notificationBody: 'Listening for conversation',
        stopActionLabel: 'Stop Voice',
        hasStopAction: true,
        channelId: 'voice_service_channel',
      );
      expect(coordinator.validateForegroundService(compliantSpec), isTrue);

      const nonCompliantSpec = ForegroundServiceSpec(
        serviceType: '',
        notificationTitle: '',
        notificationBody: 'Listening',
        stopActionLabel: '',
        hasStopAction: false,
        channelId: 'channel',
      );
      expect(coordinator.validateForegroundService(nonCompliantSpec), isFalse);
    });

    test('PLATFORM-008: Clock shift and timezone alarm adjustments', () {
      final times = [
        DateTime.now().add(const Duration(hours: 2)),
        DateTime.now().subtract(const Duration(hours: 1)),
      ];
      final shifted = coordinator.reconcileAlarmsOnClockShift(
        existingScheduledTimes: times,
        shiftDelta: const Duration(hours: -2),
      );
      expect(shifted.length, equals(2));
      for (final t in shifted) {
        expect(t.isAfter(DateTime.now().subtract(const Duration(seconds: 1))), isTrue);
      }
    });

    test('PLATFORM-009: Audio focus state transitions', () {
      bool ducked = false;
      bool paused = false;
      bool resumed = false;

      coordinator.handleAudioFocusChange(
        AudioFocusState.lossTransientCanDuck,
        onDuckVolume: () => ducked = true,
        onPauseAudio: () => paused = true,
        onResumeAudio: () => resumed = true,
      );
      expect(ducked, isTrue);

      coordinator.handleAudioFocusChange(
        AudioFocusState.lossTransient,
        onDuckVolume: () {},
        onPauseAudio: () => paused = true,
        onResumeAudio: () {},
      );
      expect(paused, isTrue);

      coordinator.handleAudioFocusChange(
        AudioFocusState.gain,
        onDuckVolume: () {},
        onPauseAudio: () {},
        onResumeAudio: () => resumed = true,
      );
      expect(resumed, isTrue);
    });

    test('PLATFORM-010: Battery optimization sync intervals', () {
      const powerSave = BatteryOptimizationProfile(
        isIgnoringBatteryOptimizations: false,
        isPowerSaveMode: true,
        isBackgroundRestricted: true,
      );
      expect(powerSave.getRecommendedSyncInterval(), equals(const Duration(minutes: 60)));

      const unrestricted = BatteryOptimizationProfile(
        isIgnoringBatteryOptimizations: true,
        isPowerSaveMode: false,
        isBackgroundRestricted: false,
      );
      expect(unrestricted.getRecommendedSyncInterval(), equals(const Duration(minutes: 15)));
    });

    test('PLATFORM-011: Configuration change font scale clamping', () {
      expect(coordinator.clampAccessibleFontScale(0.5), equals(0.8));
      expect(coordinator.clampAccessibleFontScale(1.4), equals(1.4));
      expect(coordinator.clampAccessibleFontScale(3.2), equals(2.0));
    });

    test('PLATFORM-012: Safe platform-channel invoke fallback', () async {
      final result = await coordinator.safePlatformChannelCall<String>(
        methodCall: () async => throw MissingPluginException('Plugin not found'),
        fallbackValue: 'safe_fallback',
        methodName: 'getBatteryHealth',
      );
      expect(result, equals('safe_fallback'));
    });

    test('PLATFORM-013: Clipboard and share-sheet content sanitization', () {
      final sanitized = coordinator.sanitizeClipboardOrShareContent(
        'Check out my companion user@mail.com with Bearer eyJhbGci.token',
      );
      expect(sanitized, contains('[EMAIL]'));
      expect(sanitized, contains('[TOKEN]'));

      final sensitiveMasked = coordinator.sanitizeClipboardOrShareContent(
        'Secret recovery token: 998877',
        isSensitive: true,
      );
      expect(sensitiveMasked, equals('[SENSITIVE_CONTENT_MASKED]'));
    });

    test('PLATFORM-014: Scoped storage access resolution', () {
      final scopedPath = coordinator.resolveStorageAccessPath(
        androidSdk: 34,
        fileType: 'avatars',
        internalAppPath: '/data/user/0/com.o2.waifu',
      );
      expect(scopedPath, equals('/data/user/0/com.o2.waifu/media/avatars'));

      final legacyPath = coordinator.resolveStorageAccessPath(
        androidSdk: 28,
        fileType: 'avatars',
        internalAppPath: '/data/user/0/com.o2.waifu',
      );
      expect(legacyPath, contains('Download/AnimeWaifu'));
    });

    test('PLATFORM-015: OEM background quirk workarounds', () {
      final xiaomi = coordinator.getOemQuirks(OemBrand.xiaomi);
      expect(xiaomi.aggressiveBackgroundKill, isTrue);
      expect(xiaomi.customAutostartPermissionRequired, isTrue);
      expect(xiaomi.userGuidanceInstructions, contains('Autostart'));

      final pixel = coordinator.getOemQuirks(OemBrand.googlePixel);
      expect(pixel.aggressiveBackgroundKill, isFalse);
    });
  });

  group('DeveloperWorkflowCoordinator (DEVX-001 through DEVX-015)', () {
    late DeveloperWorkflowCoordinator coordinator;

    setUp(() {
      coordinator = DeveloperWorkflowCoordinator();
    });

    test('DEVX-001 & DEVX-002: Environment prerequisites and unified presubmit command', () {
      final env = coordinator.verifyDeveloperEnvironment(
        detectedFlutterVersion: '3.24.3',
        detectedDartVersion: '3.5.2',
        detectedJavaVersion: '17.0.9',
        detectedAndroidSdkApi: 34,
      );
      expect(env['isReady'], isTrue);
      expect((env['issues'] as List).isEmpty, isTrue);

      final cmd = coordinator.getUnifiedPresubmitCommand();
      expect(cmd, contains('dart format --set-exit-if-changed .'));
      expect(cmd, contains('flutter analyze'));
      expect(cmd, contains('flutter test'));
    });

    test('DEVX-003 & DEVX-004: Generated file mutation detection', () {
      const validGenerated = '// GENERATED CODE - DO NOT MODIFY BY HAND\nclass GeneratedClass {}';
      const tamperedGenerated = '// Hand-written changes here\nclass CustomClass {}';

      expect(coordinator.verifyGeneratedFileIntegrity(
        filePath: 'lib/models/companion.g.dart',
        fileContent: validGenerated,
        isGeneratedTarget: true,
      ), isTrue);

      expect(coordinator.verifyGeneratedFileIntegrity(
        filePath: 'lib/models/companion.g.dart',
        fileContent: tamperedGenerated,
        isGeneratedTarget: true,
      ), isFalse);
    });

    test('DEVX-005 & DEVX-006: Toolchain version pinning and tiered presubmit gates', () {
      expect(coordinator.validateToolchainPinning(
        localFlutterVersion: '3.24.3',
        ciPinnedFlutterVersion: '3.24.0',
      ), isTrue);

      expect(coordinator.validateToolchainPinning(
        localFlutterVersion: '3.22.0',
        ciPinnedFlutterVersion: '3.24.0',
      ), isFalse);

      final fastSteps = coordinator.getStepsForTier(PresubmitGateTier.fastLocalGate);
      expect(fastSteps.length, greaterThanOrEqualTo(3));
      expect(fastSteps.any((s) => s.stepId == 'step_analyze'), isTrue);
    });

    test('DEVX-007: Clear CI failure report formatting', () {
      final report = coordinator.createCiFailureReport(
        jobName: 'analyze-and-test',
        command: 'flutter analyze',
        rawLogOutput: 'lib/core/sample.dart:42:10 • Undefined name "xyz"',
      );
      expect(report.failingFile, equals('lib/core/sample.dart'));
      expect(report.failingLine, equals(42));
      final annotation = report.formatForGitHubAnnotations();
      expect(annotation, contains('::error file=lib/core/sample.dart,line=42,'));
      expect(annotation, contains('Action: Run "flutter analyze"'));
    });

    test('DEVX-008: Dependency cache key calculation', () {
      final key1 = coordinator.computeDependencyCacheKey(
        pubspecLockContent: 'packages: test: 1.0.0',
        osName: 'ubuntu',
        flutterVersion: '3.24.3',
      );
      final key2 = coordinator.computeDependencyCacheKey(
        pubspecLockContent: 'packages: test: 1.0.1',
        osName: 'ubuntu',
        flutterVersion: '3.24.3',
      );
      expect(key1, startsWith('cache-ubuntu-3.24.3-'));
      expect(key1, isNot(equals(key2)));
    });

    test('DEVX-009: Environment variable validation without printing secrets', () {
      final specs = [
        const EnvironmentSecretSpec(key: 'DATABASE_URL', isSecret: false, minLength: 5),
        const EnvironmentSecretSpec(key: 'API_SECRET_KEY', isSecret: true, minLength: 10),
      ];

      final result = coordinator.validateEnvironmentSecrets({
        'DATABASE_URL': 'postgres://localhost:5432/db',
        'API_SECRET_KEY': 'very_secret_super_token_123',
      }, specs);

      expect(result.isValid, isTrue);
      expect(result.maskedAuditLog['DATABASE_URL'], equals('postgres://localhost:5432/db'));
      expect(result.maskedAuditLog['API_SECRET_KEY'], startsWith('***'));
      expect(result.maskedAuditLog['API_SECRET_KEY'], isNot(contains('very_secret')));
    });

    test('DEVX-010: Fail-fast build step pipeline execution', () async {
      final steps = [
        const BuildPipelineStep(stepId: 'step1', stepName: 'Step 1', command: 'echo 1', tier: PresubmitGateTier.fastLocalGate),
        const BuildPipelineStep(stepId: 'step2', stepName: 'Step 2', command: 'false', tier: PresubmitGateTier.fastLocalGate),
        const BuildPipelineStep(stepId: 'step3', stepName: 'Step 3', command: 'echo 3', tier: PresubmitGateTier.fastLocalGate),
      ];

      final res = await coordinator.executeFailFastPipeline(steps, (step) async {
        return step.stepId != 'step2';
      });

      expect(res['completed'], isFalse);
      expect(res['haltedAt'], equals('step2'));
      expect((res['executedSteps'] as List).contains('step3'), isFalse);
    });

    test('DEVX-011: Maintenance scripts catalogue and deprecation replacements', () {
      final oldScript = coordinator.getScriptInfo('scripts/old_test_runner.sh');
      expect(oldScript, isNotNull);
      expect(oldScript!.isDeprecated, isTrue);
      expect(oldScript.replacementCommand, equals('scripts/presubmit.sh'));

      final active = coordinator.activeScripts;
      expect(active.any((s) => s.scriptPath == 'scripts/presubmit.sh'), isTrue);
    });

    test('DEVX-012: Dependency upgrade review policy tiers', () {
      final patchPolicy = coordinator.getUpgradePolicy(DependencyUpgradeType.patchBump);
      expect(patchPolicy.requiresArchitectureSignoff, isFalse);

      final majorPolicy = coordinator.getUpgradePolicy(DependencyUpgradeType.majorBreakingBump);
      expect(majorPolicy.requiresArchitectureSignoff, isTrue);
      expect(majorPolicy.requiredApprovalRole, contains('Principal Architect'));
    });

    test('DEVX-013: SPDX license compliance audit', () {
      expect(coordinator.auditPackageLicense('MIT'), equals(LicenseComplianceStatus.compliant));
      expect(coordinator.auditPackageLicense('Apache-2.0'), equals(LicenseComplianceStatus.compliant));
      expect(coordinator.auditPackageLicense('GPL-3.0'), equals(LicenseComplianceStatus.prohibitedCopyleft));
      expect(coordinator.auditPackageLicense('CustomProprietary'), equals(LicenseComplianceStatus.requiresReview));
    });

    test('DEVX-014: Deterministic test fixture environment', () {
      final fixture = coordinator.createDeterministicEnvironment(
        fixedTime: DateTime.utc(2026, 6, 1),
        fixedSeed: 999,
      );
      expect(fixture.fixedUtcTimestamp.year, equals(2026));
      expect(fixture.fixedRandomSeed, equals(999));
      expect(fixture.disableNetworkCalls, isTrue);
    });

    test('DEVX-015: Hermetic clean build check', () {
      final dirtyCheck = coordinator.verifyHermeticBuild(
        untrackedBuildFiles: ['android/app/build/intermediates/dirty.class'],
        hasStaleLocalCaches: true,
      );
      expect(dirtyCheck['isHermetic'], isFalse);
      expect((dirtyCheck['issues'] as List).length, equals(2));

      final cleanCheck = coordinator.verifyHermeticBuild(
        untrackedBuildFiles: [],
        hasStaleLocalCaches: false,
      );
      expect(cleanCheck['isHermetic'], isTrue);
    });
  });
}
