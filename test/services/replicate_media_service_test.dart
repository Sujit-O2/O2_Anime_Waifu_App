import 'dart:convert';

import 'package:anime_waifu/services/utilities_core/replicate_media_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final originalClient = ReplicateMediaService.client;

  setUp(() {
    dotenv.clean();
    dotenv.testLoad(fileInput: '');
  });
  tearDown(() => ReplicateMediaService.client = originalClient);

  test('generateMusic posts to MusicGen and returns clip URL', () async {
    ReplicateMediaService.client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.host, 'api.replicate.com');
      expect(request.url.path, '/v1/predictions');
      expect(request.headers['authorization'], 'Bearer test-key');
      expect(request.headers['prefer'], 'wait');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(
        body['version'],
        ReplicateMediaService.musicModelVersion,
      );
      final input = body['input'] as Map<String, dynamic>;
      expect(input['prompt'], 'lo-fi anime piano');
      expect(input['duration'], 10);
      return http.Response(
        jsonEncode({
          'id': 'pred-music',
          'status': 'succeeded',
          'output': 'https://replicate.delivery/clip.wav',
        }),
        200,
      );
    });

    final result = await ReplicateMediaService.generateMusic(
      'lo-fi anime piano',
      apiKeyOverride: 'test-key',
    );

    expect(result.kind, ReplicateMediaKind.music);
    expect(result.url, 'https://replicate.delivery/clip.wav');
    expect(result.model, ReplicateMediaService.musicModel);
  });

  test('generateMusic uses OpenSoundBox when its key is configured', () async {
    var polls = 0;
    ReplicateMediaService.client = MockClient((request) async {
      if (request.method == 'POST') {
        expect(request.url.host, 'opensoundbox.com');
        expect(request.url.path, '/api/v1/songs');
        expect(request.headers['authorization'], 'Bearer test-osb-key');
        expect(request.headers['idempotency-key'], isNotEmpty);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['prompt'], 'lo-fi anime piano');
        expect(body['duration_seconds'], 60);
        return http.Response(
          jsonEncode({'id': 'song-1', 'status': 'writing_lyrics'}),
          202,
        );
      }
      polls++;
      return http.Response(
        jsonEncode({
          'id': 'song-1',
          'status': 'ready',
          'audio_url': 'https://opensoundbox.com/audio/song.mp3',
        }),
        200,
      );
    });

    final result = await ReplicateMediaService.generateMusic(
      'lo-fi anime piano',
      openSoundBoxKeyOverride: 'test-osb-key',
    );

    expect(result.kind, ReplicateMediaKind.music);
    expect(result.url, 'https://opensoundbox.com/audio/song.mp3');
    expect(result.model, ReplicateMediaService.openSoundBoxModel);
    expect(polls, 1);
  });

  test('generateMusic rotates to next OpenSoundBox key on quota error', () async {
    var posts = 0;
    ReplicateMediaService.client = MockClient((request) async {
      if (request.method == 'POST') {
        posts++;
        if (request.headers['authorization'] == 'Bearer key-one') {
          return http.Response(
            jsonEncode({'detail': 'Daily quota exceeded'}),
            429,
          );
        }
        expect(request.headers['authorization'], 'Bearer key-two');
        return http.Response(
          jsonEncode({'id': 'song-2', 'status': 'ready',
              'audio_url': 'https://opensoundbox.com/audio/s2.mp3'}),
          202,
        );
      }
      return http.Response(
        jsonEncode({
          'id': 'song-2',
          'status': 'ready',
          'audio_url': 'https://opensoundbox.com/audio/s2.mp3',
        }),
        200,
      );
    });

    final result = await ReplicateMediaService.generateMusic(
      'lo-fi anime piano',
      openSoundBoxKeyOverride: 'key-one,key-two',
    );

    expect(result.url, 'https://opensoundbox.com/audio/s2.mp3');
    expect(posts, 2);
  });

  test('generateMusic rotates past an invalid first key (401)', () async {
    var posts = 0;
    ReplicateMediaService.client = MockClient((request) async {
      if (request.method == 'POST') {
        posts++;
        if (request.headers['authorization'] == 'Bearer bad-key') {
          return http.Response(
            jsonEncode({'detail': 'Invalid authentication token'}),
            401,
          );
        }
        expect(request.headers['authorization'], 'Bearer good-key');
        return http.Response(
          jsonEncode({'id': 'song-3', 'status': 'ready',
              'audio_url': 'https://opensoundbox.com/audio/s3.mp3'}),
          202,
        );
      }
      return http.Response(
        jsonEncode({
          'id': 'song-3',
          'status': 'ready',
          'audio_url': 'https://opensoundbox.com/audio/s3.mp3',
        }),
        200,
      );
    });

    final result = await ReplicateMediaService.generateMusic(
      'lo-fi anime piano',
      openSoundBoxKeyOverride: 'bad-key,good-key',
    );

    expect(result.url, 'https://opensoundbox.com/audio/s3.mp3');
    expect(posts, 2);
  });

  test('generateVideo polls until succeeded and returns clip URL', () async {
    var polls = 0;
    ReplicateMediaService.client = MockClient((request) async {
      if (request.method == 'POST') {
        expect(request.url.path, '/v1/predictions');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final input = body['input'] as Map<String, dynamic>;
        expect(input['prompt'], 'anime girl in cherry blossoms');
        return http.Response(
          jsonEncode({
            'id': 'pred-video',
            'status': 'processing',
            'urls': {
              'get': 'https://api.replicate.com/v1/predictions/pred-video',
            },
          }),
          201,
        );
      }
      polls++;
      return http.Response(
        jsonEncode({
          'id': 'pred-video',
          'status': 'succeeded',
          'output': ['https://replicate.delivery/clip.mp4'],
        }),
        200,
      );
    });

    final result = await ReplicateMediaService.generateVideo(
      'anime girl in cherry blossoms',
      apiKeyOverride: 'test-key',
    );

    expect(result.kind, ReplicateMediaKind.video);
    expect(result.url, 'https://replicate.delivery/clip.mp4');
    expect(polls, 1);
  });

  group('parseChatGenerationRequest', () {
    test('"give me a lofi sound" -> music with lofi prompt', () {
      final parsed = ReplicateMediaService.parseChatGenerationRequest(
        'give me a lofi sound',
      );
      expect(parsed, isNotNull);
      expect(parsed!.kind, ReplicateMediaKind.music);
      expect(parsed.prompt, contains('lofi'));
    });

    test('"make a video of a girl dancing in the rain" -> video', () {
      final parsed = ReplicateMediaService.parseChatGenerationRequest(
        'make a video of a girl dancing in the rain',
      );
      expect(parsed, isNotNull);
      expect(parsed!.kind, ReplicateMediaKind.video);
      expect(parsed.prompt, 'girl dancing in the rain');
    });

    test('"generate music like soft piano" -> music prompt', () {
      final parsed = ReplicateMediaService.parseChatGenerationRequest(
        'generate music like soft piano',
      );
      expect(parsed!.kind, ReplicateMediaKind.music);
      expect(parsed.prompt, 'soft piano');
    });

    test('"give me a sound" falls back to a default music prompt', () {
      final parsed = ReplicateMediaService.parseChatGenerationRequest(
        'give me a sound',
      );
      expect(parsed!.kind, ReplicateMediaKind.music);
      expect(parsed.prompt, isNotEmpty);
    });

    test('plain "play music" is NOT a generation request', () {
      expect(
        ReplicateMediaService.parseChatGenerationRequest('play music'),
        isNull,
      );
      expect(
        ReplicateMediaService.parseChatGenerationRequest(
          'play some lofi songs',
        ),
        isNull,
      );
    });

    test('ordinary conversation is not a generation request', () {
      expect(
        ReplicateMediaService.parseChatGenerationRequest('make me happy'),
        isNull,
      );
      expect(
        ReplicateMediaService.parseChatGenerationRequest(
          'what music do you like?',
        ),
        isNull,
      );
      expect(
        ReplicateMediaService.parseChatGenerationRequest('hello there'),
        isNull,
      );
    });
  });

  test('missing key throws a configure-key exception', () async {
    await expectLater(
      ReplicateMediaService.generateMusic('piano'),
      throwsA(
        isA<ReplicateMediaException>().having(
          (e) => e.message,
          'message',
          contains('Replicate API key'),
        ),
      ),
    );
  });

  test('failed prediction surfaces a safe message without the key', () async {
    ReplicateMediaService.client = MockClient(
      (_) async => http.Response(
        jsonEncode({'detail': 'Invalid authentication token'}),
        401,
      ),
    );

    await expectLater(
      ReplicateMediaService.generateMusic(
        'piano',
        apiKeyOverride: 'secret-test-key',
      ),
      throwsA(
        isA<ReplicateMediaException>().having(
          (e) => e.message,
          'message',
          isNot(contains('secret-test-key')),
        ),
      ),
    );
  });
}
