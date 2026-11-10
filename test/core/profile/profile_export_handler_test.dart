// FEAT-SEC-005 — pure-logic tests for the GDPR export archive builder.
import 'package:anime_waifu/core/profile/profile_export_handler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('archive contains all four sections + metadata', () {
    final archive = ProfileExportHandler.buildExportArchive(
      profile: {'user_profile_name': 'Aoi'},
      chat: [
        {'role': 'user', 'text': 'hi'}
      ],
      affection: {'points': 42, 'streakDays': 3},
      settings: {'app_theme_index': 1},
      exportedAt: DateTime.utc(2026, 1, 1),
    );

    expect(archive['app'], 'O2-Waifu');
    expect(archive['exportType'], 'gdpr_data_export');
    expect(archive['exportedAt'], '2026-01-01T00:00:00.000Z');
    expect(archive['profile'], {'user_profile_name': 'Aoi'});
    expect(archive['chat'], [
      {'role': 'user', 'text': 'hi'}
    ]);
    expect(archive['affection']['points'], 42);
    expect(archive['settings'], {'app_theme_index': 1});
  });

  test('empty sections are still present (stable schema)', () {
    final archive = ProfileExportHandler.buildExportArchive(
      profile: {},
      chat: [],
      affection: {},
      settings: {},
    );
    for (final key in ['profile', 'chat', 'affection', 'settings']) {
      expect(archive.containsKey(key), isTrue, reason: key);
    }
  });

  test('purge result reports ok when no steps fail', () {
    expect(const PurgeResult(failedSteps: []).ok, isTrue);
    expect(const PurgeResult(failedSteps: ['prefs_clear']).ok, isFalse);
  });
}
