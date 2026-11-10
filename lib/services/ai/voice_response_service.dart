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
  bool _disposed = false;

  /// FEAT-3D-001 — lip-sync hooks. Set by the VRM overlay (or any visual
  /// consumer) to drive mouth visemes while TTS is speaking.
  void Function(String text)? onSpeakStarted;
  void Function()? onSpeakStopped;

  /// Typed wrapper over `FlutterTts.getVoices`, which is declared as
  /// `Future<dynamic>` by the plugin. Always returns a normalised list of
  /// `{name, locale}` maps so callers never deal with `dynamic`.
  Future<List<Map<String, String>>> availableVoices() async {
    try {
      final raw = await _flutterTts.getVoices;
      if (raw is! List) return const [];
      return raw
          .map<Map<String, String>>((v) {
            if (v is Map) {
              return {
                'name': v['name']?.toString() ?? '',
                'locale': v['locale']?.toString() ?? '',
              };
            }
            return {'name': v?.toString() ?? '', 'locale': ''};
          })
          .where((v) => (v['name'] ?? '').isNotEmpty)
          .toList();
    } catch (e, st) {
      AppLogger.debug('VoiceResponse', 'getVoices error: $e\n$st');
      return const [];
    }
  }

  Future<void> initialize() async {
    _disposed = false;
    try {
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.9);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.2);

      const preferred = ['female', 'samantha', 'zira'];
      for (final voice in await availableVoices()) {
        final name = voice['name'] ?? '';
        final locale = voice['locale'] ?? '';
        final lower = name.toLowerCase();
        if (preferred.any(lower.contains)) {
          await _flutterTts.setVoice({
            'name': name,
            'locale': locale.isEmpty ? 'en-US' : locale,
          });
          break;
        }
      }

      _flutterTts.setProgressHandler((text, begin, end, wordIndex) {});
      _flutterTts.setCompletionHandler(() {
        _isSpeaking = false;
        onSpeakStopped?.call();
        AppLogger.info('VoiceResponse', 'Speech completed');
      });
      _flutterTts.setErrorHandler((msg) {
        _isSpeaking = false;
        onSpeakStopped?.call();
        AppLogger.info('VoiceResponse', 'Speech error: $msg');
      });
    } catch (e, st) {
      AppLogger.info('VoiceResponse', 'Init error: $e\n$st');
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
      final cleanText = text.replaceAll(RegExp(r'\*.*?\*'), '').trim();
      onSpeakStarted?.call(cleanText);
      await _flutterTts.speak(cleanText);
    } catch (e, st) {
      AppLogger.info('VoiceResponse', 'Speak error: $e\n$st');
      _isSpeaking = false;
      onSpeakStopped?.call();
    }
  }

  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (e, st) {
      AppLogger.debug('VoiceResponse', 'Stop error: $e\n$st');
    }
    _isSpeaking = false;
    onSpeakStopped?.call();
  }

  Future<void> pause() async {
    try {
      await _flutterTts.pause();
    } catch (e, st) {
      AppLogger.debug('VoiceResponse', 'Pause error: $e\n$st');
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

  /// Release the underlying TTS engine and detach handlers.
  ///
  /// Safe to call multiple times; [initialize] can be used again afterwards.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    try {
      await _flutterTts.stop();
      // Detach handlers so a released engine can't call back into us.
      _flutterTts.setProgressHandler((_, _, _, _) {});
      _flutterTts.setCompletionHandler(() {});
      _flutterTts.setErrorHandler((_) {});
    } catch (e, st) {
      AppLogger.debug('VoiceResponse', 'Dispose error: $e\n$st');
    }
    _isSpeaking = false;
  }
}
