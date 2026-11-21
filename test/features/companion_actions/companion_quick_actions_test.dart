import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/features/companion_actions/companion_action.dart';
import 'package:anime_waifu/features/companion_actions/companion_action_registry.dart';
import 'package:anime_waifu/features/companion_actions/companion_quick_actions_launcher.dart';
import 'package:anime_waifu/features/companion_actions/companion_quick_actions_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
    CompanionActionRegistry.instance.unregisterAll(
      CompanionActionCatalog.allIds,
    );
  });

  group('CompanionActionRegistry', () {
    test('registers supported actions and ignores pending ones', () {
      final registry = CompanionActionRegistry.instance;
      final supported = CompanionActionCatalog.find(
        CompanionActionIds.characterHappy,
      )!;
      final pending = CompanionActionCatalog.find(
        CompanionActionIds.characterPose,
      )!;

      registry.register(CompanionAction(definition: supported, execute: (_) async {}));
      registry.register(CompanionAction(definition: pending, execute: (_) async {}));

      expect(registry.contains(supported.id), isTrue);
      expect(registry.contains(pending.id), isFalse);
      expect(pending.supported, isFalse);
      expect(pending.pendingNote, isNotNull);
    });

    test('unregister removes only the requested action', () {
      final registry = CompanionActionRegistry.instance;
      final first = CompanionActionCatalog.find(
        CompanionActionIds.characterHappy,
      )!;
      final second = CompanionActionCatalog.find(
        CompanionActionIds.characterAngry,
      )!;
      registry.registerAll([
        CompanionAction(definition: first, execute: (_) async {}),
        CompanionAction(definition: second, execute: (_) async {}),
      ]);

      registry.unregister(first.id);

      expect(registry.contains(first.id), isFalse);
      expect(registry.contains(second.id), isTrue);
    });
  });

  group('CompanionQuickActionsSettings', () {
    test('defaults exclude pending actions', () {
      final settings = CompanionQuickActionsSettings();
      expect(
        settings.enabledIds,
        isNot(contains(CompanionActionIds.characterPose)),
      );
      expect(
        settings.enabledIds,
        isNot(contains(CompanionActionIds.effectPoseTransitions)),
      );
      expect(settings.enabled, isTrue);
      expect(settings.showLabels, isTrue);
      expect(settings.animationsEnabled, isTrue);
    });

    test('add, remove, pin and reorder persist across reload', () async {
      final settings = CompanionQuickActionsSettings();
      await settings.removeAction(CompanionActionIds.characterHappy);
      await settings.addAction(CompanionActionIds.characterAngry);
      await settings.togglePinned(CompanionActionIds.characterAngry);
      await settings.setAnimationSpeed(4.0);

      expect(settings.animationSpeed, 2.0);
      expect(settings.animationDuration, const Duration(milliseconds: 110));

      final reloaded = CompanionQuickActionsSettings();
      expect(
        reloaded.enabledIds,
        isNot(contains(CompanionActionIds.characterHappy)),
      );
      expect(
        reloaded.enabledIds,
        contains(CompanionActionIds.characterAngry),
      );
      expect(reloaded.isPinned(CompanionActionIds.characterAngry), isTrue);
      expect(reloaded.animationSpeed, 2.0);

      final visible = reloaded.resolveVisibleIds([
        CompanionActionIds.characterHappy,
        CompanionActionIds.characterAngry,
      ]);
      expect(visible.first, CompanionActionIds.characterAngry);
      expect(visible, isNot(contains(CompanionActionIds.characterHappy)));
    });

    test('reset restores defaults', () async {
      final settings = CompanionQuickActionsSettings();
      await settings.setEnabled(false);
      await settings.setShowLabels(false);
      await settings.resetToDefaults();

      expect(settings.enabled, isTrue);
      expect(settings.showLabels, isTrue);
      expect(settings.enabledIds, CompanionActionCatalog.defaultEnabledIds);
      expect(settings.pinnedIds, isEmpty);
    });
  });

  testWidgets('launcher executes registered action and auto-closes', (
    tester,
  ) async {
    final settings = CompanionQuickActionsSettings();
    var executed = 0;
    var closed = 0;
    final definition = CompanionActionCatalog.find(
      CompanionActionIds.characterHappy,
    )!;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CompanionQuickActionsLauncher(
            isOpen: true,
            actions: [definition],
            registeredIds: {definition.id},
            settings: settings,
            accentColor: Colors.pink,
            onClose: () => closed++,
            onExecute: (id, invocation) async {
              executed++;
              expect(invocation.context.mounted, isTrue);
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(definition.icon));
    await tester.pumpAndSettle();

    expect(executed, 1);
    expect(closed, 1);
  });

  testWidgets('pending action shows a note and is not executed', (tester) async {
    final settings = CompanionQuickActionsSettings();
    var executed = 0;
    final pending = CompanionActionCatalog.find(
      CompanionActionIds.characterPose,
    )!;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CompanionQuickActionsLauncher(
            isOpen: true,
            actions: [pending],
            registeredIds: const <String>{},
            settings: settings,
            accentColor: Colors.pink,
            onClose: () {},
            onExecute: (id, invocation) async => executed++,
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(pending.icon));
    await tester.pumpAndSettle();

    expect(executed, 0);
    expect(find.textContaining('Pose assets'), findsOneWidget);
  });
}
