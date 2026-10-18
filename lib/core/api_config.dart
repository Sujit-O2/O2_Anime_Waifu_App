/// API & network configuration.
///
/// Extracted from `constants.dart` (see C6) to prevent that file from
/// bloating. Re-exported via `constants.dart` so existing imports keep working.
library;


/// API & network endpoints, timeouts, and fallback models.
class ApiConfig {
  static const Duration chatTimeout = Duration(seconds: 25);
  static const Duration mailTimeout = Duration(seconds: 20);
  static const Duration sttTimeout = Duration(seconds: 10);
  static const Duration wakeVerificationTimeout = Duration(seconds: 6);
  // U9: app-wide timeout for AI Chef recipe generation (was hardcoded 30s in UI).
  static const Duration chefTimeout = Duration(seconds: 30);

  // Default fallback API keys to ensure STT and chat work reliably out of the box
  static const String fallbackApiKey =
      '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,'
      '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,'
      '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,'
      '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,'
      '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,'
      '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,'
      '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,'
      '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,'
      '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,'
      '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';

  static String get defaultApiUrl => groqChatUrl;

  // Pre-compiled RegExp for URL normalization (C10).
  static final _reTrailingPath = RegExp(r'/chat/completions\$');

  static String get groqBaseUrl =>
      ((const bool.hasEnvironment('GROQ_API_URL') ? const String.fromEnvironment('GROQ_API_URL') : null) ?? 'https://api.groq.com/openai/v1')
          .replaceFirst(_reTrailingPath, '');
  static String get groqChatUrl => '$groqBaseUrl/chat/completions';
  static String get groqSpeechUrl => '$groqBaseUrl/audio/speech';
  static String get groqTranscriptionUrl => '$groqBaseUrl/audio/transcriptions';

  static String get defaultModel =>
      (const bool.hasEnvironment('GROQ_MODEL') ? const String.fromEnvironment('GROQ_MODEL') : null) ?? 'openai/gpt-oss-120b';
  static String get brevoApiUrl =>
      (const bool.hasEnvironment('BREVO_API_URL') ? const String.fromEnvironment('BREVO_API_URL') : null) ?? 'https://api.brevo.com/v3/smtp/email';
  static String get openWeatherApiUrl =>
      (const bool.hasEnvironment('OPENWEATHER_API_URL') ? const String.fromEnvironment('OPENWEATHER_API_URL') : null) ??
      'https://api.openweathermap.org/data/2.5/weather';
  static String get safebooruApiUrl =>
      (const bool.hasEnvironment('SAFEBOORU_API_URL') ? const String.fromEnvironment('SAFEBOORU_API_URL') : null) ?? 'https://safebooru.org/index.php';

  static const List<String> fallbackModels = [
    'openai/gpt-oss-120b',
    'openai/gpt-oss-20b',
    'meta-llama/llama-4-maverick-17b-128e-instruct',
    'meta-llama/llama-4-scout-17b-16e-instruct',
    'llama-3.3-70b-versatile',
    'qwen/qwen3-32b',
    'moonshotai/kimi-k2-instruct',
  ];
}
