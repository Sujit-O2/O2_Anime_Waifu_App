import 'package:anime_waifu/services/conversation/voice_conversation_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStt implements VoiceSttPort {
  @override
  bool listening = false;

  @override
  void Function(String, bool)? onResult;

  @override
  void Function(String)? onError;

  bool allowStart = true;
  int starts = 0;
  int cancels = 0;

  @override
  Future<bool> startListening() async {
    starts++;
    listening = allowStart;
    if (!allowStart) {
      onError?.call('permission_denied');
    }
    return allowStart;
  }

  @override
  Future<void> cancel() async {
    cancels++;
    listening = false;
  }

  @override
  void dispose() {}

  void emitFinal(String text) {
    listening = false;
    onResult?.call(text, true);
  }
}

class _FakeTts implements VoiceTtsPort {
  @override
  void Function()? onStart;

  @override
  void Function()? onComplete;

  final List<String> spoken = <String>[];
  int stops = 0;

  @override
  Future<void> speak(String text) async {
    spoken.add(text);
    onStart?.call();
    onComplete?.call();
  }

  @override
  Future<void> stop() async {
    stops++;
  }

  @override
  void dispose() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeStt stt;
  late _FakeTts tts;
  late VoiceConversationService service;

  setUp(() {
    stt = _FakeStt();
    tts = _FakeTts();
    service = VoiceConversationService.forTest(stt: stt, tts: tts);
  });

  test(
    'voice turns are spoken and auto-listen resumes after each reply',
    () async {
      service.onTranscriptionReady = (transcript) async =>
          'Reply to $transcript';

      await service.startConversation();
      expect(service.running, isTrue);
      expect(service.state, VoiceConversationState.listening);

      stt.emitFinal('hello');
      await pumpEventQueue();
      // Auto-relisen now waits out the speaker-echo guard before reopening
      // the microphone.
      await Future<void>.delayed(const Duration(milliseconds: 900));
      await pumpEventQueue();

      expect(service.lastTranscript, 'hello');
      expect(service.lastResponse, 'Reply to hello');
      expect(tts.spoken, <String>['Reply to hello']);
      expect(stt.starts, 2, reason: 'TTS completion starts the next turn');
      expect(service.state, VoiceConversationState.listening);
    },
  );

  test('auto-listen can be paused and manually resumed', () async {
    await service.startConversation();
    await service.toggleAutoRelisten();

    expect(service.autoRelisten, isFalse);
    expect(service.state, VoiceConversationState.idle);
    expect(stt.listening, isFalse);
    expect(stt.cancels, 1);

    await service.startListening();
    expect(service.state, VoiceConversationState.listening);
    expect(stt.starts, 2);
  });

  test(
    'microphone failures are visible and a later retry can recover',
    () async {
      stt.allowStart = false;

      await service.startConversation();

      expect(service.state, VoiceConversationState.error);
      expect(service.errorMessage, contains('Microphone access is blocked'));

      stt.allowStart = true;
      await service.startListening();

      expect(service.state, VoiceConversationState.listening);
      expect(service.errorMessage, isNull);
    },
  );

  test('ending a session cancels capture and stops audio playback', () async {
    await service.startConversation();

    await service.stopConversation();

    expect(service.running, isFalse);
    expect(service.state, VoiceConversationState.idle);
    expect(stt.cancels, 1);
    expect(tts.stops, 1);
  });
}
