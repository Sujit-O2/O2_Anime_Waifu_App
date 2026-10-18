import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/app_bootstrapper.dart';

/// BOOT-011 — pins the staged bootstrap split via static introspection.
/// Nothing here executes a bootstrap stage (platform channels are not mocked
/// in unit tests); the assertions cover the exposed constants, the tearoff
/// symbols, and the ordering/membership of the movers inside the source.
void main() {
  final bootstrapperSource = File(
    'lib/core/app_bootstrapper.dart',
  );

  String stageARegion(String source) {
    final start = source.indexOf('static Future<void> bootstrapCriticalServices');
    final end = source.indexOf('static Future<void> bootstrapDeferredServices');
    expect(start, greaterThan(-1), reason: 'Stage A method must exist');
    expect(end, greaterThan(start), reason: 'Stage A must precede Stage B');
    return source.substring(start, end);
  }

  String stageBRegion(String source) {
    final start = source.indexOf('static Future<void> bootstrapDeferredServices');
    final end = source.indexOf('static Future<void> bootstrapAllServices');
    expect(start, greaterThan(-1), reason: 'Stage B method must exist');
    expect(end, greaterThan(start), reason: 'Stage B must precede the composition');
    return source.substring(start, end);
  }

  group('AppBootstrapper stages (BOOT-011)', () {
    test('stage seams are exposed for static introspection', () {
      // Tearoffs resolve — the three entry points exist as static symbols.
      expect(
        AppBootstrapper.bootstrapCriticalServices,
        isA<Future<void> Function()>(),
      );
      expect(
        AppBootstrapper.bootstrapDeferredServices,
        isA<Future<void> Function()>(),
      );
      expect(
        AppBootstrapper.bootstrapAllServices,
        isA<Future<void> Function()>(),
      );

      // Stage A lazy membership is a const seam so it stays inspectable.
      expect(
        AppBootstrapper.stageACriticalLazyServices,
        unorderedEquals(<String>['workmanager', 'smartNotification']),
      );

      // Stage B must be deferred by a strictly positive delay.
      expect(
        AppBootstrapper.stageBDelay,
        greaterThan(Duration.zero),
      );
    });

    test(
      'Stage A body: router-ready, DI, lazy-critical — no heavy chain',
      () {
        final source = bootstrapperSource.readAsStringSync();
        final stageA = stageARegion(source);

        expect(stageA, contains('signalRouterReady'));
        expect(stageA, contains('initServiceLocator'));
        expect(stageA, contains('registerLazyPlatformServices'));
        expect(stageA, contains('initCritical(stageACriticalLazyServices)'));

        // Heavy chain must not have crept into Stage A.
        expect(stageA, isNot(contains('logAppLaunch')));
        expect(stageA, isNot(contains('MegaPowerfulServicesOrchestrator')));
        expect(stageA, isNot(contains('initializeNotificationService')));
      },
      skip: !bootstrapperSource.existsSync(),
    );

    test(
      'Stage B body: proactive, storage, widgets, FCM, heavy chain',
      () {
        final source = bootstrapperSource.readAsStringSync();
        final stageB = stageBRegion(source);

        expect(stageB, contains('ensureProactiveBackgroundHealthy'));
        expect(stageB, contains('runDailyStorageMaintenance'));
        expect(stageB, contains('updateQuoteWidget'));
        expect(stageB, contains('refreshAllWidgets'));
        expect(stageB, contains('initializeNotificationService'));
        expect(stageB, contains('logAppLaunch'));
        expect(stageB, contains('MegaPowerfulServicesOrchestrator'));

        // Every Stage B item keeps its per-item guard: failures are caught,
        // never rethrown.
        expect(stageB, contains('catchError'));
        expect(stageB, contains('safeUnawaited'));
      },
      skip: !bootstrapperSource.existsSync(),
    );

    test(
      'main.dart schedules Stage A before Stage B behind stageBDelay',
      () {
        final source = File('lib/main.dart').readAsStringSync();
        // lastIndexOf ignores doc-comment mentions on main.dart:38-40 and
        // reads the invocation order in executable code instead.
        final stageAIdx = source.lastIndexOf('bootstrapCriticalServices');
        final delayIdx = source.lastIndexOf('stageBDelay');
        final stageBIdx = source.lastIndexOf('bootstrapDeferredServices');

        expect(stageAIdx, greaterThan(-1));
        expect(delayIdx, greaterThan(stageAIdx));
        expect(stageBIdx, greaterThan(delayIdx));
      },
      skip: !File('lib/main.dart').existsSync(),
    );
  });
}
