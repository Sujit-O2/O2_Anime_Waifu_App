import 'package:flutter_test/flutter_test.dart';

import 'package:anime_waifu/services/diagnostics/why_engine.dart';

WhyCause cause({
  required String label,
  required double correlation,
  required double contribution,
}) =>
    WhyCause(
      signal: label,
      label: label,
      correlation: correlation,
      severity: 0.5,
      rankScore: correlation,
      contributionPercent: contribution,
      slope: 0,
      intercept: 0,
    );

void main() {
  group('WhyExplanation', () {
    test('no drain summary when total drop is zero', () {
      final exp = WhyExplanation(
        totalBatteryDrop: 0,
        window: const Duration(hours: 1),
        causes: const [],
        generatedAt: DateTime.now(),
        snapshotCount: 5,
      );
      expect(exp.hasDrain, isFalse);
      expect(exp.summary, contains('No battery drain'));
    });

    test('summary names top cause and contribution', () {
      final exp = WhyExplanation(
        totalBatteryDrop: 12,
        window: const Duration(hours: 1),
        causes: [
          cause(label: 'GPS / Location', correlation: 0.9, contribution: 11),
          cause(label: 'CPU / RAM load', correlation: 0.3, contribution: 2),
        ],
        generatedAt: DateTime.now(),
        snapshotCount: 8,
      );
      expect(exp.hasDrain, isTrue);
      expect(exp.summary, contains('GPS / Location'));
      expect(exp.summary, contains('11%'));
    });

    test('toJson includes causes', () {
      final exp = WhyExplanation(
        totalBatteryDrop: 5,
        window: const Duration(hours: 1),
        causes: [cause(label: 'Bluetooth', correlation: 0.4, contribution: 3)],
        generatedAt: DateTime.now(),
        snapshotCount: 4,
      );
      final json = exp.toJson();
      expect(json['totalBatteryDrop'], 5);
      expect(json['causes'], hasLength(1));
    });
  });
}
