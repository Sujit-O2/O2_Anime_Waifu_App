// C9 — Tests for BoundaryManager integration layers and boundary isolation.

import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/boundaries/boundary_manager.dart';

class _MockPlatformAdapter implements IBoundaryAdapter {
  @override
  final String id = 'mock_platform';

  @override
  final BoundaryLayer layer = BoundaryLayer.platform;

  @override
  final Set<BoundaryLayer> supportedTargets = {
    BoundaryLayer.core,
    BoundaryLayer.ui,
  };

  BoundaryStatus _status = BoundaryStatus.uninitialized;

  @override
  BoundaryStatus get status => _status;

  bool initialized = false;
  bool disposed = false;

  @override
  Future<void> initialize() async {
    initialized = true;
    _status = BoundaryStatus.ready;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    _status = BoundaryStatus.disposed;
  }

  @override
  Future<T> handle<T>(BoundaryRequest<T> request) async {
    if (request.action == 'get_battery_level') {
      return 85 as T;
    }
    if (request.action == 'fail_action') {
      throw StateError('Simulated platform failure');
    }
    return 'ok' as T;
  }
}

class _MockCoreAdapter implements IBoundaryAdapter {
  @override
  final String id = 'mock_core';

  @override
  final BoundaryLayer layer = BoundaryLayer.core;

  @override
  final Set<BoundaryLayer> supportedTargets = {
    BoundaryLayer.platform,
    BoundaryLayer.ui,
  };

  BoundaryStatus _status = BoundaryStatus.ready;

  @override
  BoundaryStatus get status => _status;

  @override
  Future<void> initialize() async {
    _status = BoundaryStatus.ready;
  }

  @override
  Future<void> dispose() async {
    _status = BoundaryStatus.disposed;
  }

  @override
  Future<T> handle<T>(BoundaryRequest<T> request) async {
    if (request.action == 'process_data') {
      return {'processed': true} as T;
    }
    return true as T;
  }
}

void main() {
  group('BoundaryManager Tests (Epic C9)', () {
    late BoundaryManager manager;

    setUp(() {
      manager = BoundaryManager.isolated();
    });

    tearDown(() async {
      await manager.disposeAll();
    });

    test('registers, retrieves, and unregisters adapters', () async {
      final adapter = _MockPlatformAdapter();
      manager.registerAdapter(adapter);

      expect(manager.hasAdapter('mock_platform'), isTrue);
      expect(manager.getAdapter('mock_platform'), equals(adapter));
      expect(manager.registeredAdapterIds, contains('mock_platform'));

      await manager.unregisterAdapter('mock_platform');
      expect(manager.hasAdapter('mock_platform'), isFalse);
      expect(adapter.disposed, isTrue);
    });

    test('initializes and disposes all registered adapters', () async {
      final platformAdapter = _MockPlatformAdapter();
      final coreAdapter = _MockCoreAdapter();

      manager.registerAdapter(platformAdapter);
      manager.registerAdapter(coreAdapter);

      expect(platformAdapter.initialized, isFalse);

      await manager.initializeAll();
      expect(platformAdapter.initialized, isTrue);
      expect(manager.isInitialized, isTrue);
      expect(manager.isPlatformReady, isTrue);
      expect(manager.isCoreReady, isTrue);

      await manager.disposeAll();
      expect(platformAdapter.disposed, isTrue);
      expect(manager.isInitialized, isFalse);
      expect(manager.registeredAdapterIds.isEmpty, isTrue);
    });

    test('executes successful cross-boundary request', () async {
      final platformAdapter = _MockPlatformAdapter();
      manager.registerAdapter(platformAdapter);

      final request = BoundaryRequest<int>(
        action: 'get_battery_level',
        source: BoundaryLayer.ui,
        target: BoundaryLayer.platform,
      );

      final response = await manager.execute<int>(request);

      expect(response.isSuccess, isTrue);
      expect(response.data, equals(85));
      expect(manager.metrics.successfulInvocations, equals(1));
      expect(manager.metrics.totalInvocations, equals(1));
    });

    test('handles failure with fallback value', () async {
      final platformAdapter = _MockPlatformAdapter();
      manager.registerAdapter(platformAdapter);

      final request = BoundaryRequest<int>(
        action: 'fail_action',
        source: BoundaryLayer.core,
        target: BoundaryLayer.platform,
        policy: BoundaryExecutionPolicy.resilient,
      );

      final response = await manager.execute<int>(
        request,
        fallbackValue: -1,
      );

      expect(response.isSuccess, isTrue);
      expect(response.data, equals(-1));
      expect(manager.metrics.failedInvocations, equals(1));
      expect(manager.metrics.fallbackInvocations, equals(1));
    });

    test('handles failure with fallback handler', () async {
      final platformAdapter = _MockPlatformAdapter();
      manager.registerAdapter(platformAdapter);

      final request = BoundaryRequest<int>(
        action: 'fail_action',
        source: BoundaryLayer.ui,
        target: BoundaryLayer.platform,
        policy: BoundaryExecutionPolicy.resilient,
      );

      final response = await manager.execute<int>(
        request,
        fallbackHandler: () => 42,
      );

      expect(response.isSuccess, isTrue);
      expect(response.data, equals(42));
      expect(manager.metrics.fallbackInvocations, equals(1));
    });

    test('strict policy returns failure on error without fallback', () async {
      final platformAdapter = _MockPlatformAdapter();
      manager.registerAdapter(platformAdapter);

      final request = BoundaryRequest<int>(
        action: 'fail_action',
        source: BoundaryLayer.ui,
        target: BoundaryLayer.platform,
        policy: BoundaryExecutionPolicy.strict,
      );

      final response = await manager.execute<int>(request);

      expect(response.isSuccess, isFalse);
      expect(response.error, isA<StateError>());
    });

    test('invokePlatform and invokeCore helpers work properly', () async {
      manager.registerAdapter(_MockPlatformAdapter());
      manager.registerAdapter(_MockCoreAdapter());

      final battery = await manager.invokePlatform<int>(
        action: 'get_battery_level',
        caller: BoundaryLayer.ui,
      );
      expect(battery, equals(85));

      final processed = await manager.invokeCore<Map<String, dynamic>>(
        action: 'process_data',
        caller: BoundaryLayer.ui,
      );
      expect(processed, equals({'processed': true}));
    });

    test('emits boundary events to event stream', () async {
      manager.registerAdapter(_MockPlatformAdapter());
      final events = <BoundaryEvent>[];
      final sub = manager.events.listen(events.add);

      await manager.invokePlatform<int>(
        action: 'get_battery_level',
        caller: BoundaryLayer.ui,
      );

      await Future.delayed(const Duration(milliseconds: 10));
      expect(events.length, equals(1));
      expect(events.first.action, equals('get_battery_level'));
      expect(events.first.success, isTrue);
      expect(events.first.source, equals(BoundaryLayer.ui));
      expect(events.first.target, equals(BoundaryLayer.platform));

      await sub.cancel();
    });

    test('tracks and resets metrics accurately', () async {
      manager.registerAdapter(_MockPlatformAdapter());

      await manager.invokePlatform<int>(
        action: 'get_battery_level',
        caller: BoundaryLayer.ui,
      );

      await manager.invokePlatform<int>(
        action: 'fail_action',
        caller: BoundaryLayer.ui,
        fallback: 0,
      );

      expect(manager.metrics.totalInvocations, equals(2));
      expect(manager.metrics.successfulInvocations, equals(1));
      expect(manager.metrics.failedInvocations, equals(1));
      expect(manager.metrics.fallbackInvocations, equals(1));
      expect(manager.metrics.failureRate, equals(0.5));

      manager.resetMetrics();
      expect(manager.metrics.totalInvocations, equals(0));
      expect(manager.metrics.failureRate, equals(0.0));
    });
  });
}
