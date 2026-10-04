import 'package:anime_waifu/services/games_gamification/achievement_system_manager.dart';
import 'package:anime_waifu/services/games_gamification/battle_and_raid_system.dart';
import 'package:anime_waifu/services/games_gamification/guild_management_system.dart';
import 'package:anime_waifu/services/games_gamification/seasonal_events_manager.dart';
import 'package:anime_waifu/services/games_gamification/tournament_management_system.dart';

import 'orchestrator_service_status.dart';

/// Domain orchestrator for gaming & engagement
/// (Tiers 5, 6 and 6B of the mega facade).
///
/// Owns [BattleAndRaidSystem], [SeasonalEventsManager],
/// [TournamentManagementSystem], [GuildManagementSystem] and
/// [AchievementSystemManager], plus the `gaming` slice of
/// `generateMegaDashboard`.
class GamingOrchestrator {
  late BattleAndRaidSystem _battleSystem;
  late SeasonalEventsManager _eventsManager;
  late TournamentManagementSystem _tournamentManager;
  late GuildManagementSystem _guildSystem;
  late AchievementSystemManager _achievementSystem;

  final Map<String, ServiceStatus> _status = {};

  Map<String, ServiceStatus> get serviceStatuses => _status;

  BattleAndRaidSystem get battleSystem => _battleSystem;
  SeasonalEventsManager get eventsManager => _eventsManager;
  TournamentManagementSystem get tournamentManager => _tournamentManager;
  GuildManagementSystem get guildSystem => _guildSystem;
  AchievementSystemManager get achievementSystem => _achievementSystem;

  Future<void> initializeAll() async {
    _battleSystem = BattleAndRaidSystem();
    _eventsManager = SeasonalEventsManager();
    _tournamentManager = TournamentManagementSystem();
    _guildSystem = GuildManagementSystem();
    _achievementSystem = AchievementSystemManager();

    await Future.wait([
      _battleSystem.initialize(),
      _eventsManager.initialize(),
      _tournamentManager.initialize(),
      _guildSystem.initialize(),
      _achievementSystem.initialize(),
    ]);

    _track('Battle & Raid', 'Gaming', 'PvE, Raids & Coop Challenges');
    _track('Seasonal Events', 'Gaming', 'Events, Battle Pass & Gacha');
    _track('Tournament System', 'Gaming', 'Brackets, Prizes & Rankings');
    _track('Guild System', 'Gaming', 'Clans, Wars & Treasury');
    _track('Achievement System', 'Gaming', 'Tiers, Quest Lines & Social');
  }

  /// `gaming` slice of `generateMegaDashboard`.
  Map<String, dynamic> buildGamingSection() {
    return {
      'battle_stats': {'wins': 0, 'losses': 0},
      'guild_rank': 'N/A',
      'seasonal_event': 'N/A',
      'tournament_rank': 'N/A',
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
