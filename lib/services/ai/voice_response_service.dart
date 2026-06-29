import 'package:flutter_tts/flutter_tts.dart';
import 'package:anime_waifu/utils/app_logger.dart';

class VoiceResponseService {
  static final VoiceResponseService _instance = VoiceResponseService._();
  factory VoiceResponseService() => _instance;
  VoiceResponseService._();

  final FlutterTts _flutterTts = FlutterTts();
  bool _isSpeaking = false;
  String? _currentVoice;

  Future<void> initialize() async {
    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setSpeechRate(0.9);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.2);
    
    final voices = await _flutterTts.getVoices;
    final waifuVoice = voices.firstWhere(
      (v) => v.name.contains('female') || v.name.contains('Samantha'),
      orElse: () => voices.isNotEmpty ? voices.first : null,
    );
    if (waifuVoice != null) {
      await _flutterTts.setVoice(waifuVoice.name);
      _currentVoice = waifuVoice.name;
    }
    
    _flutterTts.setProgressHandler((text, begin, end, wordIndex) {});
    _flutterTts.setCompletionHandler(() {
      _isSpeaking = false;
      AppLogger.info('VoiceResponse', 'Speech completed');
    });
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
    await _flutterTts.stop();
    _isSpeaking = false;
  }

  Future<void> pause() => _flutterTts.pause();

  Future<void> resume() async {} // resume not supported in current flutter_tts v4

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