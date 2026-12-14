import 'dart:async';

import 'package:anime_waifu/services/audio_voice/tts_sentence_queue.dart';
import 'package:anime_waifu/utils/tts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> spoken;
  late Completer<void>? gate;
  late TtsSentenceQueue queue;

  setUp(() {
    spoken = <String>[];
    gate = null;
    queue = TtsSentenceQueue(
      speak: (text) async {
        spoken.add(text);
        final pending = gate;
        if (pending != null) await pending.future;
      },
    );
  });

  test('streaming chunks are split into sentences and spoken in order', () async {
    queue.start();
    queue.enqueue('Hello there. How are');
    await pumpEventQueue();
    expect(spoken, <String>['Hello there.']);

    queue.enqueue(' you? I am fine!');
    queue.flush();
    await queue.drained;

    expect(spoken, <String>['Hello there.', 'How are you?', 'I am fine!']);
  });

  test('trailing fragment is only spoken after flush', () async {
    queue.start();
    queue.enqueue('A sentence without punctuation');
    await pumpEventQueue();
    expect(spoken, isEmpty);

    queue.flush();
    await queue.drained;
    expect(spoken, <String>['A sentence without punctuation']);
  });

  test('drained waits for every queued sentence', () async {
    gate = Completer<void>();
    queue.start();
    queue.enqueue('First. Second.');
    queue.flush();

    var done = false;
    unawaited(queue.drained.then((_) => done = true));
    await pumpEventQueue();
    expect(done, isFalse);
    expect(spoken, <String>['First.']);

    gate!.complete();
    gate = null;
    await queue.drained;
    expect(done, isTrue);
    expect(spoken, <String>['First.', 'Second.']);
  });

  test('duplicate sentences are skipped within a response only', () async {
    queue.start();
    queue.beginResponse();
    queue.enqueue('I love you. I love you.');
    queue.flush();
    await queue.drained;
    expect(spoken, <String>['I love you.']);

    // A new response may repeat the same line.
    queue.beginResponse();
    queue.enqueue('I love you.');
    queue.flush();
    await queue.drained;
    expect(spoken, <String>['I love you.', 'I love you.']);
  });

  test('stop prevents remaining queued sentences from speaking', () async {
    gate = Completer<void>();
    queue.start();
    queue.enqueue('First. Second. Third.');
    queue.flush();
    await pumpEventQueue();
    expect(spoken, <String>['First.']);

    await queue.stop();
    gate!.complete();
    gate = null;
    await pumpEventQueue();

    expect(spoken, <String>['First.']);
    expect(queue.isSpeaking, isFalse);
  });

  test('markdown and code blocks are stripped before speaking', () async {
    queue.start();
    queue.enqueue('**Bold** and `code` and [link](https://x.y).');
    queue.flush();
    await queue.drained;
    expect(spoken, <String>['Bold and code and link.']);
  });

  group('Continuous TTS Streaming Session', () {
    test(
      'speaks first sentence before AI response completes and never overlaps',
      () async {
        final driver = _FakeTtsDriver(holdEachUtterance: true);
        final continuousQueue = TtsSentenceQueue(tts: driver)..start();

        continuousQueue.beginResponse(responseId: 'r1');
        continuousQueue.enqueueChunk('First sentence ready! Still ');
        await pumpEventQueue();

        expect(driver.spokenTexts, <String>['First sentence ready!']);
        expect(driver.maxConcurrent, 1);
        expect(continuousQueue.isSpeaking, isTrue);

        // Second chunk arrives while first sentence is actively speaking:
        // must NOT interrupt active playback.
        continuousQueue.enqueueChunk('streaming second sentence. Trailing');
        await pumpEventQueue();
        expect(driver.stopCalls, 0);
        expect(driver.spokenTexts, <String>['First sentence ready!']);

        // Finish generation before audio playback finishes.
        continuousQueue.finishResponse(responseId: 'r1');
        await pumpEventQueue();

        // First sentence completes -> second & third play sequentially.
        driver.releaseCurrent();
        await pumpEventQueue();
        expect(driver.spokenTexts, <String>[
          'First sentence ready!',
          'Still streaming second sentence.',
        ]);

        driver.releaseCurrent();
        await pumpEventQueue();
        driver.releaseCurrent();
        await continuousQueue.drained;

        expect(driver.spokenTexts, <String>[
          'First sentence ready!',
          'Still streaming second sentence.',
          'Trailing',
        ]);
        expect(driver.maxConcurrent, 1);
        expect(continuousQueue.isSpeaking, isFalse);
        expect(continuousQueue.isActive, isTrue);

        continuousQueue.dispose();
      },
    );

    test(
      'handles multiple consecutive AI responses indefinitely without re-activating',
      () async {
        final driver = _FakeTtsDriver();
        var starts = 0;
        var drains = 0;
        final continuousQueue = TtsSentenceQueue(tts: driver)
          ..onPlaybackStart = () {
            starts++;
          }
          ..onPlaybackDrain = () {
            drains++;
          }
          ..start();

        for (var turn = 1; turn <= 4; turn++) {
          continuousQueue.beginResponse(responseId: 'turn_$turn');
          continuousQueue.enqueueChunk('Turn $turn part one. ');
          continuousQueue.enqueueChunk('Turn $turn part two.');
          continuousQueue.finishResponse(responseId: 'turn_$turn');
          await continuousQueue.drained;
          expect(continuousQueue.isActive, isTrue);
          expect(continuousQueue.isRunning, isTrue);
          expect(continuousQueue.isSpeaking, isFalse);
        }

        expect(starts, 4);
        expect(drains, 4);
        expect(driver.spokenTexts, <String>[
          'Turn 1 part one.',
          'Turn 1 part two.',
          'Turn 2 part one.',
          'Turn 2 part two.',
          'Turn 3 part one.',
          'Turn 3 part two.',
          'Turn 4 part one.',
          'Turn 4 part two.',
        ]);
        expect(driver.maxConcurrent, 1);

        continuousQueue.dispose();
      },
    );

    test(
      'queues incoming second AI response seamlessly when first is still speaking',
      () async {
        final driver = _FakeTtsDriver(holdEachUtterance: true);
        final startedResponses = <String>[];
        final continuousQueue = TtsSentenceQueue(tts: driver)
          ..onResponseStart = startedResponses.add
          ..start();

        continuousQueue.beginResponse(responseId: 'resp_a');
        continuousQueue.enqueueChunk('Alpha one. Alpha two.');
        continuousQueue.finishResponse(responseId: 'resp_a');
        await pumpEventQueue();

        expect(driver.spokenTexts, <String>['Alpha one.']);

        // Second AI response arrives while Alpha one is still playing.
        continuousQueue.beginResponse(responseId: 'resp_b');
        continuousQueue.enqueueChunk('Beta one.');
        continuousQueue.finishResponse(responseId: 'resp_b');
        await pumpEventQueue();

        // Alpha one must NOT be interrupted.
        expect(driver.stopCalls, 0);
        expect(driver.spokenTexts, <String>['Alpha one.']);

        driver.releaseCurrent();
        await pumpEventQueue();
        expect(driver.spokenTexts, <String>['Alpha one.', 'Alpha two.']);

        driver.releaseCurrent();
        await pumpEventQueue();
        driver.releaseCurrent();
        await continuousQueue.drained;

        expect(driver.spokenTexts, <String>[
          'Alpha one.',
          'Alpha two.',
          'Beta one.',
        ]);
        expect(startedResponses, <String>['resp_a', 'resp_b']);

        continuousQueue.dispose();
      },
    );

    test(
      'strips split code blocks, markdown, URLs, emojis, and keeps abbreviations',
      () async {
        final driver = _FakeTtsDriver();
        final continuousQueue = TtsSentenceQueue(tts: driver)..start();

        continuousQueue.beginResponse(responseId: 'md_turn');
        continuousQueue.enqueueChunk('**Amazing!** Check https://example.com ✨\n');
        continuousQueue.enqueueChunk('```da');
        continuousQueue.enqueueChunk('rt\nvoid main() {}\n``');
        continuousQueue.enqueueChunk('`\nDr. Smith arrived at 5 p.m. today!');
        continuousQueue.finishResponse(responseId: 'md_turn');
        await continuousQueue.drained;

        expect(driver.spokenTexts, <String>[
          'Amazing!',
          'Check',
          'Dr. Smith arrived at 5 p.m. today!',
        ]);

        continuousQueue.dispose();
      },
    );

    test('enqueueCumulative deduplicates prefixes without losing tail', () async {
      final driver = _FakeTtsDriver();
      final continuousQueue = TtsSentenceQueue(tts: driver)..start();

      continuousQueue.beginResponse(responseId: 'cum_1');
      continuousQueue.enqueueCumulative('Hello there.');
      continuousQueue.enqueueCumulative('Hello there. How are ');
      continuousQueue.enqueueCumulative('Hello there. How are you?');
      continuousQueue.finishResponse(
        responseId: 'cum_1',
        finalFullText: 'Hello there. How are you? Welcome back.',
      );
      await continuousQueue.drained;

      expect(driver.spokenTexts, <String>[
        'Hello there.',
        'How are you?',
        'Welcome back.',
      ]);

      continuousQueue.dispose();
    });

    test(
      'preserves selected voice and speaking speed per response across turns',
      () async {
        final driver = _FakeTtsDriver();
        final continuousQueue = TtsSentenceQueue(tts: driver)..start();

        continuousQueue.beginResponse(
          responseId: 'v1',
          voiceOverride: 'en-US-AvaNeural',
          speed: 1.3,
        );
        continuousQueue.enqueueChunk('Fast Ava speaking. Second Ava sentence.');
        continuousQueue.finishResponse(responseId: 'v1');
        await continuousQueue.drained;

        continuousQueue.beginResponse(
          responseId: 'v2',
          voiceOverride: 'en-US-AndrewNeural',
          speed: 0.85,
        );
        continuousQueue.enqueueChunk('Calm Andrew speaking.');
        continuousQueue.finishResponse(responseId: 'v2');
        await continuousQueue.drained;

        expect(driver.spokenRecords, <({String text, String voice, double speed})>[
          (text: 'Fast Ava speaking.', voice: 'en-US-AvaNeural', speed: 1.3),
          (text: 'Second Ava sentence.', voice: 'en-US-AvaNeural', speed: 1.3),
          (
            text: 'Calm Andrew speaking.',
            voice: 'en-US-AndrewNeural',
            speed: 0.85,
          ),
        ]);

        continuousQueue.dispose();
      },
    );

    test(
      'pause and resume work for both in-place and fallback drivers without losing sentences',
      () async {
        // 1. In-place resumable driver
        final resumableDriver = _FakeTtsDriver(
          holdEachUtterance: true,
          supportsInPlacePause: true,
        );
        final q1 = TtsSentenceQueue(tts: resumableDriver)..start();
        q1.beginResponse(responseId: 'p1');
        q1.enqueueChunk('One. Two.');
        q1.finishResponse(responseId: 'p1');
        await pumpEventQueue();

        await q1.pause();
        expect(q1.isPaused, isTrue);
        expect(resumableDriver.isPaused, isTrue);

        // New AI text arriving while paused still queues cleanly.
        q1.beginResponse(responseId: 'p2');
        q1.enqueueChunk('Three.');
        q1.finishResponse(responseId: 'p2');
        await pumpEventQueue();
        expect(resumableDriver.spokenTexts, <String>['One.']);

        await q1.resume();
        expect(q1.isPaused, isFalse);
        resumableDriver.releaseCurrent();
        await pumpEventQueue();
        resumableDriver.releaseCurrent();
        await pumpEventQueue();
        resumableDriver.releaseCurrent();
        await q1.drained;
        expect(resumableDriver.spokenTexts, <String>['One.', 'Two.', 'Three.']);
        q1.dispose();

        // 2. Non-resumable fallback driver replays paused active sentence cleanly.
        final fallbackDriver = _FakeTtsDriver(
          holdEachUtterance: true,
          supportsInPlacePause: false,
        );
        final q2 = TtsSentenceQueue(tts: fallbackDriver)..start();
        q2.beginResponse(responseId: 'f1');
        q2.enqueueChunk('Replay me. Then next.');
        q2.finishResponse(responseId: 'f1');
        await pumpEventQueue();
        expect(fallbackDriver.spokenTexts, <String>['Replay me.']);

        await q2.pause();
        fallbackDriver.releaseCurrent();
        await pumpEventQueue();
        expect(q2.isPaused, isTrue);

        await q2.resume();
        await pumpEventQueue();
        expect(fallbackDriver.spokenTexts, <String>['Replay me.', 'Replay me.']);
        fallbackDriver.releaseCurrent();
        await pumpEventQueue();
        fallbackDriver.releaseCurrent();
        await q2.drained;
        expect(fallbackDriver.spokenTexts, <String>[
          'Replay me.',
          'Replay me.',
          'Then next.',
        ]);
        q2.dispose();
      },
    );

    test(
      'survives empty responses and driver errors while keeping session active',
      () async {
        final driver = _FakeTtsDriver(throwOnSubstring: 'boom');
        final errors = <Object>[];
        final continuousQueue = TtsSentenceQueue(tts: driver)
          ..onPlaybackError = (err, _) {
            errors.add(err);
          }
          ..start();

        // Empty / emoji / code only response produces no spoken output and keeps session active.
        continuousQueue.beginResponse(responseId: 'empty_1');
        continuousQueue.enqueueChunk('```dart\nx();\n``` 🎉');
        continuousQueue.finishResponse(responseId: 'empty_1');
        await continuousQueue.drained;
        expect(driver.spokenTexts, isEmpty);
        expect(continuousQueue.isActive, isTrue);

        // Failing sentence triggers error callback without killing later sentences or turns.
        continuousQueue.beginResponse(responseId: 'err_2');
        continuousQueue.enqueueChunk('Will boom here. Recovered sentence.');
        continuousQueue.finishResponse(responseId: 'err_2');
        await continuousQueue.drained;

        expect(errors, hasLength(1));
        expect(driver.spokenTexts, <String>['Recovered sentence.']);
        expect(continuousQueue.isActive, isTrue);

        // Next turn after interruption also resumes cleanly.
        await continuousQueue.interruptCurrent();
        expect(continuousQueue.isActive, isTrue);
        continuousQueue.beginResponse(responseId: 'ok_3');
        continuousQueue.enqueueChunk('All good now.');
        continuousQueue.finishResponse(responseId: 'ok_3');
        await continuousQueue.drained;
        expect(driver.spokenTexts, <String>[
          'Recovered sentence.',
          'All good now.',
        ]);

        continuousQueue.dispose();
      },
    );
  });
}

class _FakeTtsDriver implements TtsSpeechDriver {
  _FakeTtsDriver({
    this.holdEachUtterance = false,
    this.supportsInPlacePause = true,
    this.throwOnSubstring,
  });

  final bool holdEachUtterance;
  final bool supportsInPlacePause;
  final String? throwOnSubstring;

  final List<String> spokenTexts = <String>[];
  final List<({String text, String voice, double speed})> spokenRecords =
      <({String text, String voice, double speed})>[];

  Completer<void>? _currentGate;
  int _activeCount = 0;
  int maxConcurrent = 0;
  int stopCalls = 0;
  bool _paused = false;
  bool _speaking = false;
  String _voice = 'default';

  @override
  double speed = 1.0;

  @override
  bool get isPaused => _paused;

  @override
  bool get isSpeaking => _speaking;

  @override
  String get effectiveVoice => _voice;

  @override
  void configure({String? voiceOverride}) {
    if (voiceOverride != null && voiceOverride.isNotEmpty) {
      _voice = voiceOverride;
    }
  }

  void releaseCurrent() {
    final gate = _currentGate;
    _currentGate = null;
    if (gate != null && !gate.isCompleted) {
      gate.complete();
    }
  }

  @override
  Future<void> speakAndWait(String text, {Duration? timeout}) async {
    _activeCount++;
    if (_activeCount > maxConcurrent) maxConcurrent = _activeCount;
    _speaking = true;
    try {
      final needle = throwOnSubstring;
      if (needle != null && text.contains(needle)) {
        throw StateError('Simulated TTS failure on "$text"');
      }
      spokenTexts.add(text);
      spokenRecords.add((text: text, voice: _voice, speed: speed));
      if (holdEachUtterance) {
        final gate = Completer<void>();
        _currentGate = gate;
        await gate.future;
      }
    } finally {
      _activeCount--;
      _speaking = false;
    }
  }

  @override
  Future<bool> pause() async {
    if (!supportsInPlacePause) {
      return false;
    }
    _paused = true;
    return true;
  }

  @override
  Future<void> resume() async {
    _paused = false;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    _paused = false;
    _speaking = false;
    releaseCurrent();
  }
}
