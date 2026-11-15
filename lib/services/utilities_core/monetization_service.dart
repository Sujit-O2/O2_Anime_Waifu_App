import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:shared_preferences/shared_preferences.dart';

/// Access-tier state for the install.
///
/// This build ships **no billing integration** — there is no store SDK, no
/// receipt validation and no server-side entitlement check. Nothing in the app
/// grants a paid tier, so a stored subscription can only exist if a trusted
/// backend wrote it. Everything here is a read: there is deliberately no
/// `activateSubscription`, no purchase recording and no currency balance,
/// because none of those could be honoured without a real payment.
class MonetizationService {
  static final MonetizationService _instance = MonetizationService._internal();

  factory MonetizationService() {
    return _instance;
  }

  MonetizationService._internal();

  static const String _subscriptionsKey = 'subscriptions';

  SharedPreferences? _prefs;

  Future<void> initialize() async {
    _prefs = PrefsCache.instance;
    if (kDebugMode) {
      AppLogger.debug(
        'Auto',
        '[Monetization] Read-only access tier ready '
            '(no billing integration in this build)',
      );
    }
  }

  /// The active subscription for [tier], or null when there is none.
  ///
  /// Callers should treat null as "no paid tier" and not assume a purchase
  /// path exists to change the answer.
  Future<Subscription?> getActiveSubscription(String tier) async {
    final stored = _prefs?.getStringList(_subscriptionsKey) ?? const [];
    for (final item in stored) {
      try {
        final decoded = jsonDecode(item);
        if (decoded is! Map) continue;
        final sub = Subscription.fromJson(Map<String, dynamic>.from(decoded));
        if (sub.tier != tier) continue;
        if (!sub.endDate.isAfter(DateTime.now())) {
          if (kDebugMode) {
            AppLogger.debug('Auto', '[Monetization] $tier subscription expired');
          }
          continue;
        }
        return sub;
      } catch (e, st) {
        if (kDebugMode) {
          AppLogger.debug(
            'Auto',
            '[Monetization] Error loading subscription: $e',
            e,
            st,
          );
        }
      }
    }
    return null;
  }
}

/// A paid access tier previously granted for [tier].
///
/// Deserialized from the `subscriptions` prefs list. Nothing in this build
/// writes that list; the shape is kept so an entitlement written by a trusted
/// backend is still readable.
class Subscription {
  final String id;
  final String tier;
  final DateTime startDate;
  final DateTime endDate;
  final bool autoRenew;
  final List<String> features;

  Subscription({
    required this.id,
    required this.tier,
    required this.startDate,
    required this.endDate,
    required this.autoRenew,
    required this.features,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'tier': tier,
    'startDate': startDate.toIso8601String(),
    'endDate': endDate.toIso8601String(),
    'autoRenew': autoRenew,
    'features': features,
  };

  factory Subscription.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'];
    final featuresList = <String>[];
    if (rawFeatures is List) {
      for (final f in rawFeatures) {
        if (f != null) featuresList.add(f.toString());
      }
    }
    return Subscription(
      id: json['id']?.toString() ?? '',
      tier: json['tier']?.toString() ?? '',
      startDate: json['startDate'] != null
          ? DateTime.tryParse(json['startDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      endDate: json['endDate'] != null
          ? DateTime.tryParse(json['endDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      autoRenew: json['autoRenew'] == true,
      features: featuresList,
    );
  }
}