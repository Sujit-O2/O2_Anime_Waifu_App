import 'package:anime_waifu/services/database_storage/offline_first_database_service.dart';
import 'package:anime_waifu/services/user_profile/enhanced_user_profile_service.dart';
import 'package:anime_waifu/services/utilities_core/monetization_service.dart';

import 'orchestrator_service_status.dart';

/// Domain orchestrator for data & persistence (Tier 2 of the mega facade).
///
/// Owns [OfflineFirstDatabaseService], [EnhancedUserProfileService] and
/// [MonetizationService]: lifecycle, readiness statuses, getters, plus the
/// profile/mood slices of `processMegaInteraction` and the `monetization`
/// slice of `generateMegaDashboard`.
class DataOrchestrator {
  late OfflineFirstDatabaseService _offlineDb;
  late EnhancedUserProfileService _userProfile;
  late MonetizationService _monetization;

  final Map<String, ServiceStatus> _status = {};

  Map<String, ServiceStatus> get serviceStatuses => _status;

  OfflineFirstDatabaseService get offlineDb => _offlineDb;
  EnhancedUserProfileService get userProfile => _userProfile;
  MonetizationService get monetization => _monetization;

  Future<void> initializeAll() async {
    _offlineDb = OfflineFirstDatabaseService();
    _userProfile = EnhancedUserProfileService();
    _monetization = MonetizationService();

    await Future.wait([
      _offlineDb.initialize(),
      _userProfile.initialize(),
      _monetization.initialize(),
    ]);

    _track('Monetization', 'Monetization', 'Subscription lookup (no billing SDK)');
    _track('Offline-First DB', 'Data', 'Progressive Sync Architecture');
    _track('User Profile', 'Data', 'AI Persona Training');
  }

  Future<void> updateMood(double mood) async {
    await _userProfile.updateMood(mood);
  }

  Future<void> recordUserActivity(
    String activity, {
    Map<String, dynamic>? metadata,
  }) async {
    await _userProfile.recordActivity(activity, metadata: metadata);
  }

  /// `monetization` slice of `generateMegaDashboard`.
  ///
  /// The app has no wallet, no currency and no purchasable plan, so this reports
  /// only what is actually knowable rather than a hardcoded zero balance that
  /// reads as "you have spent nothing".
  Map<String, dynamic> buildMonetizationSection() {
    return {'billing': 'not configured in this build'};
  }

  void _track(String name, String category, String description) {
    _status[name] = ServiceStatus(
      name: name,
      category: category,
      initialized: true,
      initTime: DateTime.now(),
      description: description,
    );
  }
}
