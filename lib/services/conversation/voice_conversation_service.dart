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
}

class VoiceConversationService extends ChangeNotifier {
  static final VoiceConversationService _instance =
      VoiceConversationService._();
  factory VoiceConversationService() => _instance;
  static VoiceConversationService get instance => _instance;
  VoiceConversationService._();

  TtsService? _tts;
  SpeechService? _stt;
  bool _autoRelisten = true;
  bool _running = false;
  VoiceConversationState _state = VoiceConversationState.idle;
  String _lastTranscript = '';
  String _lastResponse = '';

  /// Callback when a full voice transcription is ready.
  /// The caller should send this text to the AI and return the response text.
  Future<String> Function(String transcript)? onTranscriptionReady;

  TtsService get tts => _tts ??= TtsService();
  SpeechService get stt => _stt ??= SpeechService();

  bool get autoRelisten => _autoRelisten;
  bool get running => _running;
  VoiceConversationState get state => _state;
  String get lastTranscript => _lastTranscript;
  String get lastResponse => _lastResponse;

  set autoRelisten(bool value) {
    _autoRelisten = value;
    notifyListeners();
  }

  Future<void> startConversation() async {
    if (_running) return;
    _running = true;
    _state = VoiceConversationState.idle;
    notifyListeners();

    tts.onStart = () {
      _state = VoiceConversationState.speaking;
      notifyListeners();
    };

    tts.onComplete = () {
      if (!_running) return;
      if (_autoRelisten) {
        _startListening();
      } else {
        _state = VoiceConversationState.idle;
        notifyListeners();
      }
    };

    stt.onResult = (String text, bool isFinal) {
      if (isFinal && text.trim().isNotEmpty) {
        _lastTranscript = text.trim();
        _state = VoiceConversationState.transcribing;
        notifyListeners();
        _handleTranscript(_lastTranscript);
      }
    };

    stt.onError = (String error) {
      AppLogger.debug('Auto', '[VoiceConversation] STT error: $error');
      if (_running && _autoRelisten) {
        Future.delayed(const Duration(milliseconds: 500), _startListening);
      }
    };

    await _startListening();
  }

  Future<void> _startListening() async {
    if (!_running) return;
    _state = VoiceConversationState.listening;
    notifyListeners();
    await stt.startListening();
  }

  Future<void> _handleTranscript(String transcript) async {
    if (onTranscriptionReady == null) {
      _lastResponse = 'No AI handler configured';
      _state = VoiceConversationState.idle;
      notifyListeners();
      if (_autoRelisten) {
        Future.delayed(const Duration(milliseconds: 500), _startListening);
      }
      return;
    }

    _state = VoiceConversationState.thinking;
    notifyListeners();

    try {
      _lastResponse = await onTranscriptionReady!(transcript);
    } catch (e, st) {
      _lastResponse = 'Error: $e';
    }

    _state = VoiceConversationState.idle;
    notifyListeners();

    if (_running && _lastResponse.trim().isNotEmpty) {
      await tts.speak(_lastResponse);
    }
  }

  Future<void> stopConversation() async {
    _running = false;
    _autoRelisten = false;
    await stt.cancel();
    await tts.stop();
    _state = VoiceConversationState.idle;
    notifyListeners();
  }

  Future<void> toggleAutoRelisten() async {
    _autoRelisten = !_autoRelisten;
    notifyListeners();
  }

  @override
  void dispose() {
    _running = false;
    stt.dispose();
    tts.dispose();
    super.dispose();
  }
}
