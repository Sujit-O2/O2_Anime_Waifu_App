import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/state/app_state_container.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppState snapshot tests', () {
    test('AppState.initial defaults are correct', () {
      const state = AppState.initial();
      expect(state.phase, AppStatePhase.initial);
      expect(state.isInitial, isTrue);
      expect(state.isLoading, isFalse);
      expect(state.isReady, isFalse);
      expect(state.isError, isFalse);
      expect(state.isMaintenance, isFalse);
      expect(state.isOnline, isTrue);
      expect(state.isAuthenticated, isFalse);
      expect(state.activePersonaId, isNull);
      expect(state.themeMode, ThemeMode.system);
      expect(state.locale, isNull);
      expect(state.errorMessage, isNull);
      expect(state.errorDetails, isNull);
      expect(state.hasError, isFalse);
      expect(state.extra, isEmpty);
    });

    test('AppState copyWith updates fields correctly', () {
      const state = AppState.initial();
      final updated = state.copyWith(
        phase: AppStatePhase.ready,
        isOnline: false,
        isAuthenticated: true,
        activePersonaId: 'rem',
        themeMode: ThemeMode.dark,
        locale: const Locale('ja'),
        errorMessage: 'Something broke',
        errorDetails: 'Details 123',
        extra: {'featureX': true},
      );

      expect(updated.phase, AppStatePhase.ready);
      expect(updated.isReady, isTrue);
      expect(updated.isOnline, isFalse);
      expect(updated.isAuthenticated, isTrue);
      expect(updated.activePersonaId, 'rem');
      expect(updated.themeMode, ThemeMode.dark);
      expect(updated.locale, const Locale('ja'));
      expect(updated.errorMessage, 'Something broke');
      expect(updated.errorDetails, 'Details 123');
      expect(updated.hasError, isTrue);
      expect(updated.getExtra<bool>('featureX'), isTrue);

      // Test clearing persona and locale
      final cleared = updated.copyWith(
        clearActivePersona: true,
        clearLocale: true,
        clearError: true,
      );
      expect(cleared.activePersonaId, isNull);
      expect(cleared.locale, isNull);
      expect(cleared.errorMessage, isNull);
      expect(cleared.errorDetails, isNull);
      expect(cleared.hasError, isFalse);
    });

    test('AppState equality and hashCode', () {
      const s1 = AppState(activePersonaId: 'celty');
      const s2 = AppState(activePersonaId: 'celty');
      const s3 = AppState(activePersonaId: 'rem');

      expect(s1, equals(s2));
      expect(s1.hashCode, equals(s2.hashCode));
      expect(s1, isNot(equals(s3)));
    });

    test('AppState setExtra stores dynamic properties', () {
      const s1 = AppState.initial();
      final s2 = s1.setExtra('streakCount', 7);
      expect(s2.getExtra<int>('streakCount'), 7);
      expect(s2.getExtra<String>('streakCount'), isNull);
    });
  });

  group('AppStateController tests', () {
    test('mutations notify listeners and update snapshot', () {
      final controller = AppStateController();
      int notifyCount = 0;
      controller.addListener(() => notifyCount++);

      controller.setPhase(AppStatePhase.loading);
      expect(controller.state.phase, AppStatePhase.loading);
      expect(notifyCount, 1);

      // Duplicate setPhase should not trigger listener
      controller.setPhase(AppStatePhase.loading);
      expect(notifyCount, 1);

      controller.setOnline(false);
      expect(controller.state.isOnline, isFalse);
      expect(notifyCount, 2);

      controller.setAuthenticated(true);
      expect(controller.state.isAuthenticated, isTrue);
      expect(notifyCount, 3);

      controller.setActivePersona('mikasa');
      expect(controller.state.activePersonaId, 'mikasa');
      expect(notifyCount, 4);

      controller.setThemeMode(ThemeMode.light);
      expect(controller.state.themeMode, ThemeMode.light);
      expect(notifyCount, 5);

      controller.setLocale(const Locale('en'));
      expect(controller.state.locale, const Locale('en'));
      expect(notifyCount, 6);

      controller.setError('Network failure', 503);
      expect(controller.state.phase, AppStatePhase.error);
      expect(controller.state.errorMessage, 'Network failure');
      expect(controller.state.errorDetails, 503);
      expect(notifyCount, 7);

      controller.clearError(restoredPhase: AppStatePhase.ready);
      expect(controller.state.phase, AppStatePhase.ready);
      expect(controller.state.hasError, isFalse);
      expect(notifyCount, 8);

      controller.setExtra('onboardingDone', true);
      expect(controller.state.getExtra<bool>('onboardingDone'), isTrue);
      expect(notifyCount, 9);

      controller.updateState((curr) => curr.copyWith(activePersonaId: 'rem'));
      expect(controller.state.activePersonaId, 'rem');
      expect(notifyCount, 10);

      controller.reset();
      expect(controller.state.phase, AppStatePhase.initial);
      expect(notifyCount, 11);

      controller.dispose();
      // Should tolerate post-dispose calls safely without throwing
      controller.setPhase(AppStatePhase.ready);
      expect(notifyCount, 11);
    });
  });

  group('AppStateContainer Widget Integration', () {
    testWidgets('provides controller and state to child tree', (tester) async {
      final controller = AppStateController(
        initialState: const AppState(activePersonaId: 'zero_two'),
      );

      await tester.pumpWidget(
        AppStateContainer(
          controller: controller,
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final state = context.appState;
                final ctrl = context.appController;
                return Column(
                  children: [
                    Text('Persona: ${state.activePersonaId}'),
                    ElevatedButton(
                      onPressed: () => ctrl.setActivePersona('celty'),
                      child: const Text('Change Persona'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('Persona: zero_two'), findsOneWidget);

      await tester.tap(find.text('Change Persona'));
      await tester.pump();

      expect(find.text('Persona: celty'), findsOneWidget);
      controller.dispose();
    });

    testWidgets('AppStateSelector rebuilds only when selected slice changes',
        (tester) async {
      final controller = AppStateController();
      int personaBuilds = 0;

      await tester.pumpWidget(
        AppStateContainer(
          controller: controller,
          child: MaterialApp(
            home: AppStateSelector<String?>(
              selector: (state) => state.activePersonaId,
              builder: (context, persona, child) {
                personaBuilds++;
                return Text('Selected: $persona');
              },
            ),
          ),
        ),
      );

      expect(find.text('Selected: null'), findsOneWidget);
      expect(personaBuilds, 1);

      // Change online status: persona selector should NOT rebuild
      controller.setOnline(false);
      await tester.pump();
      expect(personaBuilds, 1);

      // Change persona: selector SHOULD rebuild
      controller.setActivePersona('rem');
      await tester.pump();
      expect(find.text('Selected: rem'), findsOneWidget);
      expect(personaBuilds, 2);

      controller.dispose();
    });

    testWidgets('AppStateBuilder with aspect filtering', (tester) async {
      final controller = AppStateController();

      await tester.pumpWidget(
        AppStateContainer(
          controller: controller,
          child: MaterialApp(
            home: AppStateBuilder(
              aspect: AppStateAspect.theme,
              builder: (context, state, child) {
                return Text('Theme: ${state.themeMode.name}');
              },
            ),
          ),
        ),
      );

      expect(find.text('Theme: system'), findsOneWidget);

      controller.setThemeMode(ThemeMode.dark);
      await tester.pump();
      expect(find.text('Theme: dark'), findsOneWidget);

      controller.dispose();
    });

    testWidgets('AppStateListener triggers side effects', (tester) async {
      final controller = AppStateController();
      String? lastNotifiedError;

      await tester.pumpWidget(
        AppStateContainer(
          controller: controller,
          child: MaterialApp(
            home: AppStateListener(
              listenWhen: (prev, curr) => curr.isError && !prev.isError,
              listener: (context, state) {
                lastNotifiedError = state.errorMessage;
              },
              child: const Text('Listener Child'),
            ),
          ),
        ),
      );

      expect(find.text('Listener Child'), findsOneWidget);
      expect(lastNotifiedError, isNull);

      // Trigger online change (listenWhen should return false)
      controller.setOnline(false);
      await tester.pump();
      expect(lastNotifiedError, isNull);

      // Trigger error (listenWhen should return true)
      controller.setError('Critical failure');
      await tester.pump();
      expect(lastNotifiedError, 'Critical failure');

      controller.dispose();
    });

    testWidgets('AppStateView branches between loading, error, ready',
        (tester) async {
      final controller = AppStateController(
        initialState: const AppState(phase: AppStatePhase.loading),
      );

      await tester.pumpWidget(
        AppStateContainer(
          controller: controller,
          child: MaterialApp(
            home: AppStateView(
              builder: (context, state) => Text('Ready Content: ${state.activePersonaId}'),
              loadingBuilder: (context) => const Text('Custom Loading...'),
              errorBuilder: (context, msg, onRetry) => Text('Custom Error: $msg'),
            ),
          ),
        ),
      );

      // Loading phase
      expect(find.text('Custom Loading...'), findsOneWidget);
      expect(find.text('Ready Content: null'), findsNothing);

      // Error phase
      controller.setError('Server unavailable');
      await tester.pump();
      expect(find.text('Custom Error: Server unavailable'), findsOneWidget);

      // Ready phase
      controller.updateState(
        (s) => s.copyWith(phase: AppStatePhase.ready, clearError: true, activePersonaId: 'celty'),
      );
      await tester.pump();
      expect(find.text('Ready Content: celty'), findsOneWidget);

      controller.dispose();
    });
  });
}
