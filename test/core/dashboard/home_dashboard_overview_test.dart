import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/dashboard/dashboard_module_layout.dart';
import 'package:anime_waifu/core/dashboard/dashboard_section_coordinator.dart';
import 'package:anime_waifu/core/dashboard/dashboard_recommendation_engine.dart';
import 'package:anime_waifu/core/dashboard/dashboard_scroll_preserver.dart';

void main() {
  group('DashboardLayoutCoordinator (HOME-001, HOME-002, HOME-008, HOME-013, HOME-015)', () {
    test('hides, reorders, and resets dashboard modules (HOME-001, HOME-015)', () {
      final coordinator = DashboardLayoutCoordinator();

      expect(coordinator.getOrderedModules().any((m) => m.id == 'daily_routine'), isTrue);

      // Hide a module
      coordinator.setModuleVisibility('daily_routine', false);
      expect(coordinator.getOrderedModules().any((m) => m.id == 'daily_routine'), isFalse);

      // Reorder modules
      coordinator.reorderModules(['quote_banner', 'weather_glance']);
      final ordered = coordinator.getOrderedModules();
      expect(ordered.indexWhere((m) => m.id == 'quote_banner') < ordered.indexWhere((m) => m.id == 'weather_glance'), isTrue);

      // Reset to defaults (HOME-015)
      coordinator.resetLayoutToDefaults();
      expect(coordinator.getOrderedModules().any((m) => m.id == 'daily_routine'), isTrue);
    });

    test('pinned content remains at top and is never displaced (HOME-002, HOME-013)', () {
      final coordinator = DashboardLayoutCoordinator([
        const DashboardModuleConfig(id: 'recommendations', title: 'AI Suggestions', priority: 1, isPinned: false),
        const DashboardModuleConfig(id: 'companion_greeting', title: 'Greeting', priority: 100, isPinned: true),
        const DashboardModuleConfig(id: 'alpha_card', title: 'Alpha', priority: 50, isPinned: false),
        const DashboardModuleConfig(id: 'beta_card', title: 'Beta', priority: 50, isPinned: false),
      ]);

      final ordered = coordinator.getOrderedModules();

      // Pinned comes first despite lower priority number on recommendations
      expect(ordered.first.id, 'companion_greeting');
      expect(ordered[1].id, 'recommendations');

      // Equal priority tie-breaker by canonical ID (HOME-013): alpha_card before beta_card
      expect(ordered[2].id, 'alpha_card');
      expect(ordered[3].id, 'beta_card');
    });

    test('provides compact layout for smaller screens (HOME-008)', () {
      final coordinator = DashboardLayoutCoordinator();
      coordinator.setCompactLayout(true);

      final modules = coordinator.getOrderedModules();
      expect(modules.every((m) => m.isCompact), isTrue);
    });
  });

  group('DashboardSectionCoordinator (HOME-003, HOME-004, HOME-005, HOME-011, HOME-014)', () {
    test('loads sections independently without blanking page on error (HOME-004, HOME-014)', () async {
      final coordinator = DashboardSectionCoordinator();

      // Successful section
      await coordinator.loadSection<String>(
        sectionId: 'weather',
        fetcher: () async => '24°C Sunny',
        sourceName: 'OpenWeatherMap',
      );

      // Failing section
      await coordinator.loadSection<String>(
        sectionId: 'quotes',
        fetcher: () async => throw Exception('500 Server Error'),
        sourceName: 'QuoteAPI',
      );

      final weatherState = coordinator.getSectionState('weather');
      final quotesState = coordinator.getSectionState('quotes');

      expect(weatherState.status, SectionStatus.loaded);
      expect(weatherState.data, '24°C Sunny');

      expect(quotesState.status, SectionStatus.failed);
      expect(quotesState.hasUsableData, isFalse);
    });

    test('supports offline cached data labeling (HOME-005, HOME-011)', () async {
      final coordinator = DashboardSectionCoordinator();

      await coordinator.loadSection<String>(
        sectionId: 'affection',
        fetcher: () async => 'Level 5 Darling',
        sourceName: 'LocalDatabase',
        cachedFallback: 'Level 4 Honey',
        isNetworkAvailable: false,
      );

      final state = coordinator.getSectionState('affection');
      expect(state.status, SectionStatus.stale);
      expect(state.data, 'Level 4 Honey');
      expect(state.metadata?.isOfflineCached, isTrue);
      expect(state.metadata?.freshnessLabel, contains('Cached offline'));
    });

    test('defines first-visit dashboard starter state (HOME-003)', () {
      final coordinator = DashboardSectionCoordinator();
      final firstVisit = coordinator.getFirstVisitState();

      expect(firstVisit.greetingTitle, contains('Welcome'));
      expect(firstVisit.recommendedStarterTasks.isNotEmpty, isTrue);
    });
  });

  group('DashboardRecommendationEngine (HOME-006, HOME-010, HOME-012)', () {
    test('filters completed and expired items and respects dismiss cooldown (HOME-006, HOME-010)', () {
      final engine = DashboardRecommendationEngine();

      final candidates = [
        const DashboardActionItem(
          id: 'action_active',
          title: 'Daily Chat',
          description: 'Say hello to Zero Two',
          deepLink: 'o2anime://chat',
        ),
        DashboardActionItem(
          id: 'action_expired',
          title: 'Morning stretch',
          description: 'Past morning hours',
          deepLink: 'o2anime://routine',
          expiresAt: DateTime.now().subtract(const Duration(minutes: 10)),
        ),
        const DashboardActionItem(
          id: 'action_completed',
          title: 'Drank Water',
          description: 'Already completed',
          deepLink: 'o2anime://routine',
          isCompleted: true,
        ),
        const DashboardActionItem(
          id: 'action_dismissed',
          title: 'Optional Quiz',
          description: 'User dismissed earlier',
          deepLink: 'o2anime://game',
        ),
      ];

      engine.dismissItem('action_dismissed');

      final filtered = engine.filterRecommendations(
        candidates: candidates,
        quietHours: const QuietHoursConfig(enabled: false),
      );

      expect(filtered.length, 1);
      expect(filtered.first.id, 'action_active');
    });

    test('respects quiet hours by suppressing non-essential prompts (HOME-012)', () {
      final engine = DashboardRecommendationEngine();

      final candidates = [
        const DashboardActionItem(
          id: 'critical_reminder',
          title: 'Take Medication',
          description: 'Important health alert',
          deepLink: 'o2anime://health',
          priority: 10, // High priority <= 20
        ),
        const DashboardActionItem(
          id: 'casual_chat',
          title: 'Trivia game',
          description: 'Play mini game with waifu',
          deepLink: 'o2anime://game',
          priority: 80, // Low priority
        ),
      ];

      // Simulate 11:30 PM (23:30)
      final nightTime = DateTime(2026, 10, 18, 23, 30);
      const quietHours = QuietHoursConfig(enabled: true, startHour: 22, endHour: 7);

      final filtered = engine.filterRecommendations(
        candidates: candidates,
        quietHours: quietHours,
        currentTime: nightTime,
      );

      expect(filtered.length, 1);
      expect(filtered.first.id, 'critical_reminder'); // Casual chat prompt suppressed
    });
  });

  group('DashboardScrollPreserver (HOME-007, HOME-009)', () {
    test('preserves scroll offset across reloads (HOME-007)', () {
      final preserver = DashboardScrollPreserver();
      preserver.recordOffset(320.5);

      expect(preserver.savedScrollOffset, 320.5);
    });

    test('builds contextual shortcut navigation arguments (HOME-009)', () {
      final preserver = DashboardScrollPreserver();
      final context = preserver.buildShortcutContext(
        targetRoute: '/chat',
        originatingModuleId: 'companion_greeting',
        extraArgs: {'characterId': 'zero_two'},
      );

      final routeArgs = context.toRouteArguments();
      expect(routeArgs['source'], 'dashboard');
      expect(routeArgs['moduleId'], 'companion_greeting');
      expect(routeArgs['characterId'], 'zero_two');
    });
  });
}
