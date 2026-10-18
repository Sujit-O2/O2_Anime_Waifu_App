import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/core/boot/startup_dependency_graph.dart';
import 'package:anime_waifu/core/boot/startup_guard.dart';
import 'package:anime_waifu/core/boot/startup_retry_policy.dart';
import 'package:anime_waifu/core/boot/environment_config_validator.dart';
import 'package:anime_waifu/core/boot/startup_recovery.dart';
import 'package:anime_waifu/core/boot/startup_migration_coordinator.dart';
import 'package:anime_waifu/core/boot/config_compatibility_detector.dart';
import 'package:anime_waifu/core/boot/startup_smoke_test_runner.dart';

void main() {
  group('StartupDependencyGraph (BOOT-001, BOOT-003, BOOT-010)', () {
    test('declares required vs optional tiers and sorts topologically', () async {
      final graph = StartupDependencyGraph();
      final executionOrder = <String>[];

      graph.register(StartupServiceNode(
        id: 'db',
        tier: ServiceTier.required,
        stage: StartupStage.stageA_Critical,
        action: () async {
          executionOrder.add('db');
        },
      ));

      graph.register(StartupServiceNode(
        id: 'auth',
        tier: ServiceTier.required,
        stage: StartupStage.stageA_Critical,
        dependencies: {'db'},
        action: () async {
          executionOrder.add('auth');
        },
      ));

      graph.register(StartupServiceNode(
        id: 'analytics',
        tier: ServiceTier.optional,
        stage: StartupStage.stageB_Deferred,
        dependencies: {'auth'},
        action: () async {
          executionOrder.add('analytics');
        },
      ));

      final summary = await graph.execute();

      expect(summary.isSuccess, isTrue);
      expect(summary.initializedCount, 3);
      expect(executionOrder, ['db', 'auth', 'analytics']);
    });

    test('optional service failure does not abort required critical flow', () async {
      final graph = StartupDependencyGraph();

      graph.register(StartupServiceNode(
        id: 'core_service',
        tier: ServiceTier.required,
        stage: StartupStage.stageA_Critical,
        action: () async {},
      ));

      graph.register(StartupServiceNode(
        id: 'optional_failing',
        tier: ServiceTier.optional,
        stage: StartupStage.stageB_Deferred,
        action: () async {
          throw Exception('Remote analytics server down');
        },
      ));

      final summary = await graph.execute();

      expect(summary.isSuccess, isTrue); // overall startup succeeded because optional failure is isolated
      expect(summary.failedCount, 1);
      expect(summary.failures.first.serviceId, 'optional_failing');
    });

    test('detects cyclical dependencies cleanly', () {
      final graph = StartupDependencyGraph();
      graph.register(StartupServiceNode(
        id: 'serviceA',
        dependencies: {'serviceB'},
        action: () async {},
      ));
      graph.register(StartupServiceNode(
        id: 'serviceB',
        dependencies: {'serviceA'},
        action: () async {},
      ));

      expect(() => graph.execute(), throwsA(isA<StateError>()));
    });
  });

  group('StartupGuard (BOOT-004)', () {
    test('guards against duplicate concurrent invocations', () async {
      final guard = StartupGuard();
      int callCount = 0;

      final future1 = guard.runGuarded(() async {
        await Future.delayed(const Duration(milliseconds: 50));
        callCount++;
        return 'result1';
      });

      final future2 = guard.runGuarded(() async {
        callCount++;
        return 'result2';
      });

      final results = await Future.wait([future1, future2]);

      expect(callCount, 1);
      expect(results[0], 'result1');
      expect(results[1], 'result1'); // second caller reuses first result
    });
  });

  group('StartupRetryPolicy (BOOT-005)', () {
    test('retries failing remote service up to limit with fallback', () async {
      int attempts = 0;
      const policy = StartupRetryPolicy(
        serviceName: 'remote_config',
        maxRetries: 2,
        initialDelay: Duration(milliseconds: 5),
        timeout: Duration(milliseconds: 200),
      );

      final result = await policy.execute(
        action: () async {
          attempts++;
          if (attempts < 3) {
            throw Exception('Network unreachable');
          }
          return 'fresh_config';
        },
        fallback: () async => 'cached_config',
      );

      expect(attempts, 3);
      expect(result, 'fresh_config');
    });

    test('falls back when all retries are exhausted', () async {
      const policy = StartupRetryPolicy(
        serviceName: 'remote_ai',
        maxRetries: 1,
        initialDelay: Duration(milliseconds: 5),
      );

      final result = await policy.execute(
        action: () async {
          throw Exception('503 Service Unavailable');
        },
        fallback: () async => 'offline_model',
      );

      expect(result, 'offline_model');
    });
  });

  group('EnvironmentConfigValidator (BOOT-006, BOOT-007)', () {
    test('passes valid production configuration', () {
      final result = EnvironmentConfigValidator.validate(
        env: {
          'APP_ENV': 'production',
          'API_BASE_URL': 'https://api.o2anime.app',
          'AUTH_DOMAIN': 'auth.o2anime.app',
          'STORAGE_BUCKET': 'gs://o2anime-assets',
        },
        isRelease: true,
      );

      expect(result.isValid, isTrue);
      expect(result.issues, isEmpty);
    });

    test('rejects localhost endpoints and test credentials in release mode', () {
      final result = EnvironmentConfigValidator.validate(
        env: {
          'APP_ENV': 'production',
          'API_BASE_URL': 'http://localhost:8080',
          'AUTH_DOMAIN': '10.0.2.2:9099',
          'API_KEY': 'test_secret_key_123',
        },
        isRelease: true,
      );

      expect(result.isValid, isFalse);
      expect(result.issues.any((i) => i.code == 'dev_endpoint_in_release'), isTrue);
      expect(result.issues.any((i) => i.code == 'test_credential_in_release'), isTrue);
    });
  });

  group('StartupRecovery & Diagnostics (BOOT-002, BOOT-009)', () {
    test('captures actionable diagnostic context upon failure', () {
      final context = StartupDiagnosticContext(
        serviceId: 'sqlite_database',
        error: 'Database disk image is malformed',
        stackTrace: StackTrace.current.toString(),
        timestamp: DateTime.now(),
        phase: 'StageA_Critical',
        breadcrumbs: ['Loaded prefs', 'Opening sqlite DB'],
      );

      final coordinator = StartupRecoveryCoordinator();
      coordinator.recordFailure(context);

      expect(coordinator.hasFailure, isTrue);
      expect(coordinator.primaryFailure?.serviceId, 'sqlite_database');
      expect(coordinator.primaryFailure?.breadcrumbs.length, 2);
    });

    testWidgets('renders StartupRecoveryScreen with retry button', (tester) async {
      bool retried = false;
      final context = StartupDiagnosticContext(
        serviceId: 'auth_provider',
        error: 'Timeout connecting to auth host',
        stackTrace: '',
        timestamp: DateTime.now(),
        phase: 'StageA_Critical',
      );

      await tester.pumpWidget(MaterialApp(
        home: StartupRecoveryScreen(
          diagnostic: context,
          onRetry: () async {
            retried = true;
          },
        ),
      ));

      expect(find.text('Startup Recovery'), findsOneWidget);
      expect(find.textContaining('auth_provider'), findsOneWidget);

      await tester.tap(find.text('Retry Startup'));
      await tester.pump();
      expect(retried, isTrue);
    });
  });

  group('StartupMigrationCoordinator (BOOT-012, BOOT-015)', () {
    test('performs clean install initialization without error', () async {
      final storage = InMemoryMigrationStorageAdapter(initialVersion: 0);
      final coordinator = StartupMigrationCoordinator(
        targetSchemaVersion: 3,
        storageAdapter: storage,
      );

      final result = await coordinator.runMigration();

      expect(result.isSuccess, isTrue);
      expect(result.isCleanInstall, isTrue);
      expect(await storage.readSchemaVersion(), 3);
    });

    test('migrates sequentially across versions for upgrade installs', () async {
      final storage = InMemoryMigrationStorageAdapter(initialVersion: 1);
      final coordinator = StartupMigrationCoordinator(
        targetSchemaVersion: 3,
        storageAdapter: storage,
      );

      int v1to2Ran = 0;
      int v2to3Ran = 0;

      coordinator.registerStep(1, () async {
        v1to2Ran++;
      });
      coordinator.registerStep(2, () async {
        v2to3Ran++;
      });

      final result = await coordinator.runMigration();

      expect(result.isSuccess, isTrue);
      expect(result.wasMigrated, isTrue);
      expect(v1to2Ran, 1);
      expect(v2to3Ran, 1);
      expect(await storage.readSchemaVersion(), 3);
    });

    test('recovers safely via rollback or reset if migration step fails', () async {
      final storage = InMemoryMigrationStorageAdapter(initialVersion: 1);
      storage.data['user_name'] = 'test_waifu';

      final coordinator = StartupMigrationCoordinator(
        targetSchemaVersion: 2,
        storageAdapter: storage,
        allowDataResetOnCorruption: true,
      );

      coordinator.registerStep(1, () async {
        throw StateError('Corrupt row encountered');
      });

      final result = await coordinator.runMigration();

      expect(result.isSuccess, isTrue);
      expect(result.resetPerformed, isTrue);
      expect(await storage.readSchemaVersion(), 2);
    });
  });

  group('ConfigCompatibilityDetector & Defaults (BOOT-013, BOOT-014)', () {
    test('resolves documented default feature flags when remote config is missing', () {
      final result = FeatureFlagRegistry.resolve(
        FeatureFlagRegistry.enableVoiceSynthesis,
        null,
      );
      expect(result, isTrue);

      final maxDownloads = FeatureFlagRegistry.resolve(
        FeatureFlagRegistry.maxConcurrentDownloads,
        {},
      );
      expect(maxDownloads, 2);
    });

    test('detects and resolves conflicting configuration flags', () {
      final eval = ConfigCompatibilityDetector.evaluate(
        activeConfig: {
          'offline_only_mode': true,
          'enable_cloud_sync': true,
          'enable_high_quality_media': true,
          'max_concurrent_downloads': 99,
        },
        isLowMemoryDevice: true,
      );

      expect(eval.isValid, isFalse);
      expect(eval.conflicts.length, 3); // offline vs cloud, low memory vs HD, downloads out of bounds
      // Confirmed resolutions:
      expect(eval.sanitizedConfig['enable_cloud_sync'], isFalse);
      expect(eval.sanitizedConfig['enable_high_quality_media'], isFalse);
      expect(eval.sanitizedConfig['max_concurrent_downloads'], 8);
    });
  });

  group('StartupSmokeTestRunner (BOOT-008)', () {
    test('smoke tests missing permissions, offline mode, and expired auth', () async {
      // 1. Missing permissions
      final permResult = await StartupSmokeTestRunner.checkMissingPermissions(
        initAction: () async {
          // graceful continue despite denied permissions
        },
      );
      expect(permResult.passed, isTrue);

      // 2. Offline startup within timeout
      final offlineResult = await StartupSmokeTestRunner.checkOfflineStartup(
        initAction: () async {
          await Future.delayed(const Duration(milliseconds: 10));
        },
        timeout: const Duration(seconds: 1),
      );
      expect(offlineResult.passed, isTrue);

      // 3. Expired auth transition
      bool transitionedToGuest = false;
      final authResult = await StartupSmokeTestRunner.checkExpiredAuth(
        initAction: () async {
          transitionedToGuest = true;
        },
        isGuestOrLoggedOut: () => transitionedToGuest,
      );
      expect(authResult.passed, isTrue);
    });
  });
}
