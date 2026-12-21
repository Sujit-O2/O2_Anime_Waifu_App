/// Credential handling policy.
///
/// Credentials should be entered at runtime and stored by `SecureKeyService`
/// for distributable builds. The local `build_release.sh` workflow includes
/// selected `.env` credentials so configured providers work immediately; these
/// values are recoverable from its APK. Use `--safe-no-client-secrets` before
/// distributing a build.
///
/// Full guide: `docs/SECURITY_DART_DEFINE_MIGRATION.md`.
library;

/// Keys that must never ship inside bundled assets.
abstract final class BannedAssetSecrets {
  static const List<String> keys = <String>[
    'API_KEY',
    'GROQ_API_KEY',
    'BREVO_API_KEY',
    'OPENWEATHER_API_KEY',
    'CLOUDINARY_API_SECRET',
    'SALTEDGE_SECRET',
    'DEAPI_API_KEY',
    'REPLICATE_API_KEY',
    'OPENSNDBOX_API_KEY',
    'FAL_API_KEY',
    'STABILITY_API_KEY',
    'RUNWAY_API_KEY',
    'HF_API_KEY',
  ];
}
