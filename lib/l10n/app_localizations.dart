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
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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

  /// No description provided for @hide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hide;

  /// No description provided for @show.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get show;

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
