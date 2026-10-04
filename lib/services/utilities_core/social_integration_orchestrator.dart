import 'package:anime_waifu/services/database_storage/cloud_settings_sync_service.dart';
import 'package:anime_waifu/services/integrations/discord_integration_manager.dart';
import 'package:anime_waifu/services/integrations/friend_social_system_service.dart';
import 'package:anime_waifu/services/utilities_core/ab_testing_framework.dart';

import 'orchestrator_service_status.dart';

/// Domain orchestrator for social & integrations
/// (Tiers 3 and 7 of the mega facade).
///
/// Owns [FriendSocialSystemService], [DiscordIntegrationManager],
/// [CloudSettingsSyncService] and [ABTestingFramework], plus the `social`
/// slice of `generateMegaDashboard`.
class SocialIntegrationOrchestrator {
  late FriendSocialSystemService _friendSystem;
  late DiscordIntegrationManager _discordIntegration;
  late CloudSettingsSyncService _cloudSettingsSync;
  late ABTestingFramework _abTesting;

  final Map<String, ServiceStatus> _status = {};

  Map<String, ServiceStatus> get serviceStatuses => _status;

  FriendSocialSystemService get friendSystem => _friendSystem;
  DiscordIntegrationManager get discordIntegration => _discordIntegration;
  CloudSettingsSyncService get cloudSettingsSync => _cloudSettingsSync;
  ABTestingFramework get abTesting => _abTesting;

  Future<void> initializeAll() async {
    _friendSystem = FriendSocialSystemService();
    _discordIntegration = DiscordIntegrationManager();
    _cloudSettingsSync = CloudSettingsSyncService();
    _abTesting = ABTestingFramework();

    await Future.wait([
      _friendSystem.initialize(),
      _discordIntegration.initialize(),
      _cloudSettingsSync.initialize(),
      _abTesting.initialize(),
    ]);

    _track('Friend System', 'Social', 'Friends, Challenges & Leaderboards');
    _track(
      'Discord Integration',
      'Integration',
      'Webhooks & Rich Presence',
    );
    _track(
      'Cloud Settings Sync',
      'Integration',
      'Multi-Device Backup & Restore',
    );
    _track('A/B Testing', 'Integration', 'Feature Flags & Experiments');
  }

  /// `social` slice of `generateMegaDashboard`.
  Map<String, dynamic> buildSocialSection() {
    return {
      'friends_online': 0,
      'leaderboard_position': 0,
      'challenges_active': 0,
    };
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
