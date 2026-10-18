import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/core/widgets/launcher_experience/widget_content_policy.dart';
import 'package:anime_waifu/core/widgets/launcher_experience/widget_refresh_debouncer.dart';
import 'package:anime_waifu/core/widgets/launcher_experience/widget_action_dispatcher.dart';
import 'package:anime_waifu/core/widgets/launcher_experience/widget_config_manager.dart';
import 'package:anime_waifu/core/widgets/launcher_experience/widget_typography_legibility.dart';

void main() {
  group('WidgetContentPolicy (LAUNCH-001, LAUNCH-003, LAUNCH-005, LAUNCH-009)', () {
    test('masks private message previews when privacy is enabled (LAUNCH-005)', () {
      final privatePreview = WidgetContentPolicy.formatMessagePreview(
        rawMessage: 'Secret confession from Darling',
        isPreviewPrivacyEnabled: true,
      );
      expect(privatePreview, 'New message from Zero Two');

      final publicPreview = WidgetContentPolicy.formatMessagePreview(
        rawMessage: 'Hey Darling, let us fly together!',
        isPreviewPrivacyEnabled: false,
      );
      expect(publicPreview, 'Hey Darling, let us fly together!');
    });

    test('provides safe copy for signedOut and dataUnavailable states (LAUNCH-001, LAUNCH-009)', () {
      final signedOutCopy = WidgetContentPolicy.resolveWidgetCopy(
        state: WidgetContentState.signedOut,
        primaryContent: null,
        secondaryContent: null,
      );
      expect(signedOutCopy['title'], 'Welcome to O2 Waifu');
      expect(signedOutCopy['deep_link'], 'o2anime://auth/login');

      final unavailableCopy = WidgetContentPolicy.resolveWidgetCopy(
        state: WidgetContentState.dataUnavailable,
        primaryContent: null,
        secondaryContent: null,
      );
      expect(unavailableCopy['title'], contains('resting'));

      final refreshingCopy = WidgetContentPolicy.resolveWidgetCopy(
        state: WidgetContentState.refreshing,
        primaryContent: null,
        secondaryContent: null,
      );
      expect(refreshingCopy['title'], contains('syncing'));
    });

    test('redirects authenticated actions when session is expired (LAUNCH-003)', () {
      final expiredResult = WidgetContentPolicy.evaluateActionSafety(
        isSessionValid: false,
        targetActionUri: 'o2anime://chat?user=123',
      );
      expect(expiredResult.redirectedToAuth, isTrue);
      expect(expiredResult.resolvedUri, contains('auth/login'));

      final validResult = WidgetContentPolicy.evaluateActionSafety(
        isSessionValid: true,
        targetActionUri: 'o2anime://chat?user=123',
      );
      expect(validResult.redirectedToAuth, isFalse);
      expect(validResult.resolvedUri, 'o2anime://chat?user=123');
    });
  });

  group('WidgetRefreshDebouncer (LAUNCH-002, LAUNCH-013, LAUNCH-014)', () {
    test('coalesces rapid refresh requests into a single execution (LAUNCH-002, LAUNCH-013)', () async {
      final debouncer = WidgetRefreshDebouncer(
        debounceWindow: const Duration(milliseconds: 50),
        minIntervalBetweenUpdates: Duration.zero,
      );

      int refreshCount = 0;
      final future1 = debouncer.requestRefresh(
        refreshCallback: () async => refreshCount++,
        trigger: WidgetTriggerSetting.affectionPointsEarned,
      );
      final future2 = debouncer.requestRefresh(
        refreshCallback: () async => refreshCount++,
        trigger: WidgetTriggerSetting.weatherCityChanged,
      );
      final future3 = debouncer.requestRefresh(
        refreshCallback: () async => refreshCount++,
        trigger: WidgetTriggerSetting.characterSwitched,
      );

      await Future.wait([future1, future2, future3]);
      expect(refreshCount, 1);
    });

    test('enforces hourly rate limits for background work (LAUNCH-014)', () async {
      final debouncer = WidgetRefreshDebouncer(
        debounceWindow: const Duration(milliseconds: 10),
        minIntervalBetweenUpdates: Duration.zero,
        maxUpdatesPerHour: 2,
      );

      int executionCount = 0;
      // First update
      await debouncer.requestRefresh(refreshCallback: () async => executionCount++);
      // Second update
      await debouncer.requestRefresh(refreshCallback: () async => executionCount++);
      // Third update (should be blocked by maxUpdatesPerHour = 2)
      await debouncer.requestRefresh(refreshCallback: () async => executionCount++);

      expect(executionCount, 2);
    });
  });

  group('WidgetActionDispatcher (LAUNCH-004, LAUNCH-010, LAUNCH-011)', () {
    test('suppresses rapid duplicate tap actions (LAUNCH-010)', () {
      final dispatcher = WidgetActionDispatcher(
        actionThrottleWindow: const Duration(milliseconds: 200),
      );

      final dispatched = <String>[];
      final first = dispatcher.dispatchAction(
        actionUri: WidgetDeepLinks.home,
        onNavigate: (uri) => dispatched.add(uri),
      );
      final second = dispatcher.dispatchAction(
        actionUri: WidgetDeepLinks.home,
        onNavigate: (uri) => dispatched.add(uri),
      );

      expect(first, isTrue);
      expect(second, isFalse); // throttled
      expect(dispatched.length, 1);
    });

    test('resolves deep links appropriately for signed-in and signed-out states (LAUNCH-011)', () {
      final signedInChat = WidgetDeepLinks.resolveForAuth(
        baseDeepLink: WidgetDeepLinks.chat,
        isAuthenticated: true,
      );
      expect(signedInChat, WidgetDeepLinks.chat);

      final signedOutChat = WidgetDeepLinks.resolveForAuth(
        baseDeepLink: WidgetDeepLinks.chat,
        isAuthenticated: false,
      );
      expect(signedOutChat, contains(WidgetDeepLinks.login));
    });

    testWidgets('enforces minimum touch target size of 48x48dp (LAUNCH-004)', (tester) async {
      bool tapped = false;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: WidgetActionDispatcher.makeAccessibleTapTarget(
            child: const Icon(Icons.favorite, size: 20),
            onTap: () => tapped = true,
            semanticLabel: 'Favorite Companion',
          ),
        ),
      ));

      final size = tester.getSize(find.byType(ConstrainedBox).first);
      expect(size.width, greaterThanOrEqualTo(48.0));
      expect(size.height, greaterThanOrEqualTo(48.0));

      await tester.tap(find.byType(InkWell));
      expect(tapped, isTrue);
    });
  });

  group('WidgetConfigManager (LAUNCH-006, LAUNCH-007, LAUNCH-008)', () {
    test('saves, prunes, and reconciles active widget configs (LAUNCH-006, LAUNCH-007)', () {
      final manager = WidgetConfigManager();

      manager.saveConfig(WidgetInstanceConfig(
        widgetId: 101,
        characterId: 'zero_two',
        style: WidgetContentStyle.hero,
        previewPrivacyEnabled: true,
        updatedAt: DateTime.now(),
      ));

      manager.saveConfig(WidgetInstanceConfig(
        widgetId: 102,
        characterId: 'rem',
        style: WidgetContentStyle.compact,
        updatedAt: DateTime.now(),
      ));

      expect(manager.registeredWidgetCount, 2);

      // Reconcile: widget 102 was removed by user from home screen
      manager.reconcileActiveWidgets({101});

      expect(manager.registeredWidgetCount, 1);
      expect(manager.getConfig(101).characterId, 'zero_two');
      expect(manager.getConfig(102).characterId, 'zero_two'); // fallback default
    });

    test('preserves widget configs across backup export and restore (LAUNCH-008)', () {
      final manager = WidgetConfigManager();
      manager.saveConfig(WidgetInstanceConfig(
        widgetId: 201,
        characterId: 'asuka',
        style: WidgetContentStyle.standard,
        quoteCategory: 'motivational',
        updatedAt: DateTime.now(),
      ));

      final backupPayload = manager.exportBackupPayload();
      expect(backupPayload, contains('asuka'));
      expect(backupPayload, contains('motivational'));

      final freshManager = WidgetConfigManager();
      final restored = freshManager.restoreFromBackup(backupPayload);

      expect(restored, isTrue);
      expect(freshManager.registeredWidgetCount, 1);
      expect(freshManager.getConfig(201).characterId, 'asuka');
      expect(freshManager.getConfig(201).quoteCategory, 'motivational');
    });
  });

  group('WidgetTypographyLegibility (LAUNCH-012, LAUNCH-015)', () {
    test('clamps text scale factor within safe legible boundaries (LAUNCH-012)', () {
      expect(WidgetTypographyLegibility.clampTextScale(0.5), 0.85);
      expect(WidgetTypographyLegibility.clampTextScale(2.5), 1.30);
      expect(WidgetTypographyLegibility.clampTextScale(1.1), 1.1);
    });

    test('computes WCAG contrast and resolves high-contrast text color (LAUNCH-012)', () {
      final textColorForDarkSurface = WidgetTypographyLegibility.resolveHighContrastTextColor(Colors.black);
      expect(textColorForDarkSurface, Colors.white);

      final textColorForLightSurface = WidgetTypographyLegibility.resolveHighContrastTextColor(Colors.white);
      expect(textColorForLightSurface, Colors.black);

      final contrast = WidgetTypographyLegibility.contrastRatio(Colors.black, Colors.white);
      expect(contrast, greaterThanOrEqualTo(20.0));
      expect(WidgetTypographyLegibility.meetsContrastStandards(Colors.black, Colors.white), isTrue);
    });

    test('audits widget layout dimensions and contrast defects (LAUNCH-015)', () {
      final findings = WidgetTypographyLegibility.auditWidgetLayout(
        widgetName: 'SmallButtonWidget',
        width: 32, // Too small!
        height: 32, // Too small!
        text: 'Excessively long text for a micro button',
        textColor: Colors.grey, // Poor contrast on light grey
        backgroundColor: Colors.white,
      );

      expect(findings.any((f) => f.issue.contains('minimum touch size')), isTrue);
      expect(findings.any((f) => f.issue.contains('clip on compact')), isTrue);
    });
  });
}
