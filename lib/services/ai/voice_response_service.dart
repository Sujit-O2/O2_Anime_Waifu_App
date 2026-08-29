import 'package:flutter_tts/flutter_tts.dart';
import 'package:anime_waifu/utils/app_logger.dart';

class VoiceResponseService {
  static final VoiceResponseService _instance = VoiceResponseService._();
  factory VoiceResponseService() => _instance;
  VoiceResponseService._();

  /// Explicit singleton accessor — prefer over factory constructor for clarity.
  /// Fixes #19: Use service locator or instance getter instead of `VoiceResponseService()`.
  static VoiceResponseService get instance => _instance;

  final FlutterTts _flutterTts = FlutterTts();
  bool _isSpeaking = false;

  Future<void> initialize() async {
    try {
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.9);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.2);

      final rawVoices = await _flutterTts.getVoices;
      if (rawVoices is List && rawVoices.isNotEmpty) {
        for (final v in rawVoices) {
          String? name;
          if (v is Map) {
            name = v['name']?.toString();
          } else if (v != null) {
            name = v.toString();
          }
          if (name != null &&
              (name.toLowerCase().contains('female') ||
                  name.toLowerCase().contains('samantha') ||
                  name.toLowerCase().contains('zira'))) {
            await _flutterTts.setVoice({'name': name, 'locale': 'en-US'});
            break;
          }
        }
      }

      _flutterTts.setProgressHandler((text, begin, end, wordIndex) {});
      _flutterTts.setCompletionHandler(() {
        _isSpeaking = false;
        AppLogger.info('VoiceResponse', 'Speech completed');
      });
      _flutterTts.setErrorHandler((msg) {
        _isSpeaking = false;
        AppLogger.info('VoiceResponse', 'Speech error: $msg');
      });
    } catch (e) {
      AppLogger.info('VoiceResponse', 'Init error: $e');
    }
  }

  Future<void> speak(String text, {String? mood, bool interrupt = true}) async {
    if (interrupt && _isSpeaking) {
      await stop();
    }

    _isSpeaking = true;

    if (mood != null) {
      await _applyMoodSettings(mood);
    }

    try {
      await _flutterTts.speak(text);
    } catch (e) {
      AppLogger.info('VoiceResponse', 'Speak error: $e');
      _isSpeaking = false;
    }
  }

  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (e) {
      AppLogger.debug('VoiceResponse', 'Stop error: $e');
    }
    _isSpeaking = false;
  }

  Future<void> pause() async {
    try {
      await _flutterTts.pause();
    } catch (e) {
      AppLogger.debug('VoiceResponse', 'Pause error: $e');
    }
  }

  Future<void> resume() async {}

  Future<void> _applyMoodSettings(String mood) async {
    switch (mood.toLowerCase()) {
      case 'happy':
        await _flutterTts.setPitch(1.3);
        await _flutterTts.setSpeechRate(1.0);
        break;
      case 'sad':
        await _flutterTts.setPitch(0.9);
        await _flutterTts.setSpeechRate(0.7);
        break;
      case 'excited':
        await _flutterTts.setPitch(1.4);
        await _flutterTts.setSpeechRate(1.2);
        break;
      case 'sleepy':
        await _flutterTts.setPitch(0.8);
        await _flutterTts.setSpeechRate(0.6);
        break;
      default:
        await _flutterTts.setPitch(1.2);
        await _flutterTts.setSpeechRate(0.9);
    }
  }

  bool get isSpeaking => _isSpeaking;
}