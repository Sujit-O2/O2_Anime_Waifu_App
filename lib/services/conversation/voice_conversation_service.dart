import 'dart:async';

import 'package:anime_waifu/core/di/service_locator.dart' as di;
import 'package:anime_waifu/services/audio_voice/tts_sentence_queue.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/tts.dart';
import 'package:anime_waifu/utils/stt.dart';

enum VoiceConversationState {
  idle,
  listening,
  transcribing,
  thinking,
  speaking,
  error,
}

abstract interface class VoiceSttPort {
  bool get listening;
  set onResult(void Function(String, bool)? callback);
  set onError(void Function(String)? callback);
  set onStatus(void Function(String)? callback);
  Future<bool> startListening();
  Future<void> cancel();
  void dispose();
}

abstract interface class VoiceTtsPort {
  set onStart(VoidCallback? callback);
  set onComplete(VoidCallback? callback);
  Future<void> speak(String text);

  /// Speaks [text] and completes only when playback has finished.
  Future<void> speakAndWait(String text);
  Future<void> stop();
  void dispose();
}

class _SpeechServicePort implements VoiceSttPort {
  _SpeechServicePort(this._service);

  final SpeechService _service;

  @override
  bool get listening => _service.listening;

  @override
  set onResult(void Function(String, bool)? callback) =>
      _service.onResult = callback;

  @override
  set onError(void Function(String)? callback) => _service.onError = callback;

  @override
  set onStatus(void Function(String)? callback) => _service.onStatus = callback;

  @override
  Future<bool> startListening() async {
    if (_service.state != SttState.idle && !_service.listening) {
      await _service.recover();
    }
    final started = await _service.startListening();
    if (started) return true;
    await _service.recover();
    return _service.startListening();
  }

  @override
  Future<void> cancel() => _service.cancel();

  @override
  void dispose() => _service.dispose();
}

class _TtsServicePort implements VoiceTtsPort {
  _TtsServicePort(this._service);

  final TtsService _service;

  @override
  set onStart(VoidCallback? callback) => _service.onStart = callback;

  @override
  set onComplete(VoidCallback? callback) => _service.onComplete = callback;

  @override
  Future<void> speak(String text) => _service.speak(text);

  @override
  Future<void> speakAndWait(String text) => _service.speakAndWait(text);

  @override
  Future<void> stop() => _service.stop();

  @override
  void dispose() => _service.dispose();
}

/// Drives a hands-free voice conversation turn loop:
///
/// ```
/// STT listens → user stops speaking (max 3 s of silence) → transcript
///   → AI reply → sentence-queue TTS → TTS drains → STT restarts → …
/// ```
///
/// The loop keeps running until [stopConversation] is called. The microphone
/// is always closed while the reply is generated or spoken, so the assistant
/// never transcribes its own voice.
class VoiceConversationService extends ChangeNotifier {
  static final VoiceConversationService _instance =
      VoiceConversationService._();
  factory VoiceConversationService() => _instance;
  static VoiceConversationService get instance => _instance;
  VoiceConversationService._()
    : _echoGuardDelay = _defaultEchoGuardDelay,
      _restartDelay = _defaultRestartDelay;

  @visibleForTesting
  VoiceConversationService.forTest({
    required VoiceSttPort stt,
    required VoiceTtsPort tts,
    this.checkMicPermission,
    Duration echoGuardDelay = _defaultEchoGuardDelay,
    Duration restartDelay = _defaultRestartDelay,
  }) : _stt = stt,
       _tts = tts,
       _ownsStt = false,
       _ownsTts = false,
       _echoGuardDelay = echoGuardDelay,
       _restartDelay = restartDelay;

  /// Maximum silence after the user stops speaking before the recognition is
  /// finalised. The actual detection happens inside the platform recogniser
  /// (`SpeechService` passes it as `pauseFor`); this constant documents the
  /// contract and is the value any STT engine must honour.
  static const Duration silenceTimeout = Duration(seconds: 3);

  /// Pause after TTS ends before the microphone re-opens, so the speaker tail
  /// cannot be recognised as a new user turn.
  static const Duration _defaultEchoGuardDelay = Duration(milliseconds: 800);

  /// Repeated identical final transcripts inside this window are dropped.
  static const Duration _duplicateWindow = Duration(seconds: 2);

  /// Delay before restarting STT after a recogniser session ends on its own.
  static const Duration _defaultRestartDelay = Duration(milliseconds: 350);

  final Duration _echoGuardDelay;
  final Duration _restartDelay;

  VoiceTtsPort? _tts;
  VoiceSttPort? _stt;
  bool _ownsTts = false;
  bool _ownsStt = false;
  TtsSentenceQueue? _speechQueue;

  /// Optional microphone permission verifier/requester supplied by UI callers.
  Future<bool> Function()? checkMicPermission;

  bool _autoRelisten = true;
  bool _running = false;
  bool _suspended = false;
  bool _starting = false;
  bool _handlingTurn = false;
  bool _ttsActive = false;
  int _sessionGeneration = 0;
  int _consecutiveFailures = 0;
  Timer? _restartTimer;
  String _lastFinalTranscript = '';
  DateTime? _lastFinalAt;
  VoiceConversationState _state = VoiceConversationState.idle;
  String _lastTranscript = '';
  String _lastResponse = '';
  String? _errorMessage;

  /// Callback when a full voice transcription is ready.
  /// The caller should send this text to the AI and return the response text.
  Future<String> Function(String transcript)? onTranscriptionReady;

  /// Optional streaming callback so TTS begins speaking complete sentences as
  /// AI tokens arrive without waiting for the entire response.
  Stream<String> Function(String transcript)? onTranscriptionStream;

  VoiceTtsPort get tts {
    if (_tts != null) return _tts!;
    if (di.sl.isRegistered<TtsService>()) {
      _ownsTts = false;
      return _tts = _TtsServicePort(di.sl<TtsService>());
    }
    _ownsTts = true;
    return _tts = _TtsServicePort(TtsService());
  }

  VoiceSttPort get stt {
    if (_stt != null) return _stt!;
    if (di.sl.isRegistered<SpeechService>()) {
      _ownsStt = false;
      return _stt = _SpeechServicePort(di.sl<SpeechService>());
    }
    _ownsStt = true;
    return _stt = _SpeechServicePort(SpeechService());
  }

  TtsSentenceQueue get _queue => _speechQueue ??= TtsSentenceQueue(
    speak: (text) => tts.speakAndWait(text),
    onStop: () => tts.stop(),
  );

  bool get autoRelisten => _autoRelisten;
  bool get running => _running;
  VoiceConversationState get state => _state;
  String get lastTranscript => _lastTranscript;
  String get lastResponse => _lastResponse;
  String? get errorMessage => _errorMessage;

  set autoRelisten(bool value) {
    _autoRelisten = value;
    notifyListeners();
  }

  Future<void> startConversation() async {
    if (_running) return;
    _running = true;
    _suspended = false;
    _handlingTurn = false;
    _ttsActive = false;
    _consecutiveFailures = 0;
    _sessionGeneration++;
    _lastFinalTranscript = '';
    _lastFinalAt = null;
    _errorMessage = null;
    _state = VoiceConversationState.idle;
    _bindSttCallbacks();
    notifyListeners();
    await _startListening();
  }

  void _bindSttCallbacks() {
    final stt = this.stt;
    stt.onResult = _onSttResult;
    stt.onError = _onSttError;
    stt.onStatus = _onSttStatus;
  }

  void _onSttResult(String text, bool isFinal) {
    if (!_running || _suspended || _handlingTurn || _ttsActive) return;
    if (!isFinal) return;

    final transcript = text.trim();
    if (transcript.isEmpty) {
      // Android ended the session on silence without a transcript.
      _scheduleRestart();
      return;
    }

    final now = DateTime.now();
    final lastAt = _lastFinalAt;
    if (transcript == _lastFinalTranscript &&
        lastAt != null &&
        now.difference(lastAt) < _duplicateWindow) {
      AppLogger.debug(
        'VoiceConversation',
        'Ignoring duplicate final transcript',
      );
      return;
    }
    _lastFinalTranscript = transcript;
    _lastFinalAt = now;
    unawaited(_handleTranscript(transcript));
  }

  void _onSttStatus(String status) {
    if (!_running || _suspended) return;
    if (status == 'done' || status == 'notListening') {
      if (_handlingTurn || _ttsActive) return;
      // The Android recogniser session timed out or was torn down by the
      // system. Keep the conversation alive by reopening the microphone.
      _scheduleRestart();
    }
  }

  void _onSttError(String error) {
    if (!_running || _suspended || _handlingTurn || _ttsActive) return;
    final normalized = error.toLowerCase().replaceAll('-', '_');
    if (normalized.contains('speech_timeout') ||
        normalized.contains('no_match')) {
      AppLogger.debug(
        'VoiceConversation',
        'Android STT idle session end ($error) — restarting cleanly',
      );
      _consecutiveFailures = 0;
      _scheduleRestart(delay: _restartDelay);
      return;
    }

    AppLogger.warn('VoiceConversation', 'Microphone error: $error');
    _errorMessage = _friendlyError(error);
    _state = VoiceConversationState.error;
    notifyListeners();
    if (normalized.contains('permission') || normalized.contains('denied')) {
      return;
    }
    _consecutiveFailures++;
    _scheduleRestart(delay: _retryDelay);
  }

  Duration get _retryDelay {
    final exponent = _consecutiveFailures.clamp(1, 4);
    final millis = (500 * (1 << exponent)).clamp(500, 5000);
    return Duration(milliseconds: millis);
  }

  void _scheduleRestart({Duration? delay}) {
    if (!_running || _suspended) return;
    _restartTimer?.cancel();
    _restartTimer = Timer(delay ?? _restartDelay, () {
      if (!_running || _suspended || _handlingTurn || _ttsActive) return;
      unawaited(_startListening());
    });
  }

  /// Starts or resumes one microphone turn inside the current voice session.
  Future<void> startListening() async {
    if (!_running) {
      await startConversation();
      return;
    }
    await _startListening();
  }

  Future<void> _startListening() async {
    if (!_running || _suspended || _starting || _handlingTurn || _ttsActive) {
      return;
    }
    if (stt.listening) return;
    _restartTimer?.cancel();
    if (checkMicPermission != null) {
      final granted = await checkMicPermission!();
      if (!_running) return;
      if (!granted) {
        _errorMessage = _friendlyError('permission_denied');
        _state = VoiceConversationState.error;
        notifyListeners();
        return;
      }
    }
    if (_suspended || _handlingTurn || _ttsActive || stt.listening) return;
    _starting = true;
    _errorMessage = null;
    _state = VoiceConversationState.listening;
    notifyListeners();
    final generation = _sessionGeneration;
    try {
      final started = await stt.startListening();
      if (!_running || generation != _sessionGeneration) return;
      if (started) {
        _consecutiveFailures = 0;
      } else {
        _errorMessage ??=
            'Microphone did not start. Check microphone permission and try again.';
        _state = VoiceConversationState.error;
        _consecutiveFailures++;
        notifyListeners();
        _scheduleRestart(delay: _retryDelay);
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        'VoiceConversation',
        'Microphone start failed',
        error,
        stackTrace,
      );
      if (_running && generation == _sessionGeneration) {
        _errorMessage = _friendlyError(error.toString());
        _state = VoiceConversationState.error;
        _consecutiveFailures++;
        notifyListeners();
        _scheduleRestart(delay: _retryDelay);
      }
    } finally {
      _starting = false;
    }
  }

  /// Pauses the microphone without ending the conversation or discarding turns.
  Future<void> pauseListening() async {
    if (!_running) return;
    _restartTimer?.cancel();
    await _cancelStt();
    if (!_running) return;
    _state = VoiceConversationState.idle;
    notifyListeners();
  }

  /// App went to the background: stop capture and playback but keep the
  /// session (and its auto-listen setting) alive for [resumeConversation].
  Future<void> suspendConversation() async {
    if (!_running) return;
    _suspended = true;
    _restartTimer?.cancel();
    await _speechQueue?.stop();
    await _cancelStt();
  }

  /// App returned to the foreground: reopen the microphone if the session is
  /// still running and no turn is being processed.
  Future<void> resumeConversation() async {
    if (!_running || !_suspended) return;
    _suspended = false;
    if (_handlingTurn) return; // the turn loop restarts the mic itself
    await _startListening();
  }

  String _friendlyError(String error) {
    final lower = error.toLowerCase();
    if (lower.contains('permission') || lower.contains('denied')) {
      return 'Microphone access is blocked. Allow it in Android settings, then try again.';
    }
    if (lower.contains('no_api_key') || lower.contains('api key')) {
      return 'Speech transcription is not configured. Check the speech provider settings.';
    }
    return 'Could not use the microphone. Check permission and connection, then try again.';
  }

  Future<void> _cancelStt() async {
    try {
      await stt.cancel();
    } catch (error, stackTrace) {
      AppLogger.error(
        'VoiceConversation',
        'Microphone cancel failed',
        error,
        stackTrace,
      );
    }
  }

  Future<void> _handleTranscript(String transcript) async {
    if (!_running || _handlingTurn || _ttsActive) return;
    _handlingTurn = true;
    final generation = _sessionGeneration;
    _lastTranscript = transcript;
    _state = VoiceConversationState.transcribing;
    notifyListeners();

    // Close the mic immediately: nothing may listen while the reply is
    // generated or spoken.
    await _cancelStt();

    if (!_running || generation != _sessionGeneration) {
      _handlingTurn = false;
      return;
    }

    final streamHandler = onTranscriptionStream;
    final handler = onTranscriptionReady;
    if (streamHandler == null && handler == null) {
      _lastResponse = '';
      _errorMessage = 'No AI handler configured';
      _state = VoiceConversationState.error;
      _handlingTurn = false;
      notifyListeners();
      _scheduleRestart(delay: _echoGuardDelay);
      return;
    }

    _state = VoiceConversationState.thinking;
    notifyListeners();

    if (streamHandler != null) {
      final ok = await _processStreamingTurn(
        transcript,
        streamHandler,
        generation,
      );
      if (!ok) {
        _handlingTurn = false;
        if (_running &&
            generation == _sessionGeneration &&
            _autoRelisten &&
            !_suspended) {
          _scheduleRestart(delay: _echoGuardDelay);
        }
        return;
      }
    } else {
      final ok = await _processBlockingTurn(transcript, handler!, generation);
      if (!ok) {
        _handlingTurn = false;
        if (_running &&
            generation == _sessionGeneration &&
            _autoRelisten &&
            !_suspended) {
          _scheduleRestart(delay: _echoGuardDelay);
        }
        return;
      }
    }

    if (!_running || generation != _sessionGeneration) {
      _handlingTurn = false;
      return;
    }

    _handlingTurn = false;
    _state = VoiceConversationState.idle;
    notifyListeners();

    if (!_autoRelisten || _suspended) return;
    // Let the speaker tail decay so the mic cannot hear our own voice.
    await Future<void>.delayed(_echoGuardDelay);
    if (!_running || generation != _sessionGeneration) return;
    if (_handlingTurn || _ttsActive || _suspended) return;
    await _startListening();
  }

  Future<bool> _processStreamingTurn(
    String transcript,
    Stream<String> Function(String transcript) streamHandler,
    int generation,
  ) async {
    final queue = _queue;
    final buf = StringBuffer();
    var spokeAny = false;
    _ttsActive = true;
    queue.beginResponse();
    queue.start();
    queue.onPlaybackStart = () {
      if (_running && !_suspended && generation == _sessionGeneration) {
        spokeAny = true;
        _state = VoiceConversationState.speaking;
        notifyListeners();
      }
    };
    try {
      await for (final chunk in streamHandler(transcript)) {
        if (!_running || _suspended || generation != _sessionGeneration) break;
        if (chunk.isEmpty) continue;
        buf.write(chunk);
        queue.enqueueChunk(chunk);
      }

      if (!_running || _suspended || generation != _sessionGeneration) {
        await queue.stop();
        return false;
      }

      _lastResponse = buf.toString().trim();
      if (_lastResponse.isEmpty) {
        queue.finishResponse();
        await queue.drained;
        _errorMessage = 'I did not get a reply. You can try speaking again.';
        _state = VoiceConversationState.error;
        notifyListeners();
        return false;
      }

      if (!spokeAny) {
        _state = VoiceConversationState.speaking;
        notifyListeners();
      }
      queue.finishResponse();
      await queue.drained;
      return true;
    } catch (error, stackTrace) {
      AppLogger.error(
        'VoiceConversation',
        'Streaming reply/speech failed',
        error,
        stackTrace,
      );
      queue.finishResponse();
      await queue.drained;
      if (_lastResponse.isEmpty && buf.isEmpty) {
        _errorMessage = 'I did not get a reply. You can try speaking again.';
        _state = VoiceConversationState.error;
        notifyListeners();
        return false;
      }
      _errorMessage = 'Reply received, but audio playback failed.';
      notifyListeners();
      return true;
    } finally {
      queue.onPlaybackStart = null;
      _ttsActive = false;
    }
  }

  Future<bool> _processBlockingTurn(
    String transcript,
    Future<String> Function(String transcript) handler,
    int generation,
  ) async {
    String response = '';
    try {
      response = await handler(transcript);
    } catch (error, stackTrace) {
      AppLogger.error(
        'VoiceConversation',
        'Reply handler failed',
        error,
        stackTrace,
      );
    }

    if (!_running || _suspended || generation != _sessionGeneration) {
      return false;
    }

    _lastResponse = response.trim();
    if (_lastResponse.isEmpty) {
      _errorMessage = 'I did not get a reply. You can try speaking again.';
      _state = VoiceConversationState.error;
      notifyListeners();
      return false;
    }

    // Speak the reply sentence-by-sentence through the persistent queue and
    // wait until every queued sentence finished playing.
    _ttsActive = true;
    _state = VoiceConversationState.speaking;
    notifyListeners();
    try {
      final queue = _queue;
      queue.beginResponse();
      queue.start();
      queue.enqueue(_lastResponse);
      queue.flush();
      await queue.drained;
    } catch (error, stackTrace) {
      AppLogger.error(
        'VoiceConversation',
        'Speech playback failed',
        error,
        stackTrace,
      );
      _errorMessage = 'Reply received, but audio playback failed.';
    } finally {
      _ttsActive = false;
    }
    return true;
  }

  Future<void> stopConversation() async {
    _sessionGeneration++;
    _running = false;
    _suspended = false;
    _starting = false;
    _handlingTurn = false;
    _ttsActive = false;
    _restartTimer?.cancel();
    _restartTimer = null;
    _lastFinalTranscript = '';
    _lastFinalAt = null;
    await _speechQueue?.stop();
    await _cancelStt();
    try {
      await tts.stop();
    } catch (error, stackTrace) {
      AppLogger.error(
        'VoiceConversation',
        'Speech stop failed',
        error,
        stackTrace,
      );
    }
    _errorMessage = null;
    _state = VoiceConversationState.idle;
    notifyListeners();
  }

  Future<void> toggleAutoRelisten() async {
    _autoRelisten = !_autoRelisten;
    notifyListeners();
    if (!_running) return;
    if (_autoRelisten &&
        _state == VoiceConversationState.idle &&
        !_handlingTurn &&
        !_ttsActive) {
      await _startListening();
    } else if (!_autoRelisten &&
        _state == VoiceConversationState.listening) {
      await pauseListening();
    }
  }

  @override
  void dispose() {
    _running = false;
    _restartTimer?.cancel();
    _restartTimer = null;
    unawaited(_speechQueue?.stop());
    if (_ownsStt) stt.dispose();
    if (_ownsTts) tts.dispose();
    super.dispose();
  }
}
