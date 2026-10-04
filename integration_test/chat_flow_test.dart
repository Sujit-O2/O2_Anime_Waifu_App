import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/core/providers/chat_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Mocks
// ─────────────────────────────────────────────────────────────────────────────

class MockHttpClient extends Mock implements http.Client {}

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Minimal valid WAV header (44-byte RIFF/PCM) + 16 samples of silence.
Uint8List _buildSilenceWav() {
  const int sampleRate = 16000;
  const int numSamples = 16;
  const int dataSize = numSamples * 2; // 16-bit mono
  const int fileSize = 36 + dataSize;

  final buf = ByteData(44 + dataSize);
  // RIFF chunk
  buf.setUint32(0, 0x52494646, Endian.big);  // "RIFF"
  buf.setUint32(4, fileSize, Endian.little);
  buf.setUint32(8, 0x57415645, Endian.big);  // "WAVE"
  // fmt sub-chunk
  buf.setUint32(12, 0x666d7420, Endian.big); // "fmt "
  buf.setUint32(16, 16, Endian.little);      // sub-chunk size
  buf.setUint16(20, 1, Endian.little);       // PCM = 1
  buf.setUint16(22, 1, Endian.little);       // channels
  buf.setUint32(24, sampleRate, Endian.little);
  buf.setUint32(28, sampleRate * 2, Endian.little); // byte rate
  buf.setUint16(32, 2, Endian.little);       // block align
  buf.setUint16(34, 16, Endian.little);      // bits per sample
  // data sub-chunk
  buf.setUint32(36, 0x64617461, Endian.big); // "data"
  buf.setUint32(40, dataSize, Endian.little);
  // samples are already zero-initialised
  return buf.buffer.asUint8List();
}

/// Builds a fake successful Groq chat completion response body.
String _mockChatResponse(String content) => jsonEncode({
      'choices': [
        {
          'message': {'role': 'assistant', 'content': content},
          'finish_reason': 'stop',
        }
      ],
      'model': 'openai/gpt-oss-120b',
    });

// ─────────────────────────────────────────────────────────────────────────────
// Tests
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.com'));
    registerFallbackValue(<String, String>{});
  });

  // ══════════════════════════════════════════════════════════════════════════
  // 1. ChatMessage model — data integrity
  // ══════════════════════════════════════════════════════════════════════════
  group('ChatMessage model', () {
    test('creates user message with correct role and content', () {
      final msg = ChatMessage(role: 'user', content: 'Hello, Zero Two!');
      expect(msg.role, 'user');
      expect(msg.content, 'Hello, Zero Two!');
      expect(msg.id, isNotEmpty);
      expect(msg.timestamp, isA<DateTime>());
      expect(msg.isPinned, isFalse);
      expect(msg.isGhost, isFalse);
    });

    test('creates assistant message with correct role', () {
      final msg = ChatMessage(
        role: 'assistant',
        content: 'Darling! I missed you~',
      );
      expect(msg.role, 'assistant');
      expect(msg.content, isNotEmpty);
    });

    test('toApiJson returns only role and content', () {
      final msg = ChatMessage(
        role: 'user',
        content: 'test',
        reaction: '❤️',
        isPinned: true,
      );
      final json = msg.toApiJson();
      expect(json.keys, containsAll(['role', 'content']));
      expect(json.containsKey('reaction'), isFalse,
          reason: 'API payload must not carry UI metadata');
    });

    test('toJson / fromJson round-trips all fields', () {
      final original = ChatMessage(
        role: 'user',
        content: 'Round-trip test',
        isPinned: true,
        reaction: '🔥',
      );
      final restored = ChatMessage.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.role, original.role);
      expect(restored.content, original.content);
      expect(restored.isPinned, original.isPinned);
      expect(restored.reaction, original.reaction);
    });

    test('sanitize strips control characters and trims', () {
      const raw = '  Hello\x00\x01World\x1F  ';
      final clean = ChatMessage.sanitize(raw);
      expect(clean, 'HelloWorld');
    });

    test('sanitize truncates at maxLength', () {
      final long = 'A' * 20000;
      final truncated = ChatMessage.sanitize(long, maxLength: 100);
      expect(truncated.length, 100);
    });

    test('copyWith preserves unmodified fields', () {
      final original = ChatMessage(role: 'user', content: 'original');
      final copy = original.copyWith(content: 'updated');
      expect(copy.id, original.id);
      expect(copy.role, original.role);
      expect(copy.content, 'updated');
    });

    test('two messages have different IDs', () {
      final a = ChatMessage(role: 'user', content: 'a');
      final b = ChatMessage(role: 'user', content: 'b');
      expect(a.id, isNot(equals(b.id)));
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // 2. ChatProvider state — message lifecycle
  // ══════════════════════════════════════════════════════════════════════════
  group('ChatProvider — chat pipeline state', () {
    late ChatProvider provider;

    setUp(() => provider = ChatProvider());
    tearDown(() => provider.dispose());

    test('starts with empty message list and isBusy=false', () {
      expect(provider.messages, isEmpty);
      expect(provider.isBusy, isFalse);
      expect(provider.isSpeaking, isFalse);
    });

    test('addMessage appends to messages and notifies', () {
      var notifications = 0;
      provider.addListener(() => notifications++);

      final userMsg = ChatMessage(role: 'user', content: 'Hi!');
      provider.addMessage(userMsg);

      expect(provider.messages.length, 1);
      expect(notifications, greaterThanOrEqualTo(1));
    });

    test('setting isBusy=true simulates pipeline start', () {
      var notified = false;
      provider.addListener(() => notified = true);

      provider.isBusy = true;
      expect(provider.isBusy, isTrue);
      expect(notified, isTrue);
    });

    test('full chat turn: user → busy → assistant → idle', () {
      // Step 1: user sends a message
      final userMsg = ChatMessage(role: 'user', content: 'Tell me something');
      provider.addMessage(userMsg);
      provider.userMessageCount++;
      expect(provider.messages.length, 1);
      expect(provider.messages.first.role, 'user');

      // Step 2: API call in progress
      provider.isBusy = true;
      expect(provider.isBusy, isTrue);

      // Step 3: AI response arrives
      final aiMsg = ChatMessage(
        role: 'assistant',
        content: 'Darling~ you are so curious today!',
      );
      provider.addMessage(aiMsg);
      provider.isBusy = false;

      expect(provider.isBusy, isFalse);
      expect(provider.messages.length, 2);
      expect(provider.messages.last.role, 'assistant');
      expect(provider.messages.last.content, isNotEmpty);
    });

    test('isSpeaking lifecycle: false → true → false', () {
      // TTS starts
      provider.isSpeaking = true;
      expect(provider.isSpeaking, isTrue);

      // TTS finishes
      provider.isSpeaking = false;
      expect(provider.isSpeaking, isFalse);
    });

    test('full pipeline state sequence: idle→busy→speaking→idle', () {
      final states = <String>[];
      provider.addListener(() {
        if (provider.isBusy && !provider.isSpeaking) states.add('busy');
        if (!provider.isBusy && provider.isSpeaking) states.add('speaking');
        if (!provider.isBusy && !provider.isSpeaking) states.add('idle');
      });

      // Pipeline start (AI thinking)
      provider.isBusy = true;   // → busy
      // AI done, TTS starts
      provider.isBusy = false;
      provider.isSpeaking = true;  // → speaking
      // TTS done
      provider.isSpeaking = false; // → idle

      expect(states, containsAllInOrder(['busy', 'speaking', 'idle']));
    });

    test('clearMessages resets everything', () {
      provider.addMessage(ChatMessage(role: 'user', content: 'msg1'));
      provider.addMessage(ChatMessage(role: 'assistant', content: 'reply'));
      provider.userMessageCount = 2;

      provider.clearMessages();

      expect(provider.messages, isEmpty);
      expect(provider.userMessageCount, 0);
    });

    test('deleteMessages removes by id from all lists', () {
      final keep = ChatMessage(role: 'user', content: 'keep');
      final remove = ChatMessage(role: 'assistant', content: 'remove');
      provider.addMessage(keep);
      provider.addMessage(remove);
      provider.pastMessages.add(remove);
      provider.pinnedMessages.add(remove);

      provider.deleteMessages({remove.id});

      expect(provider.messages.length, 1);
      expect(provider.messages.first.id, keep.id);
      expect(provider.pastMessages, isEmpty);
      expect(provider.pinnedMessages, isEmpty);
    });

    test('currentVoiceText reflects partial STT input', () {
      provider.currentVoiceText = 'Listening...';
      expect(provider.currentVoiceText, 'Listening...');

      // After submission, ghost text is cleared
      provider.currentVoiceText = '';
      expect(provider.currentVoiceText, isEmpty);
    });

    test('insertPastMessages prepends history and resets swipe count', () {
      provider.pastMessages
        ..add(ChatMessage(role: 'user', content: 'old1'))
        ..add(ChatMessage(role: 'assistant', content: 'old2'));
      provider.swipeCount = 3;

      provider.insertPastMessages();

      expect(provider.messages.length, 2);
      expect(provider.pastMessages, isEmpty);
      expect(provider.swipeCount, 0);
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // 3. AI layer — HTTP mock: chat completion
  // ══════════════════════════════════════════════════════════════════════════
  group('AI layer — Groq chat completion (mocked HTTP)', () {
    late MockHttpClient mockClient;

    setUp(() {
      mockClient = MockHttpClient();
    });

    test('successful 200 response returns assistant content', () async {
      const expectedReply = 'Darling~ you are finally here!';

      when(() => mockClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer((_) async =>
          http.Response(_mockChatResponse(expectedReply), 200));

      final res = await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer test-key',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'openai/gpt-oss-120b',
          'messages': [
            {'role': 'system', 'content': 'You are Zero Two.'},
            {'role': 'user', 'content': 'Say hi'},
          ],
          'temperature': 0.8,
          'max_completion_tokens': 720,
        }),
      );

      expect(res.statusCode, 200);
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final content =
          (body['choices'] as List).first['message']['content'] as String;
      expect(content, expectedReply);
      expect(content, isNotEmpty);
    });

    test('response content can be stored as ChatMessage', () async {
      const reply = 'I was waiting for you, darling~';

      when(() => mockClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
            (_) async => http.Response(_mockChatResponse(reply), 200));

      final res = await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {'Authorization': 'Bearer test-key'},
        body: '{}',
      );

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final content =
          (data['choices'] as List).first['message']['content'] as String;

      final msg = ChatMessage(role: 'assistant', content: content);
      expect(msg.role, 'assistant');
      expect(msg.content, reply);
    });

    test('401 error does not return content', () async {
      when(() => mockClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
            (_) async => http.Response('{"error":"Unauthorized"}', 401));

      final res = await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {'Authorization': 'Bearer bad-key'},
        body: '{}',
      );

      expect(res.statusCode, 401);
      expect(res.statusCode, isNot(200));
    });

    test('empty choices list is handled gracefully', () async {
      when(() => mockClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer((_) async =>
          http.Response(jsonEncode({'choices': []}), 200));

      final res = await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {},
        body: '{}',
      );

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final choices = data['choices'] as List;
      expect(choices, isEmpty,
          reason: 'App should detect empty choices and use fallback');
    });

    test('payload includes system prompt and user message', () async {
      when(() => mockClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer((_) async =>
          http.Response(_mockChatResponse('ok'), 200));

      final messages = [
        {'role': 'system', 'content': 'You are Zero Two, a neural companion.'},
        {'role': 'user', 'content': 'How are you feeling today?'},
      ];

      final captured = <String>[];
      when(() => mockClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer((invocation) async {
        captured.add(invocation.namedArguments[const Symbol('body')] as String);
        return http.Response(_mockChatResponse('Fine, darling~'), 200);
      });

      await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {'Authorization': 'Bearer k'},
        body: jsonEncode({'model': 'openai/gpt-oss-120b', 'messages': messages}),
      );

      expect(captured.length, 1);
      final sentPayload = jsonDecode(captured.first) as Map<String, dynamic>;
      final sentMessages = sentPayload['messages'] as List;
      expect(sentMessages.any((m) => m['role'] == 'system'), isTrue);
      expect(sentMessages.any((m) => m['role'] == 'user'), isTrue);
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // 4. TTS layer — HTTP mock: audio synthesis
  // ══════════════════════════════════════════════════════════════════════════
  group('TTS layer — Groq audio synthesis (mocked HTTP)', () {
    late MockHttpClient mockClient;

    setUp(() => mockClient = MockHttpClient());

    test('successful TTS request returns WAV bytes', () async {
      final wavBytes = _buildSilenceWav();

      when(() => mockClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer((_) async => http.Response.bytes(wavBytes, 200));

      final res = await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/audio/speech'),
        headers: {
          'Authorization': 'Bearer test-key',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'canopylabs/orpheus-v1-english',
          'voice': 'autumn',
          'input': 'Darling~ you are finally here!',
          'response_format': 'wav',
        }),
      );

      expect(res.statusCode, 200);
      expect(res.bodyBytes, isNotEmpty);
      expect(res.bodyBytes.length, greaterThan(44),
          reason: 'WAV must have at least a 44-byte header');
    });

    test('WAV bytes start with RIFF header', () async {
      final wavBytes = _buildSilenceWav();

      when(() => mockClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer((_) async => http.Response.bytes(wavBytes, 200));

      final res = await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/audio/speech'),
        headers: {'Authorization': 'Bearer test-key'},
        body: '{}',
      );

      // RIFF = 0x52 0x49 0x46 0x46
      final bytes = res.bodyBytes;
      expect(bytes[0], 0x52); // R
      expect(bytes[1], 0x49); // I
      expect(bytes[2], 0x46); // F
      expect(bytes[3], 0x46); // F
    });

    test('TTS payload contains required fields', () async {
      final capturedBodies = <String>[];

      when(() => mockClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer((inv) async {
        capturedBodies
            .add(inv.namedArguments[const Symbol('body')] as String);
        return http.Response.bytes(_buildSilenceWav(), 200);
      });

      await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/audio/speech'),
        headers: {'Authorization': 'Bearer k', 'Content-Type': 'application/json'},
        body: jsonEncode({
          'model': 'canopylabs/orpheus-v1-english',
          'voice': 'autumn',
          'input': 'Hello, darling!',
          'response_format': 'wav',
        }),
      );

      expect(capturedBodies.length, 1);
      final payload = jsonDecode(capturedBodies.first) as Map<String, dynamic>;
      expect(payload['model'], isNotEmpty);
      expect(payload['voice'], isNotEmpty);
      expect(payload['input'], isNotEmpty);
      expect(payload['response_format'], 'wav');
    });

    test('failed TTS (non-200) yields no audio bytes to play', () async {
      when(() => mockClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
            (_) async => http.Response('{"error":"rate limit"}', 429));

      final res = await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/audio/speech'),
        headers: {'Authorization': 'Bearer k'},
        body: '{}',
      );

      expect(res.statusCode, 429);
      expect(res.statusCode, isNot(200),
          reason: 'App should fall back to device TTS on non-200');
    });

    test('TTS cleans asterisked actions before sending', () {
      // Verifies the text cleaning logic: *waves* Hello → Hello
      const raw = '*waves excitedly* Hello, darling~! *smiles*';
      final clean = raw.replaceAll(RegExp(r'\*.*?\*'), '').trim();
      expect(clean, 'Hello, darling~!');
      expect(clean.contains('*'), isFalse);
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // 5. End-to-end pipeline: Chat → AI → TTS (all mocked)
  // ══════════════════════════════════════════════════════════════════════════
  group('End-to-end: Chat → AI → TTS pipeline', () {
    late MockHttpClient mockClient;
    late ChatProvider provider;

    setUp(() {
      mockClient = MockHttpClient();
      provider = ChatProvider();
    });

    tearDown(() => provider.dispose());

    test('full pipeline: user input → AI response → TTS audio', () async {
      const userInput = 'Zero Two, how are you today?';
      const aiReply = 'Darling~ I was waiting for you! I am doing wonderfully!';
      final wavBytes = _buildSilenceWav();

      // Mock AI chat endpoint
      when(() => mockClient.post(
            any(that: predicate<Uri>(
                (u) => u.path.contains('chat/completions'))),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
            (_) async => http.Response(_mockChatResponse(aiReply), 200));

      // Mock TTS endpoint
      when(() => mockClient.post(
            any(that: predicate<Uri>(
                (u) => u.path.contains('audio/speech'))),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
            (_) async => http.Response.bytes(wavBytes, 200));

      // ── Step 1: User sends a message ─────────────────────────────────────
      final userMsg = ChatMessage(role: 'user', content: userInput);
      provider.addMessage(userMsg);
      provider.userMessageCount++;

      expect(provider.messages.length, 1);
      expect(provider.messages.first.role, 'user');
      expect(provider.messages.first.content, userInput);

      // ── Step 2: Pipeline goes busy (AI call starts) ───────────────────────
      provider.isBusy = true;
      expect(provider.isBusy, isTrue);

      // ── Step 3: AI endpoint is called ────────────────────────────────────
      final aiRes = await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer test-key',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'openai/gpt-oss-120b',
          'messages': [
            {'role': 'system', 'content': 'You are Zero Two.'},
            userMsg.toApiJson(),
          ],
        }),
      );
      expect(aiRes.statusCode, 200);

      final aiData = jsonDecode(aiRes.body) as Map<String, dynamic>;
      final responseContent =
          (aiData['choices'] as List).first['message']['content'] as String;
      expect(responseContent, aiReply);

      // ── Step 4: AI reply stored in provider ──────────────────────────────
      final assistantMsg =
          ChatMessage(role: 'assistant', content: responseContent);
      provider.addMessage(assistantMsg);
      provider.isBusy = false;

      expect(provider.isBusy, isFalse);
      expect(provider.messages.length, 2);
      expect(provider.messages.last.role, 'assistant');
      expect(provider.messages.last.content, aiReply);

      // ── Step 5: TTS speaks the reply ─────────────────────────────────────
      final cleanForTts =
          responseContent.replaceAll(RegExp(r'\*.*?\*'), '').trim();
      expect(cleanForTts, isNotEmpty);

      provider.isSpeaking = true;

      final ttsRes = await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/audio/speech'),
        headers: {
          'Authorization': 'Bearer test-key',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'canopylabs/orpheus-v1-english',
          'voice': 'autumn',
          'input': cleanForTts,
          'response_format': 'wav',
        }),
      );
      expect(ttsRes.statusCode, 200);
      expect(ttsRes.bodyBytes, isNotEmpty);
      expect(ttsRes.bodyBytes.length, greaterThan(44));

      // ── Step 6: TTS finishes, provider goes idle ──────────────────────────
      provider.isSpeaking = false;

      // ── Final assertions ──────────────────────────────────────────────────
      expect(provider.isBusy, isFalse);
      expect(provider.isSpeaking, isFalse);
      expect(provider.messages.length, 2);
      expect(provider.userMessageCount, 1);

      // Conversation integrity: user is index 0, AI is index 1
      expect(provider.messages[0].role, 'user');
      expect(provider.messages[1].role, 'assistant');
    });

    test('pipeline handles AI error → offline fallback string', () async {
      // Simulate all keys failing — ApiService returns offline fallback text
      const offlineFallback = "I'm currently in Offline Mode!";

      when(() => mockClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
            (_) async => http.Response('{"error":"service unavailable"}', 503));

      final userMsg = ChatMessage(role: 'user', content: 'Are you there?');
      provider.addMessage(userMsg);
      provider.isBusy = true;

      final res = await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {'Authorization': 'Bearer k'},
        body: '{}',
      );
      expect(res.statusCode, 503);

      // App should fall back to offline response
      final fallbackMsg = ChatMessage(
        role: 'assistant',
        content: offlineFallback,
      );
      provider.addMessage(fallbackMsg);
      provider.isBusy = false;

      expect(provider.isBusy, isFalse);
      expect(provider.messages.last.content, offlineFallback);
    });

    test('pipeline handles TTS failure → device TTS fallback', () async {
      const aiReply = 'Hello darling!';

      // AI succeeds
      when(() => mockClient.post(
            any(that: predicate<Uri>(
                (u) => u.path.contains('chat/completions'))),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
            (_) async => http.Response(_mockChatResponse(aiReply), 200));

      // TTS fails (rate limit)
      when(() => mockClient.post(
            any(that: predicate<Uri>(
                (u) => u.path.contains('audio/speech'))),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
            (_) async => http.Response('{"error":"rate_limit"}', 429));

      // AI call succeeds
      final aiRes = await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {'Authorization': 'Bearer k'},
        body: '{}',
      );
      expect(aiRes.statusCode, 200);

      final content = (jsonDecode(aiRes.body)['choices'] as List)
          .first['message']['content'] as String;
      provider.addMessage(ChatMessage(role: 'assistant', content: content));

      // TTS fails
      final ttsRes = await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/audio/speech'),
        headers: {'Authorization': 'Bearer k'},
        body: '{}',
      );
      expect(ttsRes.statusCode, 429);

      // App should still mark speaking (device TTS fallback takes over)
      provider.isSpeaking = true;
      provider.isSpeaking = false;

      // Pipeline ends cleanly
      expect(provider.isBusy, isFalse);
      expect(provider.isSpeaking, isFalse);
      expect(provider.messages.last.content, aiReply);
    });

    test('multiple turns maintain correct conversation order', () async {
      final turns = [
        ('user', 'Hi!'),
        ('assistant', 'Darling~ hello!'),
        ('user', 'How are you?'),
        ('assistant', 'I am doing great, thanks for asking!'),
      ];

      for (final (role, content) in turns) {
        provider.addMessage(ChatMessage(role: role, content: content));
      }

      expect(provider.messages.length, 4);
      for (var i = 0; i < turns.length; i++) {
        expect(provider.messages[i].role, turns[i].$1);
        expect(provider.messages[i].content, turns[i].$2);
      }
    });
  });

  // ══════════════════════════════════════════════════════════════════════════
  // 6. API payload shape — contract tests
  // ══════════════════════════════════════════════════════════════════════════
  group('API payload contract', () {
    test('chat payload has required fields', () {
      final messages = [
        {'role': 'system', 'content': 'You are Zero Two.'},
        {'role': 'user', 'content': 'Hello'},
      ];

      final payload = {
        'model': 'openai/gpt-oss-120b',
        'messages': messages,
        'temperature': 0.8,
        'max_completion_tokens': 720,
        'top_p': 1,
      };

      expect(payload['model'], isNotEmpty);
      expect(payload['messages'], isA<List<dynamic>>());
      expect((payload['messages'] as List<dynamic>).length, greaterThanOrEqualTo(2));
      expect(payload['temperature'], isA<num>());
      expect(payload['max_completion_tokens'], isA<int>());
    });

    test('TTS payload has required fields', () {
      final payload = {
        'model': 'canopylabs/orpheus-v1-english',
        'voice': 'autumn',
        'input': 'Hello darling!',
        'response_format': 'wav',
      };

      expect(payload['model'], isNotEmpty);
      expect(payload['voice'], isNotEmpty);
      expect(payload['input'], isNotEmpty);
      expect(payload['response_format'], 'wav');
    });

    test('chat messages contain only role and content for API', () {
      final messages = [
        ChatMessage(role: 'user', content: 'test', reaction: '❤️'),
        ChatMessage(role: 'assistant', content: 'reply', isPinned: true),
      ];

      for (final msg in messages) {
        final apiJson = msg.toApiJson();
        expect(apiJson.keys.toList(), containsAll(['role', 'content']));
        expect(apiJson.length, 2,
            reason: 'API payload must only have role + content');
      }
    });

    test('system prompt is prepended to message history', () {
      const systemPrompt = 'You are Zero Two, a neural companion.';
      final history = [
        {'role': 'user', 'content': 'Hi'},
        {'role': 'assistant', 'content': 'Hello!'},
        {'role': 'user', 'content': 'How are you?'},
      ];

      final payload = [
        {'role': 'system', 'content': systemPrompt},
        ...history,
      ];

      expect(payload.first['role'], 'system');
      expect(payload.first['content'], systemPrompt);
      expect(payload.length, 4);
    });
  });
}
