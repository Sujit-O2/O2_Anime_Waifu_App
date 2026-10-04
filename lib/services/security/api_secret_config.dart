/// AO1 — `.env` in assets → `--dart-define` migration.
///
/// DO NOT bundle secrets in `assets/.env`. APK/IPA assets are trivially
/// extractable (`apktool`, `unzip`). Source of truth priority:
///   1. `--dart-define` / `String.fromEnvironment` (CI, release)
///   2. Local untracked `.env` file (dev only, never committed, never bundled)
///   3. `SecureKeyService` dev overrides (encrypted at rest)
///
/// Full guide: `docs/SECURITY_DART_DEFINE_MIGRATION.md` (AO1).
/// `pubspec.yaml` must NOT list `.env` under `flutter.assets`.
library;

/// Keys that must never ship inside bundled assets.
abstract final class BannedAssetSecrets {
  static const List<String> keys = <String>[
    'API_KEY',
    'GROQ_API_KEY',
    'GladiaSTT',
    'BREVO_API_KEY',
    'OPENWEATHER_API_KEY',
    'CLOUDINARY_API_SECRET',
    'SALTEDGE_SECRET',
    'DEAPI_API_KEY',
    'REPLICATE_API_KEY',
    'FAL_API_KEY',
    'STABILITY_API_KEY',
    'RUNWAY_API_KEY',
    'HF_API_KEY',
  ];
}
