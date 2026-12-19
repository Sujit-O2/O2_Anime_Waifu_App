import 'package:anime_waifu/core/providers/auth_gate_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthGateProvider.resolveStateFor', () {
    test('signed-out users see login', () {
      expect(
        AuthGateProvider.resolveStateFor(
          isSignedIn: false,
          hasSelectedPersona: false,
        ),
        AuthGateState.unauthenticated,
      );
    });

    test('signed-in users without a companion only choose a companion', () {
      expect(
        AuthGateProvider.resolveStateFor(
          isSignedIn: true,
          hasSelectedPersona: false,
        ),
        AuthGateState.personaSelection,
      );
    });

    test('signed-in users with a saved companion enter the app', () {
      expect(
        AuthGateProvider.resolveStateFor(
          isSignedIn: true,
          hasSelectedPersona: true,
        ),
        AuthGateState.ready,
      );
    });
  });

  group('AuthGateProvider.decodeCustomPersonaMaps', () {
    test('decodes synced custom personas and preserves avatar URLs', () {
      final personas = AuthGateProvider.decodeCustomPersonaMaps(
        '[{"id":"custom_1","name":"Ari",'
        '"avatarUrl":"https://res.cloudinary.com/demo/avatar.png"}]',
      );

      expect(personas, hasLength(1));
      expect(personas.single['id'], 'custom_1');
      expect(
        personas.single['avatarUrl'],
        'https://res.cloudinary.com/demo/avatar.png',
      );
    });

    test('returns an empty list for invalid synced data', () {
      expect(AuthGateProvider.decodeCustomPersonaMaps('{bad json'), isEmpty);
    });
  });
}
