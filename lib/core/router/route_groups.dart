// Grouped route-name registry (barrel file for route groups).
//
// Route names are grouped by feature area. Each constant delegates to
// AppRouter so there is a single source of truth for the path strings.
// Prefer importing this barrel (or `router.dart`) over reaching into
// AppRouter internals.
import 'package:anime_waifu/core/router/app_router.dart';

/// O2 Launcher routes.
abstract final class LauncherRoutes {
  static const String launcherHome = AppRouter.launcherHome;
  static const String launcherChat = AppRouter.launcherChat;
  static const String chat = AppRouter.chat;
  static const String appDrawer = AppRouter.appDrawer;
  static const String wakeDebug = AppRouter.wakeDebug;
  static const String profile = AppRouter.profile;
  static const String editableProfile = AppRouter.editableProfile;
  static const String achievements = AppRouter.achievements;
}

/// Core routes.
abstract final class CoreRoutes {
  static const String achievementRoom = AppRouter.achievementRoom;
  static const String achievementsGallery = AppRouter.achievementsGallery;
  static const String advancedSettings = AppRouter.advancedSettings;
  static const String aiArtGenerator = AppRouter.aiArtGenerator;
  static const String aiImageJournal = AppRouter.aiImageJournal;
  static const String animeCalendar = AppRouter.animeCalendar;
  static const String opEdPlayer = AppRouter.opEdPlayer;
  static const String opEdAudioQuiz = AppRouter.opEdAudioQuiz;
  static const String animeMatchmaker = AppRouter.animeMatchmaker;
  static const String spoilerDiscussions = AppRouter.spoilerDiscussions;
  static const String appVault = AppRouter.appVault;
  static const String dataVault = AppRouter.dataVault;
  static const String animeQuiz = AppRouter.animeQuiz;
  static const String animeRecommender = AppRouter.animeRecommender;
  static const String animeSection = AppRouter.animeSection;
  static const String animeWordle = AppRouter.animeWordle;
  static const String anniversary = AppRouter.anniversary;
  static const String appIconPicker = AppRouter.appIconPicker;
  static const String appLogs = AppRouter.appLogs;
  static const String bookRecommender = AppRouter.bookRecommender;
  static const String breathing = AppRouter.breathing;
  static const String animeSoundboard = AppRouter.animeSoundboard;
  static const String ambientMixer = AppRouter.ambientMixer;
  static const String lofiRadio = AppRouter.lofiRadio;
  static const String bucketList = AppRouter.bucketList;
  static const String chatAnalytics = AppRouter.chatAnalytics;
  static const String chatStatistics = AppRouter.chatStatistics;
  static const String checkinStreak = AppRouter.checkinStreak;
  static const String cloudSync = AppRouter.cloudSync;
  static const String commands = AppRouter.commands;
  static const String comprehensiveFeaturesHub = AppRouter.comprehensiveFeaturesHub;
  static const String dailyAffirmations = AppRouter.dailyAffirmations;
  static const String dailyChallenge = AppRouter.dailyChallenge;
  static const String dailyCoupleChallenge = AppRouter.dailyCoupleChallenge;
  static const String dailyHoroscope = AppRouter.dailyHoroscope;
  static const String dailyLoveLetter = AppRouter.dailyLoveLetter;
  static const String dailyTrivia = AppRouter.dailyTrivia;
  static const String dateNightPlanner = AppRouter.dateNightPlanner;
  static const String drawLots = AppRouter.drawLots;
  static const String dreamInterpreter = AppRouter.dreamInterpreter;
  static const String dreamJournal = AppRouter.dreamJournal;
  static const String episodeAlerts = AppRouter.episodeAlerts;
  static const String fortuneCookie = AppRouter.fortuneCookie;
  static const String friends = AppRouter.friends;
  static const String gachaCollector = AppRouter.gachaCollector;
  static const String goalTracker = AppRouter.goalTracker;
  static const String globalQuestBoard = AppRouter.globalQuestBoard;
  static const String gratitudeJournal = AppRouter.gratitudeJournal;
  static const String habitTracker = AppRouter.habitTracker;
  static const String kaomojiPicker = AppRouter.kaomojiPicker;
  static const String languageTranslator = AppRouter.languageTranslator;
  static const String lateNightMode = AppRouter.lateNightMode;
  static const String leaderboard = AppRouter.leaderboard;
  static const String lifeAdvice = AppRouter.lifeAdvice;
  static const String lifeEvents = AppRouter.lifeEvents;
  static const String loveLetter = AppRouter.loveLetter;
  static const String loveQuiz = AppRouter.loveQuiz;
  static const String malSync = AppRouter.malSync;
  static const String mangaSection = AppRouter.mangaSection;
  static const String mangaTracker = AppRouter.mangaTracker;
  static const String mangaTranslator = AppRouter.mangaTranslator;
  static const String memoryBook = AppRouter.memoryBook;
  static const String memoryTimeline = AppRouter.memoryTimeline;
  static const String memoryWall = AppRouter.memoryWall;
  static const String miniGames = AppRouter.miniGames;
  static const String moodTracker = AppRouter.moodTracker;
  static const String moodTracking = AppRouter.moodTracking;
  static const String morningGreetingCard = AppRouter.morningGreetingCard;
  static const String movieRecommender = AppRouter.movieRecommender;
  static const String multiplePersonas = AppRouter.multiplePersonas;
  static const String musicPlayer = AppRouter.musicPlayer;
  static const String neverHaveIEver = AppRouter.neverHaveIEver;
  static const String notesPad = AppRouter.notesPad;
  static const String notificationsSettings = AppRouter.notificationsSettings;
  static const String personalitySettings = AppRouter.personalitySettings;
  static const String pinnedMessages = AppRouter.pinnedMessages;
  static const String poemGenerator = AppRouter.poemGenerator;
  static const String quoteOfDay = AppRouter.quoteOfDay;
  static const String recipeRecommender = AppRouter.recipeRecommender;
  static const String relationshipAdvice = AppRouter.relationshipAdvice;
  static const String relationshipCoach = AppRouter.relationshipCoach;
  static const String relationshipEvolution = AppRouter.relationshipEvolution;
  static const String relationshipLevelMap = AppRouter.relationshipLevelMap;
  static const String relationshipTimeline = AppRouter.relationshipTimeline;
  static const String relationshipTrivia = AppRouter.relationshipTrivia;
  static const String rockPaperScissors = AppRouter.rockPaperScissors;
  static const String roleplayScenario = AppRouter.roleplayScenario;
  static const String scheduledMessages = AppRouter.scheduledMessages;
  static const String sharedBucketList = AppRouter.sharedBucketList;
  static const String sleepMode = AppRouter.sleepMode;
  static const String spinnerWheel = AppRouter.spinnerWheel;
  static const String starMap = AppRouter.starMap;
  static const String statsHabits = AppRouter.statsHabits;
  static const String storyAdventure = AppRouter.storyAdventure;
  static const String storyMode = AppRouter.storyMode;
  static const String studyTimer = AppRouter.studyTimer;
  static const String tarotReading = AppRouter.tarotReading;
  static const String themeAccent = AppRouter.themeAccent;
  static const String themeSwitcher = AppRouter.themeSwitcher;
  static const String ticTacToe = AppRouter.ticTacToe;
  static const String truthOrDare = AppRouter.truthOrDare;
  static const String twentyQuestions = AppRouter.twentyQuestions;
  static const String virtualDate = AppRouter.virtualDate;
  static const String virtualGiftShop = AppRouter.virtualGiftShop;
  static const String voiceCall = AppRouter.voiceCall;
  static const String watchHistory = AppRouter.watchHistory;
  static const String webStreamersHub = AppRouter.webStreamersHub;
  static const String wellnessReminders = AppRouter.wellnessReminders;
  static const String wordAssociation = AppRouter.wordAssociation;
  static const String workoutPlanner = AppRouter.workoutPlanner;
  static const String wouldYouRather = AppRouter.wouldYouRather;
  static const String writingHelper = AppRouter.writingHelper;
  static const String yearInReview = AppRouter.yearInReview;
  static const String zeroTwoCalendar = AppRouter.zeroTwoCalendar;
  static const String zeroTwoDiary = AppRouter.zeroTwoDiary;
  static const String zeroTwoFacts = AppRouter.zeroTwoFacts;
}

/// Real-Life Utility routes.
abstract final class RealLifeUtilityRoutes {
  static const String arRuler = AppRouter.arRuler;
  static const String arCompanion = AppRouter.arCompanion;
  static const String billSplitter = AppRouter.billSplitter;
  static const String emergencySos = AppRouter.emergencySos;
  static const String medicationReminder = AppRouter.medicationReminder;
  static const String characterDatabase = AppRouter.characterDatabase;
  static const String parkingSpotSaver = AppRouter.parkingSpotSaver;
  static const String passwordGenerator = AppRouter.passwordGenerator;
  static const String qrScanner = AppRouter.qrScanner;
  static const String smartScanner = AppRouter.smartScanner;
}

/// Previously Missing routes.
abstract final class RecoveredRoutes {
  static const String aiDebugPanel = AppRouter.aiDebugPanel;
  static const String aiPersonalityModes = AppRouter.aiPersonalityModes;
  static const String personalizationControls = AppRouter.personalizationControls;
  static const String aiStoryGame = AppRouter.aiStoryGame;
  static const String autoLearning = AppRouter.autoLearning;
  static const String autoLifeLog = AppRouter.autoLifeLog;
  static const String backgroundInsights = AppRouter.backgroundInsights;
  static const String chatShareExport = AppRouter.chatShareExport;
  static const String codeReviewer = AppRouter.codeReviewer;
  static const String dayRecap = AppRouter.dayRecap;
  static const String digitalClone = AppRouter.digitalClone;
  static const String dreamMode = AppRouter.dreamMode;
  static const String errorMemory = AppRouter.errorMemory;
  static const String fileIntelligence = AppRouter.fileIntelligence;
  static const String futureSim = AppRouter.futureSim;
  static const String knowledgeGraph = AppRouter.knowledgeGraph;
  static const String lifeSim = AppRouter.lifeSim;
  static const String memoryStack = AppRouter.memoryStack;
  static const String personalSearch = AppRouter.personalSearch;
  static const String pluginSystem = AppRouter.pluginSystem;
  static const String projectGenerator = AppRouter.projectGenerator;
  static const String quests = AppRouter.quests;
  static const String rewardSystem = AppRouter.rewardSystem;
  static const String secondBrain = AppRouter.secondBrain;
  static const String secretNotes = AppRouter.secretNotes;
  static const String selfImprovement = AppRouter.selfImprovement;
  static const String taskExecutor = AppRouter.taskExecutor;
  static const String companionEngine = AppRouter.companionEngine;
  static const String linuxShell = AppRouter.linuxShell;
  static const String thoughtCapture = AppRouter.thoughtCapture;
  static const String voiceEmotionDetector = AppRouter.voiceEmotionDetector;
  static const String waifuDevMode = AppRouter.waifuDevMode;
  static const String waifuPassport = AppRouter.waifuPassport;
  static const String waifuXpLevel = AppRouter.waifuXpLevel;
  static const String workflowEngine = AppRouter.workflowEngine;
  static const String gacha = AppRouter.gacha;
  static const String geofencingSettings = AppRouter.geofencingSettings;
  static const String memoryVault = AppRouter.memoryVault;
  static const String budgetCoach = AppRouter.budgetCoach;
  static const String quickPay = AppRouter.quickPay;
  static const String stressDetection = AppRouter.stressDetection;
  static const String meditationGuide = AppRouter.meditationGuide;
  static const String sleepTracking = AppRouter.sleepTracking;
  static const String enhancedDreamJournal = AppRouter.enhancedDreamJournal;
  static const String emotionMemoryTimeline = AppRouter.emotionMemoryTimeline;
  static const String personalityEvolution = AppRouter.personalityEvolution;
  static const String semanticMemory = AppRouter.semanticMemory;
  static const String smartReply = AppRouter.smartReply;
  static const String aiCopilot = AppRouter.aiCopilot;
  static const String voiceEmotion = AppRouter.voiceEmotion;
  static const String selfReflection = AppRouter.selfReflection;
  static const String orbitalStrike = AppRouter.orbitalStrike;
  static const String battleCry = AppRouter.battleCry;
  static const String guardianSummon = AppRouter.guardianSummon;
  static const String timeFreeze = AppRouter.timeFreeze;
  static const String phantomEcho = AppRouter.phantomEcho;
  static const String quantumLeap = AppRouter.quantumLeap;
  static const String berserkerFury = AppRouter.berserkerFury;
  static const String nullZone = AppRouter.nullZone;
  static const String massResurgence = AppRouter.massResurgence;
  static const String finalJudgment = AppRouter.finalJudgment;
  static const String futureSimulation = AppRouter.futureSimulation;
  static const String multiAgentBrain = AppRouter.multiAgentBrain;
  static const String lifeOs = AppRouter.lifeOs;
}

/// New Feature routes.
abstract final class FeatureRoutes {
  static const String dailyRitual = AppRouter.dailyRitual;
  static const String lifeDashboard = AppRouter.lifeDashboard;
  static const String memoryCapsule = AppRouter.memoryCapsule;
  static const String ambientSoundscapes = AppRouter.ambientSoundscapes;
  static const String aiPhotoAnimeifier = AppRouter.aiPhotoAnimeifier;
  static const String smartMoodJournal = AppRouter.smartMoodJournal;
  static const String couplesMode = AppRouter.couplesMode;
}

/// New Batch 1 routes.
abstract final class BatchOneRoutes {
  static const String cardBattle = AppRouter.cardBattle;
  static const String rhythmGame = AppRouter.rhythmGame;
  static const String drawingDuel = AppRouter.drawingDuel;
  static const String codeGenerator = AppRouter.codeGenerator;
  static const String journalingAssistant = AppRouter.journalingAssistant;
  static const String multiTurnReasoning = AppRouter.multiTurnReasoning;
  static const String chatCards = AppRouter.chatCards;
  static const String collaborativePlaylist = AppRouter.collaborativePlaylist;
  static const String aiPenPal = AppRouter.aiPenPal;
  static const String loveCalculator = AppRouter.loveCalculator;
  static const String calorieTracker = AppRouter.calorieTracker;
  static const String workoutTimer = AppRouter.workoutTimer;
  static const String healthDashboard = AppRouter.healthDashboard;
  static const String sleepStory = AppRouter.sleepStory;
  static const String focusTimer = AppRouter.focusTimer;
  static const String subscriptionTracker = AppRouter.subscriptionTracker;
  static const String goalProgressBoard = AppRouter.goalProgressBoard;
  static const String smartInvoice = AppRouter.smartInvoice;
  static const String expenseSplit = AppRouter.expenseSplit;
  static const String cosplayGuide = AppRouter.cosplayGuide;
  static const String voiceActingScript = AppRouter.voiceActingScript;
  static const String memeGenerator = AppRouter.memeGenerator;
  static const String storyBrancher = AppRouter.storyBrancher;
  static const String chatSearch = AppRouter.chatSearch;
  static const String dataPrivacy = AppRouter.dataPrivacy;
  static const String e2eSync = AppRouter.e2eSync;
  static const String privacyMode = AppRouter.privacyMode;
  static const String exportChat = AppRouter.exportChat;
  static const String batterySaver = AppRouter.batterySaver;
  static const String dailyStreakRewards = AppRouter.dailyStreakRewards;
  static const String habitStreak = AppRouter.habitStreak;
  static const String moodWallpaper = AppRouter.moodWallpaper;
  static const String lifeCountdown = AppRouter.lifeCountdown;
}

/// New Batch 2 routes.
abstract final class BatchTwoRoutes {
  static const String escapeRoom = AppRouter.escapeRoom;
  static const String memoryMatch = AppRouter.memoryMatch;
  static const String whackAMole = AppRouter.whackAMole;
  static const String aiTherapist = AppRouter.aiTherapist;
  static const String aiChef = AppRouter.aiChef;
  static const String aiFashionStylist = AppRouter.aiFashionStylist;
}

/// Admin routes.
abstract final class AdminRoutes {
  static const String crashReporting = AppRouter.crashReporting;
  static const String performanceMonitoring = AppRouter.performanceMonitoring;
  static const String achievementManager = AppRouter.achievementManager;
  static const String abTesting = AppRouter.abTesting;
  static const String affectionSkillTree = AppRouter.affectionSkillTree;
  static const String datingSim = AppRouter.datingSim;
  static const String airingCalendar = AppRouter.airingCalendar;
}
