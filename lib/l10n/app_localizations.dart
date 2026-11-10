import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_ja.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizationsEn();
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ar'),
    Locale('hi'),
    Locale('ja'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Anime Waifu'**
  String get appTitle;

  /// No description provided for @zeroTwo.
  ///
  /// In en, this message translates to:
  /// **'Zero Two'**
  String get zeroTwo;

  /// No description provided for @onboardingWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Your AI Companion'**
  String get onboardingWelcome;

  /// No description provided for @onboardingDesc.
  ///
  /// In en, this message translates to:
  /// **'Your personal anime-style AI assistant for conversations, voice, and more.'**
  String get onboardingDesc;

  /// No description provided for @btnContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get btnContinue;

  /// No description provided for @btnGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get btnGetStarted;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @appLockTitle.
  ///
  /// In en, this message translates to:
  /// **'App Lock'**
  String get appLockTitle;

  /// No description provided for @appLockDesc.
  ///
  /// In en, this message translates to:
  /// **'Protect your chats with biometric or PIN'**
  String get appLockDesc;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Encrypted Backup'**
  String get backupTitle;

  /// No description provided for @backupDesc.
  ///
  /// In en, this message translates to:
  /// **'Securely backup your chat history'**
  String get backupDesc;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search conversations...'**
  String get searchHint;

  /// No description provided for @noMessages.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Start a conversation!'**
  String get noMessages;

  /// No description provided for @typeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type your message...'**
  String get typeMessage;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @listening.
  ///
  /// In en, this message translates to:
  /// **'Listening...'**
  String get listening;

  /// No description provided for @stopListening.
  ///
  /// In en, this message translates to:
  /// **'Stop listening'**
  String get stopListening;

  /// No description provided for @wakeWordDetected.
  ///
  /// In en, this message translates to:
  /// **'Wake word detected'**
  String get wakeWordDetected;

  /// No description provided for @wakeWordListening.
  ///
  /// In en, this message translates to:
  /// **'Say \"Hey Zero Two\" to wake'**
  String get wakeWordListening;

  /// No description provided for @checkIn.
  ///
  /// In en, this message translates to:
  /// **'Check In'**
  String get checkIn;

  /// No description provided for @checkInTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Check-In'**
  String get checkInTitle;

  /// No description provided for @checkInDesc.
  ///
  /// In en, this message translates to:
  /// **'How are you feeling today?'**
  String get checkInDesc;

  /// No description provided for @voiceInput.
  ///
  /// In en, this message translates to:
  /// **'Voice Input'**
  String get voiceInput;

  /// No description provided for @camera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get camera;

  /// No description provided for @gallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get gallery;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @help.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get help;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'YOU'**
  String get you;

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @generatedMusic.
  ///
  /// In en, this message translates to:
  /// **'Generated Music'**
  String get generatedMusic;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorGeneric;

  /// No description provided for @noInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get noInternet;

  /// No description provided for @failedToLoad.
  ///
  /// In en, this message translates to:
  /// **'Failed to load'**
  String get failedToLoad;

  /// No description provided for @tapToRetry.
  ///
  /// In en, this message translates to:
  /// **'Tap to retry'**
  String get tapToRetry;

  /// No description provided for @healthDashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Health Dashboard'**
  String get healthDashboardTitle;

  /// No description provided for @healthScore.
  ///
  /// In en, this message translates to:
  /// **'Health Score'**
  String get healthScore;

  /// No description provided for @healthScoreGreat.
  ///
  /// In en, this message translates to:
  /// **'Great job! 🎉'**
  String get healthScoreGreat;

  /// No description provided for @healthScoreGood.
  ///
  /// In en, this message translates to:
  /// **'Keep going! 💪'**
  String get healthScoreGood;

  /// No description provided for @healthScoreNeedsCare.
  ///
  /// In en, this message translates to:
  /// **'Take care of yourself! 💜'**
  String get healthScoreNeedsCare;

  /// No description provided for @waterIntake.
  ///
  /// In en, this message translates to:
  /// **'Water Intake'**
  String get waterIntake;

  /// No description provided for @sleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get sleep;

  /// No description provided for @steps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get steps;

  /// No description provided for @currentMood.
  ///
  /// In en, this message translates to:
  /// **'Current Mood'**
  String get currentMood;

  /// No description provided for @stressLevel.
  ///
  /// In en, this message translates to:
  /// **'Stress Level'**
  String get stressLevel;

  /// No description provided for @stressLow.
  ///
  /// In en, this message translates to:
  /// **'Low 😌'**
  String get stressLow;

  /// No description provided for @stressMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium 😐'**
  String get stressMedium;

  /// No description provided for @stressHigh.
  ///
  /// In en, this message translates to:
  /// **'High 😰'**
  String get stressHigh;

  /// No description provided for @recommendations.
  ///
  /// In en, this message translates to:
  /// **'Recommendations'**
  String get recommendations;

  /// No description provided for @tipWater.
  ///
  /// In en, this message translates to:
  /// **'💧 Drink more water today!'**
  String get tipWater;

  /// No description provided for @tipSleep.
  ///
  /// In en, this message translates to:
  /// **'😴 Try to get 7-8 hours of sleep.'**
  String get tipSleep;

  /// No description provided for @tipSteps.
  ///
  /// In en, this message translates to:
  /// **'🚶 Take a walk to reach your daily steps goal!'**
  String get tipSteps;

  /// No description provided for @tipStress.
  ///
  /// In en, this message translates to:
  /// **'🧘 Try a breathing exercise.'**
  String get tipStress;

  /// No description provided for @tipMood.
  ///
  /// In en, this message translates to:
  /// **'😊 Log your mood to track patterns.'**
  String get tipMood;

  /// No description provided for @tipGreat.
  ///
  /// In en, this message translates to:
  /// **'🎉 You\'re doing great! Keep it up!'**
  String get tipGreat;

  /// No description provided for @dailyStepsGoal.
  ///
  /// In en, this message translates to:
  /// **'Daily steps goal'**
  String get dailyStepsGoal;

  /// No description provided for @stepsGoalHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 10000'**
  String get stepsGoalHint;

  /// No description provided for @stepsSuffix.
  ///
  /// In en, this message translates to:
  /// **'steps'**
  String get stepsSuffix;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @glasses.
  ///
  /// In en, this message translates to:
  /// **'glasses'**
  String get glasses;

  /// No description provided for @hours.
  ///
  /// In en, this message translates to:
  /// **'hours'**
  String get hours;

  /// No description provided for @allApps.
  ///
  /// In en, this message translates to:
  /// **'All Apps'**
  String get allApps;

  /// No description provided for @searchAppsHint.
  ///
  /// In en, this message translates to:
  /// **'Search apps...'**
  String get searchAppsHint;

  /// No description provided for @noAppsFound.
  ///
  /// In en, this message translates to:
  /// **'No apps found'**
  String get noAppsFound;

  /// No description provided for @tryDifferentSearch.
  ///
  /// In en, this message translates to:
  /// **'Try a different search'**
  String get tryDifferentSearch;

  /// No description provided for @failedToLoadApps.
  ///
  /// In en, this message translates to:
  /// **'Failed to load apps'**
  String get failedToLoadApps;

  /// No description provided for @checkConnectionAndRetry.
  ///
  /// In en, this message translates to:
  /// **'Please check your connection and try again'**
  String get checkConnectionAndRetry;

  /// No description provided for @cleanerShell.
  ///
  /// In en, this message translates to:
  /// **'Cleaner shell'**
  String get cleanerShell;

  /// No description provided for @adult.
  ///
  /// In en, this message translates to:
  /// **'Adult'**
  String get adult;

  /// No description provided for @anime.
  ///
  /// In en, this message translates to:
  /// **'Anime'**
  String get anime;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @reload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get reload;

  /// No description provided for @hideStr.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hideStr;

  /// No description provided for @showStr.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get showStr;

  /// No description provided for @pageLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load page'**
  String get pageLoadFailed;

  /// No description provided for @pageLoadErrorDesc.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load this page. Check your internet and try again.'**
  String get pageLoadErrorDesc;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get tryAgain;

  /// No description provided for @greetingGoodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good Morning'**
  String get greetingGoodMorning;

  /// No description provided for @greetingGoodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good Afternoon'**
  String get greetingGoodAfternoon;

  /// No description provided for @greetingGoodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good Evening'**
  String get greetingGoodEvening;

  /// No description provided for @greetingGoodNight.
  ///
  /// In en, this message translates to:
  /// **'Good Night'**
  String get greetingGoodNight;

  /// No description provided for @waifuSubtitleMorning.
  ///
  /// In en, this message translates to:
  /// **'Rise and shine, Darling ♡'**
  String get waifuSubtitleMorning;

  /// No description provided for @waifuSubtitleAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Missed me, Darling?'**
  String get waifuSubtitleAfternoon;

  /// No description provided for @waifuSubtitleEvening.
  ///
  /// In en, this message translates to:
  /// **'Welcome home, Darling ♡'**
  String get waifuSubtitleEvening;

  /// No description provided for @waifuSubtitleNight.
  ///
  /// In en, this message translates to:
  /// **'Still awake, Darling?'**
  String get waifuSubtitleNight;

  /// No description provided for @offlineModeBanner.
  ///
  /// In en, this message translates to:
  /// **'No internet connection — using offline mode'**
  String get offlineModeBanner;

  /// No description provided for @backOnline.
  ///
  /// In en, this message translates to:
  /// **'Back online ✨'**
  String get backOnline;

  /// No description provided for @aiFeedbackThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get aiFeedbackThinking;

  /// No description provided for @aiFeedbackListening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get aiFeedbackListening;

  /// No description provided for @aiFeedbackGenerating.
  ///
  /// In en, this message translates to:
  /// **'Generating…'**
  String get aiFeedbackGenerating;

  /// No description provided for @aiFeedbackNoResults.
  ///
  /// In en, this message translates to:
  /// **'No results — try a different search'**
  String get aiFeedbackNoResults;

  /// No description provided for @aiFeedbackSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Try \"restaurant last Sunday\"'**
  String get aiFeedbackSearchHint;

  /// No description provided for @aiFeedbackShared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get aiFeedbackShared;

  /// No description provided for @aiFeedbackDraftRestored.
  ///
  /// In en, this message translates to:
  /// **'Draft restored'**
  String get aiFeedbackDraftRestored;

  /// No description provided for @aiFeedbackLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong — pull to retry'**
  String get aiFeedbackLoadFailed;

  /// No description provided for @gamesTitle.
  ///
  /// In en, this message translates to:
  /// **'GAME ZONE'**
  String get gamesTitle;

  /// No description provided for @gamesArcadeMood.
  ///
  /// In en, this message translates to:
  /// **'ARCADE MOOD'**
  String get gamesArcadeMood;

  /// No description provided for @gamesHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Game Hub'**
  String get gamesHubTitle;

  /// No description provided for @gamesHubDesc.
  ///
  /// In en, this message translates to:
  /// **'Jump between reflex, puzzle, and quiz modes without losing the arcade vibe.'**
  String get gamesHubDesc;

  /// No description provided for @gamesCategories.
  ///
  /// In en, this message translates to:
  /// **'GAME CATEGORIES'**
  String get gamesCategories;

  /// No description provided for @gamesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search games...'**
  String get gamesSearchHint;

  /// No description provided for @gamesSortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get gamesSortLabel;

  /// No description provided for @gamesSortLevel.
  ///
  /// In en, this message translates to:
  /// **'Highest level'**
  String get gamesSortLevel;

  /// No description provided for @gamesSortPlayed.
  ///
  /// In en, this message translates to:
  /// **'Most played'**
  String get gamesSortPlayed;

  /// No description provided for @gamesSortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get gamesSortName;

  /// No description provided for @gamesQuickPlay.
  ///
  /// In en, this message translates to:
  /// **'Quick Play'**
  String get gamesQuickPlay;

  /// No description provided for @gamesNew.
  ///
  /// In en, this message translates to:
  /// **'NEW'**
  String get gamesNew;

  /// No description provided for @gamesUpdated.
  ///
  /// In en, this message translates to:
  /// **'UPDATED'**
  String get gamesUpdated;

  /// No description provided for @gamesOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get gamesOffline;

  /// No description provided for @gamesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your stats'**
  String get gamesLoadFailed;

  /// No description provided for @gamesCatAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get gamesCatAll;

  /// No description provided for @gamesCatPuzzle.
  ///
  /// In en, this message translates to:
  /// **'Puzzle'**
  String get gamesCatPuzzle;

  /// No description provided for @gamesCatAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get gamesCatAction;

  /// No description provided for @gamesCatQuiz.
  ///
  /// In en, this message translates to:
  /// **'Quiz'**
  String get gamesCatQuiz;

  /// No description provided for @gamesCatArcade.
  ///
  /// In en, this message translates to:
  /// **'Arcade'**
  String get gamesCatArcade;

  /// No description provided for @adminHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin Hub'**
  String get adminHubTitle;

  /// No description provided for @adminHubSubtitle.
  ///
  /// In en, this message translates to:
  /// **'System control, monitoring, and integrations'**
  String get adminHubSubtitle;

  /// No description provided for @adminHeaderBlurb.
  ///
  /// In en, this message translates to:
  /// **'Focused tools for operations, integrations, and system visibility.'**
  String get adminHeaderBlurb;

  /// No description provided for @adminToolsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} tools'**
  String adminToolsCount(int count);

  /// No description provided for @adminSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search admin tools...'**
  String get adminSearchHint;

  /// No description provided for @adminEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No tools found'**
  String get adminEmptyTitle;

  /// No description provided for @adminEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or pick another category.'**
  String get adminEmptySubtitle;

  /// No description provided for @adminClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get adminClearSearch;

  /// No description provided for @adminEmptyCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get adminEmptyCategoryTitle;

  /// No description provided for @adminEmptyCategorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'This category has no tools configured.'**
  String get adminEmptyCategorySubtitle;

  /// No description provided for @adminConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Run \"{label}\"?'**
  String adminConfirmTitle(String label);

  /// No description provided for @adminConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This is a sensitive admin action. Do you want to continue?'**
  String get adminConfirmBody;

  /// No description provided for @adminSystemOk.
  ///
  /// In en, this message translates to:
  /// **'System is running optimally'**
  String get adminSystemOk;

  /// No description provided for @adminBackupInfo.
  ///
  /// In en, this message translates to:
  /// **'Last backup: Today at 10:30 AM'**
  String get adminBackupInfo;

  /// No description provided for @adminCategoryUserManagement.
  ///
  /// In en, this message translates to:
  /// **'👤 User Management'**
  String get adminCategoryUserManagement;

  /// No description provided for @adminCategoryUsersShort.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get adminCategoryUsersShort;

  /// No description provided for @adminCategoryIntegrations.
  ///
  /// In en, this message translates to:
  /// **'🎮 Integrations'**
  String get adminCategoryIntegrations;

  /// No description provided for @adminCategoryIntegrationsShort.
  ///
  /// In en, this message translates to:
  /// **'Integrations'**
  String get adminCategoryIntegrationsShort;

  /// No description provided for @adminCategorySystem.
  ///
  /// In en, this message translates to:
  /// **'📊 System'**
  String get adminCategorySystem;

  /// No description provided for @adminCategorySystemShort.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get adminCategorySystemShort;

  /// No description provided for @adminToolDashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin Dashboard'**
  String get adminToolDashboardTitle;

  /// No description provided for @adminToolDashboardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Moderation, analytics, feature flags'**
  String get adminToolDashboardSubtitle;

  /// No description provided for @adminToolDiscordTitle.
  ///
  /// In en, this message translates to:
  /// **'Discord Webhooks'**
  String get adminToolDiscordTitle;

  /// No description provided for @adminToolDiscordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Event streaming & achievement sharing'**
  String get adminToolDiscordSubtitle;

  /// No description provided for @adminToolSystemHealthTitle.
  ///
  /// In en, this message translates to:
  /// **'System Health'**
  String get adminToolSystemHealthTitle;

  /// No description provided for @adminToolSystemHealthSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Monitor app performance & health'**
  String get adminToolSystemHealthSubtitle;

  /// No description provided for @adminToolBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup & Restore'**
  String get adminToolBackupTitle;

  /// No description provided for @adminToolBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud settings sync & backup'**
  String get adminToolBackupSubtitle;

  /// No description provided for @adminToolSystemLogsTitle.
  ///
  /// In en, this message translates to:
  /// **'Live System Logs'**
  String get adminToolSystemLogsTitle;

  /// No description provided for @adminToolSystemLogsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Real-time logs & diagnostic stream'**
  String get adminToolSystemLogsSubtitle;

  /// No description provided for @no_connection.
  ///
  /// In en, this message translates to:
  /// **'No connection'**
  String get no_connection;

  /// No description provided for @recording_started.
  ///
  /// In en, this message translates to:
  /// **'Recording started'**
  String get recording_started;

  /// No description provided for @recording_stopped.
  ///
  /// In en, this message translates to:
  /// **'Recording stopped'**
  String get recording_stopped;

  /// No description provided for @sending.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get sending;

  /// No description provided for @sent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get sent;

  /// No description provided for @failed_to_send.
  ///
  /// In en, this message translates to:
  /// **'Failed to send'**
  String get failed_to_send;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// Generic fallback error message shown when no specific error message is available.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get error_generic;

  /// Pluralized item count
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No items} =1{One item} other{{count} items}}'**
  String itemCount(num count);

  /// No description provided for @wakeDebugTitle.
  ///
  /// In en, this message translates to:
  /// **'Wakeword Debug'**
  String get wakeDebugTitle;

  /// No description provided for @wakeEngineState.
  ///
  /// In en, this message translates to:
  /// **'Engine State'**
  String get wakeEngineState;

  /// No description provided for @statusRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get statusRunning;

  /// No description provided for @statusDebugLogs.
  ///
  /// In en, this message translates to:
  /// **'Debug logs'**
  String get statusDebugLogs;

  /// No description provided for @actStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get actStart;

  /// No description provided for @actStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get actStop;

  /// No description provided for @actRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get actRestart;

  /// No description provided for @actTestTrigger.
  ///
  /// In en, this message translates to:
  /// **'Test trigger'**
  String get actTestTrigger;

  /// No description provided for @actTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get actTest;

  /// No description provided for @wakeNoKeywords.
  ///
  /// In en, this message translates to:
  /// **'No keywords available (service not initialised).'**
  String get wakeNoKeywords;

  /// No description provided for @wakeLoadedKeywords.
  ///
  /// In en, this message translates to:
  /// **'Loaded Keywords'**
  String get wakeLoadedKeywords;

  /// No description provided for @wakeNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get wakeNotes;

  /// No description provided for @wakeNotesBody.
  ///
  /// In en, this message translates to:
  /// **'Toggle \"Debug logs\" and speak \"Zerotwo\" to watch [WakeWord] Prob= logs in `flutter logs | grep WakeWord`.\n\nUse \"Test trigger\" to fire the wake callback directly — this proves the wake -> STT -> assistant tunnel without the ONNX model, isolating detection from response.'**
  String get wakeNotesBody;

  /// No description provided for @wakeDebugModeOn.
  ///
  /// In en, this message translates to:
  /// **'Debug mode: ON'**
  String get wakeDebugModeOn;

  /// No description provided for @wakeStarted.
  ///
  /// In en, this message translates to:
  /// **'Wake engine started'**
  String get wakeStarted;

  /// No description provided for @wakeNotInitialised.
  ///
  /// In en, this message translates to:
  /// **'Wake engine not initialised — enable wake word in settings first'**
  String get wakeNotInitialised;

  /// No description provided for @startFailed.
  ///
  /// In en, this message translates to:
  /// **'Start failed'**
  String get startFailed;

  /// No description provided for @wakeStopped.
  ///
  /// In en, this message translates to:
  /// **'Wake engine stopped'**
  String get wakeStopped;

  /// No description provided for @manualTrigger.
  ///
  /// In en, this message translates to:
  /// **'Manual trigger fired (index 0)'**
  String get manualTrigger;

  /// No description provided for @triggered.
  ///
  /// In en, this message translates to:
  /// **'Triggered'**
  String get triggered;

  /// No description provided for @toggleVerboseLogs.
  ///
  /// In en, this message translates to:
  /// **'Toggle verbose logs'**
  String get toggleVerboseLogs;

  /// No description provided for @confirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm action'**
  String get confirmAction;

  /// No description provided for @thisWillRemoveTheItemFromTheList.
  ///
  /// In en, this message translates to:
  /// **'This will remove the item from the list.'**
  String get thisWillRemoveTheItemFromTheList;

  /// No description provided for @personalizedLearning.
  ///
  /// In en, this message translates to:
  /// **'Personalized Learning'**
  String get personalizedLearning;

  /// No description provided for @newPath.
  ///
  /// In en, this message translates to:
  /// **'New Path'**
  String get newPath;

  /// No description provided for @generateRecommendation.
  ///
  /// In en, this message translates to:
  /// **'Generate Recommendation'**
  String get generateRecommendation;

  /// No description provided for @pPPH.
  ///
  /// In en, this message translates to:
  /// **'{p0} • {p1} • {p2}h'**
  String pPPH(Object p0, Object p1, Object p2);

  /// No description provided for @pComplete.
  ///
  /// In en, this message translates to:
  /// **'{p0}% complete'**
  String pComplete(Object p0);

  /// No description provided for @pModules.
  ///
  /// In en, this message translates to:
  /// **'{p0} modules'**
  String pModules(Object p0);

  /// No description provided for @pMin.
  ///
  /// In en, this message translates to:
  /// **'{p0} min'**
  String pMin(Object p0);

  /// No description provided for @p.
  ///
  /// In en, this message translates to:
  /// **'{p0}/10'**
  String p(Object p0);

  /// No description provided for @learningOutcomes.
  ///
  /// In en, this message translates to:
  /// **'Learning Outcomes'**
  String get learningOutcomes;

  /// No description provided for @sessionP.
  ///
  /// In en, this message translates to:
  /// **'Session {p0}'**
  String sessionP(Object p0);

  /// No description provided for @pP.
  ///
  /// In en, this message translates to:
  /// **'{p0}% • {p1}'**
  String pP(Object p0, Object p1);

  /// No description provided for @newLearningPath.
  ///
  /// In en, this message translates to:
  /// **'New Learning Path'**
  String get newLearningPath;

  /// No description provided for @createPath.
  ///
  /// In en, this message translates to:
  /// **'Create Path'**
  String get createPath;

  /// No description provided for @skillGapAnalyzer.
  ///
  /// In en, this message translates to:
  /// **'Skill Gap Analyzer'**
  String get skillGapAnalyzer;

  /// No description provided for @newAssessment.
  ///
  /// In en, this message translates to:
  /// **'New Assessment'**
  String get newAssessment;

  /// No description provided for @createAssessment.
  ///
  /// In en, this message translates to:
  /// **'Create Assessment'**
  String get createAssessment;

  /// No description provided for @rateASkill.
  ///
  /// In en, this message translates to:
  /// **'Rate a Skill'**
  String get rateASkill;

  /// No description provided for @score.
  ///
  /// In en, this message translates to:
  /// **'Score: '**
  String get score;

  /// No description provided for @submitScore.
  ///
  /// In en, this message translates to:
  /// **'Submit Score'**
  String get submitScore;

  /// No description provided for @analysis.
  ///
  /// In en, this message translates to:
  /// **'Analysis'**
  String get analysis;

  /// No description provided for @noGapsIdentifiedYet.
  ///
  /// In en, this message translates to:
  /// **'No gaps identified yet'**
  String get noGapsIdentifiedYet;

  /// No description provided for @completeAnAssessmentToFindAreasT.
  ///
  /// In en, this message translates to:
  /// **'Complete an assessment to find areas to improve'**
  String get completeAnAssessmentToFindAreasT;

  /// No description provided for @identifiedGapsP.
  ///
  /// In en, this message translates to:
  /// **'Identified Gaps ({p0})'**
  String identifiedGapsP(Object p0);

  /// No description provided for @target.
  ///
  /// In en, this message translates to:
  /// **' / 10  →  target: '**
  String get target;

  /// No description provided for @p2.
  ///
  /// In en, this message translates to:
  /// **'  (+{p0})'**
  String p2(Object p0);

  /// No description provided for @noGoalsYet.
  ///
  /// In en, this message translates to:
  /// **'No goals yet'**
  String get noGoalsYet;

  /// No description provided for @goalsAreCreatedAutomaticallyFrom.
  ///
  /// In en, this message translates to:
  /// **'Goals are created automatically from skill gaps'**
  String get goalsAreCreatedAutomaticallyFrom;

  /// No description provided for @learningGoals.
  ///
  /// In en, this message translates to:
  /// **'Learning Goals'**
  String get learningGoals;

  /// No description provided for @scoreProgress.
  ///
  /// In en, this message translates to:
  /// **'Score progress'**
  String get scoreProgress;

  /// No description provided for @pPStepsDeadlineP.
  ///
  /// In en, this message translates to:
  /// **'{p0}/{p1} steps • deadline {p2}'**
  String pPStepsDeadlineP(Object p0, Object p1, Object p2);

  /// No description provided for @budgetCoach.
  ///
  /// In en, this message translates to:
  /// **'Budget Coach'**
  String get budgetCoach;

  /// No description provided for @totalSavings.
  ///
  /// In en, this message translates to:
  /// **'TOTAL SAVINGS'**
  String get totalSavings;

  /// No description provided for @healthy.
  ///
  /// In en, this message translates to:
  /// **'HEALTHY'**
  String get healthy;

  /// No description provided for @spendingBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Spending Breakdown'**
  String get spendingBreakdown;

  /// No description provided for @p3.
  ///
  /// In en, this message translates to:
  /// **'{p0}%'**
  String p3(Object p0);

  /// No description provided for @quickTools.
  ///
  /// In en, this message translates to:
  /// **'Quick Tools'**
  String get quickTools;

  /// No description provided for @pP2.
  ///
  /// In en, this message translates to:
  /// **'{p1} • {p0}'**
  String pP2(Object p0, Object p1);

  /// No description provided for @pP3.
  ///
  /// In en, this message translates to:
  /// **'{p0}{p1}'**
  String pP3(Object p0, Object p1);

  /// No description provided for @savingsGoals.
  ///
  /// In en, this message translates to:
  /// **'Savings Goals'**
  String get savingsGoals;

  /// No description provided for @pOfPSaved.
  ///
  /// In en, this message translates to:
  /// **'{p0} of {p1} saved'**
  String pOfPSaved(Object p0, Object p1);

  /// No description provided for @newMission.
  ///
  /// In en, this message translates to:
  /// **'New Mission'**
  String get newMission;

  /// No description provided for @initializeGoal.
  ///
  /// In en, this message translates to:
  /// **'Initialize Goal'**
  String get initializeGoal;

  /// No description provided for @aiSmartInsight.
  ///
  /// In en, this message translates to:
  /// **'AI SMART INSIGHT'**
  String get aiSmartInsight;

  /// No description provided for @youAreSavingMoreThanOfUsersThisW.
  ///
  /// In en, this message translates to:
  /// **'You are saving more than 60% of users this week! Keep it up, Darling~ 💕'**
  String get youAreSavingMoreThanOfUsersThisW;

  /// No description provided for @manualAdd.
  ///
  /// In en, this message translates to:
  /// **'Manual Add'**
  String get manualAdd;

  /// No description provided for @weFoundPEntriesForYou.
  ///
  /// In en, this message translates to:
  /// **'We found {p0} entries for you.'**
  String weFoundPEntriesForYou(Object p0);

  /// No description provided for @importAll.
  ///
  /// In en, this message translates to:
  /// **'Import All'**
  String get importAll;

  /// No description provided for @expenseSplit.
  ///
  /// In en, this message translates to:
  /// **'Expense Split'**
  String get expenseSplit;

  /// No description provided for @pItems.
  ///
  /// In en, this message translates to:
  /// **'{p0} items'**
  String pItems(Object p0);

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @p5.
  ///
  /// In en, this message translates to:
  /// **'{p0}'**
  String p5(Object p0);

  /// No description provided for @people.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get people;

  /// No description provided for @lastSplit.
  ///
  /// In en, this message translates to:
  /// **'Last Split'**
  String get lastSplit;

  /// No description provided for @noExpensesYet.
  ///
  /// In en, this message translates to:
  /// **'No expenses yet'**
  String get noExpensesYet;

  /// No description provided for @goalBoard.
  ///
  /// In en, this message translates to:
  /// **'Goal Board'**
  String get goalBoard;

  /// No description provided for @pPDone.
  ///
  /// In en, this message translates to:
  /// **'{p1}/{p0} done'**
  String pPDone(Object p0, Object p1);

  /// No description provided for @setYourFirstGoalAbove.
  ///
  /// In en, this message translates to:
  /// **'Set your first goal above!'**
  String get setYourFirstGoalAbove;

  /// No description provided for @investmentCompanion.
  ///
  /// In en, this message translates to:
  /// **'📈 Investment Companion'**
  String get investmentCompanion;

  /// No description provided for @portfolioSummary.
  ///
  /// In en, this message translates to:
  /// **'Portfolio Summary'**
  String get portfolioSummary;

  /// No description provided for @deletePayee.
  ///
  /// In en, this message translates to:
  /// **'Delete Payee'**
  String get deletePayee;

  /// No description provided for @removePFromYourPayees.
  ///
  /// In en, this message translates to:
  /// **'Remove {p0} from your payees?'**
  String removePFromYourPayees(Object p0);

  /// No description provided for @paymentSent.
  ///
  /// In en, this message translates to:
  /// **'Payment Sent?'**
  String get paymentSent;

  /// No description provided for @didYouCompletePToP.
  ///
  /// In en, this message translates to:
  /// **'Did you complete ₹{p0} to {p1}?'**
  String didYouCompletePToP(Object p0, Object p1);

  /// No description provided for @failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get failed;

  /// No description provided for @cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// No description provided for @yesPaid.
  ///
  /// In en, this message translates to:
  /// **'Yes, Paid!'**
  String get yesPaid;

  /// No description provided for @quickPay.
  ///
  /// In en, this message translates to:
  /// **'Quick Pay'**
  String get quickPay;

  /// No description provided for @addPayee.
  ///
  /// In en, this message translates to:
  /// **'Add Payee'**
  String get addPayee;

  /// No description provided for @logReceived.
  ///
  /// In en, this message translates to:
  /// **'Log Received'**
  String get logReceived;

  /// No description provided for @scanUpiQrCode.
  ///
  /// In en, this message translates to:
  /// **'Scan UPI QR Code'**
  String get scanUpiQrCode;

  /// No description provided for @pointCameraAtAnyUpiQrCode.
  ///
  /// In en, this message translates to:
  /// **'Point camera at any UPI QR code'**
  String get pointCameraAtAnyUpiQrCode;

  /// No description provided for @savedPayees.
  ///
  /// In en, this message translates to:
  /// **'Saved Payees'**
  String get savedPayees;

  /// No description provided for @scanPay.
  ///
  /// In en, this message translates to:
  /// **'Scan & Pay'**
  String get scanPay;

  /// No description provided for @scanAnyUpiQrCodeToPayInstantly.
  ///
  /// In en, this message translates to:
  /// **'Scan any UPI QR code to pay instantly'**
  String get scanAnyUpiQrCodeToPayInstantly;

  /// No description provided for @noPayeesYet.
  ///
  /// In en, this message translates to:
  /// **'No Payees Yet'**
  String get noPayeesYet;

  /// No description provided for @addPeopleYouPayFrequentlyForOneT.
  ///
  /// In en, this message translates to:
  /// **'Add people you pay frequently for one-tap payments.'**
  String get addPeopleYouPayFrequentlyForOneT;

  /// No description provided for @pay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get pay;

  /// No description provided for @moneyReceived.
  ///
  /// In en, this message translates to:
  /// **'Money Received'**
  String get moneyReceived;

  /// No description provided for @setUpYourUpiId.
  ///
  /// In en, this message translates to:
  /// **'Set Up Your UPI ID'**
  String get setUpYourUpiId;

  /// No description provided for @addYourUpiIdToGenerateAQrCode.
  ///
  /// In en, this message translates to:
  /// **'Add your UPI ID to generate a QR code'**
  String get addYourUpiIdToGenerateAQrCode;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @totalReceived.
  ///
  /// In en, this message translates to:
  /// **'TOTAL RECEIVED'**
  String get totalReceived;

  /// No description provided for @pPayments.
  ///
  /// In en, this message translates to:
  /// **'{p0} payments'**
  String pPayments(Object p0);

  /// No description provided for @noPaymentsReceivedYet.
  ///
  /// In en, this message translates to:
  /// **'No Payments Received Yet'**
  String get noPaymentsReceivedYet;

  /// No description provided for @shareYourQrCodeOrLogMoneyYouRece.
  ///
  /// In en, this message translates to:
  /// **'Share your QR code or log money you receive.'**
  String get shareYourQrCodeOrLogMoneyYouRece;

  /// No description provided for @p6.
  ///
  /// In en, this message translates to:
  /// **'+{p0}'**
  String p6(Object p0);

  /// No description provided for @savePayee.
  ///
  /// In en, this message translates to:
  /// **'Save Payee'**
  String get savePayee;

  /// No description provided for @myUpiId.
  ///
  /// In en, this message translates to:
  /// **'My UPI ID'**
  String get myUpiId;

  /// No description provided for @othersCanScanYourQrToPayYou.
  ///
  /// In en, this message translates to:
  /// **'Others can scan your QR to pay you.'**
  String get othersCanScanYourQrToPayYou;

  /// No description provided for @saveGenerateQr.
  ///
  /// In en, this message translates to:
  /// **'Save & Generate QR'**
  String get saveGenerateQr;

  /// No description provided for @recordMoneySomeoneSentYou.
  ///
  /// In en, this message translates to:
  /// **'Record money someone sent you.'**
  String get recordMoneySomeoneSentYou;

  /// No description provided for @saveReceivedPayment.
  ///
  /// In en, this message translates to:
  /// **'Save Received Payment'**
  String get saveReceivedPayment;

  /// No description provided for @invoiceCopied.
  ///
  /// In en, this message translates to:
  /// **'Invoice copied!'**
  String get invoiceCopied;

  /// No description provided for @smartInvoice.
  ///
  /// In en, this message translates to:
  /// **'Smart Invoice'**
  String get smartInvoice;

  /// No description provided for @taxRate.
  ///
  /// In en, this message translates to:
  /// **'Tax Rate'**
  String get taxRate;

  /// No description provided for @subscriptions.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get subscriptions;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// No description provided for @yearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get yearly;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @noSubscriptionsTracked.
  ///
  /// In en, this message translates to:
  /// **'No subscriptions tracked'**
  String get noSubscriptionsTracked;

  /// No description provided for @aiStoryGame.
  ///
  /// In en, this message translates to:
  /// **'AI STORY GAME'**
  String get aiStoryGame;

  /// No description provided for @pickAScenarioToBegin.
  ///
  /// In en, this message translates to:
  /// **'Pick a scenario to begin'**
  String get pickAScenarioToBegin;

  /// No description provided for @chooseYourAdventure.
  ///
  /// In en, this message translates to:
  /// **'Choose your adventure'**
  String get chooseYourAdventure;

  /// No description provided for @startANewStoryRun.
  ///
  /// In en, this message translates to:
  /// **'Start a new story run'**
  String get startANewStoryRun;

  /// No description provided for @eachChoiceChangesTheStoryPickASe.
  ///
  /// In en, this message translates to:
  /// **'Each choice changes the story. Pick a setting and dive in.'**
  String get eachChoiceChangesTheStoryPickASe;

  /// No description provided for @storyRunInProgress.
  ///
  /// In en, this message translates to:
  /// **'Story run in progress'**
  String get storyRunInProgress;

  /// No description provided for @writingStory.
  ///
  /// In en, this message translates to:
  /// **'Writing story...'**
  String get writingStory;

  /// No description provided for @turnP.
  ///
  /// In en, this message translates to:
  /// **'Turn {p0}'**
  String turnP(Object p0);

  /// No description provided for @animeQuizChallenge.
  ///
  /// In en, this message translates to:
  /// **'Anime Quiz Challenge'**
  String get animeQuizChallenge;

  /// No description provided for @guessTheAnimeFromItsCover.
  ///
  /// In en, this message translates to:
  /// **'Guess the anime from its cover'**
  String get guessTheAnimeFromItsCover;

  /// No description provided for @pP4.
  ///
  /// In en, this message translates to:
  /// **'{p0}/{p1}'**
  String pP4(Object p0, Object p1);

  /// No description provided for @loadingAnimeQuiz.
  ///
  /// In en, this message translates to:
  /// **'Loading anime quiz...'**
  String get loadingAnimeQuiz;

  /// No description provided for @quizDataUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Quiz data unavailable'**
  String get quizDataUnavailable;

  /// No description provided for @theAnimeFeedDidNotReturnEnoughOp.
  ///
  /// In en, this message translates to:
  /// **'The anime feed did not return enough options. Try again.'**
  String get theAnimeFeedDidNotReturnEnoughOp;

  /// No description provided for @streakP.
  ///
  /// In en, this message translates to:
  /// **'STREAK: {p0}'**
  String streakP(Object p0);

  /// No description provided for @whichAnimeIsThis.
  ///
  /// In en, this message translates to:
  /// **'Which anime is this?'**
  String get whichAnimeIsThis;

  /// No description provided for @animeWordle.
  ///
  /// In en, this message translates to:
  /// **'Anime Wordle'**
  String get animeWordle;

  /// No description provided for @guessTheMysteriousAnimeUsingClue.
  ///
  /// In en, this message translates to:
  /// **'Guess the mysterious anime using clues'**
  String get guessTheMysteriousAnimeUsingClue;

  /// No description provided for @guessTheAnimePTriesLeft.
  ///
  /// In en, this message translates to:
  /// **'Guess the anime! {p0} tries left'**
  String guessTheAnimePTriesLeft(Object p0);

  /// No description provided for @pP5.
  ///
  /// In en, this message translates to:
  /// **'{p0} • {p1}'**
  String pP5(Object p0, Object p1);

  /// No description provided for @pP6.
  ///
  /// In en, this message translates to:
  /// **'{p0} {p1}'**
  String pP6(Object p0, Object p1);

  /// No description provided for @battleCry.
  ///
  /// In en, this message translates to:
  /// **'📯 Battle Cry'**
  String get battleCry;

  /// No description provided for @pSRemaining.
  ///
  /// In en, this message translates to:
  /// **'{p0} s remaining'**
  String pSRemaining(Object p0);

  /// No description provided for @cooldownPS.
  ///
  /// In en, this message translates to:
  /// **'Cooldown: {p0} s'**
  String cooldownPS(Object p0);

  /// No description provided for @abilityInfo.
  ///
  /// In en, this message translates to:
  /// **'ABILITY INFO'**
  String get abilityInfo;

  /// No description provided for @ralliesAllNearbyAlliesWithAPower.
  ///
  /// In en, this message translates to:
  /// **'• Rallies all nearby allies with a powerful war cry\n'**
  String get ralliesAllNearbyAlliesWithAPower;

  /// No description provided for @berserkerFury.
  ///
  /// In en, this message translates to:
  /// **'🔥 Berserker Fury'**
  String get berserkerFury;

  /// No description provided for @exhaustedPS.
  ///
  /// In en, this message translates to:
  /// **'Exhausted: {p0} s'**
  String exhaustedPS(Object p0);

  /// No description provided for @transformsIntoARagingBerserkerFo.
  ///
  /// In en, this message translates to:
  /// **'• Transforms into a raging berserker for 8 seconds\n'**
  String get transformsIntoARagingBerserkerFo;

  /// No description provided for @blockBlastPPts.
  ///
  /// In en, this message translates to:
  /// **'Block Blast — {p0} pts'**
  String blockBlastPPts(Object p0);

  /// No description provided for @gameOver.
  ///
  /// In en, this message translates to:
  /// **'Game Over!'**
  String get gameOver;

  /// No description provided for @scoreP.
  ///
  /// In en, this message translates to:
  /// **'Score: {p0}'**
  String scoreP(Object p0);

  /// No description provided for @playAgain.
  ///
  /// In en, this message translates to:
  /// **'Play Again'**
  String get playAgain;

  /// No description provided for @lvlP.
  ///
  /// In en, this message translates to:
  /// **'LVL {p0}'**
  String lvlP(Object p0);

  /// No description provided for @p7.
  ///
  /// In en, this message translates to:
  /// **'🏆 {p0}'**
  String p7(Object p0);

  /// No description provided for @dragPiecesOntoTheBoard.
  ///
  /// In en, this message translates to:
  /// **'Drag pieces onto the board'**
  String get dragPiecesOntoTheBoard;

  /// No description provided for @nextCard.
  ///
  /// In en, this message translates to:
  /// **'Next Card'**
  String get nextCard;

  /// No description provided for @charge.
  ///
  /// In en, this message translates to:
  /// **'CHARGE'**
  String get charge;

  /// No description provided for @fire.
  ///
  /// In en, this message translates to:
  /// **'FIRE!'**
  String get fire;

  /// No description provided for @yourTurnDarling.
  ///
  /// In en, this message translates to:
  /// **'Your turn, Darling~'**
  String get yourTurnDarling;

  /// No description provided for @ticTacToe.
  ///
  /// In en, this message translates to:
  /// **'❌⭕ Tic-Tac-Toe'**
  String get ticTacToe;

  /// No description provided for @you2.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you2;

  /// No description provided for @draw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get draw;

  /// No description provided for @finalStr.
  ///
  /// In en, this message translates to:
  /// **'Final'**
  String get finalStr;

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get live;

  /// No description provided for @playAgain2.
  ///
  /// In en, this message translates to:
  /// **'Play Again 🔄'**
  String get playAgain2;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear history?'**
  String get clearHistory;

  /// No description provided for @thisWillRemoveYourContinueWatchi.
  ///
  /// In en, this message translates to:
  /// **'This will remove your continue watching queue and history list.'**
  String get thisWillRemoveYourContinueWatchi;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @epPP.
  ///
  /// In en, this message translates to:
  /// **'Ep {p0} • {p1}'**
  String epPP(Object p0, Object p1);

  /// No description provided for @episodePP.
  ///
  /// In en, this message translates to:
  /// **'Episode {p0} • {p1}'**
  String episodePP(Object p0, Object p1);

  /// No description provided for @watchlist.
  ///
  /// In en, this message translates to:
  /// **'WATCHLIST'**
  String get watchlist;

  /// No description provided for @pAnimePManga.
  ///
  /// In en, this message translates to:
  /// **'{p0} anime • {p1} manga'**
  String pAnimePManga(Object p0, Object p1);

  /// No description provided for @removeFromWatchlist.
  ///
  /// In en, this message translates to:
  /// **'Remove from Watchlist?'**
  String get removeFromWatchlist;

  /// No description provided for @removePFromYourFavorites.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{p0}\" from your favorites?'**
  String removePFromYourFavorites(Object p0);

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @webStreamersHub.
  ///
  /// In en, this message translates to:
  /// **'Web Streamers Hub'**
  String get webStreamersHub;

  /// No description provided for @launchASiteInsideTheAppBrowserWi.
  ///
  /// In en, this message translates to:
  /// **'Launch a site inside the app browser with the clean ad-block shell.'**
  String get launchASiteInsideTheAppBrowserWi;

  /// No description provided for @streamingShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Streaming shortcuts'**
  String get streamingShortcuts;

  /// No description provided for @pickASourceBrowseInsideTheInAppS.
  ///
  /// In en, this message translates to:
  /// **'Pick a source, browse inside the in-app shell, and keep the navigation consistent.'**
  String get pickASourceBrowseInsideTheInAppS;

  /// No description provided for @conversationBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Conversation Bookmarks'**
  String get conversationBookmarks;

  /// No description provided for @pTags.
  ///
  /// In en, this message translates to:
  /// **'{p0} tags'**
  String pTags(Object p0);

  /// No description provided for @saveAMessage.
  ///
  /// In en, this message translates to:
  /// **'Save a Message'**
  String get saveAMessage;

  /// No description provided for @saveBookmark.
  ///
  /// In en, this message translates to:
  /// **'Save Bookmark'**
  String get saveBookmark;

  /// No description provided for @emotionTimeline.
  ///
  /// In en, this message translates to:
  /// **'Emotion Timeline'**
  String get emotionTimeline;

  /// No description provided for @dayMoodMix.
  ///
  /// In en, this message translates to:
  /// **'30-Day Mood Mix'**
  String get dayMoodMix;

  /// No description provided for @recordAMomentToBuildYourTimeline.
  ///
  /// In en, this message translates to:
  /// **'Record a moment to build your timeline.'**
  String get recordAMomentToBuildYourTimeline;

  /// No description provided for @todayInMemory.
  ///
  /// In en, this message translates to:
  /// **'Today in Memory'**
  String get todayInMemory;

  /// No description provided for @recentMoments.
  ///
  /// In en, this message translates to:
  /// **'Recent Moments'**
  String get recentMoments;

  /// No description provided for @intensityP.
  ///
  /// In en, this message translates to:
  /// **'Intensity {p0}%'**
  String intensityP(Object p0);

  /// No description provided for @recordMoment.
  ///
  /// In en, this message translates to:
  /// **'Record Moment'**
  String get recordMoment;

  /// No description provided for @dreamJournal.
  ///
  /// In en, this message translates to:
  /// **'Dream Journal'**
  String get dreamJournal;

  /// No description provided for @dreamMood.
  ///
  /// In en, this message translates to:
  /// **'Dream Mood'**
  String get dreamMood;

  /// No description provided for @recordYourDream.
  ///
  /// In en, this message translates to:
  /// **'Record Your Dream'**
  String get recordYourDream;

  /// No description provided for @saveDream.
  ///
  /// In en, this message translates to:
  /// **'Save Dream'**
  String get saveDream;

  /// No description provided for @noDreamsRecordedYet.
  ///
  /// In en, this message translates to:
  /// **'No dreams recorded yet'**
  String get noDreamsRecordedYet;

  /// No description provided for @recordYourFirstDreamToStartFindi.
  ///
  /// In en, this message translates to:
  /// **'Record your first dream to start finding patterns'**
  String get recordYourFirstDreamToStartFindi;

  /// No description provided for @thisWeek.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get thisWeek;

  /// No description provided for @pDreamsRecorded.
  ///
  /// In en, this message translates to:
  /// **'{p0} dreams recorded'**
  String pDreamsRecorded(Object p0);

  /// No description provided for @noPatternsYet.
  ///
  /// In en, this message translates to:
  /// **'No patterns yet'**
  String get noPatternsYet;

  /// No description provided for @recordAtLeastDreamsWithSimilarTh.
  ///
  /// In en, this message translates to:
  /// **'Record at least 2 dreams with similar themes to detect patterns'**
  String get recordAtLeastDreamsWithSimilarTh;

  /// No description provided for @recurringPatterns.
  ///
  /// In en, this message translates to:
  /// **'Recurring Patterns'**
  String get recurringPatterns;

  /// No description provided for @p8.
  ///
  /// In en, this message translates to:
  /// **'×{p0}'**
  String p8(Object p0);

  /// No description provided for @relationshipHeatmap.
  ///
  /// In en, this message translates to:
  /// **'Relationship Heatmap'**
  String get relationshipHeatmap;

  /// No description provided for @lastWeeks.
  ///
  /// In en, this message translates to:
  /// **'Last 4 Weeks'**
  String get lastWeeks;

  /// No description provided for @careSignals.
  ///
  /// In en, this message translates to:
  /// **'Care Signals'**
  String get careSignals;

  /// No description provided for @recentSessions.
  ///
  /// In en, this message translates to:
  /// **'Recent Sessions'**
  String get recentSessions;

  /// No description provided for @pMessagesPMin.
  ///
  /// In en, this message translates to:
  /// **'{p0} messages, {p1} min'**
  String pMessagesPMin(Object p0, Object p1);

  /// No description provided for @noSessionsYetTapTheChatIconAbove.
  ///
  /// In en, this message translates to:
  /// **'No sessions yet. Tap the chat icon above to log a sample check-in and see the heatmap come alive.'**
  String get noSessionsYetTapTheChatIconAbove;

  /// No description provided for @smartPhotoMemory.
  ///
  /// In en, this message translates to:
  /// **'Smart Photo Memory'**
  String get smartPhotoMemory;

  /// No description provided for @noMemoriesYet.
  ///
  /// In en, this message translates to:
  /// **'No memories yet'**
  String get noMemoriesYet;

  /// No description provided for @addYourFirstPhotoMemory.
  ///
  /// In en, this message translates to:
  /// **'Add your first photo memory'**
  String get addYourFirstPhotoMemory;

  /// No description provided for @addPhotoMemory.
  ///
  /// In en, this message translates to:
  /// **'Add Photo Memory'**
  String get addPhotoMemory;

  /// No description provided for @describeThePhotoAndItsEmotionalC.
  ///
  /// In en, this message translates to:
  /// **'Describe the photo and its emotional context to generate an AI caption'**
  String get describeThePhotoAndItsEmotionalC;

  /// No description provided for @addMemory.
  ///
  /// In en, this message translates to:
  /// **'Add Memory'**
  String get addMemory;

  /// No description provided for @moodBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Mood Breakdown'**
  String get moodBreakdown;

  /// No description provided for @voiceTraining.
  ///
  /// In en, this message translates to:
  /// **'Voice Training'**
  String get voiceTraining;

  /// No description provided for @noVoiceCloningServiceIs.
  ///
  /// In en, this message translates to:
  /// **'No voice-cloning service is configured in this build. You can record and keep samples, but training cannot run, so no voice model will be produced.'**
  String get noVoiceCloningServiceIs;

  /// No description provided for @activeP.
  ///
  /// In en, this message translates to:
  /// **'Active: {p0}'**
  String activeP(Object p0);

  /// No description provided for @profiles.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get profiles;

  /// No description provided for @createAVoiceProfileToStartCollec.
  ///
  /// In en, this message translates to:
  /// **'Create a voice profile to start collecting samples.'**
  String get createAVoiceProfileToStartCollec;

  /// No description provided for @checkSamplesOnly.
  ///
  /// In en, this message translates to:
  /// **'Check samples only'**
  String get checkSamplesOnly;

  /// No description provided for @trainingDidNotRunNo.
  ///
  /// In en, this message translates to:
  /// **'Training did not run: no voice-cloning service is configured.'**
  String get trainingDidNotRunNo;

  /// No description provided for @createProfile.
  ///
  /// In en, this message translates to:
  /// **'Create Profile'**
  String get createProfile;

  /// No description provided for @pSamplesP.
  ///
  /// In en, this message translates to:
  /// **'{p0} samples • {p1}'**
  String pSamplesP(Object p0, Object p1);

  /// No description provided for @addSample.
  ///
  /// In en, this message translates to:
  /// **'Add Sample'**
  String get addSample;

  /// No description provided for @internetDoctor.
  ///
  /// In en, this message translates to:
  /// **'INTERNET DOCTOR'**
  String get internetDoctor;

  /// No description provided for @phoneInternetPath.
  ///
  /// In en, this message translates to:
  /// **'Phone → Internet path'**
  String get phoneInternetPath;

  /// No description provided for @autoRefreshS.
  ///
  /// In en, this message translates to:
  /// **'Auto-refresh (30s)'**
  String get autoRefreshS;

  /// No description provided for @pMs.
  ///
  /// In en, this message translates to:
  /// **'{p0}ms'**
  String pMs(Object p0);

  /// No description provided for @noHopsRecordedForThisRun.
  ///
  /// In en, this message translates to:
  /// **'No hops recorded for this run.'**
  String get noHopsRecordedForThisRun;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'HISTORY'**
  String get history;

  /// No description provided for @researchProjectCreated.
  ///
  /// In en, this message translates to:
  /// **'Research project created! 📚'**
  String get researchProjectCreated;

  /// No description provided for @academicResearch.
  ///
  /// In en, this message translates to:
  /// **'📚 Academic Research'**
  String get academicResearch;

  /// No description provided for @researchAssistant.
  ///
  /// In en, this message translates to:
  /// **'Research Assistant'**
  String get researchAssistant;

  /// No description provided for @organizeYourResearchProjectsMana.
  ///
  /// In en, this message translates to:
  /// **'Organize your research projects, manage sources, and track progress.'**
  String get organizeYourResearchProjectsMana;

  /// No description provided for @projectDetails.
  ///
  /// In en, this message translates to:
  /// **'Project Details'**
  String get projectDetails;

  /// No description provided for @researchLevel.
  ///
  /// In en, this message translates to:
  /// **'Research Level'**
  String get researchLevel;

  /// No description provided for @deadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get deadline;

  /// No description provided for @pPP.
  ///
  /// In en, this message translates to:
  /// **'{p0}/{p1}/{p2}'**
  String pPP(Object p0, Object p1, Object p2);

  /// No description provided for @studyAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Study Analytics'**
  String get studyAnalytics;

  /// No description provided for @codeReview.
  ///
  /// In en, this message translates to:
  /// **'💻 Code Review'**
  String get codeReview;

  /// No description provided for @analyzeCode.
  ///
  /// In en, this message translates to:
  /// **'Analyze Code'**
  String get analyzeCode;

  /// No description provided for @reviewSummary.
  ///
  /// In en, this message translates to:
  /// **'Review Summary'**
  String get reviewSummary;

  /// No description provided for @issuesFoundP.
  ///
  /// In en, this message translates to:
  /// **'Issues Found ({p0})'**
  String issuesFoundP(Object p0);

  /// No description provided for @lP.
  ///
  /// In en, this message translates to:
  /// **'L{p0}'**
  String lP(Object p0);

  /// No description provided for @p9.
  ///
  /// In en, this message translates to:
  /// **'💡 {p0}'**
  String p9(Object p0);

  /// No description provided for @suggestionsP.
  ///
  /// In en, this message translates to:
  /// **'Suggestions ({p0})'**
  String suggestionsP(Object p0);

  /// No description provided for @meetingCreated.
  ///
  /// In en, this message translates to:
  /// **'Meeting created! 🤝'**
  String get meetingCreated;

  /// No description provided for @meetingIntelligence.
  ///
  /// In en, this message translates to:
  /// **'🤝 Meeting Intelligence'**
  String get meetingIntelligence;

  /// No description provided for @newMeeting.
  ///
  /// In en, this message translates to:
  /// **'New Meeting'**
  String get newMeeting;

  /// No description provided for @meetingType.
  ///
  /// In en, this message translates to:
  /// **'Meeting Type'**
  String get meetingType;

  /// No description provided for @durationPMin.
  ///
  /// In en, this message translates to:
  /// **'Duration: {p0} min'**
  String durationPMin(Object p0);

  /// No description provided for @projectCreated.
  ///
  /// In en, this message translates to:
  /// **'Project created! 📋'**
  String get projectCreated;

  /// No description provided for @projectManagement.
  ///
  /// In en, this message translates to:
  /// **'📋 Project Management'**
  String get projectManagement;

  /// No description provided for @createProject.
  ///
  /// In en, this message translates to:
  /// **'Create Project'**
  String get createProject;

  /// No description provided for @priority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get priority;

  /// No description provided for @targetDeadline.
  ///
  /// In en, this message translates to:
  /// **'Target Deadline'**
  String get targetDeadline;

  /// No description provided for @pPPP.
  ///
  /// In en, this message translates to:
  /// **'{p0}/{p1}/{p2}  •  {p3}'**
  String pPPP(Object p0, Object p1, Object p2, Object p3);

  /// No description provided for @noProjectsYet.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get noProjectsYet;

  /// No description provided for @createYourFirstProjectInTheNewTa.
  ///
  /// In en, this message translates to:
  /// **'Create your first project in the New tab'**
  String get createYourFirstProjectInTheNewTa;

  /// No description provided for @pTasks.
  ///
  /// In en, this message translates to:
  /// **'{p0} tasks'**
  String pTasks(Object p0);

  /// No description provided for @addTask.
  ///
  /// In en, this message translates to:
  /// **'Add Task'**
  String get addTask;

  /// No description provided for @selectProject.
  ///
  /// In en, this message translates to:
  /// **'Select Project'**
  String get selectProject;

  /// No description provided for @duePPPP.
  ///
  /// In en, this message translates to:
  /// **'Due: {p0}/{p1}/{p2}  •  {p3}'**
  String duePPPP(Object p0, Object p1, Object p2, Object p3);

  /// No description provided for @allCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'All caught up!'**
  String get allCaughtUp;

  /// No description provided for @noOverdueOrUpcomingTasks.
  ///
  /// In en, this message translates to:
  /// **'No overdue or upcoming tasks'**
  String get noOverdueOrUpcomingTasks;

  /// No description provided for @checkInComplete.
  ///
  /// In en, this message translates to:
  /// **'Check-in Complete!'**
  String get checkInComplete;

  /// No description provided for @pDayStreakPXp.
  ///
  /// In en, this message translates to:
  /// **'{p0} day streak! +{p1} XP 💕'**
  String pDayStreakPXp(Object p0, Object p1);

  /// No description provided for @goodMorningPIVeBeenWaitingForYou.
  ///
  /// In en, this message translates to:
  /// **'\"Good morning {p0}~ I\'ve been waiting for you!\" 🌸'**
  String goodMorningPIVeBeenWaitingForYou(Object p0);

  /// No description provided for @thanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks! 💕'**
  String get thanks;

  /// No description provided for @dayStreak.
  ///
  /// In en, this message translates to:
  /// **'Day Streak'**
  String get dayStreak;

  /// No description provided for @comeBackTomorrowPILlBeWaiting.
  ///
  /// In en, this message translates to:
  /// **'\"Come back tomorrow, {p0}~ I\'ll be waiting! 🌸\"'**
  String comeBackTomorrowPILlBeWaiting(Object p0);

  /// No description provided for @streakMilestones.
  ///
  /// In en, this message translates to:
  /// **'STREAK MILESTONES'**
  String get streakMilestones;

  /// No description provided for @pD.
  ///
  /// In en, this message translates to:
  /// **'{p0} d'**
  String pD(Object p0);

  /// No description provided for @resetEmailSent.
  ///
  /// In en, this message translates to:
  /// **'Reset email sent!'**
  String get resetEmailSent;

  /// No description provided for @neuralCoreOnline.
  ///
  /// In en, this message translates to:
  /// **'NEURAL CORE ONLINE'**
  String get neuralCoreOnline;

  /// No description provided for @oWaifu.
  ///
  /// In en, this message translates to:
  /// **'O2-WAIFU'**
  String get oWaifu;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @pZeroTwo.
  ///
  /// In en, this message translates to:
  /// **'{p0} · Zero Two'**
  String pZeroTwo(Object p0);

  /// No description provided for @debugPanel.
  ///
  /// In en, this message translates to:
  /// **'DEBUG PANEL'**
  String get debugPanel;

  /// No description provided for @allFeaturesLiveStatusQuickTests.
  ///
  /// In en, this message translates to:
  /// **'All features — live status & quick tests'**
  String get allFeaturesLiveStatusQuickTests;

  /// No description provided for @batteryIntentErrorP.
  ///
  /// In en, this message translates to:
  /// **'Battery intent error: {p0}'**
  String batteryIntentErrorP(Object p0);

  /// No description provided for @helloDarlingAllSystemsOnline.
  ///
  /// In en, this message translates to:
  /// **'Hello Darling, all systems online!'**
  String get helloDarlingAllSystemsOnline;

  /// No description provided for @apiP.
  ///
  /// In en, this message translates to:
  /// **'API: {p0}'**
  String apiP(Object p0);

  /// No description provided for @testNotificationAdded.
  ///
  /// In en, this message translates to:
  /// **'Test notification added!'**
  String get testNotificationAdded;

  /// No description provided for @testNotificationInjected.
  ///
  /// In en, this message translates to:
  /// **'Test notification injected'**
  String get testNotificationInjected;

  /// No description provided for @devConfigResetToDefaults.
  ///
  /// In en, this message translates to:
  /// **'Dev config reset to defaults'**
  String get devConfigResetToDefaults;

  /// No description provided for @noLocalMusicFoundOnDevice.
  ///
  /// In en, this message translates to:
  /// **'No local music found on device'**
  String get noLocalMusicFoundOnDevice;

  /// No description provided for @sentForceRefreshToAllAndroidWidg.
  ///
  /// In en, this message translates to:
  /// **'Sent force-refresh to all Android widgets!'**
  String get sentForceRefreshToAllAndroidWidg;

  /// No description provided for @preferencesPTotalKeysStoredInMem.
  ///
  /// In en, this message translates to:
  /// **'Preferences: {p0} total keys stored in memory'**
  String preferencesPTotalKeysStoredInMem(Object p0);

  /// No description provided for @quickCleanupComplete.
  ///
  /// In en, this message translates to:
  /// **'Quick cleanup complete'**
  String get quickCleanupComplete;

  /// No description provided for @deepCleanupComplete.
  ///
  /// In en, this message translates to:
  /// **'Deep cleanup complete'**
  String get deepCleanupComplete;

  /// No description provided for @systemMonitor.
  ///
  /// In en, this message translates to:
  /// **'System Monitor'**
  String get systemMonitor;

  /// No description provided for @pMsgsPNotifsApiP.
  ///
  /// In en, this message translates to:
  /// **'{p0} msgs · {p1} notifs · API: {p2}'**
  String pMsgsPNotifsApiP(Object p0, Object p1, Object p2);

  /// No description provided for @devConfig.
  ///
  /// In en, this message translates to:
  /// **'DEV CONFIG'**
  String get devConfig;

  /// No description provided for @editAllConfigFields.
  ///
  /// In en, this message translates to:
  /// **'Edit All Config Fields'**
  String get editAllConfigFields;

  /// No description provided for @runtimeControls.
  ///
  /// In en, this message translates to:
  /// **'Runtime Controls'**
  String get runtimeControls;

  /// No description provided for @liveOverrideValuesAndDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Live override values and diagnostics'**
  String get liveOverrideValuesAndDiagnostics;

  /// No description provided for @runtimeConfig.
  ///
  /// In en, this message translates to:
  /// **'Runtime Config'**
  String get runtimeConfig;

  /// No description provided for @resetAll.
  ///
  /// In en, this message translates to:
  /// **'Reset All'**
  String get resetAll;

  /// No description provided for @applyChanges.
  ///
  /// In en, this message translates to:
  /// **'Apply Changes'**
  String get applyChanges;

  /// No description provided for @seeAllFeatures.
  ///
  /// In en, this message translates to:
  /// **'See All Features'**
  String get seeAllFeatures;

  /// No description provided for @systemOnline.
  ///
  /// In en, this message translates to:
  /// **'SYSTEM ONLINE'**
  String get systemOnline;

  /// No description provided for @pPXpToNextLevel.
  ///
  /// In en, this message translates to:
  /// **'{p0} / {p1} XP TO NEXT LEVEL'**
  String pPXpToNextLevel(Object p0, Object p1);

  /// No description provided for @neuralCompanion.
  ///
  /// In en, this message translates to:
  /// **'Neural Companion'**
  String get neuralCompanion;

  /// No description provided for @lite.
  ///
  /// In en, this message translates to:
  /// **'LITE'**
  String get lite;

  /// No description provided for @coreOnline.
  ///
  /// In en, this message translates to:
  /// **'CORE ONLINE'**
  String get coreOnline;

  /// No description provided for @p10.
  ///
  /// In en, this message translates to:
  /// **'{p0}  002'**
  String p10(Object p0);

  /// No description provided for @myDarling.
  ///
  /// In en, this message translates to:
  /// **'❤️ MY DARLING'**
  String get myDarling;

  /// No description provided for @clearNotifications.
  ///
  /// In en, this message translates to:
  /// **'Clear Notifications?'**
  String get clearNotifications;

  /// No description provided for @thisWillClearAllNotificationHist.
  ///
  /// In en, this message translates to:
  /// **'This will clear all notification history.'**
  String get thisWillClearAllNotificationHist;

  /// No description provided for @pEpisodes.
  ///
  /// In en, this message translates to:
  /// **'{p0} Episodes'**
  String pEpisodes(Object p0);

  /// No description provided for @pEpisodes2.
  ///
  /// In en, this message translates to:
  /// **'{p0} EPISODES'**
  String pEpisodes2(Object p0);

  /// No description provided for @pVideos.
  ///
  /// In en, this message translates to:
  /// **'{p0} videos'**
  String pVideos(Object p0);

  /// No description provided for @pP7.
  ///
  /// In en, this message translates to:
  /// **'-{p0}  / {p1}'**
  String pP7(Object p0, Object p1);

  /// No description provided for @cloudPSourceP.
  ///
  /// In en, this message translates to:
  /// **'Cloud: {p0} | Source: {p1}'**
  String cloudPSourceP(Object p0, Object p1);

  /// No description provided for @pX.
  ///
  /// In en, this message translates to:
  /// **'{p0}x'**
  String pX(Object p0);

  /// No description provided for @pP8.
  ///
  /// In en, this message translates to:
  /// **'{p0} / {p1}'**
  String pP8(Object p0, Object p1);

  /// No description provided for @settings2.
  ///
  /// In en, this message translates to:
  /// **'SETTINGS'**
  String get settings2;

  /// No description provided for @controlYourWaifuExperience.
  ///
  /// In en, this message translates to:
  /// **'Control your waifu experience'**
  String get controlYourWaifuExperience;

  /// No description provided for @beast.
  ///
  /// In en, this message translates to:
  /// **'BEAST'**
  String get beast;

  /// No description provided for @assistantControls.
  ///
  /// In en, this message translates to:
  /// **'Assistant Controls'**
  String get assistantControls;

  /// No description provided for @voiceAutomationPersonaAndBackgro.
  ///
  /// In en, this message translates to:
  /// **'Voice, automation, persona, and background behavior in one place.'**
  String get voiceAutomationPersonaAndBackgro;

  /// No description provided for @idleInAppP.
  ///
  /// In en, this message translates to:
  /// **'Idle (In-app): {p0}'**
  String idleInAppP(Object p0);

  /// No description provided for @timer.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get timer;

  /// No description provided for @checkInMode.
  ///
  /// In en, this message translates to:
  /// **'Check-in Mode'**
  String get checkInMode;

  /// No description provided for @manual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get manual;

  /// No description provided for @random.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get random;

  /// No description provided for @checkInBackgroundP.
  ///
  /// In en, this message translates to:
  /// **'Check-in (Background): {p0}'**
  String checkInBackgroundP(Object p0);

  /// No description provided for @manualInterval.
  ///
  /// In en, this message translates to:
  /// **'Manual interval'**
  String get manualInterval;

  /// No description provided for @randomPoolP.
  ///
  /// In en, this message translates to:
  /// **'Random pool: {p0}'**
  String randomPoolP(Object p0);

  /// No description provided for @pPicksADifferentDelayEveryCycle.
  ///
  /// In en, this message translates to:
  /// **'{p0} picks a different delay every cycle.'**
  String pPicksADifferentDelayEveryCycle(Object p0);

  /// No description provided for @grantFullAccess.
  ///
  /// In en, this message translates to:
  /// **'Grant Full Access'**
  String get grantFullAccess;

  /// No description provided for @requiredForReliableBackgroundWak.
  ///
  /// In en, this message translates to:
  /// **'Required for reliable background wake + popup mic'**
  String get requiredForReliableBackgroundWak;

  /// No description provided for @grant.
  ///
  /// In en, this message translates to:
  /// **'Grant'**
  String get grant;

  /// No description provided for @sttProvider.
  ///
  /// In en, this message translates to:
  /// **'STT Provider'**
  String get sttProvider;

  /// No description provided for @groqWhisper.
  ///
  /// In en, this message translates to:
  /// **'Groq Whisper'**
  String get groqWhisper;

  /// No description provided for @gladiaStreaming.
  ///
  /// In en, this message translates to:
  /// **'Gladia Streaming'**
  String get gladiaStreaming;

  /// No description provided for @ttsPlaybackSpeed.
  ///
  /// In en, this message translates to:
  /// **'TTS Playback Speed'**
  String get ttsPlaybackSpeed;

  /// No description provided for @voiceModel.
  ///
  /// In en, this message translates to:
  /// **'Voice Model'**
  String get voiceModel;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'🎙 English'**
  String get english;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'🌙 Arabic'**
  String get arabic;

  /// No description provided for @goToChatAndSayGoodMorningToStart.
  ///
  /// In en, this message translates to:
  /// **'Go to chat and say \" Good morning\" to start!'**
  String get goToChatAndSayGoodMorningToStart;

  /// No description provided for @goToChatAndSayGoodNightToStart.
  ///
  /// In en, this message translates to:
  /// **'Go to chat and say \" Good night\" to start!'**
  String get goToChatAndSayGoodNightToStart;

  /// No description provided for @sayWakeMeUpAtTimeInChatToSetADyn.
  ///
  /// In en, this message translates to:
  /// **'Say \" Wake me up at [time]\" in chat to set a dynamic alarm!'**
  String get sayWakeMeUpAtTimeInChatToSetADyn;

  /// No description provided for @manageAiCompanion.
  ///
  /// In en, this message translates to:
  /// **'Manage AI Companion'**
  String get manageAiCompanion;

  /// No description provided for @currentlyP.
  ///
  /// In en, this message translates to:
  /// **'Currently: {p0}'**
  String currentlyP(Object p0);

  /// No description provided for @affectionStatus.
  ///
  /// In en, this message translates to:
  /// **'Affection Status'**
  String get affectionStatus;

  /// No description provided for @pPts.
  ///
  /// In en, this message translates to:
  /// **'{p0} pts'**
  String pPts(Object p0);

  /// No description provided for @yourRelationshipP.
  ///
  /// In en, this message translates to:
  /// **'Your relationship: {p0}'**
  String yourRelationshipP(Object p0);

  /// No description provided for @earnPointsByChattingCompletingQu.
  ///
  /// In en, this message translates to:
  /// **'Earn points by chatting, completing quests, and daily routines. Inactivity for 2+ days causes decay.'**
  String get earnPointsByChattingCompletingQu;

  /// No description provided for @savedFacts.
  ///
  /// In en, this message translates to:
  /// **'Saved Facts'**
  String get savedFacts;

  /// No description provided for @clearMemory.
  ///
  /// In en, this message translates to:
  /// **'Clear Memory?'**
  String get clearMemory;

  /// No description provided for @thisWillEraseAllAiMemoryFactsShe.
  ///
  /// In en, this message translates to:
  /// **'This will erase all AI memory facts. She won\' t remember anything about you.'**
  String get thisWillEraseAllAiMemoryFactsShe;

  /// No description provided for @memoryCleared.
  ///
  /// In en, this message translates to:
  /// **'Memory cleared'**
  String get memoryCleared;

  /// No description provided for @deleteAllChat.
  ///
  /// In en, this message translates to:
  /// **'Delete All Chat'**
  String get deleteAllChat;

  /// No description provided for @clearsConversationHistory.
  ///
  /// In en, this message translates to:
  /// **'Clears conversation history'**
  String get clearsConversationHistory;

  /// No description provided for @clearNotificationHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear Notification History'**
  String get clearNotificationHistory;

  /// No description provided for @pNotificationsStored.
  ///
  /// In en, this message translates to:
  /// **'{p0} notifications stored'**
  String pNotificationsStored(Object p0);

  /// No description provided for @wallpaperBrightness.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper Brightness'**
  String get wallpaperBrightness;

  /// No description provided for @responseLength.
  ///
  /// In en, this message translates to:
  /// **'Response Length'**
  String get responseLength;

  /// No description provided for @chatTextSize.
  ///
  /// In en, this message translates to:
  /// **'Chat Text Size'**
  String get chatTextSize;

  /// No description provided for @pPx.
  ///
  /// In en, this message translates to:
  /// **'{p0}px'**
  String pPx(Object p0);

  /// No description provided for @testingPVoice.
  ///
  /// In en, this message translates to:
  /// **'Testing {p0} voice...'**
  String testingPVoice(Object p0);

  /// No description provided for @widgetsGuide.
  ///
  /// In en, this message translates to:
  /// **'Widgets Guide'**
  String get widgetsGuide;

  /// No description provided for @longPressAnEmptyAreaOnYourHomeSc.
  ///
  /// In en, this message translates to:
  /// **'1. Long-press an empty area on your home screen.\n2. Tap \"Widgets\" from the menu.\n3. Scroll to find \"Anime Waifu\".\n4. Choose any widget size and drag it to your home screen.'**
  String get longPressAnEmptyAreaOnYourHomeSc;

  /// No description provided for @availableWidgetsN.
  ///
  /// In en, this message translates to:
  /// **'Available widgets:\n• Waifu Dashboard — chat, affection, quick-open\n• Status Monitor — relationship tier + progress\n• Weather & Time — live weather + greeting clock\n• Actions Hub — Talk / Morning / Night / Quests\n• Quote Banner — {p0} daily quote'**
  String availableWidgetsN(Object p0);

  /// No description provided for @gotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotIt;

  /// No description provided for @yourWidgets.
  ///
  /// In en, this message translates to:
  /// **'Your 5 Widgets'**
  String get yourWidgets;

  /// No description provided for @p11.
  ///
  /// In en, this message translates to:
  /// **'— {p0}'**
  String p11(Object p0);

  /// No description provided for @toAddLongPressYourHomeScreenWidg.
  ///
  /// In en, this message translates to:
  /// **'To add: long-press your home screen → Widgets → Anime Waifu'**
  String get toAddLongPressYourHomeScreenWidg;

  /// No description provided for @myDarlingILlFightCreateAndProtec.
  ///
  /// In en, this message translates to:
  /// **'\" My darling, I\'ll fight, create, and protect — just for you.\" — Zero Two 💕'**
  String get myDarlingILlFightCreateAndProtec;

  /// No description provided for @allWidgetsRefreshed.
  ///
  /// In en, this message translates to:
  /// **'✅ All 5 widgets refreshed!'**
  String get allWidgetsRefreshed;

  /// No description provided for @debugActionsAreForTroubleshootin.
  ///
  /// In en, this message translates to:
  /// **'Debug actions are for troubleshooting only. Do not use in production.'**
  String get debugActionsAreForTroubleshootin;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @areYouSureYouWantToSignOutNyourD.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sign out?\nYour data is safely stored in the cloud and will be restored when you sign back in.'**
  String get areYouSureYouWantToSignOutNyourD;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @callMonitorAutoAnswerLiveStatusI.
  ///
  /// In en, this message translates to:
  /// **'Call Monitor, Auto-Answer & live status in one place'**
  String get callMonitorAutoAnswerLiveStatusI;

  /// No description provided for @permissionsRequired.
  ///
  /// In en, this message translates to:
  /// **'Permissions required'**
  String get permissionsRequired;

  /// No description provided for @callMonitorNeedsPhoneCallLogsAnd.
  ///
  /// In en, this message translates to:
  /// **'Call Monitor needs \" Phone & call logs\" and \"SMS\" for full '**
  String get callMonitorNeedsPhoneCallLogsAnd;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @notificationAccess.
  ///
  /// In en, this message translates to:
  /// **'Notification Access'**
  String get notificationAccess;

  /// No description provided for @appSettings.
  ///
  /// In en, this message translates to:
  /// **'App Settings'**
  String get appSettings;

  /// No description provided for @messageStyle.
  ///
  /// In en, this message translates to:
  /// **'Message Style'**
  String get messageStyle;

  /// No description provided for @sendDelay.
  ///
  /// In en, this message translates to:
  /// **'Send Delay'**
  String get sendDelay;

  /// No description provided for @testNotificationSent.
  ///
  /// In en, this message translates to:
  /// **'✅ Test notification sent!'**
  String get testNotificationSent;

  /// No description provided for @notificationErrorP.
  ///
  /// In en, this message translates to:
  /// **'Notification error: {p0}'**
  String notificationErrorP(Object p0);

  /// No description provided for @optimizationCompleteCacheCleaned.
  ///
  /// In en, this message translates to:
  /// **'✅ Optimization complete: cache cleaned + scheduler healed'**
  String get optimizationCompleteCacheCleaned;

  /// No description provided for @optimizationFailedP.
  ///
  /// In en, this message translates to:
  /// **'Optimization failed: {p0}'**
  String optimizationFailedP(Object p0);

  /// No description provided for @systemControl.
  ///
  /// In en, this message translates to:
  /// **'SYSTEM CONTROL'**
  String get systemControl;

  /// No description provided for @controlPanel.
  ///
  /// In en, this message translates to:
  /// **'Control Panel'**
  String get controlPanel;

  /// No description provided for @wakeBackgroundAssistPersonaBehav.
  ///
  /// In en, this message translates to:
  /// **'Wake, background assist, persona behavior, and visual tuning.'**
  String get wakeBackgroundAssistPersonaBehav;

  /// No description provided for @backgroundSchedulerHealth.
  ///
  /// In en, this message translates to:
  /// **'Background Scheduler Health'**
  String get backgroundSchedulerHealth;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @healthScoreP.
  ///
  /// In en, this message translates to:
  /// **'Health score: {p0}/100'**
  String healthScoreP(Object p0);

  /// No description provided for @lastRunP.
  ///
  /// In en, this message translates to:
  /// **'Last run: {p0}'**
  String lastRunP(Object p0);

  /// No description provided for @lastSuccessP.
  ///
  /// In en, this message translates to:
  /// **'Last success: {p0}'**
  String lastSuccessP(Object p0);

  /// No description provided for @selfHealsPLastP.
  ///
  /// In en, this message translates to:
  /// **'Self-heals: {p0} (last: {p1})'**
  String selfHealsPLastP(Object p0, Object p1);

  /// No description provided for @outfitChanger.
  ///
  /// In en, this message translates to:
  /// **'Outfit Changer'**
  String get outfitChanger;

  /// No description provided for @customActive.
  ///
  /// In en, this message translates to:
  /// **'Custom Active'**
  String get customActive;

  /// No description provided for @changesTheWaifuImageInChatHeader.
  ///
  /// In en, this message translates to:
  /// **'Changes the waifu image in chat header & launcher companion. Pick a preset or add your own from phone storage (Gallery/Files).'**
  String get changesTheWaifuImageInChatHeader;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @file.
  ///
  /// In en, this message translates to:
  /// **'FILE'**
  String get file;

  /// No description provided for @longPressAFileOutfitToRemoveItPC.
  ///
  /// In en, this message translates to:
  /// **'Long-press a FILE outfit to remove it. {p0} custom outfit(s) saved on device.'**
  String longPressAFileOutfitToRemoveItPC(Object p0);

  /// No description provided for @clearCustomOutfits.
  ///
  /// In en, this message translates to:
  /// **'Clear custom outfits?'**
  String get clearCustomOutfits;

  /// No description provided for @removeAllPSavedFileOutfitsFromTh.
  ///
  /// In en, this message translates to:
  /// **'Remove all {p0} saved FILE outfits from this chooser? (files stay on device)'**
  String removeAllPSavedFileOutfitsFromTh(Object p0);

  /// No description provided for @keep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get keep;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get clearAll;

  /// No description provided for @addOutfitFromSystem.
  ///
  /// In en, this message translates to:
  /// **'Add Outfit from System'**
  String get addOutfitFromSystem;

  /// No description provided for @chooseAnImageFromYourPhoneStorag.
  ///
  /// In en, this message translates to:
  /// **'Choose an image from your phone storage. It will appear as a FILE outfit you can tap anytime.'**
  String get chooseAnImageFromYourPhoneStorag;

  /// No description provided for @tipUseFilesToPickFromDownloadsTe.
  ///
  /// In en, this message translates to:
  /// **'Tip: Use Files to pick from Downloads, Telegram, WhatsApp, etc.'**
  String get tipUseFilesToPickFromDownloadsTe;

  /// No description provided for @fileOutfitTapUseToApply.
  ///
  /// In en, this message translates to:
  /// **'FILE outfit • Tap Use to apply'**
  String get fileOutfitTapUseToApply;

  /// No description provided for @use.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get use;

  /// No description provided for @customRules.
  ///
  /// In en, this message translates to:
  /// **'Custom Rules'**
  String get customRules;

  /// No description provided for @fullPromptOverride.
  ///
  /// In en, this message translates to:
  /// **'Full Prompt Override'**
  String get fullPromptOverride;

  /// No description provided for @replacesTheEntireWaifuSystemProm.
  ///
  /// In en, this message translates to:
  /// **'Replaces the entire waifu system prompt'**
  String get replacesTheEntireWaifuSystemProm;

  /// No description provided for @clearUseDefault.
  ///
  /// In en, this message translates to:
  /// **'Clear & Use Default'**
  String get clearUseDefault;

  /// No description provided for @customBackgrounds.
  ///
  /// In en, this message translates to:
  /// **'Custom Backgrounds'**
  String get customBackgrounds;

  /// No description provided for @addYourOwnImagesForWaifubackgrou.
  ///
  /// In en, this message translates to:
  /// **'Add your own images for WaifuBackground'**
  String get addYourOwnImagesForWaifubackgrou;

  /// No description provided for @noCustomBackgroundsYetAddPathsTo.
  ///
  /// In en, this message translates to:
  /// **'No custom backgrounds yet. Add paths to your own images.'**
  String get noCustomBackgroundsYetAddPathsTo;

  /// No description provided for @useCustom.
  ///
  /// In en, this message translates to:
  /// **'Use Custom'**
  String get useCustom;

  /// No description provided for @weatherSettings.
  ///
  /// In en, this message translates to:
  /// **'Weather Settings'**
  String get weatherSettings;

  /// No description provided for @poweredByWttrInFreeNoKeyNeededOp.
  ///
  /// In en, this message translates to:
  /// **'Powered by wttr.in (free, no key needed) & OpenWeatherMap'**
  String get poweredByWttrInFreeNoKeyNeededOp;

  /// No description provided for @defaultCity.
  ///
  /// In en, this message translates to:
  /// **'Default City'**
  String get defaultCity;

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unit;

  /// No description provided for @c.
  ///
  /// In en, this message translates to:
  /// **'°C'**
  String get c;

  /// No description provided for @f.
  ///
  /// In en, this message translates to:
  /// **'°F'**
  String get f;

  /// No description provided for @cityInSettingsIsUsedWhenGpsIsOff.
  ///
  /// In en, this message translates to:
  /// **'City in settings is used when GPS is OFF. wttr.in works worldwide with no API key.'**
  String get cityInSettingsIsUsedWhenGpsIsOff;

  /// No description provided for @toggleWidgets.
  ///
  /// In en, this message translates to:
  /// **'Toggle Widgets'**
  String get toggleWidgets;

  /// No description provided for @showHideLauncherWidgets.
  ///
  /// In en, this message translates to:
  /// **'Show/hide launcher widgets'**
  String get showHideLauncherWidgets;

  /// No description provided for @localBackup.
  ///
  /// In en, this message translates to:
  /// **'Local Backup'**
  String get localBackup;

  /// No description provided for @exportImportAllSettingsAsAJsonFi.
  ///
  /// In en, this message translates to:
  /// **'Export/import all settings as a JSON file.'**
  String get exportImportAllSettingsAsAJsonFi;

  /// No description provided for @exportFailedP.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {p0}'**
  String exportFailedP(Object p0);

  /// No description provided for @settingsRestoredSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Settings restored successfully'**
  String get settingsRestoredSuccessfully;

  /// No description provided for @importFailedP.
  ///
  /// In en, this message translates to:
  /// **'Import failed: {p0}'**
  String importFailedP(Object p0);

  /// No description provided for @savedToP.
  ///
  /// In en, this message translates to:
  /// **'Saved to {p0}'**
  String savedToP(Object p0);

  /// No description provided for @saveFailedP.
  ///
  /// In en, this message translates to:
  /// **'Save failed: {p0}'**
  String saveFailedP(Object p0);

  /// No description provided for @appAppearance.
  ///
  /// In en, this message translates to:
  /// **'App Appearance'**
  String get appAppearance;

  /// No description provided for @autoDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Auto Dark Mode'**
  String get autoDarkMode;

  /// No description provided for @scheduleDarkThemeAtNight.
  ///
  /// In en, this message translates to:
  /// **'Schedule dark theme at night'**
  String get scheduleDarkThemeAtNight;

  /// No description provided for @addBackgroundImage.
  ///
  /// In en, this message translates to:
  /// **'Add Background Image'**
  String get addBackgroundImage;

  /// No description provided for @enterAssetPathEGAssetsImgMyImage.
  ///
  /// In en, this message translates to:
  /// **'Enter asset path (e.g. assets/img/my_image.jpg)\nor pick from gallery'**
  String get enterAssetPathEGAssetsImgMyImage;

  /// No description provided for @saveToCloud.
  ///
  /// In en, this message translates to:
  /// **'Save to Cloud'**
  String get saveToCloud;

  /// No description provided for @callMonitorNeedsPhoneCallLogsAnd2.
  ///
  /// In en, this message translates to:
  /// **'Call Monitor needs \" Phone & call logs\" and \"SMS\" access. '**
  String get callMonitorNeedsPhoneCallLogsAnd2;

  /// No description provided for @enterAPhoneNumberFirst.
  ///
  /// In en, this message translates to:
  /// **'Enter a phone number first'**
  String get enterAPhoneNumberFirst;

  /// No description provided for @testPermissions.
  ///
  /// In en, this message translates to:
  /// **'TEST & PERMISSIONS'**
  String get testPermissions;

  /// No description provided for @cloudSyncActive.
  ///
  /// In en, this message translates to:
  /// **'Cloud Sync (Active)'**
  String get cloudSyncActive;

  /// No description provided for @yourChatsAndMemoriesAreAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Your chats and memories are automatically synced to Firebase Cloud Firestore.'**
  String get yourChatsAndMemoriesAreAutomatic;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'NOTES'**
  String get notes;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied!'**
  String get copied;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'NOTIFICATIONS'**
  String get notifications;

  /// No description provided for @controlYourMessageStream.
  ///
  /// In en, this message translates to:
  /// **'Control your message stream'**
  String get controlYourMessageStream;

  /// No description provided for @notificationMissionControl.
  ///
  /// In en, this message translates to:
  /// **'Notification mission control'**
  String get notificationMissionControl;

  /// No description provided for @pOfPChannelsEnabled.
  ///
  /// In en, this message translates to:
  /// **'{p1} of {p0} channels enabled'**
  String pOfPChannelsEnabled(Object p0, Object p1);

  /// No description provided for @chooseWhichSignalsMatterSoTheApp.
  ///
  /// In en, this message translates to:
  /// **'Choose which signals matter so the app feels thoughtful instead of noisy.'**
  String get chooseWhichSignalsMatterSoTheApp;

  /// No description provided for @notificationChannels.
  ///
  /// In en, this message translates to:
  /// **'NOTIFICATION CHANNELS'**
  String get notificationChannels;

  /// No description provided for @notificationsSyncThroughFirebase.
  ///
  /// In en, this message translates to:
  /// **'Notifications sync through Firebase, but your phone still needs system permission enabled for the full experience.'**
  String get notificationsSyncThroughFirebase;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'📸 Add Photo?'**
  String get addPhoto;

  /// No description provided for @takeAPhotoOfYourParkingSpotForEa.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of your parking spot for easier finding?'**
  String get takeAPhotoOfYourParkingSpotForEa;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @photo.
  ///
  /// In en, this message translates to:
  /// **'📸 Photo'**
  String get photo;

  /// No description provided for @parkingSaver.
  ///
  /// In en, this message translates to:
  /// **'PARKING SAVER'**
  String get parkingSaver;

  /// No description provided for @p12.
  ///
  /// In en, this message translates to:
  /// **'🅿️ {p0}'**
  String p12(Object p0);

  /// No description provided for @noParkingSpotsSavedYet.
  ///
  /// In en, this message translates to:
  /// **'No parking spots saved yet'**
  String get noParkingSpotsSavedYet;

  /// No description provided for @tapTheButtonAboveToSaveYourSpot.
  ///
  /// In en, this message translates to:
  /// **'Tap the button above to save your spot!'**
  String get tapTheButtonAboveToSaveYourSpot;

  /// No description provided for @navigate.
  ///
  /// In en, this message translates to:
  /// **'Navigate'**
  String get navigate;

  /// No description provided for @passwordGen.
  ///
  /// In en, this message translates to:
  /// **'PASSWORD GEN'**
  String get passwordGen;

  /// No description provided for @securePasswordGenerator.
  ///
  /// In en, this message translates to:
  /// **'Secure password generator'**
  String get securePasswordGenerator;

  /// No description provided for @securitySnapshot.
  ///
  /// In en, this message translates to:
  /// **'Security snapshot'**
  String get securitySnapshot;

  /// No description provided for @yourCurrentKeyIsPCharactersLongA.
  ///
  /// In en, this message translates to:
  /// **'Your current key is {p0} characters long and the vault remembers {p1} recent generations.'**
  String yourCurrentKeyIsPCharactersLongA(Object p0, Object p1);

  /// No description provided for @chars.
  ///
  /// In en, this message translates to:
  /// **'Chars'**
  String get chars;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @regenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get regenerate;

  /// No description provided for @length.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get length;

  /// No description provided for @pChars.
  ///
  /// In en, this message translates to:
  /// **'{p0} chars'**
  String pChars(Object p0);

  /// No description provided for @recentPasswords.
  ///
  /// In en, this message translates to:
  /// **'RECENT PASSWORDS'**
  String get recentPasswords;

  /// No description provided for @tapAnyRowToCopy.
  ///
  /// In en, this message translates to:
  /// **'Tap any row to copy'**
  String get tapAnyRowToCopy;

  /// No description provided for @moodTracker.
  ///
  /// In en, this message translates to:
  /// **'MOOD TRACKER'**
  String get moodTracker;

  /// No description provided for @pEntriesSyncedToYourTimeline.
  ///
  /// In en, this message translates to:
  /// **'{p0} entries synced to your timeline'**
  String pEntriesSyncedToYourTimeline(Object p0);

  /// No description provided for @moodSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Mood snapshot'**
  String get moodSnapshot;

  /// No description provided for @entries.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get entries;

  /// No description provided for @howAreYouFeeling.
  ///
  /// In en, this message translates to:
  /// **'How are you feeling?'**
  String get howAreYouFeeling;

  /// No description provided for @saveMood.
  ///
  /// In en, this message translates to:
  /// **'Save Mood'**
  String get saveMood;

  /// No description provided for @loadMorePRemaining.
  ///
  /// In en, this message translates to:
  /// **'Load more ({p0} remaining)'**
  String loadMorePRemaining(Object p0);

  /// No description provided for @weeklyTrend.
  ///
  /// In en, this message translates to:
  /// **'Weekly trend'**
  String get weeklyTrend;

  /// No description provided for @ralliesAllNearbyAlliesWithAPower2.
  ///
  /// In en, this message translates to:
  /// **'• Rallies all nearby allies with a powerful war cry\n• Grants +30% damage, armor buff, and +15% speed\n• Lasts 8 seconds — coordinate your team push!\n• 45-second cooldown after buff expires\n• Affects all allies within 20m radius'**
  String get ralliesAllNearbyAlliesWithAPower2;

  /// No description provided for @transformsIntoARagingBerserkerFo2.
  ///
  /// In en, this message translates to:
  /// **'• Transforms into a raging berserker for 8 seconds\n• Attack power ×2, Move speed ×1.3\n• Defense reduced — high risk, high reward!\n• 3-second exhaustion phase after berserk ends\n• 20-second cooldown — pure power fantasy'**
  String get transformsIntoARagingBerserkerFo2;

  /// No description provided for @llFightCreateAndProtectJustForYo.
  ///
  /// In en, this message translates to:
  /// **'ll fight, create, and protect — just for you.\" — Zero Two 💕'**
  String get llFightCreateAndProtectJustForYo;

  /// No description provided for @msg.
  ///
  /// In en, this message translates to:
  /// **' : msg}'**
  String get msg;

  /// No description provided for @lasterror.
  ///
  /// In en, this message translates to:
  /// **' : lastError}'**
  String get lasterror;

  /// No description provided for @label.
  ///
  /// In en, this message translates to:
  /// **'label'**
  String get label;

  /// No description provided for @quantumLeapTitle.
  ///
  /// In en, this message translates to:
  /// **'⚡ Quantum Leap'**
  String get quantumLeapTitle;

  /// No description provided for @tapFireToLeap.
  ///
  /// In en, this message translates to:
  /// **'TAP FIRE TO LEAP'**
  String get tapFireToLeap;

  /// No description provided for @leapMode.
  ///
  /// In en, this message translates to:
  /// **'LEAP MODE'**
  String get leapMode;

  /// No description provided for @leapLog.
  ///
  /// In en, this message translates to:
  /// **'LEAP LOG'**
  String get leapLog;

  /// No description provided for @leapLogLine.
  ///
  /// In en, this message translates to:
  /// **'{p0}  {p1}  +{p2}'**
  String leapLogLine(Object p0, Object p1, Object p2);

  /// No description provided for @abilityInfoQuantum.
  ///
  /// In en, this message translates to:
  /// **'ABILITY INFO'**
  String get abilityInfoQuantum;

  /// No description provided for @quantumLeapInfo.
  ///
  /// In en, this message translates to:
  /// **'• Instantly teleports you to a random position\n• Solo Blink: personal escape/ambush tool\n• Team Jump: teleports entire squad forward\n• Enemy Swap: swap positions with a target\n• 12-second cooldown — fast and tactical'**
  String get quantumLeapInfo;

  /// No description provided for @phantomEchoTitle.
  ///
  /// In en, this message translates to:
  /// **'👻 Phantom Echo'**
  String get phantomEchoTitle;

  /// No description provided for @attackingText.
  ///
  /// In en, this message translates to:
  /// **'⚔️ attacking'**
  String get attackingText;

  /// No description provided for @noClonesActive.
  ///
  /// In en, this message translates to:
  /// **'No clones active'**
  String get noClonesActive;

  /// No description provided for @cloneId.
  ///
  /// In en, this message translates to:
  /// **'Clone {p0}'**
  String cloneId(Object p0);

  /// No description provided for @destroyBtn.
  ///
  /// In en, this message translates to:
  /// **'DESTROY'**
  String get destroyBtn;

  /// No description provided for @abilityInfoPhantom.
  ///
  /// In en, this message translates to:
  /// **'ABILITY INFO'**
  String get abilityInfoPhantom;

  /// No description provided for @phantomEchoInfo.
  ///
  /// In en, this message translates to:
  /// **'• Spawns 2 phantom clones that mimic your attacks\n• Clones deal 30-70 damage every 1.5 seconds each\n• Enemies may target clones instead of you!\n• Clones last 6 seconds or until destroyed\n• 40-second cooldown — high skill ceiling ability'**
  String get phantomEchoInfo;

  /// No description provided for @orbitalStrikeTitle.
  ///
  /// In en, this message translates to:
  /// **'☄️ Orbital Strike'**
  String get orbitalStrikeTitle;

  /// No description provided for @orbitalCharge.
  ///
  /// In en, this message translates to:
  /// **'ORBITAL CHARGE'**
  String get orbitalCharge;

  /// No description provided for @chargePercent.
  ///
  /// In en, this message translates to:
  /// **'{p0}%'**
  String chargePercent(Object p0);

  /// No description provided for @cooldownSecs.
  ///
  /// In en, this message translates to:
  /// **'Cooldown: {p0} s'**
  String cooldownSecs(Object p0);

  /// No description provided for @abilityInfoOrbital.
  ///
  /// In en, this message translates to:
  /// **'ABILITY INFO'**
  String get abilityInfoOrbital;

  /// No description provided for @orbitalStrikeInfo.
  ///
  /// In en, this message translates to:
  /// **'• Charge meter by tapping CHARGE (5 taps = full)\n• Fire when meter is 100% for maximum devastation\n• Deals 800–1200 damage in 120m radius\n• 30-second cooldown after each strike\n• Telegraphed by warning circle — enemies can evade!'**
  String get orbitalStrikeInfo;

  /// No description provided for @matchStatus.
  ///
  /// In en, this message translates to:
  /// **'Match status'**
  String get matchStatus;

  /// No description provided for @selectElementChallenge.
  ///
  /// In en, this message translates to:
  /// **'Select an element to challenge {p0}.'**
  String selectElementChallenge(Object p0);

  /// No description provided for @arenaTitle.
  ///
  /// In en, this message translates to:
  /// **'ARENA'**
  String get arenaTitle;

  /// No description provided for @youStr.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get youStr;

  /// No description provided for @vsStr.
  ///
  /// In en, this message translates to:
  /// **'VS'**
  String get vsStr;

  /// No description provided for @numberGuessPts.
  ///
  /// In en, this message translates to:
  /// **'Number Guess — {p0} pts'**
  String numberGuessPts(Object p0);

  /// No description provided for @lvlRange.
  ///
  /// In en, this message translates to:
  /// **'LVL {p0}  •  1–{p1}'**
  String lvlRange(Object p0, Object p1);

  /// No description provided for @bestScoreTrophy.
  ///
  /// In en, this message translates to:
  /// **'🏆 {p0}'**
  String bestScoreTrophy(Object p0);

  /// No description provided for @guessesLeft.
  ///
  /// In en, this message translates to:
  /// **'🎯 Guesses left: {p0} / {p1}'**
  String guessesLeft(Object p0, Object p1);

  /// No description provided for @guessBtn.
  ///
  /// In en, this message translates to:
  /// **'GUESS'**
  String get guessBtn;

  /// No description provided for @nullZoneTitle.
  ///
  /// In en, this message translates to:
  /// **'🌀 Null Zone'**
  String get nullZoneTitle;

  /// No description provided for @ccTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'CC TYPE'**
  String get ccTypeTitle;

  /// No description provided for @enemiesInZone.
  ///
  /// In en, this message translates to:
  /// **'ENEMIES IN ZONE'**
  String get enemiesInZone;

  /// No description provided for @abilityInfoNullZone.
  ///
  /// In en, this message translates to:
  /// **'ABILITY INFO'**
  String get abilityInfoNullZone;

  /// No description provided for @nullZoneInfo.
  ///
  /// In en, this message translates to:
  /// **'• Creates an AoE zone that disables all enemies inside\n• Choose CC type: Stun, Slow, Silence, or Root\n• Affects all enemies in 10m radius for 3 seconds\n• 60-second cooldown — powerful battlefield control\n• Allies are unaffected — coordinate your team!'**
  String get nullZoneInfo;

  /// No description provided for @levelComplete.
  ///
  /// In en, this message translates to:
  /// **'🎉 Level {p0} Complete!'**
  String levelComplete(Object p0);

  /// No description provided for @levelAction.
  ///
  /// In en, this message translates to:
  /// **'Level {p0}'**
  String levelAction(Object p0);

  /// No description provided for @memoryMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Memory Match'**
  String get memoryMatchTitle;

  /// No description provided for @levelPairs.
  ///
  /// In en, this message translates to:
  /// **'Level {p0} • {p1} Pairs'**
  String levelPairs(Object p0, Object p1);

  /// No description provided for @statText.
  ///
  /// In en, this message translates to:
  /// **'{p0} {p1}'**
  String statText(Object p0, Object p1);

  /// No description provided for @gameOverTitle.
  ///
  /// In en, this message translates to:
  /// **'Game Over'**
  String get gameOverTitle;

  /// No description provided for @scoreMaxCombo.
  ///
  /// In en, this message translates to:
  /// **'Score: {p0} | Max Combo: {p1}'**
  String scoreMaxCombo(Object p0, Object p1);

  /// No description provided for @rhythmArena.
  ///
  /// In en, this message translates to:
  /// **'Rhythm Arena'**
  String get rhythmArena;

  /// No description provided for @tapLanesToHit.
  ///
  /// In en, this message translates to:
  /// **'Tap lanes to hit notes!'**
  String get tapLanesToHit;

  /// No description provided for @snakeLvl.
  ///
  /// In en, this message translates to:
  /// **'LVL {p0}'**
  String snakeLvl(Object p0);

  /// No description provided for @snakeTrophy.
  ///
  /// In en, this message translates to:
  /// **'🏆 {p0}'**
  String snakeTrophy(Object p0);

  /// No description provided for @snakePts.
  ///
  /// In en, this message translates to:
  /// **'Snake — {p0} pts'**
  String snakePts(Object p0);

  /// No description provided for @spinnerWheelTitle.
  ///
  /// In en, this message translates to:
  /// **'SPINNER WHEEL'**
  String get spinnerWheelTitle;

  /// No description provided for @questionMarks.
  ///
  /// In en, this message translates to:
  /// **'??'**
  String get questionMarks;

  /// No description provided for @endBtn.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get endBtn;

  /// No description provided for @cherryBlossomEmoji.
  ///
  /// In en, this message translates to:
  /// **'🌸'**
  String get cherryBlossomEmoji;

  /// No description provided for @zeroTwoWeaving.
  ///
  /// In en, this message translates to:
  /// **'Zero Two is weaving the story~'**
  String get zeroTwoWeaving;

  /// No description provided for @darlingTrivia.
  ///
  /// In en, this message translates to:
  /// **'DARLING TRIVIA'**
  String get darlingTrivia;

  /// No description provided for @scoreOverTotal.
  ///
  /// In en, this message translates to:
  /// **'{p0} / {p1}'**
  String scoreOverTotal(Object p0, Object p1);

  /// No description provided for @bestScoreLine.
  ///
  /// In en, this message translates to:
  /// **'Best: {p0}/{p1}'**
  String bestScoreLine(Object p0, Object p1);

  /// No description provided for @xpEarned.
  ///
  /// In en, this message translates to:
  /// **'+{p0} XP earned!'**
  String xpEarned(Object p0);

  /// No description provided for @playAgainBtn.
  ///
  /// In en, this message translates to:
  /// **'Play Again'**
  String get playAgainBtn;

  /// No description provided for @lightbulbEmoji.
  ///
  /// In en, this message translates to:
  /// **'💡'**
  String get lightbulbEmoji;

  /// No description provided for @neverHaveTitle.
  ///
  /// In en, this message translates to:
  /// **'NEVER HAVE I EVER'**
  String get neverHaveTitle;

  /// No description provided for @sessionPulse.
  ///
  /// In en, this message translates to:
  /// **'Session pulse'**
  String get sessionPulse;

  /// No description provided for @answeredCount.
  ///
  /// In en, this message translates to:
  /// **'{p0}'**
  String answeredCount(Object p0);

  /// No description provided for @answeredLabel.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get answeredLabel;

  /// No description provided for @diceEmoji.
  ///
  /// In en, this message translates to:
  /// **'🎲'**
  String get diceEmoji;

  /// No description provided for @tapNextReady.
  ///
  /// In en, this message translates to:
  /// **'Tap next when you are ready for another card.'**
  String get tapNextReady;

  /// No description provided for @randomPoolLine.
  ///
  /// In en, this message translates to:
  /// **'Random pool: {p0}'**
  String randomPoolLine(Object p0);

  /// No description provided for @goChatGoodMorning.
  ///
  /// In en, this message translates to:
  /// **'Go to chat and say \"Good morning\" to start!'**
  String get goChatGoodMorning;

  /// No description provided for @goChatGoodNight.
  ///
  /// In en, this message translates to:
  /// **'Go to chat and say \"Good night\" to start!'**
  String get goChatGoodNight;

  /// No description provided for @sayWakeUpAlarm.
  ///
  /// In en, this message translates to:
  /// **'Say \"Wake me up at [time]\" in chat to set a dynamic alarm!'**
  String get sayWakeUpAlarm;

  /// No description provided for @eraseMemoryFacts.
  ///
  /// In en, this message translates to:
  /// **'This will erase all AI memory facts. She won\'t remember anything about you.'**
  String get eraseMemoryFacts;

  /// No description provided for @darlingPromiseQuote.
  ///
  /// In en, this message translates to:
  /// **'\"My darling, I\'ll fight, create, and protect — just for you.\" — Zero Two 💕'**
  String get darlingPromiseQuote;

  /// No description provided for @callMonitorNeedsSms.
  ///
  /// In en, this message translates to:
  /// **'Call Monitor needs \"Phone & call logs\" and \"SMS\" for full missed-call detection. On Android 11+ these are restricted. Enabling Notification Access adds a backup that reads the missed-call notification directly.'**
  String get callMonitorNeedsSms;

  /// No description provided for @lastMessagePreview.
  ///
  /// In en, this message translates to:
  /// **'Last message: {p0}'**
  String lastMessagePreview(Object p0);

  /// No description provided for @lastErrorPreview.
  ///
  /// In en, this message translates to:
  /// **'Last error: {p0}'**
  String lastErrorPreview(Object p0);

  /// No description provided for @timeFormat.
  ///
  /// In en, this message translates to:
  /// **'{p0}:00'**
  String timeFormat(Object p0);

  /// No description provided for @callMonitorNeedsAccess.
  ///
  /// In en, this message translates to:
  /// **'Call Monitor needs \"Phone & call logs\" and \"SMS\" access. On Android 11+ these are restricted. Enabling Notification Access adds a backup that reads the missed-call notification directly.'**
  String get callMonitorNeedsAccess;

  /// No description provided for @carEmoji.
  ///
  /// In en, this message translates to:
  /// **'🚗'**
  String get carEmoji;

  /// No description provided for @timeAgoAndDistance.
  ///
  /// In en, this message translates to:
  /// **'{p0} • {p1}'**
  String timeAgoAndDistance(Object p0, Object p1);

  /// No description provided for @spotNoteText.
  ///
  /// In en, this message translates to:
  /// **'📝 {p0}'**
  String spotNoteText(Object p0);

  /// No description provided for @coordinatePair.
  ///
  /// In en, this message translates to:
  /// **'{p0}, {p1}'**
  String coordinatePair(Object p0, Object p1);

  /// No description provided for @zeroTwoSays.
  ///
  /// In en, this message translates to:
  /// **'Zero Two says'**
  String get zeroTwoSays;

  /// No description provided for @lifeOsTitle.
  ///
  /// In en, this message translates to:
  /// **'LIFE OS'**
  String get lifeOsTitle;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all →'**
  String get seeAll;

  /// No description provided for @multiAgentBrain.
  ///
  /// In en, this message translates to:
  /// **'Multi-Agent Brain'**
  String get multiAgentBrain;

  /// No description provided for @dollarAmountValue.
  ///
  /// In en, this message translates to:
  /// **'\${p0}'**
  String dollarAmountValue(Object p0);

  /// No description provided for @activeSubscriptionCount.
  ///
  /// In en, this message translates to:
  /// **'{p0}'**
  String activeSubscriptionCount(Object p0);

  /// No description provided for @pricePerMonth.
  ///
  /// In en, this message translates to:
  /// **'\${p0}/mo'**
  String pricePerMonth(Object p0);

  /// No description provided for @briefcaseEmoji.
  ///
  /// In en, this message translates to:
  /// **'💼'**
  String get briefcaseEmoji;

  /// No description provided for @chartEmoji.
  ///
  /// In en, this message translates to:
  /// **'📊'**
  String get chartEmoji;

  /// No description provided for @gainPercentValue.
  ///
  /// In en, this message translates to:
  /// **'{p0}{p1}%'**
  String gainPercentValue(Object p0, Object p1);

  /// No description provided for @expenseTotalAmount.
  ///
  /// In en, this message translates to:
  /// **'\${p0}'**
  String expenseTotalAmount(Object p0);

  /// No description provided for @peopleCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{p0} people'**
  String peopleCountLabel(Object p0);

  /// No description provided for @expenseAmountValue.
  ///
  /// In en, this message translates to:
  /// **'\${p0}'**
  String expenseAmountValue(Object p0);

  /// No description provided for @perPersonAmount.
  ///
  /// In en, this message translates to:
  /// **'\${p0}/ea'**
  String perPersonAmount(Object p0);

  /// No description provided for @signedAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'{p0}{p1}'**
  String signedAmountLabel(Object p0, Object p1);

  /// No description provided for @payAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Pay ₹{p0}'**
  String payAmountLabel(Object p0);

  /// No description provided for @txDateCategory.
  ///
  /// In en, this message translates to:
  /// **'{p0} • {p1}'**
  String txDateCategory(Object p0, Object p1);

  /// No description provided for @signedTxAmount.
  ///
  /// In en, this message translates to:
  /// **'{p0}{p1}'**
  String signedTxAmount(Object p0, Object p1);

  /// No description provided for @wrongPinDarling.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN, Darling 😤'**
  String get wrongPinDarling;

  /// No description provided for @pinSet.
  ///
  /// In en, this message translates to:
  /// **'PIN set! 🔒'**
  String get pinSet;

  /// No description provided for @chatExportedClipboard.
  ///
  /// In en, this message translates to:
  /// **'Chat exported to clipboard!'**
  String get chatExportedClipboard;

  /// No description provided for @exportErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'Error: {p0}'**
  String exportErrorMessage(Object p0);

  /// No description provided for @deletePersonaQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete {p0}?'**
  String deletePersonaQuestion(Object p0);

  /// No description provided for @passwordLengthTimeAgo.
  ///
  /// In en, this message translates to:
  /// **'{p0}ch | {p1}'**
  String passwordLengthTimeAgo(Object p0, Object p1);

  /// No description provided for @noteEmoji.
  ///
  /// In en, this message translates to:
  /// **'📝'**
  String get noteEmoji;

  /// No description provided for @loginNumber02.
  ///
  /// In en, this message translates to:
  /// **'02'**
  String get loginNumber02;

  /// No description provided for @invoiceAmountValue.
  ///
  /// In en, this message translates to:
  /// **'{p0}{p1}'**
  String invoiceAmountValue(Object p0, Object p1);

  /// No description provided for @goalProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'{p0}/{p1}'**
  String goalProgressLabel(Object p0, Object p1);

  /// No description provided for @needSamplesSecondsRecommended.
  ///
  /// In en, this message translates to:
  /// **'Need {p0}-{p1} samples, {p2}-{p3} seconds each. Recommended: {p4} clean clips.'**
  String needSamplesSecondsRecommended(
    Object p0,
    Object p1,
    Object p2,
    Object p3,
    Object p4,
  );

  /// No description provided for @statusSimulatedNoModel.
  ///
  /// In en, this message translates to:
  /// **'{p0} — simulated, no model'**
  String statusSimulatedNoModel(Object p0);

  /// No description provided for @runTrainingCheck.
  ///
  /// In en, this message translates to:
  /// **'Run Training Check'**
  String get runTrainingCheck;

  /// No description provided for @moonEmoji.
  ///
  /// In en, this message translates to:
  /// **'🌙'**
  String get moonEmoji;

  /// No description provided for @patternTypeAppearances.
  ///
  /// In en, this message translates to:
  /// **'{p0} • {p1} appearances'**
  String patternTypeAppearances(Object p0, Object p1);

  /// No description provided for @intensityAtHour.
  ///
  /// In en, this message translates to:
  /// **'Intensity {p0}% at {p1}:00'**
  String intensityAtHour(Object p0, Object p1);

  /// No description provided for @intensityWithTrigger.
  ///
  /// In en, this message translates to:
  /// **'Intensity {p0}%{p1}'**
  String intensityWithTrigger(Object p0, Object p1);

  /// No description provided for @bookmarksSaved.
  ///
  /// In en, this message translates to:
  /// **'{p0} saved'**
  String bookmarksSaved(Object p0);

  /// No description provided for @clipboardEmoji.
  ///
  /// In en, this message translates to:
  /// **'📋'**
  String get clipboardEmoji;

  /// No description provided for @checkmarkEmoji.
  ///
  /// In en, this message translates to:
  /// **'✅'**
  String get checkmarkEmoji;

  /// No description provided for @graduationCapEmoji.
  ///
  /// In en, this message translates to:
  /// **'🎓'**
  String get graduationCapEmoji;

  /// No description provided for @friendRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Friend request sent.'**
  String get friendRequestSent;

  /// No description provided for @friendAdded.
  ///
  /// In en, this message translates to:
  /// **'Friend added.'**
  String get friendAdded;

  /// No description provided for @emojiTypeUpper.
  ///
  /// In en, this message translates to:
  /// **'{p0} {p1}'**
  String emojiTypeUpper(Object p0, Object p1);

  /// No description provided for @outOfTenSuffix.
  ///
  /// In en, this message translates to:
  /// **'/10'**
  String get outOfTenSuffix;

  /// No description provided for @editNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit note — {p0}'**
  String editNoteLabel(Object p0);

  /// No description provided for @calorieTracker.
  ///
  /// In en, this message translates to:
  /// **'Calorie Tracker'**
  String get calorieTracker;

  /// No description provided for @noFoodLoggedToday.
  ///
  /// In en, this message translates to:
  /// **'No food logged today'**
  String get noFoodLoggedToday;

  /// No description provided for @mindfulBreathing.
  ///
  /// In en, this message translates to:
  /// **'MINDFUL BREATHING'**
  String get mindfulBreathing;

  /// No description provided for @addYourFirstHabitAbove.
  ///
  /// In en, this message translates to:
  /// **'Add your first habit above!'**
  String get addYourFirstHabitAbove;

  /// No description provided for @goodMorningWaitingForYou.
  ///
  /// In en, this message translates to:
  /// **'\"Good morning {p0}~ I\'ve been waiting for you!\" 🌸'**
  String goodMorningWaitingForYou(Object p0);

  /// No description provided for @comeBackTomorrowName.
  ///
  /// In en, this message translates to:
  /// **'\"Come back tomorrow, {p0}~ I\'ll be waiting! 🌸\"'**
  String comeBackTomorrowName(Object p0);

  /// No description provided for @trackPromptsHaveHavent.
  ///
  /// In en, this message translates to:
  /// **'Track how many prompts land on \"I have\" versus \"I haven\'t\" as the deck rolls forward.'**
  String get trackPromptsHaveHavent;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'hi', 'ja'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'ja':
      return AppLocalizationsJa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
