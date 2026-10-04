import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show kDebugMode, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import 'package:anime_waifu/services/wake/wake_confirmation_engine.dart';
import 'package:anime_waifu/utils/app_logger.dart';

// ══════════════════════════════════════════════════════════════════════════════
// WakeWordService — zerotwo.onnx  (LiveKit 3-stage pipeline)
//
// Model spec (from ONNX inspection):
//   Stage 1 — melspectrogram.onnx
//     INPUT  : 'input'      float32, shape [batch, N_audio_samples]
//     OUTPUT : 'output'     float32, shape [batch, 1, n_frames, 32]
//              (32 mel-bins, ~80 ms frame / 10 ms hop at 16 kHz)
//
//   Stage 2 — embedding_model.onnx
//     INPUT  : 'input_1'   float32, shape [batch, 76, 32, 1]
//     OUTPUT : 'conv2d_19' float32, shape [batch, 1, 1, 96]
//
//   Stage 3 — zerotwo.onnx  (the trained classifier)
//     INPUT  : 'embeddings' float32, shape [batch, 16, 96]
//     OUTPUT : 'score'      float32, shape [batch, 1]   (probability 0-1, NO softmax)
//
// Audio timing @ 16 kHz:
//   • 1 mel frame  = 10 ms  (hop = 160 samples)
//   • 1 embedding  covers 76 frames = 760 ms  (stride = 8 frames = 80 ms step)
//   • Classifier window = 16 embeddings = 1.28 s
//   • Each incoming chunk triggers one new embedding -> classifier runs when ring full
//
// Detection thresholds:
//   • Default  : 0.80  (high-confidence — real "Zero Two" scores ~0.99)
//   • Strict mode  : 0.88  (near-zero false positives)
//   • Fast-pass    : 0.92  (single very-confident frame fires immediately)
//   • Confirmation : 2 consecutive frames >= threshold  (2 x 80 ms = 160 ms)
//   • Score range  : 0.0 (definitely not) → 1.0 (certain wake word)
// ══════════════════════════════════════════════════════════════════════════════

typedef WakeWordCallback = void Function(int keywordIndex);

class WakeWordService {
  // ── Singleton ─────────────────────────────────────────────────────────────
  static WakeWordService? _instance;
  factory WakeWordService() => _instance ??= WakeWordService._();
  WakeWordService._();

  // ── Model assets ─────────────────────────────────────────────────────────
  static const String _melAsset   = 'assets/wakeword/melspectrogram.onnx';
  static const String _embedAsset = 'assets/wakeword/embedding_model.onnx';
  static const String _clsAsset   = 'assets/wakeword/zerotwo.onnx';

  // ── ONNX sessions ─────────────────────────────────────────────────────────
  final OnnxRuntime _ort = OnnxRuntime();
  OrtSession? _melSession;
  OrtSession? _embedSession;
  OrtSession? _clsSession;

  // ── Audio channel (native Android AudioRecord @16 kHz) ─────────────────────
  static const EventChannel _audioChannel =
      EventChannel('com.example.anime_waifu/wake_audio');
  StreamSubscription<dynamic>? _audioSub;

  // ── Detection broadcast stream ─────────────────────────────────────────────
  final StreamController<String> _detectionController =
      StreamController<String>.broadcast();

  /// Emits the detected keyword label (e.g. 'zerotwo') on each wake event.
  Stream<String> get onDetected => _detectionController.stream;

  // ── State ─────────────────────────────────────────────────────────────────
  bool _running      = false;
  bool _initialized  = false;
  bool _initializing = false;
  bool _inferenceInFlight = false;
  Timer? _restartTimer;
  WakeWordCallback? _onDetected;

  // ── Audio window ─────────────────────────────────────────────────────────
  static const int _sampleRate = 16000;

  // We feed the mel model a 12800-sample (800 ms) context so it produces >= 80
  // frames. 76 of those are consumed per embed invocation.
  static const int _melWindowSamples = 12800; // 80 mel frames @ 10 ms/frame
  final Float32List _audioWindow = Float32List(_melWindowSamples);
  int _samplesInWindow = 0;

  // ── Embedding ring buffer (16 x 96) ──────────────────────────────────────
  static const int _embeddingWindowSize = 16;
  static const int _embeddingDim = 96;
  final Float32List _embeddingRing =
      Float32List(_embeddingWindowSize * _embeddingDim);
  int _embeddingCount = 0; // 0 -> 16; stays 16 once full
  int _embeddingHead  = 0; // write pointer

  // ── Energy gate ────────────────────────────────────────────────────────────
  double _energyFloor = 0.004;

  // ── Recent audio buffer (2 s STT hand-off window) ─────────────────────────
  static const int _recentAudioCapacity = _sampleRate * 2;
  final Float32List _recentAudioRing = Float32List(_recentAudioCapacity);
  int _recentAudioWriteIndex = 0;
  int _recentAudioCount      = 0;

  // ── Detection thresholds + confirmation engine ────────────────────────────
  // Real "Zero Two" utterances score ~0.99 (verified live, screenshot proof).
  // 0.70 = high-confidence default — sits well above noise, well below real voice.
  // Raise to 0.80 via setStrictMode(true) for near-zero false wakes.
  double _detectionThreshold = 0.70;
  double _fastPassThreshold  = 0.90;
  int    _consecutiveNeeded  = 2;
  Duration _cooldown = const Duration(seconds: 4);
  late WakeConfirmationEngine _engine = _buildEngine();

  WakeConfirmationEngine _buildEngine() => WakeConfirmationEngine(
        threshold:         _detectionThreshold,
        fastPassThreshold: _fastPassThreshold,
        consecutiveNeeded: _consecutiveNeeded,
        cooldown:          _cooldown,
      );

  // ── Compat API ────────────────────────────────────────────────────────────
  static const List<String> _labels = ['zerotwo'];
  List<String> get loadedKeywords => _labels;
  bool get isRunning    => _running;
  bool get isStrictMode => _isStrictMode;
  void configure({String? accessKeyOverride}) {}
  void testTriggerByIndex(int i) => _onDetected?.call(i);

  Float32List getRecentAudio() {
    final result = Float32List(_recentAudioCount);
    if (_recentAudioCount == 0) return result;
    final start =
        (_recentAudioWriteIndex - _recentAudioCount) % _recentAudioCapacity;
    for (int i = 0; i < _recentAudioCount; i++) {
      result[i] = _recentAudioRing[(start + i) % _recentAudioCapacity];
    }
    return result;
  }

  static bool enableDebugLogging = kDebugMode;
  bool _isStrictMode = false;

  // ── Strict / Relaxed mode ──────────────────────────────────────────────────
  void setStrictMode(bool strict) {
    _isStrictMode = strict;
    if (strict) {
      _detectionThreshold = 0.80;   // near-zero false wakes
      _fastPassThreshold  = 0.95;
      _consecutiveNeeded  = 2;
      _cooldown = const Duration(seconds: 5);
      _energyFloor = 0.006;
    } else {
      _detectionThreshold = 0.70;   // default — real "Zero Two" scores ~0.99
      _fastPassThreshold  = 0.90;
      _consecutiveNeeded  = 2;
      _cooldown = const Duration(seconds: 4);
      _energyFloor = 0.004;
    }
    _engine = _buildEngine();
    _log('Thresholds -> ${strict ? 'STRICT' : 'RELAXED'} '
        '(thr=$_detectionThreshold fp=$_fastPassThreshold '
        'consec=$_consecutiveNeeded cooldown=${_cooldown.inSeconds}s '
        'energy=$_energyFloor)');
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  Future<void> init(
    WakeWordCallback onDetected, {
    bool startImmediately = true,
  }) async {
    _onDetected = onDetected;
    if (_initializing || _initialized) {
      _log('init: SKIP (initializing=$_initializing initialized=$_initialized)');
      return;
    }
    _initializing = true;
    try {
      _melSession   = await _ort.createSessionFromAsset(_melAsset);
      _log('melspectrogram.onnx loaded OK');
      _embedSession = await _ort.createSessionFromAsset(_embedAsset);
      _log('embedding_model.onnx loaded OK');
      _clsSession   = await _ort.createSessionFromAsset(_clsAsset);
      _log('zerotwo.onnx loaded OK  (threshold=$_detectionThreshold)');
      _initialized = true;
    } on PlatformException catch (e, st) {
      _initialized = false;
      _log('init FAILED PlatformException: $e');
      AppLogger.error('WakeWord', 'init FAILED PlatformException', e, st);
      rethrow;
    } on FormatException catch (e, st) {
      _initialized = false;
      _log('init FAILED FormatException: $e');
      AppLogger.error('WakeWord', 'init FAILED FormatException', e, st);
      rethrow;
    } catch (e, st) {
      _initialized = false;
      _log('init FAILED: $e');
      AppLogger.error('WakeWord', 'init FAILED', e, st);
      rethrow;
    } finally {
      _initializing = false;
    }
    if (startImmediately && _initialized) await start();
  }

  Future<void> start() async {
    if (_initializing || _running) {
      _log('start: SKIP (initializing=$_initializing running=$_running)');
      return;
    }
    if (!_initialized || _melSession == null ||
        _embedSession == null || _clsSession == null) {
      _log('start: sessions not ready - reinitialising...');
      if (_onDetected != null) await init(_onDetected!);
      return;
    }
    _audioWindow.fillRange(0, _audioWindow.length, 0.0);
    _samplesInWindow = 0;
    _embeddingRing.fillRange(0, _embeddingRing.length, 0.0);
    _embeddingCount = 0;
    _embeddingHead  = 0;
    _inferenceInFlight = false;
    _engine.reset();
    _recentAudioWriteIndex = 0;
    _recentAudioCount      = 0;
    _restartTimer?.cancel();

    await _audioSub?.cancel();
    _audioSub = _audioChannel.receiveBroadcastStream().listen(
          _onAudioChunk,
          onError: (dynamic e) {
            _log('Audio error: $e');
            _running = false;
            _scheduleRestart();
          },
          onDone: () {
            _log('Audio stream ended unexpectedly');
            _running = false;
            _scheduleRestart();
          },
        );
    _running = true;
    _log('STARTED - listening for "Zero Two" '
        '(thr=$_detectionThreshold consec=$_consecutiveNeeded)');
  }

  Future<void> stop() async {
    if (!_running && _audioSub == null) return;
    _running = false;
    _restartTimer?.cancel();
    final sub = _audioSub;
    _audioSub = null;
    await sub?.cancel();
    _engine.reset();
    _inferenceInFlight = false;
    _log('STOPPED');
  }

  Future<void> dispose() async {
    await stop();
    for (final s in [_melSession, _embedSession, _clsSession]) {
      try { await s?.close(); } catch (e, st) {
        if (kDebugMode) AppLogger.debug('Auto', '[WakeWord] session close failed: $e');
        AppLogger.error('WakeWord', 'session close failed', e, st);
      }
    }
    _melSession   = null;
    _embedSession = null;
    _clsSession   = null;
    _initialized  = false;
    _onDetected   = null;
    _instance     = null;
    try { await _detectionController.close(); } catch (e, st) {
      AppLogger.error('WakeWord', 'detection controller close failed', e, st);
    }
  }

  // ── Private: audio ingestion ───────────────────────────────────────────────

  void _scheduleRestart() {
    _restartTimer?.cancel();
    _restartTimer = Timer(const Duration(seconds: 2), () {
      if (!_running && _initialized && _onDetected != null) {
        _log('Auto-restarting...');
        unawaited(start().catchError((Object e, StackTrace st) {
          _log('Restart failed: $e');
          AppLogger.error('WakeWord', 'Restart failed', e, st);
        }));
      }
    });
  }

  void _onAudioChunk(dynamic data) {
    if (!_running || _melSession == null ||
        _embedSession == null || _clsSession == null) return;
    try {
      final Float32List samples;
      if (data is Uint8List) {
        final bd = data.buffer.asByteData(data.offsetInBytes, data.lengthInBytes);
        final n  = data.lengthInBytes ~/ 2;
        samples  = Float32List(n);
        for (int i = 0; i < n; i++) {
          samples[i] = bd.getInt16(i * 2, Endian.little) / 32768.0;
        }
      } else if (data is List) {
        samples = Float32List(data.length);
        for (int i = 0; i < data.length; i++) {
          samples[i] = ((data[i] as num?)?.toDouble() ?? 0.0)
              .clamp(-1.0, 1.0).toDouble();
        }
      } else {
        return;
      }
      if (samples.isEmpty) return;

      _appendRecentAudio(samples);

      // Slide audio window forward.
      final incoming = samples.length;
      if (incoming < _melWindowSamples) {
        final shift = _melWindowSamples - incoming;
        _audioWindow.setRange(0, shift, _audioWindow, incoming);
        _audioWindow.setRange(shift, _melWindowSamples, samples);
      } else {
        _audioWindow.setRange(0, _melWindowSamples, samples,
            incoming - _melWindowSamples);
      }
      _samplesInWindow = math.min(_samplesInWindow + incoming, _melWindowSamples);

      if (_samplesInWindow < _melWindowSamples) return;

      // Energy gate.
      final rms = _computeRms(_audioWindow);
      if (enableDebugLogging) {
        _logV('rms=${rms.toStringAsFixed(5)} embCount=$_embeddingCount');
      }
      if (rms < _energyFloor) { _engine.reset(); return; }

      if (_inferenceInFlight) return;
      _inferenceInFlight = true;
      final copy = Float32List.fromList(_audioWindow);
      // #247: don't swallow inference errors — a crash inside the
      // fire-and-forget future would otherwise pass silently.
      unawaited(
        _processAsync(copy, rms)
            .catchError((Object e, StackTrace st) {
          _log('processAsync error: $e');
          AppLogger.error('WakeWord', 'processAsync error', e, st);
        }),
      );
    } on FormatException catch (e, st) {
      _log('onAudioChunk FormatException: $e');
      AppLogger.error('WakeWord', 'onAudioChunk FormatException', e, st);
    } on PlatformException catch (e, st) {
      _log('onAudioChunk PlatformException: $e');
      AppLogger.error('WakeWord', 'onAudioChunk PlatformException', e, st);
    } catch (e, st) {
      _log('onAudioChunk error: $e');
      AppLogger.error('WakeWord', 'onAudioChunk error', e, st);
    }
  }

  void _appendRecentAudio(Float32List samples) {
    final incoming = samples.length;
    if (incoming >= _recentAudioCapacity) {
      _recentAudioRing.setRange(0, _recentAudioCapacity, samples,
          incoming - _recentAudioCapacity);
      _recentAudioWriteIndex = 0;
      _recentAudioCount = _recentAudioCapacity;
      return;
    }
    final firstPart =
        math.min(incoming, _recentAudioCapacity - _recentAudioWriteIndex);
    _recentAudioRing.setRange(_recentAudioWriteIndex,
        _recentAudioWriteIndex + firstPart, samples);
    final remaining = incoming - firstPart;
    if (remaining > 0) {
      _recentAudioRing.setRange(0, remaining, samples, firstPart);
    }
    _recentAudioWriteIndex =
        (_recentAudioWriteIndex + incoming) % _recentAudioCapacity;
    _recentAudioCount =
        math.min(_recentAudioCapacity, _recentAudioCount + incoming);
  }

  double _computeRms(Float32List audio) {
    double sum = 0;
    for (int i = 0; i < audio.length; i++) sum += audio[i] * audio[i];
    return math.sqrt(sum / audio.length);
  }

  // ── 3-Stage Inference Pipeline ─────────────────────────────────────────────

  Future<void> _processAsync(Float32List audio, double rms) async {
    try {
      if (!_running) return;

      // Stage 1: audio -> mel frames
      final melFlat = await _runMelStage(audio);
      if (melFlat == null) return;

      // Stage 2: mel frames -> 96-dim embedding
      final embedding = await _runEmbedStage(melFlat);
      if (embedding == null) return;

      _pushEmbedding(embedding);

      // Stage 3: 16 embeddings -> score  (only once ring is full)
      if (_embeddingCount < _embeddingWindowSize) return;

      final score = await _runClassifierStage();
      if (score == null) return;

      if (enableDebugLogging) {
        _logV('score=${score.toStringAsFixed(4)} '
            'thr=$_detectionThreshold eng=${_engine.lastReason}');
      }

      _processConfirmation(score);
    } catch (e, st) {
      _log('Process error: $e\n$st');
      AppLogger.error('WakeWord', 'Process error', e, st);
    } finally {
      _inferenceInFlight = false;
    }
  }

  /// Stage 1 - melspectrogram.onnx
  /// Input  : [1, N]             -> raw audio
  /// Output : [1, 1, frames, 32] -> mel frames (flattened)
  Future<Float32List?> _runMelStage(Float32List audio) async {
    OrtValue? input;
    try {
      input = await OrtValue.fromList(audio, [1, audio.length]);
      final outputs = await _melSession!.run({'input': input});
      final out = outputs['output'] ?? outputs.values.first;
      final raw = await out.asList();
      final flat = _flattenToFloat32(raw);
      for (final v in outputs.values) { try { await v.dispose(); } catch (e, st) { AppLogger.error('WakeWord', 'OrtValue dispose failed', e, st); } }
      return flat;
    } on PlatformException catch (e, st) {
      _log('Mel stage PlatformException: $e');
      AppLogger.error('WakeWord', 'Mel stage PlatformException', e, st);
      return null;
    } catch (e, st) {
      _log('Mel stage error: $e');
      AppLogger.error('WakeWord', 'Mel stage error', e, st);
      return null;
    } finally {
      try { await input?.dispose(); } catch (e, st) { AppLogger.error('WakeWord', 'OrtValue input dispose failed', e, st); }
    }
  }

  /// Stage 2 - embedding_model.onnx
  /// Takes last 76 mel frames from melFlat, reshapes to [1, 76, 32, 1].
  /// Output is [1, 1, 1, 96] -> return the 96-dim embedding vector.
  Future<Float32List?> _runEmbedStage(Float32List melFlat) async {
    const int framesNeeded = 76;
    const int bins = 32;
    final int nFrames = melFlat.length ~/ bins;
    if (nFrames < framesNeeded) {
      _logV('Mel produced $nFrames frames < $framesNeeded needed');
      return null;
    }
    final int frameOffset = nFrames - framesNeeded;
    final embedInput = Float32List(framesNeeded * bins);
    for (int f = 0; f < framesNeeded; f++) {
      for (int b = 0; b < bins; b++) {
        embedInput[f * bins + b] = melFlat[(frameOffset + f) * bins + b];
      }
    }
    OrtValue? input;
    try {
      input = await OrtValue.fromList(embedInput, [1, framesNeeded, bins, 1]);
      final outputs = await _embedSession!.run({'input_1': input});
      final out = outputs['conv2d_19'] ?? outputs.values.first;
      final raw = await out.asList();
      final flat = _flattenToFloat32(raw);
      for (final v in outputs.values) { try { await v.dispose(); } catch (e, st) { AppLogger.error('WakeWord', 'OrtValue dispose failed', e, st); } }
      if (flat.length < _embeddingDim) {
        _log('Embed output too short: ${flat.length}');
        return null;
      }
      // Return only the last 96 values (the actual embedding).
      return Float32List.sublistView(flat, flat.length - _embeddingDim);
    } on PlatformException catch (e, st) {
      _log('Embed stage PlatformException: $e');
      AppLogger.error('WakeWord', 'Embed stage PlatformException', e, st);
      return null;
    } catch (e, st) {
      _log('Embed stage error: $e');
      AppLogger.error('WakeWord', 'Embed stage error', e, st);
      return null;
    } finally {
      try { await input?.dispose(); } catch (e, st) { AppLogger.error('WakeWord', 'OrtValue input dispose failed', e, st); }
    }
  }

  /// Push a 96-dim embedding into the ring buffer (oldest entry overwritten).
  void _pushEmbedding(Float32List embedding) {
    final offset = _embeddingHead * _embeddingDim;
    _embeddingRing.setRange(offset, offset + _embeddingDim, embedding);
    _embeddingHead = (_embeddingHead + 1) % _embeddingWindowSize;
    if (_embeddingCount < _embeddingWindowSize) _embeddingCount++;
  }

  /// Build ordered [16, 96] window from ring buffer (oldest -> newest).
  Float32List _buildEmbeddingWindow() {
    final out = Float32List(_embeddingWindowSize * _embeddingDim);
    final oldest = _embeddingHead; // head = oldest when ring is full
    for (int i = 0; i < _embeddingWindowSize; i++) {
      final src = ((oldest + i) % _embeddingWindowSize) * _embeddingDim;
      final dst = i * _embeddingDim;
      out.setRange(dst, dst + _embeddingDim, _embeddingRing, src);
    }
    return out;
  }

  /// Stage 3 - zerotwo.onnx
  /// Input  : [1, 16, 96] -> embedding window
  /// Output : [1, 1]      -> wake score (0-1, direct probability)
  Future<double?> _runClassifierStage() async {
    final window = _buildEmbeddingWindow();
    OrtValue? input;
    try {
      input = await OrtValue.fromList(
          window, [1, _embeddingWindowSize, _embeddingDim]);
      final outputs = await _clsSession!.run({'embeddings': input});
      final out = outputs['score'] ?? outputs.values.first;
      final raw = await out.asList();
      final flat = _flattenToFloat32(raw);
      for (final v in outputs.values) { try { await v.dispose(); } catch (e, st) { AppLogger.error('WakeWord', 'OrtValue dispose failed', e, st); } }
      if (flat.isEmpty) return null;
      return flat[0].toDouble().clamp(0.0, 1.0);
    } on PlatformException catch (e, st) {
      _log('Classifier stage PlatformException: $e');
      AppLogger.error('WakeWord', 'Classifier stage PlatformException', e, st);
      return null;
    } catch (e, st) {
      _log('Classifier stage error: $e');
      AppLogger.error('WakeWord', 'Classifier stage error', e, st);
      return null;
    } finally {
      try { await input?.dispose(); } catch (e, st) { AppLogger.error('WakeWord', 'OrtValue input dispose failed', e, st); }
    }
  }

  void _processConfirmation(double score) {
    if (_engine.process(score)) {
      _log('Wake word DETECTED '
          '(score=${score.toStringAsFixed(4)} reason=${_engine.lastReason})');
      _fire();
    }
  }

  void _fire() {
    if (!_running || _onDetected == null) return;
    _log('Wake word DETECTED - firing callback');
    final label = _labels.isNotEmpty ? _labels[0] : 'zerotwo';
    if (!_detectionController.isClosed) _detectionController.add(label);
    try {
      _onDetected!(0);
    } catch (e, st) {
      if (kDebugMode) AppLogger.debug('Auto', '[WakeWord] onDetected callback failed: $e');
      AppLogger.error('WakeWord', 'onDetected callback failed', e, st);
    }
  }

  // ── Utilities ─────────────────────────────────────────────────────────────

  /// Recursively flatten a nested list from ONNX runtime into Float32List.
  static Float32List _flattenToFloat32(List<dynamic> raw) {
    final values = <double>[];
    void walk(dynamic v) {
      if (v is List) {
        for (final e in v) walk(e);
      } else if (v is num) {
        values.add(v.toDouble());
      }
    }
    walk(raw);
    final out = Float32List(values.length);
    for (int i = 0; i < values.length; i++) out[i] = values[i];
    return out;
  }

  // ── Logging ────────────────────────────────────────────────────────────────
  void _log(String msg)  => AppLogger.debug('Auto', '[WakeWord] $msg');
  void _logV(String msg) { if (enableDebugLogging) AppLogger.debug('Auto', '[WakeWord] $msg'); }

  // ── Test-only facades ──────────────────────────────────────────────────────

  @visibleForTesting
  static Float32List flattenForTest(List<dynamic> raw) => _flattenToFloat32(raw);

  @visibleForTesting
  bool testProcessProbability(double prob) => _engine.process(prob);

  @visibleForTesting
  void setTestCallback(WakeWordCallback cb) {
    _onDetected = cb;
    _initialized = true;
  }

  @visibleForTesting
  int get testFireCount => _engine.fireCount;
}
