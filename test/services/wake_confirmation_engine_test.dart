import 'package:anime_waifu/services/wake/wake_confirmation_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WakeConfirmationEngine', () {
    test('fires after N consecutive threshold crossings', () {
      final engine = WakeConfirmationEngine(
          threshold: 0.55, fastPassThreshold: 0.92, consecutiveNeeded: 3);
      expect(engine.process(0.60), isFalse, reason: '1/3');
      expect(engine.process(0.60), isFalse, reason: '2/3');
      expect(engine.process(0.60), isTrue, reason: '3/3 -> fire');
      expect(engine.fireCount, 1);
    });

    test('sub-threshold frame resets the streak', () {
      final engine = WakeConfirmationEngine(
          threshold: 0.55, fastPassThreshold: 0.92, consecutiveNeeded: 3);
      engine.process(0.60);
      engine.process(0.60);
      expect(engine.process(0.40), isFalse);
      // streak reset; need 3 fresh crossings
      expect(engine.process(0.60), isFalse);
      expect(engine.process(0.60), isFalse);
      expect(engine.process(0.60), isTrue);
      expect(engine.fireCount, 1);
    });

    test('fast-pass fires on a single very confident frame', () {
      final engine = WakeConfirmationEngine(
          threshold: 0.55, fastPassThreshold: 0.92, consecutiveNeeded: 3);
      expect(engine.process(0.95), isTrue);
      expect(engine.fireCount, 1);
    });

    test('cooldown blocks retrigger within the window', () {
      final engine = WakeConfirmationEngine(
        threshold: 0.55,
        fastPassThreshold: 0.92,
        consecutiveNeeded: 3,
        cooldown: const Duration(seconds: 4),
      );
      expect(engine.process(0.95), isTrue);
      expect(engine.fireCount, 1);
      // immediately re-present the same strong frame — must be suppressed.
      expect(engine.process(0.95), isFalse, reason: 'cooldown');
      expect(engine.lastReason, 'cooldown');
      expect(engine.fireCount, 1);
    });

    test('cooldown does not block after it elapses', () async {
      final engine = WakeConfirmationEngine(
        threshold: 0.55,
        fastPassThreshold: 0.92,
        consecutiveNeeded: 3,
        cooldown: const Duration(milliseconds: 50),
      );
      expect(engine.process(0.95), isTrue);
      await Future.delayed(const Duration(milliseconds: 90));
      expect(engine.process(0.95), isTrue, reason: 'cooldown elapsed');
      expect(engine.fireCount, 2);
    });
  });
}
