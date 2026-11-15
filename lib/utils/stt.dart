import 'dart:async';
import 'package:injectable/injectable.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/services/audio_voice/gladia_stt_service.dart';
import 'package:anime_waifu/services/audio_voice/voice_emotion_service.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Lifecycle of the Groq (local-file) STT pipeline.
///
/// F7: a single enum replaces the previously independent `listening`,
/// `_starting` and `_stopping` booleans, so a rapid double tap can never
/// interleave a start with a stop.
enum SttState {
  /// No recording in progress, no transition running.
  idle,

  /// Recorder is being opened (permission + file setup + encoder handshake).
  starting,

  /// Recorder is running and voice-activity detection is armed.
  listening,

  /// Recorder is being closed; transcription may follow outside the lock.
  stopping,
}

/// Silent STT using [AudioRecorder] → Groq Whisper transcription.
/// No system beeps. Silence-based auto-stop. Random API key rotation.
@lazySingleton
class SpeechService {
  final AudioRecorder _recorder = AudioRecorder();
  static final Random _rng = Random();

  Function(String)? onStatus;
  Function(String)? onError;
  Function(String, bool)? onResult;

  /// FEAT-AI-004: emotion detected in the final recorded clip when it is WAV
  /// PCM (Gladia always records WAV; the Groq path only when its WAV encoder
  /// fallback was used — AAC bytes are not PCM and are skipped). Null when
  /// unavailable. Mirrors [GladiaSttService.lastEmotion] for the Gladia path.
  VoiceEmotion? lastEmotion;
  Function(VoiceEmotion)? onEmotion;

  bool listening = false;

  /// Single source of truth for the recorder lifecycle (F7). Keep [listening]
  /// and this in sync through [_setState] only.
  SttState _state = SttState.idle;

  /// Serialization gate for start/stop/cancel/recover (F7). Each public
  /// transition acquires it so two callers can never drive the recorder at the
  /// same time.
  Future<void> _stateGate = Future<void>.value();

  bool _available = false;
  bool _transcribing = false;

  String _apiKeyOverride = '';
  String _transcriptionModelOverride = '';
  String _transcriptionUrlOverride = '';
  String _transcriptionLanguageOverride = '';

  StreamSubscription<Amplitude>? _amplitudeSub;
  Timer? _silenceTimer;
  Timer? _maxDurationTimer;
  DateTime? _lastVoiceAt;
  DateTime? _startAt;
  String? _currentPath;
  bool _hadVoiceSignal = false;

  /// Wall-clock length of the clip that was just recorded — the most accurate
  /// "how long is this audio" signal available (F2/F3).
  Duration? _lastRecordedDuration;

  /// Encoder of the active session (F2) — drives the bytes-per-second estimate.
  int _activeBitRate = _aacBitRate;

  /// F6: completer that aborts the in-flight multipart upload so the socket is
  /// released instead of lingering after a timeout.
  Completer<void>? _activeUploadAbort;

  // ── Timing constants ───────────────────────────────────────────────────────
  static const Duration _maxListenDuration = Duration(seconds: 20);
  static const Duration _silenceStopAfter = Duration(milliseconds: 2000);
  static const Duration _minListenBeforeSilenceCheck = Duration(
    milliseconds: 800,
  );
  static const Duration _noSpeechAbortAfter = Duration(seconds: 7);

  /// Default VAD sensitivity; relaxed to -45.0 dB so normal mobile mic speech is detected reliably (F5).
  static const double defaultVoiceThresholdDb = -45.0;
  static const double _minSensitivityDb = -70.0;
  static const double _maxSensitivityDb = 0.0;

  /// F5 auto-calibration: window used to measure the ambient noise floor and
  /// the headroom added on top of it.
  static const Duration _calibrationWindow = Duration(milliseconds: 700);
  static const double _calibrationMarginDb = 6.0;
  static const double _calibrationVoiceHeadroomDb = 12.0;
  static const double _minCalibratedThresholdDb = -55.0;
  static const double _maxCalibratedThresholdDb = -12.0;

  /// F3: Whisper needs far longer than 8s for a ~20s clip. Budget scales with
  /// the audio length, see [_transcriptionTimeoutFor].
  static const Duration defaultTranscriptionTimeout = Duration(seconds: 30);
  static const Duration _minTranscriptionTimeout = Duration(seconds: 5);
  static const Duration _maxTranscriptionTimeout = Duration(seconds: 120);
  static const double _transcriptionTimeoutPerSecondOfAudio = 1.0;

  /// F2: the useful-audio gate is duration based; the byte floor stays only as
  /// a guard against truncated/empty files.
  static const int _minUsefulAudioBytes = 1024;
  static const Duration _minUsefulAudioDuration = Duration(milliseconds: 250);
  static const int _wavBitsPerSample = 16;
  static const double _compressedBitrateSafetyFactor = 0.6;

  /// F1: temp-file sweep.
  static const Duration _tempFileSafetyWindow = Duration(minutes: 10);
  static const List<String> _tempFilePrefixes = ['stt_'];
  static const Set<String> _tempFileExtensions = {
    'm4a',
    'aac',
    'mp4',
    'wav',
    '3gp',
    'amr',
    'ogg',
    'opus',
    'caf',
    'flac',
  };

  /// F4: bounded history of per-key failures (last 10).
  static const int _maxTrackedKeyErrors = 10;
  static const String _kSensitivityPrefsKey = 'stt_voice_threshold_db';
  static const String _kAutoCalibrationPrefsKey = 'stt_auto_calibrate_voice';

  // ── Best free / reliable Whisper model on Groq ─────────────────────────────
  static const String _defaultModel = 'whisper-large-v3-turbo';
  static final String _defaultUrl = ApiConfig.groqTranscriptionUrl;

  // ── Recorder configuration (mirrors the RecordConfig below) ───────────────
  static const int _recordSampleRate = 16000;
  static const int _recordChannels = 1;
  static const int _aacBitRate = 64000;
  static const int _wavBitRate = 96000;

  /// F1: temp files of a session that is currently recording/being uploaded.
  /// Never swept, regardless of age.
  static final Set<String> _activeTempPaths = <String>{};

  // ── Key resolution: picks a random key from all comma-separated keys ───────
  List<String> get _allKeys {
    final combined = [
      ...(_apiKeyOverride.trim().split(',').map((k) => k.trim())),
      ...((const bool.hasEnvironment('API_KEY')
                  ? const String.fromEnvironment('API_KEY')
                  : null) ??
              '')
          .split(',')
          .map((k) => k.trim()),
    ].where((k) => k.isNotEmpty).toList();
    if (combined.isEmpty) {
      return ApiConfig.fallbackApiKey
          .split(',')
          .map((k) => k.trim())
          .where((k) => k.isNotEmpty)
          .toList();
    }
    return combined;
  }

  /// Whether at least one transcription key is configured at all (F4) — lets
  /// the UI tell "no key configured" apart from "every key is failing".
  bool get hasConfiguredApiKeys => _allKeys.isNotEmpty;

  String get _effectiveModel {
    final m = _transcriptionModelOverride.trim();
    return m.isNotEmpty ? m : _defaultModel;
  }

  String get _effectiveUrl {
    final u = _transcriptionUrlOverride.trim();
    return u.isNotEmpty ? u : _defaultUrl;
  }

  String get _effectiveLang {
    final l = _transcriptionLanguageOverride.trim();
    return l.isNotEmpty ? l : 'en';
  }

  void configure({
    String? apiKeyOverride,
    String? transcriptionModelOverride,
    String? transcriptionUrlOverride,
    String? transcriptionLanguageOverride,
    String? sttProvider,
  }) {
    if (apiKeyOverride != null) _apiKeyOverride = apiKeyOverride;
    if (transcriptionModelOverride != null) {
      _transcriptionModelOverride = transcriptionModelOverride;
    }
    if (transcriptionUrlOverride != null) {
      _transcriptionUrlOverride = transcriptionUrlOverride;
    }
    if (transcriptionLanguageOverride != null) {
      _transcriptionLanguageOverride = transcriptionLanguageOverride;
    }
    if (sttProvider != null) {
      _sttProvider = sttProvider;
      // Wire callbacks to Gladia service
      _syncGladiaCallbacks();
    }
  }

  // ── Provider switching ───────────────────────────────────────────────────
  String _sttProvider = 'groq'; // 'groq' | 'gladia'
  String get sttProvider => _sttProvider;
  final GladiaSttService _gladiaService = GladiaSttService();

  /// Sync callbacks to Gladia service whenever they change.
  void _syncGladiaCallbacks() {
    _gladiaService.onResult = onResult;
    _gladiaService.onStatus = onStatus;
    _gladiaService.onError = onError;
    // FEAT-AI-004: forward emotion + mirror it onto this service's
    // lastEmotion so chat has one place to read it regardless of provider.
    _gladiaService.onEmotion = (emotion) {
      lastEmotion = emotion;
      onEmotion?.call(emotion);
    };
  }

  // ── State machine (F7) ─────────────────────────────────────────────────────

  /// Current lifecycle state of the local (Groq) pipeline.
  SttState get state => _state;

  /// F7: single write point for the lifecycle. Mirrors [listening] so the
  /// existing public boolean stays truthful.
  void _setState(SttState next) {
    if (_state == next) return;
    _state = next;
    listening = next == SttState.listening;
  }

  /// Runs [body] with exclusive access to the recorder lifecycle. Concurrent
  /// callers queue up instead of interleaving.
  Future<T> _runExclusive<T>(Future<T> Function() body) async {
    final gate = Completer<void>();
    final previous = _stateGate;
    _stateGate = gate.future;
    await previous;
    try {
      return await body();
    } finally {
      gate.complete();
    }
  }

  // ── Sensitivity / calibration (F5) ─────────────────────────────────────────

  double _voiceThresholdDb = defaultVoiceThresholdDb;
  double _activeThresholdDb = defaultVoiceThresholdDb;
  bool _autoCalibrate = true;
  bool _sensitivityIsManual = false;
  double? _noiseFloorDb;
  DateTime? _calibrationUntil;
  List<double>? _calibrationSamples;

  /// Configured VAD threshold in dB. Defaults to
  /// [defaultVoiceThresholdDb]; a value set through [setSensitivity] (or this
  /// setter) disables auto-calibration so the user's choice is honoured.
  double get voiceThresholdDb => _voiceThresholdDb;
  set voiceThresholdDb(double value) => setSensitivity(value);

  /// Threshold actually used by voice-activity detection right now. Equals
  /// [voiceThresholdDb] until auto-calibration derives a value from the
  /// ambient noise floor.
  double get activeVoiceThresholdDb => _activeThresholdDb;

  /// Measured ambient noise floor of the latest session, or null when
  /// calibration has not run (yet).
  double? get calibratedNoiseFloorDb => _noiseFloorDb;

  /// Whether the effective threshold came from the ambient measurement.
  bool get isVoiceThresholdAutoCalibrated => _noiseFloorDb != null;

  /// Whether auto-calibration is enabled (default: true).
  bool get autoCalibrationEnabled => _autoCalibrate;

  /// Sets the voice-activity threshold (dBFS) used when auto-calibration is
  /// off, and persisted via [PrefsCache] so it survives restarts. Values are
  /// clamped to a sane range; a manual choice wins over calibration.
  void setSensitivity(double db) {
    final value = db.isFinite
        ? db.clamp(_minSensitivityDb, _maxSensitivityDb).toDouble()
        : defaultVoiceThresholdDb;
    _voiceThresholdDb = value;
    _sensitivityIsManual = true;
    _activeThresholdDb = value;
    _noiseFloorDb = null;
    _persistDouble(_kSensitivityPrefsKey, value);
    AppLogger.debug('STT', 'Sensitivity set to ${value.toStringAsFixed(1)} dB');
  }

  /// Re-enables auto-calibration and clears any manual override.
  void setAutoCalibration(bool enabled) {
    _autoCalibrate = enabled;
    if (enabled) {
      _sensitivityIsManual = false;
      _noiseFloorDb = null;
      _activeThresholdDb = _voiceThresholdDb;
    }
    _persistBool(_kAutoCalibrationPrefsKey, enabled);
  }

  /// Loads the persisted sensitivity/calibration preference. Tolerates a
  /// missing or uninitialized [PrefsCache].
  void _loadSensitivityPrefs() {
    try {
      final prefs = PrefsCache.instance;
      _autoCalibrate =
          prefs.getBool(_kAutoCalibrationPrefsKey) ?? _autoCalibrate;
      final saved = prefs.getDouble(_kSensitivityPrefsKey);
      if (saved != null && saved.isFinite) {
        _voiceThresholdDb = saved
            .clamp(_minSensitivityDb, _maxSensitivityDb)
            .toDouble();
        _sensitivityIsManual =
            prefs.getBool(_kAutoCalibrationPrefsKey) == false;
      }
    } catch (e) {
      AppLogger.debug(
        'STT',
        'Sensitivity prefs unavailable, using defaults: $e',
      );
    }
    if (!_sensitivityIsManual) _activeThresholdDb = _voiceThresholdDb;
  }

  void _persistDouble(String key, double value) {
    try {
      PrefsCache.instance.setDouble(key, value);
    } catch (e) {
      AppLogger.debug('STT', 'Could not persist $key: $e');
    }
  }

  void _persistBool(String key, bool value) {
    try {
      PrefsCache.instance.setBool(key, value);
    } catch (e) {
      AppLogger.debug('STT', 'Could not persist $key: $e');
    }
  }

  void _beginCalibration() {
    _noiseFloorDb = null;
    _activeThresholdDb = _voiceThresholdDb;
    if (!_autoCalibrate || _sensitivityIsManual) return;
    _calibrationSamples = <double>[];
    _calibrationUntil = DateTime.now().add(_calibrationWindow);
  }

  /// Derives the noise floor from the calibration samples and installs the
  /// resulting threshold. Uses the 80th percentile so a single transient
  /// (cough, door slam) doesn't inflate the floor.
  void _finishCalibration() {
    final samples = _calibrationSamples;
    _calibrationSamples = null;
    _calibrationUntil = null;
    if (samples == null || samples.isEmpty || !listening) return;

    final sorted = List<double>.from(samples)..sort();
    final index = min(sorted.length - 1, (sorted.length * 0.8).floor());
    final floorDb = sorted[index];
    final peakDb = sorted.last;
    // In dBFS, values are <= 0.0 (e.g. -40 to -5 dB). Digital silence is <= -90 dB.
    if (peakDb.isInfinite || peakDb.isNaN || peakDb < -90.0) {
      AppLogger.debug(
        'STT',
        'Calibration produced no usable samples, keeping default threshold',
      );
      return;
    }
    final calibrated = (floorDb + _calibrationMarginDb)
        .clamp(_minCalibratedThresholdDb, _maxCalibratedThresholdDb)
        .toDouble();
    _noiseFloorDb = floorDb;
    _activeThresholdDb = calibrated;
    AppLogger.debug(
      'STT',
      'Calibrated noise floor ${floorDb.toStringAsFixed(1)} dB '
          '-> threshold ${calibrated.toStringAsFixed(1)} dB',
    );

    // Speech that started inside the calibration window must not be lost.
    if (peakDb >= floorDb + _calibrationVoiceHeadroomDb) {
      _hadVoiceSignal = true;
      _lastVoiceAt = DateTime.now();
    }
  }

  void _onAmplitude(Amplitude amp) {
    final level = amp.current;
    final samples = _calibrationSamples;
    if (samples != null) {
      samples.add(level);
      return;
    }
    // Live noise monitoring
    AppLogger.debug(
      'STT',
      'Live level: ${level.toStringAsFixed(1)} dB '
          '(Threshold: ${_activeThresholdDb.toStringAsFixed(1)})',
    );

    if (level > _activeThresholdDb) {
      _hadVoiceSignal = true;
      _lastVoiceAt = DateTime.now();
    }
  }

  // ── Temp file hygiene (F1) ─────────────────────────────────────────────────

  /// Deletes dangling STT temp artifacts (`stt_*.m4a`, `stt_*.wav`, …) left
  /// behind by a crash, a force-quit or a failed upload.
  ///
  /// Files younger than [safetyWindow] are skipped so an in-flight recording is
  /// never removed, and paths currently registered by a live session are always
  /// preserved. Returns the number of deleted files.
  static Future<int> cleanupTempAudioFiles({
    Duration safetyWindow = _tempFileSafetyWindow,
  }) async {
    var deleted = 0;
    try {
      final dir = await getTemporaryDirectory();
      if (!await dir.exists()) return 0;
      final now = DateTime.now();
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! File) continue;
        final path = entity.path;
        final name = path.split(Platform.pathSeparator).last;
        if (!_isSttTempArtifact(name)) continue;
        if (_activeTempPaths.contains(path)) continue;
        try {
          final modified = await entity.lastModified();
          if (now.difference(modified) < safetyWindow) continue;
          await entity.delete();
          deleted++;
        } catch (e) {
          AppLogger.debug('STT', 'Could not delete temp file $name: $e');
        }
      }
    } catch (e) {
      AppLogger.warn('STT', 'Temp audio cleanup failed: $e');
    }
    if (deleted > 0) {
      AppLogger.debug('STT', 'Cleaned up $deleted stale STT temp file(s)');
    }
    return deleted;
  }

  static bool _isSttTempArtifact(String name) {
    final lower = name.toLowerCase();
    final hasPrefix = _tempFilePrefixes.any(
      (prefix) => lower.startsWith(prefix),
    );
    if (!hasPrefix) return false;
    final dot = lower.lastIndexOf('.');
    if (dot <= 0 || dot == lower.length - 1) return false;
    return _tempFileExtensions.contains(lower.substring(dot + 1));
  }

  static void _markTempPath(String? path) {
    if (path != null && path.isNotEmpty) _activeTempPaths.add(path);
  }

  static void _unmarkTempPath(String? path) {
    if (path != null && path.isNotEmpty) _activeTempPaths.remove(path);
  }

  // ── Audio length estimation (F2) ───────────────────────────────────────────

  /// Bytes-per-second for the clip's container. WAV is fixed-rate PCM so the
  /// sample rate/channels/bit-depth give an exact figure; AAC and friends are
  /// variable bitrate, so the requested bitrate is discounted to stay
  /// conservative (a silent clip really can be far smaller).
  double _bytesPerSecond(String path) {
    if (path.toLowerCase().endsWith('.wav')) {
      return _recordSampleRate * _recordChannels * (_wavBitsPerSample / 8);
    }
    final requested = _activeBitRate / 8;
    return max(requested * _compressedBitrateSafetyFactor, 1);
  }

  /// Best-effort clip duration: the measured wall-clock length when available,
  /// otherwise derived from the file size and the active encoder.
  Duration? _estimateAudioDuration(
    String path,
    int fileLength, {
    Duration? recorded,
  }) {
    if (recorded != null && recorded > Duration.zero) return recorded;
    final bytesPerSecond = _bytesPerSecond(path);
    if (bytesPerSecond <= 0) return null;
    return Duration(milliseconds: (fileLength / bytesPerSecond * 1000).round());
  }

  /// Format-normalized "is there anything worth sending?" check. Replaces the
  /// old fixed byte threshold that behaved very differently for AAC (~8 kB/s)
  /// and WAV (~32 kB/s).
  bool _hasUsefulAudio(String path, int fileLength, {Duration? recorded}) {
    if (fileLength <= 0) return false;
    if (fileLength < _minUsefulAudioBytes) return false;
    final duration = _estimateAudioDuration(
      path,
      fileLength,
      recorded: recorded,
    );
    if (duration == null) return true;
    return duration >= _minUsefulAudioDuration;
  }

  // ── API key failure history (F4) ───────────────────────────────────────────

  final List<String> _keyErrors = <String>[];

  /// Recent per-key transcription failures, oldest first, capped at
  /// [_maxTrackedKeyErrors] entries.
  List<String> get keyErrors => List<String>.unmodifiable(_keyErrors);

  /// True when at least one key has failed during this session.
  bool get hasKeyFailure => _keyErrors.isNotEmpty;

  /// True when more than one configured key failed — the UI can use this to
  /// offer key rotation/repair instead of a generic error.
  bool get hasMultipleKeyFailures => _keyErrors.length > 1;

  /// Most recent key error, or an empty string when there were none.
  String get lastKeyError => _keyErrors.isEmpty ? '' : _keyErrors.last;

  /// Clears the tracked key failures (call after a successful transcription).
  void clearKeyErrors() => _keyErrors.clear();

  void _recordKeyError(String error) {
    _keyErrors.add(error);
    while (_keyErrors.length > _maxTrackedKeyErrors) {
      _keyErrors.removeAt(0);
    }
  }

  // ── Connectivity (F8) ──────────────────────────────────────────────────────

  /// Cheap pre-flight network check (same `connectivity_plus` pattern used by
  /// `utils/api_call.dart`). Fails open: if the check itself errors we assume
  /// connectivity so STT is never blocked by the probe.
  static Future<bool> hasNetworkConnection({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    try {
      final results = await Connectivity().checkConnectivity().timeout(timeout);
      if (results.isEmpty) return false;
      return !results.contains(ConnectivityResult.none);
    } catch (e) {
      AppLogger.debug(
        'STT',
        'connectivity_plus check failed (assuming online): $e',
      );
      return true;
    }
  }

  Future<void> init() async {
    _available = await _recorder.hasPermission();
    _loadSensitivityPrefs();
    // F1: sweep leftovers from previous runs on every initialization.
    unawaited(cleanupTempAudioFiles());
    if (_sttProvider == 'gladia') {
      await _gladiaService.init();
    }
  }

  /// First-run warmup: resolves mic availability, sensitivity prefs, the
  /// Gladia client and the temp-file sweep before the user taps the mic, so
  /// `startListening()` does not pay for them on the interaction path.
  Future<void> warmUp() async {
    if (_warmUpStarted) return;
    _warmUpStarted = true;
    try {
      await init();
    } catch (e, st) {
      AppLogger.debug('STT', 'warmUp failed: $e', e, st);
    }
  }

  bool _warmUpStarted = false;

  Future<bool> startListening() => _runExclusive(_startExclusive);

  Future<bool> _startExclusive() async {
    if (_sttProvider == 'gladia') {
      _syncGladiaCallbacks();
      final result = await _gladiaService.startListening();
      listening = _gladiaService.listening;
      _setState(listening ? SttState.listening : SttState.idle);
      return result;
    }
    return _startGroqListening();
  }

  DateTime? _startingAt;

  Future<bool> _startGroqListening() async {
    // Safety: if starting got stuck (>3s), full cleanup.
    final startingAt = _startingAt;
    if (_state == SttState.starting &&
        startingAt != null &&
        DateTime.now().difference(startingAt) > const Duration(seconds: 3)) {
      AppLogger.warn('STT', 'starting was stuck, force-resetting');
      await _cancelGroq();
    }
    // Safety: if listening got stuck (>25s), force-reset it.
    final startAt = _startAt;
    if (_state == SttState.listening &&
        startAt != null &&
        DateTime.now().difference(startAt) > const Duration(seconds: 25)) {
      AppLogger.warn('STT', 'listening was stuck, force-resetting');
      await _cancelGroq();
    }
    // Safety: if stopping got stuck (>5s), force-reset it.
    if (_state == SttState.stopping) {
      AppLogger.warn('STT', 'stopping was stuck, force-resetting');
      await _cancelGroq();
    }

    if (_state != SttState.idle) {
      AppLogger.debug('STT', 'start rejected, already ${_state.name}');
      return false;
    }

    _setState(SttState.starting);
    _startingAt = DateTime.now();
    if (!_available) await init();
    if (!_available) {
      _startingAt = null;
      _setState(SttState.idle);
      onError?.call('record_permission_denied');
      return false;
    }

    try {
      final dir = await getTemporaryDirectory();
      if (!await dir.exists()) {
        _startingAt = null;
        _setState(SttState.idle);
        onError?.call('temp_dir_unavailable');
        return false;
      }

      final ts = DateTime.now().millisecondsSinceEpoch;
      final m4aPath = '${dir.path}${Platform.pathSeparator}stt_$ts.m4a';
      final wavPath = '${dir.path}${Platform.pathSeparator}stt_$ts.wav';
      var activePath = m4aPath;

      // Try AAC first (smaller), fall back to WAV.
      try {
        await _recorder
            .start(
              const RecordConfig(
                encoder: AudioEncoder.aacLc,
                sampleRate: _recordSampleRate,
                numChannels: _recordChannels,
                bitRate: _aacBitRate,
                echoCancel: true,
                noiseSuppress: true,
              ),
              path: m4aPath,
            )
            .timeout(
              const Duration(seconds: 5),
              onTimeout: () async {
                throw Exception('Recorder start timed out');
              },
            );
        _activeBitRate = _aacBitRate;
      } catch (e) {
        AppLogger.warn('STT', 'AAC encoder failed, trying WAV: $e');
        activePath = wavPath;
        await _recorder
            .start(
              const RecordConfig(
                encoder: AudioEncoder.wav,
                sampleRate: _recordSampleRate,
                numChannels: _recordChannels,
                bitRate: _wavBitRate,
                echoCancel: true,
                noiseSuppress: true,
              ),
              path: wavPath,
            )
            .timeout(
              const Duration(seconds: 5),
              onTimeout: () async {
                throw Exception('Recorder start timed out');
              },
            );
        _activeBitRate = _wavBitRate;
      }

      _currentPath = activePath;
      _markTempPath(activePath);
      _setState(SttState.listening);
      _startAt = DateTime.now();
      _lastVoiceAt = _startAt;
      _hadVoiceSignal = false;
      _lastRecordedDuration = null;
      _beginCalibration();
      onStatus?.call('listening');

      // Amplitude-based voice-activity detection.
      await _amplitudeSub?.cancel();
      _amplitudeSub = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 120))
          .listen(_onAmplitude);

      // Silence / no-speech auto-stop loop.
      _silenceTimer?.cancel();
      _silenceTimer = Timer.periodic(const Duration(milliseconds: 180), (
        timer,
      ) async {
        if (!listening || _state != SttState.listening) return;
        final startedAt = _startAt ?? DateTime.now();
        final now = DateTime.now();
        final calUntil = _calibrationUntil;
        if (calUntil != null && now.isAfter(calUntil)) {
          _finishCalibration();
        }
        final elapsed = now.difference(startedAt);
        if (elapsed < _minListenBeforeSilenceCheck) return;
        if (!_hadVoiceSignal && elapsed >= _noSpeechAbortAfter) {
          await stopListening();
          return;
        }
        final lastVoice = _lastVoiceAt ?? startedAt;
        if (now.difference(lastVoice) >= _silenceStopAfter) {
          await stopListening();
        }
      });

      // Hard max-duration guard.
      _maxDurationTimer?.cancel();
      _maxDurationTimer = Timer(_maxListenDuration, () async {
        if (listening && _state == SttState.listening) await stopListening();
      });

      return true;
    } on PlatformException catch (e, st) {
      AppLogger.error('STT', 'record start PlatformException', e, st);
      _startingAt = null;
      _setState(SttState.idle);
      onError?.call('record_start_failed: $e');
      return false;
    } on FileSystemException catch (e, st) {
      AppLogger.error('STT', 'record start FileSystemException', e, st);
      _startingAt = null;
      _setState(SttState.idle);
      onError?.call('record_start_failed: $e');
      return false;
    } catch (e, st) {
      AppLogger.error('STT', 'record start failed', e, st);
      _startingAt = null;
      _setState(SttState.idle);
      onError?.call('record_start_failed: $e');
      return false;
    }
  }

  Future<void> stopListening() async {
    // Only the recorder transition runs under the state lock — transcription
    // happens after the lock is released so a new start isn't blocked by a
    // multi-second Whisper round-trip.
    final clip = await _runExclusive(_stopExclusive);
    if (clip != null) await _transcribeStoppedClip(clip);
  }

  Future<_StoppedClip?> _stopExclusive() async {
    if (_sttProvider == 'gladia') {
      await _gladiaService.stopListening();
      listening = _gladiaService.listening;
      _setState(listening ? SttState.listening : SttState.idle);
      return null;
    }
    return _stopGroqListening();
  }

  Future<_StoppedClip?> _stopGroqListening() async {
    if (_state == SttState.stopping) return null;
    // Captured before the transition: entering `stopping` clears `listening`.
    final wasListening = listening;
    _setState(SttState.stopping);

    _silenceTimer?.cancel();
    _maxDurationTimer?.cancel();
    _calibrationSamples = null;
    _calibrationUntil = null;
    await _amplitudeSub?.cancel();
    _amplitudeSub = null;

    if (!wasListening) {
      _startingAt = null;
      _setState(SttState.idle);
      onStatus?.call('notListening');
      return null;
    }
    try {
      final path = await _recorder.stop().timeout(
        const Duration(seconds: 5),
        onTimeout: () => null,
      );
      return _finishStop(path);
    } catch (e) {
      AppLogger.error('STT', 'Record stop error', e);
      onError?.call('record_stop_failed: $e');
      return _finishStop(null);
    }
  }

  /// Shared tail of [stopListening]: resets the state machine and captures the
  /// clip metadata (path + measured duration) for transcription.
  _StoppedClip? _finishStop(String? recorderPath) {
    _setState(SttState.idle);
    _startingAt = null;
    onStatus?.call('done');

    final targetPath = recorderPath ?? _currentPath;
    _unmarkTempPath(_currentPath);
    _currentPath = null;
    // Measured wall-clock clip length — the most accurate duration signal we
    // have (F2/F3).
    final startAt = _startAt;
    final recordedDuration = startAt != null
        ? DateTime.now().difference(startAt)
        : _lastRecordedDuration;
    _startAt = null;
    _lastVoiceAt = null;
    final hadVoiceSignal = _hadVoiceSignal;
    _hadVoiceSignal = false;
    _lastRecordedDuration = null;

    // An empty path still needs to be reported to the UI as "nothing captured",
    // exactly like the old inline `targetPath == null` branch did.
    if (targetPath == null || targetPath.isEmpty) {
      return _StoppedClip(path: '', hadVoiceSignal: hadVoiceSignal);
    }
    return _StoppedClip(
      path: targetPath,
      hadVoiceSignal: hadVoiceSignal,
      recordedDuration: recordedDuration,
    );
  }

  Future<void> _transcribeStoppedClip(_StoppedClip clip) async {
    if (clip.path.isEmpty) {
      if (onResult != null) onResult!('', true);
      return;
    }

    // Check the clip length — amplitude can be unreliable on some
    // devices/encoders. Duration-based so AAC and WAV agree (F2).
    var fileLength = 0;
    try {
      final f = File(clip.path);
      if (await f.exists()) fileLength = await f.length();
    } catch (e) {
      AppLogger.error('STT', 'file size check failed', e);
    }

    // Only skip transcription if file is empty or corrupted (< 512 bytes).
    // If the user recorded audio, send to Whisper which is highly capable with soft speech.
    final skipTranscription = fileLength < 512;

    if (skipTranscription) {
      AppLogger.debug(
        'STT',
        'Skipping transcription ($fileLength bytes, '
            'no voice signal, ${clip.recordedDuration?.inMilliseconds ?? 0} ms)',
      );
      if (onResult != null) onResult!('', true);
      unawaited(_deleteFile(clip.path));
      return;
    }

    String text = '';
    if (_transcribing) {
      onError?.call('transcription_busy');
    } else {
      _transcribing = true;
      try {
        text = await _transcribeFile(
          clip.path,
          recordedDuration: clip.recordedDuration,
        );
      } finally {
        _transcribing = false;
      }
    }
    // FEAT-AI-004: WAV clips are raw PCM — analyze for emotion before the
    // temp file is deleted (AAC/m4a bytes are not PCM and are skipped).
    if (clip.path.toLowerCase().endsWith('.wav')) {
      try {
        final bytes = await File(clip.path).readAsBytes();
        final emotion = VoiceEmotionService.analyzeWavBytes(bytes);
        if (emotion != null) {
          lastEmotion = emotion;
          onEmotion?.call(emotion);
        }
      } catch (e) {
        AppLogger.debug('STT', 'Emotion analysis failed: $e');
      }
    }
    onResult?.call(text, true);
    unawaited(_deleteFile(clip.path));
  }

  Future<void> cancel() => _runExclusive(_cancelExclusive);

  Future<void> _cancelExclusive() async {
    if (_sttProvider == 'gladia') {
      await _gladiaService.cancel();
      listening = _gladiaService.listening;
      _setState(listening ? SttState.listening : SttState.idle);
      return;
    }
    await _cancelGroq();
  }

  Future<void> _cancelGroq() async {
    final pendingPath = _currentPath;
    _silenceTimer?.cancel();
    _maxDurationTimer?.cancel();
    _calibrationSamples = null;
    _calibrationUntil = null;
    await _amplitudeSub?.cancel();
    _amplitudeSub = null;

    try {
      if (listening) {
        await _recorder.stop().timeout(
          const Duration(seconds: 3),
          onTimeout: () => null,
        );
      }
    } catch (e) {
      AppLogger.error('STT', 'cancelGroq recorder stop failed', e);
    }

    _abortActiveUpload('cancel');
    listening = false;
    _setState(SttState.idle);
    _startingAt = null;
    _unmarkTempPath(_currentPath);
    _currentPath = null;
    _startAt = null;
    _lastVoiceAt = null;
    _lastRecordedDuration = null;
    _hadVoiceSignal = false;
    _noiseFloorDb = null;

    _unmarkTempPath(pendingPath);
    if (pendingPath != null) unawaited(_deleteFile(pendingPath));
    onStatus?.call('notListening');
  }

  Future<bool> recover() => _runExclusive(_recoverExclusive);

  Future<bool> _recoverExclusive() async {
    if (_sttProvider == 'gladia') {
      final result = await _gladiaService.recover();
      listening = _gladiaService.listening;
      _setState(listening ? SttState.listening : SttState.idle);
      return result;
    }
    return _recoverGroq();
  }

  Future<bool> _recoverGroq() async {
    await _cancelGroq();
    await init();
    return _available;
  }

  // ── Transcription ──────────────────────────────────────────────────────────

  Duration _transcriptionTimeoutOverride = defaultTranscriptionTimeout;

  /// Overall budget for one upload + response (F3). Defaults to
  /// [defaultTranscriptionTimeout]; scaled up with the clip length.
  Duration get transcriptionTimeout => _transcriptionTimeoutOverride;
  set transcriptionTimeout(Duration value) {
    _transcriptionTimeoutOverride = value <= Duration.zero
        ? defaultTranscriptionTimeout
        : value;
  }

  /// Whisper is not real-time: budget = base timeout + clip length. Clamped so
  /// a 20s clip gets a realistic window (30s + 20s) without ever hanging the
  /// UI indefinitely.
  Duration _transcriptionTimeoutFor(Duration? audio) {
    final audioSeconds = (audio ?? Duration.zero).inMilliseconds / 1000.0;
    final scaled =
        _transcriptionTimeoutOverride +
        Duration(
          milliseconds:
              (audioSeconds * _transcriptionTimeoutPerSecondOfAudio * 1000)
                  .round(),
        );
    if (scaled < _minTranscriptionTimeout) return _minTranscriptionTimeout;
    if (scaled > _maxTranscriptionTimeout) return _maxTranscriptionTimeout;
    return scaled;
  }

  /// F6: aborts the in-flight multipart upload (if any) so the socket is
  /// released instead of being held until the OS reaps it.
  void _abortActiveUpload(String reason) {
    final abort = _activeUploadAbort;
    _activeUploadAbort = null;
    if (abort == null || abort.isCompleted) return;
    try {
      abort.complete();
      AppLogger.debug('STT', 'Aborted in-flight STT upload ($reason)');
    } catch (e) {
      AppLogger.warn('STT', 'Failed to abort in-flight STT upload: $e');
    }
  }

  Future<String> _transcribeFile(
    String path, {
    Duration? recordedDuration,
  }) async {
    final keys = _allKeys;
    if (keys.isEmpty) {
      AppLogger.warn('STT', 'No API key available for transcription');
      onError?.call('stt_no_api_key');
      return '';
    }

    final file = File(path);
    if (!await file.exists()) {
      AppLogger.warn('STT', 'Audio file not found: $path');
      return '';
    }
    final fileLength = await file.length();
    if (!_hasUsefulAudio(path, fileLength, recorded: recordedDuration)) {
      AppLogger.warn(
        'STT',
        'Audio too short ($fileLength bytes, ~${_estimateAudioDuration(path, fileLength, recorded: recordedDuration)?.inMilliseconds ?? 0} ms), skipping',
      );
      return '';
    }

    final audioDuration = _estimateAudioDuration(
      path,
      fileLength,
      recorded: recordedDuration,
    );
    final timeout = _transcriptionTimeoutFor(audioDuration);

    // F8: don't spend the whole upload budget waiting on a dead network.
    if (!await hasNetworkConnection()) {
      AppLogger.warn('STT', 'Offline — skipping transcription upload');
      onError?.call('stt_offline');
      return '';
    }

    // Start at a random key index for load distribution, then rotate on failure.
    final startIdx = _rng.nextInt(keys.length);
    final keyFailures = <String>[];

    for (int attempt = 0; attempt < keys.length; attempt++) {
      final key = keys[(startIdx + attempt) % keys.length];
      final abort = Completer<void>();
      _activeUploadAbort = abort;
      try {
        final uri = Uri.parse(_effectiveUrl);
        // AbortableMultipartRequest lets the timeout path tear the upload down
        // instead of leaving the socket hanging (F6).
        final request = http.AbortableMultipartRequest(
          'POST',
          uri,
          abortTrigger: abort.future,
        );
        request.headers['Authorization'] = 'Bearer $key';
        request.fields['model'] = _effectiveModel;
        request.fields['language'] = _effectiveLang;
        request.files.add(await http.MultipartFile.fromPath('file', path));

        final stopwatch = Stopwatch()..start();
        final streamed = await secureHttpClient.send(request).timeout(timeout);
        final remaining = timeout - stopwatch.elapsed;
        final response = await http.Response.fromStream(
          streamed,
        ).timeout(remaining.isNegative ? Duration.zero : remaining);

        if (response.statusCode == 429 || response.statusCode == 401) {
          // Rate-limited or invalid key — try next key.
          final error = 'key_${attempt + 1}_${response.statusCode}';
          keyFailures.add(error);
          _recordKeyError(error);
          AppLogger.warn(
            'STT',
            'Key ${attempt + 1}/${keys.length} failed (${response.statusCode}), trying next...',
          );
          continue;
        }

        if (response.statusCode != 200) {
          final error = 'http_${response.statusCode}';
          keyFailures.add(error);
          _recordKeyError(error);
          AppLogger.error('STT', 'Transcription error ${response.statusCode}');
          continue;
        }

        final json = jsonDecode(response.body) as Map<String, dynamic>;
        clearKeyErrors();
        return (json['text'] ?? '').toString().trim();
      } on TimeoutException {
        _abortActiveUpload('timeout_key_${attempt + 1}');
        final error = 'timeout_key_${attempt + 1}';
        keyFailures.add(error);
        _recordKeyError(error);
        AppLogger.warn(
          'STT',
          'Key ${attempt + 1}/${keys.length} timed out after ${timeout.inSeconds}s, trying next...',
        );
        continue;
      } catch (e) {
        _abortActiveUpload('exception_key_${attempt + 1}');
        final error = 'exception_key_${attempt + 1}';
        keyFailures.add(error);
        _recordKeyError(error);
        AppLogger.error(
          'STT',
          'Key ${attempt + 1}/${keys.length} exception',
          e,
        );
        continue;
      } finally {
        if (identical(_activeUploadAbort, abort)) _activeUploadAbort = null;
      }
    }

    // All keys exhausted — report every failure, not just the last one (F4).
    AppLogger.error(
      'STT',
      'All ${keys.length} key(s) failed: ${keyFailures.join(', ')}',
    );
    onError?.call('stt_all_keys_failed: ${keyFailures.join(' | ')}');
    return '';
  }

  // #280: return the future instead of fire-and-forgetting a microtask, so
  // callers (and dispose()) can await cleanup rather than risk deleting after
  // the isolate has torn down.
  Future<void> _deleteFile(String path) async {
    _unmarkTempPath(path);
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (e) {
      AppLogger.error('STT', '_deleteFile failed', e);
    }
  }

  /// Release all resources — call when the speech service is no longer needed
  Future<void> dispose() async {
    await _runExclusive(_disposeExclusive);
  }

  Future<void> _disposeExclusive() async {
    _silenceTimer?.cancel();
    _maxDurationTimer?.cancel();
    _calibrationSamples = null;
    _calibrationUntil = null;
    await _amplitudeSub?.cancel();
    _amplitudeSub = null;
    try {
      if (listening) {
        await _recorder.stop().timeout(
          const Duration(seconds: 3),
          onTimeout: () => null,
        );
      }
    } catch (e) {
      AppLogger.error('STT', 'dispose recorder stop failed', e);
    }
    _abortActiveUpload('dispose');
    listening = false;
    _setState(SttState.idle);
    _startingAt = null;
    _unmarkTempPath(_currentPath);
    _currentPath = null;
    _lastVoiceAt = null;
    _lastRecordedDuration = null;
    _hadVoiceSignal = false;
  }
}

/// Metadata captured when the recorder is closed, handed to the transcription
/// step which runs outside the state lock.
class _StoppedClip {
  final String path;
  final bool hadVoiceSignal;
  final Duration? recordedDuration;

  const _StoppedClip({
    required this.path,
    required this.hadVoiceSignal,
    this.recordedDuration,
  });
}
