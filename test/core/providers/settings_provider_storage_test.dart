import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
  });

  test('launcher widget settings persist as one consistent snapshot', () async {
    final settings = SettingsProvider();
    settings.launcherWidgetsEnabled['tasks'] = false;
    settings.launcherWidgetOrder = <String>[
      settings.launcherWidgetOrder[1],
      settings.launcherWidgetOrder[0],
      ...settings.launcherWidgetOrder.skip(2),
    ];
    settings.launcherWidgetSizes['music_player'] = 'small';

    await settings.saveLauncherWidgetSettings();

    final encoded = PrefsCache.getString('launcher_widget_settings_v2');
    expect(encoded, isNotNull);
    final saved = jsonDecode(encoded!) as Map<String, dynamic>;
    expect(saved['enabled']['tasks'], isFalse);
    expect(saved['order'], settings.launcherWidgetOrder);
    expect(saved['sizes']['music_player'], 'small');

    final restored = SettingsProvider();
    await restored.loadLauncherWidgetSettings();
    expect(restored.launcherWidgetsEnabled['tasks'], isFalse);
    expect(restored.launcherWidgetOrder, settings.launcherWidgetOrder);
    expect(restored.launcherWidgetSizes['music_player'], 'small');

    settings.dispose();
    restored.dispose();
  });

  test('legacy split launcher settings still load during migration', () async {
    final settings = SettingsProvider();
    final order = <String>[
      settings.launcherWidgetOrder[1],
      settings.launcherWidgetOrder[0],
      ...settings.launcherWidgetOrder.skip(2),
    ];
    await PrefsCache.setString(
      'launcher_widgets_v1',
      jsonEncode(<String, bool>{'tasks': false}),
    );
    await PrefsCache.setString('launcher_widget_order_v1', jsonEncode(order));
    await PrefsCache.setString(
      'launcher_widget_sizes_v1',
      jsonEncode(<String, String>{'music_player': 'small'}),
    );

    await settings.loadLauncherWidgetSettings();
    expect(settings.launcherWidgetsEnabled['tasks'], isFalse);
    expect(settings.launcherWidgetOrder, order);
    expect(settings.launcherWidgetSizes['music_player'], 'small');
    settings.dispose();
  });

  test(
    'rapid launcher setting saves finish with the newest snapshot',
    () async {
      final settings = SettingsProvider();
      settings.launcherWidgetsEnabled['tasks'] = false;
      final olderWrite = settings.saveLauncherWidgetSettings();
      settings.launcherWidgetsEnabled['tasks'] = true;
      final newerWrite = settings.saveLauncherWidgetSettings();

      await Future.wait(<Future<void>>[olderWrite, newerWrite]);

      final saved =
          jsonDecode(PrefsCache.getString('launcher_widget_settings_v2')!)
              as Map<String, dynamic>;
      expect(saved['enabled']['tasks'], isTrue);
      settings.dispose();
    },
  );
}
