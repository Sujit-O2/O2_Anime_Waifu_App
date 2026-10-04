/// API & network configuration.
///
/// Extracted from `constants.dart` (see C6) to prevent that file from
/// bloating. Re-exported via `constants.dart` so existing imports keep working.
library;

import 'package:flutter_dotenv/flutter_dotenv.dart';

/// API & network endpoints, timeouts, and fallback models.
class ApiConfig {
  static const Duration chatTimeout = Duration(seconds: 25);
  static const Duration mailTimeout = Duration(seconds: 20);
  static const Duration sttTimeout = Duration(seconds: 10);
  static const Duration wakeVerificationTimeout = Duration(seconds: 6);
  // U9: app-wide timeout for AI Chef recipe generation (was hardcoded 30s in UI).
  static const Duration chefTimeout = Duration(seconds: 30);

  static String get defaultApiUrl => groqChatUrl;

  // Pre-compiled RegExp for URL normalization (C10).
  static final _reTrailingPath = RegExp(r'/chat/completions\$');

  static String get groqBaseUrl =>
      (dotenv.env['GROQ_API_URL'] ?? 'https://api.groq.com/openai/v1')
          .replaceFirst(_reTrailingPath, '');
  static String get groqChatUrl => '$groqBaseUrl/chat/completions';
  static String get groqSpeechUrl => '$groqBaseUrl/audio/speech';
  static String get groqTranscriptionUrl => '$groqBaseUrl/audio/transcriptions';

  static String get defaultModel =>
      dotenv.env['GROQ_MODEL'] ?? 'openai/gpt-oss-120b';
  static String get brevoApiUrl =>
      dotenv.env['BREVO_API_URL'] ?? 'https://api.brevo.com/v3/smtp/email';
  static String get openWeatherApiUrl =>
      dotenv.env['OPENWEATHER_API_URL'] ??
      'https://api.openweathermap.org/data/2.5/weather';
  static String get safebooruApiUrl =>
      dotenv.env['SAFEBOORU_API_URL'] ?? 'https://safebooru.org/index.php';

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
