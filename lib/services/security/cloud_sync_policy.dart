import 'package:anime_waifu/core/prefs_keys.dart';

/// AO15–AO18 (+AO37) — cloud sync allowlist policy.
///
/// * AO15: never sync plaintext secrets (`devApiKeyOverride`, tokens, vault).
/// * AO16: health/mood data syncs only with explicit consent + E2E note.
/// * AO17: data minimization — explicit allowlist, never "entire prefs bundle".
/// * AO18: defense in depth — allowlist holds even if Firestore rules lapse.
/// * AO37: app-usage/screen-time stats are never synced (stays on-device).
abstract final class CloudSyncPolicy {
  /// Exact keys permitted to sync. Everything else is dropped client-side.
  static const Set<String> allowlist = <String>{
    PrefsKeys.appThemeIndex,
    'default_city',
    'persona_id',
    'tts_enabled',
    'locale_code',
  };

  /// Key fragments that must never leave the device (AO15).
  static const List<String> _secretFragments = <String>[
    'api_key',
    'apikey',
    'secret',
    'token',
    'bearer',
    'vault',
    'brevo',
    'openweather',
    'groq',
    'gladia',
    'cloudinary',
    'xkeysib',
    'sk-',
    'dev_api',
    'dev_tts',
    'dev_brevo',
    'mood_log',
    'health',
    'screen_time',
    'usage_stats',
    'call_log',
    'sms',
    'location',
  ];

  /// AO16 E2E note surfaced in sync UI before any health-data sync ships.
  static const String e2eNote =
      'AO16: health/mood sync requires explicit opt-in AND end-to-end '
      'encryption (client-sealed payload, server sees ciphertext only). '
      'Do not enable plaintext health sync.';

  /// Filters [candidate] down to safe sync entries.
  static Map<String, dynamic> filter(Map<String, dynamic> candidate) {
    final out = <String, dynamic>{};
    for (final e in candidate.entries) {
      final k = e.key.toLowerCase();
      if (_secretFragments.any(k.contains)) continue; // AO15/AO37 deny
      if (!allowlist.contains(e.key)) continue; // AO17 minimization
      out[e.key] = e.value;
    }
    return out;
  }

  static bool isSyncable(String key) =>
      filter(<String, dynamic>{key: true}).containsKey(key);
}
