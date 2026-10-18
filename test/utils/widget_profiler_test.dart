import 'package:anime_waifu/utils/widget_profiler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WidgetProfiler (Epic C33)', () {
    test('supports static profileBuild', () {
      expect(() => WidgetProfiler.profileBuild(), returnsNormally);
      expect(
        () => WidgetProfiler.profileBuild('MyWidget'),
        returnsNormally,
      );
      expect(
        WidgetProfiler.profileBuild('MyWidget', () => 42),
        equals(42),
      );
      expect(
        WidgetProfiler.profileBuild(() => 'built'),
        equals('built'),
      );
    });

    test('supports instance profileBuild', () {
      const profiler = WidgetProfiler();
      expect(() => profiler.profileBuild(), returnsNormally);
      expect(
        () => profiler.profileBuild('Scope'),
        returnsNormally,
      );
      expect(
        profiler.profileBuild('Scope', () => 100),
        equals(100),
      );
    });

    test('supports top-level profileBuild', () {
      expect(() => profileBuild(), returnsNormally);
      expect(() => profileBuild('HeaderWidget'), returnsNormally);
      expect(profileBuild(() => true), isTrue);
    });
  });
}
