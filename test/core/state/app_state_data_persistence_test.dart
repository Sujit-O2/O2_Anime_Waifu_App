import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/state/app_state_lifecycle_coordinator.dart';
import 'package:anime_waifu/core/storage/data_storage_persistence_coordinator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppStateLifecycleCoordinator (APP-001 through APP-020)', () {
    late AppStateLifecycleCoordinator coordinator;

    setUp(() {
      coordinator = AppStateLifecycleCoordinator.instance;
      coordinator.reset();
    });

    tearDown(() {
      coordinator.reset();
    });

    testWidgets('lifecycle binding events reach the initialized coordinator', (
      tester,
    ) async {
      coordinator.init();
      coordinator.setStalenessThreshold(Duration.zero);
      var refreshes = 0;
      coordinator.addFreshnessRefreshHandler(() async => refreshes++);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(coordinator.lastBackgroundTime, isNotNull);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.idle();
      expect(refreshes, 1);
      expect(coordinator.lastActiveTime, isNotNull);
    });

    // APP-001
    test(
      'APP-001: detects stale state after background return and invokes freshness handlers',
      () async {
        coordinator.setStalenessThreshold(const Duration(seconds: 1));
        int refreshCallCount = 0;
        coordinator.addFreshnessRefreshHandler(() async {
          refreshCallCount++;
        });

        // App is paused / backgrounded
        await coordinator.handleLifecycleTransition(AppLifecycleState.paused);
        expect(coordinator.lastBackgroundTime, isNotNull);

        // Simulate passage of time past threshold
        await Future<void>.delayed(const Duration(milliseconds: 1100));

        // Resume
        await coordinator.handleLifecycleTransition(AppLifecycleState.resumed);
        expect(coordinator.isStateStale, isTrue);
        expect(refreshCallCount, 1);

        coordinator.markStateFresh();
        expect(coordinator.isStateStale, isFalse);
      },
    );

    test(
      'APP-006: repeated resumed events do not rerun an in-flight stale refresh',
      () async {
        coordinator.setStalenessThreshold(Duration.zero);
        await coordinator.handleLifecycleTransition(AppLifecycleState.paused);

        var refreshes = 0;
        final finishRefresh = Completer<void>();
        coordinator.addFreshnessRefreshHandler(() async {
          refreshes++;
          await finishRefresh.future;
        });

        final firstResume = coordinator.handleLifecycleTransition(
          AppLifecycleState.resumed,
        );
        expect(refreshes, 1);

        await coordinator.handleLifecycleTransition(AppLifecycleState.resumed);
        expect(refreshes, 1);
        finishRefresh.complete();
        await firstResume;

        await coordinator.handleLifecycleTransition(AppLifecycleState.resumed);
        expect(refreshes, 1);
      },
    );

    // APP-002
    test(
      'APP-002: managed timers pause on background and resume on resume',
      () async {
        int tickCount = 0;
        final timer = coordinator.registerManagedTimer(
          id: 'pulse_timer',
          duration: const Duration(milliseconds: 100),
          periodic: true,
          pauseOnBackground: true,
          callback: () => tickCount++,
        );

        expect(timer.isActive, isTrue);
        expect(timer.isPaused, isFalse);

        coordinator.pauseBackgroundTimers();
        expect(timer.isPaused, isTrue);

        coordinator.resumeBackgroundTimers();
        expect(timer.isPaused, isFalse);

        coordinator.cancelManagedTimer('pulse_timer');
        expect(timer.isCancelled, isTrue);
      },
    );

    test(
      'APP-002: a paused one-shot resumes with only its remaining interval',
      () async {
        var fired = false;
        final timer = coordinator.registerManagedTimer(
          id: 'remaining_time_timer',
          duration: const Duration(milliseconds: 400),
          callback: () => fired = true,
        );

        await Future<void>.delayed(const Duration(milliseconds: 300));
        coordinator.pauseBackgroundTimers();
        final savedRemaining = timer.remaining;
        expect(savedRemaining, lessThan(const Duration(milliseconds: 180)));
        expect(savedRemaining, greaterThan(Duration.zero));

        await Future<void>.delayed(const Duration(milliseconds: 150));
        expect(fired, isFalse);

        coordinator.resumeBackgroundTimers();
        await Future<void>.delayed(const Duration(milliseconds: 220));
        expect(fired, isTrue);
        coordinator.cancelManagedTimer('remaining_time_timer');
      },
    );

    // APP-003
    test(
      'APP-003: duplicate subscriptions on same key cancel prior subscription',
      () async {
        final streamController = StreamController<int>.broadcast();
        int sub1Received = 0;
        int sub2Received = 0;

        final sub1 = streamController.stream.listen(
          (val) => sub1Received += val,
        );
        coordinator.registerManagedSubscription('event_stream', sub1);

        final sub2 = streamController.stream.listen(
          (val) => sub2Received += val,
        );
        // Re-registering under same key should cancel sub1
        coordinator.registerManagedSubscription('event_stream', sub2);

        streamController.add(10);
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(sub1Received, 0); // cancelled
        expect(sub2Received, 10);

        coordinator.cancelManagedSubscription('event_stream');
        expect(coordinator.hasActiveSubscription('event_stream'), isFalse);
        await streamController.close();
      },
    );

    // APP-004
    test(
      'APP-004: state restoration snapshot serializes and restores providers',
      () {
        Map<String, dynamic> userState = {'name': 'Alice', 'theme': 'dark'};
        coordinator.registerRestorableProvider(
          key: 'user_profile',
          onSave: () => userState,
          onRestore: (data) => userState = data,
        );

        final snapshot = coordinator.saveRestorationSnapshot();
        expect(snapshot['schemaVersion'], 1);
        expect(snapshot['payload']['user_profile']['name'], 'Alice');

        // Mutate state
        userState = {'name': 'Bob', 'theme': 'light'};

        // Restore from snapshot
        final restored = coordinator.restoreSnapshot(snapshot);
        expect(restored, isTrue);
        expect(coordinator.isRestoredFromShutdown, isTrue);
        expect(userState['name'], 'Alice');
      },
    );

    // APP-006
    test(
      'APP-006: coalesces in-flight lifecycle sync and debounces repeated triggers',
      () async {
        int syncExecutions = 0;

        Future<String> sampleSync() async {
          syncExecutions++;
          await Future<void>.delayed(const Duration(milliseconds: 80));
          return 'sync_done_$syncExecutions';
        }

        // Fire 2 concurrent sync calls: should coalesce into 1 execution
        final f1 = coordinator.executeLifecycleSync(
          'remote_sync',
          sampleSync,
          debounce: const Duration(seconds: 1),
        );
        final f2 = coordinator.executeLifecycleSync(
          'remote_sync',
          sampleSync,
          debounce: const Duration(seconds: 1),
        );

        final res1 = await f1;
        final res2 = await f2;

        expect(res1, 'sync_done_1');
        expect(res2, 'sync_done_1');
        expect(syncExecutions, 1);

        // Rapid call immediately after should be debounced
        final res3 = await coordinator.executeLifecycleSync(
          'remote_sync',
          sampleSync,
          debounce: const Duration(seconds: 1),
        );
        expect(res3, isNull);
        expect(syncExecutions, 1);
      },
    );

    // APP-007
    test(
      'APP-007: scoped listeners dispatch properly and are completely removed on disposeScope',
      () {
        final received = <String>[];
        coordinator.registerScopedListener<String>('screen_chat', (data) {
          received.add(data);
        });

        coordinator.notifyScopedListeners('screen_chat', 'hello');
        expect(received, ['hello']);

        coordinator.disposeScope('screen_chat');
        expect(coordinator.hasScope('screen_chat'), isFalse);

        coordinator.notifyScopedListeners('screen_chat', 'resurrected?');
        expect(received, ['hello']); // No change
      },
    );

    // APP-008
    test(
      'APP-008: preserves active draft edits during background data refresh',
      () {
        coordinator.beginEditing(
          'character_01',
          initialDraft: {'name': 'Waifu Custom', 'level': 99},
        );
        expect(coordinator.isEditing('character_01'), isTrue);

        final remotePayload = <String, dynamic>{
          'name': 'Default Name',
          'level': 1,
          'serverTimestamp': 12345,
        };

        final merged = coordinator
            .mergeWithBackgroundRefresh<Map<String, dynamic>>(
              entityId: 'character_01',
              remoteData: remotePayload,
              mergeStrategy: (remote, draft) {
                final result = Map<String, dynamic>.from(remote);
                if (draft != null) {
                  result.addAll(draft); // draft fields override remote
                }
                return result;
              },
            );

        expect(merged['name'], 'Waifu Custom');
        expect(merged['level'], 99);
        expect(merged['serverTimestamp'], 12345);

        coordinator.finishEditing('character_01');
        expect(coordinator.isEditing('character_01'), isFalse);
      },
    );

    // APP-009
    test(
      'APP-009: fences out-of-order async requests to prevent screen flicker',
      () async {
        final results = <String?>[];

        // Slow request 1 starts first
        final f1 = coordinator.executeFenced<String>('profile_query', (
          gen,
        ) async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          return 'slow_request_result';
        });

        // Fast request 2 starts immediately after
        final f2 = coordinator.executeFenced<String>('profile_query', (
          gen,
        ) async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return 'fast_latest_result';
        });

        final r2 = await f2;
        final r1 = await f1;

        results.add(r2);
        results.add(r1);

        expect(r2, 'fast_latest_result');
        expect(r1, isNull); // Slow older generation is discarded!
      },
    );

    // APP-010
    test(
      'APP-010: cancels all managed resources and invokes exit hooks on app exit',
      () async {
        bool exitHookRan = false;
        coordinator.registerExitHook('cleanup_hook', () async {
          exitHookRan = true;
        });

        coordinator.registerManagedTimer(
          id: 'exit_test_timer',
          duration: const Duration(seconds: 10),
          callback: () {},
        );

        await coordinator.onAppExit();

        expect(coordinator.isExited, isTrue);
        expect(exitHookRan, isTrue);
        expect(coordinator.activeManagedTimerCount, 0);
      },
    );

    // APP-011
    test(
      'APP-011: boot state machine enforces valid monotonic lifecycle transitions',
      () {
        expect(coordinator.currentBootPhase, BootPhase.uninitialized);

        // Valid transitions
        expect(
          coordinator.transitionBootPhase(BootPhase.bootstrapping),
          isTrue,
        );
        expect(
          coordinator.transitionBootPhase(BootPhase.platformReady),
          isTrue,
        );
        expect(
          coordinator.transitionBootPhase(BootPhase.stateHydrated),
          isTrue,
        );
        expect(coordinator.transitionBootPhase(BootPhase.ready), isTrue);
        expect(coordinator.transitionBootPhase(BootPhase.active), isTrue);
        expect(coordinator.transitionBootPhase(BootPhase.backgrounded), isTrue);
        expect(coordinator.transitionBootPhase(BootPhase.active), isTrue);

        // Illegal transition (active -> uninitialized is not permitted)
        expect(
          coordinator.transitionBootPhase(BootPhase.uninitialized),
          isFalse,
        );
        expect(coordinator.bootHistory.isNotEmpty, isTrue);
      },
    );

    // APP-012
    test(
      'APP-012: atomic state transaction commits on success and rolls back on error',
      () {
        Map<String, int> state = {'coins': 100};

        // Successful transaction
        coordinator.runAtomicTransaction<Map<String, int>>(
          readCurrent: () => Map<String, int>.from(state),
          mutate: (current) {
            current['coins'] = (current['coins'] ?? 0) + 50;
            return current;
          },
          commit: (result) => state = result,
        );
        expect(state['coins'], 150);

        // Failing transaction with rollback
        bool rollbackInvoked = false;
        expect(
          () => coordinator.runAtomicTransaction<Map<String, int>>(
            readCurrent: () => Map<String, int>.from(state),
            mutate: (current) {
              current['coins'] = 999;
              throw const FormatException(
                'Database disk error during mutation',
              );
            },
            commit: (result) => state = result,
            onRollback: (err, orig) {
              rollbackInvoked = true;
            },
          ),
          throwsFormatException,
        );

        expect(state['coins'], 150); // Reverted, not 999
        expect(rollbackInvoked, isTrue);
      },
    );

    // APP-013
    test(
      'APP-013: standardizes async retry flow with exponential backoff',
      () async {
        int attempts = 0;
        final op = await coordinator.runWithRetry<String>(
          operation: () async {
            attempts++;
            if (attempts < 3) {
              throw Exception('Temporary timeout');
            }
            return 'retry_success';
          },
          maxRetries: 3,
          initialDelay: const Duration(milliseconds: 10),
        );

        expect(op.isSuccess, isTrue);
        expect(op.data, 'retry_success');
        expect(op.retryCount, 2);
      },
    );

    // APP-014
    test(
      'APP-014: executes fallback seamlessly when platform service is unavailable',
      () async {
        coordinator.updateServiceAvailability(
          'tts_engine',
          false,
          failureReason: 'Native engine unlinked',
        );
        expect(coordinator.isServiceAvailable('tts_engine'), isFalse);

        final result = await coordinator.executeWithFallback<String>(
          service: 'tts_engine',
          primary: () async => 'native_tts_audio',
          fallback: () async => 'fallback_web_tts_audio',
        );

        expect(result, 'fallback_web_tts_audio');
      },
    );

    // APP-015
    test(
      'APP-015: cancellation token guards against stale callbacks',
      () async {
        final token = coordinator.createCancellationToken();
        bool callbackExecuted = false;

        token.guard(() {
          callbackExecuted = true;
        });
        expect(callbackExecuted, isTrue);

        token.cancel('user navigated away');
        expect(token.isCancelled, isTrue);

        bool secondCallbackRan = false;
        token.guard(() {
          secondCallbackRan = true;
        });
        expect(secondCallbackRan, isFalse);

        final futureRes = await token.guardFuture(() async => 'should_be_null');
        expect(futureRes, isNull);
      },
    );

    // APP-016
    test(
      'APP-016: executes dependency initialization strictly in priority tier order',
      () async {
        final order = <String>[];

        coordinator.registerDependencyNode(
          DependencyNode(
            id: 'background_sync',
            tier: DependencyTier.tier4BackgroundSync,
            initAction: () async => order.add('tier4_sync'),
          ),
        );

        coordinator.registerDependencyNode(
          DependencyNode(
            id: 'platform_core',
            tier: DependencyTier.tier1PlatformCore,
            initAction: () async => order.add('tier1_core'),
          ),
        );

        coordinator.registerDependencyNode(
          DependencyNode(
            id: 'state_hydration',
            tier: DependencyTier.tier3StateHydration,
            initAction: () async => order.add('tier3_state'),
          ),
        );

        coordinator.registerDependencyNode(
          DependencyNode(
            id: 'storage_auth',
            tier: DependencyTier.tier2StorageAuth,
            initAction: () async => order.add('tier2_auth'),
          ),
        );

        final success = await coordinator.executeInitializationPipeline();
        expect(success, isTrue);
        expect(order, [
          'tier1_core',
          'tier2_auth',
          'tier3_state',
          'tier4_sync',
        ]);
      },
    );

    // APP-017
    test(
      'APP-017: merges collections idempotently preventing duplicates on refresh',
      () {
        final existing = [
          {'id': '1', 'title': 'Item 1'},
          {'id': '2', 'title': 'Item 2 Old'},
        ];
        final incoming = [
          {'id': '2', 'title': 'Item 2 Updated'},
          {'id': '3', 'title': 'Item 3 New'},
        ];

        final merged = coordinator
            .mergeCollections<Map<String, String>, String>(
              existing: existing,
              incoming: incoming,
              idSelector: (item) => item['id']!,
            );

        expect(merged.length, 3);
        expect(merged[0]['title'], 'Item 1');
        expect(merged[1]['title'], 'Item 2 Updated');
        expect(merged[2]['title'], 'Item 3 New');
      },
    );

    // APP-018
    test('APP-018: triggers route reset handlers when route changes', () {
      bool searchScreenReset = false;
      coordinator.registerRouteResetHandler('/search', () {
        searchScreenReset = true;
      });

      coordinator.notifyRouteChange('/chat', previousRoute: '/search');
      expect(searchScreenReset, isTrue);
    });

    // APP-019
    test(
      'APP-019: audits screen disposal and cleans up screen-bound timers and subscriptions',
      () async {
        coordinator.registerScreenScope('chat_screen');
        expect(coordinator.activeScreenScopes.contains('chat_screen'), isTrue);

        final controller = StreamController<String>.broadcast();
        final sub = controller.stream.listen((_) {});
        final timer = Timer(const Duration(seconds: 10), () {});

        coordinator.bindSubscriptionToScreen('chat_screen', sub);
        coordinator.bindTimerToScreen('chat_screen', timer);

        coordinator.disposeScreen('chat_screen');
        expect(coordinator.activeScreenScopes.contains('chat_screen'), isFalse);
        expect(timer.isActive, isFalse);

        await controller.close();
      },
    );

    // APP-020
    test(
      'APP-020: bounded event hub caps listeners and dispatches events safely',
      () {
        coordinator.setMaxListenersPerEvent(2);
        final events = <int>[];

        void listener1(dynamic e) => events.add(e as int);
        void listener2(dynamic e) => events.add((e as int) * 2);
        void listener3(dynamic e) => events.add((e as int) * 3);

        expect(
          coordinator.addBoundedEventListener('coins_changed', listener1),
          isTrue,
        );
        expect(
          coordinator.addBoundedEventListener('coins_changed', listener2),
          isTrue,
        );
        // Exceeds limit
        expect(
          coordinator.addBoundedEventListener('coins_changed', listener3),
          isFalse,
        );

        coordinator.dispatchBoundedEvent('coins_changed', 5);
        expect(events, [5, 10]);

        coordinator.removeBoundedEventListener('coins_changed', listener1);
        expect(coordinator.getBoundedListenerCount('coins_changed'), 1);
      },
    );
  });

  group('DataStoragePersistenceCoordinator (DATA-001 through DATA-020)', () {
    late DataStoragePersistenceCoordinator coordinator;

    setUp(() {
      coordinator = DataStoragePersistenceCoordinator.instance;
      coordinator.reset();
    });

    tearDown(() {
      coordinator.reset();
    });

    // DATA-001
    test('DATA-001: audits and prunes orphaned storage keys', () {
      final store = <String, dynamic>{
        'user_name': 'Alice',
        'user_avatar': 'avatar.png',
        'settings_sound': true,
        'old_feature_data': 'orphan',
        'legacy_temp_cache': 1234,
      };

      final orphans = coordinator.auditOrphanKeys(
        allKeysInStorage: store.keys.toSet(),
        knownPrefixes: {'user_', 'settings_'},
      );

      expect(orphans, containsAll(['old_feature_data', 'legacy_temp_cache']));
      final prunedCount = coordinator.pruneOrphanKeys(
        storageStore: store,
        orphanKeys: orphans,
      );
      expect(prunedCount, 2);
      expect(store.containsKey('old_feature_data'), isFalse);
      expect(store.containsKey('user_name'), isTrue);
    });

    // DATA-002
    test(
      'DATA-002: safe migration rolls back to snapshot if migration step throws',
      () async {
        final store = <String, dynamic>{'schema': 1, 'data': 'original'};

        final success = await coordinator.executeSafeMigration(
          targetStore: store,
          migrationStep: (target) async {
            target['schema'] = 2;
            target['data'] = 'half_migrated';
            throw StateError('Corruption during transform');
          },
        );

        expect(success, isFalse);
        expect(store['schema'], 1);
        expect(store['data'], 'original');
        expect(coordinator.failureEvents.isNotEmpty, isTrue);
      },
    );

    // DATA-003
    test(
      'DATA-003: validates schema fields post-upgrade and quarantines malformed records',
      () {
        final invalidRecord = {'id': '101', 'name': null};
        final validRecord = {'id': '102', 'name': 'Rem', 'role': 'companion'};

        final isInvalidOk = coordinator.validateAndQuarantine(
          entityKey: 'char_101',
          record: invalidRecord,
          requiredFields: ['id', 'name', 'role'],
        );
        final isValidOk = coordinator.validateAndQuarantine(
          entityKey: 'char_102',
          record: validRecord,
          requiredFields: ['id', 'name', 'role'],
        );

        expect(isInvalidOk, isFalse);
        expect(isValidOk, isTrue);
        expect(coordinator.quarantinedRecords.length, 1);
        expect(coordinator.quarantinedRecords.first['key'], 'char_101');
      },
    );

    // DATA-004
    test(
      'DATA-004: atomic staged write commits clean data and clears stage key',
      () async {
        final store = <String, dynamic>{};

        final ok = await coordinator.atomicStagedWrite(
          key: 'user_profile',
          value: {'level': 10, 'exp': 500},
          store: store,
        );

        expect(ok, isTrue);
        expect(store.containsKey('user_profile'), isTrue);
        expect(store.containsKey('user_profile.stage'), isFalse);
        expect(store['user_profile']['level'], 10);
      },
    );

    // DATA-005
    test(
      'DATA-005: serializes concurrent writes via keyed storage mutex',
      () async {
        final executionOrder = <int>[];

        Future<void> runTask(int id, int delayMs) async {
          await coordinator.withStorageLock('account_balance', () async {
            executionOrder.add(id);
            await Future<void>.delayed(Duration(milliseconds: delayMs));
          });
        }

        final f1 = runTask(1, 40);
        final f2 = runTask(2, 10);

        await Future.wait([f1, f2]);
        // f1 finishes before f2 even though f2 has shorter internal delay
        expect(executionOrder, [1, 2]);
      },
    );

    // DATA-006
    test('DATA-006: records and logs storage failure telemetry events', () {
      StorageFailureEvent? capturedEvent;
      coordinator.addFailureListener((event) {
        capturedEvent = event;
      });

      coordinator.recordFailure(
        StorageFailureType.readCorrupted,
        'chat_history_v1',
        'Corrupted JSON headers',
      );

      expect(capturedEvent, isNotNull);
      expect(capturedEvent!.type, StorageFailureType.readCorrupted);
      expect(capturedEvent!.key, 'chat_history_v1');
      expect(coordinator.failureEvents.length, 1);
    });

    // DATA-008
    test(
      'DATA-008: cleans up duplicate cache entries preserving freshest timestamp',
      () {
        final cacheStore = <String, dynamic>{
          'item_a': {'hash': 'abc1234', 'time': DateTime(2026, 1, 1)},
          'item_b': {
            'hash': 'abc1234',
            'time': DateTime(2026, 1, 5),
          }, // Newer duplicate
          'item_c': {'hash': 'def5678', 'time': DateTime(2026, 1, 2)},
        };

        final removed = coordinator.cleanDuplicateCacheEntries(
          cacheStore: cacheStore,
          uniqueContentExtractor: (val) => val['hash'] as String,
          timestampExtractor: (val) => val['time'] as DateTime,
        );

        expect(removed, 1);
        expect(
          cacheStore.containsKey('item_a'),
          isFalse,
        ); // Older duplicate removed
        expect(cacheStore.containsKey('item_b'), isTrue); // Newer kept
        expect(cacheStore.containsKey('item_c'), isTrue);
      },
    );

    // DATA-009
    test(
      'DATA-009: cache envelope validates SHA-256 checksum and prevents reading tampered cache',
      () {
        final payload = {'username': 'test_user', 'score': 1000};
        final envelope = coordinator.createCacheEnvelope(data: payload);
        final jsonMap = envelope.toJson();

        // Valid read
        final validRead = coordinator.readSafeCache<Map<String, dynamic>>(
          key: 'profile_cache',
          rawJson: jsonMap,
          fallbackValue: {'username': 'fallback'},
        );
        expect(validRead!['score'], 1000);

        // Corrupt payload
        final tamperedMap = Map<String, dynamic>.from(jsonMap);
        tamperedMap['data'] = {
          'username': 'test_user',
          'score': 999999,
        }; // Checksum will mismatch

        final fallbackRead = coordinator.readSafeCache<Map<String, dynamic>>(
          key: 'profile_cache',
          rawJson: tamperedMap,
          fallbackValue: {'username': 'fallback'},
        );
        expect(fallbackRead!['username'], 'fallback');
      },
    );

    // DATA-010
    test(
      'DATA-010: prevents background sync from overwriting newer user actions',
      () {
        final userActionTime = DateTime(2026, 10, 18, 12, 0, 0);
        coordinator.recordUserAction('waifu_outfit', userActionTime);

        final olderSyncTime = DateTime(2026, 10, 18, 11, 59, 0);
        final newerSyncTime = DateTime(2026, 10, 18, 12, 1, 0);

        expect(
          coordinator.canApplyBackgroundSync(
            entityId: 'waifu_outfit',
            syncPayloadTimestamp: olderSyncTime,
          ),
          isFalse,
        );
        expect(
          coordinator.canApplyBackgroundSync(
            entityId: 'waifu_outfit',
            syncPayloadTimestamp: newerSyncTime,
          ),
          isTrue,
        );
      },
    );

    // DATA-011
    test(
      'DATA-011: version-aware preferences migration executes step-by-step',
      () async {
        final prefs = <String, dynamic>{
          'prefs_schema_version': 0,
          'sound': true,
        };

        coordinator.registerPrefsMigrationStep(0, (store) async {
          store['audio_volume'] = store['sound'] == true ? 1.0 : 0.0;
          store.remove('sound');
        });

        coordinator.registerPrefsMigrationStep(1, (store) async {
          store['haptics_enabled'] = true;
        });

        final finalVersion = await coordinator.migratePreferences(
          preferencesStore: prefs,
          targetVersion: 2,
        );

        expect(finalVersion, 2);
        expect(prefs['prefs_schema_version'], 2);
        expect(prefs['audio_volume'], 1.0);
        expect(prefs['haptics_enabled'], isTrue);
        expect(prefs.containsKey('sound'), isFalse);
      },
    );

    // DATA-012
    test(
      'DATA-012: detects missing local DB indexes and generates SQL statements',
      () {
        coordinator.registerExpectedIndex(
          const DatabaseIndexDefinition(
            tableName: 'messages',
            indexName: 'idx_messages_convo_id',
            columns: ['conversation_id', 'created_at'],
          ),
        );

        coordinator.registerExpectedIndex(
          const DatabaseIndexDefinition(
            tableName: 'characters',
            indexName: 'idx_characters_name',
            columns: ['name'],
            isUnique: true,
          ),
        );

        final existingIndexes = {'idx_characters_name'};
        final missingStatements = coordinator.getMissingIndexCreationStatements(
          existingIndexes,
        );

        expect(missingStatements.length, 1);
        expect(
          missingStatements.first,
          contains(
            'CREATE INDEX IF NOT EXISTS idx_messages_convo_id ON messages (conversation_id, created_at);',
          ),
        );
      },
    );

    // DATA-013
    test(
      'DATA-013: cache cleanup purges expired entries and enforces max capacity',
      () {
        final now = DateTime.now();
        final cache = <String, dynamic>{
          'k1': {'time': now.subtract(const Duration(hours: 3))},
          'k2': {'time': now.subtract(const Duration(hours: 1))},
          'k3': {'time': now.subtract(const Duration(minutes: 10))},
        };

        // 1. Purge entries older than 2 hours
        final purged = coordinator.purgeExpiredCacheEntries(
          cacheStore: cache,
          ttl: const Duration(hours: 2),
          timestampGetter: (val) => val['time'] as DateTime,
        );
        expect(purged, 1);
        expect(cache.containsKey('k1'), isFalse);

        // 2. Enforce max capacity 1 (removes oldest remaining: k2)
        final evicted = coordinator.enforceCacheCapacity(
          cacheStore: cache,
          maxCapacity: 1,
          timestampGetter: (val) => val['time'] as DateTime,
        );
        expect(evicted, 1);
        expect(cache.containsKey('k2'), isFalse);
        expect(cache.containsKey('k3'), isTrue);
      },
    );

    // DATA-014
    test(
      'DATA-014: validates persisted JSON schema types and required fields',
      () {
        final validJson = {
          'id': 'abc',
          'age': 25,
          'rating': 4.5,
          'isActive': true,
          'metadata': {'key': 'val'},
          'tags': ['a', 'b'],
        };

        final resultValid = coordinator.validateJsonSchema(
          json: validJson,
          expectedFieldTypes: {
            'id': String,
            'age': int,
            'rating': double,
            'isActive': bool,
            'metadata': Map,
            'tags': List,
          },
          requiredFields: {'id', 'age'},
        );
        expect(resultValid.isValid, isTrue);

        final invalidJson = {
          'id': 123, // wrong type
        };
        final resultInvalid = coordinator.validateJsonSchema(
          json: invalidJson,
          expectedFieldTypes: {'id': String, 'age': int},
          requiredFields: {'id', 'age'}, // missing age
        );
        expect(resultInvalid.isValid, isFalse);
        expect(resultInvalid.errors.length, 2);
      },
    );

    // DATA-015
    test(
      'DATA-015: resolves 3-way sync conflicts using field-level and remote/local strategies',
      () {
        final base = {'title': 'Original', 'status': 'draft', 'views': 10};
        final local = {
          'title': 'Updated by User',
          'status': 'draft',
          'views': 10,
        };
        final remote = {
          'title': 'Original',
          'status': 'published',
          'views': 25,
        };

        // Field level merge: title changed locally, status & views changed remotely
        final merged = coordinator.resolveSyncConflict(
          base: base,
          local: local,
          remote: remote,
          strategy: SyncMergeStrategy.fieldLevelMerge,
        );

        expect(merged['title'], 'Updated by User');
        expect(merged['status'], 'published');
        expect(merged['views'], 25);
      },
    );

    // DATA-017
    test(
      'DATA-017: storage constraint mode blocks non-critical writes in low disk mode',
      () {
        coordinator.setStorageConstraintMode(StorageConstraintMode.lowDisk);
        expect(coordinator.canPerformWrite(isCritical: false), isFalse);
        expect(coordinator.canPerformWrite(isCritical: true), isTrue);

        coordinator.setStorageConstraintMode(StorageConstraintMode.readOnly);
        expect(coordinator.canPerformWrite(isCritical: true), isFalse);
      },
    );

    // DATA-018
    test(
      'DATA-018: write-ahead recovery journal replays uncommitted mutations',
      () {
        coordinator.recordJournalEntry(
          id: 'j1',
          key: 'chat_msg_100',
          payload: {'text': 'Hello recovered'},
        );

        expect(coordinator.getUncommittedJournalEntries().length, 1);

        final replayedItems = <String>[];
        coordinator.replayUncommittedJournal((entry) {
          replayedItems.add(entry.payload['text'] as String);
        });

        expect(replayedItems, ['Hello recovered']);
        expect(coordinator.getUncommittedJournalEntries().isEmpty, isTrue);
      },
    );

    // DATA-019
    test(
      'DATA-019: retention policy coordinator prunes old logs and records',
      () {
        final records = [
          {
            'id': '1',
            'time': DateTime.now().subtract(const Duration(days: 10)),
          },
          {'id': '2', 'time': DateTime.now().subtract(const Duration(days: 3))},
          {'id': '3', 'time': DateTime.now()},
        ];

        final pruned = coordinator.pruneByRetentionPolicy(
          records: records,
          retentionPeriod: const Duration(days: 7),
          timestampExtractor: (r) => r['time'] as DateTime,
        );

        expect(pruned, 1);
        expect(records.length, 2);
        expect(records.first['id'], '2');
      },
    );

    // DATA-020
    test(
      'DATA-020: crash-resistant cleaner removes dangling staged and tmp keys',
      () {
        final store = <String, dynamic>{
          'user_pref': 'active_value',
          'user_pref.stage': 'dangling_from_crash',
          'cache_avatar.tmp': 'incomplete_download',
        };

        final cleaned = coordinator.cleanupDanglingStagedEntries(store);
        expect(cleaned, 2);
        expect(store.containsKey('user_pref.stage'), isFalse);
        expect(store.containsKey('cache_avatar.tmp'), isFalse);
        expect(store.containsKey('user_pref'), isTrue);
      },
    );
  });
}
