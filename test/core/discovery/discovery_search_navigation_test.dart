import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/discovery/app_search_coordinator.dart';
import 'package:anime_waifu/core/discovery/search_history_manager.dart';
import 'package:anime_waifu/core/discovery/app_navigation_registry.dart';

void main() {
  group('AppSearchCoordinator (DISC-001, DISC-002, DISC-003, DISC-007, DISC-008, DISC-009, DISC-012, DISC-014)', () {
    final testCorpus = [
      const AppSearchResult(
        id: 'char_zero_two',
        scope: SearchScope.characters,
        title: 'Zero Two',
        snippet: 'Main heroine, partner to Darling',
        deepLink: '/chat?character=zero_two',
        isFavorite: true,
      ),
      const AppSearchResult(
        id: 'routine_morning',
        scope: SearchScope.routines,
        title: 'Morning Darling Check-in',
        snippet: 'Start the day with encouragement',
        deepLink: '/routines?id=morning',
      ),
      const AppSearchResult(
        id: 'chat_private_confession',
        scope: SearchScope.chat,
        title: 'Private Valentine Message',
        snippet: 'A personal conversation saved in secret',
        deepLink: '/chat?msg=valentine',
        isPrivate: true,
      ),
      const AppSearchResult(
        id: 'setting_voice',
        scope: SearchScope.settings,
        title: 'Voice Volume & Synthesis',
        snippet: 'Configure elevenlabs speech',
        deepLink: '/settings?section=voice',
      ),
    ];

    test('scopes and ranks results with favorite boost (DISC-001, DISC-009)', () async {
      final coordinator = AppSearchCoordinator();

      final results = await coordinator.executeSearch(
        query: 'Darling',
        searchCorpus: testCorpus,
      );

      expect(results.length, 2);
      // Zero Two is favorite and contains Darling in snippet -> higher score than routine
      expect(results.first.id, 'char_zero_two');
      expect(results.first.isFavorite, isTrue);
    });

    test('isolates private conversation content by default (DISC-012)', () async {
      final coordinator = AppSearchCoordinator();

      // Default: includePrivateChat = false
      final publicResults = await coordinator.executeSearch(
        query: 'Valentine',
        searchCorpus: testCorpus,
        includePrivateChat: false,
      );
      expect(publicResults, isEmpty);

      // Opt-in: includePrivateChat = true
      final privateResults = await coordinator.executeSearch(
        query: 'Valentine',
        searchCorpus: testCorpus,
        includePrivateChat: true,
      );
      expect(privateResults.length, 1);
      expect(privateResults.first.id, 'chat_private_confession');
    });

    test('drops out-of-order stale search queries (DISC-007, DISC-014)', () async {
      final coordinator = AppSearchCoordinator();

      // Launch query 1
      final future1 = coordinator.executeSearch(
        query: 'Zero',
        searchCorpus: testCorpus,
      );

      // Immediately launch query 2 (newer)
      final future2 = coordinator.executeSearch(
        query: 'Voice',
        searchCorpus: testCorpus,
      );

      final results = await Future.wait([future1, future2]);

      // Both complete without throwing, and latest stable committed query is 'Voice'
      expect(coordinator.lastCommittedQuery, 'Voice');
      expect(results[1].any((r) => r.id == 'setting_voice'), isTrue);
    });

    test('generates recovery suggestions for zero-result queries (DISC-003)', () {
      final coordinator = AppSearchCoordinator();
      final recovery = coordinator.generateRecoverySuggestion(
        query: 'Zerotwo',
        knownKeywords: ['Zero Two', 'Morning check-in', 'Voice volume'],
      );

      expect(recovery.didYouMean, contains('Zero Two'));
      expect(recovery.popularKeywords.isNotEmpty, isTrue);
      expect(recovery.suggestedScopes.isNotEmpty, isTrue);
    });

    test('formats accessible descriptions for screen readers (DISC-008)', () {
      final item = testCorpus.first;
      final desc = item.accessibilityDescription;

      expect(desc, contains('characters result: Zero Two'));
      expect(desc, contains('marked as favorite'));
    });
  });

  group('SearchHistoryManager (DISC-004, DISC-005)', () {
    test('records queries only when privacy setting is enabled (DISC-004)', () {
      final manager = SearchHistoryManager(isHistoryEnabled: true);

      manager.recordSearch('Zero Two wallpapers');
      expect(manager.recentQueries, ['Zero Two wallpapers']);

      // Disable history -> automatically purges past queries (DISC-004)
      manager.setHistoryEnabled(false);
      expect(manager.recentQueries, isEmpty);

      manager.recordSearch('Darling voice lines');
      expect(manager.recentQueries, isEmpty); // not recorded
    });

    test('clearing history purges recent queries and cached suggestions (DISC-005)', () {
      final manager = SearchHistoryManager(isHistoryEnabled: true);
      manager.recordSearch('anime quotes');

      expect(manager.getSuggestions('ani'), ['anime']);

      manager.clearHistory();

      expect(manager.recentQueries, isEmpty);
      expect(manager.getSuggestions('ani'), isEmpty);
    });
  });

  group('AppNavigationRegistry (DISC-006, DISC-010, DISC-011, DISC-013, DISC-015)', () {
    test('defines canonical destinations with consistent labels (DISC-010)', () {
      expect(AppNavigationRegistry.canonicalRoutes.containsKey('/home'), isTrue);
      expect(AppNavigationRegistry.canonicalRoutes.containsKey('/chat'), isTrue);
      expect(AppNavigationRegistry.canonicalRoutes['/home']?.label, 'Home');
    });

    test('tracks and pops search origin breadcrumbs (DISC-011)', () {
      final registry = AppNavigationRegistry();
      registry.recordSearchOrigin(
        originRoute: '/routines',
        arguments: {'tab': 'daily'},
      );

      final origin = registry.popSearchOrigin();
      expect(origin?.returnRoute, '/routines');
      expect(origin?.returnArguments['tab'], 'daily');
      expect(registry.popSearchOrigin(), isNull);
    });

    test('validates deep links for missing, deleted, or unauthorized content (DISC-013)', () {
      final registry = AppNavigationRegistry();

      // 1. Missing route
      final missingRoute = registry.validateDeepLink(
        uriString: 'o2anime://nonexistent_page',
        isAuthenticated: true,
      );
      expect(missingRoute.isValid, isFalse);
      expect(missingRoute.isMissingOrDeleted, isTrue);
      expect(missingRoute.targetRoute, '/home');

      // 2. Deleted resource ID
      final deletedResource = registry.validateDeepLink(
        uriString: 'o2anime://chat?character=deleted_waifu_99',
        isAuthenticated: true,
        knownResourceIds: {'zero_two', 'rem'},
      );
      expect(deletedResource.isValid, isFalse);
      expect(deletedResource.isMissingOrDeleted, isTrue);

      // 3. Unauthorized access
      final unauth = registry.validateDeepLink(
        uriString: 'o2anime://profile',
        isAuthenticated: false,
      );
      expect(unauth.isValid, isFalse);
      expect(unauth.isUnauthorized, isTrue);
      expect(unauth.targetRoute, '/auth/login');
    });

    test('audits unreachable destinations in route catalog (DISC-015)', () {
      final registry = AppNavigationRegistry();
      final unreachable = registry.auditUnreachableDestinations();

      expect(unreachable, contains('/internal/legacy_debug'));
    });
  });
}
