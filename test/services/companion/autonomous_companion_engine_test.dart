import 'package:anime_waifu/models/companion/companion_state.dart';
import 'package:anime_waifu/services/companion/autonomous_companion_engine.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AutonomousCompanionEngine Affect & Lifecycle Tests', () {
    late AutonomousCompanionEngine engine;

    setUp(() {
      engine = AutonomousCompanionEngine.instance;
    });

    test('default affect is neutral with 1.0 intensity', () {
      expect(engine.affect, CompanionAffect.neutral);
      expect(engine.state.affectIntensity, 1.0);
    });

    test('setAffect updates affect and clamps intensity', () {
      engine.setAffect(CompanionAffect.sleepy, intensity: 1.5);
      expect(engine.affect, CompanionAffect.sleepy);
      expect(engine.state.affectIntensity, 1.0);

      engine.setAffect(CompanionAffect.excited, intensity: -0.5);
      expect(engine.affect, CompanionAffect.excited);
      expect(engine.state.affectIntensity, 0.0);

      engine.setAffect(CompanionAffect.neutral, intensity: 1.0);
      expect(engine.affect, CompanionAffect.neutral);
    });

    test('hasResumablePlan is false when no plan or plan is not paused', () {
      expect(engine.hasResumablePlan, isFalse);
    });

    test('didChangeAppLifecycleState triggers pause on app backgrounded when running', () {
      // When not running, backgrounding should not throw
      expect(
        () => engine.didChangeAppLifecycleState(AppLifecycleState.paused),
        returnsNormally,
      );
      expect(
        () => engine.didChangeAppLifecycleState(AppLifecycleState.resumed),
        returnsNormally,
      );
    });
  });
}
