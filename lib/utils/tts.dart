import 'package:anime_waifu/core/constants.dart';
import 'package:injectable/injectable.dart';
import 'package:anime_waifu/core/api_config.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
// ignore: file_names
import 'dart:typed_data';

import 'package:just_audio/just_audio.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:anime_waifu/services/audio_voice/tts_audio_cache.dart';
import 'package:anime_waifu/services/audio_voice/wav_amplitude_analyzer.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

@lazySingleton
class TtsService with WidgetsBindingObserver {
  // Pre-compiled RegExp to strip markdown asterisk emphasis on every speak() call (C10/G7).
  static final _reMarkdownAsterisks = RegExp(r'\*.*?\*');

  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _flutterTts = FlutterTts();
  StreamSubscription<dynamic>? _playerCompleteSub;
  StreamSubscription<Duration>? _playerPositionSub;
  double _speedMultiplier = 1.0;

  /// Cute anime voice mode (pitch 1.35x + rate 0.50 for sweet waifu timbre).
  bool cuteVoiceMode = true;

  /// Prefer instant on-device cute voice instead of waiting for cloud Groq TTS.
  bool preferLocalCuteVoice = false;

  /// Set playback speed multiplier (0.5 - 3.0). Raised beyond 2.0 for
  /// screen-reader users who want faster narration (G4).
  set speed(double v) => _speedMultiplier = v.clamp(0.5, 3.0).toDouble();

  VoidCallback? onStart;
  VoidCallback? onComplete;
  ValueChanged<String>? onSpeechText;
  ValueChanged<double>? onSpeechProgress;
  ValueChanged<List<double>>? onSpeechAmplitudeEnvelope;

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

  static const Duration _ttsRequestTimeout = Duration(seconds: 10);
  static const Duration _groqFallbackThreshold = Duration(seconds: 5);

  /// L16 — resolved lazily on first speak (needs path_provider) and reused for
  /// the session. `null` means "no cache available" — every code path then
  /// behaves exactly as it did before the cache existed.
  Future<TtsAudioCache?>? _cacheFuture;

  Future<TtsAudioCache?> _audioCache() =>
      _cacheFuture ??= TtsAudioCache.openDefault();

  String get _effectiveApiKey {
    if (_apiKeyOverride.trim().isNotEmpty) return _apiKeyOverride.trim();
    const envKey = String.fromEnvironment('API_KEY', defaultValue: '');
    if (envKey.isNotEmpty) return envKey;
    return ApiConfig.fallbackApiKey;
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
  static const _englishVoices = {
    'autumn',
    'diana',
    'hannah',
    'austin',
    'daniel',
    'troy',
    'english',
  };
  static const _arabicVoices = {
    'aisha',
    'lulwa',
    'noura',
    'abdullah',
    'fahad',
    'sultan',
    'arabic',
  };

  String get _effectiveModel {
    if (_modelOverride.trim().isNotEmpty) return _modelOverride.trim();
    final voice = _effectiveVoice.toLowerCase();
    if (_englishVoices.contains(voice)) return 'canopylabs/orpheus-v1-english';
    if (_arabicVoices.contains(voice)) return 'canopylabs/orpheus-arabic-saudi';
    return 'canopylabs/orpheus-v1-english'; // safe default
  }

  /// Pre-initializes everything the first [speak] call would otherwise pay for
  /// on the critical path: the on-disk cache and the platform TTS engine
  /// (voice discovery + language/rate/pitch). Safe to call more than once.
  Future<void> warmUp() async {
    if (_warmUpStarted) return;
    _warmUpStarted = true;
    try {
      // Opening the cache here turns the first speak() from a disk-open + read
      // into a plain read.
      unawaited(_audioCache());
      await _configureFallbackVoice();
      await _flutterTts.setSpeechRate(0.46);
      await _flutterTts.setPitch(1.03);
      await _flutterTts.setVolume(1.0);
    } catch (e, st) {
      if (kDebugMode) AppLogger.debug('TTS', 'warmUp failed: $e', e, st);
    }
  }

  bool _warmUpStarted = false;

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
    _playerCompleteSub = _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _notifyComplete(_playerSessionId);
      }
    });
    _playerPositionSub = _player.positionStream.listen((position) {
      if (_playerSessionId == 0 || _playerSessionId != _activeSessionId) return;
      final duration = _player.duration;
      if (duration == null || duration.inMilliseconds <= 0) return;
      onSpeechProgress?.call(
        (position.inMilliseconds / duration.inMilliseconds)
            .clamp(0.0, 1.0)
            .toDouble(),
      );
    });

    // G2: stop playback when the app backgrounds to prevent audio leaks.
    WidgetsBinding.instance.addObserver(this);

    _flutterTts.awaitSpeakCompletion(true);
    _flutterTts.setCompletionHandler(() {
      _notifyComplete(_fallbackSessionId);
    });
    _flutterTts.setProgressHandler((text, _, end, _) {
      if (_fallbackSessionId == 0 || _fallbackSessionId != _activeSessionId) {
        return;
      }
      if (text.isEmpty) return;
      onSpeechProgress?.call((end / text.length).clamp(0.0, 1.0).toDouble());
    });
    _flutterTts.setErrorHandler((_) {
      _notifyComplete(_fallbackSessionId);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.inactive) {
      unawaited(stop());
    }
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
        AppLogger.warn(
          'TTS',
          'No API key configured. Set API_KEY in .env or dev settings.',
        );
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
      'response_format': 'wav',
    };

    AppLogger.debug(
      'TTS',
      'Calling Groq API with model: $_effectiveModel, voice: $_effectiveVoice',
    );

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
          AppLogger.debug(
            'TTS',
            'API success with key ${i + 1}/${shuffledKeys.length}',
          );
          return response.bodyBytes;
        } else {
          final bodyPreview = response.body.length > 300
              ? response.body.substring(0, 300)
              : response.body;
          AppLogger.warn(
            'TTS',
            'API Error (Key ${i + 1}/${shuffledKeys.length}): ${response.statusCode} - $bodyPreview',
          );
        }
      } on TimeoutException catch (e, st) {
        AppLogger.warn(
          'TTS',
          'API request timeout (Key ${i + 1}/${shuffledKeys.length})',
        );
        AppLogger.error('TTS', 'API timeout', e, st);
      } on SocketException catch (e, st) {
        AppLogger.error(
          'TTS',
          'API SocketException (Key ${i + 1}/${shuffledKeys.length})',
          e,
          st,
        );
      } on HttpException catch (e, st) {
        AppLogger.error(
          'TTS',
          'API HttpException (Key ${i + 1}/${shuffledKeys.length})',
          e,
          st,
        );
      } on FormatException catch (e, st) {
        AppLogger.error(
          'TTS',
          'API FormatException (Key ${i + 1}/${shuffledKeys.length})',
          e,
          st,
        );
      } catch (e, st) {
        AppLogger.error(
          'TTS',
          'API Exception (Key ${i + 1}/${shuffledKeys.length})',
          e,
          st,
        );
      }
    }

    AppLogger.error('TTS', 'All ${shuffledKeys.length} API key(s) failed.');
    return null;
  }

  /// Synthesise [text] to a WAV file and return it without playing it.
  ///
  /// Shares the exact pipeline `speak()` uses — TTS cache lookup, Groq fetch,
  /// then cache store / temp-file stage — so a voice note and a spoken reply
  /// for the same line are byte-identical. Returns `null` when synthesis is
  /// impossible (no API key, network failure, empty text; the caller decides
  /// whether to fall back to device TTS). The returned file may live in the
  /// TTS cache or the system temp dir; callers that need a durable copy must
  /// copy it themselves (see `VoiceNoteService`).
  Future<File?> synthesizeToFile(String text) async {
    final cleanText = text.replaceAll(_reMarkdownAsterisks, '').trim();
    if (cleanText.isEmpty) {
      AppLogger.warn('TTS', 'Empty text provided');
      return null;
    }
    try {
      final cache = await _audioCache();
      final cacheKey = cache == null
          ? null
          : TtsAudioCache.keyFor(
              text: cleanText,
              voice: _effectiveVoice,
              model: _effectiveModel,
            );
      if (cache != null && cacheKey != null) {
        final hit = await cache.read(cacheKey);
        if (hit != null) return hit;
      }
      final audioBytes = await _fetchAudioFromApi(cleanText).timeout(
        _groqFallbackThreshold,
        onTimeout: () {
          AppLogger.warn(
            'TTS',
            'Groq TTS exceeded ${_groqFallbackThreshold.inSeconds}s, '
                'synthesizeToFile aborting',
          );
          return null;
        },
      );
      if (audioBytes == null || audioBytes.isEmpty) return null;
      File? staged;
      if (cache != null && cacheKey != null) {
        staged = await cache.store(cacheKey, audioBytes);
      }
      staged ??= await _writeTempWav(audioBytes);
      return staged;
    } catch (e, st) {
      AppLogger.error('TTS', 'synthesizeToFile error', e, st);
      return null;
    }
  }

  /// Speak text (API call + play)
  Future<void> speak(String text) async {
    final cleanText = text.replaceAll(_reMarkdownAsterisks, '').trim();
    if (cleanText.isEmpty) {
      AppLogger.warn('TTS', 'Empty text provided');
      return;
    }

    if (kDebugMode) {
      AppLogger.debug(
        'TTS',
        'Starting speech: "${cleanText.substring(0, cleanText.length > 50 ? 50 : cleanText.length)}..."',
      );
    }

    final sessionId = ++_sessionCounter;
    _activeSessionId = sessionId;
    _startCompletionGuard(sessionId, cleanText);
    onSpeechText?.call(cleanText);
    onStart?.call();

    try {
      if (preferLocalCuteVoice) {
        await _speakWithFallbackTts(cleanText, sessionId);
        return;
      }

      // L16: a repeat of a line we have already synthesised is a file read, not
      // a round trip to Groq. The key includes voice + model so switching voice
      // never plays the wrong timbre.
      final cache = await _audioCache();
      final cacheKey = cache == null
          ? null
          : TtsAudioCache.keyFor(
              text: cleanText,
              voice: _effectiveVoice,
              model: _effectiveModel,
            );
      if (cache != null && cacheKey != null) {
        final hit = await cache.read(cacheKey);
        if (hit != null) {
          AppLogger.debug('TTS', 'TTS cache hit for ${hit.path}');
          await _playCachedWav(hit, cleanText, sessionId);
          return;
        }
      }

      // G6: prefer local TTS if Groq is slow — do not make the user wait.
      final audioBytes = await _fetchAudioFromApi(cleanText).timeout(
        _groqFallbackThreshold,
        onTimeout: () {
          AppLogger.warn(
            'TTS',
            'Groq TTS exceeded ${_groqFallbackThreshold.inSeconds}s, falling back to device TTS',
          );
          return null;
        },
      );

      if (audioBytes == null || audioBytes.isEmpty) {
        AppLogger.warn(
          'TTS',
          'No audio from Groq TTS, falling back to device TTS',
        );
        await _speakWithFallbackTts(cleanText, sessionId);
        return;
      }

      onSpeechAmplitudeEnvelope?.call(WavAmplitudeAnalyzer.analyze(audioBytes));
      AppLogger.debug('TTS', 'Got ${audioBytes.length} bytes from Groq API');

      // L16: persist the freshly synthesised WAV so the next identical line is
      // served from disk. If the write fails we simply keep the temp file.
      File? staged;
      if (cache != null && cacheKey != null) {
        staged = await cache.store(cacheKey, audioBytes);
      }
      // G1: stage the WAV on disk and play via DeviceFileSource so we do not
      // hold the entire decoded payload in memory as BytesSource.
      staged ??= await _writeTempWav(audioBytes);
      _playerSessionId = sessionId;
      _fallbackSessionId = 0;
      await _player.stop();
      // #287: small yield so the stop() command is fully flushed before we
      // swap the source and call play(). Without it some audio backends
      // (audioplayers on Android) drop the new BytesSource or glitch.
      await Future.delayed(const Duration(milliseconds: 100));
      if (_speedMultiplier != 1.0) {
        await _player.setSpeed(_speedMultiplier);
      }
      await _player.setFilePath(staged.path);
      await _player.play();
      if (cache == null || cacheKey == null) {
        // Best-effort cleanup of stale temp WAV files (cached files are pruned
        // by the cache's own LRU instead).
        unawaited(_sweepTempWavs());
      }
    } on PlatformException catch (e, st) {
      AppLogger.error('TTS', 'speak PlatformException', e, st);
      await _speakWithFallbackTts(cleanText, sessionId);
    } catch (e, st) {
      AppLogger.error('TTS', 'speak error', e, st);
      await _speakWithFallbackTts(cleanText, sessionId);
    }
  }

  /// L16 — play a WAV served straight from the on-disk TTS cache.
  ///
  /// A cached entry that the player rejects (truncated file, decoder change) is
  /// deleted so the next attempt re-synthesises, and the current attempt degrades
  /// to the device-TTS path with [text] — never an unhandled exception in the
  /// chat page.
  Future<void> _playCachedWav(File file, String text, int sessionId) async {
    try {
      final amplitudeEnvelope = WavAmplitudeAnalyzer.analyze(
        await file.readAsBytes(),
      );
      onSpeechAmplitudeEnvelope?.call(amplitudeEnvelope);
      _playerSessionId = sessionId;
      _fallbackSessionId = 0;
      await _player.stop();
      await Future.delayed(const Duration(milliseconds: 60));
      if (_speedMultiplier != 1.0) {
        await _player.setSpeed(_speedMultiplier);
      }
      await _player.setFilePath(file.path);
      await _player.play();
    } on PlatformException catch (e, st) {
      AppLogger.error('TTS', 'Cached playback PlatformException', e, st);
      await _dropCachedWav(file);
      await _speakWithFallbackTts(text, sessionId);
    } catch (e, st) {
      AppLogger.error('TTS', 'Cached playback error', e, st);
      await _dropCachedWav(file);
      await _speakWithFallbackTts(text, sessionId);
    }
  }

  /// Best-effort eviction of an entry the player could not use.
  Future<void> _dropCachedWav(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (e, st) {
      AppLogger.debug('TTS', 'Could not evict bad cache entry: $e', e, st);
    }
  }

  Future<void> _speakWithFallbackTts(String text, int sessionId) async {
    try {
      final syntheticEnvelope = WavAmplitudeAnalyzer.synthesizeSpeechEnvelope(
        text,
      );
      onSpeechAmplitudeEnvelope?.call(syntheticEnvelope);
      _fallbackSessionId = sessionId;
      _playerSessionId = 0;
      await _flutterTts.stop();
      await _configureFallbackVoice();
      final pitch = cuteVoiceMode ? 1.35 : 1.03;
      final rate = cuteVoiceMode ? 0.50 : 0.46;
      await _flutterTts.setPitch(pitch);
      await _flutterTts.setSpeechRate(rate);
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
    onSpeechAmplitudeEnvelope?.call(const []);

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

  Future<void> dispose() async {
    await stop();
    onStart = null;
    onComplete = null;
    onSpeechText = null;
    onSpeechProgress = null;
    onSpeechAmplitudeEnvelope = null;
    await _playerPositionSub?.cancel();
    await _playerCompleteSub?.cancel();
    _playerCompleteSub = null;
    _completionGuard?.cancel();
    _completionGuard = null;
    _activeSessionId = 0;
    WidgetsBinding.instance.removeObserver(this);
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
      AppLogger.error(
        'TTS',
        'Fallback voice discovery PlatformException',
        e,
        st,
      );
    } catch (e, st) {
      AppLogger.error('TTS', 'Fallback voice discovery failed', e, st);
    }

    await _flutterTts.setLanguage('en-US');
  }

  List<Map<String, dynamic>> _normalizeVoices(dynamic voicesRaw) {
    if (voicesRaw is! List<dynamic>) return const [];
    return voicesRaw
        .whereType<Map<dynamic, dynamic>>()
        .map((v) => v.map((k, value) => MapEntry(k.toString(), value)))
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
      // G3: prefer voices matching the user's localized request instead of
      // the hardcoded aisha/en-us default. Arabic voices win for Arabic
      // requests; everything else falls back to en-*.
      final _isArabicRequest =
          _arabicVoices.contains(request) ||
          _effectiveVoice.toLowerCase() == 'aisha' ||
          _effectiveVoice.toLowerCase().contains('arab');
      if (_isArabicRequest) {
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

  /// G1: write the WAV bytes to a temp file for DeviceFileSource playback.
  Future<File> _writeTempWav(Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/tts_${DateTime.now().millisecondsSinceEpoch}.wav',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Remove temp WAVs older than 10 minutes so we do not leak files.
  Future<void> _sweepTempWavs() async {
    try {
      final dir = await getTemporaryDirectory();
      final cutoff = DateTime.now().subtract(const Duration(minutes: 10));
      for (final entity in dir.listSync()) {
        if (entity is File &&
            entity.path.endsWith('.wav') &&
            entity.path.split('/').last.startsWith('tts_') &&
            entity.statSync().modified.isBefore(cutoff)) {
          await entity.delete();
        }
      }
    } catch (e, st) {
      AppLogger.error('Error', '', e, st);
    }
  }
}
