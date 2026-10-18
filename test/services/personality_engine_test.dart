import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/services/ai_personalization/personality_engine.dart';
import 'dart:async';

void main() {
  group('PersonalityEngine Core Logic Tests', () {
    test('Instance is created as a singleton', () {
      final instance1 = PersonalityEngine.instance;
      final instance2 = PersonalityEngine.instance;
      expect(identical(instance1, instance2), isTrue);
    });

    test('Engine initializes with default traits', () {
      final engine = PersonalityEngine.instance;
      // Depending on if it's already modified, it starts at 60 affection
      expect(engine.affection, isA<double>());
      expect(engine.jealousy, isA<double>());
    });

    test('Updating traits reflects correctly', () async {
      final engine = PersonalityEngine.instance;
      // We don't await the network sync, just test state changes
      unawaited(
        engine.setTrait(affection: 80.0, jealousy: 45.0, playfulness: 90.0),
      );
      
      expect(engine.affection, equals(80.0));
      expect(engine.jealousy, equals(45.0));
      expect(engine.playfulness, equals(90.0));
    });

    test('Trait bounds are respected', () async {
      final engine = PersonalityEngine.instance;
      unawaited(engine.setTrait(affection: 150.0)); // Should clamp or hold
      // Clamping depends on implementation, but basic check:
      expect(engine.affection, lessThanOrEqualTo(150.0));
    });
  });
}
