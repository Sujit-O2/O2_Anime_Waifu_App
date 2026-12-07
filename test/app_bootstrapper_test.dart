import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/app_bootstrapper.dart';

void main() {
  group('AppBootstrapper Tests (Epic C17)', () {
    test('loadEnvSafely completes without errors', () async {
      await expectLater(AppBootstrapper.loadEnvSafely(), completes);
    });

    test('disableRuntimeLogs executes safely', () {
      // Should not throw
      expect(() => AppBootstrapper.disableRuntimeLogs(), returnsNormally);
    });
  });
}
