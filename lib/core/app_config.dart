import 'dart:io';

import 'package:anime_waifu/core/constants.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:injectable/injectable.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:anime_waifu/services/security/secure_key_service.dart';

/// Centralized runtime configuration.
///
/// Keep environment lookup and normalization here instead of scattering
/// `dotenv.env[...]` access across UI and service layers. This makes feature
/// services easier to test, avoids inconsistent fallback logic, and gives the
/// app one place to validate sensitive integration settings.
@lazySingleton
class AppConfig {
  AppConfig();

  /// C1: fallback version used until [init] resolves the real version via
  /// [PackageInfo.fromPlatform()]. Kept identical to the previous hardcoded
  /// default so UI/tests without platform channels keep working.
  static const String fallbackAppVersion = 'v1.2.1';

  /// C3: immutable ordered fallback chain for AI models. The first entry is
  /// the default used when `MODEL` is unset. Consumers should prefer reading
  /// [fallbackAiModels] instead of building ad-hoc concatenated fallbacks.
  static const String defaultAiModel = 'qwen/qwen3.8-27b';
  static const List<String> fallbackAiModels = <String>[
    defaultAiModel,
    'openai/gpt-oss-20b',
    'meta-llama/llama-4-maverick-17b-128e-instruct',
    'meta-llama/llama-4-scout-17b-16e-instruct',
    'llama-3.3-70b-versatile',
    'qwen/qwen3-32b',
    'moonshotai/kimi-k2-instruct',
  ];

  String appVersion = fallbackAppVersion;

  /// Default OpenWeather endpoint used for widget refreshes and manual syncs.
  String get openWeatherBaseUrl =>
      'https://api.openweathermap.org/data/2.5/weather';

  bool _versionInitialized = false;

  /// Whether [init] has resolved [appVersion] already.
  bool get isVersionInitialized => _versionInitialized;

  /// C1: resolve [appVersion] via [PackageInfo.fromPlatform()] during boot.
  /// Falls back to [fallbackAppVersion] when platform info is unavailable
  /// (tests, early boot). Never throws for missing version info.
  /// Pass [packageInfo] in tests to avoid platform channels.
  Future<void> init({PackageInfo? packageInfo}) async {
    if (_versionInitialized) return;
    try {
      final info = packageInfo ?? await PackageInfo.fromPlatform();
      final raw = info.version.trim();
      if (raw.isNotEmpty) {
        appVersion = raw.startsWith('v') ? raw : 'v$raw';
      }
    } catch (e) {
      appVersion = fallbackAppVersion;
    }
    _versionInitialized = true;
  }

  /// C2: throw a meaningful [StateError] when critical AI keys are missing.
  /// Only throws when explicitly called (boot may call this after [init]);
  /// plain getters never throw so tests without `.env` keep working.
  void validateOrThrow() {
    final primary = primaryAiApiKey;
    final groq = groqApiKey;
    if (primary.isEmpty && groq.isEmpty) {
      throw StateError(
        'AppConfig: missing critical environment variable(s): '
        'API_KEY/GROQ_API_KEY. Set at least one of them in .env '
        '(e.g. API_KEY=...) before calling validateOrThrow() during boot.',
      );
    }
  }

  // C4: cache for the parsed API-key list keyed by the raw env string.
  String? _cachedRawKeys;
  List<String>? _cachedParsedKeys;

  /// Clears the cached [aiApiKeys] parse (e.g. after `.env` reload in tests).
  void invalidateApiKeyCache() {
    _cachedRawKeys = null;
    _cachedParsedKeys = null;
  }

  // Public values are always read from compile-time defines. Credential entries
  // are present only for a build that sets
  // O2_ALLOW_INSECURE_CLIENT_SECRETS=true; those values are recoverable from
  // the APK and are for personal local builds only.
  /// Personal builds can opt into recoverable, compile-time credentials with
  /// `O2_ALLOW_INSECURE_CLIENT_SECRETS=true`. The local release script enables
  /// this for its default workflow; never distribute such a build.
  static const bool _allowInsecureBuildSecrets = bool.fromEnvironment(
    'O2_ALLOW_INSECURE_CLIENT_SECRETS',
  );

  static const _dartDefines = <String, String>{
    'DEFAULT_CITY': String.fromEnvironment('DEFAULT_CITY'),
    'CLOUDINARY_CLOUD_NAME': String.fromEnvironment('CLOUDINARY_CLOUD_NAME'),
    'CLOUDINARY_API_KEY': String.fromEnvironment('CLOUDINARY_API_KEY'),
    'CLOUDINARY_UPLOAD_PRESET': String.fromEnvironment(
      'CLOUDINARY_UPLOAD_PRESET',
    ),
    'CLOUDINARY_FOLDER': String.fromEnvironment('CLOUDINARY_FOLDER'),
    'CLOUDINARY_VIDEO_FOLDER': String.fromEnvironment(
      'CLOUDINARY_VIDEO_FOLDER',
    ),
    'CLOUDINARY_VIDEO_PREFIX': String.fromEnvironment(
      'CLOUDINARY_VIDEO_PREFIX',
    ),
    'CLOUDINARY_VIDEO_PUBLIC_IDS': String.fromEnvironment(
      'CLOUDINARY_VIDEO_PUBLIC_IDS',
    ),
    'CLOUDINARY_VIDEO_URLS': String.fromEnvironment('CLOUDINARY_VIDEO_URLS'),
    'SENDER_EMAIL': String.fromEnvironment('SENDER_EMAIL'),
    'GMAIL_SMTP_USER': String.fromEnvironment('GMAIL_SMTP_USER'),
    'MODEL': String.fromEnvironment('MODEL'),
    'API_URL': String.fromEnvironment('API_URL'),
    'AI_PROVIDER': String.fromEnvironment('AI_PROVIDER'),
    'KILO_MODEL': String.fromEnvironment('KILO_MODEL'),
    'KILO_API_URL': String.fromEnvironment('KILO_API_URL'),
    'NVIDIA_API_URL': String.fromEnvironment('NVIDIA_API_URL'),
    'OPENROUTER_MODEL': String.fromEnvironment('OPENROUTER_MODEL'),
    'TTS_PROVIDER': String.fromEnvironment('TTS_PROVIDER'),
    'EDGE_TTS_VOICE': String.fromEnvironment('EDGE_TTS_VOICE'),
    if (_allowInsecureBuildSecrets) ...<String, String>{
      'API_KEY': String.fromEnvironment('API_KEY'),
      'GROQ_API_KEY': String.fromEnvironment('GROQ_API_KEY'),
      'OPENAI_API_KEY': String.fromEnvironment('OPENAI_API_KEY'),
      'OPENWEATHER_API_KEY': String.fromEnvironment('OPENWEATHER_API_KEY'),
      'BREVO_API_KEY': String.fromEnvironment('BREVO_API_KEY'),
      'RESEND_API_KEY': String.fromEnvironment('RESEND_API_KEY'),
      'GMAIL_SMTP_APP_PASSWORD': String.fromEnvironment(
        'GMAIL_SMTP_APP_PASSWORD',
      ),
      'SALTEDGE_APP_ID': String.fromEnvironment('SALTEDGE_APP_ID'),
      'SALTEDGE_SECRET': String.fromEnvironment('SALTEDGE_SECRET'),
      'NVIDIA_API_KEY': String.fromEnvironment('NVIDIA_API_KEY'),
      'OPENROUTER_API_KEY': String.fromEnvironment('OPENROUTER_API_KEY'),
      'FAL_API_KEY': String.fromEnvironment('FAL_API_KEY'),
      'STABILITY_API_KEY': String.fromEnvironment('STABILITY_API_KEY'),
      'DEAPI_API_KEY': String.fromEnvironment('DEAPI_API_KEY'),
      'REPLICATE_API_KEY': String.fromEnvironment('REPLICATE_API_KEY'),
      'OPENSNDBOX_API_KEY': String.fromEnvironment('OPENSNDBOX_API_KEY'),
      'NOVITA_API_KEY': String.fromEnvironment('NOVITA_API_KEY'),
      'WAKE_WORD_KEY': String.fromEnvironment('WAKE_WORD_KEY'),
    },
  };

  /// Reads compiled configuration first, then process/local development config.
  String _read(String key, {String fallback = ''}) {
    final defined = _dartDefines[key];
    if (defined != null && defined.trim().isNotEmpty) return defined.trim();

    final osValue = Platform.environment[key];
    if (osValue != null && osValue.trim().isNotEmpty) return osValue.trim();

    if (dotenv.isInitialized) {
      final fileValue = dotenv.env[key];
      if (fileValue != null && fileValue.trim().isNotEmpty) {
        return fileValue.trim();
      }
    }

    return fallback.replaceAll('"', '').trim();
  }

  /// Reads a runtime credential first, with local `.env` and explicitly
  /// enabled personal-build defines as fallbacks.
  Future<String> readSecret(String key, {String fallback = ''}) async {
    final stored = (await SecureKeyService.instance.read(key))?.trim() ?? '';
    if (stored.isNotEmpty) return stored;
    final local = dotenv.isInitialized ? (dotenv.env[key] ?? '').trim() : '';
    if (local.isNotEmpty) return local;
    if (_allowInsecureBuildSecrets) {
      final buildValue = (_dartDefines[key] ?? '').trim();
      if (buildValue.isNotEmpty) return buildValue;
    }
    return fallback.trim();
  }

  String get primaryAiApiKey => _read('API_KEY');
  String get groqApiKey => _read('GROQ_API_KEY', fallback: primaryAiApiKey);
  String get openAiApiKey => _read('OPENAI_API_KEY');
  String get openWeatherApiKey => _read('OPENWEATHER_API_KEY');
  String get defaultCity => _read('DEFAULT_CITY', fallback: 'Bhubaneswar');

  String get aiModel => _read('MODEL', fallback: defaultAiModel);
  String get aiApiUrl => _read('API_URL', fallback: ApiConfig.defaultApiUrl);

  /// Selects the configured text-generation provider; Groq is the default
  /// for chatting and every chat-related feature. Kilo remains the keyless
  /// fallback (and stays first only when `AI_PROVIDER=kilo` is explicit).
  String get aiProvider => _read('AI_PROVIDER', fallback: 'groq').toLowerCase();
  bool get preferGroqGateway => aiProvider == 'groq';
  bool get preferKiloGateway => aiProvider == 'kilo';

  String get kiloModel =>
      _read('KILO_MODEL', fallback: 'nvidia/nemotron-3.5-super-vl:free');
  String get kiloBaseUrl => _read(
    'KILO_API_URL',
    fallback: 'https://ai-gateway.kilo.ai/api/v1/chat/completions',
  );

  /// NVIDIA NIM hosted API (OpenAI-compatible). Empty key means unconfigured;
  /// NIM models are then skipped and Groq/Kilo handle chat.
  String get nvidiaApiKey => _read('NVIDIA_API_KEY');
  String get nvidiaBaseUrl => _read(
    'NVIDIA_API_URL',
    fallback: 'https://integrate.api.nvidia.com/v1/chat/completions',
  );
  bool get hasNvidiaApiKey => nvidiaApiKey.isNotEmpty;

  /// OpenRouter (Dolphin Venice edition by default). Needs a free API key;
  /// empty when unconfigured, in which case the provider is skipped.
  String get openRouterApiKey => _read('OPENROUTER_API_KEY', fallback: '');
  String get openRouterModel => _read(
    'OPENROUTER_MODEL',
    fallback: 'cognitivecomputations/dolphin-mistral-24b-venice-edition',
  );
  bool get preferOpenRouter => aiProvider == 'openrouter';

  /// Cloud TTS backend: `edge` (free, no key), `groq`, or `local`.
  String get ttsProvider =>
      _read('TTS_PROVIDER', fallback: 'edge').toLowerCase();
  bool get preferEdgeTts => ttsProvider == 'edge';
  String get edgeTtsVoice => _read('EDGE_TTS_VOICE', fallback: '');

  List<String> get aiApiKeys {
    final raw = primaryAiApiKey;
    final cachedRaw = _cachedRawKeys;
    final cachedParsed = _cachedParsedKeys;
    if (cachedRaw == raw && cachedParsed != null) {
      return cachedParsed;
    }
    final parsed = raw
        .split(',')
        .map((key) => key.trim())
        .where((key) => key.isNotEmpty)
        .toList(growable: false);
    _cachedRawKeys = raw;
    _cachedParsedKeys = parsed;
    return parsed;
  }

  String get brevoApiKey => _read('BREVO_API_KEY');
  String get resendApiKey => _read('RESEND_API_KEY');
  String get senderEmail => _read('SENDER_EMAIL');
  String get gmailSmtpUser =>
      _read('GMAIL_SMTP_USER', fallback: senderEmail);
  String get gmailSmtpAppPassword => _read('GMAIL_SMTP_APP_PASSWORD');
  String get cloudinaryApiKey => _read('CLOUDINARY_API_KEY');
  String get cloudinaryApiSecret => _read('CLOUDINARY_API_SECRET');
  String get openSoundBoxApiKey => _read('OPENSNDBOX_API_KEY');
  String get cloudinaryCloudName => _read('CLOUDINARY_CLOUD_NAME');
  String get cloudinaryUploadPreset => _read('CLOUDINARY_UPLOAD_PRESET');
  String get cloudinaryFolder => _read('CLOUDINARY_FOLDER');
  String get cloudinaryVideoFolder => _read('CLOUDINARY_VIDEO_FOLDER');
  String get cloudinaryVideoPrefix => _read('CLOUDINARY_VIDEO_PREFIX');
  String get cloudinaryVideoPublicIds => _read('CLOUDINARY_VIDEO_PUBLIC_IDS');
  String get cloudinaryVideoUrls => _read('CLOUDINARY_VIDEO_URLS');

  bool get hasAiApiKey => aiApiKeys.isNotEmpty;
  bool get hasWeatherApiKey => openWeatherApiKey.isNotEmpty;
}
