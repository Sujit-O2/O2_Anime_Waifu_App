import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/core/settings/settings_search_catalog.dart';
import 'package:anime_waifu/core/settings/settings_search_registry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late SettingsSearchRegistry registry;

  setUp(() {
    registry = SettingsSearchRegistry(buildSettingsSearchCatalog());
  });

  test('matches case-insensitively and with partial words', () {
    expect(
      registry.search('THEME').map((r) => r.entry.title),
      contains('App Theme'),
    );
    expect(
      registry.search('profile').map((r) => r.entry.title),
      contains('My Profile'),
    );
    expect(
      registry.search('anim').map((r) => r.entry.title),
      contains('Lite Mode'),
    );
  });

  test('requires every token to match', () {
    final results = registry.search('voice model');

    expect(results.map((r) => r.entry.title), contains('Voice Model'));
    expect(registry.search('model voice').map((r) => r.entry.title), contains('Voice Model'));
    expect(registry.search('voice definitely-not-a-setting'), isEmpty);
  });

  test('returns nothing for an empty or unknown query', () {
    expect(registry.search(''), isEmpty);
    expect(registry.search('   '), isEmpty);
    expect(registry.search('quantum-neural-unicorn'), isEmpty);
  });

  test('every result points to a real route or section anchor', () {
    for (final entry in registry.entries) {
      expect(
        entry.route != null || entry.sectionAnchor != null,
        isTrue,
        reason: '${entry.title} has no navigation target',
      );

      if (entry.route != null) {
        expect(
          AppRouter.routes.containsKey(entry.route),
          isTrue,
          reason: 'Missing AppRouter route for ${entry.title}: ${entry.route}',
        );
      }
      if (entry.sectionAnchor != null) {
        expect(entry.sectionAnchor!.trim(), isNotEmpty);
      }
    }
  });
}
