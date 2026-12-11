import 'dart:async';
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
  Future<bool> startListening();
  Future<void> cancel();
  void dispose();
}

abstract interface class VoiceTtsPort {
  set onStart(VoidCallback? callback);
  set onComplete(VoidCallback? callback);
  Future<void> speak(String text);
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
  Future<bool> startListening() => _service.startListening();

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
  Future<void> stop() => _service.stop();

  @override
  void dispose() => _service.dispose();
}

class VoiceConversationService extends ChangeNotifier {
  static final VoiceConversationService _instance =
      VoiceConversationService._();
  factory VoiceConversationService() => _instance;
  static VoiceConversationService get instance => _instance;
  VoiceConversationService._();

  @visibleForTesting
  VoiceConversationService.forTest({
    required VoiceSttPort stt,
    required VoiceTtsPort tts,
  }) : _stt = stt,
       _tts = tts;

  VoiceTtsPort? _tts;
  VoiceSttPort? _stt;
  bool _autoRelisten = true;
  bool _running = false;
  bool _starting = false;
  bool _handlingTurn = false;
  int _sessionGeneration = 0;
  VoiceConversationState _state = VoiceConversationState.idle;
  String _lastTranscript = '';
  String _lastResponse = '';
  String? _errorMessage;

  /// Callback when a full voice transcription is ready.
  /// The caller should send this text to the AI and return the response text.
  Future<String> Function(String transcript)? onTranscriptionReady;

  VoiceTtsPort get tts => _tts ??= _TtsServicePort(TtsService());
  VoiceSttPort get stt => _stt ??= _SpeechServicePort(SpeechService());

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
    _sessionGeneration++;
    _errorMessage = null;
    _state = VoiceConversationState.idle;
    notifyListeners();

    tts.onStart = () {
      _state = VoiceConversationState.speaking;
      notifyListeners();
    };

    tts.onComplete = () {
      if (!_running) return;
      if (_autoRelisten) {
        // Pause briefly so the mic does not capture the speaker tail and
        // loop on our own voice.
        unawaited(() async {
          await Future<void>.delayed(const Duration(milliseconds: 800));
          if (_running && _autoRelisten) await _startListening();
        }());
      } else {
        _state = VoiceConversationState.idle;
        notifyListeners();
      }
    };

    stt.onResult = (String text, bool isFinal) {
      // Ignore anything recognised while we are speaking — that is the
      // microphone hearing our own TTS output, not the user.
      if (_state == VoiceConversationState.speaking) return;
      if (_running && !_handlingTurn && isFinal && text.trim().isNotEmpty) {
        _lastTranscript = text.trim();
        _state = VoiceConversationState.transcribing;
        notifyListeners();
        unawaited(_handleTranscript(_lastTranscript));
      }
    };

    stt.onError = (String error) {
      if (!_running) return;
      AppLogger.warn('VoiceConversation', 'Microphone error: $error');
      _errorMessage = _friendlyError(error);
      _state = VoiceConversationState.error;
      notifyListeners();
    };

    await startListening();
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
    if (!_running || _starting || _handlingTurn || stt.listening) return;
    _starting = true;
    _errorMessage = null;
    final generation = _sessionGeneration;
    _state = VoiceConversationState.listening;
    notifyListeners();
    try {
      final started = await stt.startListening();
      if (!_running || generation != _sessionGeneration) return;
      if (!started) {
        _errorMessage ??=
            'Microphone did not start. Check microphone permission and try again.';
        _state = VoiceConversationState.error;
        notifyListeners();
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
        notifyListeners();
      }
    } finally {
      _starting = false;
    }
  }

  /// Pauses the microphone without ending the conversation or discarding turns.
  Future<void> pauseListening() async {
    if (!_running) return;
    await stt.cancel();
    if (!_running) return;
    _state = VoiceConversationState.idle;
    notifyListeners();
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

  Future<void> _handleTranscript(String transcript) async {
    if (!_running || _handlingTurn) return;
    _handlingTurn = true;
    final generation = _sessionGeneration;
    if (onTranscriptionReady == null) {
      _lastResponse = 'No AI handler configured';
      _handlingTurn = false;
      _state = VoiceConversationState.idle;
      notifyListeners();
      if (_autoRelisten) await _startListening();
      return;
    }

    _state = VoiceConversationState.thinking;
    notifyListeners();

    try {
      final handler = onTranscriptionReady;
      _lastResponse = handler == null ? '' : await handler(transcript);
    } catch (error, stackTrace) {
      AppLogger.error(
        'VoiceConversation',
        'Reply handler failed',
        error,
        stackTrace,
      );
      _lastResponse = '';
    }

    _handlingTurn = false;
    if (!_running || generation != _sessionGeneration) return;
    if (_lastResponse.trim().isEmpty) {
      _errorMessage = 'I did not get a reply. You can try speaking again.';
      _state = VoiceConversationState.error;
      notifyListeners();
      return;
    }

    _state = VoiceConversationState.idle;
    notifyListeners();

    try {
      await tts.speak(_lastResponse);
    } catch (error, stackTrace) {
      AppLogger.error(
        'VoiceConversation',
        'Speech playback failed',
        error,
        stackTrace,
      );
      if (_running && generation == _sessionGeneration) {
        _errorMessage = 'Reply received, but audio playback failed.';
        _state = VoiceConversationState.error;
        notifyListeners();
      }
    }
  }

  Future<void> stopConversation() async {
    _sessionGeneration++;
    _running = false;
    _starting = false;
    _handlingTurn = false;
    await stt.cancel();
    await tts.stop();
    _errorMessage = null;
    _state = VoiceConversationState.idle;
    notifyListeners();
  }

  Future<void> toggleAutoRelisten() async {
    _autoRelisten = !_autoRelisten;
    notifyListeners();
    if (!_running) return;
    if (_autoRelisten && _state == VoiceConversationState.idle) {
      await _startListening();
    } else if (!_autoRelisten && _state == VoiceConversationState.listening) {
      await pauseListening();
    }
  }

  @override
  void dispose() {
    _running = false;
    stt.dispose();
    tts.dispose();
    super.dispose();
  }
}
