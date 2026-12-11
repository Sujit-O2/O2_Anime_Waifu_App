import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/network/network_integration_coordinator.dart';
import 'package:anime_waifu/core/notifiers/notification_reminder_coordinator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Networking and Integration Issue Inventory (NET-001 through NET-020)', () {
    late NetworkIntegrationCoordinator coordinator;

    setUp(() {
      coordinator = NetworkIntegrationCoordinator.instance;
      coordinator.reset();
    });

    test('NET-001: Review all network calls for timeout, retry, and offline handling', () async {
      // Offline handling
      coordinator.updateNetworkQuality(NetworkQuality.offline);
      final offlineResult = await coordinator.executeRequest(
        action: () async => 'success',
        endpoint: 'https://api.waifu.app/user',
      );
      expect(offlineResult.isSuccess, isFalse);
      expect(offlineResult.error?.type, NetworkErrorType.offline);

      // Back online with timeout and successful response
      coordinator.updateNetworkQuality(NetworkQuality.wifi);
      final onlineResult = await coordinator.executeRequest(
        action: () async => 'waifu_data',
        endpoint: 'https://api.waifu.app/user',
        timeout: const Duration(seconds: 2),
      );
      expect(onlineResult.isSuccess, isTrue);
      expect(onlineResult.data, 'waifu_data');
    });

    test('NET-002: Centralized error handling for HTTP and platform failures', () {
      final error404 = coordinator.handleError(
        'Not found error',
        endpoint: '/api/v1/missing',
        statusCode: 404,
      );
      expect(error404.type, NetworkErrorType.notFound);
      expect(error404.statusCode, 404);
      expect(error404.isRetryable, isFalse);

      final error503 = coordinator.handleError(
        'Service overloaded',
        endpoint: '/api/v1/busy',
        statusCode: 503,
      );
      expect(error503.type, NetworkErrorType.serviceUnavailable);
      expect(error503.isRetryable, isTrue);

      final platformError = coordinator.handleError(
        PlatformException(code: 'BRIDGE_ERR', message: 'Channel failed'),
        endpoint: 'bridge://native',
      );
      expect(platformError.type, NetworkErrorType.platformBridgeError);
    });

    test('NET-003: Guard all API responses against malformed or unexpected payloads', () {
      // Null body
      final nullResult = coordinator.guardApiResponse<Map<String, dynamic>>(
        null,
        parser: (json) => json,
        fallback: {'default': true},
      );
      expect(nullResult.isFallback, isTrue);
      expect(nullResult.data?['default'], isTrue);

      // HTML error string instead of JSON
      final htmlResult = coordinator.guardApiResponse<String>(
        '<html><head><title>502 Bad Gateway</title></head><body>Error</body></html>',
        parser: (json) => json['msg'] as String,
        fallback: 'fallback_msg',
      );
      expect(htmlResult.isFallback, isTrue);
      expect(htmlResult.data, 'fallback_msg');

      // Valid JSON string
      final validResult = coordinator.guardApiResponse<String>(
        '{"name": "Waifu", "level": 10}',
        parser: (json) => json['name'] as String,
      );
      expect(validResult.isSuccess, isTrue);
      expect(validResult.data, 'Waifu');
    });

    test('NET-004: Improve retry logic for flaky network conditions with exponential backoff', () async {
      int attempts = 0;
      const retryPolicy = RetryPolicy(
        maxRetries: 2,
        initialDelay: Duration(milliseconds: 10),
        maxDelay: Duration(milliseconds: 50),
      );

      final result = await coordinator.executeRequest<String>(
        action: () async {
          attempts++;
          if (attempts < 3) {
            throw TimeoutException('Simulated flaky connection');
          }
          return 'recovered_data';
        },
        retryPolicy: retryPolicy,
        endpoint: '/api/flaky',
      );

      expect(attempts, 3);
      expect(result.isSuccess, isTrue);
      expect(result.data, 'recovered_data');
    });

    test('NET-005 & NET-006: Sync job deduplication and race condition coalescing', () async {
      int executionCount = 0;

      Future<String> longRunningTask() async {
        executionCount++;
        await Future.delayed(const Duration(milliseconds: 50));
        return 'sync_finished';
      }

      // Launch 2 simultaneous calls with the same jobId
      final future1 = coordinator.executeSyncJob(
        jobId: 'sync_user_profile',
        syncTask: longRunningTask,
      );
      final future2 = coordinator.executeSyncJob(
        jobId: 'sync_user_profile',
        syncTask: longRunningTask,
      );

      final results = await Future.wait([future1, future2]);

      expect(results[0].isSuccess, isTrue);
      expect(results[1].isSuccess, isTrue);
      expect(results[0].data, 'sync_finished');
      expect(results[1].data, 'sync_finished');
      // Task was coalesced into a single execution
      expect(executionCount, 1);
    });

    test('NET-007: Add clearer offline and degraded service behavior', () {
      coordinator.updateNetworkQuality(NetworkQuality.wifi);
      expect(coordinator.serviceStatus, NetworkServiceStatus.online);

      coordinator.updateNetworkQuality(NetworkQuality.degraded);
      expect(coordinator.serviceStatus, NetworkServiceStatus.degraded);

      coordinator.updateNetworkQuality(NetworkQuality.offline);
      expect(coordinator.serviceStatus, NetworkServiceStatus.offline);
    });

    test('NET-008: Prevent sync loops caused by repeated status polling', () async {
      int callCount = 0;

      Future<int> checkStatus() async {
        callCount++;
        return 42; // Unchanging status
      }

      // Poll 5 times with unchanged status
      for (int i = 0; i < 5; i++) {
        final res = await coordinator.pollStatus(
          pollKey: 'job_status_check',
          fetchStatus: checkStatus,
          hasChanged: (status) => false,
          maxConsecutiveUnchanged: 3,
        );
        if (i < 3) {
          expect(res.isSuccess, isTrue);
        }
      }

      // The 4th and 5th polls trip the circuit breaker and are prevented
      final blockedPoll = await coordinator.pollStatus(
        pollKey: 'job_status_check',
        fetchStatus: checkStatus,
        hasChanged: (status) => false,
        maxConsecutiveUnchanged: 3,
      );
      expect(blockedPoll.isSuccess, isFalse);
      expect(blockedPoll.error?.type, NetworkErrorType.rateLimited);
      expect(callCount, 3); // Action wasn't executed beyond threshold
    });

    test('NET-009: Timeouts and cancellation for long-running network tasks', () async {
      final token = NetworkCancellationToken();

      final future = coordinator.executeRequest<String>(
        action: () async {
          await Future.delayed(const Duration(milliseconds: 100));
          token.throwIfCancelled();
          return 'done';
        },
        cancellationToken: token,
        endpoint: '/api/cancel_me',
      );

      // Cancel immediately
      token.cancel('User navigated away');

      final result = await future;
      expect(result.isSuccess, isFalse);
      expect(result.error?.type, NetworkErrorType.cancelled);
      expect(result.error?.message, 'User navigated away');
    });

    test('NET-010: Logging around failed requests and sensitive header redaction', () async {
      final headers = {
        'Authorization': 'Bearer secret_token_123',
        'Cookie': 'session=abc456',
        'X-Api-Key': 'key_789',
        'Content-Type': 'application/json',
      };

      final sanitized = coordinator.redactHeaders(headers);
      expect(sanitized['Authorization'], '[REDACTED]');
      expect(sanitized['Cookie'], '[REDACTED]');
      expect(sanitized['X-Api-Key'], '[REDACTED]');
      expect(sanitized['Content-Type'], 'application/json');

      await coordinator.executeRequest(
        action: () async => throw Exception('Network boom'),
        endpoint: '/api/fail',
        retryPolicy: const RetryPolicy(maxRetries: 0),
      );

      expect(coordinator.networkLogs, isNotEmpty);
      expect(coordinator.networkLogs.last.url, '/api/fail');
      expect(coordinator.networkLogs.last.error, contains('Network boom'));
    });

    test('NET-011: Harden token refresh and session renewal paths', () async {
      int refreshCallCount = 0;

      Future<String> refreshToken() async {
        refreshCallCount++;
        await Future.delayed(const Duration(milliseconds: 30));
        return 'fresh_jwt_token';
      }

      // Stampede: 3 concurrent requests all needing a refreshed token
      final results = await Future.wait([
        coordinator.refreshTokenMutex(refreshAction: refreshToken),
        coordinator.refreshTokenMutex(refreshAction: refreshToken),
        coordinator.refreshTokenMutex(refreshAction: refreshToken),
      ]);

      expect(results[0], 'fresh_jwt_token');
      expect(results[1], 'fresh_jwt_token');
      expect(results[2], 'fresh_jwt_token');
      // Only one network refresh operation was performed
      expect(refreshCallCount, 1);
    });

    test('NET-012: Improve error mapping for API failures and partial response states', () {
      final res401 = coordinator.handleError('Unauthorized', statusCode: 401);
      expect(res401.type, NetworkErrorType.unauthorized);

      final res429 = coordinator.handleError('Too Many Requests', statusCode: 429);
      expect(res429.type, NetworkErrorType.rateLimited);

      final res500 = coordinator.handleError('Server Crash', statusCode: 500);
      expect(res500.type, NetworkErrorType.serverError);

      // Partial parsing failure with fallback
      final partialRes = coordinator.guardApiResponse<int>(
        {'count': 'not_an_int'},
        parser: (json) => json['count'] as int,
        fallback: 0,
      );
      expect(partialRes.isFallback, isTrue);
      expect(partialRes.data, 0);
    });

    test('NET-013: Add consistent request sanitation for user data and payload validation', () {
      final dirtyPayload = {
        'username': '  Alice <script>alert("xss")</script> \x00',
        'bio': 'A' * 5000,
        'metadata': {
          'comment': ' Nice! <script>evil()</script> ',
        },
        'tags': ['  tag1\x00 ', ' tag2 '],
      };

      final clean = coordinator.sanitizePayload(dirtyPayload, maxStringLength: 100);

      expect(clean['username'], 'Alice');
      expect(clean['bio'].toString().length, 100);
      expect(clean['metadata']['comment'], 'Nice!');
      expect(clean['tags'], ['tag1', 'tag2']);
    });

    test('NET-014: Platform bridge integration reliability for Android features', () async {
      const channel = MethodChannel('com.waifu.app/device');

      // Unregistered method channel gracefully catches MissingPluginException/PlatformException
      final result = await coordinator.invokePlatformBridge<String>(
        channel: channel,
        method: 'getBatteryOptimizations',
        fallback: 'fallback_value',
      );

      expect(result, 'fallback_value');
    });

    test('NET-015: Adapt timeout for older devices and slower connections', () {
      coordinator.updateNetworkQuality(NetworkQuality.wifi);
      final normalTimeout = coordinator.getEffectiveTimeout(
        requestedTimeout: const Duration(seconds: 10),
      );
      expect(normalTimeout, const Duration(seconds: 10));

      coordinator.updateNetworkQuality(NetworkQuality.degraded);
      final degradedTimeout = coordinator.getEffectiveTimeout(
        requestedTimeout: const Duration(seconds: 10),
      );
      expect(degradedTimeout.inSeconds, 25); // Scaled 2.5x

      // Low end device override
      coordinator.updateNetworkQuality(NetworkQuality.wifi);
      final lowEndTimeout = coordinator.getEffectiveTimeout(
        requestedTimeout: const Duration(seconds: 10),
        isLowEndDevice: true,
      );
      expect(lowEndTimeout.inSeconds, 25);
    });

    test('NET-016: Handle service unavailability without blocking main UI', () async {
      final completer = Completer<NetworkResult<String>>();

      coordinator.executeNonBlocking<String>(
        action: () async => 'async_background_result',
        onComplete: (result) {
          completer.complete(result);
        },
      );

      final result = await completer.future;
      expect(result.isSuccess, isTrue);
      expect(result.data, 'async_background_result');
    });

    test('NET-017 & NET-018: Error isolation never crashes app and provides fallback content', () async {
      coordinator.registerFallback<String>('/api/dialogue', 'Default Waifu dialogue');

      final result = await coordinator.executeRequest<String>(
        action: () async => throw Exception('Catastrophic failure'),
        endpoint: '/api/dialogue',
        retryPolicy: const RetryPolicy(maxRetries: 0),
      );

      // App does not throw, returns fallback
      expect(result.isSuccess, isTrue);
      expect(result.isFallback, isTrue);
      expect(result.data, 'Default Waifu dialogue');
    });

    test('NET-019: Background sync payload ordering and conflict resolution', () {
      final now = DateTime.now();
      final item1 = SyncPayloadItem(
        id: '1',
        jobId: 'pref',
        priority: SyncPriority.normal,
        timestamp: now.add(const Duration(seconds: 1)),
        data: {'theme': 'dark'},
      );
      final item2 = SyncPayloadItem(
        id: '2',
        jobId: 'auth',
        priority: SyncPriority.critical,
        timestamp: now,
        data: {'token': 'xyz'},
      );
      final item3 = SyncPayloadItem(
        id: '3',
        jobId: 'chat',
        priority: SyncPriority.high,
        timestamp: now.add(const Duration(seconds: 2)),
        data: {'msg': 'hello'},
      );

      final ordered = coordinator.orderSyncPayloads([item1, item2, item3]);
      // Critical -> High -> Normal
      expect(ordered[0].priority, SyncPriority.critical);
      expect(ordered[1].priority, SyncPriority.high);
      expect(ordered[2].priority, SyncPriority.normal);

      // Conflict resolution: timestampWins (Last Write Wins)
      final clientItem = SyncPayloadItem(
        id: 'c1',
        jobId: 'state',
        priority: SyncPriority.normal,
        timestamp: now.add(const Duration(seconds: 10)),
        data: {'status': 'client_val'},
      );
      final serverItem = SyncPayloadItem(
        id: 's1',
        jobId: 'state',
        priority: SyncPriority.normal,
        timestamp: now,
        data: {'status': 'server_val'},
      );

      final resolved = coordinator.resolveConflict(
        clientItem: clientItem,
        serverItem: serverItem,
        strategy: ConflictResolutionStrategy.timestampWins,
      );
      expect(resolved.data['status'], 'client_val');
    });

    test('NET-020: Clean up unused / dead network paths & deprecation routing', () {
      coordinator.registerDeprecatedEndpoint(
        '/api/v1/waifu/chat',
        newEndpoint: '/api/v2/waifu/conversations',
      );

      final resolved = coordinator.resolveEndpoint('/api/v1/waifu/chat');
      expect(resolved, '/api/v2/waifu/conversations');
      expect(coordinator.wasDeprecatedEndpointAccessed('/api/v1/waifu/chat'), isTrue);

      coordinator.cleanupStaleSyncSessions();
      expect(coordinator.wasDeprecatedEndpointAccessed('/api/v1/waifu/chat'), isTrue);
    });
  });

  group('Notification and Reminder Issue Inventory (NOTIF-001 through NOTIF-020)', () {
    late NotificationReminderCoordinator notifCoordinator;

    setUp(() {
      notifCoordinator = NotificationReminderCoordinator.instance;
      notifCoordinator.reset();
    });

    test('NOTIF-001 & NOTIF-019: Notification grouping, stack capping, and summary logic', () {
      // Add 6 items to chat group (max cap is 5)
      for (int i = 1; i <= 6; i++) {
        notifCoordinator.deliverNotification(
          id: 'msg_$i',
          groupId: 'waifu_chat',
          title: 'Waifu #$i',
          body: 'Hello message $i',
          category: NotificationCategory.chat,
        );
      }

      final bucket = notifCoordinator.groupBuckets['waifu_chat'];
      expect(bucket, isNotNull);
      expect(bucket!.items.length, 5); // Capped at 5
      expect(bucket.items.first.id, 'msg_2'); // Oldest msg_1 was evicted
      expect(bucket.items.last.id, 'msg_6');
      expect(bucket.buildSummaryText(), '5 new updates in waifu_chat');

      // Deduplicate identical ID
      notifCoordinator.deliverNotification(
        id: 'msg_6',
        groupId: 'waifu_chat',
        title: 'Waifu #6 Updated',
        body: 'Updated text',
        category: NotificationCategory.chat,
      );
      expect(bucket.items.length, 5);
      expect(bucket.items.last.title, 'Waifu #6 Updated');
    });

    test('NOTIF-002: Process missed or delayed notifications under background restrictions', () {
      // Use a fixed daytime to keep this test independent of quiet hours.
      final now = DateTime(2026, 10, 18, 14, 0);
      final pastTime = now.subtract(const Duration(hours: 1));
      notifCoordinator.scheduleReminder(
        id: 'rem_past',
        title: 'Drink water',
        body: 'Hydration time',
        scheduledTime: pastTime,
      );

      final futureTime = now.add(const Duration(hours: 2));
      notifCoordinator.scheduleReminder(
        id: 'rem_future',
        title: 'Evening chat',
        body: 'Check in with Waifu',
        scheduledTime: futureTime,
        priority: NotificationPriority.urgent,
      );

      final missedList = notifCoordinator.processMissedReminders(now);
      expect(missedList.length, 1);
      expect(missedList.first.id, 'rem_past');
      expect(missedList.first.status, ReminderStatus.missed);
      expect(notifCoordinator.scheduledReminders['rem_future']?.status, ReminderStatus.pending);
    });

    test('NOTIF-003 & NOTIF-020: Quiet hours and low-disturbance modes', () {
      final nightTime = DateTime(2026, 10, 18, 23, 30); // 11:30 PM (in quiet hours 22:00-07:00)
      final dayTime = DateTime(2026, 10, 18, 14, 0);   // 2:00 PM

      // Default quiet hours: 22:00 to 07:00
      final evalDay = notifCoordinator.evaluateDeliveryTiming(targetTime: dayTime);
      expect(evalDay.canDeliverNow, isTrue);

      final evalNight = notifCoordinator.evaluateDeliveryTiming(targetTime: nightTime);
      expect(evalNight.canDeliverNow, isFalse);
      expect(evalNight.deferredTime, isNotNull);
      expect(evalNight.deferredTime?.hour, 7);

      // Low disturbance silent mode configuration
      notifCoordinator.updatePreferences(notifCoordinator.preferences.copyWith(
        quietHours: const QuietHoursConfig(silentDeliveryOnly: true),
      ));

      final evalSilent = notifCoordinator.evaluateDeliveryTiming(targetTime: nightTime);
      expect(evalSilent.canDeliverNow, isTrue);
      expect(evalSilent.deliverSilently, isTrue);
    });

    test('NOTIF-004: Consistent channel creation across OS versions', () {
      final channels = notifCoordinator.channelRegistry;
      expect(channels.containsKey('channel_alarms'), isTrue);
      expect(channels.containsKey('channel_chat'), isTrue);
      expect(channels.containsKey('channel_reminders'), isTrue);
      expect(channels['channel_alarms']?.importance, 5); // Highest importance for alarms

      final resolvedAlarm = notifCoordinator.resolveChannelForCategory(
        NotificationCategory.alarm,
        NotificationPriority.urgent,
      );
      expect(resolvedAlarm, 'channel_alarms');

      final resolvedChat = notifCoordinator.resolveChannelForCategory(
        NotificationCategory.chat,
        NotificationPriority.normal,
      );
      expect(resolvedChat, 'channel_chat');
    });

    test('NOTIF-005: Clarity around reminder timing versus user preferences', () {
      final target = DateTime(2026, 10, 18, 23, 0); // 11:00 PM (Quiet hours)
      final reminder = notifCoordinator.scheduleReminder(
        id: 'r_defer',
        title: 'Review daily goal',
        body: 'Check your completed goals',
        scheduledTime: target,
      );

      expect(reminder.status, ReminderStatus.deferred);
      expect(reminder.deferredUntil, isNotNull);
    });

    test('NOTIF-006: Reduce noisy or spammy alert triggers with debouncing', () {
      final now = DateTime.now();

      final firstCall = notifCoordinator.shouldThrottleAlert(
        alertKey: 'battery_warning',
        cooldown: const Duration(seconds: 30),
        now: now,
      );
      expect(firstCall, isFalse);

      final rapidCall = notifCoordinator.shouldThrottleAlert(
        alertKey: 'battery_warning',
        cooldown: const Duration(seconds: 30),
        now: now.add(const Duration(seconds: 5)),
      );
      expect(rapidCall, isTrue);

      final afterCooldown = notifCoordinator.shouldThrottleAlert(
        alertKey: 'battery_warning',
        cooldown: const Duration(seconds: 30),
        now: now.add(const Duration(seconds: 35)),
      );
      expect(afterCooldown, isFalse);
    });

    test('NOTIF-007 & NOTIF-013: Fallback when user disables notification access', () async {
      notifCoordinator.permissionStatus = NotificationPermissionStatus.denied;

      InAppNotification? capturedInApp;
      final sub = notifCoordinator.onInAppNotification.listen((n) {
        capturedInApp = n;
      });

      notifCoordinator.deliverNotification(
        id: 'n_denied',
        title: 'Level Up!',
        body: 'Waifu reached bond level 5',
      );

      await Future.delayed(const Duration(milliseconds: 10));
      expect(capturedInApp, isNotNull);
      expect(capturedInApp?.id, 'n_denied');
      expect(capturedInApp?.title, 'Level Up!');

      await sub.cancel();
    });

    test('NOTIF-008 & NOTIF-016: Priority handling and urgent bypass of quiet hours', () {
      final nightTime = DateTime(2026, 10, 18, 23, 30);

      // Normal reminder during quiet hours is deferred
      final normalResult = notifCoordinator.evaluateDeliveryTiming(
        targetTime: nightTime,
        priority: NotificationPriority.normal,
      );
      expect(normalResult.canDeliverNow, isFalse);

      // Urgent alarm bypasses quiet hours
      final urgentResult = notifCoordinator.evaluateDeliveryTiming(
        targetTime: nightTime,
        priority: NotificationPriority.urgent,
        category: NotificationCategory.alarm,
      );
      expect(urgentResult.canDeliverNow, isTrue);
      expect(urgentResult.reason, contains('Urgent priority bypasses'));
    });

    test('NOTIF-009: Visibility routing for foreground vs background', () async {
      notifCoordinator.isForeground = true;

      InAppNotification? captured;
      final sub = notifCoordinator.onInAppNotification.listen((n) => captured = n);

      notifCoordinator.deliverNotification(
        id: 'fg_notif',
        title: 'Quick chat',
        body: 'Are you still there?',
      );

      await Future.delayed(const Duration(milliseconds: 10));
      expect(captured, isNotNull);
      expect(captured?.id, 'fg_notif');

      await sub.cancel();
    });

    test('NOTIF-010: Scheduled reminders lifecycle and status tracking', () {
      final reminder = notifCoordinator.scheduleReminder(
        id: 'rem_cycle',
        title: 'Morning stretch',
        body: 'Do 5 minutes of stretching',
        scheduledTime: DateTime(2026, 10, 18, 15, 0),
        requiresExactAlarm: true,
      );

      expect(reminder.status, ReminderStatus.pending);
      expect(reminder.requiresExactAlarm, isTrue);
      expect(notifCoordinator.scheduledReminders.containsKey('rem_cycle'), isTrue);
    });

    test('NOTIF-011: User-facing category controls and preview privacy styles', () {
      // Detailed preview
      final detailed = notifCoordinator.formatPreviewContent(
        title: 'Waifu Secret',
        body: 'I have a confession to make...',
        previewStyle: NotificationPreviewStyle.detailed,
      );
      expect(detailed.title, 'Waifu Secret');
      expect(detailed.body, 'I have a confession to make...');

      // Title only
      final titleOnly = notifCoordinator.formatPreviewContent(
        title: 'Waifu Secret',
        body: 'I have a confession to make...',
        previewStyle: NotificationPreviewStyle.titleOnly,
      );
      expect(titleOnly.title, 'Waifu Secret');
      expect(titleOnly.body, 'New notification available');

      // Private
      final private = notifCoordinator.formatPreviewContent(
        title: 'Waifu Secret',
        body: 'I have a confession to make...',
        previewStyle: NotificationPreviewStyle.private,
      );
      expect(private.title, 'Waifu Assistant');
      expect(private.body, 'New message received');

      // Category disablement
      notifCoordinator.updatePreferences(notifCoordinator.preferences.copyWith(
        enabledCategories: {NotificationCategory.alarm}, // Promo disabled
      ));
      final evalPromo = notifCoordinator.evaluateDeliveryTiming(
        targetTime: DateTime.now(),
        category: NotificationCategory.promotional,
      );
      expect(evalPromo.canDeliverNow, isFalse);
      expect(evalPromo.reason, contains('disabled in user preferences'));
    });

    test('NOTIF-012: Prevent duplicate reminder generation on action retries', () {
      final first = notifCoordinator.scheduleReminder(
        id: 'rem_init',
        idempotencyKey: 'idempotent_order_123',
        title: 'Confirm order',
        body: 'Order #123 ready',
        scheduledTime: DateTime.now().add(const Duration(minutes: 10)),
      );

      final retry = notifCoordinator.scheduleReminder(
        id: 'rem_retry',
        idempotencyKey: 'idempotent_order_123',
        title: 'Confirm order',
        body: 'Order #123 ready',
        scheduledTime: DateTime.now().add(const Duration(minutes: 10)),
      );

      // Returns the original reminder and does not add a second entry
      expect(retry.id, first.id);
      expect(notifCoordinator.scheduledReminders.length, 1);
    });

    test('NOTIF-014: Content sanitization and safe string truncation', () {
      final sanitized = notifCoordinator.sanitizeContent(
        rawTitle: '<b>Critical Alert!</b> <script>steal()</script>',
        rawBody: 'Please tap <a href="http://evil.com">here</a> to confirm your identity.\x00${'!' * 300}',
        maxTitleLength: 20,
        maxBodyLength: 50,
      );

      expect(sanitized.title.contains('<'), isFalse);
      expect(sanitized.title.contains('script'), isFalse);
      expect(sanitized.title.length, lessThanOrEqualTo(20));
      expect(sanitized.title.endsWith('...'), isTrue);

      expect(sanitized.body.contains('\x00'), isFalse);
      expect(sanitized.body.contains('<a'), isFalse);
      expect(sanitized.body.length, lessThanOrEqualTo(50));
      expect(sanitized.body.endsWith('...'), isTrue);
    });

    test('NOTIF-015: Payload validation and rejection of expired/stale payloads', () {
      final now = DateTime.now();

      final validPayload = NotificationPayload(
        route: '/chat/waifu',
        arguments: {'characterId': 'zero_two'},
        expiresAt: now.add(const Duration(hours: 1)),
      );
      expect(notifCoordinator.validateNotificationPayload(validPayload, now: now), isTrue);

      final expiredPayload = NotificationPayload(
        route: '/promo/deal',
        expiresAt: now.subtract(const Duration(minutes: 5)),
      );
      expect(notifCoordinator.validateNotificationPayload(expiredPayload, now: now), isFalse);

      const emptyRoutePayload = NotificationPayload(
        route: '',
      );
      expect(notifCoordinator.validateNotificationPayload(emptyRoutePayload, now: now), isFalse);
    });

    test('NOTIF-017: Strongly-typed event-to-notification mapping registry', () {
      final built = notifCoordinator.buildFromTemplate(
        AppNotificationEvent.waifuMessageReceived,
        variables: {'name': 'Zero Two', 'message': 'Darling! Let us go for a walk.'},
      );

      expect(built.title, 'Waifu is thinking of you');
      expect(built.body, 'Zero Two sent you a message: Darling! Let us go for a walk.');
      expect(built.category, NotificationCategory.chat);
      expect(built.priority, NotificationPriority.high);
    });

    test('night wake-up notifications do not say good morning', () {
      final atMidnight = notifCoordinator.buildFromTemplate(
        AppNotificationEvent.morningWakeUpAlarm,
        now: DateTime(2026, 11, 28, 0, 5),
      );
      final atMorning = notifCoordinator.buildFromTemplate(
        AppNotificationEvent.morningWakeUpAlarm,
        now: DateTime(2026, 11, 28, 7, 5),
      );

      expect(atMidnight.title, 'Wake-up reminder');
      expect(atMorning.title, 'Good morning!');
    });

    test('NOTIF-018: Interaction analytics for scheduled, delivered, and missed events', () {
      notifCoordinator.scheduleReminder(
        id: 'analytics_test',
        title: 'Test',
        body: 'Body',
        scheduledTime: DateTime.now().add(const Duration(minutes: 5)),
      );

      notifCoordinator.deliverNotification(
        id: 'analytics_test',
        title: 'Test',
        body: 'Body',
      );

      final events = notifCoordinator.analyticsEvents;
      expect(events.length, greaterThanOrEqualTo(2));
      expect(events.any((e) => e.eventType == 'scheduled'), isTrue);
      expect(events.any((e) => e.eventType == 'delivered'), isTrue);
    });
  });
}
