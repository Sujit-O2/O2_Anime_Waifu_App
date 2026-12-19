import 'dart:io';

import 'package:anime_waifu/services/cloudinary_persona_avatar_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('CloudinaryPersonaAvatarService', () {
    test('skips upload when Cloudinary configuration is empty', () async {
      var requests = 0;
      final client = MockClient((_) async {
        requests++;
        return http.Response('{}', 200);
      });
      addTearDown(client.close);

      final service = CloudinaryPersonaAvatarService(
        cloudName: '',
        uploadPreset: '',
        client: client,
      );

      expect(service.isConfigured, isFalse);
      expect(
        await service.uploadAvatar('/not/read-when-unconfigured.png'),
        isNull,
      );
      expect(requests, 0);
    });

    test('uploads configured avatar and returns secure URL', () async {
      final directory = await Directory.systemTemp.createTemp(
        'persona-avatar-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final image = File('${directory.path}/avatar.png');
      await image.writeAsBytes(<int>[1, 2, 3]);

      final client = MockClient((request) async {
        expect(request.url.host, 'api.cloudinary.com');
        expect(request.url.path, '/v1_1/demo/image/upload');
        expect(
          request.headers['content-type'],
          startsWith('multipart/form-data;'),
        );
        expect(request.body, contains('persona-avatars'));
        expect(request.body, contains('personas'));
        return http.Response(
          '{"secure_url":"https://res.cloudinary.com/demo/image/upload/avatar.png"}',
          200,
        );
      });
      addTearDown(client.close);

      final service = CloudinaryPersonaAvatarService(
        cloudName: 'demo',
        uploadPreset: 'persona-avatars',
        folder: 'personas',
        client: client,
      );

      expect(service.isConfigured, isTrue);
      expect(
        await service.uploadAvatar(image.path),
        'https://res.cloudinary.com/demo/image/upload/avatar.png',
      );
    });
  });
}
