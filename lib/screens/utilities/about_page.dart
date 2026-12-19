import 'package:anime_waifu/core/di/service_locator.dart';
import 'dart:math' as math;
import 'dart:ui';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/core/providers/voice_provider.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/screens/admin/firebase_cleanup_panel.dart';
import 'package:anime_waifu/screens/utilities/app_logs_page.dart';
import 'package:anime_waifu/screens/utilities/commands_page.dart';
import 'package:anime_waifu/screens/utilities/companion_profiles_page.dart';
import 'package:anime_waifu/screens/utilities/companion_selection_page.dart';
import 'package:anime_waifu/screens/utilities/features_page.dart';
import 'package:anime_waifu/screens/utilities/multiple_personas_page.dart';
import 'package:anime_waifu/services/anime_media/media_source_catalog.dart';
import 'package:anime_waifu/screens/utilities/stats_habits_page.dart';
import 'package:anime_waifu/services/ai_personalization/personality_engine.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/utils/load_wakeword_code.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/full_bleed_image_resolution.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/core/widgets/dev_menu_trigger.dart'
    show DevMenuSheet;

/// About page extracted from `part of main.dart` (#306).
///
/// Standalone widget — reads shared state via Provider/singletons instead of
/// accessing `_ChatHomePageState` privates.

/// Tracks taps on the About "Version" chip. After 5 taps the in-app log viewer
/// unlocks. Module-level so it survives rebuilds.
final _logUnlockTaps = ValueNotifier<int>(0);

/// AL43: separate counter for the hidden developer menu — 10 taps on the
/// same Version chip opens `DevMenuSheet` (QA tools, AL44).
final _devUnlockTaps = ValueNotifier<int>(0);

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> with WidgetsBindingObserver {
  int _aboutTapCount = 0;
  DateTime? _aboutLastTap;
  bool _isForeground = true;

  String get _chatImageAsset => context.read<SettingsProvider>().chatImageAsset;
  String? get _effectiveChatCustomPath =>
      context.read<SettingsProvider>().effectiveChatCustomPath;
  bool get _assistantModeEnabled =>
      context.read<VoiceProvider>().assistantModeEnabled;
  bool get _idleTimerEnabled => context.read<ChatProvider>().idleTimerEnabled;
  bool get _isInForeground => _isForeground;
  WakeWordService get _wakeWordService => WakeWordService();

  ImageProvider _imageProviderFor({
    required String assetPath,
    required String? customPath,
  }) {
    if (customPath != null && customPath.trim().isNotEmpty) {
      if (customPath.startsWith('assets/')) {
        return AssetImage(customPath);
      }
      final file = File(customPath.trim());
      return FileImage(file);
    }
    return AssetImage(assetPath);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isForeground =
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.inactive &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.hidden &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.detached;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isForeground = state == AppLifecycleState.resumed;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return _buildAboutPage();
  }

  Widget _buildAboutPage() {
    final backgroundAsset = WaifuProfiles.current.id == 'zero_two'
        ? WaifuProfiles.current.sleepGif
        : WaifuProfiles.current.sidebarBg;
    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(
            color: const Color(0xFF090710),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Fill any letterboxed space with a softened, enlarged copy.
                // This keeps portrait and landscape character art from leaving
                // hard bars or uncovered edges on different screen ratios.
                RepaintBoundary(
                  child: ClipRect(
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Transform.scale(
                        scale: 1.12,
                        child: Opacity(
                          opacity: 0.72,
                          child: Image.asset(
                            backgroundAsset,
                            cacheWidth: 720,
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Show the whole source image in front of the blurred fill.
                // BoxFit.contain adapts to both tall and wide source artwork.
                Image.asset(
                  backgroundAsset,
                  cacheWidth: fullBleedImageCacheWidth(context),
                  fit: BoxFit.contain,
                  alignment: Alignment.center,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.38),
                  Colors.black.withValues(alpha: 0.48),
                  Colors.black.withValues(alpha: 0.66),
                ],
              ),
            ),
          ),
        ),
        const Positioned.fill(child: _AboutFireflyLayer()),
        SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: MediaQuery.paddingOf(context).top + 60),
              _AboutAnimatedItem(index: 0, child: _buildAboutHeader()),
              _AboutAnimatedItem(index: 1, child: _buildHorizontalDivider()),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 860),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.24),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.18),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.30),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              padding: EdgeInsets.zero,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  24,
                                  16,
                                  24,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _AboutAnimatedItem(
                                      index: 2,
                                      child: _buildSectionTitle('DASHBOARD'),
                                    ),
                                    const SizedBox(height: 12),
                                    _AboutAnimatedItem(
                                      index: 3,
                                      child: _buildSubNavigationDashboard(),
                                    ),
                                    const SizedBox(height: 28),
                                    _AboutAnimatedItem(
                                      index: 4,
                                      child: _buildSectionTitle(
                                        'SYSTEM STATUS',
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _AboutAnimatedItem(
                                      index: 5,
                                      child: _buildStatusGrid(),
                                    ),
                                    const SizedBox(height: 28),
                                    _AboutAnimatedItem(
                                      index: 6,
                                      child: _buildSectionTitle(
                                        'DEVELOPER & PROJECT INFO',
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _AboutAnimatedItem(
                                      index: 7,
                                      child: _buildProjectInfoCard(),
                                    ),
                                    const SizedBox(height: 28),
                                    _AboutAnimatedItem(
                                      index: 8,
                                      child: _buildSectionTitle(
                                        'SUPPORTED ANIME & MANGA SOURCES',
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _AboutAnimatedItem(
                                      index: 8,
                                      child: _buildSupportedSourcesCard(),
                                    ),
                                    const SizedBox(height: 28),
                                    _AboutAnimatedItem(
                                      index: 8,
                                      child: _buildSectionTitle(
                                        'WHAT\'S NEW: PROFILE & MULTI-PERSONA',
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _AboutAnimatedItem(
                                      index: 9,
                                      child: _buildProfileFeaturesCard(),
                                    ),
                                    const SizedBox(height: 28),
                                    _AboutAnimatedItem(
                                      index: 10,
                                      child: _buildSectionTitle(
                                        'WHAT\'S NEW IN ${sl<AppConfig>().appVersion.toUpperCase()}',
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _AboutAnimatedItem(
                                      index: 11,
                                      child: _buildV2FeaturesCard(),
                                    ),
                                    const SizedBox(height: 28),
                                    _AboutAnimatedItem(
                                      index: 12,
                                      child: _buildSectionTitle(
                                        'ABOUT US & CREDITS',
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _AboutAnimatedItem(
                                      index: 13,
                                      child: _buildAboutUsCard(),
                                    ),
                                    const SizedBox(height: 30),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAboutHeader() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final profile = WaifuProfiles.current;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: tokens.glowColor.withValues(alpha: 0.4),
                  blurRadius: 28,
                  spreadRadius: 2,
                ),
                BoxShadow(
                  color: Colors.purpleAccent.withValues(alpha: 0.4),
                  blurRadius: 36,
                  spreadRadius: -4,
                ),
              ],
            ),
            child: ClipOval(
              child: Image(
                image: _imageProviderFor(
                  assetPath: _chatImageAsset,
                  customPath: _effectiveChatCustomPath,
                ),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: Colors.white10,
                  child: Icon(
                    Icons.face,
                    color: Colors.white.withValues(alpha: 0.38),
                    size: 40,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () {
              final now = DateTime.now();
              if (_aboutLastTap == null ||
                  now.difference(_aboutLastTap!) > const Duration(seconds: 2)) {
                _aboutTapCount = 1;
              } else {
                _aboutTapCount++;
              }
              _aboutLastTap = now;
              if (_aboutTapCount >= 6 && _aboutTapCount <= 7) {
                _aboutTapCount = 0;
                // Hidden Firebase cleanup panel (GDPR management)
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const FirebaseCleanupPanel(),
                  ),
                );
              }
            },
            child: Text(
              '${profile.name.toUpperCase()} • O2-WAIFU',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: 4,
                shadows: [
                  Shadow(
                    color: tokens.glowColor.withValues(alpha: 0.6),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Text(
              '${profile.aiLabel} • STATE-AWARE VOICE COMPANION',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 10,
                letterSpacing: 2.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalDivider() {
    return Container(
      height: 1,
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.transparent, Colors.white10, Colors.transparent],
        ),
      ),
    );
  }

  Widget _buildSubNavigationDashboard() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildDashboardCard(
                title: 'Features',
                subtitle: 'All capabilities',
                icon: Icons.auto_awesome_rounded,
                color: Colors.cyanAccent,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FeaturesPage()),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDashboardCard(
                title: 'Stats & Habits',
                subtitle: 'Activity & bonds',
                icon: Icons.insert_chart_rounded,
                color: Colors.orangeAccent,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StatsAndHabitsPage()),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildDashboardCard(
                title: 'Commands',
                subtitle: 'Voice syntax',
                icon: Icons.terminal_rounded,
                color: tokens.glowColor,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CommandsPage()),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDashboardCard(
                title: 'App Guide',
                subtitle: 'How to use',
                icon: Icons.menu_book_rounded,
                color: Colors.greenAccent,
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => const _FeatureGuideDialog(),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDashboardCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.05),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.60),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.outfit(
        color: Colors.white,
        fontSize: 13,
        letterSpacing: 1.8,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _buildStatusGrid() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _statusChip(
          'Wake',
          _wakeWordService.isRunning ? 'ACTIVE' : 'IDLE',
          _wakeWordService.isRunning ? Colors.greenAccent : Colors.redAccent,
        ),
        _statusChip(
          'Foreground',
          _isInForeground ? 'YES' : 'NO',
          _isInForeground ? Colors.cyanAccent : Colors.orangeAccent,
        ),
        _statusChip(
          'Assistant',
          _assistantModeEnabled ? 'ON' : 'OFF',
          _assistantModeEnabled
              ? tokens.glowColor
              : Colors.white.withValues(alpha: 0.54),
        ),
        _statusChip(
          'Idle Timer',
          _idleTimerEnabled ? 'ON' : 'OFF',
          _idleTimerEnabled
              ? Colors.yellowAccent
              : Colors.white.withValues(alpha: 0.54),
        ),
      ],
    );
  }

  Widget _statusChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.1),
            blurRadius: 8,
            spreadRadius: -2,
          ),
        ],
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.54),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextSpan(
              text: value,
              style: GoogleFonts.outfit(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const String _projectGitHubUrl =
      'https://github.com/Sujit-O2/O2_Anime_Waifu-Mobile-App';

  Future<void> _openProjectGitHub() async {
    final uri = Uri.parse(_projectGitHubUrl);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (ok || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open GitHub link.')),
    );
  }

  Widget _buildProjectInfoCard() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.lightBlueAccent.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.lightBlueAccent.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.lightBlueAccent.withValues(alpha: 0.05),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildModernDevChip(
                Icons.code,
                'Dev By',
                'Sujit 02',
                tokens.glowColor,
              ),
              const SizedBox(width: 10),
              _buildModernDevChip(
                Icons.new_releases,
                'Version',
                sl<AppConfig>().appVersion,
                Colors.cyanAccent,
                onTap: () {
                  _logUnlockTaps.value++;
                  _devUnlockTaps.value++;
                  // AL43: 10 taps on the version number opens the hidden
                  // developer menu (takes precedence over the log viewer).
                  if (_devUnlockTaps.value >= 10) {
                    _devUnlockTaps.value = 0;
                    _logUnlockTaps.value = 0;
                    showModalBottomSheet<void>(
                      context: context,
                      showDragHandle: true,
                      builder: (_) => const DevMenuSheet(),
                    );
                    return;
                  }
                  if (_logUnlockTaps.value >= 5) {
                    _logUnlockTaps.value = 0;
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AppLogsPage()),
                    );
                  } else if (_logUnlockTaps.value >= 3) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Log viewer unlocks in ${5 - _logUnlockTaps.value} more taps…',
                        ),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildStatChip(
                Icons.favorite,
                '${AffectionService.instance.affection}',
                'Love',
              ),
              const SizedBox(width: 8),
              _buildStatChip(
                Icons.local_fire_department,
                '${AffectionService.instance.streakDays}',
                'Streak',
              ),
              const SizedBox(width: 8),
              _buildStatChip(
                Icons.emoji_events,
                '${AffectionService.instance.level}',
                'Level',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              '🔧 Tip: tap the "Version" chip above 5 times to open live App Logs',
              style: GoogleFonts.outfit(
                color: Colors.cyanAccent.withValues(alpha: 0.7),
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _openProjectGitHub,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Colors.white10,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.link,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'GitHub Repository',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Sujit-O2/O2_Anime_Waifu',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.54),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.open_in_new,
                    color: Colors.white.withValues(alpha: 0.38),
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileFeaturesCard() {
    final profile = WaifuProfiles.current;
    final userProfile = UserProfileService.instance;
    final affection = AffectionService.instance;
    final mood = PersonalityEngine.instance.mood;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            profile.accentColor.withValues(alpha: 0.09),
            Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: profile.accentColor.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: profile.accentColor.withValues(alpha: 0.08),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: User & Companion Bond Status Banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: profile.accentColor, width: 2),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      profile.avatar,
                      cacheWidth: 300,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              userProfile.displayName,
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.favorite,
                            color: profile.accentColor,
                            size: 13,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              profile.name,
                              style: GoogleFonts.outfit(
                                color: profile.accentColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Text(
                            affection.levelName,
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.purpleAccent.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Mood: ${mood.label}',
                              style: GoogleFonts.outfit(
                                color: Colors.purpleAccent,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Two Quick Action Navigation Buttons
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () {
                    HapticGate.run(HapticFeedback.selectionClick);
                    AppRouter.push(context, AppRouter.editableProfile);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.badge_rounded,
                          color: Colors.cyanAccent,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Edit Profile',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: () {
                    HapticGate.run(HapticFeedback.selectionClick);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const CompanionSelectionPage(isStandalone: true),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: profile.accentColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: profile.accentColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.swap_horiz_rounded,
                          color: profile.accentColor,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Switch Waifu',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () {
                    HapticGate.run(HapticFeedback.selectionClick);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CompanionProfilesPage(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.groups_rounded,
                          color: profile.accentColor,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'My Companions',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: () {
                    HapticGate.run(HapticFeedback.selectionClick);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MultiplePersonasPage(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.theater_comedy_rounded,
                          color: Colors.purpleAccent,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Persona Modes',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Detailed Feature Highlights
          _v2FeatureRow(
            Icons.people_alt_rounded,
            'Multi-Persona Architecture',
            'Pick from Zero Two, Rem, Celty, Mikasa or build unlimited custom companions — each with its own memories, voice, style and theme.',
            profile.accentColor,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.cloud_sync_rounded,
            'Isolated Companion Memory Scaling',
            'Universal Firestore subcollections /{collectionName}/{userId} provide isolated memory spaces with zero memory crosstalk.',
            Colors.cyanAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.edit_note_rounded,
            'Custom Editable Profile',
            'Personalize your display name, bio, nickname, preferred callsigns, and profile photo with instant cloud sync.',
            Colors.amberAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.favorite_rounded,
            'Affection & 10 Relationship Tiers',
            'Progress from Stranger to Soulmate with interaction streaks, love points, and level-exclusive responses.',
            Colors.redAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.psychology_alt_rounded,
            'Dynamic Real-Time Mood Engine',
            'PersonalityEngine tracks 8 mood states (Happy, Playful, Clingy, Jealous, Cold, Guarded, Sad, Sleepy) that shift naturally.',
            Colors.purpleAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.explore_rounded,
            'Interactive Onboarding & Wizard',
            'Guided 6-page interactive experience with wake-word setup, relationship overview, and feature discovery.',
            Colors.greenAccent,
          ),
        ],
      ),
    );
  }

  Widget _buildSupportedSourcesCard() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final anime = MediaSourceCatalog.animeSources;
    final manga = MediaSourceCatalog.mangaSources;

    Widget sourceWrap(List<String> sources, Color accent) => Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final source in sources)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accent.withValues(alpha: 0.35)),
            ),
            child: Text(
              source,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.glowColor.withValues(alpha: 0.08),
            Colors.tealAccent.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.glowColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _v2FeatureRow(
            Icons.live_tv_rounded,
            'Anime Sources (${anime.length})',
            'Browse, search and stream through every provider wired into the app.',
            Colors.lightBlueAccent,
          ),
          const SizedBox(height: 10),
          sourceWrap(anime, Colors.lightBlueAccent),
          const SizedBox(height: 18),
          _v2FeatureRow(
            Icons.menu_book_rounded,
            'Manga Sources (${manga.length})',
            'Read manga, manhwa and webtoons across the curated catalogs.',
            Colors.amberAccent,
          ),
          const SizedBox(height: 10),
          sourceWrap(manga, Colors.amberAccent),
          const SizedBox(height: 14),
          Text(
            'Adult sources stay hidden until Adult Mode is enabled in Settings. '
            'The Web Streamers Hub adds third-party mirrors opened in-app.',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildV2FeaturesCard() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final profile = WaifuProfiles.current;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.glowColor.withValues(alpha: 0.08),
            Colors.purpleAccent.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.glowColor.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: tokens.glowColor.withValues(alpha: 0.1),
            blurRadius: 20,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _v2FeatureRow(
            Icons.favorite,
            'Affection System',
            'Earn love points, build streaks, unlock levels',
            tokens.glowColor,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.record_voice_over,
            'Advanced Voice AI',
            'Natural TTS with custom voice configurations',
            Colors.cyanAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.psychology,
            'Smart Memory',
            'Deep conversation memory & personality learning',
            Colors.amberAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.waving_hand,
            'Proactive Messages',
            'Random intervals - she reaches out on her own',
            Colors.greenAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.auto_awesome,
            'Premium UI',
            'Glassmorphism, animations & smooth gestures',
            Colors.purpleAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.bookmark,
            'Custom Favorites',
            'Add quick access to favorite features in sidebar',
            Colors.orangeAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.mic,
            'Wake Word Detection',
            'Voice activation and hands-free commands for ${profile.name}',
            Colors.tealAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.integration_instructions,
            'Integration Tests',
            'Full chat → AI → TTS pipeline testing with 25 tests',
            Colors.lightBlueAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.accessibility_new,
            'Accessibility Labels',
            'Screen reader support for TalkBack & voice navigation',
            Colors.limeAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.light_mode,
            'Dark/Light Mode',
            'System-adaptive theme with manual toggle in settings',
            Colors.yellowAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.notifications_active,
            'Push Notifications',
            '4 smart channels, tap-to-navigate, token refresh',
            Colors.redAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.extension,
            'Plugin System',
            'Built-in + custom API plugins with toggle persistence',
            Colors.deepPurpleAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.animation_rounded,
            'Shimmer Loading Skeletons',
            'Zero white flash on screen transitions with ListSkeleton across 40+ screens',
            Colors.lightGreenAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.verified_rounded,
            '133 Tests Passed',
            'Unit, widget, and end-to-end integration tests validated & passing',
            Colors.greenAccent,
          ),
          const SizedBox(height: 14),
          _v2FeatureRow(
            Icons.code,
            'Zero Analyze Errors',
            'Clean codebase — 450+ files with zero compilation errors',
            WaifuProfiles.current.accentColor,
          ),
        ],
      ),
    );
  }

  Widget _v2FeatureRow(IconData icon, String title, String desc, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.60),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildModernDevChip(
    IconData icon,
    String label,
    String value,
    Color color, {
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.54),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      value,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatChip(IconData icon, String value, String label) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              tokens.glowColor.withValues(alpha: 0.15),
              Colors.purpleAccent.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: tokens.glowColor.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: tokens.glowColor, size: 14),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.54),
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutUsCard() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.deepPurpleAccent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.deepPurpleAccent.withValues(alpha: 0.25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.deepPurpleAccent.withValues(alpha: 0.05),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Mission statement
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  tokens.glowColor.withValues(alpha: 0.1),
                  Colors.deepPurpleAccent.withValues(alpha: 0.08),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: tokens.glowColor.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '💕 Our Mission',
                  style: GoogleFonts.outfit(
                    color: tokens.glowColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Building the most immersive AI companion experience — '
                  'with deep emotional intelligence, proactive care, and '
                  'the soul of a true anime waifu.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Developer info
          Text(
            'DEVELOPER',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.38),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [tokens.glowColor, const Color(0xFFB44FD6)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.glowColor.withValues(alpha: 0.3),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    'S',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sujit O2',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Solo Developer & Creator',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.54),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Tech stack
          Text(
            'TECH STACK',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.38),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _techBadge('Flutter', Colors.cyanAccent),
              _techBadge('Dart', Colors.blueAccent),
              _techBadge('Firebase', Colors.amberAccent),
              _techBadge('Groq AI', Colors.greenAccent),
              _techBadge('ONNX', Colors.orangeAccent),
              _techBadge('Pollinations', Colors.purpleAccent),
              _techBadge('Cloudinary', Colors.lightBlueAccent),
            ],
          ),
          const SizedBox(height: 16),

          // Open source credits
          Text(
            'OPEN SOURCE',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.38),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Built with love using open source libraries including '
            'flutter_tts, speech_to_text, just_audio, cached_network_image, '
            'google_fonts, provider, and many more. ❤️',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.54),
              fontSize: 10,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _techBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Firefly {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  double alphaBase;
  Color color;

  _Firefly({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.alphaBase,
    required this.color,
  });
}

class _AboutFireflyLayer extends StatefulWidget {
  const _AboutFireflyLayer();

  @override
  State<_AboutFireflyLayer> createState() => _AboutFireflyLayerState();
}

class _AboutFireflyLayerState extends State<_AboutFireflyLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final List<_Firefly> _fireflies = [];
  Offset? _touchPos;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 15))
          ..addListener(_updateParticles)
          ..repeat();
  }

  void _initParticles(Size size) {
    if (_initialized) return;
    _initialized = true;
    final random = math.Random();
    const colors = [
      Colors.amberAccent,
      Colors.orangeAccent,
      Colors.deepOrangeAccent,
    ];
    for (int i = 0; i < 20; i++) {
      _fireflies.add(
        _Firefly(
          x: random.nextDouble() * size.width,
          y: random.nextDouble() * size.height,
          vx: (random.nextDouble() - 0.5) * 0.3,
          vy: -0.1 - random.nextDouble() * 0.4,
          size: 1.5 + random.nextDouble() * 2.5,
          alphaBase: 0.2 + random.nextDouble() * 0.6,
          color: colors[random.nextInt(colors.length)],
        ),
      );
    }
  }

  void _updateParticles() {
    if (_fireflies.isEmpty) return;
    final size = MediaQuery.sizeOf(context);

    for (final f in _fireflies) {
      // Normal drift
      f.x += f.vx;
      f.y += f.vy;

      // Interaction
      if (_touchPos != null) {
        final dx = f.x - _touchPos!.dx;
        final dy = f.y - _touchPos!.dy;
        final dist = math.sqrt(dx * dx + dy * dy);
        if (dist < 120) {
          final force = (120 - dist) / 120;
          f.x += (dx / dist) * force * 5.0;
          f.y += (dy / dist) * force * 5.0;
        }
      }

      // Sine wobble
      f.x += math.sin(f.y * 0.02) * 0.3;

      // Wrap around
      if (f.y < -10) f.y = size.height + 10;
      if (f.x < -10) f.x = size.width + 10;
      if (f.x > size.width + 10) f.x = -10;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _initParticles(Size(constraints.maxWidth, constraints.maxHeight));
        return GestureDetector(
          onPanUpdate: (d) => _touchPos = d.localPosition,
          onPanEnd: (_) => _touchPos = null,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (_, _) => CustomPaint(
              painter: _AboutFireflyPainter(
                t: _controller.value,
                fireflies: _fireflies,
              ),
              size: Size.infinite,
            ),
          ),
        );
      },
    );
  }
}

class _AboutFireflyPainter extends CustomPainter {
  final double t;
  final List<_Firefly> fireflies;
  const _AboutFireflyPainter({required this.t, required this.fireflies});

  @override
  void paint(Canvas canvas, Size size) {
    final glow = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
    final core = Paint()..style = PaintingStyle.fill;

    for (final f in fireflies) {
      // Twinkle effect
      final twinkle = 0.5 + 0.5 * math.sin((t * math.pi * 20) + (f.x + f.y));
      final alpha = (f.alphaBase * twinkle).clamp(0.0, 1.0);

      glow.color = f.color.withValues(alpha: alpha * 0.6);
      core.color = Colors.white.withValues(alpha: alpha);

      canvas.drawCircle(Offset(f.x, f.y), f.size * 2, glow);
      canvas.drawCircle(Offset(f.x, f.y), f.size, core);
    }
  }

  @override
  bool shouldRepaint(covariant _AboutFireflyPainter oldDelegate) => true;
}

class _AboutAnimatedItem extends StatefulWidget {
  final Widget child;
  final int index;
  const _AboutAnimatedItem({required this.child, required this.index});

  @override
  State<_AboutAnimatedItem> createState() => _AboutAnimatedItemState();
}

class _AboutAnimatedItemState extends State<_AboutAnimatedItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);

    Future.delayed(Duration(milliseconds: 80 * widget.index), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: _fade, child: widget.child);
  }
}

class _FeatureGuideDialog extends StatelessWidget {
  const _FeatureGuideDialog();

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 400,
        height: MediaQuery.sizeOf(context).height * 0.75,
        decoration: BoxDecoration(
          color: const Color(0xFF161618),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.6),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.white10)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.menu_book_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Feature Guide',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: Colors.white.withValues(alpha: 0.54),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                physics: const BouncingScrollPhysics(),
                children: [
                  _buildFeatureItem(
                    icon: Icons.timer,
                    color: Colors.redAccent,
                    title: 'Pomodoro Timer',
                    description:
                        'A focus timer that sets a system alarm for you.',
                    howTo:
                        'Tap the mic and say: "Start a 25 minute pomodoro" or "Set a focus timer for 30 minutes".',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.summarize,
                    color: Colors.blueAccent,
                    title: 'Conversation Summary',
                    description: 'Let the AI recap the chat history for you.',
                    howTo:
                        'Tap the mic and say: "Summarize our conversation" or "What were we just talking about?".',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.file_download,
                    color: Colors.greenAccent,
                    title: 'Chat Export',
                    description: 'Save your memories to a local text file.',
                    howTo:
                        'Tap the mic and say: "Export the chat history" or "Save our conversation".',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.content_paste,
                    color: Colors.orangeAccent,
                    title: 'Clipboard Assistant',
                    description: 'Have the AI read what you recently copied.',
                    howTo:
                        'Tap the mic and say: "What did I copy?" or "Read my clipboard".',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.sms,
                    color: tokens.glowColor,
                    title: 'SMS Reader',
                    description:
                        'Have the AI securely read your latest text messages.',
                    howTo:
                        'Tap the mic and say: "Read my last SMS" or "Check my texts".',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.person_pin_circle,
                    color: Colors.cyanAccent,
                    title: 'Persona Switcher',
                    description: 'Change the AI\'s personality and TTS voice.',
                    howTo:
                        'Open Settings -> AI PERSONA -> Select Personality. Choose Zero Two, Rem, Celty, Mikasa, or Custom.',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.lock,
                    color: Colors.purpleAccent,
                    title: 'Secret Notes',
                    description:
                        'A private vault where you can securely store personal information the AI can remember.',
                    howTo:
                        'Open Settings -> APPS & TOOLS -> Secret Notes (or say "Open my notes").',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.casino,
                    color: Colors.amberAccent,
                    title: 'Gacha Minigame',
                    description:
                        'A fun minigame to get random iconic anime quotes.',
                    howTo:
                        'Open Settings -> APPS & TOOLS -> Gacha Quotes (Or say "Roll a quote").',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.mood,
                    color: Colors.tealAccent,
                    title: 'Mood Tracker',
                    description: 'Keep a daily journal of your emotions.',
                    howTo:
                        'Open Settings → APPS & TOOLS → Mood Tracker (Or say "Track my mood").',
                  ),
                  const SizedBox(height: 20),

                  // ── NEW FEATURES ──────────────────────────────────────────
                  _buildFeatureItem(
                    icon: Icons.music_note_rounded,
                    color: Colors.purpleAccent,
                    title: '🎵 Music Player',
                    description:
                        'Full in-app music player with animated vinyl disc, album art, seek bar, and song queue — plays local music from your device.',
                    howTo:
                        'Say "Play music" or "Play [song name]". Or open via Settings → APPS & TOOLS → Music Player. The mini-player bar appears above chat input while music is playing.',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.alarm_rounded,
                    color: Colors.orangeAccent,
                    title: '⏰ Waifu Wake-Up Alarm',
                    description:
                        'Set device alarms by voice. When it fires, Zero Two wakes you up and reads the weather.',
                    howTo:
                        'Say "Wake me up at 7 AM" or "Set an alarm for 6:30". Fires even when app is closed.',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.contacts_rounded,
                    color: Colors.greenAccent,
                    title: '📞 Contacts Lookup',
                    description:
                        'Ask Zero Two about anyone in your contacts — she looks them up instantly.',
                    howTo:
                        'Say "Who is John?" or "Find contact for Priya". Requires Contacts permission.',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.auto_fix_high_rounded,
                    color: Colors.cyanAccent,
                    title: '🖼️ AI Drawing',
                    description:
                        'Zero Two generates images for you on demand using Pollinations.ai — no API key needed!',
                    howTo:
                        'Say "Draw me a cat", "Generate an anime girl", or "Draw [anything]". The image appears in-chat.',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.games_rounded,
                    color: Colors.amberAccent,
                    title: '🎮 Mini-Games',
                    description:
                        'Play Rock-Paper-Scissors, Tic-Tac-Toe, or Anime Trivia — all directly in the chat!',
                    howTo:
                        'RPS: Say "Rock", "Paper", or "Scissors"\nTic-Tac-Toe: Say "tic tac toe" then a number 1–9\nTrivia: Say "trivia" to get a question',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.fingerprint_rounded,
                    color: Colors.redAccent,
                    title: '🔒 App Lock',
                    description:
                        'Secure the app with your phone fingerprint or PIN so only you can open it.',
                    howTo:
                        'Open Settings → SECURITY → App Lock → Enable Biometric Lock.',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.cloud_sync_rounded,
                    color: Colors.blueAccent,
                    title: '☁️ Google Drive Backup',
                    description:
                        'Save your chat memories, secret notes, and settings to Google Drive automatically.',
                    howTo:
                        'Open Settings → BACKUP → Cloud Sync → tap "Backup". Setup: create OAuth credentials at console.cloud.google.com, download google-services.json to android/app/.',
                  ),
                  const SizedBox(height: 20),
                  _buildFeatureItem(
                    icon: Icons.search_rounded,
                    color: Colors.white.withValues(alpha: 0.7),
                    title: '🔎 Chat Search',
                    description:
                        'Find any old message in the chat history instantly with a live search bar.',
                    howTo:
                        'Tap the 🔍 SEARCH chip in the chat header. Type any keyword to filter messages in real-time.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureItem({
    required IconData icon,
    required Color color,
    required String title,
    required String description,
    required String howTo,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(color: color.withValues(alpha: 0.4)),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.outfit(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          description,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 13,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.mic,
                color: Colors.white.withValues(alpha: 0.54),
                size: 16,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  howTo,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
