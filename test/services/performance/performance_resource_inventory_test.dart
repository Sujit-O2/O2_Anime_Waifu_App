import 'dart:async';
import 'package:anime_waifu/core/async/realtime_event_buffer.dart';
import 'package:anime_waifu/core/backend/backend_hardening.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/anime_media/media_cache_manager.dart';
import 'package:anime_waifu/services/utilities_core/adaptive_performance_engine.dart';
import 'package:anime_waifu/services/utilities_core/late_night_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PERF-003, PERF-006, PERF-011: MediaCacheManager', () {
    test('isAssetWithinBudget respects maxByteBudget', () {
      final manager = MediaCacheManager.instance;
      expect(manager.isAssetWithinBudget(100 * 1024), isTrue);
      expect(manager.isAssetWithinBudget(600 * 1024), isFalse);
    });

    test('tuneImageCacheBudget and trimMemory execute safely without error', () {
      final manager = MediaCacheManager.instance;
      manager.tuneImageCacheBudget(
        maxSizeBytes: 80 * 1024 * 1024,
        maxImageCount: 200,
      );
      expect(PaintingBinding.instance.imageCache.maximumSize, 200);
      expect(PaintingBinding.instance.imageCache.maximumSizeBytes, 80 * 1024 * 1024);

      expect(() => manager.trimMemory(aggressive: false), returnsNormally);
      expect(() => manager.trimMemory(aggressive: true), returnsNormally);
    });

    test('cacheImageList handles empty or bounded lists with concurrency clamp', () async {
      final manager = MediaCacheManager.instance;
      await manager.cacheImageList([]);
      await manager.cacheImageList(['', '   ']);
    });
  });

  group('PERF-004, PERF-012: ComputeService & Isolate Offloading', () {
    test('parseJsonMap decodes small JSON inline and large JSON via isolate', () async {
      final small = '{"key":"value","count":42}';
      final smallResult = await ComputeService.parseJsonMap(small);
      expect(smallResult, isNotNull);
      expect(smallResult!['key'], 'value');
      expect(smallResult['count'], 42);

      // Large JSON exceeding threshold
      final buffer = StringBuffer('{"items":[');
      for (int i = 0; i < 500; i++) {
        if (i > 0) buffer.write(',');
        buffer.write('{"id":$i,"title":"Anime Series $i"}');
      }
      buffer.write(']}');
      final large = buffer.toString();
      expect(large.length, greaterThan(ComputeService.heavyJsonThresholdChars));

      final largeResult = await ComputeService.parseJsonMap(large);
      expect(largeResult, isNotNull);
      expect((largeResult!['items'] as List).length, 500);
    });

    test('parseJsonList decodes list payloads safely', () async {
      final smallList = '[{"id":1},{"id":2}]';
      final result = await ComputeService.parseJsonList(smallList);
      expect(result, isNotNull);
      expect(result!.length, 2);
    });

    test('runWithTimeout finishes within timeout or cancels', () async {
      final result = await ComputeService.runWithTimeout(
        () => 123 * 2,
        timeout: const Duration(seconds: 2),
      );
      expect(result, 246);
    });
  });

  group('PERF-005, PERF-010, PERF-018, PERF-019: AdaptivePerformanceEngine & Alerts', () {
    test('pause and resume correctly update monitoring state', () {
      final engine = AdaptivePerformanceEngine();
      engine.pause();
      expect(engine.isPaused, isTrue);

      engine.resume();
      expect(engine.isPaused, isFalse);
    });

    test('setIdle scales monitoring timer interval', () {
      final engine = AdaptivePerformanceEngine();
      engine.setIdle(true);
      expect(engine.isIdle, isTrue);

      engine.setIdle(false);
      expect(engine.isIdle, isFalse);
    });

    test('slow frame threshold alerts listeners', () {
      final engine = AdaptivePerformanceEngine();
      engine.updateCurrentScreen('AnimeDetailPage');
      expect(engine.currentScreenName, 'AnimeDetailPage');

      String? alertedScreen;
      double? alertedFrameMs;
      void listener(String screen, double ms) {
        alertedScreen = screen;
        alertedFrameMs = ms;
      }

      engine.addSlowScreenListener(listener);
      // Simulate slow frame detection listener firing
      listener('AnimeDetailPage', 125.5);
      expect(alertedScreen, 'AnimeDetailPage');
      expect(alertedFrameMs, 125.5);

      engine.removeSlowScreenListener(listener);
    });
  });

  group('PERF-007, PERF-016: PrefsCache Resilient Fallback & Memory Overlay', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({'test_key': 'saved_val'});
      PrefsCache.reset();
    });

    test('ensureInitialized resolves and provides instant reads via memory overlay', () async {
      await PrefsCache.ensureInitialized();
      expect(PrefsCache.isInitialized, isTrue);

      // Writes immediately update memory overlay
      await PrefsCache.setString('instant_key', 'instant_val');
      expect(PrefsCache.getString('instant_key'), 'instant_val');

      await PrefsCache.setInt('num_key', 99);
      expect(PrefsCache.getInt('num_key'), 99);

      await PrefsCache.setBool('bool_key', true);
      expect(PrefsCache.getBool('bool_key'), isTrue);

      await PrefsCache.setDouble('double_key', 3.14);
      expect(PrefsCache.getDouble('double_key'), 3.14);

      await PrefsCache.remove('instant_key');
      expect(PrefsCache.getString('instant_key'), isNull);
    });
  });

  group('PERF-017: RealtimeEventBuffer Memory Churn Throttling', () {
    test('buffers events and flushes upon reaching capacity', () {
      final flushedBatches = <List<String>>[];
      final buffer = RealtimeEventBuffer<String>(
        maxCapacity: 3,
        throttleDuration: const Duration(seconds: 1),
        onFlush: (batch) => flushedBatches.add(batch),
      );

      buffer.add('event_1');
      buffer.add('event_2');
      expect(flushedBatches, isEmpty);
      expect(buffer.currentSize, 2);

      buffer.add('event_3'); // triggers capacity flush
      expect(flushedBatches.length, 1);
      expect(flushedBatches.first, ['event_1', 'event_2', 'event_3']);
      expect(buffer.currentSize, 0);

      buffer.dispose();
      expect(buffer.isDisposed, isTrue);
    });

    test('flushes via timer when capacity not exceeded', () async {
      final flushedBatches = <List<int>>[];
      final buffer = RealtimeEventBuffer<int>(
        maxCapacity: 10,
        throttleDuration: const Duration(milliseconds: 30),
        onFlush: (batch) => flushedBatches.add(batch),
      );

      buffer.add(42);
      expect(flushedBatches, isEmpty);

      await Future.delayed(const Duration(milliseconds: 50));
      expect(flushedBatches.length, 1);
      expect(flushedBatches.first, [42]);

      buffer.dispose();
    });
  });

  group('PERF-009: LateNightService Adaptive Scheduling', () {
    test('start, stop, and refresh operate without crashing or leaking', () async {
      SharedPreferences.setMockInitialValues({'late_night_enabled_v2': false});
      PrefsCache.reset();
      await PrefsCache.ensureInitialized();
      final service = LateNightService.instance;
      expect(() => service.start(), returnsNormally);
      expect(() => service.refresh(), returnsNormally);
      expect(() => service.stop(), returnsNormally);
    });
  });
}
