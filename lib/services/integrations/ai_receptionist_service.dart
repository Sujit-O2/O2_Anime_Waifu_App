import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:convert';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/core/async/safe_async.dart';
import 'package:anime_waifu/core/security/permission_request_queue.dart';
import 'package:anime_waifu/services/profile/profile_service.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';

/// On-device "AI Receptionist" — robust half-duplex loop.
///
/// When a call is auto-answered (native AutoAnswer service emits 'auto_answer'
/// event), the app:
///   1. speaks a greeting (TTS),
///   2. listens (mic / speech_to_text),
///   3. understands via Claude Opus (Anthropic) — falls back to the app's LLM,
///   4. speaks the reply (TTS),
///   5. repeats until the call ends.
///
/// NO external telephony/Vapi/Twilio backend. Audio is bridged by putting the
/// call on speakerphone (done natively) so the mic can hear the caller.
class AiReceptionistService {
  AiReceptionistService._();
  static final AiReceptionistService instance = AiReceptionistService._();

  static const _prefEnabled = 'ai_receptionist_enabled_v1';
  static const _prefCalls = 'ai_receptionist_calls_today_v1';
  static const _prefHandled = 'ai_receptionist_handled_v1';
  static const _prefTransferred = 'ai_receptionist_transferred_v1';
  static const _prefMessages = 'ai_receptionist_messages_v1';

  static final _systemPrompt =
      '''
You are the AI receptionist for "${WaifuProfiles.current.name}", a personal assistant app. A caller is
on a phone call that you (the app) auto-answered. Be concise, warm, and natural.
- Greet briefly, then ask how you can help.
- You can: answer FAQs, create reminders/tasks, take a message, check basics.
- Keep every reply under 25 words and spoken-language friendly.
- If the caller asks for a human or something you cannot do, say you will transfer the call.
Never mention you are a text AI.''';

  static final _greeting =
      "Hello, you've reached ${WaifuProfiles.current.name}'s assistant. How can I help you today?";

  bool _enabled = false;
  bool get enabled => _enabled;

  int _callsToday = 0;
  int _handled = 0;
  int _transferred = 0;
  int _messagesCount = 0;
  final List<Map<String, dynamic>> _messages = [];
  int get callsToday => _callsToday;
  int get handled => _handled;
  int get transferred => _transferred;
  int get messagesCount => _messagesCount;
  List<Map<String, dynamic>> get messages => List.unmodifiable(_messages);

  String _status = 'idle';
  String get status => _status;
  final _statusCtrl = StreamController<String>.broadcast();
  Stream<String> get statusStream => _statusCtrl.stream;

  bool _active = false;
  bool _initialized = false;
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final List<Map<String, dynamic>> _history = [];
  Completer<void>? _speakDone;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_prefEnabled) ?? false;
    _callsToday = prefs.getInt(_prefCalls) ?? 0;
    _handled = prefs.getInt(_prefHandled) ?? 0;
    _transferred = prefs.getInt(_prefTransferred) ?? 0;
    final raw = prefs.getString(_prefMessages);
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List;
        _messages.addAll(list.map((e) => Map<String, dynamic>.from(e)));
        _messagesCount = _messages.length;
      } catch (e, st) {
        AppLogger.warn('AiReceptionist', 'Caught: $e', e, st);
      }
    }
    if (_initialized) return;
    _initialized = true;
    AndroidBridge.instance.events.listen(_onEvent);
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.95);
      await _tts.setVolume(1.0);
      _tts.setCompletionHandler(() => _speakDone?.complete());
      _tts.setErrorHandler((_) => _speakDone?.complete());
    } catch (e, st) {
      AppLogger.warn('AiReceptionist', 'Caught: $e', e, st);
    }
  }

  void _onEvent(BridgeEvent e) {
    if (e.type != 'auto_answer') return;
    final state = (e.data['state'] ?? '').toString();
    if (state == 'answered') {
      _callsToday++;
      safeUnawaited(
        () => _saveStats(),
        context: 'ai_receptionist_service.saveStats',
      );
      if (_enabled) _start();
    } else if (state == 'ended') {
      _stop();
    }
  }

  Future<void> setEnabled(bool v) async {
    _enabled = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefEnabled, v);
    if (!v) _stop();
  }

  Future<void> _saveStats() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefCalls, _callsToday);
    await prefs.setInt(_prefHandled, _handled);
    await prefs.setInt(_prefTransferred, _transferred);
  }

  void _setStatus(String s) {
    _status = s;
    if (!_statusCtrl.isClosed) _statusCtrl.add(s);
  }

  Future<void> _start() async {
    if (_active) return;
    final mic = await PermissionRequestQueue.run(
      () => Permission.microphone.request(),
    );
    if (!mic.isGranted) {
      _setStatus('idle');
      return;
    }
    try {
      final ok = await _speech.initialize();
      if (!ok) {
        _setStatus('idle');
        return;
      }
    } catch (e, st) {
      AppLogger.warn('AiReceptionist', 'STT init failed: $e', e, st);
      _setStatus('idle');
      return;
    }
    _active = true;
    _history.clear();
    _setStatus('active');
    safeUnawaited(() => _session(), context: 'ai_receptionist_service.session');
  }

  void _stop() {
    _active = false;
    try {
      if (_speech.isListening) _speech.stop();
    } catch (e, st) {
      AppLogger.warn('AiReceptionist', 'Caught: $e', e, st);
    }
    try {
      _tts.stop();
    } catch (e, st) {
      AppLogger.warn('AiReceptionist', 'Caught: $e', e, st);
    }
    _speakDone?.complete();
    _setStatus('idle');
  }

  Future<void> _session() async {
    // Speak the greeting first so the caller knows to talk.
    _setStatus('speaking');
    await _speak(_greeting);

    int silentTurns = 0;
    while (_active) {
      _setStatus('listening');
      final text = await _listenOnce();
      if (!_active) break;
      if (text == null) {
        silentTurns++;
        if (silentTurns >= 6) {
          await _speak("I didn't hear anything, so I'll hang up now. Goodbye.");
          break;
        }
        continue;
      }
      silentTurns = 0;

      _setStatus('thinking');
      // Perform any concrete action the caller requested (reminder, message,
      // transfer). The note is fed to Claude so it acknowledges it naturally.
      final actionNote = await _detectAndAct(text);
      final reply = await _askAi(text, actionNote);
      if (!_active) break;
      _handled++;
      safeUnawaited(
        () => _saveStats(),
        context: 'ai_receptionist_service.saveStatsAfterTurn',
      );

      _setStatus('speaking');
      await _speak(reply);
      // Anti-echo gap: let the speaker tail fade before listening again.
      await Future.delayed(const Duration(milliseconds: 450));
    }
    if (_active) _stop();
  }

  Future<String?> _listenOnce() async {
    String? finalText;
    try {
      await _speech.listen(
        onResult: (r) {
          if (r.finalResult) finalText = r.recognizedWords;
        },
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
        cancelOnError: true,
        listenMode: stt.ListenMode.confirmation,
      );
    } catch (e, st) {
      AppLogger.warn('AiReceptionist', 'STT listen failed: $e', e, st);
      return null;
    }
    final t = (finalText ?? '').trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _speak(String text) async {
    _speakDone = Completer<void>();
    try {
      await _tts.speak(text);
      await _speakDone!.future.timeout(
        const Duration(seconds: 25),
        onTimeout: () {},
      );
    } catch (e, st) {
      AppLogger.warn('AiReceptionist', 'TTS failed: $e', e, st);
    }
  }

  Future<String> _askAi(String userText, [String? actionNote]) async {
    final content = actionNote != null
        ? '$userText\n[System: an action was already performed for the caller — '
              'acknowledge it briefly and naturally: $actionNote]'
        : userText;
    _history.add({'role': 'user', 'content': content});
    final reply = await _askClaude(content);
    _history.add({'role': 'assistant', 'content': reply});
    if (_history.length > 12) _history.removeRange(0, _history.length - 12);
    return reply;
  }

  /// Detects a concrete caller intent from the transcript and performs it:
  /// creates a calendar reminder, records a message, or counts a transfer.
  /// Returns a short note for Claude to acknowledge, or null.
  Future<String?> _detectAndAct(String text) async {
    final t = text.toLowerCase();
    if (t.contains('transfer') ||
        t.contains('human') ||
        t.contains('real person') ||
        t.contains('talk to someone') ||
        t.contains('speak to')) {
      _transferred++;
      safeUnawaited(
        () => _saveStats(),
        context: 'ai_receptionist_service.saveStats',
      );
      return 'Transferring you to a person now.';
    }
    const reminderKw = [
      'remind me to',
      'remind me',
      'remember to',
      'set a reminder',
      'reminder to',
      'note to self',
    ];
    for (final kw in reminderKw) {
      if (t.contains(kw)) {
        final detail = _stripPrefix(text, kw);
        final when = DateTime.now().add(const Duration(hours: 1));
        final ok = await AndroidBridge.instance.addCalendarEvent(
          title: detail.isNotEmpty ? detail : 'Reminder from call',
          start: when,
          end: when.add(const Duration(hours: 1)),
          description: 'Created by AI Receptionist',
        );
        _addMessage('Reminder: $detail');
        return ok
            ? 'I have set a reminder: $detail.'
            : 'I have noted your reminder: $detail.';
      }
    }
    if (t.contains('message') ||
        t.contains('leave a') ||
        (t.contains('tell') && t.contains('call'))) {
      _addMessage('Message: $text');
      return 'I have taken your message and will pass it on.';
    }
    return null;
  }

  String _stripPrefix(String text, String kw) {
    final i = text.toLowerCase().indexOf(kw);
    if (i < 0) return text;
    var r = text.substring(i + kw.length).trim();
    r = r.replaceFirst(RegExp(r'^to\s+', caseSensitive: false), '');
    return r;
  }

  void _addMessage(String m) {
    _messages.add({'t': DateTime.now().millisecondsSinceEpoch, 'text': m});
    if (_messages.length > 50) _messages.removeAt(0);
    _messagesCount = _messages.length;
    _saveMessages();
  }

  Future<void> _saveMessages() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_prefMessages, jsonEncode(_messages));
    } catch (e, st) {
      AppLogger.warn('AiReceptionist', 'Caught: $e', e, st);
    }
  }

  /// Calls Claude Opus via the Anthropic Messages API. Falls back to the app's
  /// default LLM if no Anthropic key is configured or the call fails.
  Future<String> _askClaude(String userText) async {
    final key =
        (const bool.hasEnvironment('ANTHROPIC_API_KEY')
                ? const String.fromEnvironment('ANTHROPIC_API_KEY')
                : null)
            ?.trim() ??
        '';
    if (key.isEmpty) return _askFallback();

    final model =
        ((const bool.hasEnvironment('ANTHROPIC_MODEL')
                    ? const String.fromEnvironment('ANTHROPIC_MODEL')
                    : null)
                ?.trim()
                .isNotEmpty ??
            false)
        ? const String.fromEnvironment('ANTHROPIC_MODEL')
        : 'claude-opus-4-20250514';

    final messages = AiRequestContextLimiter.limitConversationText(
      _history
          .where((m) => m['role'] != 'system')
          .map((m) => {'role': m['role'], 'content': m['content']})
          .toList(),
    );

    try {
      final profileStyle = await ProfileService.instance
          .getActiveConversationStyle();
      final systemPrompt = profileStyle == null
          ? _systemPrompt
          : '$_systemPrompt\n\n$profileStyle';
      final resp = await secureHttpClient
          .post(
            Uri.parse('https://api.anthropic.com/v1/messages'),
            headers: {
              'x-api-key': key,
              'anthropic-version': '2023-06-01',
              'content-type': 'application/json',
            },
            body: jsonEncode({
              'model': model,
              'max_tokens': 300,
              'system': systemPrompt,
              'messages': messages,
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final blocks = data['content'];
        if (blocks is List) {
          final txt = blocks.whereType<Map<String, dynamic>>().firstWhere(
            (c) => c['type'] == 'text',
            orElse: () => <String, dynamic>{},
          )['text'];
          final out = (txt ?? '').toString().trim();
          if (out.isNotEmpty) return out;
        }
      }
    } catch (e, st) {
      AppLogger.warn(
        'AiReceptionist',
        'Anthropic API failed, using fallback: $e',
        e,
        st,
      );
    }
    return _askFallback();
  }

  Future<String> _askFallback() async {
    try {
      final messages = <Map<String, dynamic>>[
        {'role': 'system', 'content': _systemPrompt},
        ..._history,
      ];
      final reply = await ApiService().sendConversation(messages);
      return reply.trim().isEmpty
          ? 'Sorry, can you repeat that?'
          : reply.trim();
    } catch (e, st) {
      AppLogger.warn('AiReceptionist', 'Fallback LLM failed: $e', e, st);
      return "Sorry, I didn't catch that. Could you repeat?";
    }
  }
}
