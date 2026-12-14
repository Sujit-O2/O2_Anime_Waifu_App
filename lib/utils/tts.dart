// StreamAudioSource is marked experimental in just_audio 0.10.x but is the
// supported way to play generated audio as it arrives.
// ignore_for_file: experimental_member_use
import 'package:injectable/injectable.dart';
import 'dart:async';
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
import 'package:anime_waifu/services/audio_voice/edge_tts_voice_catalog.dart';
import 'package:anime_waifu/services/audio_voice/tts_audio_cache.dart';
import 'package:anime_waifu/services/audio_voice/wav_amplitude_analyzer.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:flutter_edge_tts/flutter_edge_tts.dart';

@lazySingleton
class TtsService with WidgetsBindingObserver {
  // Pre-compiled RegExp to strip markdown asterisk emphasis on every speak() call (C10/G7).
  static final _reMarkdownAsterisks = RegExp(r'\*.*?\*');

  // Strips emoji and non-speech Unicode symbols so the TTS engine never
  // attempts to pronounce "💕" as "pink heart" or similar.
  // Covers: Misc Symbols / Dingbats, full SMP emoji blocks, variation
  // selectors, Zero Width Joiner, enclosing keycap sequences.
  static final _reEmoji = RegExp(
    r'[\u{2600}-\u{27BF}'
    r'\u{1F300}-\u{1FAFF}'
    r'\u{FE00}-\u{FE0F}'
    r'\u{20D0}-\u{20FF}'
    r'\u{200D}'
    r'\u{20E3}]+',
    unicode: true,
  );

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

  String _voiceOverride = '';

  /// Last line handed to [speak] and when its playback completed.
  /// Lets callers recognise the microphone hearing our own output (echo).
  String lastSpokenText = '';
  DateTime? lastSpeechEndedAt;
  int _sessionCounter = 0;
  int _activeSessionId = 0;
  int _playerSessionId = 0;
  int _fallbackSessionId = 0;
  Timer? _completionGuard;
  bool _fallbackVoiceConfigured = false;
  String _fallbackVoiceSignature = '';

  static const Duration _edgeRequestTimeout = Duration(seconds: 20);
  static const Duration _edgeSpeakTimeout = Duration(seconds: 6);

  /// L16 — resolved lazily on first speak (needs path_provider) and reused for
  /// the session. `null` means "no cache available" — every code path then
  /// behaves exactly as it did before the cache existed.
  Future<TtsAudioCache?>? _cacheFuture;

  Future<TtsAudioCache?> _audioCache() =>
      _cacheFuture ??= TtsAudioCache.openDefault();

  String get _effectiveVoice {
    final requested = _voiceOverride.trim().isNotEmpty
        ? _voiceOverride.trim()
        : AppConfig().edgeTtsVoice.trim().isNotEmpty
        ? AppConfig().edgeTtsVoice.trim()
        : 'english';
    return EdgeTtsVoiceCatalog.resolve(requested);
  }

  FlutterEdgeTts? _edgeTtsClient;
  String _edgeTtsClientVoice = '';

  Future<FlutterEdgeTts> _edgeClient() async {
    final voice = _effectiveVoice;
    final existing = _edgeTtsClient;
    if (existing != null && _edgeTtsClientVoice == voice) return existing;
    await existing?.close();
    final client = FlutterEdgeTts(voice: voice);
    _edgeTtsClient = client;
    _edgeTtsClientVoice = voice;
    return client;
  }

  static const _arabicPresetVoices = {
    'aisha',
    'lulwa',
    'noura',
    'abdullah',
    'fahad',
    'sultan',
    'arabic',
  };

  String get _effectiveModel => 'edge';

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
      // Preload the Edge voice list in the background so the picker opens
      // instantly with no loading wait.
      unawaited(() async {
        try {
          await EdgeTtsVoiceCatalog.loadVoices();
        } catch (e, st) {
          AppLogger.debug('TTS', 'Edge voice preload failed: $e', e, st);
        }
      }());
      unawaited(_edgeClient());
      await _configureFallbackVoice();
      await _flutterTts.setSpeechRate(0.46);
      await _flutterTts.setPitch(1.03);
      await _flutterTts.setVolume(1.0);
    } catch (e, st) {
      if (kDebugMode) AppLogger.debug('TTS', 'warmUp failed: $e', e, st);
    }
  }

  bool _warmUpStarted = false;

  void configure({String? voiceOverride}) {
    if (voiceOverride != null) {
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
    lastSpeechEndedAt = DateTime.now();
    onComplete?.call();
  }

  void _startCompletionGuard(int sessionId, String text) {
    _completionGuard?.cancel();
    final estimatedSeconds = (text.length / 12).ceil();
    // Generous upper bound: firing completion early on a long reply makes
    // auto-listen open the mic mid-speech and loop on its own voice.
    final boundedSeconds = estimatedSeconds < 8
        ? 8
        : (estimatedSeconds > 120 ? 120 : estimatedSeconds);
    _completionGuard = Timer(
      Duration(seconds: boundedSeconds),
      () => _notifyComplete(sessionId),
    );
  }

  /// Synthesises [text] with the selected Microsoft Edge neural voice.
  ///
  /// Returns the MP3 bytes directly from the Edge websocket — no local WAV
  /// decode step — so first playback starts as soon as the audio arrives.
  /// just_audio sniffs the container, and the amplitude envelope falls back
  /// to a text-synthesised one for MP3 payloads.
  Future<Uint8List?> _fetchEdgeAudio(String text) async {
    final voice = _effectiveVoice;
    try {
      final client = await _edgeClient();
      final rate = _speedMultiplier.toStringAsFixed(2);
      final result = await client.synthesize(
        text,
        prosody: EdgeTtsProsody(rate: rate, pitch: '+0Hz', volume: '100'),
      );
      final bytes = result.audioBytes;
      if (bytes.isEmpty) return null;
      AppLogger.debug(
        'TTS',
        'Edge TTS generated ${bytes.length} bytes ($voice)',
      );
      return bytes;
    } on TimeoutException catch (e, st) {
      AppLogger.warn('TTS', 'Edge TTS timed out ($voice)');
      AppLogger.debug('TTS', 'Edge timeout', e, st);
      return null;
    } catch (e, st) {
      AppLogger.warn('TTS', 'Edge TTS failed ($voice): $e');
      AppLogger.debug('TTS', 'Edge failure', e, st);
      return null;
    }
  }

  Future<Uint8List?> _synthesizeCloudAudio(
    String text, {
    required Duration timeout,
  }) async {
    return _fetchEdgeAudio(text).timeout(
      timeout,
      onTimeout: () {
        AppLogger.warn('TTS', 'Edge TTS exceeded ${timeout.inSeconds}s');
        return null;
      },
    );
  }

  List<double> _envelopeFor(Uint8List bytes, String text) {
    final analyzed = WavAmplitudeAnalyzer.analyze(bytes);
    if (analyzed.isNotEmpty) return analyzed;
    return WavAmplitudeAnalyzer.synthesizeSpeechEnvelope(text);
  }

  /// Plays Edge audio **as it streams in** instead of waiting for the whole
  /// synthesis. Playback starts on the first chunk (typically a few hundred
  /// ms) while the rest keeps generating. Returns `false` when no audio
  /// arrives in time so the caller can fall back to device TTS.
  Future<bool> _trySpeakWithEdgeStream(
    String text,
    int sessionId, {
    TtsAudioCache? cache,
    String? cacheKey,
  }) async {
    final voice = _effectiveVoice;
    final stopwatch = Stopwatch()..start();
    _EdgeStreamAudioSource? source;
    try {
      final client = await _edgeClient();
      final rate = _speedMultiplier.toStringAsFixed(2);
      final byteStream = client
          .synthesizeStream(
            text,
            prosody: EdgeTtsProsody(rate: rate, pitch: '+0Hz', volume: '100'),
          )
          .where((event) => event is EdgeTtsAudioChunkEvent)
          .map((event) => (event as EdgeTtsAudioChunkEvent).chunk);
      source = _EdgeStreamAudioSource(byteStream);
      source.start();
      onSpeechAmplitudeEnvelope?.call(
        WavAmplitudeAnalyzer.synthesizeSpeechEnvelope(text),
      );
      _playerSessionId = sessionId;
      _fallbackSessionId = 0;
      await _player.stop();
      await Future.delayed(const Duration(milliseconds: 60));
      if (_speedMultiplier != 1.0) {
        await _player.setSpeed(_speedMultiplier);
      }
      await _player.setAudioSource(source);
      await _player.play();
      AppLogger.debug(
        'TTS',
        'Edge stream play requested in ${stopwatch.elapsedMilliseconds}ms ($voice)',
      );
      final gotData = await source.firstChunk.timeout(
        _edgeSpeakTimeout,
        onTimeout: () => false,
      );
      if (!gotData) {
        await _player.stop();
        await source.disposeSource();
        return false;
      }
      AppLogger.debug(
        'TTS',
        'Edge stream first audio in ${stopwatch.elapsedMilliseconds}ms ($voice)',
      );
      if (cache != null && cacheKey != null) {
        unawaited(_cacheStreamedAudio(source, cache, cacheKey));
      }
      return true;
    } catch (e, st) {
      AppLogger.warn('TTS', 'Edge streaming failed ($voice): $e');
      AppLogger.debug('TTS', 'Edge streaming failure', e, st);
      await source?.disposeSource();
      return false;
    }
  }

  Future<void> _cacheStreamedAudio(
    _EdgeStreamAudioSource source,
    TtsAudioCache cache,
    String key,
  ) async {
    try {
      await source.finished;
      final bytes = source.allBytes;
      if (bytes.isNotEmpty) await cache.store(key, bytes);
    } catch (e, st) {
      AppLogger.debug('TTS', 'Stream cache store failed: $e', e, st);
    } finally {
      await source.disposeSource();
    }
  }

  /// Synthesise [text] to a WAV file and return it without playing it.
  ///
  /// Shares the exact pipeline `speak()` uses — TTS cache lookup, Edge
  /// synthesis, then cache store / temp-file stage — so a voice note and a
  /// spoken reply for the same line are byte-identical. Returns `null` when
  /// synthesis is impossible (network failure, empty text; the caller decides
  /// whether to fall back to device TTS). The returned file may live in the
  /// TTS cache or the system temp dir; callers that need a durable copy must
  /// copy it themselves (see `VoiceNoteService`).
  Future<File?> synthesizeToFile(String text) async {
    final cleanText = text.replaceAll(_reMarkdownAsterisks, '').replaceAll(_reEmoji, '').trim();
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
      final audioBytes = await _synthesizeCloudAudio(
        cleanText,
        timeout: _edgeRequestTimeout,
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

  /// Speak [text] and wait until audio fully finishes (or [timeout] elapses).
  ///
  /// Unlike [speak] — which returns as soon as streaming begins — this method
  /// completes only when [onComplete] fires, making it safe to `await` in
  /// contexts that must not trigger the next action before the reply is done.
  ///
  /// Timeout is derived from text length (chars / 12 ≈ seconds of speech)
  /// plus a 5-second tail, clamped between 8 s and 60 s. This prevents
  /// blocking `_isBusy` for the full 120 s on short replies.
  Future<void> speakAndWait(
    String text, {
    Duration? timeout,
  }) async {
    // Estimate speaking duration from character count. 12 chars/s is a
    // conservative average for neural TTS. Add 5 s for stream start latency.
    final estimatedSeconds = (text.length / 12).ceil().clamp(8, 60);
    final effectiveTimeout =
        timeout ?? Duration(seconds: estimatedSeconds + 5);
    final completer = Completer<void>();
    final prev = onComplete;
    onComplete = () {
      onComplete = prev;
      prev?.call();
      if (!completer.isCompleted) completer.complete();
    };
    await speak(text);
    // If speak() itself failed before audio started, complete immediately.
    if (_activeSessionId == 0 && !completer.isCompleted) {
      onComplete = prev;
      completer.complete();
    }
    await completer.future.timeout(effectiveTimeout, onTimeout: () {
      onComplete = prev;
      if (!completer.isCompleted) completer.complete();
    });
  }

  /// Speak text (API call + play)
  Future<void> speak(String text) async {
    final cleanText = text.replaceAll(_reMarkdownAsterisks, '').replaceAll(_reEmoji, '').trim();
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

    // Re-entrancy guard: if a session is already active, stop it cleanly
    // before starting the new one. Without this, the old player keeps playing
    // while a new session starts — when the old player finishes it fires
    // _notifyComplete with a stale sessionId that no longer matches, which
    // can cause onComplete to never fire (or fire at the wrong time) and
    // create a speak→speak loop.
    if (_activeSessionId != 0) {
      _completionGuard?.cancel();
      _completionGuard = null;
      _activeSessionId = 0;
      _playerSessionId = 0;
      _fallbackSessionId = 0;
      try {
        await _player.stop();
      } catch (_) {
        // best-effort: failure is non-critical
      }
      try {
        await _flutterTts.stop();
      } catch (_) {
        // best-effort: failure is non-critical
      }
    }

    final sessionId = ++_sessionCounter;
    _activeSessionId = sessionId;
    lastSpokenText = cleanText;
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

      // Stream Edge audio so playback starts on the first chunk instead of
      // waiting for the full synthesis. Falls through to the buffered path
      // (then device TTS) if streaming never produces audio.
      if (await _trySpeakWithEdgeStream(
        cleanText,
        sessionId,
        cache: cache,
        cacheKey: cacheKey,
      )) {
        return;
      }

      final audioBytes = await _synthesizeCloudAudio(
        cleanText,
        timeout: _edgeSpeakTimeout,
      );

      if (audioBytes == null || audioBytes.isEmpty) {
        AppLogger.warn(
          'TTS',
          'No audio from cloud TTS, falling back to device TTS',
        );
        await _speakWithFallbackTts(cleanText, sessionId);
        return;
      }

      onSpeechAmplitudeEnvelope?.call(_envelopeFor(audioBytes, cleanText));
      AppLogger.debug('TTS', 'Got ${audioBytes.length} bytes from TTS engine');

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
      final amplitudeEnvelope = _envelopeFor(await file.readAsBytes(), text);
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
    try {
      await _edgeTtsClient?.close();
    } catch (e, st) {
      AppLogger.debug('TTS', 'Edge client close failed: $e', e, st);
    }
    _edgeTtsClient = null;
    _edgeTtsClientVoice = '';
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
          _arabicPresetVoices.contains(request) ||
          _effectiveVoice.toLowerCase().startsWith('ar-') ||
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

/// Bridges the Edge synthesis stream to just_audio's `StreamAudioSource`.
///
/// Chunks are buffered as they arrive; [request] replays the buffer from the
/// requested offset and then waits for more, so the player can start on the
/// first chunk. Every chunk is also accumulated into [allBytes] for caching.
class _EdgeStreamAudioSource extends StreamAudioSource {
  _EdgeStreamAudioSource(this._byteStream);

  final Stream<Uint8List> _byteStream;
  final List<int> _buffer = <int>[];
  final BytesBuilder _allBytes = BytesBuilder(copy: false);
  final List<Completer<void>> _waiters = <Completer<void>>[];
  final Completer<bool> _firstChunk = Completer<bool>();
  final Completer<void> _finished = Completer<void>();

  StreamSubscription<Uint8List>? _subscription;
  bool _isFinished = false;
  Object? _error;

  /// Completes `true` when the first audio chunk arrives, `false` on
  /// error/empty completion.
  Future<bool> get firstChunk => _firstChunk.future;

  /// Completes when the underlying synthesis stream ends or errors.
  Future<void> get finished => _finished.future;

  Uint8List get allBytes => _allBytes.takeBytes();

  void start() {
    _subscription = _byteStream.listen(
      (chunk) {
        _buffer.addAll(chunk);
        _allBytes.add(chunk);
        if (!_firstChunk.isCompleted) _firstChunk.complete(true);
        _wake();
      },
      onError: (Object error) {
        _error = error;
        _finish();
      },
      onDone: _finish,
    );
  }

  void _finish() {
    if (_isFinished) return;
    _isFinished = true;
    if (!_firstChunk.isCompleted) _firstChunk.complete(false);
    if (!_finished.isCompleted) _finished.complete();
    _wake();
  }

  void _wake() {
    for (final waiter in _waiters) {
      if (!waiter.isCompleted) waiter.complete();
    }
    _waiters.clear();
  }

  Future<void> _waitForMore() {
    final completer = Completer<void>();
    _waiters.add(completer);
    return completer.future;
  }

  Future<void> disposeSource() async {
    await _subscription?.cancel();
    _subscription = null;
    _finish();
  }

  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    final from = start ?? 0;
    late StreamController<List<int>> controller;
    var emitted = from;

    Future<void> pump() async {
      while (!controller.isClosed) {
        if (emitted < _buffer.length) {
          var sliceEnd = _buffer.length;
          if (end != null && end < sliceEnd) sliceEnd = end;
          if (sliceEnd > emitted) {
            controller.add(_buffer.sublist(emitted, sliceEnd));
            emitted = sliceEnd;
          }
        }
        if (end != null && emitted >= end) {
          await controller.close();
          return;
        }
        if (_isFinished) {
          if (_error != null) {
            controller.addError(_error!);
          } else {
            await controller.close();
          }
          return;
        }
        await _waitForMore();
      }
    }

    controller = StreamController<List<int>>(onListen: () => unawaited(pump()));
    return StreamAudioResponse(
      rangeRequestsSupported: false,
      sourceLength: null,
      contentLength: null,
      offset: from,
      stream: controller.stream,
      contentType: 'audio/mpeg',
    );
  }
}
