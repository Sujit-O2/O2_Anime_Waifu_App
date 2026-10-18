import 'package:anime_waifu/utils/battery_optimizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BatteryOptimizer (Epic C36)', () {
    test('supports static optimize', () {
      expect(() => BatteryOptimizer.optimize(), returnsNormally);
    });

    test('supports instance optimize', () {
      const optimizer = BatteryOptimizer();
      expect(() => optimizer.optimize(), returnsNormally);
    });

    test('supports top-level optimize', () {
      expect(() => optimize(), returnsNormally);
    });
  });
}
