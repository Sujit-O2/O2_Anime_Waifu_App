import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/utilities_core/monetization_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app ships no billing integration, so `MonetizationService` is a
/// read-only view of an entitlement a trusted backend may have written.
/// These tests pin that contract: no tier means no paid features, and a
/// stored tier is only honoured while it is unexpired.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MonetizationService access tier', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      PrefsCache.reset();
      await PrefsCache.ensureInitialized();
      await MonetizationService().initialize();
    });

    Map<String, dynamic> subscriptionJson({
      required String tier,
      required int endOffsetDays,
      List<String> features = const ['pro_chat'],
    }) => {
      'id': 'sub_$tier',
      'tier': tier,
      'startDate': DateTime(2026, 1, 1).toIso8601String(),
      'endDate': DateTime.now()
          .add(Duration(days: endOffsetDays))
          .toIso8601String(),
      'autoRenew': false,
      'features': features,
    };

    test('reports no active subscription when nothing is stored', () async {
      final service = MonetizationService();

      expect(await service.getActiveSubscription('premium'), isNull);
      expect(await service.getActiveSubscription('pro'), isNull);
      expect(await service.getActiveSubscription('free'), isNull);
    });

    test('honours an unexpired stored subscription for the asked tier',
        () async {
      final service = MonetizationService();
      await service.getActiveSubscription('none'); // prime the read path
      final prefs = PrefsCache.instance;
      await prefs.setStringList('subscriptions', [
        jsonEncode(subscriptionJson(tier: 'premium', endOffsetDays: 30)),
        jsonEncode(subscriptionJson(tier: 'pro', endOffsetDays: 30)),
      ]);

      final premium = await service.getActiveSubscription('premium');
      expect(premium, isNotNull);
      expect(premium!.tier, 'premium');
      expect(premium.features, ['pro_chat']);

      final pro = await service.getActiveSubscription('pro');
      expect(pro?.tier, 'pro');
    });

    test('never returns a subscription for a tier that is not stored',
        () async {
      await PrefsCache.instance.setStringList('subscriptions', [
        jsonEncode(subscriptionJson(tier: 'pro', endOffsetDays: 30)),
      ]);

      expect(await MonetizationService().getActiveSubscription('premium'),
          isNull);
    });

    test('treats an expired stored subscription as inactive', () async {
      await PrefsCache.instance.setStringList('subscriptions', [
        jsonEncode(subscriptionJson(tier: 'premium', endOffsetDays: -1)),
      ]);

      expect(await MonetizationService().getActiveSubscription('premium'),
          isNull);
    });

    test('survives malformed entries instead of throwing', () async {
      await PrefsCache.instance.setStringList('subscriptions', [
        'not json',
        jsonEncode({'tier': 'premium'}), // missing required fields
        jsonEncode(subscriptionJson(tier: 'premium', endOffsetDays: 30)),
      ]);

      final sub = await MonetizationService().getActiveSubscription('premium');
      expect(sub?.tier, 'premium');
    });

    test('is a singleton', () {
      expect(identical(MonetizationService(), MonetizationService()), isTrue);
    });
  });
}