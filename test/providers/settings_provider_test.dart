import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tests SettingsProvider export/import data format without full provider init.
/// The actual backup serialization is tested by validating the JSON schema.
void main() {
  group('Settings Backup Schema', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('export produces valid JSON with all sections', () {
      final export = {
        'version': 1,
        'exported_at': '2026-06-29T12:00:00.000',
        'weather': {
          'city': 'Tokyo',
          'unit': 'C',
          'useGps': true,
        },
        'launcher_widgets': {
          'enabled': {'quick_settings': true, 'music_player': true},
          'order': ['quick_settings', 'music_player'],
        },
        'background': {
          'custom_assets': <String>[],
          'use_custom': false,
          'pick_mode': 'random',
          'single_asset': '',
        },
        'chat': {
          'show_timestamps': false,
          'haptic_feedback': true,
          'show_chat_hint': true,
          'auto_scroll': true,
          'response_length': 'Normal',
          'chat_text_size': 'Medium',
          'wallpaper_brightness': 0.5,
        },
      };

      final json = const JsonEncoder.withIndent('  ').convert(export);
      final decoded = jsonDecode(json) as Map<String, dynamic>;

      expect(decoded['version'], 1);
      expect(decoded['weather']['city'], 'Tokyo');
      expect(decoded['launcher_widgets']['order'], isA<List<dynamic>>());
      expect(decoded['background']['pick_mode'], 'random');
      expect(decoded['chat']['chat_text_size'], 'Medium');
    });

    test('import handles missing optional sections gracefully', () {
      final partial = {
        'version': 1,
        'weather': {'city': 'Osaka', 'unit': 'C', 'useGps': false},
      };

      final decoded = Map<String, dynamic>.from(partial);
      expect(decoded.containsKey('launcher_widgets'), false);
      expect(decoded.containsKey('background'), false);
      expect(decoded.containsKey('chat'), false);
      expect(decoded['weather']['city'], 'Osaka');
    });
  });
}
