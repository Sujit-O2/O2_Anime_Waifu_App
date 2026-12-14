import 'dart:async';

import 'package:anime_waifu/services/conversation/voice_conversation_service.dart';
import 'package:anime_waifu/utils/stt.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStt implements VoiceSttPort {
  @override
  bool listening = false;

  @override
  void Function(String, bool)? onResult;

  @override
  void Function(String)? onError;

  @override
  void Function(String)? onStatus;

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

  /// Emulates the Android plugin: final result, then the session ends.
  void emitFinal(String text) {
    listening = false;
    onResult?.call(text, true);
    onStatus?.call('done');
  }

  void emitPartial(String text) => onResult?.call(text, false);

  /// Emulates an Android recogniser timeout without a transcript.
  void emitSessionEnd() {
    listening = false;
    onStatus?.call('done');
  }
}

class _FakeTts implements VoiceTtsPort {
  @override
  void Function()? onStart;

  @override
  void Function()? onComplete;

  final List<String> spoken = <String>[];
  int stops = 0;

  /// When set, [speakAndWait] blocks until the test completes it.
  Completer<void>? gate;

  @override
  Future<void> speak(String text) async {
    spoken.add(text);
    onStart?.call();
    onComplete?.call();
  }

  @override
  Future<void> speakAndWait(String text) async {
    spoken.add(text);
    onStart?.call();
    final pending = gate;
    if (pending != null) await pending.future;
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
    service = VoiceConversationService.forTest(
      stt: stt,
      tts: tts,
      // Keep the loop's echo guard short in tests.
      echoGuardDelay: const Duration(milliseconds: 10),
      restartDelay: const Duration(milliseconds: 10),
    );
  });

  tearDown(() async {
    await service.stopConversation();
    service.dispose();
  });

  Future<void> settle() async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
    await pumpEventQueue();
  }

  test('the silence contract is 3 seconds', () {
    expect(VoiceConversationService.silenceTimeout, const Duration(seconds: 3));
    expect(SpeechService.silencePauseDuration, const Duration(seconds: 3));
  });

  test('voice turns are spoken and auto-listen resumes after each reply', () async {
    service.onTranscriptionReady = (transcript) async =>
        'Reply to $transcript';

    await service.startConversation();
    expect(service.running, isTrue);
    expect(service.state, VoiceConversationState.listening);

    stt.emitFinal('hello');
    await settle();

    expect(service.lastTranscript, 'hello');
    expect(service.lastResponse, 'Reply to hello');
    expect(tts.spoken, <String>['Reply to hello']);
    expect(stt.starts, 2, reason: 'TTS completion starts the next turn');
    expect(service.state, VoiceConversationState.listening);
  });

  test('five consecutive conversations without manual mic activation', () async {
    var replies = 0;
    service.onTranscriptionReady = (transcript) async {
      replies++;
      return 'Reply $replies to $transcript';
    };

    await service.startConversation();
    expect(stt.starts, 1);

    for (var turn = 1; turn <= 5; turn++) {
      stt.emitFinal('turn $turn');
      await settle();

      expect(service.lastTranscript, 'turn $turn');
      expect(service.lastResponse, 'Reply $turn to turn $turn');
      expect(
        stt.starts,
        turn + 1,
        reason: 'the mic must reopen automatically after turn $turn',
      );
      expect(service.state, VoiceConversationState.listening);
      expect(service.running, isTrue);
    }

    expect(tts.spoken.length, 5);
    expect(replies, 5);
  });

  test('microphone stays closed while TTS is speaking', () async {
    tts.gate = Completer<void>();
    service.onTranscriptionReady = (_) async => 'A spoken reply.';

    await service.startConversation();
    stt.emitFinal('hello');
    await pumpEventQueue();

    expect(tts.spoken, isNotEmpty);
    expect(stt.listening, isFalse);
    expect(stt.starts, 1, reason: 'no mic restart while speaking');

    tts.gate!.complete();
    await settle();
    expect(stt.starts, 2, reason: 'mic resumes only after playback ends');
  });

  test('multi-sentence replies are fully spoken by the sentence queue', () async {
    service.onTranscriptionReady =
        (_) async => 'First sentence. Second sentence! Third?';

    await service.startConversation();
    stt.emitFinal('hello');
    await settle();

    expect(tts.spoken, <String>['First sentence.', 'Second sentence!', 'Third?']);
  });

  test('duplicate final results are not submitted twice', () async {
    var calls = 0;
    service.onTranscriptionReady = (_) async {
      calls++;
      return 'ok';
    };

    await service.startConversation();
    stt.emitFinal('hello');
    await settle();
    expect(calls, 1);

    // Android can replay the same final within the duplicate window.
    stt.emitFinal('hello');
    await settle();
    expect(calls, 1, reason: 'duplicate final must be dropped');

    stt.emitFinal('something else');
    await settle();
    expect(calls, 2);
  });

  test('recogniser session timeout reopens the mic automatically', () async {
    await service.startConversation();
    expect(stt.starts, 1);

    stt.emitSessionEnd();
    await settle();

    expect(stt.starts, 2);
    expect(service.running, isTrue);
  });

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

  test('microphone failures are visible and a later retry can recover', () async {
    stt.allowStart = false;

    await service.startConversation();

    expect(service.state, VoiceConversationState.error);
    expect(service.errorMessage, contains('Microphone access is blocked'));

    stt.allowStart = true;
    await service.startListening();

    expect(service.state, VoiceConversationState.listening);
    expect(service.errorMessage, isNull);
  });

  test('ending a session cancels capture and stops audio playback', () async {
    await service.startConversation();

    await service.stopConversation();

    expect(service.running, isFalse);
    expect(service.state, VoiceConversationState.idle);
    expect(stt.cancels, 1);
    expect(tts.stops, 1);
  });

  test('session survives a turn with no AI reply', () async {
    service.onTranscriptionReady = (_) async => '';

    await service.startConversation();
    stt.emitFinal('hello');
    await pumpEventQueue();

    expect(service.state, VoiceConversationState.error);
    expect(service.errorMessage, isNotNull);
    expect(service.running, isTrue);

    await settle();
    expect(stt.starts, 2, reason: 'mic retries even when the reply is empty');
  });

  test(
    'streaming AI responses start speaking on first sentence and complete five consecutive turns',
    () async {
      final streamControllers = <int, StreamController<String>>{};
      var turnSeq = 0;

      service.onTranscriptionStream = (transcript) {
        turnSeq++;
        final c = StreamController<String>();
        addTearDown(c.close);
        streamControllers[turnSeq] = c;
        return c.stream;
      };

      await service.startConversation();
      expect(stt.starts, 1);

      for (var turn = 1; turn <= 5; turn++) {
        tts.gate = Completer<void>();
        stt.emitFinal('streaming prompt $turn');
        await pumpEventQueue();

        // Mic must be closed immediately as turn begins.
        expect(stt.listening, isFalse);
        final ctrl = streamControllers[turn]!;

        // Emit first sentence before AI finishes streaming.
        ctrl.add('First sentence $turn! Second ');
        await pumpEventQueue();

        expect(
          tts.spoken,
          contains('First sentence $turn!'),
          reason: 'first sentence must start speaking before stream ends',
        );
        expect(stt.listening, isFalse);
        expect(service.state, VoiceConversationState.speaking);

        // Emit second sentence and finish AI stream while first sentence still plays.
        ctrl.add('sentence $turn.');
        await ctrl.close();
        await pumpEventQueue();

        // Release first sentence -> second sentence plays -> TTS drains -> STT resumes.
        tts.gate!.complete();
        tts.gate = null;
        await settle();

        expect(tts.spoken, contains('Second sentence $turn.'));
        expect(service.running, isTrue);
        expect(service.state, VoiceConversationState.listening);
        expect(
          stt.starts,
          turn + 1,
          reason: 'STT must auto-restart after turn $turn TTS drain',
        );
      }
    },
  );

  test(
    'Android speech_timeout recovers silently without flashing error and ignores stale TTS-window errors',
    () async {
      await service.startConversation();
      expect(stt.starts, 1);

      stt.listening = false;
      stt.onError?.call('error_speech_timeout');
      expect(service.state, VoiceConversationState.listening);
      expect(service.errorMessage, isNull);

      await settle();
      expect(stt.starts, 2);

      // Errors arriving while TTS is active must not clobber speaking state.
      tts.gate = Completer<void>();
      service.onTranscriptionReady = (_) async => 'Speaking smoothly.';
      stt.emitFinal('check errors');
      await pumpEventQueue();
      expect(service.state, VoiceConversationState.speaking);

      stt.onError?.call('error_no_match');
      expect(service.state, VoiceConversationState.speaking);
      expect(service.errorMessage, isNull);

      tts.gate!.complete();
      await settle();
    },
  );

  test('lifecycle suspend and resume keep continuous session intact', () async {
    await service.startConversation();
    expect(stt.starts, 1);
    expect(stt.listening, isTrue);

    await service.suspendConversation();
    expect(stt.listening, isFalse);
    expect(service.running, isTrue);

    await service.resumeConversation();
    expect(stt.listening, isTrue);
    expect(stt.starts, 2);
  });

  test('permission denial surfaces friendly error and allows retry once granted', () async {
    var granted = false;
    service.checkMicPermission = () async => granted;

    await service.startConversation();
    expect(service.state, VoiceConversationState.error);
    expect(service.errorMessage, contains('Microphone access is blocked'));
    expect(stt.starts, 0);

    granted = true;
    await service.startListening();
    expect(service.state, VoiceConversationState.listening);
    expect(service.errorMessage, isNull);
    expect(stt.starts, 1);
  });
}
