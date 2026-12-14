import 'dart:async';

import 'package:anime_waifu/services/audio_voice/voice_emotion_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel, PlatformException;
import 'package:injectable/injectable.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

/// Lifecycle of the on-device speech-recognition pipeline.
enum SttState {
  /// No recognition session is running.
  idle,

  /// The recognizer is being started.
  starting,

  /// The recognizer is actively listening.
  listening,

  /// The recognizer is being stopped/cancelled.
  stopping,
}

/// Speech-to-text through the `speech_to_text` plugin.
///
/// On Android the plugin drives the system Speech Recognizer, so recognition
/// is free, needs no API key and emits live partial results. This replaces the
/// previous record-audio → upload pipeline entirely.
@lazySingleton
class SpeechService {
  final stt.SpeechToText _speech = stt.SpeechToText();

  Function(String)? onStatus;
  Function(String)? onError;
  Function(String, bool)? onResult;

  /// Kept for API compatibility. The system recognizer does not expose audio
  /// samples, so emotion detection from raw PCM is no longer available here.
  VoiceEmotion? lastEmotion;
  Function(VoiceEmotion)? onEmotion;

  bool listening = false;

  SttState _state = SttState.idle;
  Future<void> _stateGate = Future<void>.value();

  bool _available = false;
  bool _initialized = false;
  bool _warmUpStarted = false;
  String _languageOverride = '';
  String _sttProvider = 'android';
  double _lastSoundLevel = 0;

  // Duplicate-result suppression: Android's recogniser can deliver the same
  // final result twice (and late partials after a final) within one session.
  String _lastForwardedFinal = '';
  DateTime? _lastForwardedFinalAt;
  bool _finalDelivered = false;
  bool _doneEmitted = false;
  bool _cancelledThisSession = false;

  // Backup for the platform's own silence detection: if no new partial
  // arrives for [silencePauseDuration] we force the recogniser to finalise.
  Timer? _silenceTimer;
  String _lastPartialText = '';
  String _pendingPartial = '';
  Completer<void>? _finalWaiter;

  @visibleForTesting
  Future<void> Function()? onStopPluginOverride;

  static const Duration _duplicateFinalWindow = Duration(seconds: 2);

  // Broadcasts mic amplitude (0.0–1.0 normalised) while STT is active so the
  // UI can animate listening bars from real microphone input rather than from
  // TTS speaker output.
  final StreamController<double> _soundLevelController =
      StreamController<double>.broadcast();

  static const Duration _maxListenDuration = Duration(seconds: 60);
  static const Duration silencePauseDuration = Duration(seconds: 3);
  static const double defaultVoiceThresholdDb = -45.0;

  SttState get state => _state;
  String get sttProvider => _sttProvider;

  /// No API key is required; this reports whether the recognizer is usable.
  bool get hasConfiguredApiKeys => _available || _initialized;

  // Legacy compatibility surface (no cloud keys / no recorder any more).
  List<String> get keyErrors => const <String>[];
  bool get hasKeyFailure => false;
  bool get hasMultipleKeyFailures => false;
  String get lastKeyError => '';
  void clearKeyErrors() {}

  double get voiceThresholdDb => defaultVoiceThresholdDb;
  set voiceThresholdDb(double value) => setSensitivity(value);
  double get activeVoiceThresholdDb => defaultVoiceThresholdDb;
  double? get calibratedNoiseFloorDb => null;
  bool get isVoiceThresholdAutoCalibrated => false;
  bool get autoCalibrationEnabled => false;

  void setSensitivity(double db) {
    // The system recognizer owns voice-activity handling; there is no manual
    // recording threshold to tune any more.
    AppLogger.debug('STT', 'Sensitivity ignored by system recognizer: $db');
  }

  void setAutoCalibration(bool enabled) {
    AppLogger.debug(
      'STT',
      'Auto-calibration ignored by system recognizer: $enabled',
    );
  }

  Duration get transcriptionTimeout => _maxListenDuration;
  set transcriptionTimeout(Duration value) {}

  void configure({String? sttProvider, String? transcriptionLanguageOverride}) {
    if (sttProvider != null) _sttProvider = 'android';
    if (transcriptionLanguageOverride != null) {
      _languageOverride = transcriptionLanguageOverride;
    }
  }

  void _setState(SttState next) {
    if (_state == next) return;
    _state = next;
    listening = next == SttState.listening;
  }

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

  static Future<int> cleanupTempAudioFiles({
    Duration safetyWindow = const Duration(minutes: 10),
  }) async {
    // The system recognizer does not write temp audio files.
    return 0;
  }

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
    if (_initialized) return;
    try {
      _available = await _speech.initialize(
        onError: (error) {
          AppLogger.debug('STT', 'speech_to_text error: ${error.errorMsg}');
          _cancelSilenceWatchdog();
          final waiter = _finalWaiter;
          if (waiter != null && !waiter.isCompleted) {
            waiter.complete();
          }
          if (!_speech.isListening && _state != SttState.stopping) {
            _setState(SttState.idle);
          }
          onError?.call(error.errorMsg);
        },
        onStatus: _handlePluginStatus,
      );
      _initialized = _available;
      if (!_available) {
        AppLogger.warn('STT', 'speech_to_text initialize returned false');
      }
    } on PlatformException catch (e, st) {
      _available = false;
      AppLogger.error('STT', 'speech_to_text init PlatformException', e, st);
      onError?.call('speech_init_failed: ${e.message ?? e.code}');
    } catch (e, st) {
      _available = false;
      AppLogger.error('STT', 'speech_to_text init failed', e, st);
      onError?.call('speech_init_failed: $e');
    }
  }

  Future<void> warmUp() async {
    if (_warmUpStarted) return;
    _warmUpStarted = true;
    try {
      await init();
    } catch (e, st) {
      AppLogger.debug('STT', 'warmUp failed: $e', e, st);
    }
  }

  Future<String?> _resolveLocaleId() async {
    final raw = _languageOverride.trim();
    if (raw.isNotEmpty) {
      if (raw.contains('_')) return raw;
      if (raw.contains('-') && raw.length > 2) return raw.replaceAll('-', '_');
      const known = <String, String>{
        'en': 'en_US',
        'hi': 'hi_IN',
        'ar': 'ar_SA',
        'ja': 'ja_JP',
        'es': 'es_ES',
        'fr': 'fr_FR',
        'de': 'de_DE',
      };
      return known[raw.toLowerCase()] ?? raw;
    }
    try {
      final systemLocale = await _speech.systemLocale();
      return systemLocale?.localeId;
    } catch (e) {
      AppLogger.debug('STT', 'Could not resolve system locale: $e');
      return null;
    }
  }

  Future<bool> startListening() => _runExclusive(_startExclusive);

  Future<bool> _startExclusive() async {
    if (_state == SttState.listening || _speech.isListening) {
      return true;
    }
    if (_state != SttState.idle) {
      AppLogger.debug('STT', 'start rejected, already ${_state.name}');
      return false;
    }

    _setState(SttState.starting);
    _finalDelivered = false;
    _doneEmitted = false;
    _cancelledThisSession = false;
    _lastPartialText = '';
    _pendingPartial = '';
    _silenceTimer?.cancel();
    _silenceTimer = null;
    try {
      if (!_initialized) await init();
      if (!_available) {
        _setState(SttState.idle);
        onError?.call('speech_not_available');
        return false;
      }

      final localeId = await _resolveLocaleId();
      // Suppress the Android system "mic-on" click before the recogniser
      // opens the audio stream. The native handler mutes STREAM_SYSTEM for
      // 500 ms then restores it automatically.
      try {
        await const MethodChannel('anime_waifu/assistant_mode')
            .invokeMethod<bool>('suppressMicSound');
      } catch (_) {
        // Non-critical — if the channel is unavailable the click is audible
        // but nothing breaks.
      }
      await _speech.listen(
        onResult: (result) {
          _handlePluginResult(
            result.recognizedWords,
            finalResult: result.finalResult,
          );
        },
        onSoundLevelChange: (level) {
          _lastSoundLevel = level;
          // speech_to_text reports levels roughly in the range -160 to 10 dB.
          // Normalise to 0.0–1.0 (clamp, then map from -50 dB floor to 0 dB).
          const floor = -50.0;
          const ceil = 0.0;
          final normalised = ((level - floor) / (ceil - floor)).clamp(0.0, 1.0);
          if (!_soundLevelController.isClosed) {
            _soundLevelController.add(normalised);
          }
        },
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          listenMode: stt.ListenMode.dictation,
          listenFor: _maxListenDuration,
          pauseFor: silencePauseDuration,
          localeId: localeId,
        ),
      );

      if (_speech.isListening) {
        _setState(SttState.listening);
        onStatus?.call('listening');
        return true;
      }

      _setState(SttState.idle);
      onStatus?.call('notListening');
      return false;
    } on PlatformException catch (e, st) {
      AppLogger.error('STT', 'speech_to_text listen PlatformException', e, st);
      _setState(SttState.idle);
      onError?.call('speech_start_failed: ${e.message ?? e.code}');
      return false;
    } catch (e, st) {
      AppLogger.error('STT', 'speech_to_text listen failed', e, st);
      _setState(SttState.idle);
      onError?.call('speech_start_failed: $e');
      return false;
    }
  }

  /// Processes a recognition callback from the plugin (exposed for unit tests).
  @visibleForTesting
  void handlePluginResultForTest(
    String words, {
    required bool finalResult,
  }) => _handlePluginResult(words, finalResult: finalResult);

  /// Simulates an active listening session for silence/partial tests.
  @visibleForTesting
  void beginTestListeningSession() {
    _finalDelivered = false;
    _doneEmitted = false;
    _cancelledThisSession = false;
    _lastPartialText = '';
    _pendingPartial = '';
    _silenceTimer?.cancel();
    _silenceTimer = null;
    _setState(SttState.listening);
  }

  void _handlePluginResult(String words, {required bool finalResult}) {
    final text = words.trim();
    if (finalResult) {
      if (_finalDelivered || _cancelledThisSession) return;
      _deliverFinal(text, emitDoneStatus: _state != SttState.stopping);
    } else {
      if (_finalDelivered || _cancelledThisSession) return;
      if (text.isNotEmpty) {
        _pendingPartial = text;
      }
      onResult?.call(text, false);
      _armSilenceWatchdog(text);
    }
  }

  void _deliverFinal(String text, {required bool emitDoneStatus}) {
    _cancelSilenceWatchdog();
    _pendingPartial = '';
    if (_finalDelivered) return;
    _finalDelivered = true;
    final waiter = _finalWaiter;
    if (waiter != null && !waiter.isCompleted) {
      waiter.complete();
    }

    final now = DateTime.now();
    final lastAt = _lastForwardedFinalAt;
    if (text.isNotEmpty &&
        text == _lastForwardedFinal &&
        lastAt != null &&
        now.difference(lastAt) < _duplicateFinalWindow) {
      AppLogger.debug('STT', 'Ignoring duplicate final result');
      if (emitDoneStatus && !_doneEmitted) {
        _setState(SttState.idle);
        _doneEmitted = true;
        onStatus?.call('done');
      }
      return;
    }

    _lastForwardedFinal = text;
    _lastForwardedFinalAt = now;
    onResult?.call(text, true);
    if (emitDoneStatus && !_doneEmitted) {
      _setState(SttState.idle);
      _doneEmitted = true;
      onStatus?.call('done');
    }
  }

  /// (Re)arms the silence watchdog after a changed partial result.
  ///
  /// The platform recogniser is normally configured with `pauseFor:
  /// silencePauseDuration`, but several Android builds ignore it. When no new
  /// partial text arrives for [silencePauseDuration] we stop the recogniser so
  /// the pending utterance is finalised instead of waiting for the 60 s cap.
  void _armSilenceWatchdog(String text) {
    if (text.isEmpty || text == _lastPartialText) return;
    _lastPartialText = text;
    _silenceTimer?.cancel();
    _silenceTimer = Timer(silencePauseDuration, () {
      _silenceTimer = null;
      if (!listening && !_speech.isListening) return;
      AppLogger.debug('STT', 'Silence watchdog fired — finalizing utterance');
      unawaited(stopListening());
    });
  }

  void _cancelSilenceWatchdog() {
    _silenceTimer?.cancel();
    _silenceTimer = null;
    _lastPartialText = '';
  }

  void _handlePluginStatus(String status) {
    if (status == stt.SpeechToText.listeningStatus) {
      _setState(SttState.listening);
      onStatus?.call('listening');
    } else if (status == stt.SpeechToText.doneStatus ||
        status == stt.SpeechToText.notListeningStatus) {
      _cancelSilenceWatchdog();
      final pending = _pendingPartial;
      if (!_finalDelivered &&
          !_cancelledThisSession &&
          _state != SttState.stopping &&
          pending.trim().isNotEmpty) {
        // Android terminated recognition naturally after partials without
        // emitting finalResult: submit the buffered utterance cleanly.
        _deliverFinal(pending, emitDoneStatus: false);
      }
      _pendingPartial = '';
      if (_state != SttState.stopping) {
        _setState(SttState.idle);
      }
      if (!_doneEmitted) {
        if (status == stt.SpeechToText.doneStatus) {
          _doneEmitted = true;
        }
        onStatus?.call(
          status == stt.SpeechToText.doneStatus ? 'done' : 'notListening',
        );
      }
    }
  }

  Future<void> stopListening() async {
    await _runExclusive(_stopExclusive);
  }

  Future<void> _stopExclusive() async {
    if (_state == SttState.stopping) return;
    _silenceTimer?.cancel();
    _silenceTimer = null;
    final pending = _pendingPartial;
    final wasActive = listening || _speech.isListening;
    _setState(SttState.stopping);
    Completer<void>? waiter;
    if (!_finalDelivered &&
        !_cancelledThisSession &&
        pending.trim().isNotEmpty) {
      waiter = _finalWaiter = Completer<void>();
    }
    try {
      if (onStopPluginOverride != null) {
        await onStopPluginOverride!();
      } else if (_initialized && wasActive) {
        await _speech.stop();
      }
      if (waiter != null && !_finalDelivered && !_cancelledThisSession) {
        await waiter.future.timeout(
          const Duration(milliseconds: 50),
          onTimeout: () {},
        );
      }
    } catch (e, st) {
      AppLogger.error('STT', 'speech_to_text stop failed', e, st);
      onError?.call('speech_stop_failed: $e');
    } finally {
      _finalWaiter = null;
      _lastPartialText = '';
      if (!_finalDelivered &&
          !_cancelledThisSession &&
          pending.trim().isNotEmpty) {
        _pendingPartial = '';
        _deliverFinal(pending, emitDoneStatus: false);
      } else {
        _pendingPartial = '';
      }
      _setState(SttState.idle);
      if ((wasActive || _finalDelivered) && !_doneEmitted) {
        _doneEmitted = true;
        onStatus?.call('done');
      }
    }
  }

  Future<void> cancel() => _runExclusive(_cancelExclusive);

  Future<void> _cancelExclusive() async {
    _cancelledThisSession = true;
    _pendingPartial = '';
    _cancelSilenceWatchdog();
    final waiter = _finalWaiter;
    if (waiter != null && !waiter.isCompleted) {
      waiter.complete();
    }
    _setState(SttState.stopping);
    try {
      if (_initialized) await _speech.cancel();
    } catch (e, st) {
      AppLogger.error('STT', 'speech_to_text cancel failed', e, st);
    } finally {
      _setState(SttState.idle);
      onStatus?.call('notListening');
    }
  }

  Future<bool> recover() => _runExclusive(_recoverExclusive);

  Future<bool> _recoverExclusive() async {
    _cancelledThisSession = true;
    _pendingPartial = '';
    _cancelSilenceWatchdog();
    final waiter = _finalWaiter;
    if (waiter != null && !waiter.isCompleted) {
      waiter.complete();
    }
    _finalDelivered = false;
    _doneEmitted = false;
    try {
      if (_initialized) await _speech.cancel();
    } catch (_) {
      // Fall through to re-initialisation below.
    }
    _setState(SttState.idle);
    _initialized = false;
    _available = false;
    await init();
    return _available;
  }

  double get lastSoundLevel => _lastSoundLevel;

  /// Broadcasts normalised microphone amplitude (0.0 – 1.0) while STT is
  /// actively listening. The UI can listen to this to animate sound bars.
  /// Values are only pushed when the recogniser is running — subscribers will
  /// naturally receive nothing while the mic is off or TTS is playing.
  Stream<double> get soundLevelStream => _soundLevelController.stream;

  Future<void> dispose() async {
    await _runExclusive(_disposeExclusive);
  }

  Future<void> _disposeExclusive() async {
    _cancelSilenceWatchdog();
    try {
      if (_initialized) await _speech.cancel();
    } catch (e, st) {
      AppLogger.debug('STT', 'dispose cancel failed: $e', e, st);
    }
    _setState(SttState.idle);
    _initialized = false;
    _available = false;
    if (!_soundLevelController.isClosed) {
      await _soundLevelController.close();
    }
  }
}
