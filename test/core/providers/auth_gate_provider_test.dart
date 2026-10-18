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
}
