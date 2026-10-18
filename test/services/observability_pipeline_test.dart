import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/core/observability/feature_event_bus.dart';
import 'package:anime_waifu/core/observability/crashlytics_reporter.dart';
import 'package:anime_waifu/core/observability/observability_navigator_observer.dart';
import 'package:anime_waifu/core/security/privacy_guard.dart';
import 'package:anime_waifu/services/analytics_monitoring/performance_monitoring_service.dart';
import 'package:anime_waifu/services/app_log.dart';
import 'package:anime_waifu/services/utilities_core/crash_reporting_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/unawaited_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => AppLog.instance.clearAll());

  test('records structured fields after redacting private values', () {
    AppLog.instance.record(
      LogLevel.error,
      'Network',
      'request failed api_key=top-secret Bearer abc123',
      category: 'network',
      eventName: 'request.failed',
      fields: const <String, Object?>{
        'endpoint': '/v1/items',
        'durationMs': 18,
        'email': 'person@example.com',
        'apiKey': 'top-secret',
        'message': 'private user text',
      },
    );

    final entry = AppLog.instance.live.single;
    expect(entry.level, LogLevel.error);
    expect(entry.category, 'network');
    expect(entry.eventName, 'request.failed');
    expect(entry.fields, containsPair('endpoint', '/v1/items'));
    expect(entry.fields, containsPair('durationMs', 18));
    expect(entry.fields.keys, isNot(contains('email')));
    expect(entry.fields.keys, isNot(contains('apiKey')));
    expect(entry.fields.keys, isNot(contains('message')));
    expect(entry.fullFormatted, isNot(contains('top-secret')));
    expect(entry.fullFormatted, isNot(contains('abc123')));
    expect(entry.toJson()['severity'], 'error');
  });

  test('maps legacy logger tags into standard diagnostic categories', () {
    AppLogger.error('HttpClient', 'request failed');
    AppLogger.warn('StorageMaintenance', 'cleanup delayed');

    expect(
      AppLog.instance.live.map((entry) => entry.category),
      containsAll(<String>['network', 'storage']),
    );
  });

  test('propagates a correlation id through asynchronous work', () async {
    await AppLog.withCorrelationId(() async {
      AppLogger.event(category: 'startup', name: 'bootstrap.ready');
    }, correlationId: 'flow-test-1');

    expect(AppLog.instance.live.single.correlationId, 'flow-test-1');
  });

  test('measures outcomes and keeps the original operation error', () async {
    final result = await AppLogger.measure<int>(
      category: 'storage',
      operation: 'cache.read',
      action: () async => 7,
      budget: Duration.zero,
    );
    expect(result, 7);

    await expectLater(
      AppLogger.measure<void>(
        category: 'network',
        operation: 'request.send',
        action: () async => throw StateError('request failed'),
      ),
      throwsA(isA<StateError>()),
    );

    expect(AppLog.instance.outcomeCounts['storage.success'], 1);
    expect(AppLog.instance.outcomeCounts['network.failure'], 1);
    expect(
      AppLog.instance.live.any(
        (entry) => entry.eventName == 'performance.budget_exceeded',
      ),
      isTrue,
    );
    expect(
      AppLog.instance.live.any(
        (entry) =>
            entry.eventName == 'operation.failure' &&
            entry.correlationId != null,
      ),
      isTrue,
    );

    await expectLater(
      AppLogger.measure<void>(
        category: 'network',
        operation: 'request.cancelled',
        action: () async => throw StateError('cancelled by caller'),
        isCancellation: (_) => true,
      ),
      throwsA(isA<StateError>()),
    );
    expect(AppLog.instance.outcomeCounts['network.cancelled'], 1);
  });

  test('samples low-priority logs but retains warnings and errors', () {
    for (var i = 0; i < AppLog.maxLowPriorityPerTagPerMinute + 5; i++) {
      AppLog.instance.record(LogLevel.debug, 'Heartbeat', 'tick $i');
    }
    AppLog.instance.record(LogLevel.warn, 'Heartbeat', 'degraded');
    AppLog.instance.record(LogLevel.error, 'Heartbeat', 'failed');

    expect(
      AppLog.instance.live.where((entry) => entry.level == LogLevel.debug),
      hasLength(AppLog.maxLowPriorityPerTagPerMinute),
    );
    expect(AppLog.instance.droppedLowPriorityCount, 5);
    expect(
      AppLog.instance.live.where((entry) => entry.level == LogLevel.warn),
      hasLength(1),
    );
    expect(
      AppLog.instance.live.where((entry) => entry.level == LogLevel.error),
      hasLength(1),
    );
  });

  test('AI response previews are not copied into app logs', () {
    FeatureEventBus.instance.emit(
      AiResponseEvent(responsePreview: 'private conversation text', latencyMs: 9),
    );

    expect(AppLog.instance.live.single.message, 'ai_response');
    expect(AppLog.instance.live.single.fields, isNot(contains('preview')));
    expect(AppLog.instance.live.single.fullFormatted, isNot(contains('private conversation text')));
  });

  test('crash reporting does not call Firebase when consent is denied', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await PrivacyGuard.instance.setConsent(
      PrivacyFeature.crashReporting,
      given: false,
    );

    await CrashlyticsReporter.recordError(
      StateError('private failure text'),
      StackTrace.current,
      reason: 'private failure text',
      fatal: false,
    );

    expect(AppLog.instance.live, isNotEmpty);
    expect(AppLog.instance.live.last.message, isNot(contains('private failure text')));
  });

  test('safeUnawaited captures errors from non-void futures', () async {
    safeUnawaited(
      Future<int>.error(StateError('async operation failed')),
      context: 'test.integerFuture',
    );
    await Future<void>.delayed(Duration.zero);

    expect(
      AppLog.instance.live.any(
        (entry) => entry.message.contains('Unhandled error in [test.integerFuture]'),
      ),
      isTrue,
    );
  });

  test('support reports omit log messages and include safe structured fields', () {
    AppLog.instance.record(
      LogLevel.error,
      'Network',
      'private request body: do not share',
      category: 'network',
      eventName: 'request.failed',
      fields: const <String, Object?>{'statusCode': 503, 'message': 'private'},
    );

    final report = AppLog.instance.createSupportReport(
      entries: AppLog.instance.live,
    );

    expect(report, contains('request.failed'));
    expect(report, contains('statusCode'));
    expect(report, isNot(contains('private request body')));
    expect(report, isNot(contains('private')));
  });

  test('purges local records after the diagnostic retention window', () {
    AppLog.instance.record(LogLevel.info, 'Test', 'temporary record');

    AppLog.instance.purgeExpired(
      now: DateTime.now().add(AppLog.retentionWindow + const Duration(seconds: 1)),
    );

    expect(AppLog.instance.live, isEmpty);
  });

  test('analytics telemetry skips Firebase access without consent', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await PrivacyGuard.instance.setConsent(
      PrivacyFeature.analytics,
      given: false,
    );

    await PerformanceMonitoringService.logAppLaunch();

    expect(
      AppLog.instance.live.where((entry) => entry.eventName == 'app_launch'),
      isEmpty,
    );
  });

  test('clearAllData removes persisted local diagnostic stores', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'crash_reports': <String>['stale-crash'],
      'error_logs': <String>['stale-error'],
    });

    await CrashReportingService().clearAllData();
    final prefs = await SharedPreferences.getInstance();

    expect(prefs.getStringList('crash_reports'), isNull);
    expect(prefs.getStringList('error_logs'), isNull);
  });

  testWidgets('route timings omit route names and their arguments', (
    tester,
  ) async {
    final observer = ObservabilityNavigatorObserver();
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: <NavigatorObserver>[observer],
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  settings: const RouteSettings(
                    name: '/private?token=do-not-log',
                  ),
                  builder: (_) => const Scaffold(body: Text('destination')),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final transitions = AppLog.instance.live
        .where((entry) => entry.eventName == 'route_transition.completed');
    expect(transitions, isNotEmpty);
    expect(
      transitions.last.fullFormatted,
      isNot(contains('do-not-log')),
    );
    expect(transitions.last.fields, contains('durationMs'));
  });
}