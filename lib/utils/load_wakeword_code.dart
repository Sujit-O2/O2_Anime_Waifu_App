import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import 'package:anime_waifu/services/wake/wake_confirmation_engine.dart';

// ══════════════════════════════════════════════════════════════════════════════
// WakeWordService — zerotwo_livekit.onnx
//
// Model spec (confirmed by ONNX runtime inspection):
//   INPUT  : 'melspectrogram'  float32, shape [1, 3, 80, 100]
//     channel 0 = mel-spectrogram (dB), 80 mel bins, 100 frames
//     channel 1 = delta  (1st derivative, Savitzky-Golay, width=9)
//     channel 2 = delta-delta (2nd derivative, Savitzky-Golay, width=9)
//   OUTPUT : 'logits'  float32, shape [1, 2]   (0=neg / 1=wake "Zerotwo")
//
// Feature pipeline (MUST match training notebook — librosa 0.11):
//   • 16 kHz mono audio, padded/trimmed to exactly 1.0 s (16 000 samples)
//   • librosa.melspectrogram: n_fft=512, hop=160, win_length=400,
//     n_mels=80, fmin=0, fmax=8000, periodic Hann, center=True ZERO-pad
//   • Slaney mel scale with logstep = 27/ln(2) ≈ 38.96 (librosa Slaney) and
//     continuous-frequency ramps (librosa.filters.mel math)
//   • Power → dB: 10*log10((S + 1e-9) / max(S)), top_db=80  (power_to_db
//     in librosa ≥0.11 does NOT square its input)
//   • delta / delta-delta via scipy.signal.savgol_filter(width=9, deriv=order,
//     mode='interp') — edges = polyfit through the first/last 9 frames
//   • PER-CHANNEL normalisation: (c - c.mean()) / (c.std() + 1e-9) over ALL
//     101 frames, then keep the first 100 → (1, 3, 80, 100) float32
//   • wakeProb = softmax(logits)[1]
//
// Detection thresholds (training recommended):
//   • Detection threshold: 0.55
//   • Confirmation: 3 consecutive detections above threshold
//   • Sliding window step: 0.5 s (5 chunks of 100 ms)
// ══════════════════════════════════════════════════════════════════════════════

typedef WakeWordCallback = void Function(int keywordIndex);

class WakeWordService {
  // ── Singleton ─────────────────────────────────────────────────────────────
  static WakeWordService? _instance;
  factory WakeWordService() => _instance ??= WakeWordService._();
  WakeWordService._();

  // ── Model asset ──────────────────────────────────────────────────────────
  static const String _modelAsset = 'assets/wakeword/zerotwo_livekit.onnx';

  // ── ONNX session ─────────────────────────────────────────────────────────
  final OnnxRuntime _ort = OnnxRuntime();
  OrtSession? _session;

  // ── Audio channel (native Android AudioRecord @16 kHz, 100 ms chunks) ────
  static const EventChannel _audioChannel =
      EventChannel('com.example.anime_waifu/wake_audio');
  StreamSubscription<dynamic>? _audioSub;

  // ── Detection broadcast stream (string label, for UI listeners) ───────────
  final StreamController<String> _detectionController =
      StreamController<String>.broadcast();

  /// Emits the detected keyword label (e.g. 'zerotwo') each time the wake
  /// word fires. Subscribe via [WakeWordService().onDetected.listen(…)].
  Stream<String> get onDetected => _detectionController.stream;

  // ── State ─────────────────────────────────────────────────────────────────
  bool _running = false;
  bool _initialized = false;
  bool _initializing = false;
  bool _inferenceInFlight = false;
  Timer? _restartTimer;
  WakeWordCallback? _onDetected;

  // ── Sliding audio window ──────────────────────────────────────────────────
  /// 1.0 s = 16 000 samples @ 16 kHz  (matches training DURATION_SEC=1.0)
  static const int _sampleRate = 16000;
  static const int _windowSamples = 16000;
  final Float32List _audioWindow = Float32List(_windowSamples);
  int _chunksReceived = 0;
  int _chunksSinceLastInference = 0;
  static const int _warmupChunks = 10;   // first second to fill a full window
  static const int _inferenceStrideChunks = 5; // 0.5 s step (5 × 100 ms)

  // ── Mel / model dims ─────────────────────────────────────────────────────
  static const int _nMels = 80;
  static const int _targetFrames = 100; // 1.0 s @ 100 frames / sec

  // ── Detection thresholds + confirmation engine ───────────────────────────
  // Relaxed defaults match the training recommended settings (0.55 / 3 consecutive).
  double _detectionThreshold = 0.55;
  double _fastPassThreshold = 0.92;
  int _consecutiveNeeded = 3;
  Duration _cooldown = const Duration(seconds: 4);
  late WakeConfirmationEngine _engine = _buildEngine();

  WakeConfirmationEngine _buildEngine() => WakeConfirmationEngine(
        threshold: _detectionThreshold,
        fastPassThreshold: _fastPassThreshold,
        consecutiveNeeded: _consecutiveNeeded,
        cooldown: _cooldown,
      );

  // ── Energy gate ────────────────────────────────────────────────────────────
  double _energyFloor = 0.004;

  // ── Recent audio buffer (2 s window for STT hand-off) ─────────────────────
  static const int _recentAudioCapacity = _sampleRate * 2;
  final Float32List _recentAudioRing = Float32List(_recentAudioCapacity);
  int _recentAudioWriteIndex = 0;
  int _recentAudioCount = 0;

  // ── Compat API ────────────────────────────────────────────────────────────
  static const List<String> _labels = ['zerotwo'];
  List<String> get loadedKeywords => _labels;
  bool get isRunning => _running;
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

  // ── Strict / Relaxed mode ─────────────────────────────────────────────────
  /// Adjusts detection thresholds. Call before start() or while running.
  /// [strict] = true  → fewer false positives (higher thresholds, longer cooldown)
  /// [strict] = false → training defaults (0.55 / 3 consecutive)
  void setStrictMode(bool strict) {
    _isStrictMode = strict;
    if (strict) {
      _detectionThreshold = 0.60;
      _fastPassThreshold = 0.95;
      _consecutiveNeeded = 3;
      _cooldown = const Duration(seconds: 5);
      _energyFloor = 0.006;
    } else {
      _detectionThreshold = 0.55;
      _fastPassThreshold = 0.92;
      _consecutiveNeeded = 3;
      _cooldown = const Duration(seconds: 4);
      _energyFloor = 0.004;
    }
    _engine = _buildEngine();
    _log('Thresholds updated → ${strict ? 'STRICT' : 'RELAXED'} '
        '(threshold=$_detectionThreshold fastPass=$_fastPassThreshold '
        'consecutive=$_consecutiveNeeded cooldown=${_cooldown.inSeconds}s '
        'energy=$_energyFloor)');
  }

  // ── Public API ────────────────────────────────────────────────────────────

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
      _session = await _ort.createSessionFromAsset(_modelAsset);
      _initialized = true;
      _log('zerotwo_livekit.onnx loaded ✅  '
          '[in=(1,3,$_nMels,$_targetFrames) → out=(1,2)]');
    } catch (e) {
      _initialized = false;
      _log('init FAILED: $e');
      rethrow;
    } finally {
      _initializing = false;
    }
    if (startImmediately && _initialized) {
      await start();
    }
  }

  Future<void> start() async {
    if (_initializing || _running) {
      _log('start: SKIP (initializing=$_initializing running=$_running)');
      return;
    }
    if (!_initialized || _session == null) {
      _log('start: SKIP (initialized=$_initialized session=${_session != null})');
      if (_onDetected != null) await init(_onDetected!);
      return;
    }
    _audioWindow.fillRange(0, _audioWindow.length, 0.0);
    _chunksReceived = 0;
    _chunksSinceLastInference = 0;
    _inferenceInFlight = false;
    _engine.reset();
    _recentAudioWriteIndex = 0;
    _recentAudioCount = 0;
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
    _log('STARTED — listening for "Zerotwo" '
        '(threshold=$_detectionThreshold consecutive=$_consecutiveNeeded)');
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
    try {
      await _session?.close();
    } catch (e) {
      if (kDebugMode) debugPrint('[WakeWord] session close failed: $e');
    }
    _session = null;
    _initialized = false;
    _onDetected = null;
    // Clear singleton so a fresh instance can be created if needed.
    _instance = null;
    try {
      await _detectionController.close();
    } catch (_) {}
  }

  // ── Private: audio pipeline ───────────────────────────────────────────────

  void _scheduleRestart() {
    _restartTimer?.cancel();
    _restartTimer = Timer(const Duration(seconds: 2), () {
      if (!_running && _initialized && _onDetected != null) {
        _log('Auto-restarting...');
        unawaited(
          start().catchError((Object e) {
            _log('Auto-restart failed: $e');
          }),
        );
      }
    });
  }

  void _onAudioChunk(dynamic data) {
    if (!_running || _session == null) return;
    try {
      final Float32List samples;
      if (data is Uint8List) {
        final byteData =
            data.buffer.asByteData(data.offsetInBytes, data.lengthInBytes);
        final int numSamples = data.lengthInBytes ~/ 2;
        samples = Float32List(numSamples);
        for (int i = 0; i < numSamples; i++) {
          samples[i] = byteData.getInt16(i * 2, Endian.little) / 32768.0;
        }
      } else if (data is List) {
        samples = Float32List(data.length);
        for (int i = 0; i < data.length; i++) {
          samples[i] = ((data[i] as num?)?.toDouble() ?? 0.0)
              .clamp(-1.0, 1.0)
              .toDouble();
        }
      } else {
        return;
      }
      if (samples.isEmpty) return;

      _appendRecentAudio(samples);

      // Slide the 1.0 s window forward by [incoming] samples.
      final incoming = samples.length;
      if (incoming < _windowSamples) {
        final shift = _windowSamples - incoming;
        _audioWindow.setRange(0, shift, _audioWindow, incoming);
        _audioWindow.setRange(shift, _windowSamples, samples);
      } else {
        _audioWindow.setRange(
          0,
          _windowSamples,
          samples,
          incoming - _windowSamples,
        );
      }

      _chunksReceived++;
      // Wait until the window is full (~first second) before inferring.
      if (_chunksReceived < _warmupChunks) return;

      // Rate-limit inference (0.5 s step).
      _chunksSinceLastInference++;
      if (_chunksSinceLastInference < _inferenceStrideChunks) return;
      _chunksSinceLastInference = 0;
      if (_inferenceInFlight) return;

      // Energy gate — skip silence.
      final rms = _computeRms(_audioWindow);
      if (enableDebugLogging && _chunksReceived % 20 == 0) {
        _logV('chunk=$_chunksReceived rms=${rms.toStringAsFixed(5)} (floor=$_energyFloor)');
      }
      if (rms < _energyFloor) {
        _engine.reset();
        return;
      }

      _inferenceInFlight = true;
      final copy = Float32List.fromList(_audioWindow);
      unawaited(_processAsync(copy, rms));
    } catch (e) {
      _log('onAudioChunk error: $e');
    }
  }

  void _appendRecentAudio(Float32List samples) {
    final incoming = samples.length;
    if (incoming >= _recentAudioCapacity) {
      _recentAudioRing.setRange(
        0,
        _recentAudioCapacity,
        samples,
        incoming - _recentAudioCapacity,
      );
      _recentAudioWriteIndex = 0;
      _recentAudioCount = _recentAudioCapacity;
      return;
    }
    final firstPart =
        math.min(incoming, _recentAudioCapacity - _recentAudioWriteIndex);
    _recentAudioRing.setRange(
      _recentAudioWriteIndex,
      _recentAudioWriteIndex + firstPart,
      samples,
    );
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
    for (int i = 0; i < audio.length; i++) {
      sum += audio[i] * audio[i];
    }
    return math.sqrt(sum / audio.length);
  }

  Future<void> _processAsync(Float32List audio, double rms) async {
    try {
      if (!_running || _session == null) return;
      final tensor = await Isolate.run(() => _buildMelTensor(audio));
      await _runInference(tensor, rms);
    } catch (e, st) {
      _log('Process error: $e\n$st');
    } finally {
      _inferenceInFlight = false;
    }
  }

  Future<void> _runInference(Float32List melTensor, double rms) async {
    if (!_running || _session == null) return;
    OrtValue? input;
    try {
      // Shape MUST be [1, 3, 80, 100] (mel + delta + delta-delta).
      input = await OrtValue.fromList(melTensor, [1, 3, _nMels, _targetFrames]);
      final outputs = await _session!.run({'melspectrogram': input});

      final logitsOut = outputs['logits'] ?? outputs.values.first;
      final raw = await logitsOut.asList();

      double l0 = 0.0, l1 = 0.0;
      if (raw.isNotEmpty) {
        final inner = raw[0] is List ? raw[0] as List : raw;
        if (inner.length >= 2) {
          l0 = (inner[0] as num).toDouble();
          l1 = (inner[1] as num).toDouble();
        } else if (inner.length == 1) {
          l1 = (inner[0] as num).toDouble();
        }
      }
      for (final v in outputs.values) {
        try {
          await v.dispose();
        } catch (e) {
          if (kDebugMode) debugPrint('[WakeWord] output dispose failed: $e');
        }
      }

      final maxLogit = math.max(l0, l1);
      final exp0 = math.exp(l0 - maxLogit);
      final exp1 = math.exp(l1 - maxLogit);
      final wakeProb = exp1 / (exp0 + exp1);

      if (enableDebugLogging) {
        _logV('chunk=$_chunksReceived prob=${wakeProb.toStringAsFixed(4)} '
            'logits=[${l0.toStringAsFixed(3)},${l1.toStringAsFixed(3)}] '
            'rms=${rms.toStringAsFixed(4)} engine=${_engine.lastReason}');
      }

      _processConfirmation(wakeProb);
    } catch (e) {
      _log('Inference error: $e');
    } finally {
      try {
        await input?.dispose();
      } catch (e) {
        if (kDebugMode) debugPrint('[WakeWord] input dispose failed: $e');
      }
    }
  }

  void _processConfirmation(double wakeProb) {
    if (_engine.process(wakeProb)) {
      _log('🔊 "Zerotwo" DETECTED '
          '(prob=${wakeProb.toStringAsFixed(4)} reason=${_engine.lastReason})');
      _fire();
    }
  }

  void _fire() {
    if (!_running || _onDetected == null) return;
    _log('🔊 "Zerotwo" DETECTED');
    // Broadcast to stream listeners (e.g. UI snackbar in IntegratedChatScreen).
    final label = _labels.isNotEmpty ? _labels[0] : 'zerotwo';
    if (!_detectionController.isClosed) {
      _detectionController.add(label);
    }
    try {
      _onDetected!(0);
    } catch (e) {
      if (kDebugMode) debugPrint('[WakeWord] onDetected callback failed: $e');
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // FEATURE EXTRACTION — Pure Dart mel-spectrogram + SG delta → [1, 3, 80, 100]
  //
  // Matches training (librosa): sr=16000, n_fft=512, hop_length=160,
  // win_length=400, n_mels=80, n_frames=100, power_to_db(ref=max, top_db=80),
  // savgol_filter width=9 (mode='interp') for delta/order-2, PER-CHANNEL
  // normalisation, stack [mel, delta, delta-delta].
  // ══════════════════════════════════════════════════════════════════════════

  static Float32List _buildMelTensor(Float32List audio) {
    const int nFft = 512;
    const int hopLength = 160;
    const int winLength = 400;
    const int nMels = 80;
    const int nFrames = 100;
    const int sampleRate = 16000;
    const int halfFft = nFft ~/ 2 + 1; // 257
    const int targetSamples = nFrames * hopLength; // 16000 (1.0 s)

    // 1. Pad/trim to exactly 1.0 s.
    final y = Float64List(targetSamples);
    final take = audio.length < targetSamples ? audio.length : targetSamples;
    for (int i = 0; i < take; i++) {
      y[i] = audio[i];
    }

    // 2. Hann window of length winLength, zero-padded to nFft (librosa center=True).
    final hann = Float64List(nFft); // zero-initialized
    const padLeft = (nFft - winLength) ~/ 2; // 56
    for (int i = 0; i < winLength; i++) {
      hann[padLeft + i] = 0.5 * (1.0 - math.cos(2.0 * math.pi * i / winLength));
    }
    const padLen = nFft ~/ 2; // 256
    final paddedLen = y.length + 2 * padLen;
    final padded = Float64List(paddedLen);
    // Zero-pad both sides (librosa center=True uses mode='constant' by default).
    for (int i = 0; i < y.length; i++) {
      padded[padLen + i] = y[i];
    }

    // 3. STFT + mel filterbank (power) → melSpec[m][f]
    final nFramesRaw = 1 + y.length ~/ hopLength; // 101
    final filters =
        _computeMelFiltersSlaney(nMels, nFft, sampleRate, 0.0, sampleRate / 2.0);
    final melSpec =
        List<Float64List>.generate(nMels, (_) => Float64List(nFramesRaw));
    final frameR = Float64List(nFft);
    final frameI = Float64List(nFft);
    final powerFrame = Float64List(halfFft);
    final twR = Float64List(nFft ~/ 2);
    final twI = Float64List(nFft ~/ 2);
    for (int i = 0; i < nFft ~/ 2; i++) {
      final a = -2.0 * math.pi * i / nFft;
      twR[i] = math.cos(a);
      twI[i] = math.sin(a);
    }
    double globalMax = 1e-10;
    for (int frame = 0; frame < nFramesRaw; frame++) {
      final start = frame * hopLength;
      for (int i = 0; i < nFft; i++) {
        final idx = start + i;
        final s = idx < paddedLen ? padded[idx] : 0.0;
        frameR[i] = s * hann[i];
        frameI[i] = 0.0;
      }
      _fft(frameR, frameI, nFft, twR, twI);
      for (int k = 0; k < halfFft; k++) {
        powerFrame[k] = frameR[k] * frameR[k] + frameI[k] * frameI[k];
      }
      for (int m = 0; m < nMels; m++) {
        final filter = filters[m];
        double sum = 0;
        for (int k = 0; k < halfFft; k++) {
          sum += filter[k] * powerFrame[k];
        }
        sum += 1e-9; // match power_to_db(mel + 1e-9, ref=max)
        melSpec[m][frame] = sum;
        if (sum > globalMax) globalMax = sum;
      }
    }

    // 4. dB: 10*log10(p / globalMax), top_db=80
    for (int m = 0; m < nMels; m++) {
      for (int f = 0; f < nFramesRaw; f++) {
        double db = 10.0 * math.log(melSpec[m][f] / globalMax) / math.ln10;
        if (db < -80.0) db = -80.0;
        melSpec[m][f] = db;
      }
    }

    // 5. delta (1st) + delta-delta (2nd) via Savitzky-Golay, width=9, mode='interp',
    //    applied per mel-bin along the time axis.
    final delta1 =
        List<Float64List>.generate(nMels, (_) => Float64List(nFramesRaw));
    final delta2 =
        List<Float64List>.generate(nMels, (_) => Float64List(nFramesRaw));
    for (int m = 0; m < nMels; m++) {
      _savgolDeltaInto(melSpec[m], delta1[m], 9, 1);
      _savgolDeltaInto(melSpec[m], delta2[m], 9, 2);
    }

    // 6. Stack 3 channels, PER-CHANNEL norm computed over ALL nFramesRaw frames
    //    (librosa stats over the full [1,3,80,101] tensor), then keep the first
    //    nFrames → pack [1,3,80,100].
    final result = Float32List(3 * nMels * nFrames); // 24000
    final channels = <List<Float64List>>[melSpec, delta1, delta2];
    int dst = 0;
    for (int c = 0; c < 3; c++) {
      final ch = channels[c];
      double mean = 0, sumSq = 0;
      int count = 0;
      for (int m = 0; m < nMels; m++) {
        for (int f = 0; f < nFramesRaw; f++) {
          final v = ch[m][f];
          mean += v;
          sumSq += v * v;
          count++;
        }
      }
      mean /= count;
      double variance = sumSq / count - mean * mean;
      if (variance < 0) variance = 0;
      final std = math.sqrt(variance);
      final stdSafe = std + 1e-9;
      for (int m = 0; m < nMels; m++) {
        for (int f = 0; f < nFrames; f++) {
          result[dst++] = ((ch[m][f] - mean) / stdSafe).toDouble();
        }
      }
    }
    return result;
  }

  /// Savitzky-Golay derivative of `series` (length n) into `out` (length n),
  /// matching scipy.signal.savgol_filter(series, window, polyorder=order,
  /// deriv=order, mode='interp'). `order` is 1 (delta) or 2 (delta-delta).
  ///
  /// scipy convolution: `out[t] = Σ_k c[k]·series[t + m - k]` for t ∈ [m, n-m)
  /// where `c = savgol_coeffs`. The Dart normal-equation kernel is `−c` for
  /// ODD derivative orders (antisymmetric) and `c` for EVEN orders, hence the
  /// parity `sign`. Edges use scipy's mode='interp': polyval at the edge
  /// positions of the polynomial fit through the first/last window.
  static void _savgolDeltaInto(
      Float64List series, Float64List out, int width, int order) {
    final n = series.length;
    final m = (width - 1) ~/ 2;
    if (n == 0) return;
    if (n < width) {
      out.fillRange(0, n, 0.0);
      return;
    }
    final coeffs = _savgolCoeffs(width, order, order);

    final double sign = (order % 2 == 1) ? -1.0 : 1.0;
    for (int t = m; t < n - m; t++) {
      double acc = 0;
      for (int k = 0; k < width; k++) {
        acc += coeffs[k] * series[t + m - k];
      }
      out[t] = sign * acc;
    }

    // Edges (scipy mode='interp'): fit the edge window and evaluate polyval of
    // its `order`-th derivative at out positions 0..m-1 and n-m..n-1.
    final xs = List<double>.generate(width, (i) => i.toDouble());
    var pL = _polyFit(xs, series.sublist(0, width), order);
    for (int d = 0; d < order; d++) {
      pL = _polyDer(pL);
    }
    for (int i = 0; i < m; i++) {
      out[i] = _polyVal(pL, i.toDouble());
    }
    var pR = _polyFit(xs, series.sublist(n - width), order);
    for (int d = 0; d < order; d++) {
      pR = _polyDer(pR);
    }
    for (int i = 0; i < m; i++) {
      out[n - m + i] = _polyVal(pR, (m + 1 + i).toDouble());
    }
  }

  /// Differentiate a polynomial stored in ascending coefficient order.
  static List<double> _polyDer(List<double> coef) {
    if (coef.length <= 1) return [0.0];
    return [for (int i = 1; i < coef.length; i++) coef[i] * i];
  }

  /// Savitzky-Golay coefficients for a centered window of length `window`,
  /// polynomial order `polyorder`, derivative order `deriv`. Matches
  /// scipy.signal.savgol_coeffs(window, polyorder, deriv=deriv).
  static List<double> _savgolCoeffs(int window, int polyorder, int deriv) {
    final m = (window - 1) ~/ 2;
    final xs = List<double>.generate(window, (i) => (i - m).toDouble());
    final a = List.generate(
        window, (i) => List<double>.generate(polyorder + 1, (j) => 0.0));
    for (int i = 0; i < window; i++) {
      double p = 1.0;
      for (int j = 0; j <= polyorder; j++) {
        a[i][j] = p;
        p *= xs[i];
      }
    }
    // Normal equations: (A^T A) w = A^T e_deriv  ; coeffs = A w * factorial(deriv)
    final ata = _matMul(_transpose(a), a); // (p+1 x p+1)
    final rhs = List<double>.filled(polyorder + 1, 0.0);
    rhs[deriv] = 1.0;
    final w = _solve(ata, rhs);
    final coeffs = List<double>.filled(window, 0.0);
    double fact = 1.0;
    for (int k = 2; k <= deriv; k++) {
      fact *= k;
    }
    for (int i = 0; i < window; i++) {
      double s = 0;
      for (int j = 0; j <= polyorder; j++) {
        s += a[i][j] * w[j];
      }
      coeffs[i] = s * fact;
    }
    return coeffs;
  }

  static List<double> _polyFit(
      List<double> xs, List<double> ys, int degree) {
    final p = degree + 1;
    final a = List.generate(
        xs.length, (i) => List<double>.generate(p, (j) => 0.0));
    for (int i = 0; i < xs.length; i++) {
      double v = 1.0;
      for (int j = 0; j < p; j++) {
        a[i][j] = v;
        v *= xs[i];
      }
    }
    final ata = _matMul(_transpose(a), a);
    final aty = List<double>.filled(p, 0.0);
    for (int j = 0; j < p; j++) {
      double s = 0;
      for (int i = 0; i < xs.length; i++) {
        s += a[i][j] * ys[i];
      }
      aty[j] = s;
    }
    return _solve(ata, aty);
  }

  static double _polyVal(List<double> coef, double x) {
    double v = 0;
    for (int j = coef.length - 1; j >= 0; j--) {
      v = v * x + coef[j];
    }
    return v;
  }

  static List<List<double>> _transpose(List<List<double>> m) {
    final rows = m.length, cols = m[0].length;
    final t = List.generate(cols, (_) => List<double>.filled(rows, 0.0));
    for (int i = 0; i < rows; i++) {
      for (int j = 0; j < cols; j++) {
        t[j][i] = m[i][j];
      }
    }
    return t;
  }

  static List<List<double>> _matMul(List<List<double>> a, List<List<double>> b) {
    final r = a.length, n = b[0].length, k = b.length;
    final out = List.generate(r, (_) => List<double>.filled(n, 0.0));
    for (int i = 0; i < r; i++) {
      for (int j = 0; j < n; j++) {
        double s = 0;
        for (int x = 0; x < k; x++) {
          s += a[i][x] * b[x][j];
        }
        out[i][j] = s;
      }
    }
    return out;
  }

  static List<double> _solve(List<List<double>> a, List<double> b) {
    final n = a.length;
    // Augmented copy.
    final m = List.generate(n, (i) {
      final row = List<double>.filled(n + 1, 0.0);
      for (int j = 0; j < n; j++) {
        row[j] = a[i][j];
      }
      row[n] = b[i];
      return row;
    });
    for (int col = 0; col < n; col++) {
      // Partial pivot.
      int piv = col;
      double best = m[col][col].abs();
      for (int r = col + 1; r < n; r++) {
        if (m[r][col].abs() > best) {
          best = m[r][col].abs();
          piv = r;
        }
      }
      if (piv != col) {
        final tmp = m[col];
        m[col] = m[piv];
        m[piv] = tmp;
      }
      final pv = m[col][col];
      if (pv.abs() < 1e-14) {
        // Singular — fall back to zeros (degenerate input).
        return List<double>.filled(n, 0.0);
      }
      for (int r = 0; r < n; r++) {
        if (r == col) continue;
        final factor = m[r][col] / pv;
        for (int c = col; c <= n; c++) {
          m[r][c] -= factor * m[col][c];
        }
      }
    }
    return List<double>.generate(n, (i) => m[i][n] / m[i][i]);
  }

  static void _fft(Float64List r, Float64List im, int n,
      Float64List twR, Float64List twI) {
    int j = 0;
    for (int i = 0; i < n - 1; i++) {
      if (i < j) {
        double t = r[i];
        r[i] = r[j];
        r[j] = t;
        t = im[i];
        im[i] = im[j];
        im[j] = t;
      }
      int k = n >> 1;
      while (k <= j) {
        j -= k;
        k >>= 1;
      }
      j += k;
    }
    int step = 1;
    while (step < n) {
      final half = step;
      step <<= 1;
      final stride = n ~/ step;
      for (int g = 0; g < n; g += step) {
        for (int p = 0; p < half; p++) {
          final wR = twR[p * stride];
          final wI = twI[p * stride];
          final e = g + p, o = e + half;
          final tR = wR * r[o] - wI * im[o];
          final tI = wR * im[o] + wI * r[o];
          r[o] = r[e] - tR;
          im[o] = im[e] - tI;
          r[e] += tR;
          im[e] += tI;
        }
      }
    }
  }

  /// Slaney-scale mel filter bank — matches librosa.filters.mel ≥0.11
  /// (NOT HTK scale): Slaney logstep = 27/ln(6.4) and continuous-frequency
  /// ramps (the FFT-bin sampling is purely a lookup).
  static List<Float64List> _computeMelFiltersSlaney(
      int nMels, int nFft, int sr, double fMin, double fMax) {
    double hzToMel(double hz) {
      const double minLogHz = 1000.0;
      const double minLogMel = 15.0;
      const double logStep = 27.0 / 1.8562979903656263; // 27 / ln(6.4) (librosa ≥0.11)
      if (hz < minLogHz) return 3.0 * hz / 200.0;
      return minLogMel + math.log(hz / minLogHz) * logStep;
    }

    double melToHz(double mel) {
      const double minLogHz = 1000.0;
      const double minLogMel = 15.0;
      const double logStep = 27.0 / 1.8562979903656263; // 27 / ln(6.4) (librosa ≥0.11)
      if (mel < minLogMel) return 200.0 * mel / 3.0;
      return minLogHz * math.exp((mel - minLogMel) / logStep);
    }

    final melMin = hzToMel(fMin);
    final melMax = hzToMel(fMax);
    final nPoints = nMels + 2;
    final melPts = List<double>.generate(
        nPoints, (i) => melMin + i * (melMax - melMin) / (nPoints - 1));
    final hzPts = melPts.map(melToHz).toList();

    final halfFft = nFft ~/ 2 + 1;
    final fftBins = List<double>.generate(halfFft, (k) => k * sr / nFft);

    // librosa: for each filter m, fftfreqs ∈ [freqs[m], freqs[m+2]] get the
    // triangular weights
    //   lower = (fftFreq - fL) / (fC - fL)        for fL ≤ f ≤ fC
    //   upper = (fR - fftFreq) / (fR - fC)        for fC ≤ f ≤ fR
    //   weight = (f ≤ fC ? lower : upper) * norm, clipped at 0.
    final filters =
        List<Float64List>.generate(nMels, (_) => Float64List(halfFft));
    for (int m = 0; m < nMels; m++) {
      final fL = hzPts[m];
      final fC = hzPts[m + 1];
      final fR = hzPts[m + 2];
      final norm = 2.0 / (fR - fL);
      final fdl = fC - fL;
      final fdh = fR - fC;
      for (int k = 0; k < halfFft; k++) {
        final hz = fftBins[k];
        if (hz < fL || hz > fR) continue;
        final lower = (hz - fL) / fdl;
        final upper = (fR - hz) / fdh;
        final weight = (hz <= fC ? lower : upper).clamp(0.0, 1.0) * norm;
        filters[m][k] = weight;
      }
    }
    return filters;
  }

  // ── Logging ───────────────────────────────────────────────────────────────
  void _log(String msg) {
    // ignore: avoid_print
    debugPrint('[WakeWord] $msg');
  }

  void _logV(String msg) {
    if (enableDebugLogging) {
      // ignore: avoid_print
      debugPrint('[WakeWord] $msg');
    }
  }

  // ── Test-only facades (no ONNX runtime / audio channel required) ──────────
  /// Pure function: builds the [1, 3, 80, 100] feature tensor from 16 kHz PCM.
  @visibleForTesting
  static Float32List buildMelTensorForTest(Float32List audio) =>
      _buildMelTensor(audio);

  /// SG coefficients exposed for unit testing against scipy reference values.
  @visibleForTesting
  static List<double> savgolCoeffsForTest(int width, int order, int deriv) =>
      _savgolCoeffs(width, order, deriv);

  /// Runs the SG delta/delta-delta pipeline on an arbitrary series (test only).
  @visibleForTesting
  static Float64List savgolDeltaForTest(Float64List series, int width, int order) {
    final out = Float64List(series.length);
    _savgolDeltaInto(series, out, width, order);
    return out;
  }

  /// Drives the confirmation engine with a synthetic probability (test only).
  @visibleForTesting
  bool testProcessProbability(double prob) => _engine.process(prob);

  /// Force-set the detection callback so a test can observe `_fire()`.
  @visibleForTesting
  void setTestCallback(WakeWordCallback cb) {
    _onDetected = cb;
    _initialized = true;
  }

  @visibleForTesting
  int get testFireCount => _engine.fireCount;
}
