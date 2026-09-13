import 'package:anime_waifu/core/constants.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Centralized runtime configuration.
///
/// Keep environment lookup and normalization here instead of scattering
/// `dotenv.env[...]` access across UI and service layers. This makes feature
/// services easier to test, avoids inconsistent fallback logic, and gives the
/// app one place to validate sensitive integration settings.
class AppConfig {
  AppConfig._();

  static final AppConfig instance = AppConfig._();
  
  String appVersion = 'v19.0.2';

  String _read(String key, {String fallback = ''}) {
    return (dotenv.env[key] ?? fallback).replaceAll('"', '').trim();
  }

  String get primaryAiApiKey => _read('API_KEY');
  String get groqApiKey => _read('GROQ_API_KEY', fallback: primaryAiApiKey);
  String get openAiApiKey => _read('OPENAI_API_KEY');
  String get openWeatherApiKey => _read('OPENWEATHER_API_KEY');
  String get defaultCity => _read('DEFAULT_CITY', fallback: 'Bhubaneswar');

  String get aiModel => _read('MODEL', fallback: 'openai/gpt-oss-120b');
  String get aiApiUrl => _read(
        'API_URL',
        fallback: ApiConfig.groqChatUrl,
      );

  List<String> get aiApiKeys => primaryAiApiKey
      .split(',')
      .map((key) => key.trim())
      .where((key) => key.isNotEmpty)
      .toList(growable: false);

  bool get hasAiApiKey => aiApiKeys.isNotEmpty;
  bool get hasWeatherApiKey => openWeatherApiKey.isNotEmpty;
}
