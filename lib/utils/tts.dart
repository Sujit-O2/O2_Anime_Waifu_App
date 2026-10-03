import 'package:anime_waifu/core/constants.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
// ignore: file_names
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

class TtsService {
  // Pre-compiled RegExp to strip markdown asterisk emphasis on every speak() call (C10/G7).
  static final _reMarkdownAsterisks = RegExp(r'\*.*?\*');

  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _flutterTts = FlutterTts();
  StreamSubscription<dynamic>? _playerCompleteSub;
  double _speedMultiplier = 1.0;

  /// Set playback speed multiplier (0.5 - 2.0)
  set speed(double v) => _speedMultiplier = v.clamp(0.5, 2.0).toDouble();

  VoidCallback? onStart;
  VoidCallback? onComplete;

  String _apiKeyOverride = '';
  String _voiceOverride = '';
  String _modelOverride = '';
  int _sessionCounter = 0;
  int _activeSessionId = 0;
  int _playerSessionId = 0;
  int _fallbackSessionId = 0;
  Timer? _completionGuard;
  bool _fallbackVoiceConfigured = false;
  String _fallbackVoiceSignature = '';

  static const Duration _ttsRequestTimeout = Duration(seconds: 25);

  String get _effectiveApiKey {
    if (_apiKeyOverride.trim().isNotEmpty) return _apiKeyOverride.trim();
    return dotenv.env['API_KEY'] ?? '';
  }

  String get _effectiveVoice {
    if (_voiceOverride.trim().isNotEmpty) {
      final voice = _voiceOverride.trim().toLowerCase();
      // Handle generic keywords
      if (voice == 'english') return 'autumn';
      if (voice == 'arabic') return 'aisha';
      return _voiceOverride.trim();
    }
    return 'autumn';
  }

  // All voices supported by Orpheus on Groq
  static const _englishVoices = {'autumn', 'diana', 'hannah', 'austin', 'daniel', 'troy', 'english'};
  static const _arabicVoices  = {'aisha', 'lulwa', 'noura', 'abdullah', 'fahad', 'sultan', 'arabic'};

  String get _effectiveModel {
    if (_modelOverride.trim().isNotEmpty) return _modelOverride.trim();
    final voice = _effectiveVoice.toLowerCase();
    if (_englishVoices.contains(voice)) return 'canopylabs/orpheus-v1-english';
    if (_arabicVoices.contains(voice))  return 'canopylabs/orpheus-arabic-saudi';
    return 'canopylabs/orpheus-v1-english'; // safe default
  }

  void configure({
    String? apiKeyOverride,
    String? modelOverride,
    String? voiceOverride,
  }) {
    // Reset or set API key override
    // Treat null OR empty string the same: reset to use .env key
    if (apiKeyOverride == null || apiKeyOverride.trim().isEmpty) {
      _apiKeyOverride = ''; // Reset to use .env key
    } else {
      _apiKeyOverride = apiKeyOverride.trim();
    }
    
    // Reset or set model override
    if (modelOverride == null || modelOverride.trim().isEmpty) {
      _modelOverride = ''; // Reset to default
    } else {
      _modelOverride = modelOverride.trim();
    }
    
    // Always set voice override (required parameter)
    if (voiceOverride != null && voiceOverride.trim().isNotEmpty) {
      _voiceOverride = voiceOverride.trim();
    }
  }

  TtsService() {
    _playerCompleteSub = _player.onPlayerComplete.listen((_) {
      _notifyComplete(_playerSessionId);
    });

    _flutterTts.awaitSpeakCompletion(true);
    _flutterTts.setCompletionHandler(() {
      _notifyComplete(_fallbackSessionId);
    });
    _flutterTts.setErrorHandler((_) {
      _notifyComplete(_fallbackSessionId);
    });
  }

  void _notifyComplete(int sessionId) {
    if (sessionId == 0 || sessionId != _activeSessionId) return;
    _completionGuard?.cancel();
    _completionGuard = null;
    _activeSessionId = 0;
    _playerSessionId = 0;
    _fallbackSessionId = 0;
    onComplete?.call();
  }

  void _startCompletionGuard(int sessionId, String text) {
    _completionGuard?.cancel();
    final estimatedSeconds = (text.length / 14).ceil();
    final boundedSeconds = estimatedSeconds < 6
        ? 6
        : (estimatedSeconds > 28 ? 28 : estimatedSeconds);
    _completionGuard = Timer(
      Duration(seconds: boundedSeconds),
      () => _notifyComplete(sessionId),
    );
  }

  /// Calls Groq TTS API and returns audio bytes
  Future<Uint8List?> _fetchAudioFromApi(String text) async {
    final keySource = _effectiveApiKey;
    final keys = keySource
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (keys.isEmpty) {
      if (kDebugMode) {
        AppLogger.warn('TTS', 'No API key configured. Set API_KEY in .env or dev settings.');
      }
      return null;
    }

    AppLogger.debug('TTS', 'Found ${keys.length} API key(s)');

    // Shuffle for random rotation
    final shuffledKeys = List<String>.of(keys)..shuffle();

    final url = Uri.parse(ApiConfig.groqSpeechUrl);
    final bodyData = {
      'model': _effectiveModel,
      'voice': _effectiveVoice,
      'input': text,
      'response_format': 'wav'
    };

    AppLogger.debug('TTS', 'Calling Groq API with model: $_effectiveModel, voice: $_effectiveVoice');

    for (int i = 0; i < shuffledKeys.length; i++) {
      final key = shuffledKeys[i];
      try {
        final response = await secureHttpClient
            .post(
              url,
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $key',
              },
              body: jsonEncode(bodyData),
            )
            .timeout(_ttsRequestTimeout);

        if (response.statusCode == 200) {
          AppLogger.debug('TTS', 'API success with key ${i + 1}/${shuffledKeys.length}');
          return response.bodyBytes;
        } else {
            final bodyPreview = response.body.length > 300
                ? response.body.substring(0, 300)
                : response.body;
            AppLogger.warn('TTS', 'API Error (Key ${i + 1}/${shuffledKeys.length}): ${response.statusCode} - $bodyPreview');
        }
      } on TimeoutException catch (e, st) {
        AppLogger.warn('TTS', 'API request timeout (Key ${i + 1}/${shuffledKeys.length})');
        AppLogger.error('TTS', 'API timeout', e, st);
      } on SocketException catch (e, st) {
        AppLogger.error('TTS', 'API SocketException (Key ${i + 1}/${shuffledKeys.length})', e, st);
      } on HttpException catch (e, st) {
        AppLogger.error('TTS', 'API HttpException (Key ${i + 1}/${shuffledKeys.length})', e, st);
      } on FormatException catch (e, st) {
        AppLogger.error('TTS', 'API FormatException (Key ${i + 1}/${shuffledKeys.length})', e, st);
      } catch (e, st) {
        AppLogger.error('TTS', 'API Exception (Key ${i + 1}/${shuffledKeys.length})', e, st);
      }
    }

    AppLogger.error('TTS', 'All ${shuffledKeys.length} API key(s) failed.');
    return null;
  }

  /// Speak text (API call + play)
  Future<void> speak(String text) async {
    final cleanText = text.replaceAll(_reMarkdownAsterisks, '').trim();
    if (cleanText.isEmpty) {
      AppLogger.warn('TTS', 'Empty text provided');
      return;
    }

    if (kDebugMode) {
      AppLogger.debug('TTS', 'Starting speech: "${cleanText.substring(0, cleanText.length > 50 ? 50 : cleanText.length)}..."');
    }

    final sessionId = ++_sessionCounter;
    _activeSessionId = sessionId;
    _startCompletionGuard(sessionId, cleanText);
    onStart?.call();

    try {
      final audioBytes = await _fetchAudioFromApi(cleanText);

      if (audioBytes == null || audioBytes.isEmpty) {
        AppLogger.warn('TTS', 'No audio from Groq TTS, falling back to device TTS');
        await _speakWithFallbackTts(cleanText, sessionId);
        return;
      }

      AppLogger.debug('TTS', 'Got ${audioBytes.length} bytes from Groq API');

      _playerSessionId = sessionId;
      _fallbackSessionId = 0;
      await _player.stop();
      // #287: small yield so the stop() command is fully flushed before we
      // swap the source and call play(). Without it some audio backends
      // (audioplayers on Android) drop the new BytesSource or glitch.
      await Future.delayed(const Duration(milliseconds: 100));
      if (_speedMultiplier != 1.0) {
        await _player.setPlaybackRate(_speedMultiplier);
      }
      await _player.play(BytesSource(audioBytes));
    } on PlatformException catch (e, st) {
      AppLogger.error('TTS', 'speak PlatformException', e, st);
      await _speakWithFallbackTts(cleanText, sessionId);
    } catch (e, st) {
      AppLogger.error('TTS', 'speak error', e, st);
      await _speakWithFallbackTts(cleanText, sessionId);
    }
  }

  Future<void> _speakWithFallbackTts(String text, int sessionId) async {
    try {
      _fallbackSessionId = sessionId;
      _playerSessionId = 0;
      await _flutterTts.stop();
      await _configureFallbackVoice();
      await _flutterTts.setPitch(1.03);
      await _flutterTts.setSpeechRate(0.46);
      await _flutterTts.setVolume(1.0);

      final result = await _flutterTts.speak(text);
      if (result != 1) {
        AppLogger.debug('TTS', 'Fallback speak returned: $result');
        _notifyComplete(sessionId);
      }
    } on PlatformException catch (e, st) {
      AppLogger.error('TTS', 'Fallback PlatformException', e, st);
      _notifyComplete(sessionId);
    } catch (e, st) {
      AppLogger.error('TTS', 'Fallback Exception', e, st);
      _notifyComplete(sessionId);
    }
  }

  /// Stop all audio playback and cleanup
  Future<void> stop() async {
    final previous = _activeSessionId;
    _completionGuard?.cancel();
    _completionGuard = null;
    _activeSessionId = 0;
    _playerSessionId = 0;
    _fallbackSessionId = 0;

    try {
      await _player.stop();
    } on PlatformException catch (e, st) {
      AppLogger.error('TTS', 'Player stop PlatformException', e, st);
    } catch (e, st) {
      AppLogger.error('TTS', 'Player stop error', e, st);
    }

    try {
      await _flutterTts.stop();
    } on PlatformException catch (e, st) {
      AppLogger.error('TTS', 'FlutterTTS stop PlatformException', e, st);
    } catch (e, st) {
      AppLogger.error('TTS', 'FlutterTTS stop error', e, st);
    }

    if (previous != 0) {
      onComplete?.call();
    }
  }

  Future<void> _configureFallbackVoice() async {
    final signature =
        '${_voiceOverride.trim().toLowerCase()}|${_effectiveVoice.toLowerCase()}';
    if (_fallbackVoiceConfigured && _fallbackVoiceSignature == signature) {
      return;
    }
    _fallbackVoiceConfigured = true;
    _fallbackVoiceSignature = signature;

    try {
      final dynamic voicesRaw = await _flutterTts.getVoices;
      final voices = _normalizeVoices(voicesRaw);
      final preferred = _pickBestFallbackVoice(
        voices: voices,
        requestedVoice: _voiceOverride.trim(),
      );
      if (preferred != null) {
        final locale = (preferred['locale'] ?? 'en-US').toString();
        final name = (preferred['name'] ?? '').toString();
        await _flutterTts.setLanguage(locale);
        if (name.isNotEmpty) {
          await _flutterTts.setVoice({'name': name, 'locale': locale});
        }
        return;
      }
    } on PlatformException catch (e, st) {
      AppLogger.error('TTS', 'Fallback voice discovery PlatformException', e, st);
    } catch (e, st) {
      AppLogger.error('TTS', 'Fallback voice discovery failed', e, st);
    }

    await _flutterTts.setLanguage('en-US');
  }

  List<Map<String, dynamic>> _normalizeVoices(dynamic voicesRaw) {
    if (voicesRaw is! List<dynamic>) return const [];
    return voicesRaw
        .whereType<Map<dynamic, dynamic>>()
        .map(
          (v) => v.map(
            (k, value) => MapEntry(
              k.toString(),
              value,
            ),
          ),
        )
        .toList(growable: false);
  }

  Map<String, dynamic>? _pickBestFallbackVoice({
    required List<Map<String, dynamic>> voices,
    required String requestedVoice,
  }) {
    if (voices.isEmpty) return null;
    final request = requestedVoice.trim().toLowerCase();

    int scoreVoice(Map<String, dynamic> voice) {
      final name = (voice['name'] ?? '').toString().toLowerCase();
      final locale = (voice['locale'] ?? '').toString().toLowerCase();
      // Handle quality as either num or String
      final qualityRaw = voice['quality'];
      final quality = qualityRaw is num 
          ? qualityRaw.toInt() 
          : (qualityRaw is String ? int.tryParse(qualityRaw) ?? 0 : 0);
      final notInstalled = voice['notInstalled'] == true;
      final networkRequired = voice['network_required'] == true;

      var score = 0;
      if (request == 'aisha') {
        if (locale.startsWith('ar-sa')) score += 60;
        if (locale.startsWith('ar-')) score += 25;
      } else {
        if (locale.startsWith('en-us')) score += 60;
        if (locale.startsWith('en-')) score += 25;
      }

      if (!notInstalled) score += 20;
      if (!networkRequired) score += 10;
      if (quality > 0) score += quality;

      if (name.contains(request)) score += 50;
      if (name.contains('female')) score += 15;

      return score;
    }

    // Try to find exact override match first
    for (final v in voices) {
      final n = (v['name'] ?? '').toString().toLowerCase();
      if (n == request) return v;
    }

    if (voices.isEmpty) return null;

    final scored = voices.map((v) => MapEntry(v, scoreVoice(v))).toList();
    scored.sort((a, b) => b.value.compareTo(a.value));

    // Cache the best score to avoid calling scoreVoice twice.
    final bestScore = scored.first.value;
    if (bestScore > 0) return scored.first.key;

    return null;
  }

  /// Dispose of all resources — call when TTS is no longer needed
  Future<void> dispose() async {
    _completionGuard?.cancel();
    _completionGuard = null;
    _activeSessionId = 0;
    await _playerCompleteSub?.cancel();
    _playerCompleteSub = null;
    try {
      await _player.dispose();
    } on PlatformException catch (e, st) {
      AppLogger.error('TTS', 'Player dispose PlatformException', e, st);
    } catch (e, st) {
      AppLogger.error('TTS', 'Player dispose error', e, st);
    }
    try {
      await _flutterTts.stop();
    } on PlatformException catch (e, st) {
      AppLogger.error('TTS', 'flutterTts stop PlatformException', e, st);
    } catch (e, st) {
      AppLogger.error('TTS', 'flutterTts stop error', e, st);
    }
  }
}


