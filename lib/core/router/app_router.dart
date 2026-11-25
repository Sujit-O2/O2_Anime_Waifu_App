import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/debug/wakeword_debug.dart';
import 'package:anime_waifu/screens/chat/chat_home_page.dart';

import 'package:anime_waifu/screens/ai_tools/ai_art_generator_page.dart';
import 'package:anime_waifu/screens/ai_advanced/ai_chef_page.dart';
import 'package:anime_waifu/screens/ai_advanced/ai_fashion_stylist_page.dart';
import 'package:anime_waifu/screens/ai_advanced/ai_therapist_page.dart';
import 'package:anime_waifu/screens/ai_advanced/personalization_controls_page.dart';
import 'package:anime_waifu/screens/ai_tools/ai_debug_panel_page.dart';
import 'package:anime_waifu/screens/utilities/ai_image_journal_page.dart';
import 'package:anime_waifu/screens/ai_tools/ai_personality_modes_page.dart';
import 'package:anime_waifu/screens/ai_tools/dream_interpreter_page.dart';
import 'package:anime_waifu/screens/ai_tools/language_translator_page.dart';
import 'package:anime_waifu/screens/ai_tools/life_advice_page.dart';
import 'package:anime_waifu/screens/ai_tools/manga_translator_page.dart';
import 'package:anime_waifu/screens/ai_tools/poem_generator_page.dart';
import 'package:anime_waifu/screens/ai_tools/recipe_recommender_page.dart';
import 'package:anime_waifu/screens/ai_tools/relationship_advice_page.dart';
import 'package:anime_waifu/screens/ai_tools/relationship_coach_page.dart';
import 'package:anime_waifu/screens/ai_tools/writing_helper_page.dart';
import 'package:anime_waifu/screens/games/global_quest_board_page.dart';
import 'package:anime_waifu/screens/games/daily_couple_challenge_page.dart';
import 'package:anime_waifu/screens/games/ai_story_game_page.dart';
import 'package:anime_waifu/screens/games/draw_lots_page.dart';
import 'package:anime_waifu/screens/games/gacha_collector_page.dart';
import 'package:anime_waifu/screens/games/love_quiz_page.dart';
import 'package:anime_waifu/screens/games/mini_games_page.dart'
    hide MemoryMatchPage;
import 'package:anime_waifu/screens/games/never_have_i_ever_page.dart';
import 'package:anime_waifu/screens/games/relationship_trivia_page.dart';
import 'package:anime_waifu/screens/games/rock_paper_scissors_page.dart';
import 'package:anime_waifu/screens/games/roleplay_scenario_page.dart';
import 'package:anime_waifu/screens/games/spinner_wheel_page.dart';
import 'package:anime_waifu/screens/games/story_adventure_page.dart';
import 'package:anime_waifu/screens/games/story_mode_page.dart';
import 'package:anime_waifu/screens/games/tic_tac_toe_page.dart';
import 'package:anime_waifu/screens/games/truth_or_dare_page.dart';
import 'package:anime_waifu/screens/games/twenty_questions_page.dart';
import 'package:anime_waifu/screens/games/virtual_date_page.dart';
import 'package:anime_waifu/screens/games/word_association_page.dart';
import 'package:anime_waifu/screens/games/would_you_rather_page.dart';
import 'package:anime_waifu/screens/games/orbital_strike_page.dart';
import 'package:anime_waifu/screens/games/battle_cry_page.dart';
import 'package:anime_waifu/screens/games/guardian_summon_page.dart';
import 'package:anime_waifu/screens/games/time_freeze_page.dart';
import 'package:anime_waifu/screens/games/phantom_echo_page.dart';
import 'package:anime_waifu/screens/games/quantum_leap_page.dart';
import 'package:anime_waifu/screens/games/berserker_fury_page.dart';
import 'package:anime_waifu/screens/games/null_zone_page.dart';
import 'package:anime_waifu/screens/games/mass_resurgence_page.dart';
import 'package:anime_waifu/screens/games/final_judgment_page.dart';
import 'package:anime_waifu/screens/games/affection_skill_tree_page.dart';
import 'package:anime_waifu/screens/games/dating_sim_page.dart';
import 'package:anime_waifu/screens/games/op_ed_audio_quiz_page.dart';
import 'package:anime_waifu/screens/games/waifu_passport_page.dart';

// ── New Batch 1 Screens ───────────────────────────────────────────────────
import 'package:anime_waifu/screens/games/card_battle_page.dart';
import 'package:anime_waifu/screens/games/rhythm_game_page.dart';
import 'package:anime_waifu/screens/games/drawing_duel_page.dart';
import 'package:anime_waifu/screens/ai_tools/code_generator_page.dart';
import 'package:anime_waifu/screens/ai_tools/journaling_assistant_page.dart';
import 'package:anime_waifu/screens/ai_tools/multi_turn_reasoning_page.dart';
import 'package:anime_waifu/screens/social/chat_cards_page.dart';
import 'package:anime_waifu/screens/social/collaborative_playlist_page.dart';
import 'package:anime_waifu/screens/social/ai_pen_pal_page.dart';
import 'package:anime_waifu/screens/social/love_calculator_page.dart';
import 'package:anime_waifu/screens/wellness/calorie_tracker_page.dart';
import 'package:anime_waifu/screens/wellness/workout_timer_page.dart';
import 'package:anime_waifu/screens/wellness/health_dashboard_page.dart';
import 'package:anime_waifu/screens/wellness/sleep_story_page.dart';
import 'package:anime_waifu/screens/wellness/focus_timer_page.dart';
import 'package:anime_waifu/screens/financial/subscription_tracker_page.dart';
import 'package:anime_waifu/screens/financial/goal_progress_board_page.dart';
import 'package:anime_waifu/screens/financial/smart_invoice_page.dart';
import 'package:anime_waifu/screens/financial/expense_split_page.dart';
import 'package:anime_waifu/screens/creative/cosplay_guide_page.dart';
import 'package:anime_waifu/screens/creative/voice_acting_script_page.dart';
import 'package:anime_waifu/screens/creative/meme_generator_page.dart';
import 'package:anime_waifu/screens/creative/story_brancher_page.dart';
import 'package:anime_waifu/screens/utilities/chat_search_page.dart';
import 'package:anime_waifu/screens/utilities/export_chat_page.dart';
import 'package:anime_waifu/screens/utilities/battery_saver_page.dart';
import 'package:anime_waifu/screens/utilities/daily_streak_rewards_page.dart';
import 'package:anime_waifu/screens/utilities/habit_streak_page.dart';
import 'package:anime_waifu/screens/utilities/mood_wallpaper_page.dart';
import 'package:anime_waifu/screens/utilities/life_countdown_page.dart';

// ── New Batch 2 Screens ───────────────────────────────────────────────────
import 'package:anime_waifu/screens/games/escape_room_page.dart';
import 'package:anime_waifu/screens/games/memory_match_page.dart';
import 'package:anime_waifu/screens/games/whack_a_mole_page.dart';

import 'package:anime_waifu/screens/utilities/future_simulation_page.dart';
import 'package:anime_waifu/screens/utilities/multi_agent_brain_page.dart';
import 'package:anime_waifu/screens/utilities/life_os_dashboard.dart';
// animated_splash_screen.dart requires args — use MaterialPageRoute
import 'package:anime_waifu/screens/media/anime_calendar_page.dart';
import 'package:anime_waifu/screens/media/anime_matchmaker_page.dart';
import 'package:anime_waifu/screens/media/anime_recommender_page.dart';
import 'package:anime_waifu/screens/media/airing_calendar_page.dart';
import 'package:anime_waifu/screens/media/episode_alerts_page.dart';
import 'package:anime_waifu/screens/media/manga_section_page.dart';
import 'package:anime_waifu/screens/media/manga_tracker_page.dart';
import 'package:anime_waifu/screens/media/op_ed_player_page.dart';
import 'package:anime_waifu/screens/media/spoiler_discussions_page.dart';
import 'package:anime_waifu/screens/media/watch_history_page.dart';
import 'package:anime_waifu/screens/media/web_streamers_hub_page.dart';
import 'package:anime_waifu/screens/rituals/checkin_streak_page.dart';
import 'package:anime_waifu/screens/rituals/daily_challenge_page.dart';
import 'package:anime_waifu/screens/rituals/daily_affirmations_page.dart';
import 'package:anime_waifu/screens/rituals/daily_horoscope_page.dart';
import 'package:anime_waifu/screens/rituals/daily_love_letter_page.dart';
import 'package:anime_waifu/screens/rituals/daily_trivia_page.dart';
import 'package:anime_waifu/screens/rituals/fortune_cookie_page.dart';
import 'package:anime_waifu/screens/rituals/late_night_mode_page.dart';
// morning_greeting_card.dart used to require args — now resolved via route map or static call
import 'package:anime_waifu/screens/rituals/morning_greeting_card.dart';
import 'package:anime_waifu/screens/rituals/quote_of_day_page.dart';
import 'package:anime_waifu/screens/rituals/zero_two_diary_page.dart';
// about_page.dart is a part file — navigated via navIndex, not named routes
import 'package:anime_waifu/screens/social/achievement_room_page.dart';
import 'package:anime_waifu/screens/social/achievements_gallery_page.dart';
import 'package:anime_waifu/screens/social/achievements_screen.dart';
import 'package:anime_waifu/screens/social/friends_page.dart';
import 'package:anime_waifu/screens/social/gratitude_journal_page.dart';
import 'package:anime_waifu/screens/social/leaderboard_page.dart';
import 'package:anime_waifu/screens/social/life_events_page.dart';
import 'package:anime_waifu/screens/social/memory_book_page.dart';
import 'package:anime_waifu/screens/social/memory_stack_page.dart';
import 'package:anime_waifu/screens/social/memory_timeline_page.dart';
import 'package:anime_waifu/screens/social/memory_vault_page.dart';
import 'package:anime_waifu/screens/social/memory_wall_page.dart';
import 'package:anime_waifu/screens/social/relationship_evolution_page.dart';
import 'package:anime_waifu/screens/social/relationship_level_map_page.dart';
import 'package:anime_waifu/screens/social/relationship_timeline_page.dart';
import 'package:anime_waifu/screens/financial/budget_coach_page.dart';
import 'package:anime_waifu/screens/financial/quick_pay_page.dart';
import 'package:anime_waifu/screens/wellness_advanced/stress_detection_page.dart';
import 'package:anime_waifu/screens/wellness_advanced/meditation_guide_page.dart';
import 'package:anime_waifu/screens/wellness_advanced/sleep_tracking_page.dart';

import 'package:anime_waifu/screens/utilities/advanced_settings_page.dart';
import 'package:anime_waifu/screens/utilities/anime_section_page.dart';

import 'package:anime_waifu/screens/utilities/anniversary_page.dart';
import 'package:anime_waifu/screens/utilities/app_icon_picker_page.dart';
import 'package:anime_waifu/screens/utilities/app_logs_page.dart';
import 'package:anime_waifu/screens/utilities/ar_ruler_page.dart';
import 'package:anime_waifu/screens/utilities/auto_learning_page.dart';
import 'package:anime_waifu/screens/utilities/auto_life_log_page.dart';
import 'package:anime_waifu/screens/utilities/background_insights_page.dart';
import 'package:anime_waifu/screens/utilities/bill_splitter_page.dart';
import 'package:anime_waifu/screens/utilities/book_recommender_page.dart';
import 'package:anime_waifu/screens/utilities/bucket_list_page.dart';
import 'package:anime_waifu/screens/utilities/data_privacy_page.dart';
import 'package:anime_waifu/screens/utilities/data_vault_page.dart';
import 'package:anime_waifu/screens/utilities/app_vault_page.dart';
import 'package:anime_waifu/screens/utilities/e2e_sync_page.dart';
// character_database_page.dart requires args — use MaterialPageRoute
import 'package:anime_waifu/screens/utilities/chat_analytics_page.dart';
import 'package:anime_waifu/screens/utilities/chat_share_export_page.dart';
import 'package:anime_waifu/screens/utilities/chat_statistics_page.dart';

import 'package:anime_waifu/screens/utilities/cloud_sync_page.dart';
import 'package:anime_waifu/screens/utilities/code_reviewer_page.dart';
import 'package:anime_waifu/screens/utilities/commands_page.dart';
import 'package:anime_waifu/screens/utilities/comprehensive_features_hub.dart';
import 'package:anime_waifu/screens/utilities/date_night_planner_page.dart';
import 'package:anime_waifu/screens/utilities/day_recap_page.dart';
import 'package:anime_waifu/screens/utilities/digital_clone_page.dart';
import 'package:anime_waifu/screens/utilities/dream_journal_page.dart';
import 'package:anime_waifu/screens/utilities/dream_mode_page.dart';
import 'package:anime_waifu/screens/utilities/emergency_sos_page.dart';
import 'package:anime_waifu/screens/utilities/error_memory_page.dart';
import 'package:anime_waifu/screens/utilities/file_intelligence_page.dart';
import 'package:anime_waifu/screens/utilities/future_sim_page.dart';
import 'package:anime_waifu/screens/utilities/gacha_page.dart';
import 'package:anime_waifu/screens/utilities/geofencing_settings_page.dart';
import 'package:anime_waifu/screens/utilities/goal_tracker_page.dart';
// hub_page.dart requires constructor args — use MaterialPageRoute

import 'package:anime_waifu/screens/utilities/kaomoji_picker_page.dart';
import 'package:anime_waifu/screens/utilities/knowledge_graph_page.dart';
import 'package:anime_waifu/screens/utilities/life_sim_page.dart';
import 'package:anime_waifu/screens/utilities/love_letter_page.dart';
import 'package:anime_waifu/screens/utilities/mal_sync_page.dart';
import 'package:anime_waifu/screens/utilities/movie_recommender_page.dart';
import 'package:anime_waifu/screens/utilities/multiple_personas_page.dart';
import 'package:anime_waifu/screens/utilities/music_player_page.dart';
import 'package:anime_waifu/screens/utilities/notes_pad_page.dart';
import 'package:anime_waifu/screens/utilities/notifications_settings_page.dart';
import 'package:anime_waifu/screens/utilities/privacy_mode_page.dart';

import 'package:anime_waifu/screens/utilities/parking_spot_saver_page.dart';
import 'package:anime_waifu/screens/utilities/password_generator_page.dart';
import 'package:anime_waifu/screens/utilities/personal_search_page.dart';
import 'package:anime_waifu/screens/utilities/personality_settings_page.dart';
import 'package:anime_waifu/screens/utilities/pinned_messages_page.dart';
import 'package:anime_waifu/screens/utilities/plugin_system_page.dart';
import 'package:anime_waifu/screens/utilities/profile_screen.dart';
import 'package:anime_waifu/screens/utilities/project_generator_page.dart';
import 'package:anime_waifu/screens/utilities/qr_scanner_page.dart';
import 'package:anime_waifu/screens/utilities/quests_page.dart';
import 'package:anime_waifu/screens/utilities/reward_system_page.dart';
import 'package:anime_waifu/screens/utilities/scheduled_messages_page.dart';
import 'package:anime_waifu/screens/utilities/second_brain_page.dart';
import 'package:anime_waifu/screens/utilities/secret_notes_page.dart';
import 'package:anime_waifu/screens/utilities/self_improvement_page.dart';
import 'package:anime_waifu/screens/utilities/shared_bucket_list_page.dart';
import 'package:anime_waifu/screens/utilities/smart_scanner_page.dart';
import 'package:anime_waifu/screens/utilities/star_map_page.dart';
import 'package:anime_waifu/screens/utilities/stats_habits_page.dart';
import 'package:anime_waifu/screens/utilities/tarot_reading_page.dart';
import 'package:anime_waifu/screens/utilities/task_executor_page.dart';
import 'package:anime_waifu/screens/companion/companion_engine_page.dart';
import 'package:anime_waifu/screens/utilities/linux_shell_page.dart';
import 'package:anime_waifu/screens/utilities/theme_accent_page.dart';
import 'package:anime_waifu/screens/utilities/theme_switcher_page.dart';
import 'package:anime_waifu/screens/utilities/thought_capture_page.dart';
import 'package:anime_waifu/screens/utilities/virtual_gift_shop_page.dart';
import 'package:anime_waifu/screens/utilities/voice_emotion_detector_page.dart';
import 'package:anime_waifu/screens/utilities/waifu_dev_mode_page.dart';
import 'package:anime_waifu/screens/utilities/waifu_voice_call_screen.dart';
import 'package:anime_waifu/screens/utilities/waifu_xp_level_page.dart';
import 'package:anime_waifu/screens/utilities/workflow_engine_page.dart';
import 'package:anime_waifu/screens/utilities/workout_planner_page.dart';
import 'package:anime_waifu/screens/utilities/year_in_review_page.dart';
import 'package:anime_waifu/screens/utilities/zero_two_calendar_page.dart';
import 'package:anime_waifu/screens/utilities/zero_two_facts_page.dart';

// ── New Feature Pages ───────────────────────────────────────────────────
import 'package:anime_waifu/screens/utilities/daily_ritual_page.dart';
import 'package:anime_waifu/screens/utilities/life_dashboard_page.dart';
import 'package:anime_waifu/screens/utilities/memory_capsule_page.dart';
import 'package:anime_waifu/screens/utilities/ambient_soundscapes_page.dart';
import 'package:anime_waifu/screens/utilities/ai_photo_animeifier_page.dart';
import 'package:anime_waifu/screens/utilities/smart_mood_journal_page.dart';
import 'package:anime_waifu/screens/utilities/couples_mode_page.dart';
import 'package:anime_waifu/screens/wellness/ambient_mixer_page.dart';
import 'package:anime_waifu/screens/wellness/anime_soundboard_page.dart';
import 'package:anime_waifu/screens/wellness/breathing_page.dart';
import 'package:anime_waifu/screens/wellness/habit_tracker_page.dart';
import 'package:anime_waifu/screens/wellness/lofi_radio_page.dart';
import 'package:anime_waifu/screens/wellness/medication_reminder_page.dart';
import 'package:anime_waifu/screens/wellness/mood_tracker_page.dart';
import 'package:anime_waifu/screens/wellness/sleep_mode_page.dart';
import 'package:anime_waifu/screens/wellness/study_timer_page.dart';
import 'package:anime_waifu/screens/wellness/wellness_reminders_page.dart';

import 'package:anime_waifu/screens/utilities/editable_profile_page.dart';
import 'package:anime_waifu/screens/launcher/app_drawer_page.dart';
import 'package:anime_waifu/screens/auth/auth_guard_screen.dart';
import 'package:anime_waifu/screens/home/launcher_shell.dart';

// ── Admin Screens ─────────────────────────────────────────────────────────
import 'package:anime_waifu/screens/admin/crash_reporting_page.dart';
import 'package:anime_waifu/screens/admin/performance_monitoring_page.dart';
import 'package:anime_waifu/screens/admin/achievement_manager_page.dart';
import 'package:anime_waifu/screens/admin/ab_testing_page.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/services/security/dev_mode_guard.dart';

/// AO33: placeholder served for dev-only routes in release builds.

/// ─────────────────────────────────────────────────────────────────────────────
/// AppRouter
///
/// Centralized named-route registry. Replaces hundreds of inline
/// MaterialPageRoute constructors scattered through the drawer and screens
/// with clean Navigator.pushNamed() calls.
/// ─────────────────────────────────────────────────────────────────────────────
// TODO: Migrate to go_router
// TODO: Organize into sub-sections with barrel files
class AppRouter {
  AppRouter._();

  static Future<T?> push<T extends Object?>(
    BuildContext context,
    String routeName,
  ) {
    final router = GoRouter.maybeOf(context);
    if (router != null) return router.push<T>(routeName);
    return Navigator.of(context).pushNamed<T>(routeName);
  }

  // ── Route Names ─────────────────────────────────────────────────────────
  // ── O2 Launcher Routes ──────────────────────────────────────────────────
  static const String launcherHome = '/launcher-home';
  static const String launcherChat = '/launcher-chat';
  static const String chat = '/chat';
  static const String appDrawer = '/app-drawer';

  static const String wakeDebug = '/wake-debug';
  static const String profile = '/profile';
  static const String editableProfile = '/editable-profile';
  static const String achievements = '/achievements';
  static const String achievementRoom = '/achievement-room';
  static const String achievementsGallery = '/achievements-gallery';
  static const String advancedSettings = '/advanced-settings';
  static const String aiArtGenerator = '/ai-art-generator';
  static const String aiImageJournal = '/ai-image-journal';

  static const String animeCalendar = '/anime-calendar';
  static const String airingCalendar = '/airing-calendar';
  static const String opEdPlayer = '/op-ed-player';
  static const String opEdAudioQuiz = '/op-ed-audio-quiz';
  static const String spoilerDiscussions = '/spoiler-discussions';
  static const String appVault = '/app-vault';
  static const String dataVault = '/data-vault';
  static const String animeSoundboard = '/anime-soundboard';
  static const String ambientMixer = '/ambient-mixer';
  static const String lofiRadio = '/lofi-radio';
  static const String mangaTracker = '/manga-tracker';
  static const String animeMatchmaker = '/anime-matchmaker';
  static const String animeQuiz = '/anime-quiz';
  static const String animeRecommender = '/anime-recommender';
  static const String animeSection = '/anime-section';
  static const String animeWordle = '/anime-wordle';
  static const String anniversary = '/anniversary';
  static const String appIconPicker = '/app-icon-picker';
  static const String appLogs = '/app-logs';
  static const String waifuPassport = '/waifu-passport';
  static const String dataPrivacy = '/data-privacy';
  static const String e2eSync = '/e2e-sync';
  static const String privacyMode = '/privacy-mode';
  static const String bookRecommender = '/book-recommender';
  static const String breathing = '/breathing';
  static const String bucketList = '/bucket-list';
  static const String chatAnalytics = '/chat-analytics';
  static const String chatStatistics = '/chat-statistics';
  static const String checkinStreak = '/checkin-streak';
  static const String cloudSync = '/cloud-sync';
  static const String commands = '/commands';
  static const String comprehensiveFeaturesHub = '/comprehensive-features-hub';
  static const String dailyAffirmations = '/daily-affirmations';
  static const String dailyChallenge = '/daily-challenge';
  static const String dailyCoupleChallenge = '/daily-couple-challenge';
  static const String dailyHoroscope = '/daily-horoscope';
  static const String dailyLoveLetter = '/daily-love-letter';
  static const String dailyTrivia = '/daily-trivia';
  static const String dateNightPlanner = '/date-night-planner';
  static const String drawLots = '/draw-lots';
  static const String dreamInterpreter = '/dream-interpreter';
  static const String dreamJournal = '/dream-journal';
  static const String episodeAlerts = '/episode-alerts';
  static const String fortuneCookie = '/fortune-cookie';
  static const String friends = '/friends';
  static const String gachaCollector = '/gacha-collector';
  static const String goalTracker = '/goal-tracker';
  static const String globalQuestBoard = '/global-quest-board';
  static const String gratitudeJournal = '/gratitude-journal';
  static const String habitTracker = '/habit-tracker';

  static const String kaomojiPicker = '/kaomoji-picker';
  static const String languageTranslator = '/language-translator';
  static const String lateNightMode = '/late-night-mode';
  static const String leaderboard = '/leaderboard';
  static const String lifeAdvice = '/life-advice';
  static const String lifeEvents = '/life-events';
  static const String loveLetter = '/love-letter';
  static const String loveQuiz = '/love-quiz';
  static const String malSync = '/mal-sync';
  static const String mangaSection = '/manga-section';
  static const String mangaTranslator = '/manga-translator';
  static const String memoryBook = '/memory-book';
  static const String memoryTimeline = '/memory-timeline';
  static const String memoryWall = '/memory-wall';
  static const String miniGames = '/mini-games';
  static const String moodTracker = '/mood-tracker';
  static const String moodTracking = '/mood-tracking';
  static const String morningGreetingCard = '/morning-greeting-card';
  static const String movieRecommender = '/movie-recommender';
  static const String multiplePersonas = '/multiple-personas';
  static const String musicPlayer = '/music-player';
  static const String neverHaveIEver = '/never-have-i-ever';
  static const String notesPad = '/notes-pad';
  static const String notificationsSettings = '/notifications-settings';
  static const String personalitySettings = '/personality-settings';
  static const String pinnedMessages = '/pinned-messages';
  static const String poemGenerator = '/poem-generator';
  static const String quoteOfDay = '/quote-of-day';
  static const String recipeRecommender = '/recipe-recommender';
  static const String relationshipAdvice = '/relationship-advice';
  static const String relationshipCoach = '/relationship-coach';
  static const String relationshipEvolution = '/relationship-evolution';
  static const String relationshipLevelMap = '/relationship-level-map';
  static const String relationshipTimeline = '/relationship-timeline';
  static const String relationshipTrivia = '/relationship-trivia';
  static const String affectionSkillTree = '/affection-skill-tree';
  static const String datingSim = '/dating-sim';
  static const String rockPaperScissors = '/rock-paper-scissors';
  static const String roleplayScenario = '/roleplay-scenario';
  static const String scheduledMessages = '/scheduled-messages';
  static const String sharedBucketList = '/shared-bucket-list';
  static const String sleepMode = '/sleep-mode';
  static const String spinnerWheel = '/spinner-wheel';
  static const String starMap = '/star-map';
  static const String statsHabits = '/stats-habits';
  static const String storyAdventure = '/story-adventure';
  static const String storyMode = '/story-mode';
  static const String studyTimer = '/study-timer';
  static const String tarotReading = '/tarot-reading';
  static const String themeAccent = '/theme-accent';
  static const String themeSwitcher = '/theme-switcher';
  static const String ticTacToe = '/tic-tac-toe';
  static const String truthOrDare = '/truth-or-dare';
  static const String twentyQuestions = '/twenty-questions';
  static const String virtualDate = '/virtual-date';
  static const String virtualGiftShop = '/virtual-gift-shop';
  static const String voiceCall = '/voice-call';
  static const String watchHistory = '/watch-history';
  static const String webStreamersHub = '/web-streamers-hub';
  static const String wellnessReminders = '/wellness-reminders';
  static const String wordAssociation = '/word-association';
  static const String workoutPlanner = '/workout-planner';
  static const String wouldYouRather = '/would-you-rather';
  static const String writingHelper = '/writing-helper';
  static const String yearInReview = '/year-in-review';
  static const String zeroTwoCalendar = '/zero-two-calendar';
  static const String zeroTwoDiary = '/zero-two-diary';
  static const String zeroTwoFacts = '/zero-two-facts';

  // ── Real-Life Utility Routes ──────────────────────────────────────────────
  static const String arRuler = '/ar-ruler';
  static const String billSplitter = '/bill-splitter';

  static const String emergencySos = '/emergency-sos';
  static const String medicationReminder = '/medication-reminder';
  static const String characterDatabase = '/character-database';

  static const String parkingSpotSaver = '/parking-spot-saver';
  static const String passwordGenerator = '/password-generator';
  static const String qrScanner = '/qr-scanner';
  static const String smartScanner = '/smart-scanner';

  // ── Previously Missing Routes ────────────────────────────────────────────
  static const String aiDebugPanel = '/ai-debug-panel';
  static const String aiPersonalityModes = '/ai-personality-modes';
  static const String personalizationControls = '/personalization-controls';
  static const String aiStoryGame = '/ai-story-game';
  static const String autoLearning = '/auto-learning';
  static const String autoLifeLog = '/auto-life-log';
  static const String backgroundInsights = '/background-insights';
  static const String chatShareExport = '/chat-share-export';
  static const String codeReviewer = '/code-reviewer';
  static const String dayRecap = '/day-recap';
  static const String digitalClone = '/digital-clone';
  static const String dreamMode = '/dream-mode';
  static const String errorMemory = '/error-memory';
  static const String fileIntelligence = '/file-intelligence';
  static const String futureSim = '/future-sim';
  static const String knowledgeGraph = '/knowledge-graph';
  static const String lifeSim = '/life-sim';
  static const String memoryStack = '/memory-stack';
  static const String personalSearch = '/personal-search';
  static const String pluginSystem = '/plugin-system';
  static const String projectGenerator = '/project-generator';
  static const String quests = '/quests';
  static const String rewardSystem = '/reward-system';
  static const String secondBrain = '/second-brain';
  static const String secretNotes = '/secret-notes';
  static const String selfImprovement = '/self-improvement';
  static const String taskExecutor = '/task-executor';
  static const String companionEngine = '/companion-engine';
  static const String linuxShell = '/linux-shell';
  static const String thoughtCapture = '/thought-capture';
  static const String voiceEmotionDetector = '/voice-emotion-detector';
  static const String waifuDevMode = '/waifu-dev-mode';
  static const String waifuXpLevel = '/waifu-xp-level';
  static const String workflowEngine = '/workflow-engine';
  static const String gacha = '/gacha';
  static const String geofencingSettings = '/geofencing-settings';
  static const String memoryVault = '/memory-vault';
  static const String budgetCoach = '/budget-coach';
  static const String quickPay = '/quick-pay';
  static const String stressDetection = '/stress-detection';
  static const String meditationGuide = '/meditation-guide';
  static const String sleepTracking = '/sleep-tracking';
  static const String enhancedDreamJournal = '/enhanced-dream-journal';
  static const String emotionMemoryTimeline = '/emotion-memory-timeline';
  static const String personalityEvolution = '/personality-evolution';
  static const String semanticMemory = '/semantic-memory';
  static const String smartReply = '/smart-reply';
  static const String aiCopilot = '/ai-copilot';
  static const String voiceEmotion = '/voice-emotion';
  static const String selfReflection = '/self-reflection';
  static const String orbitalStrike = '/orbital-strike';
  static const String battleCry = '/battle-cry';
  static const String guardianSummon = '/guardian-summon';
  static const String timeFreeze = '/time-freeze';
  static const String phantomEcho = '/phantom-echo';
  static const String quantumLeap = '/quantum-leap';
  static const String berserkerFury = '/berserker-fury';
  static const String nullZone = '/null-zone';
  static const String massResurgence = '/mass-resurgence';
  static const String finalJudgment = '/final-judgment';
  static const String futureSimulation = '/future-simulation';
  static const String multiAgentBrain = '/multi-agent-brain';
  static const String lifeOs = '/life-os';

  // ── New Feature Routes ──────────────────────────────────────────────────
  static const String dailyRitual = '/daily-ritual';
  static const String lifeDashboard = '/life-dashboard';
  static const String memoryCapsule = '/memory-capsule';
  static const String ambientSoundscapes = '/ambient-soundscapes';
  static const String aiPhotoAnimeifier = '/ai-photo-animeifier';
  static const String smartMoodJournal = '/smart-mood-journal';
  static const String couplesMode = '/couples-mode';

  // ── New Batch 1 Routes ──────────────────────────────────────────────────
  static const String cardBattle = '/card-battle';
  static const String rhythmGame = '/rhythm-game';
  static const String drawingDuel = '/drawing-duel';
  static const String codeGenerator = '/code-generator';
  static const String journalingAssistant = '/journaling-assistant';
  static const String multiTurnReasoning = '/multi-turn-reasoning';
  static const String chatCards = '/chat-cards';
  static const String collaborativePlaylist = '/collaborative-playlist';
  static const String aiPenPal = '/ai-pen-pal';
  static const String loveCalculator = '/love-calculator';
  static const String calorieTracker = '/calorie-tracker';
  static const String workoutTimer = '/workout-timer';
  static const String healthDashboard = '/health-dashboard';
  static const String sleepStory = '/sleep-story';
  static const String focusTimer = '/focus-timer';
  static const String subscriptionTracker = '/subscription-tracker';
  static const String goalProgressBoard = '/goal-progress-board';
  static const String smartInvoice = '/smart-invoice';
  static const String expenseSplit = '/expense-split';
  static const String cosplayGuide = '/cosplay-guide';
  static const String voiceActingScript = '/voice-acting-script';
  static const String memeGenerator = '/meme-generator';
  static const String storyBrancher = '/story-brancher';
  static const String chatSearch = '/chat-search';
  static const String exportChat = '/export-chat';
  static const String batterySaver = '/battery-saver';
  static const String dailyStreakRewards = '/daily-streak-rewards';
  static const String habitStreak = '/habit-streak';
  static const String moodWallpaper = '/mood-wallpaper';
  static const String lifeCountdown = '/life-countdown';

  // ── New Batch 2 Routes ──────────────────────────────────────────────────
  static const String escapeRoom = '/escape-room';
  static const String memoryMatch = '/memory-match';
  static const String whackAMole = '/whack-a-mole';
  static const String aiTherapist = '/ai-therapist';
  static const String aiChef = '/ai-chef';
  static const String aiFashionStylist = '/ai-fashion-stylist';

  // ── Admin Routes ──────────────────────────────────────────────────────
  static const String crashReporting = '/crash-reporting';
  static const String performanceMonitoring = '/performance-monitoring';
  static const String achievementManager = '/achievement-manager';
  static const String abTesting = '/ab-testing';

  // ── Route Map ───────────────────────────────────────────────────────────
  static Map<String, WidgetBuilder> get routes => {
    launcherHome: (_) => const AuthGuardScreen(
      child: LauncherShell(chatWidget: ChatHomePage(embedInShell: true)),
    ),
    launcherChat: (_) => const ChatHomePage(),
    chat: (_) => const ChatHomePage(),
    appDrawer: (_) => const AppDrawerPage(),
    wakeDebug: (_) => const WakewordDebugPage(),
    profile: (_) => const ProfileScreen(),
    editableProfile: (_) => const EditableProfilePage(),
    achievements: (_) => const AchievementsScreen(),
    achievementRoom: (_) => const AchievementRoomPage(),
    achievementsGallery: (_) => const AchievementsGalleryPage(),
    advancedSettings: (_) => const AdvancedSettingsPage(),
    aiArtGenerator: (_) => const AiArtGeneratorPage(),
    aiImageJournal: (_) => const AiImageJournalPage(),
    animeCalendar: (_) => const AnimeCalendarPage(),
    airingCalendar: (_) => const AiringCalendarPage(),
    opEdPlayer: (_) => const OpEdPlayerPage(),
    opEdAudioQuiz: (_) => const OpEdAudioQuizPage(),
    spoilerDiscussions: (_) => const SpoilerDiscussionsPage(),
    appVault: (_) => const AppVaultPage(),
    dataVault: (_) => const DataVaultPage(),
    animeSoundboard: (_) => const AnimeSoundboardPage(),
    ambientMixer: (_) => const AmbientMixerPage(),
    lofiRadio: (_) => const LofiRadioPage(),
    mangaTracker: (_) => const MangaTrackerPage(),
    animeMatchmaker: (_) => const AnimeMatchmakerPage(),
    animeQuiz: (_) => const AnimeQuizGamePage(),
    animeRecommender: (_) => const AnimeRecommenderPage(),
    animeSection: (_) => const AnimeSectionPage(),
    animeWordle: (_) => const AnimeWordlePage(),
    anniversary: (_) => const AnniversaryPage(),
    appIconPicker: (_) => const AppIconPickerPage(),
    appLogs: (_) => const AppLogsPage(),
    waifuPassport: (_) => const WaifuPassportPage(),
    dataPrivacy: (_) => const DataPrivacyPage(),
    e2eSync: (_) => const E2eSyncPage(),
    privacyMode: (_) => const PrivacyModePage(),
    bookRecommender: (_) => const BookRecommenderPage(),
    breathing: (_) => const BreathingExercisePage(),
    bucketList: (_) => const BucketListPage(),
    chatAnalytics: (_) => const ChatAnalyticsPage(),
    chatStatistics: (context) =>
        ChatStatisticsPage(messages: context.read<ChatProvider>().messages),
    checkinStreak: (_) => const CheckinStreakPage(),
    cloudSync: (_) => const CloudSyncPage(),
    commands: (_) => const CommandsPage(),
    comprehensiveFeaturesHub: (_) => const ComprehensiveFeaturesHub(),
    dailyAffirmations: (_) => const DailyAffirmationsPage(),
    dailyChallenge: (_) => const DailyChallengePage(),
    dailyCoupleChallenge: (_) => const DailyCoupleChallengePage(),
    dailyHoroscope: (_) => const DailyHoroscopePage(),
    dailyLoveLetter: (_) => const DailyLoveLetterPage(),
    dailyTrivia: (_) => const DailyTriviaPage(),
    dateNightPlanner: (_) => const DateNightPlannerPage(),
    drawLots: (_) => const DrawLotsPage(),
    dreamInterpreter: (_) => const DreamInterpreterPage(),
    dreamJournal: (_) => const DreamJournalPage(),
    episodeAlerts: (_) => const EpisodeAlertsPage(),
    fortuneCookie: (_) => const FortuneCookiePage(),
    friends: (_) => const FriendsPage(),
    gachaCollector: (_) => const GachaCollectorPage(),
    goalTracker: (_) => const GoalTrackerPage(),
    globalQuestBoard: (_) => const GlobalQuestBoardPage(),
    gratitudeJournal: (_) => const GratitudeJournalPage(),
    habitTracker: (_) => const HabitTrackerPage(),
    kaomojiPicker: (_) => const KaomojiPickerPage(),
    languageTranslator: (_) => const LanguageTranslatorPage(),
    lateNightMode: (_) => const LateNightModePage(),
    leaderboard: (_) => const LeaderboardPage(),
    lifeAdvice: (_) => const LifeAdvicePage(),
    lifeEvents: (_) => const LifeEventsPage(),
    loveLetter: (_) => const LoveLetterPage(),
    loveQuiz: (_) => const LoveQuizPage(),
    malSync: (_) => const MalSyncPage(),
    mangaSection: (_) => const MangaSectionPage(),
    mangaTranslator: (_) => const MangaTranslatorPage(),
    memoryBook: (_) => const MemoryBookPage(),
    memoryTimeline: (_) => const MemoryTimelinePage(),
    memoryWall: (_) => const MemoryWallPage(),
    miniGames: (_) => const GamesHubPage(),
    moodTracker: (_) => const MoodTrackerPage(),
    moodTracking: (_) => const MoodTrackerPage(),
    movieRecommender: (_) => const MovieRecommenderPage(),
    multiplePersonas: (_) => const MultiplePersonasPage(),
    musicPlayer: (_) => const MusicPlayerPage(),
    neverHaveIEver: (_) => const NeverHaveIEverPage(),
    notesPad: (_) => const NotesPadPage(),
    notificationsSettings: (_) => const NotificationsSettingsPage(),
    personalitySettings: (_) => const PersonalitySettingsPage(),
    pinnedMessages: (_) => const PinnedMessagesPage(),
    poemGenerator: (_) => const PoemGeneratorPage(),
    quoteOfDay: (_) => const QuoteOfDayPage(),
    recipeRecommender: (_) => const RecipeRecommenderPage(),
    relationshipAdvice: (_) => const RelationshipAdvicePage(),
    relationshipCoach: (_) => const RelationshipCoachPage(),
    relationshipEvolution: (_) => const RelationshipEvolutionPage(),
    relationshipLevelMap: (_) => const RelationshipLevelMapPage(),
    relationshipTimeline: (_) => const RelationshipTimelinePage(),
    relationshipTrivia: (_) => const RelationshipTriviaPage(),
    affectionSkillTree: (_) => const AffectionSkillTreePage(),
    datingSim: (_) => const DatingSimPage(),
    rockPaperScissors: (_) => const RockPaperScissorsPage(),
    roleplayScenario: (_) => const RoleplayScenarioPage(),
    scheduledMessages: (_) => const ScheduledMessagesPage(),
    sharedBucketList: (_) => const SharedBucketListPage(),
    sleepMode: (_) => const SleepModePage(),
    spinnerWheel: (_) => const SpinnerWheelPage(),
    starMap: (_) => const StarMapPage(),
    statsHabits: (_) => const StatsAndHabitsPage(),
    storyAdventure: (_) => const StoryAdventurePage(),
    storyMode: (_) => const StoryModePage(),
    studyTimer: (_) => const StudyTimerPage(),
    tarotReading: (_) => const TarotReadingPage(),
    themeAccent: (_) => const ThemeAccentPage(),
    themeSwitcher: (_) => const ThemeSwitcherPage(),
    ticTacToe: (_) => const TicTacToePage(),
    truthOrDare: (_) => const TruthOrDarePage(),
    twentyQuestions: (_) => const TwentyQuestionsPage(),
    virtualDate: (_) => const VirtualDatePage(),
    virtualGiftShop: (_) => const VirtualGiftShopPage(),
    voiceCall: (_) => WaifuVoiceCallScreen(),
    watchHistory: (_) => const WatchHistoryPage(),
    webStreamersHub: (_) => const WebStreamersHubPage(),
    wellnessReminders: (_) => const WellnessRemindersPage(),
    wordAssociation: (_) => const WordAssociationPage(),
    workoutPlanner: (_) => const WorkoutPlannerPage(),
    wouldYouRather: (_) => const WouldYouRatherPage(),
    writingHelper: (_) => const WritingHelperPage(),
    yearInReview: (_) => const YearInReviewPage(),
    zeroTwoCalendar: (_) => const ZeroTwoCalendarPage(),
    zeroTwoDiary: (_) => const ZeroTwoDiaryPage(),
    zeroTwoFacts: (_) => const ZeroTwoFactsPage(),

    // ── Real-Life Utility Routes ──────────────────────────────────────
    arRuler: (_) => const ArRulerPage(),
    billSplitter: (_) => const BillSplitterPage(),
    emergencySos: (_) => const EmergencySosPage(),
    medicationReminder: (_) => const MedicationReminderPage(),
    parkingSpotSaver: (_) => const ParkingSpotSaverPage(),
    passwordGenerator: (_) => const PasswordGeneratorPage(),
    qrScanner: (_) => const QrScannerPage(),
    smartScanner: (_) => const SmartScannerPage(),

    // ── Previously Missing Feature Routes ──────────────────────────────
    aiChef: (_) => const AiChefPage(),
    aiDebugPanel: (_) => const AiDebugPanelPage(),
    aiFashionStylist: (_) => const AiFashionStylistPage(),
    aiPersonalityModes: (_) => const AiPersonalityModesPage(),
    aiTherapist: (_) => const AiTherapistPage(),
    personalizationControls: (_) => const PersonalizationControlsPage(),
    aiStoryGame: (_) => const AiStoryGamePage(),
    autoLearning: (_) => const AutoLearningPage(),
    autoLifeLog: (_) => const AutoLifeLogPage(),
    backgroundInsights: (_) => const BackgroundInsightsPage(),
    chatShareExport: (_) => const ChatShareExportPage(),
    codeReviewer: (_) => const CodeReviewerPage(),
    dayRecap: (_) => const DayRecapPage(),
    digitalClone: (_) => const DigitalClonePage(),
    dreamMode: (_) => const DreamModePage(),
    errorMemory: (_) => const ErrorMemoryPage(),
    fileIntelligence: (_) => const FileIntelligencePage(),
    futureSim: (_) => const FutureSimPage(),
    knowledgeGraph: (_) => const KnowledgeGraphPage(),
    lifeSim: (_) => const LifeSimPage(),
    memoryStack: (_) => const MemoryStackPage(),
    personalSearch: (_) => const PersonalSearchPage(),
    pluginSystem: (_) => const PluginSystemPage(),
    projectGenerator: (_) => const ProjectGeneratorPage(),
    quests: (_) => const QuestsPage(),
    rewardSystem: (_) => const RewardSystemPage(),
    secondBrain: (_) => const SecondBrainPage(),
    secretNotes: (_) => const SecretNotesPage(),
    selfImprovement: (_) => const SelfImprovementPage(),
    taskExecutor: (_) => const TaskExecutorPage(),
    companionEngine: (_) => const CompanionEnginePage(),
    linuxShell: (_) => const LinuxShellPage(),
    thoughtCapture: (_) => const ThoughtCapturePage(),
    voiceEmotionDetector: (_) => const VoiceEmotionDetectorPage(),
    // AO33: dev mode stripped in release — kReleaseMode guard.
    waifuDevMode: (_) => DevModeGuard.isDevEnabled
        ? const WaifuDevModePage()
        : const _DevDisabledPage(),
    waifuXpLevel: (_) => const WaifuXpLevelPage(),
    workflowEngine: (_) => const WorkflowEnginePage(),
    gacha: (_) => const GachaPage(),
    geofencingSettings: (_) => const GeofencingSettingsPage(),
    memoryVault: (_) => const MemoryVaultPage(),
    AppRouter.morningGreetingCard: (_) => MorningGreetingCard(onDismiss: () {}),
    AppRouter.budgetCoach: (_) => const BudgetCoachPage(),
    AppRouter.quickPay: (_) => const QuickPayPage(),
    AppRouter.stressDetection: (_) => const StressDetectionPage(),
    AppRouter.meditationGuide: (_) => const MeditationGuidePage(),
    AppRouter.sleepTracking: (_) => const SleepTrackingPage(),

    AppRouter.orbitalStrike: (_) => const OrbitalStrikePage(),
    AppRouter.battleCry: (_) => const BattleCryPage(),
    AppRouter.guardianSummon: (_) => const GuardianSummonPage(),
    AppRouter.timeFreeze: (_) => const TimeFreezePage(),
    AppRouter.phantomEcho: (_) => const PhantomEchoPage(),
    AppRouter.quantumLeap: (_) => const QuantumLeapPage(),
    AppRouter.berserkerFury: (_) => const BerserkerFuryPage(),
    AppRouter.nullZone: (_) => const NullZonePage(),
    AppRouter.massResurgence: (_) => const MassResurgencePage(),
    AppRouter.finalJudgment: (_) => const FinalJudgmentPage(),
    AppRouter.futureSimulation: (_) => const FutureSimulationPage(),
    AppRouter.multiAgentBrain: (_) => const MultiAgentBrainPage(),
    AppRouter.lifeOs: (_) => const LifeOsDashboard(),

    // ── New Feature Route Mappings ────────────────────────────────────
    AppRouter.dailyRitual: (_) => const DailyRitualPage(),
    AppRouter.lifeDashboard: (_) => const LifeDashboardPage(),
    AppRouter.memoryCapsule: (_) => const MemoryCapsulePage(),
    AppRouter.ambientSoundscapes: (_) => const AmbientSoundscapesPage(),
    AppRouter.aiPhotoAnimeifier: (_) => const AiPhotoAnimeifierPage(),
    AppRouter.smartMoodJournal: (_) => const SmartMoodJournalPage(),
    AppRouter.couplesMode: (_) => const CouplesModePage(),

    // ── New Batch 1 Route Mappings ────────────────────────────────────
    AppRouter.cardBattle: (_) => const CardBattlePage(),
    AppRouter.rhythmGame: (_) => const RhythmGamePage(),
    AppRouter.drawingDuel: (_) => const DrawingDuelPage(),
    AppRouter.codeGenerator: (_) => const CodeGeneratorPage(),
    AppRouter.journalingAssistant: (_) => const JournalingAssistantPage(),
    AppRouter.multiTurnReasoning: (_) => const MultiTurnReasoningPage(),
    AppRouter.chatCards: (_) => const ChatCardsPage(),
    AppRouter.collaborativePlaylist: (_) => const CollaborativePlaylistPage(),
    AppRouter.aiPenPal: (_) => const AiPenPalPage(),
    AppRouter.loveCalculator: (_) => const LoveCalculatorPage(),
    AppRouter.calorieTracker: (_) => const CalorieTrackerPage(),
    AppRouter.workoutTimer: (_) => const WorkoutTimerPage(),
    AppRouter.healthDashboard: (_) => const HealthDashboardPage(),
    AppRouter.sleepStory: (_) => const SleepStoryPage(),
    AppRouter.focusTimer: (_) => const FocusTimerPage(),
    AppRouter.subscriptionTracker: (_) => const SubscriptionTrackerPage(),
    AppRouter.goalProgressBoard: (_) => const GoalProgressBoardPage(),
    AppRouter.smartInvoice: (_) => const SmartInvoicePage(),
    AppRouter.expenseSplit: (_) => const ExpenseSplitPage(),
    AppRouter.cosplayGuide: (_) => const CosplayGuidePage(),
    AppRouter.voiceActingScript: (_) => const VoiceActingScriptPage(),
    AppRouter.memeGenerator: (_) => const MemeGeneratorPage(),
    AppRouter.storyBrancher: (_) => const StoryBrancherPage(),
    AppRouter.chatSearch: (_) => const ChatSearchPage(),
    AppRouter.exportChat: (_) => const ExportChatPage(),
    AppRouter.batterySaver: (_) => const BatterySaverPage(),
    AppRouter.dailyStreakRewards: (_) => const DailyStreakRewardsPage(),
    AppRouter.habitStreak: (_) => const HabitStreakPage(),
    AppRouter.moodWallpaper: (_) => const MoodWallpaperPage(),
    AppRouter.lifeCountdown: (_) => const LifeCountdownPage(),

    // ── New Batch 2 Route Mappings ────────────────────────────────────
    AppRouter.escapeRoom: (_) => const EscapeRoomPage(),
    AppRouter.memoryMatch: (_) => const MemoryMatchPage(),
    AppRouter.whackAMole: (_) => const WhackAMolePage(),

    // ── Admin Route Mappings ─────────────────────────────────────────
    AppRouter.crashReporting: (_) => const CrashReportingPage(),
    AppRouter.performanceMonitoring: (_) => const PerformanceMonitoringPage(),
    AppRouter.achievementManager: (_) => const AchievementManagerPage(),
    AppRouter.abTesting: (_) => const ABTestingPage(),
  };

  /// N9: routes whose screen cannot be built from the route name alone.
  ///
  /// These screens take required constructor arguments and are therefore
  /// pushed with an explicit `MaterialPageRoute` (or a static factory) instead
  /// of `Navigator.pushNamed`. They are the inventory a future declarative
  /// router has to cover with typed parameters — see
  /// `docs/go_router_migration_plan.md`.
  ///
  /// Named routes currently registered in [routes]: **none**. Every builder in
  /// [routes] ignores `RouteSettings.arguments`, so [routeSpecs] reports
  /// `requiresArgs: false` for all of them today.
  static const List<ArgTakingScreen> argTakingScreens = <ArgTakingScreen>[
    ArgTakingScreen(
      routeName: null,
      screen: 'AnimatedSplashScreen',
      file: 'lib/screens/utilities/animated_splash_screen.dart',
      args: 'takes an explicit `nextScreen`; entered from `main()`',
    ),
    ArgTakingScreen(
      routeName: null,
      screen: 'HubPage',
      file: 'lib/screens/utilities/hub_page.dart',
      args: 'takes the section list it should render',
    ),
    ArgTakingScreen(
      routeName: null,
      screen: 'MorningGreetingCard',
      file: 'lib/screens/rituals/morning_greeting_card.dart',
      args: '`onDismiss` is passed positionally by the route map',
    ),
  ];

  /// N9: machine-readable metadata for every named route.
  ///
  /// Built from [routes] so it can never drift from the actual registry, with
  /// [requiresArgs] filled in from [argTakingScreens]. Purely additive: [routes]
  /// and [onGenerateRoute] keep their current shape until the migration
  /// described in `docs/go_router_migration_plan.md` actually happens.
  static Map<String, AppRouteSpec> get routeSpecs => <String, AppRouteSpec>{
    for (final MapEntry<String, WidgetBuilder> entry in routes.entries)
      entry.key: AppRouteSpec(
        name: entry.key,
        builder: entry.value,
        requiresArgs: requiresRouteArgs(entry.key),
      ),
  };

  /// Whether [routeName] needs `RouteSettings.arguments` to build its screen.
  static bool requiresRouteArgs(String routeName) =>
      argTakingScreens.any((ArgTakingScreen s) => s.routeName == routeName);

  /// N9: legacy route name → canonical replacement.
  ///
  /// Empty on purpose: no route has been renamed yet. During the migration this
  /// is the single source of truth for keeping deep links (notification
  /// payloads send a route *name*, see `FcmService`) working after a route is
  /// renamed to a path-style URL.
  static const Map<String, String> legacyRouteRedirects = <String, String>{};

  /// Resolves [routeName] through [legacyRouteRedirects]. Renamed routes can be
  /// kept reachable from old notification payloads and bookmarks.
  static String resolveRouteName(String? routeName) {
    if (routeName == null) return '';
    return legacyRouteRedirects[routeName] ?? routeName;
  }

  /// Page transition for named routes.
  ///
  /// N8: the animation now comes from the app's `PageTransitionsTheme`
  /// (see `AppThemes._build`) instead of a bespoke slide + fade + scale
  /// composition, so every platform gets its Material 3 transition — including
  /// the Android predictive-back gesture — from a single place.
  ///
  /// The public shape is unchanged on purpose: notification taps
  /// (`FcmService`) call this with a bare `RouteSettings(name: route)`, so it
  /// must keep returning a pushable `Route<dynamic>` for any known name and
  /// falling back to [onUnknownRoute] for unknown ones.
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    // N9: `legacyRouteRedirects` is empty today, so this is an identity lookup —
    // it exists so a renamed route can keep resolving old notification payloads.
    final builder = routes[resolveRouteName(settings.name)];
    if (builder == null) {
      return onUnknownRoute(settings);
    }

    late final PageRouteBuilder<dynamic> route;
    route = PageRouteBuilder<dynamic>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 250),
      maintainState: true,
      pageBuilder: (context, _, _) => RepaintBoundary(child: builder(context)),
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          Theme.of(context).pageTransitionsTheme.buildTransitions<dynamic>(
            route,
            context,
            animation,
            secondaryAnimation,
            child,
          ),
    );
    return route;
  }

  static Route<dynamic> onUnknownRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Page not found')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Route "${settings.name ?? 'unknown'}" is not available.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

/// Metadata for one entry of the named-route registry (N9).
///
/// Deliberately additive and decoupled from any particular router package: the
/// declarative-router migration described in `docs/go_router_migration_plan.md`
/// consumes these specs, while the app keeps running on Navigator 1.0.
@immutable
class AppRouteSpec {
  const AppRouteSpec({
    required this.name,
    required this.builder,
    this.requiresArgs = false,
  });

  /// Route name as registered in [AppRouter.routes] (a `'/kebab-case'` string).
  final String name;

  /// The widget builder currently used for [name].
  final WidgetBuilder builder;

  /// True when the target screen needs data passed alongside the route name.
  /// All current entries are `false` — see [AppRouter.argTakingScreens] for the
  /// screens that are pushed directly because they take arguments.
  final bool requiresArgs;

  @override
  String toString() => 'AppRouteSpec($name, requiresArgs: $requiresArgs)';
}

/// A screen that cannot be reached through a bare `Navigator.pushNamed` because
/// it takes required constructor arguments (N9 inventory).
@immutable
class ArgTakingScreen {
  const ArgTakingScreen({
    required this.routeName,
    required this.screen,
    required this.file,
    required this.args,
  });

  /// The registered route name when one exists, otherwise `null` for screens
  /// that are not part of [AppRouter.routes] at all.
  final String? routeName;

  /// Class name of the screen.
  final String screen;

  /// Source file, so the inventory can be audited without guessing.
  final String file;

  /// What the screen needs in order to be built.
  final String args;

  @override
  String toString() => 'ArgTakingScreen(${routeName ?? screen})';
}

/// AO33: release placeholder for stripped dev routes.
class _DevDisabledPage extends StatelessWidget {
  const _DevDisabledPage();
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(child: Text('Not available in release builds')),
  );
}
