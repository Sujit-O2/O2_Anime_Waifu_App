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

/// Minimal contract required by [TtsSentenceQueue] so tests can drive the
/// continuous speech loop with a deterministic fake without platform plugins.
abstract interface class TtsSpeechDriver {
  double get speed;
  set speed(double value);
  bool get isPaused;
  bool get isSpeaking;
  String get effectiveVoice;

  void configure({String? voiceOverride});
  Future<void> speakAndWait(String text, {Duration? timeout});
  Future<bool> pause();
  Future<void> resume();
  Future<void> stop();
}

@lazySingleton
class TtsService with WidgetsBindingObserver implements TtsSpeechDriver {
  // Pre-compiled RegExp to strip markdown asterisk emphasis on every speak() call (C10/G7).
  static final _reMarkdownAsterisks = RegExp(r'\*.*?\*');
  static final _reFencedCode = RegExp(r'```[\s\S]*?```|~~~[\s\S]*?~~~');
  static final _reMarkdownSymbols = RegExp(r'[`#*_~]+');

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
  StreamSubscription<PlaybackEvent>? _playerEventSub;
  double _speedMultiplier = 1.0;

  /// Cute anime voice mode (pitch 1.35x + rate 0.50 for sweet waifu timbre).
  bool cuteVoiceMode = true;

  /// Prefer instant on-device cute voice instead of waiting for cloud Groq TTS.
  bool preferLocalCuteVoice = false;

  /// Starts Edge speech as soon as the first MP3 chunk arrives.
  /// Set true only as a fallback for players that cannot handle streaming.
  bool preferBufferedEdgePlayback = false;

  @override
  double get speed => _speedMultiplier;

  /// Set playback speed multiplier (0.5 - 3.0). Raised beyond 2.0 for
  /// screen-reader users who want faster narration (G4).
  @override
  set speed(double v) {
    final next = v.clamp(0.5, 3.0).toDouble();
    if (_speedMultiplier == next) return;
    _speedMultiplier = next;
    if (_playerSessionId != 0 && !_disposed) {
      unawaited(
        _player.setSpeed(next).catchError((Object e, StackTrace st) {
          AppLogger.debug('TTS', 'Live setSpeed failed: $e', e, st);
        }),
      );
    }
  }

  VoidCallback? onStart;
  VoidCallback? onComplete;
  VoidCallback? onPause;
  VoidCallback? onResume;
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
  bool _playerPlaybackStarted = false;
  bool _isPaused = false;
  bool _disposed = false;
  bool _observerRegistered = false;
  String _activeUtteranceText = '';
  DateTime? _playbackStartedAt;
  Duration _elapsedBeforePause = Duration.zero;
  _EdgeStreamAudioSource? _activeStreamSource;
  Timer? _completionGuard;
  final Map<int, Completer<void>> _sessionCompleters = <int, Completer<void>>{};
  Future<void> _engineLock = Future<void>.value();
  bool _fallbackVoiceConfigured = false;
  String _fallbackVoiceSignature = '';

  static const Duration _edgeRequestTimeout = Duration(seconds: 20);
  static const Duration _edgeSpeakTimeout = Duration(seconds: 6);

  @override
  bool get isPaused => _isPaused;

  @override
  bool get isSpeaking => _activeSessionId != 0 && !_isPaused;

  @override
  String get effectiveVoice => _effectiveVoice;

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
    final client = FlutterEdgeTts(
      voice: voice,
      outputFormat: EdgeTtsOutputFormat.audio24Khz96KbitrateMonoMp3,
    );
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

  @override
  void configure({String? voiceOverride}) {
    if (voiceOverride != null) {
      _voiceOverride = voiceOverride.trim();
    }
  }

  TtsService() {
    _playerCompleteSub = _player.playerStateStream.listen(
      (state) {
        final sessionId = _playerSessionId;
        if (sessionId == 0 || sessionId != _activeSessionId) return;
        if (state.playing ||
            state.processingState == ProcessingState.ready ||
            state.processingState == ProcessingState.buffering) {
          _playerPlaybackStarted = true;
        }
        if (state.processingState == ProcessingState.completed &&
            _playerPlaybackStarted) {
          _notifyComplete(sessionId);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.warn('TTS', 'AudioPlayer state stream error: $error');
        AppLogger.debug('TTS', 'AudioPlayer state stream error', error, stackTrace);
        _notifyComplete(_playerSessionId);
      },
    );
    _playerEventSub = _player.playbackEventStream.listen(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.warn('TTS', 'AudioPlayer playback error: $error');
        AppLogger.debug('TTS', 'AudioPlayer playback error', error, stackTrace);
        _notifyComplete(_playerSessionId);
      },
    );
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
    try {
      WidgetsBinding.instance.addObserver(this);
      _observerRegistered = true;
    } catch (_) {
      // Pure Dart unit test without WidgetsBinding.
    }

    _flutterTts.awaitSpeakCompletion(true);
    _flutterTts.setCompletionHandler(() {
      _notifyComplete(_fallbackSessionId);
    });
    _flutterTts.setCancelHandler(() {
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

  Future<T> _withEngineLock<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _engineLock = _engineLock.then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(stop());
    }
  }

  void _completeSessionWaiters(int sessionId) {
    if (sessionId == 0) return;
    final completer = _sessionCompleters.remove(sessionId);
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  void _notifyComplete(int sessionId) {
    if (sessionId == 0 || sessionId != _activeSessionId) return;
    _completionGuard?.cancel();
    _completionGuard = null;
    _activeSessionId = 0;
    _playerSessionId = 0;
    _fallbackSessionId = 0;
    _playerPlaybackStarted = false;
    _isPaused = false;
    _activeUtteranceText = '';
    _playbackStartedAt = null;
    _elapsedBeforePause = Duration.zero;
    final streamSource = _activeStreamSource;
    _activeStreamSource = null;
    if (streamSource != null) {
      unawaited(streamSource.disposeSource());
    }
    lastSpeechEndedAt = DateTime.now();
    _completeSessionWaiters(sessionId);
    onComplete?.call();
  }

  Duration _estimateGuardDuration(String text) {
    final speed = _speedMultiplier <= 0 ? 1.0 : _speedMultiplier;
    final estimatedSeconds = (text.length / (11.0 * speed)).ceil();
    final boundedSeconds = (estimatedSeconds + 12).clamp(15, 180);
    return Duration(seconds: boundedSeconds);
  }

  void _startCompletionGuard(int sessionId, String text, {Duration? remaining}) {
    _completionGuard?.cancel();
    if (_isPaused || sessionId == 0 || sessionId != _activeSessionId) return;
    _playbackStartedAt = DateTime.now();
    final budget = remaining ?? _estimateGuardDuration(text);
    final safeBudget = budget < const Duration(seconds: 4)
        ? const Duration(seconds: 4)
        : budget;
    _completionGuard = Timer(
      safeBudget,
      () => _notifyComplete(sessionId),
    );
  }

  static String _sanitizeSpeechInput(String text) {
    return text
        .replaceAll(_reFencedCode, ' ')
        .replaceAll(_reMarkdownAsterisks, ' ')
        .replaceAll(_reMarkdownSymbols, ' ')
        .replaceAll(_reEmoji, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Synthesises [text] with the selected Microsoft Edge neural voice.
  ///
  /// Returns MP3 bytes from Edge. Playback stages them as an `.mp3` file so the
  /// platform decoder selects the right format and plays the utterance once.
  Future<Uint8List?> _fetchEdgeAudio(String text) async {
    final voice = _effectiveVoice;
    try {
      final client = await _edgeClient();
      // Keep synthesis rate at 1.0 and apply _speedMultiplier on AudioPlayer so
      // cached audio remains speed-agnostic and speed is never double-applied.
      final result = await client.synthesize(
        text,
        prosody: const EdgeTtsProsody(rate: '1.0', pitch: '+0Hz', volume: '100'),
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

  /// Plays an audio source on the persistent [_player] inside [_engineLock].
  Future<bool> _playOnPlayer({
    required int sessionId,
    required String text,
    required Future<void> Function() loadSource,
    _EdgeStreamAudioSource? streamSource,
  }) {
    return _withEngineLock<bool>(() async {
      if (_disposed || sessionId == 0 || sessionId != _activeSessionId) {
        await streamSource?.disposeSource();
        return false;
      }

      _playerSessionId = 0;
      _fallbackSessionId = 0;
      _playerPlaybackStarted = false;

      if (_player.processingState != ProcessingState.idle) {
        try {
          await _player.stop();
          await Future<void>.delayed(const Duration(milliseconds: 30));
        } catch (e, st) {
          AppLogger.debug('TTS', 'Player stop before source swap: $e', e, st);
        }
      }

      if (_disposed || sessionId != _activeSessionId) {
        await streamSource?.disposeSource();
        return false;
      }

      await _player.setSpeed(_speedMultiplier);
      await loadSource();

      if (_disposed || sessionId != _activeSessionId) {
        await streamSource?.disposeSource();
        return false;
      }

      _activeStreamSource = streamSource;
      _playerSessionId = sessionId;
      _activeUtteranceText = text;
      _elapsedBeforePause = Duration.zero;

      if (!_isPaused) {
        _startCompletionGuard(sessionId, text);
        unawaited(
          _player.play().catchError((Object e, StackTrace st) {
            AppLogger.warn('TTS', 'AudioPlayer play error: $e');
            AppLogger.debug('TTS', 'AudioPlayer play error', e, st);
            _notifyComplete(sessionId);
          }),
        );
      }
      return true;
    });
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
      if (_disposed || sessionId != _activeSessionId) return false;
      final byteStream = client
          .synthesizeStream(
            text,
            prosody: const EdgeTtsProsody(
              rate: '1.0',
              pitch: '+0Hz',
              volume: '100',
            ),
          )
          .where((event) => event is EdgeTtsAudioChunkEvent)
          .map((event) => (event as EdgeTtsAudioChunkEvent).chunk);
      source = _EdgeStreamAudioSource(byteStream);
      source.start();

      // Wait for the first audio chunk BEFORE touching _player so timeouts or
      // empty streams fall back immediately with zero player churn.
      final gotData = await source.firstChunk.timeout(
        _edgeSpeakTimeout,
        onTimeout: () => false,
      );
      if (!gotData || _disposed || sessionId != _activeSessionId) {
        await source.disposeSource();
        return false;
      }
      AppLogger.debug(
        'TTS',
        'Edge stream first audio in ${stopwatch.elapsedMilliseconds}ms ($voice)',
      );
      onSpeechAmplitudeEnvelope?.call(
        WavAmplitudeAnalyzer.synthesizeSpeechEnvelope(text),
      );
      final ready = await _playOnPlayer(
        sessionId: sessionId,
        text: text,
        streamSource: source,
        loadSource: () => _player.setAudioSource(source!),
      );
      if (!ready) return false;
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

  /// Synthesise [text] to an MP3 file and return it without playing it.
  ///
  /// Shares the exact pipeline `speak()` uses — TTS cache lookup, Edge
  /// synthesis, then cache store / temp-file stage — so a voice note and a
  /// spoken reply for the same line are byte-identical. Returns `null` when
  /// synthesis is impossible (network failure, empty text; the caller decides
  /// whether to fall back to device TTS). The returned file may live in the
  /// TTS cache or the system temp dir; callers that need a durable copy must
  /// copy it themselves (see `VoiceNoteService`).
  Future<File?> synthesizeToFile(String text) async {
    final cleanText = _sanitizeSpeechInput(text);
    if (cleanText.isEmpty) return null;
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
      staged ??= await _writeTempMp3(audioBytes);
      return staged;
    } catch (e, st) {
      AppLogger.error('TTS', 'synthesizeToFile error', e, st);
      return null;
    }
  }

  /// Speak [text] and wait until audio fully finishes (or [timeout] elapses).
  ///
  /// Unlike [speak] — which returns as soon as streaming begins — this method
  /// completes only when the session finishes, fails, or is stopped, without
  /// overwriting [onComplete].
  @override
  Future<void> speakAndWait(
    String text, {
    Duration? timeout,
  }) async {
    final session = await _startSpeakSession(text);
    if (session == null) return;
    if (timeout != null) {
      await session.future.timeout(
        timeout,
        onTimeout: () {
          if (_activeSessionId == session.id) {
            _notifyComplete(session.id);
          }
        },
      );
      return;
    }
    await session.future;
  }

  /// Speak text (API call + play)
  Future<void> speak(String text) async {
    await _startSpeakSession(text);
  }

  Future<({int id, Future<void> future})?> _startSpeakSession(String text) async {
    if (_disposed) return null;
    final cleanText = _sanitizeSpeechInput(text);
    if (cleanText.isEmpty) {
      AppLogger.warn('TTS', 'Empty text provided');
      return null;
    }

    if (kDebugMode) {
      AppLogger.debug(
        'TTS',
        'Starting speech: "${cleanText.substring(0, cleanText.length > 50 ? 50 : cleanText.length)}..."',
      );
    }

    final completer = Completer<void>();
    final sessionId = await _withEngineLock<int>(() async {
      if (_disposed) return 0;
      await _stopActiveEnginesLocked(fireComplete: false);
      final nextId = ++_sessionCounter;
      _activeSessionId = nextId;
      _isPaused = false;
      _activeUtteranceText = cleanText;
      _elapsedBeforePause = Duration.zero;
      lastSpokenText = cleanText;
      _sessionCompleters[nextId] = completer;
      return nextId;
    });

    if (sessionId == 0) {
      if (!completer.isCompleted) completer.complete();
      return null;
    }

    onSpeechText?.call(cleanText);
    onStart?.call();

    unawaited(_driveSpeechSession(cleanText, sessionId));
    return (id: sessionId, future: completer.future);
  }

  Future<void> _driveSpeechSession(String cleanText, int sessionId) async {
    try {
      if (_disposed || _activeSessionId != sessionId) return;

      if (preferLocalCuteVoice) {
        await _speakWithFallbackTts(cleanText, sessionId);
        return;
      }

      // L16: a repeat of a line we have already synthesised is a file read, not
      // a round trip to Edge. The key includes voice + model so switching voice
      // never plays the wrong timbre.
      final cache = await _audioCache();
      if (_disposed || _activeSessionId != sessionId) return;
      final cacheKey = cache == null
          ? null
          : TtsAudioCache.keyFor(
              text: cleanText,
              voice: _effectiveVoice,
              model: _effectiveModel,
            );
      if (cache != null && cacheKey != null) {
        final hit = await cache.read(cacheKey);
        if (_disposed || _activeSessionId != sessionId) return;
        if (hit != null) {
          AppLogger.debug('TTS', 'TTS cache hit for ${hit.path}');
          await _playCachedAudio(hit, cleanText, sessionId);
          return;
        }
      }

      // Stream Edge audio so playback starts on the first chunk instead of
      // waiting for the full synthesis. Falls through to the buffered path
      // (then device TTS) if streaming never produces audio.
      if (!preferBufferedEdgePlayback &&
          await _trySpeakWithEdgeStream(
            cleanText,
            sessionId,
            cache: cache,
            cacheKey: cacheKey,
          )) {
        return;
      }
      if (_disposed || _activeSessionId != sessionId) return;

      final audioBytes = await _synthesizeCloudAudio(
        cleanText,
        timeout: _edgeRequestTimeout,
      );
      if (_disposed || _activeSessionId != sessionId) return;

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

      // L16: persist the freshly synthesised MP3 so the next identical line is
      // served from disk. If the write fails we simply keep the temp file.
      File? staged;
      if (cache != null && cacheKey != null) {
        staged = await cache.store(cacheKey, audioBytes);
      }
      // G1: stage the audio on disk and play via file path so we do not hold
      // the entire decoded payload in memory as BytesSource.
      staged ??= await _writeTempMp3(audioBytes);
      if (_disposed || _activeSessionId != sessionId) return;

      await _playOnPlayer(
        sessionId: sessionId,
        text: cleanText,
        loadSource: () => _player.setFilePath(staged!.path),
      );
      if (cache == null || cacheKey == null) {
        // Best-effort cleanup of stale temp MP3 files (cached files are pruned
        // by the cache's own LRU instead).
        unawaited(_sweepTempAudio());
      }
    } on PlatformException catch (e, st) {
      AppLogger.error('TTS', 'speak PlatformException', e, st);
      await _speakWithFallbackTts(cleanText, sessionId);
    } catch (e, st) {
      AppLogger.error('TTS', 'speak error', e, st);
      await _speakWithFallbackTts(cleanText, sessionId);
    }
  }

  /// L16 — play an MP3 served straight from the on-disk TTS cache.
  ///
  /// A cached entry that the player rejects (truncated file, decoder change) is
  /// deleted so the next attempt re-synthesises, and the current attempt degrades
  /// to the device-TTS path with [text] — never an unhandled exception in the
  /// chat page.
  Future<void> _playCachedAudio(File file, String text, int sessionId) async {
    try {
      final amplitudeEnvelope = _envelopeFor(await file.readAsBytes(), text);
      if (_disposed || _activeSessionId != sessionId) return;
      onSpeechAmplitudeEnvelope?.call(amplitudeEnvelope);
      await _playOnPlayer(
        sessionId: sessionId,
        text: text,
        loadSource: () => _player.setFilePath(file.path),
      );
    } on PlatformException catch (e, st) {
      AppLogger.error('TTS', 'Cached playback PlatformException', e, st);
      await _dropCachedAudio(file);
      await _speakWithFallbackTts(text, sessionId);
    } catch (e, st) {
      AppLogger.error('TTS', 'Cached playback error', e, st);
      await _dropCachedAudio(file);
      await _speakWithFallbackTts(text, sessionId);
    }
  }

  /// Best-effort eviction of an entry the player could not use.
  Future<void> _dropCachedAudio(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (e, st) {
      AppLogger.debug('TTS', 'Could not evict bad cache entry: $e', e, st);
    }
  }

  Future<void> _speakWithFallbackTts(String text, int sessionId) async {
    if (_disposed || _activeSessionId != sessionId) return;
    try {
      final syntheticEnvelope = WavAmplitudeAnalyzer.synthesizeSpeechEnvelope(
        text,
      );
      onSpeechAmplitudeEnvelope?.call(syntheticEnvelope);
      final ready = await _withEngineLock<bool>(() async {
        if (_disposed || _activeSessionId != sessionId) return false;
        _fallbackSessionId = sessionId;
        _playerSessionId = 0;
        _playerPlaybackStarted = false;
        if (_player.processingState != ProcessingState.idle) {
          try {
            await _player.stop();
          } catch (_) {
            // best-effort: failure is non-critical
          }
        }
        await _flutterTts.stop();
        await _configureFallbackVoice();
        final pitch = cuteVoiceMode ? 1.35 : 1.03;
        final baseRate = cuteVoiceMode ? 0.50 : 0.46;
        final rate = (baseRate * _speedMultiplier).clamp(0.1, 1.0).toDouble();
        await _flutterTts.setPitch(pitch);
        await _flutterTts.setSpeechRate(rate);
        await _flutterTts.setVolume(1.0);
        if (_disposed || _activeSessionId != sessionId) return false;
        _startCompletionGuard(sessionId, text);
        return true;
      });
      if (!ready) return;

      final result = await _flutterTts.speak(text);
      if (result != 1) {
        AppLogger.debug('TTS', 'Fallback speak returned: $result');
        _notifyComplete(sessionId);
      } else if (_activeSessionId == sessionId) {
        // awaitSpeakCompletion(true) returns once speech ends on platforms
        // where completion callback lags or is omitted.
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

  /// Pause active playback. Returns `true` when audio can resume in place, or
  /// `false` if the underlying engine had to stop and the caller should replay.
  @override
  Future<bool> pause() {
    return _withEngineLock<bool>(() async {
      if (_disposed || _activeSessionId == 0) return false;
      if (_isPaused) return _playerSessionId != 0;

      _completionGuard?.cancel();
      _completionGuard = null;
      if (_playbackStartedAt != null) {
        _elapsedBeforePause += DateTime.now().difference(_playbackStartedAt!);
        _playbackStartedAt = null;
      }

      if (_playerSessionId != 0) {
        try {
          await _player.pause();
          _isPaused = true;
          onPause?.call();
          return true;
        } catch (e, st) {
          AppLogger.warn('TTS', 'AudioPlayer pause failed: $e');
          AppLogger.debug('TTS', 'AudioPlayer pause failed', e, st);
        }
      }

      // Fallback FlutterTts cannot reliably resume mid-utterance; stop cleanly
      // and return false so the queue can replay this sentence on resume.
      await _stopActiveEnginesLocked(fireComplete: true);
      _isPaused = true;
      onPause?.call();
      return false;
    });
  }

  /// Resume paused playback.
  @override
  Future<void> resume() {
    return _withEngineLock<void>(() async {
      if (_disposed || !_isPaused) return;
      _isPaused = false;
      final sessionId = _activeSessionId;
      if (sessionId == 0) return;

      if (_playerSessionId != 0) {
        await _player.setSpeed(_speedMultiplier);
        final remaining =
            _estimateGuardDuration(_activeUtteranceText) - _elapsedBeforePause;
        _startCompletionGuard(
          sessionId,
          _activeUtteranceText,
          remaining: remaining,
        );
        unawaited(
          _player.play().catchError((Object e, StackTrace st) {
            AppLogger.warn('TTS', 'AudioPlayer resume error: $e');
            AppLogger.debug('TTS', 'AudioPlayer resume error', e, st);
            _notifyComplete(sessionId);
          }),
        );
        onResume?.call();
      }
    });
  }

  Future<void> _stopActiveEnginesLocked({required bool fireComplete}) async {
    final previous = _activeSessionId;
    _completionGuard?.cancel();
    _completionGuard = null;
    _activeSessionId = 0;
    _playerSessionId = 0;
    _fallbackSessionId = 0;
    _playerPlaybackStarted = false;
    _isPaused = false;
    _activeUtteranceText = '';
    _playbackStartedAt = null;
    _elapsedBeforePause = Duration.zero;
    onSpeechAmplitudeEnvelope?.call(const []);

    final streamSource = _activeStreamSource;
    _activeStreamSource = null;
    if (streamSource != null) {
      await streamSource.disposeSource();
    }

    try {
      if (_player.processingState != ProcessingState.idle) {
        await _player.stop();
      }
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

    final pendingIds = _sessionCompleters.keys.toList(growable: false);
    for (final id in pendingIds) {
      _completeSessionWaiters(id);
    }

    if (fireComplete && previous != 0) {
      onComplete?.call();
    }
  }

  /// Stop all audio playback and cleanup
  @override
  Future<void> stop() {
    ++_sessionCounter;
    return _withEngineLock<void>(
      () => _stopActiveEnginesLocked(fireComplete: true),
    );
  }

  Future<void> dispose() async {
    _disposed = true;
    await stop();
    onStart = null;
    onComplete = null;
    onPause = null;
    onResume = null;
    onSpeechText = null;
    onSpeechProgress = null;
    onSpeechAmplitudeEnvelope = null;
    await _playerPositionSub?.cancel();
    await _playerEventSub?.cancel();
    await _playerCompleteSub?.cancel();
    _playerPositionSub = null;
    _playerEventSub = null;
    _playerCompleteSub = null;
    _completionGuard?.cancel();
    _completionGuard = null;
    _activeSessionId = 0;
    if (_observerRegistered) {
      try {
        WidgetsBinding.instance.removeObserver(this);
      } catch (_) {
        // Pure Dart test cleanup.
      }
      _observerRegistered = false;
    }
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

  /// G1: stage Edge's MP3 bytes with the correct extension for playback.
  Future<File> _writeTempMp3(Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/tts_${DateTime.now().millisecondsSinceEpoch}.mp3',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Remove temp MP3s older than 10 minutes so we do not leak files.
  Future<void> _sweepTempAudio() async {
    try {
      final dir = await getTemporaryDirectory();
      final cutoff = DateTime.now().subtract(const Duration(minutes: 10));
      for (final entity in dir.listSync()) {
        if (entity is File &&
            (entity.path.endsWith('.mp3') || entity.path.endsWith('.wav')) &&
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
  bool _requestStarted = false;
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
    if (_requestStarted) {
      // This live source cannot seek. Replaying its buffer on a second player
      // request restarts the same Edge utterance from byte zero, which sounds
      // like the final sentence is looping. just_audio is told below that
      // ranges are unsupported, so subsequent requests should not be needed.
      AppLogger.warn('TTS', 'Ignoring repeated request for live Edge audio');
      return StreamAudioResponse(
        rangeRequestsSupported: false,
        sourceLength: null,
        contentLength: 0,
        offset: null,
        stream: const Stream<List<int>>.empty(),
        contentType: 'audio/mpeg',
      );
    }
    _requestStarted = true;

    final from = start ?? 0;
    late StreamController<List<int>> controller;
    var emitted = from;
    var cancelled = false;

    Future<void> pump() async {
      while (!cancelled && !controller.isClosed) {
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

    controller = StreamController<List<int>>(
      onListen: () => unawaited(pump()),
      onCancel: () {
        cancelled = true;
        _wake();
      },
    );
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
