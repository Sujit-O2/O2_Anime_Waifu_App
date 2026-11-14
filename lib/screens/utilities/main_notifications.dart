import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/widgets/optimized_image.dart';
import 'dart:convert';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/models/waifu_profile.dart';

import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:anime_waifu/utils/full_bleed_image_resolution.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter/services.dart';

/// Notifications page extracted from `part of main.dart` (#306).
///
/// Standalone widget — reads history via [ChatProvider] instead of
/// accessing `_ChatHomePageState` privates.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage>
    with SingleTickerProviderStateMixin {
  /// AQ68: drives the header's [FadeTransition]. A one-shot 0 -> 1 reveal on
  /// first build replaces a permanently-animated `Opacity` widget, which forced
  /// a repaint of the full-bleed header image on every scroll frame.
  late final AnimationController _headerFadeCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final Animation<double> _headerFade = CurvedAnimation(
    parent: _headerFadeCtrl,
    curve: Curves.easeOut,
  );

  @override
  void initState() {
    super.initState();
    // Deferred so the first frame shows the list immediately.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _headerFadeCtrl.forward();
    });
  }

  @override
  void dispose() {
    _headerFadeCtrl.dispose();
    super.dispose();
  }

  List<Map<String, String>> get _notifHistory =>
      context.read<ChatProvider>().notifHistory;

  Future<void> _clearNotifHistory() async {
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A0A2E),
        title: Text(
          'Clear Notifications?' /* TODO(i18n): extract string */,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
        ),
        content: const Text(
          'This will clear all notification history.' /* TODO(i18n): extract string */,
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel' /* TODO(i18n): extract string */,
              style: TextStyle(color: Colors.white54),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Clear' /* TODO(i18n): extract string */,
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;
    setState(() => _notifHistory.clear());
    final prefs = PrefsCache.instance;
    await prefs.remove('notif_history');
  }

  Future<void> _removeNotifAt(int index) async {
    if (!mounted) return;
    setState(() => _notifHistory.removeAt(index));
    final prefs = PrefsCache.instance;
    final items = _notifHistory.map((e) => jsonEncode(e)).toList();
    await prefs.setStringList('notif_history', items);
  }

  @override
  Widget build(BuildContext context) {
    return _buildNotificationsPage();
  }

  // ── Page: Notification History ────────────────────────────────────────────
  Widget _buildNotificationsPage() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Stack(
      children: [
        Positioned.fill(
          // AQ68: FadeTransition composites on the GPU during scroll, whereas
          // Opacity re-rasterises the layer on every frame it changes.
          // Decorative backdrop — skipped by screen readers.
          child: ExcludeSemantics(
            child: FadeTransition(
              opacity: _headerFade,
              child: Image.asset(
                WaifuProfiles.current.notificationGif,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.low,
                // AQ64: full-bleed header — cap the decode at one screen width.
                cacheWidth: ImageDecodeBudget.widthFor(
                  MediaQuery.sizeOf(context).width,
                  devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
                ),
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xC9090711),
                  Color(0xA60C0814),
                  Color(0xF20A0710),
                ],
                stops: [0, 0.45, 1],
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Column(
            children: [
              SizedBox(height: MediaQuery.paddingOf(context).top + 58),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 16, 12),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: tokens.glowColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: tokens.glowColor.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Icon(
                          Icons.notifications_active_rounded,
                          color: tokens.glowColor,
                          size: 21,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your notifications',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Little moments saved for you',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.58),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Semantics(
                      label: 'Play Zero Two videos',
                      button: true,
                      child: IconButton(
                        icon: Icon(
                          Icons.play_circle_outline,
                          color: tokens.glowColor,
                          size: 21,
                        ),
                        tooltip: 'Play ${WaifuProfiles.current.name} videos',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => Scaffold(
                            backgroundColor: Colors.black,
                            appBar: AppBar(
                              backgroundColor: Colors.black,
                              title: Text(
                                '${WaifuProfiles.current.name} Episodes' /* TODO(i18n): extract string */,
                                style: const TextStyle(color: Colors.white),
                              ),
                              iconTheme: const IconThemeData(
                                color: Colors.white,
                              ),
                            ),
                            body: _buildComingSoonPage(),
                          ),
                        ),
                      ),
                    ),
                    ),
                    if (_notifHistory.isNotEmpty)
                      Semantics(
                        label: 'Clear all notifications',
                        button: true,
                        child: IconButton(
                          tooltip: 'Clear all notifications',
                          icon: const Icon(
                            Icons.delete_sweep_outlined,
                            color: Colors.white70,
                            size: 20,
                          ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => unawaited(_clearNotifHistory()),
                      ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                child: _buildNotificationsHero(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    _notifStatChip(
                      Icons.notifications_rounded,
                      '${_notifHistory.length}',
                      'Total',
                      tokens.glowColor,
                    ),
                    const SizedBox(width: 8),
                    _notifStatChip(
                      Icons.today_rounded,
                      '${_notifHistory.where((m) {
                        try {
                          final ts = m['ts'] ?? '';
                          final d = DateTime.parse(ts);
                          final now = DateTime.now();
                          return d.year == now.year && d.month == now.month && d.day == now.day;
                        } catch (e) {
                          if (kDebugMode) AppLogger.debug('Auto', '[Notifications] Date parse failed: $e');
                          return false;
                        }
                      }).length}',
                      'Today',
                      Colors.cyanAccent,
                    ),
                    const SizedBox(width: 8),
                    _notifStatChip(
                      Icons.favorite_rounded,
                      '${_notifHistory.length}',
                      'Saved',
                      Colors.pinkAccent,
                    ),
                  ],
                ),
              ),

              Expanded(
                child: _notifHistory.isEmpty
                    ? Semantics(
                        // A11Y-002: announce the async history state, whether
                        // it happens on first open or after clearing all.
                        liveRegion: true,
                        label: 'No notifications yet',
                        excludeSemantics: true,
                        child: Center(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 18),
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.055),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ExcludeSemantics(
                                  child: ClipOval(
                                    child: Image.asset(
                                      WaifuProfiles.current.avatar,
                                      width: 62,
                                      height: 62,
                                      fit: BoxFit.cover,
                                      // AQ64: avatar renders at 72pt.
                                      cacheWidth: ImageDecodeBudget.tile(
                                        72,
                                        MediaQuery.devicePixelRatioOf(context),
                                      ),
                                      cacheHeight: ImageDecodeBudget.tile(
                                        72,
                                        MediaQuery.devicePixelRatioOf(context),
                                      ),
                                      errorBuilder: (_, _, _) =>
                                          const SizedBox.shrink(),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const SizedBox(height: 14),
                                Icon(
                                  Icons.notifications_none_rounded,
                                  color: tokens.glowColor,
                                  size: 32,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Nothing new yet',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Your saved check-ins will show up here.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white60,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        addRepaintBoundaries: true,
                        cacheExtent: 600,
                        itemCount: _notifHistory.length,
                        itemBuilder: (ctx, i) {
                          final item = _notifHistory[i];
                          final msg = item['msg'] ?? '';
                          final ts = item['ts'] ?? '';
                          DateTime? time;
                          try {
                            time = ts.isNotEmpty ? DateTime.parse(ts) : null;
                          } catch (e) {
                            if (kDebugMode)
                              AppLogger.debug(
                                'Auto',
                                '[Notifications] Date parse failed: $e',
                              );
                          }
                          return Dismissible(
                            key: ValueKey(ts),
                            direction: DismissDirection.endToStart,
                            background: ExcludeSemantics(
                              child: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ),
                            onDismissed: (_) => _removeNotifAt(i),
                            child: Semantics(
                              // A11Y: the row reads as one sentence and the
                              // swipe/motion action is mirrored for swipe
                              // gestures driven by assistive technology.
                              label: '${WaifuProfiles.current.name}: $msg',
                              hint: 'Swipe left to remove',
                              excludeSemantics: true,
                              customSemanticsActions:
                                  <CustomSemanticsAction, VoidCallback>{
                                    const CustomSemanticsAction(
                                      label: 'Delete notification',
                                    ): () =>
                                        _removeNotifAt(i),
                                  },
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(
                                  color: const Color(0xD916111F),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: tokens.glowColor.withValues(
                                      alpha: 0.18,
                                    ),
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 16,
                                      offset: Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.auto_awesome_rounded,
                                          color: tokens.glowColor,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          WaifuProfiles.current.name,
                                          style: GoogleFonts.outfit(
                                            color: tokens.glowColor,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const Spacer(),
                                        if (time != null)
                                          Text(
                                            _formatNotificationTime(time),
                                            style: GoogleFonts.outfit(
                                              color: Colors.white.withValues(
                                                alpha: 0.38,
                                              ),
                                              fontSize: 10,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      msg,
                                      style: GoogleFonts.outfit(
                                        color: Colors.white.withValues(
                                          alpha: 0.9,
                                        ),
                                        fontSize: 13.5,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatNotificationTime(DateTime time) {
    final now = DateTime.now();
    final local = time.toLocal();
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      return 'Today · ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    }
    return '${local.day}/${local.month} · ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  Widget _notifStatChip(
    IconData icon,
    String count,
    String label,
    Color color,
  ) {
    return Semantics(
      // Counts are announced as one sentence, e.g. "Total notifications, 3".
      excludeSemantics: true,
      label: label == 'Today' ? 'Saved today' : '$label notifications',
      value: count,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.30)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(child: Icon(icon, color: color, size: 12)),
            const SizedBox(width: 4),
            Text(
              count,
              style: GoogleFonts.outfit(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 3),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: color.withValues(alpha: 0.7),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationsHero() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 136,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: Image.asset(
                WaifuProfiles.current.notificationGif,
                cacheWidth: 300,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.low,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0x99100914),
                    Color(0x22100914),
                    Color(0xBB100914),
                  ],
                ),
              ),
              child: SizedBox.expand(),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'A little note from ${WaifuProfiles.current.name}',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Saved check-ins, messages and moments',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Page: Coming Soon ─────────────────────────────────────────────────────
  Widget _buildComingSoonPage() {
    final episodes = _buildZeroTwoEpisodes();
    return _ZeroTwoEpisodesPlayer(
      episodes: episodes,
      cloudName: _resolveCloudinaryCloudName(),
      prefix: _resolveCloudinaryPrefix(),
      usingExplicitIds: _resolveCloudinaryVideoIds().isNotEmpty,
      cloudinaryApiKey: _resolveCloudinaryApiKey(),
      cloudinaryApiSecret: _resolveCloudinaryApiSecret(),
      cloudinaryFolder: _resolveCloudinaryVideoFolder(),
    );
  }

  String _resolveCloudinaryCloudName() {
    final fromEnv =
        ((const bool.hasEnvironment('CLOUDINARY_CLOUD_NAME')
                    ? const String.fromEnvironment('CLOUDINARY_CLOUD_NAME')
                    : null) ??
                '')
            .trim();
    if (fromEnv.isNotEmpty) return fromEnv;
    return 'dqj7dm5h2';
  }

  String _resolveCloudinaryPrefix() {
    final fromEnv =
        ((const bool.hasEnvironment('CLOUDINARY_VIDEO_PREFIX')
                    ? const String.fromEnvironment('CLOUDINARY_VIDEO_PREFIX')
                    : null) ??
                '')
            .trim();
    if (fromEnv.isNotEmpty) return fromEnv;
    return 'zero_two/episode_';
  }

  String _resolveCloudinaryApiKey() {
    final fromEnv =
        ((const bool.hasEnvironment('CLOUDINARY_API_KEY')
                    ? const String.fromEnvironment('CLOUDINARY_API_KEY')
                    : null) ??
                '')
            .trim();
    if (fromEnv.isNotEmpty) return fromEnv;
    return '';
  }

  String _resolveCloudinaryApiSecret() {
    final fromEnv =
        ((const bool.hasEnvironment('CLOUDINARY_API_SECRET')
                    ? const String.fromEnvironment('CLOUDINARY_API_SECRET')
                    : null) ??
                '')
            .trim();
    if (fromEnv.isNotEmpty) return fromEnv;
    return '';
  }

  String _resolveCloudinaryVideoFolder() {
    final envFolder =
        ((const bool.hasEnvironment('CLOUDINARY_VIDEO_FOLDER')
                    ? const String.fromEnvironment('CLOUDINARY_VIDEO_FOLDER')
                    : null) ??
                (const bool.hasEnvironment('CLOUDINARY_FOLDER')
                    ? const String.fromEnvironment('CLOUDINARY_FOLDER')
                    : null) ??
                '')
            .trim();
    if (envFolder.isNotEmpty) {
      return envFolder.endsWith('/') ? envFolder : '$envFolder/';
    }
    return 'darlingeps/o2/';
  }

  List<_EpisodeVideoItem> _buildZeroTwoEpisodes() {
    final cloudName = _resolveCloudinaryCloudName();
    final prefix = _resolveCloudinaryPrefix();
    final explicitUrls = _resolveCloudinaryVideoUrls();
    if (explicitUrls.isNotEmpty) {
      final items = <_EpisodeVideoItem>[];
      for (int i = 0; i < explicitUrls.length; i++) {
        final url = explicitUrls[i];
        items.add(
          _EpisodeVideoItem(
            title: 'Episode ${(i + 1).toString().padLeft(2, '0')}',
            publicId: 'direct_url_${i + 1}',
            urls: [url],
          ),
        );
      }
      return items;
    }

    final explicitIds = _resolveCloudinaryVideoIds();
    if (explicitIds.isNotEmpty) {
      return _buildEpisodesFromPublicIds(
        cloudName: cloudName,
        publicIds: explicitIds,
      );
    }

    final items = <_EpisodeVideoItem>[];
    for (int i = 1; i <= 24; i++) {
      final num = i.toString().padLeft(2, '0');
      final publicId = '$prefix$num';
      items.add(
        _EpisodeVideoItem(
          title: 'Episode $num',
          publicId: publicId,
          urls: _buildCloudinaryCandidateUrls(
            cloudName: cloudName,
            publicId: publicId,
          ),
        ),
      );
    }
    return items;
  }

  List<_EpisodeVideoItem> _buildEpisodesFromPublicIds({
    required String cloudName,
    required List<String> publicIds,
  }) {
    final items = <_EpisodeVideoItem>[];
    for (int i = 0; i < publicIds.length; i++) {
      final publicId = publicIds[i];
      final episode = _extractEpisodeNumberFromId(publicId);
      final part = _extractPartNumberFromId(publicId);
      final baseTitle = episode != null
          ? 'Episode ${episode.toString().padLeft(2, '0')}'
          : 'Episode ${(i + 1).toString().padLeft(2, '0')}';
      final title = part != null ? '$baseTitle - Part $part' : baseTitle;
      items.add(
        _EpisodeVideoItem(
          title: title,
          publicId: publicId,
          urls: _buildCloudinaryCandidateUrls(
            cloudName: cloudName,
            publicId: publicId,
          ),
        ),
      );
    }
    return items;
  }

  int? _extractEpisodeNumberFromId(String publicId) {
    final match =
        RegExp(
          r'[_-]E(\d{1,2})(?:[_-]|$)',
          caseSensitive: false,
        ).firstMatch(publicId) ??
        RegExp(
          r'episode[_-]?(\d{1,2})',
          caseSensitive: false,
        ).firstMatch(publicId);
    if (match == null) return null;
    return int.tryParse(match.group(1) ?? '');
  }

  int? _extractPartNumberFromId(String publicId) {
    final patterns = <RegExp>[
      RegExp(
        r'[_\-\s]part[_\-\s]?(\d{1,2})(?:[_\-\s]|$)',
        caseSensitive: false,
      ),
      RegExp(r'[_\-\s]pt[_\-\s]?(\d{1,2})(?:[_\-\s]|$)', caseSensitive: false),
      RegExp(r'[_\-\s]p(\d{1,2})(?:[_\-\s]|$)', caseSensitive: false),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(publicId);
      if (match != null) {
        final value = int.tryParse(match.group(1) ?? '');
        if (value != null && value > 0) return value;
      }
    }
    return null;
  }

  List<String> _buildCloudinaryCandidateUrls({
    required String cloudName,
    required String publicId,
  }) {
    final encodedPublicId = publicId
        .split('/')
        .map(Uri.encodeComponent)
        .join('/');
    return [
      'https://res.cloudinary.com/$cloudName/video/upload/f_mp4,q_auto/$encodedPublicId.mp4',
      'https://res.cloudinary.com/$cloudName/video/upload/f_mp4,q_auto/$encodedPublicId',
      'https://res.cloudinary.com/$cloudName/video/upload/$encodedPublicId',
      'https://res.cloudinary.com/$cloudName/video/upload/$encodedPublicId.mkv',
    ];
  }

  List<String> _resolveCloudinaryVideoIds() {
    final raw =
        ((const bool.hasEnvironment('CLOUDINARY_VIDEO_PUBLIC_IDS')
                    ? const String.fromEnvironment(
                        'CLOUDINARY_VIDEO_PUBLIC_IDS',
                      )
                    : null) ??
                '')
            .trim();
    if (raw.isEmpty) return const [];
    return raw
        .split(RegExp(r'[\n,]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  List<String> _resolveCloudinaryVideoUrls() {
    final raw =
        ((const bool.hasEnvironment('CLOUDINARY_VIDEO_URLS')
                    ? const String.fromEnvironment('CLOUDINARY_VIDEO_URLS')
                    : null) ??
                '')
            .trim();
    if (raw.isEmpty) return const [];
    return raw
        .split(RegExp(r'[\n,]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
}

class _EpisodeVideoItem {
  final String title;
  final String publicId;
  final List<String> urls;

  const _EpisodeVideoItem({
    required this.title,
    required this.publicId,
    required this.urls,
  });
}

class _ZeroTwoEpisodesPlayer extends StatefulWidget {
  final List<_EpisodeVideoItem> episodes;
  final String cloudName;
  final String prefix;
  final bool usingExplicitIds;
  final String cloudinaryApiKey;
  final String cloudinaryApiSecret;
  final String cloudinaryFolder;

  const _ZeroTwoEpisodesPlayer({
    required this.episodes,
    required this.cloudName,
    required this.prefix,
    required this.usingExplicitIds,
    required this.cloudinaryApiKey,
    required this.cloudinaryApiSecret,
    required this.cloudinaryFolder,
  });

  @override
  State<_ZeroTwoEpisodesPlayer> createState() => _ZeroTwoEpisodesPlayerState();
}

class _ZeroTwoEpisodesPlayerState extends State<_ZeroTwoEpisodesPlayer>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  VoidCallback? _controllerListener;
  List<_EpisodeVideoItem> _episodes = const [];
  int _selectedIndex = 0;
  bool _episodesLoading = true;
  String _sourceLabel = '';
  bool _loading = false;
  String? _error;
  String? _activeVideoUrl;
  bool _endHandled = false;
  bool _autoAdvancing = false;
  int _loadGeneration = 0;

  bool _wasPlayingBeforePause = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _episodes = List<_EpisodeVideoItem>.from(widget.episodes);
    _sourceLabel = widget.usingExplicitIds
        ? 'CLOUDINARY_VIDEO_PUBLIC_IDS'
        : 'Prefix: ${widget.prefix}';
    unawaited(_prepareEpisodeSource());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _detachController(disposeController: true);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      // App went to background — pause video to save bandwidth
      _wasPlayingBeforePause = controller.value.isPlaying;
      controller.pause();
    } else if (state == AppLifecycleState.resumed) {
      // App came back — resume if it was playing before
      if (_wasPlayingBeforePause) {
        controller.play();
      }
    }
  }

  void _attachController(VideoPlayerController controller) {
    _detachController(disposeController: false);
    _controller = controller;
    _controllerListener = () {
      if (!mounted) return;
      _handleControllerTick();
      setState(() {});
    };
    controller.addListener(_controllerListener!);
  }

  void _detachController({required bool disposeController}) {
    final existing = _controller;
    final listener = _controllerListener;
    if (existing != null && listener != null) {
      existing.removeListener(listener);
    }
    _controllerListener = null;
    _controller = null;
    if (disposeController && existing != null) {
      unawaited(existing.dispose());
    }
  }

  bool _isAtEnd(VideoPlayerController controller) {
    if (!controller.value.isInitialized) return false;
    final duration = controller.value.duration;
    if (duration <= Duration.zero) return false;
    return controller.value.position >=
        duration - const Duration(milliseconds: 300);
  }

  int? _extractSeasonNumber(String publicId) {
    final match = RegExp(
      r'[_-]S(\d{1,2})[_-]',
      caseSensitive: false,
    ).firstMatch(publicId);
    return match == null ? null : int.tryParse(match.group(1) ?? '');
  }

  int? _extractPartNumber(String publicId) {
    final patterns = <RegExp>[
      RegExp(
        r'[_\-\s]part[_\-\s]?(\d{1,2})(?:[_\-\s]|$)',
        caseSensitive: false,
      ),
      RegExp(r'[_\-\s]pt[_\-\s]?(\d{1,2})(?:[_\-\s]|$)', caseSensitive: false),
      RegExp(r'[_\-\s]p(\d{1,2})(?:[_\-\s]|$)', caseSensitive: false),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(publicId);
      if (match != null) {
        final value = int.tryParse(match.group(1) ?? '');
        if (value != null && value > 0) return value;
      }
    }
    return null;
  }

  String _buildDisplayTitle({
    required String publicId,
    required int fallbackIndex,
  }) {
    final season = _extractSeasonNumber(publicId);
    final episode = _extractEpisodeNumber(publicId);
    final part = _extractPartNumber(publicId);

    final base = (episode != null)
        ? 'Episode ${episode.toString().padLeft(2, '0')}'
        : 'Episode ${fallbackIndex.toString().padLeft(2, '0')}';
    final seasonPrefix = (season != null && season > 0)
        ? 'S${season.toString().padLeft(2, '0')} '
        : '';
    final partSuffix = (part != null) ? ' - Part $part' : '';
    return '$seasonPrefix$base$partSuffix'.trim();
  }

  void _handleControllerTick() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (_loading || _episodesLoading) return;

    if (!_isAtEnd(controller)) {
      _endHandled = false;
      return;
    }

    if (_endHandled || _autoAdvancing) return;
    _endHandled = true;
    unawaited(_playNextEpisode(autoTriggered: true));
  }

  String _fmtTime(Duration value) {
    final safe = value < Duration.zero ? Duration.zero : value;
    final h = safe.inHours;
    final m = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final s = (safe.inSeconds % 60).toString().padLeft(2, '0');
    if (h > 0) {
      return '$h:$m:$s';
    }
    return '${safe.inMinutes.toString().padLeft(2, '0')}:$s';
  }

  Duration _safePosition(VideoPlayerController controller) {
    final p = controller.value.position;
    final d = controller.value.duration;
    if (d > Duration.zero && p > d) return d;
    if (p < Duration.zero) return Duration.zero;
    return p;
  }

  Future<void> _seekBy(Duration offset) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final duration = controller.value.duration;
    var target = controller.value.position + offset;
    if (target < Duration.zero) target = Duration.zero;
    if (duration > Duration.zero && target > duration) target = duration;
    await controller.seekTo(target);
  }

  Future<void> _togglePlayPause() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (_isAtEnd(controller)) {
      await controller.seekTo(Duration.zero);
      await controller.play();
      return;
    }
    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      await controller.play();
    }
  }

  Future<void> _prepareEpisodeSource() async {
    List<_EpisodeVideoItem> resolved = _episodes;
    var sourceLabel = _sourceLabel;
    String? sourceError;

    final canUseAdminApi =
        widget.cloudinaryApiKey.isNotEmpty &&
        widget.cloudinaryApiSecret.isNotEmpty;
    if (canUseAdminApi) {
      try {
        final fromAdmin = await _loadEpisodesFromCloudinaryAdmin();
        if (fromAdmin.isNotEmpty) {
          resolved = fromAdmin;
          sourceLabel = 'Cloudinary Admin (${widget.cloudinaryFolder})';
        } else {
          sourceError =
              'Cloudinary folder is empty: ${widget.cloudinaryFolder}';
        }
      } catch (e) {
        sourceError = 'Cloudinary API error: $e';
      }
    }

    if (!mounted) return;
    setState(() {
      _episodes = resolved;
      _sourceLabel = sourceLabel;
      _episodesLoading = false;
      _error = sourceError;
      _selectedIndex = 0;
    });

    if (_episodes.isNotEmpty) {
      await _loadEpisode(0);
    }
  }

  Future<List<_EpisodeVideoItem>> _loadEpisodesFromCloudinaryAdmin() async {
    final auth = base64Encode(
      utf8.encode('${widget.cloudinaryApiKey}:${widget.cloudinaryApiSecret}'),
    );
    final headers = <String, String>{
      'Authorization': 'Basic $auth',
      'Content-Type': 'application/json',
    };
    final resources = <Map<String, dynamic>>[];
    final normalizedFolder = widget.cloudinaryFolder
        .replaceAll('\\', '/')
        .replaceAll(RegExp(r'^/+|/+$'), '');

    // ── Strategy 1: Search API (folder: expression) ─────────────────────
    // Cloudinary's "asset_folder" (the UI folder like "o2") is NOT the same
    // as a public_id prefix. The Search API's folder: expression correctly
    // matches the asset_folder, which is what we need.
    String? nextCursor;
    do {
      final bodyMap = <String, dynamic>{
        'expression': normalizedFolder.isNotEmpty
            ? 'folder:$normalizedFolder AND resource_type:video'
            : 'resource_type:video',
        'max_results': 100,
        'sort_by': [
          {'public_id': 'asc'},
        ],
        if (nextCursor != null && nextCursor.isNotEmpty)
          'next_cursor': nextCursor,
      };
      final uri = Uri.https(
        'api.cloudinary.com',
        '/v1_1/${widget.cloudName}/resources/search',
      );
      final response = await secureHttpClient
          .post(uri, headers: headers, body: jsonEncode(bodyMap))
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          'Cloudinary Search HTTP ${response.statusCode}: ${response.body}',
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) break;

      final page = decoded['resources'];
      if (page is List) {
        for (final item in page) {
          if (item is Map<String, dynamic>) {
            resources.add(item);
          }
        }
      }
      nextCursor = (decoded['next_cursor'] as String?)?.trim();
    } while (nextCursor != null &&
        nextCursor.isNotEmpty &&
        resources.length < 500);

    // ── Strategy 2: Fallback to Admin API without prefix ────────────────
    if (resources.isEmpty) {
      final fallbackHeaders = <String, String>{'Authorization': 'Basic $auth'};
      String? fbCursor;
      do {
        final queryParams = <String, String>{
          'max_results': '100',
          'resource_type': 'video',
          if (fbCursor != null && fbCursor.isNotEmpty) 'next_cursor': fbCursor,
        };
        final uri = Uri.https(
          'api.cloudinary.com',
          '/v1_1/${widget.cloudName}/resources/video/upload',
          queryParams,
        );
        final response = await secureHttpClient
            .get(uri, headers: fallbackHeaders)
            .timeout(const Duration(seconds: 15));
        if (response.statusCode < 200 || response.statusCode >= 300) break;
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) break;
        final page = decoded['resources'];
        if (page is List) {
          for (final item in page) {
            if (item is Map<String, dynamic>) resources.add(item);
          }
        }
        fbCursor = (decoded['next_cursor'] as String?)?.trim();
      } while (fbCursor != null &&
          fbCursor.isNotEmpty &&
          resources.length < 500);
    }

    final episodes = <_EpisodeVideoItem>[];
    for (final resource in resources) {
      final publicId = (resource['public_id'] ?? '').toString().trim();
      if (publicId.isEmpty) continue;

      final resourceType = (resource['resource_type'] ?? '').toString();
      if (resourceType.isNotEmpty && resourceType != 'video') continue;

      final secureUrl = (resource['secure_url'] ?? '').toString().trim();
      final title = _buildDisplayTitle(
        publicId: publicId,
        fallbackIndex: episodes.length + 1,
      );
      final urls = <String>[];
      // secure_url from Cloudinary response is the most reliable — use it first
      if (secureUrl.isNotEmpty) {
        urls.add(secureUrl);
      }
      urls.addAll(
        _buildCloudinaryCandidateUrls(
          cloudName: widget.cloudName,
          publicId: publicId,
        ),
      );
      episodes.add(
        _EpisodeVideoItem(title: title, publicId: publicId, urls: urls),
      );
    }

    episodes.sort((a, b) {
      final aSeason = _extractSeasonNumber(a.publicId) ?? 1;
      final bSeason = _extractSeasonNumber(b.publicId) ?? 1;
      if (aSeason != bSeason) return aSeason.compareTo(bSeason);

      final aNum = _extractEpisodeNumber(a.publicId) ?? 9999;
      final bNum = _extractEpisodeNumber(b.publicId) ?? 9999;
      if (aNum != bNum) return aNum.compareTo(bNum);

      final aPart = _extractPartNumber(a.publicId) ?? 0;
      final bPart = _extractPartNumber(b.publicId) ?? 0;
      if (aPart != bPart) return aPart.compareTo(bPart);

      return a.publicId.compareTo(b.publicId);
    });
    return episodes;
  }

  int? _extractEpisodeNumber(String publicId) {
    final match =
        RegExp(
          r'[_-]E(\d{1,2})(?:[_-]|$)',
          caseSensitive: false,
        ).firstMatch(publicId) ??
        RegExp(
          r'episode[_-]?(\d{1,2})',
          caseSensitive: false,
        ).firstMatch(publicId);
    if (match == null) return null;
    return int.tryParse(match.group(1) ?? '');
  }

  List<String> _buildCloudinaryCandidateUrls({
    required String cloudName,
    required String publicId,
  }) {
    final encodedPublicId = publicId
        .split('/')
        .map(Uri.encodeComponent)
        .join('/');
    return [
      'https://res.cloudinary.com/$cloudName/video/upload/f_mp4,q_auto/$encodedPublicId.mp4',
      'https://res.cloudinary.com/$cloudName/video/upload/f_mp4,q_auto/$encodedPublicId',
      'https://res.cloudinary.com/$cloudName/video/upload/$encodedPublicId',
      'https://res.cloudinary.com/$cloudName/video/upload/$encodedPublicId.mkv',
    ];
  }

  Future<void> _loadEpisode(int index, {bool autoplay = true}) async {
    if (index < 0 || index >= _episodes.length) return;
    final generation = ++_loadGeneration;

    setState(() {
      _selectedIndex = index;
      _loading = true;
      _error = null;
    });

    final previous = _controller;
    _detachController(disposeController: false);
    _activeVideoUrl = null;
    await previous?.dispose();

    final item = _episodes[index];
    VideoPlayerController? workingController;
    String? workingUrl;
    for (final url in item.urls) {
      final c = VideoPlayerController.networkUrl(Uri.parse(url));
      try {
        await c.initialize();
        workingController = c;
        workingUrl = url;
        break;
      } catch (_) {
        await c.dispose();
      }
    }
    if (!mounted || generation != _loadGeneration) {
      await workingController?.dispose();
      return;
    }
    if (workingController == null) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error =
            'Could not load ${item.title}. Check Cloudinary IDs or folder access.';
      });
      return;
    }

    await workingController.setVolume(1.0);
    await workingController.setLooping(false);
    if (autoplay) {
      await workingController.play();
    } else {
      await workingController.pause();
    }
    _endHandled = false;
    _attachController(workingController);
    if (!mounted) return;
    setState(() {
      _activeVideoUrl = workingUrl;
      _loading = false;
    });
  }

  Future<void> _playPreviousEpisode() async {
    final prev = _selectedIndex - 1;
    if (prev < 0) return;
    await _loadEpisode(prev, autoplay: true);
  }

  Future<void> _playNextEpisode({bool autoTriggered = false}) async {
    if (_episodes.isEmpty) return;
    final next = _selectedIndex + 1;
    if (next >= _episodes.length) return;

    if (autoTriggered) {
      if (_autoAdvancing) return;
      _autoAdvancing = true;
    }
    try {
      await _loadEpisode(next, autoplay: true);
    } finally {
      if (autoTriggered) {
        _autoAdvancing = false;
      }
    }
  }

  Future<void> _openLandscapePlayer() async {
    if (_selectedIndex < 0 || _selectedIndex >= _episodes.length) return;
    final navigator = Navigator.of(context);
    final item = _episodes[_selectedIndex];
    final controller = _controller;
    final activeUrl =
        _activeVideoUrl ?? (item.urls.isNotEmpty ? item.urls.first : null);
    if (activeUrl == null || activeUrl.isEmpty) return;

    final startAt = (controller != null && controller.value.isInitialized)
        ? controller.value.position
        : Duration.zero;
    final wasPlaying = controller?.value.isPlaying ?? true;
    await controller?.pause();

    Future<void> openFullscreen(int index, Duration startPosition) async {
      if (index < 0 || index >= _episodes.length) return;
      final currentItem = _episodes[index];
      final u = currentItem.urls.isNotEmpty ? currentItem.urls.first : null;
      if (u == null || u.isEmpty) return;

      // Use push (not pushReplacement) so the returned position
      // is correctly received by the awaiting parent context.
      final returnedPosition = await navigator.push<Duration>(
        MaterialPageRoute(
          builder: (_) => _LandscapeEpisodePlayerPage(
            title: currentItem.title,
            videoUrl: u,
            startAt: startPosition,
            onNext: index < _episodes.length - 1
                ? () {
                    openFullscreen(index + 1, Duration.zero);
                  }
                : null,
            onPrevious: index > 0
                ? () {
                    openFullscreen(index - 1, Duration.zero);
                  }
                : null,
          ),
        ),
      );

      if (!mounted ||
          _controller == null ||
          !_controller!.value.isInitialized) {
        return;
      }
      if (returnedPosition != null) {
        await _controller!.seekTo(returnedPosition);
      }
      if (wasPlaying) {
        await _controller!.play();
      }
      if (!mounted) return;
      setState(() {});
    }

    final returnedPosition = await navigator.push<Duration>(
      MaterialPageRoute(
        builder: (_) => _LandscapeEpisodePlayerPage(
          title: item.title,
          videoUrl: activeUrl,
          startAt: startAt,
          onNext: _selectedIndex < _episodes.length - 1
              ? () {
                  _loadEpisode(_selectedIndex + 1, autoplay: true);
                  openFullscreen(_selectedIndex + 1, Duration.zero);
                }
              : null,
          onPrevious: _selectedIndex > 0
              ? () {
                  _loadEpisode(_selectedIndex - 1, autoplay: true);
                  openFullscreen(_selectedIndex - 1, Duration.zero);
                }
              : null,
        ),
      ),
    );

    if (!mounted || controller == null || !controller.value.isInitialized) {
      return;
    }
    if (returnedPosition != null) {
      await controller.seekTo(returnedPosition);
    }
    if (wasPlaying) {
      await controller.play();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final hasVideo = controller != null && controller.value.isInitialized;
    final isPlaying = hasVideo && controller.value.isPlaying;
    final isEnded = hasVideo ? _isAtEnd(controller) : false;
    final position = hasVideo ? _safePosition(controller) : Duration.zero;
    final duration = hasVideo
        ? controller.value.duration
        : const Duration(minutes: 24);
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
            child: Row(
              children: [
                Text(
                  '${WaifuProfiles.current.aiLabel} EPISODES' /* TODO(i18n): extract string */,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                ),
                const Spacer(),
                Text(
                  '${_episodes.length} videos' /* TODO(i18n): extract string */,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.54),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                color: Colors.black.withValues(alpha: 0.45),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (controller != null && controller.value.isInitialized)
                        ExcludeSemantics(child: VideoPlayer(controller))
                      else
                        ExcludeSemantics(
                          child: Image.asset(
                            WaifuProfiles.current.outfit,
                            cacheWidth: fullBleedImageCacheWidth(
                              context,
                              heightFactor: 0.5625,
                            ),
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.medium,
                            width: double.infinity,
                            height: double.infinity,
                          ),
                        ),
                      if (_episodesLoading || _loading)
                        Semantics(
                          // A11Y-002: announce while an episode is loading.
                          liveRegion: true,
                          label: 'Loading episode…',
                          excludeSemantics: true,
                          child: const CircularProgressIndicator(
                            color: Colors.redAccent,
                          ),
                        ),
                      if (_error != null && !_loading && !_episodesLoading)
                        Semantics(
                          // A11Y-002: playback failures are announced as they
                          // appear, with the honest error text as the label.
                          liveRegion: true,
                          label: _error!.isEmpty ? 'Playback error' : _error!,
                          excludeSemantics: true,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: Row(
              children: [
                IconButton(
                  onPressed: hasVideo ? _togglePlayPause : null,
                  tooltip: isEnded
                      ? 'Replay episode'
                      : (isPlaying ? 'Pause episode' : 'Play episode'),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    padding: const EdgeInsets.all(8),
                  ),
                  icon: Icon(
                    isEnded
                        ? Icons.replay_circle_filled
                        : (isPlaying
                              ? Icons.pause_circle_filled
                              : Icons.play_circle_fill),
                    color: Colors.white,
                    size: 33,
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: hasVideo
                      ? () => _seekBy(const Duration(seconds: -10))
                      : null,
                  tooltip: 'Back 10 seconds',
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    padding: const EdgeInsets.all(8),
                  ),
                  icon: Icon(
                    Icons.replay_10,
                    color: Colors.white.withValues(alpha: 0.7),
                    size: 27,
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: hasVideo && _selectedIndex > 0
                      ? _playPreviousEpisode
                      : null,
                  tooltip: 'Previous episode',
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    padding: const EdgeInsets.all(8),
                  ),
                  icon: Icon(
                    Icons.skip_previous_rounded,
                    color: Colors.white.withValues(alpha: 0.7),
                    size: 27,
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: hasVideo
                      ? () => _seekBy(const Duration(seconds: 10))
                      : null,
                  tooltip: 'Forward 10 seconds',
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    padding: const EdgeInsets.all(8),
                  ),
                  icon: Icon(
                    Icons.forward_10,
                    color: Colors.white.withValues(alpha: 0.7),
                    size: 27,
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: hasVideo && _selectedIndex < _episodes.length - 1
                      ? () => _playNextEpisode(autoTriggered: false)
                      : null,
                  tooltip: 'Next episode',
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    padding: const EdgeInsets.all(8),
                  ),
                  icon: Icon(
                    Icons.skip_next_rounded,
                    color: Colors.white.withValues(alpha: 0.7),
                    size: 27,
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: hasVideo ? _openLandscapePlayer : null,
                  tooltip: 'Open fullscreen player',
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    padding: const EdgeInsets.all(8),
                  ),
                  icon: Icon(
                    Icons.fullscreen,
                    color: Colors.white.withValues(alpha: 0.7),
                    size: 27,
                  ),
                ),
                Expanded(
                  child: Text(
                    _episodes.isEmpty
                        ? 'No episodes'
                        : _episodes[_selectedIndex].title,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          if (controller != null && controller.value.isInitialized)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _fmtTime(position),
                        style: GoogleFonts.outfit(
                          color: Theme.of(context).primaryColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).primaryColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: Theme.of(
                              context,
                            ).primaryColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          _controller?.value.playbackSpeed == 1.0
                              ? '1×'
                              : '${_controller?.value.playbackSpeed.toStringAsFixed(2)}×',
                          style: GoogleFonts.outfit(
                            color: Theme.of(context).primaryColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '-${_fmtTime(duration - position)}  / ${_fmtTime(duration)}' /* TODO(i18n): extract string */,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.38),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  SliderTheme(
                    data: SliderThemeData(
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 16,
                      ),
                      activeTrackColor: Theme.of(context).primaryColor,
                      inactiveTrackColor: Colors.white12,
                      thumbColor: Colors.white,
                      overlayColor: Theme.of(
                        context,
                      ).primaryColor.withValues(alpha: 0.2),
                      valueIndicatorShape:
                          const PaddleSliderValueIndicatorShape(),
                      valueIndicatorColor: Theme.of(context).primaryColor,
                      valueIndicatorTextStyle: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                      showValueIndicator: ShowValueIndicator.onlyForDiscrete,
                    ),
                    child: Semantics(
                      label:
                          'Episode position: ${_fmtTime(position)} of ${_fmtTime(duration)}',
                      child: Slider(
                        value: duration.inMilliseconds > 0
                            ? (position.inMilliseconds /
                                      duration.inMilliseconds)
                                  .clamp(0.0, 1.0)
                            : 0.0,
                        onChanged: (v) {
                          final target = Duration(
                            milliseconds: (v * duration.inMilliseconds).round(),
                          );
                          controller.seekTo(target);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 0),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Semantics(
                      // A11Y-002: buffering progress is announced while it
                      // fills, mirroring the LinearProgressIndicator value.
                      label: 'Episode buffering',
                      excludeSemantics: true,
                      value:
                          duration.inMilliseconds > 0 &&
                              controller.value.buffered.isNotEmpty
                          ? '${((controller.value.buffered.last.end.inMilliseconds / duration.inMilliseconds) * 100).clamp(1, 100).round()} percent buffered'
                          : '0 percent buffered',
                      child: LinearProgressIndicator(
                        value:
                            duration.inMilliseconds > 0 &&
                                controller.value.buffered.isNotEmpty
                            ? (controller
                                          .value
                                          .buffered
                                          .last
                                          .end
                                          .inMilliseconds /
                                      duration.inMilliseconds)
                                  .clamp(0.0, 1.0)
                            : 0.0,
                        backgroundColor: Colors.white.withValues(alpha: 0.06),
                        color: Colors.white.withValues(alpha: 0.24),
                        minHeight: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              'Cloud: ${widget.cloudName} | Source: $_sourceLabel' /* TODO(i18n): extract string */,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 10,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              itemCount: _episodes.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = _episodes[index];
                final selected = _selectedIndex == index;
                return Semantics(
                  // A11Y: one sentence per episode row; the raw public-id
                  // string is visual-only noise and stays out of the tree.
                  button: true,
                  label: item.title,
                  value: selected ? 'Now playing' : null,
                  hint: 'Tap to play',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => _loadEpisode(index),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? Theme.of(
                                context,
                              ).primaryColor.withValues(alpha: 0.16)
                            : Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? Theme.of(
                                  context,
                                ).primaryColor.withValues(alpha: 0.45)
                              : Colors.white10,
                        ),
                      ),
                      child: Row(
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              selected
                                  ? Icons.play_circle_fill_rounded
                                  : Icons.play_circle_outline_rounded,
                              color: selected
                                  ? Theme.of(context).primaryColor
                                  : Colors.white.withValues(alpha: 0.54),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.title,
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          Text(
                            item.publicId,
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.30),
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LandscapeEpisodePlayerPage extends StatefulWidget {
  final String title;
  final String videoUrl;
  final Duration startAt;
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;

  const _LandscapeEpisodePlayerPage({
    required this.title,
    required this.videoUrl,
    required this.startAt,
    this.onNext,
    this.onPrevious,
  });

  @override
  State<_LandscapeEpisodePlayerPage> createState() =>
      _LandscapeEpisodePlayerPageState();
}

class _LandscapeEpisodePlayerPageState
    extends State<_LandscapeEpisodePlayerPage> {
  VideoPlayerController? _controller;
  VoidCallback? _controllerListener;
  bool _loading = true;
  String? _error;
  Timer? _controlsHideTimer;
  bool _showControls = true;
  bool _isScrubbing = false;
  double _volumeLevel = 1.0;
  double _brightnessLevel = 1.0;
  static const Duration _controlsAutoHideDelay = Duration(seconds: 2);

  double _playbackSpeed = 1.0;
  bool _isLocked = false;
  // Guard: prevents auto-next from firing more than once per episode
  bool _endHandledLandscape = false;

  // Gesture State
  double _panStartX = 0.0;
  double _panStartY = 0.0;
  bool _isPanning = false;
  bool _isVerticalPan = false;
  bool _isHorizontalPan = false;
  double _panStartVolume = 1.0;
  double _panStartBrightness = 1.0;
  Duration _panStartPosition = Duration.zero;

  // Visual Feedback
  IconData? _feedbackIcon;
  String? _feedbackText;
  Timer? _feedbackTimer;

  @override
  void initState() {
    super.initState();
    _enterLandscapeMode();
    unawaited(_initPlayer());
  }

  Future<void> _enterLandscapeMode() async {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _restorePortraitMode() async {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  Future<void> _initPlayer() async {
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.videoUrl),
    );
    try {
      await controller.initialize();
      await controller.setLooping(false);
      await controller.setVolume(_volumeLevel);
      if (widget.startAt > Duration.zero &&
          widget.startAt < controller.value.duration) {
        await controller.seekTo(widget.startAt);
      }
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      _endHandledLandscape = false; // reset guard for new video
      _attachController(controller);
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
      _showControlsTemporarily();
    } catch (_) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not play this video in landscape.';
      });
      _cancelControlsHideTimer();
    }
  }

  Future<void> _close() async {
    _cancelControlsHideTimer();
    final pos = _controller?.value.position ?? widget.startAt;
    await _restorePortraitMode();
    if (!mounted) return;
    Navigator.of(context).pop(pos);
  }

  @override
  void dispose() {
    _cancelControlsHideTimer();
    _cancelFeedbackTimer();
    _detachController(disposeController: true);
    unawaited(_restorePortraitMode());
    super.dispose();
  }

  void _cancelFeedbackTimer() {
    _feedbackTimer?.cancel();
    _feedbackTimer = null;
  }

  void _showFeedback(IconData icon, String text) {
    if (!mounted) return;
    setState(() {
      _feedbackIcon = icon;
      _feedbackText = text;
    });
    _cancelFeedbackTimer();
    _feedbackTimer = Timer(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      setState(() {
        _feedbackIcon = null;
        _feedbackText = null;
      });
    });
  }

  void _cancelControlsHideTimer() {
    _controlsHideTimer?.cancel();
    _controlsHideTimer = null;
  }

  void _showControlsTemporarily() {
    if (!mounted) return;
    if (!_showControls) {
      setState(() {
        _showControls = true;
      });
    }
    _cancelControlsHideTimer();
    if (_loading || _error != null || _isScrubbing) return;
    _controlsHideTimer = Timer(_controlsAutoHideDelay, () {
      if (!mounted || _loading || _error != null || _isScrubbing) return;
      setState(() {
        _showControls = false;
      });
    });
  }

  void _toggleControlsVisibility() {
    if (_showControls) {
      _cancelControlsHideTimer();
      setState(() {
        _showControls = false;
      });
    } else {
      _showControlsTemporarily();
    }
  }

  void _onScrubStart() {
    _isScrubbing = true;
    if (!_showControls) {
      setState(() {
        _showControls = true;
      });
    }
    _cancelControlsHideTimer();
  }

  void _onScrubEnd() {
    _isScrubbing = false;
    _showControlsTemporarily();
  }

  void _attachController(VideoPlayerController controller) {
    _detachController(disposeController: false);
    _controller = controller;
    _controllerListener = () {
      if (!mounted) return;
      setState(() {});

      // Auto-play next episode on completion — guard prevents repeated calls
      if (!_endHandledLandscape &&
          _controller != null &&
          _controller!.value.isInitialized &&
          _controller!.value.duration > Duration.zero &&
          _controller!.value.position >=
              _controller!.value.duration - const Duration(milliseconds: 300)) {
        _endHandledLandscape = true;
        widget.onNext?.call();
      }
    };
    controller.addListener(_controllerListener!);
  }

  void _detachController({required bool disposeController}) {
    final existing = _controller;
    final listener = _controllerListener;
    if (existing != null && listener != null) {
      existing.removeListener(listener);
    }
    _controller = null;
    _controllerListener = null;
    if (disposeController && existing != null) {
      unawaited(existing.dispose());
    }
  }

  bool _isAtEnd(VideoPlayerController controller) {
    if (!controller.value.isInitialized) return false;
    final duration = controller.value.duration;
    if (duration <= Duration.zero) return false;
    return controller.value.position >=
        duration - const Duration(milliseconds: 300);
  }

  String _fmtTime(Duration value) {
    final safe = value < Duration.zero ? Duration.zero : value;
    final h = safe.inHours;
    final m = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final s = (safe.inSeconds % 60).toString().padLeft(2, '0');
    if (h > 0) {
      return '$h:$m:$s';
    }
    return '${safe.inMinutes.toString().padLeft(2, '0')}:$s';
  }

  Duration _safePosition(VideoPlayerController controller) {
    final p = controller.value.position;
    final d = controller.value.duration;
    if (d > Duration.zero && p > d) return d;
    if (p < Duration.zero) return Duration.zero;
    return p;
  }

  Future<void> _seekBy(Duration offset) async {
    _showControlsTemporarily();
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final duration = controller.value.duration;
    var target = controller.value.position + offset;
    if (target < Duration.zero) target = Duration.zero;
    if (duration > Duration.zero && target > duration) target = duration;
    await controller.seekTo(target);
  }

  Future<void> _togglePlayPause() async {
    _showControlsTemporarily();
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (_isAtEnd(controller)) {
      await controller.seekTo(Duration.zero);
      await controller.play();
      return;
    }
    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      await controller.play();
    }
  }

  Future<void> _setVolume(double value) async {
    final next = value.clamp(0.0, 1.0).toDouble();
    if (mounted) {
      setState(() {
        _volumeLevel = next;
      });
    } else {
      _volumeLevel = next;
    }
    final controller = _controller;
    if (controller != null && controller.value.isInitialized) {
      await controller.setVolume(next);
    }
    _showControlsTemporarily();
  }

  void _setBrightness(double value) {
    final next = value.clamp(0.10, 1.0).toDouble();
    if (mounted) {
      setState(() {
        _brightnessLevel = next;
      });
    } else {
      _brightnessLevel = next;
    }
    _showControlsTemporarily();
  }

  Future<void> _cyclePlaybackSpeed() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    double nextSpeed = 1.0;
    if (_playbackSpeed == 1.0) {
      nextSpeed = 1.25;
    } else if (_playbackSpeed == 1.25) {
      nextSpeed = 1.5;
    } else if (_playbackSpeed == 1.5) {
      nextSpeed = 2.0;
    } else {
      nextSpeed = 1.0;
    }

    await controller.setPlaybackSpeed(nextSpeed);
    if (!mounted) return;
    setState(() {
      _playbackSpeed = nextSpeed;
    });
    _showControlsTemporarily();
  }

  void _toggleLock() {
    setState(() {
      _isLocked = !_isLocked;
      if (_isLocked) {
        _showControls = false;
      } else {
        _showControlsTemporarily();
      }
    });
  }

  void _handlePanStart(DragStartDetails details) {
    _panStartX = details.globalPosition.dx;
    _panStartY = details.globalPosition.dy;
    _isPanning = true;
    _isVerticalPan = false;
    _isHorizontalPan = false;

    _panStartVolume = _volumeLevel;
    _panStartBrightness = _brightnessLevel;
    if (_controller != null && _controller!.value.isInitialized) {
      _panStartPosition = _controller!.value.position;
    } else {
      _panStartPosition = Duration.zero;
    }
  }

  void _handlePanUpdate(
    DragUpdateDetails details,
    double screenWidth,
    double screenHeight,
  ) {
    if (!_isPanning) return;

    final dx = details.globalPosition.dx - _panStartX;
    final dy = details.globalPosition.dy - _panStartY;

    if (!_isVerticalPan && !_isHorizontalPan) {
      if (dx.abs() > 10) {
        _isHorizontalPan = true;
      } else if (dy.abs() > 10) {
        _isVerticalPan = true;
      } else {
        return;
      }
    }

    if (_isHorizontalPan) {
      final controller = _controller;
      if (controller == null || !controller.value.isInitialized) return;

      // Horizontal swipe to seek. Swipe across half the screen = 60 seconds
      final seekRatio = dx / (screenWidth / 2);
      final offsetMs = (seekRatio * 60000).toInt();
      final target = _panStartPosition + Duration(milliseconds: offsetMs);
      final clampedTarget = Duration(
        milliseconds: target.inMilliseconds.clamp(
          0,
          controller.value.duration.inMilliseconds,
        ),
      );

      controller.seekTo(clampedTarget);

      final sign = dx > 0 ? '+' : '';
      final secondsStr = (offsetMs / 1000).toStringAsFixed(0);
      _showFeedback(
        dx > 0 ? Icons.fast_forward_rounded : Icons.fast_rewind_rounded,
        '[$sign${secondsStr}s] ${_fmtTime(clampedTarget)}',
      );
    } else if (_isVerticalPan) {
      // Swipe up reduces Y, so we subtract dy for positive increase
      final delta = -(dy / (screenHeight / 2));

      if (_panStartX > screenWidth / 2) {
        // Right side: Volume
        final newVolume = (_panStartVolume + delta).clamp(0.0, 1.0);
        _setVolume(newVolume);

        final pct = (newVolume * 100).toInt();
        final icon = newVolume == 0
            ? Icons.volume_off
            : (newVolume > 0.5 ? Icons.volume_up : Icons.volume_down);
        _showFeedback(icon, 'Vol $pct%');
      } else {
        // Left side: Brightness
        final newBrightness = (_panStartBrightness + delta).clamp(0.1, 1.0);
        _setBrightness(newBrightness);

        final pct = (newBrightness * 100).toInt();
        _showFeedback(Icons.brightness_6, 'Bright $pct%');
      }
    }
  }

  void _handlePanEnd(DragEndDetails details) {
    _isPanning = false;
    _isVerticalPan = false;
    _isHorizontalPan = false;
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final hasVideo = controller != null && controller.value.isInitialized;
    final isPlaying = hasVideo && controller.value.isPlaying;
    final isEnded = hasVideo ? _isAtEnd(controller) : false;
    final position = hasVideo ? _safePosition(controller) : Duration.zero;
    final duration = hasVideo
        ? controller.value.duration
        : const Duration(minutes: 24);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, _) async {
        if (!didPop) await _close();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(
              child: (controller != null && controller.value.isInitialized)
                  ? FittedBox(
                      fit: BoxFit.contain,
                      child: SizedBox(
                        width: controller.value.size.width,
                        height: controller.value.size.height,
                        child: ExcludeSemantics(child: VideoPlayer(controller)),
                      ),
                    )
                  : Container(color: Colors.black),
            ),
            if (_brightnessLevel < 1.0)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: Colors.black.withValues(
                      alpha: (1.0 - _brightnessLevel) * 0.72,
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _isLocked
                    ? _showControlsTemporarily
                    : _toggleControlsVisibility,
                onHorizontalDragStart: _isLocked ? null : _handlePanStart,
                onHorizontalDragUpdate: _isLocked
                    ? null
                    : (d) => _handlePanUpdate(
                        d,
                        MediaQuery.sizeOf(context).width,
                        MediaQuery.sizeOf(context).height,
                      ),
                onHorizontalDragEnd: _isLocked ? null : _handlePanEnd,
                onVerticalDragStart: _isLocked ? null : _handlePanStart,
                onVerticalDragUpdate: _isLocked
                    ? null
                    : (d) => _handlePanUpdate(
                        d,
                        MediaQuery.sizeOf(context).width,
                        MediaQuery.sizeOf(context).height,
                      ),
                onVerticalDragEnd: _isLocked ? null : _handlePanEnd,
                child: const SizedBox.expand(),
              ),
            ),
            if (_feedbackIcon != null && _feedbackText != null)
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_feedbackIcon, color: Colors.white, size: 48),
                      const SizedBox(height: 8),
                      Text(
                        _feedbackText!,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_loading)
              Semantics(
                // A11Y-002: announce while an episode is loading.
                liveRegion: true,
                label: 'Loading episode…',
                excludeSemantics: true,
                child: const CircularProgressIndicator(color: Colors.redAccent),
              ),
            if (_error != null && !_loading)
              Semantics(
                // A11Y-002: playback failures are announced as they appear.
                liveRegion: true,
                label: _error!.isEmpty ? 'Playback error' : _error!,
                excludeSemantics: true,
                child: Center(
                  child: Text(
                    _error!,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !_showControls,
                child: AnimatedOpacity(
                  opacity: _showControls ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: Stack(
                    children: [
                      if (!_isLocked)
                        Positioned(
                          top: 16,
                          left: 16,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: _close,
                                tooltip: 'Close player',
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                widget.title,
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (hasVideo && !_isLocked)
                        Positioned(
                          left: 14,
                          right: 14,
                          bottom: 18,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              color: Colors.black.withValues(alpha: 0.45),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Listener(
                                    onPointerDown: (_) => _onScrubStart(),
                                    onPointerUp: (_) => _onScrubEnd(),
                                    onPointerCancel: (_) => _onScrubEnd(),
                                    child: VideoProgressIndicator(
                                      controller,
                                      allowScrubbing: true,
                                      colors: VideoProgressColors(
                                        playedColor: Colors.redAccent,
                                        bufferedColor: Colors.white.withValues(
                                          alpha: 0.30,
                                        ),
                                        backgroundColor: Colors.white12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      IconButton(
                                        onPressed: _toggleLock,
                                        tooltip: _isLocked
                                            ? 'Unlock player controls'
                                            : 'Lock player controls',
                                        icon: Icon(
                                          Icons.lock_open_rounded,
                                          color: Colors.white.withValues(
                                            alpha: 0.7,
                                          ),
                                          size: 22,
                                        ),
                                      ),
                                      const Spacer(),
                                      IconButton(
                                        onPressed: widget.onPrevious,
                                        tooltip: 'Previous episode',
                                        icon: Icon(
                                          Icons.skip_previous_rounded,
                                          color: widget.onPrevious != null
                                              ? Colors.white
                                              : Colors.white.withValues(
                                                  alpha: 0.24,
                                                ),
                                          size: 28,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () => _seekBy(
                                          const Duration(seconds: -10),
                                        ),
                                        tooltip: 'Back 10 seconds',
                                        icon: const Icon(
                                          Icons.replay_10,
                                          color: Colors.white,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: _togglePlayPause,
                                        tooltip: isEnded
                                            ? 'Replay'
                                            : (isPlaying ? 'Pause' : 'Play'),
                                        icon: Icon(
                                          isEnded
                                              ? Icons.replay_circle_filled
                                              : (isPlaying
                                                    ? Icons.pause_circle_filled
                                                    : Icons.play_circle_fill),
                                          color: Colors.white,
                                          size: 32,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () => _seekBy(
                                          const Duration(seconds: 10),
                                        ),
                                        tooltip: 'Forward 10 seconds',
                                        icon: const Icon(
                                          Icons.forward_10,
                                          color: Colors.white,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: widget.onNext,
                                        tooltip: 'Next episode',
                                        icon: Icon(
                                          Icons.skip_next_rounded,
                                          color: widget.onNext != null
                                              ? Colors.white
                                              : Colors.white.withValues(
                                                  alpha: 0.24,
                                                ),
                                          size: 28,
                                        ),
                                      ),
                                      const Spacer(),
                                      TextButton(
                                        onPressed: _cyclePlaybackSpeed,
                                        style: TextButton.styleFrom(
                                          minimumSize: Size.zero,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                        ),
                                        child: Text(
                                          '${_playbackSpeed}x' /* TODO(i18n): extract string */,
                                          style: GoogleFonts.outfit(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${_fmtTime(position)} / ${_fmtTime(duration)}' /* TODO(i18n): extract string */,
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.7,
                                          ),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (hasVideo && _isLocked)
                        Positioned(
                          bottom: 30,
                          right: 40,
                          child: InkWell(
                            onTap: _toggleLock,
                            child: Semantics(
                              button: true,
                              excludeSemantics: true,
                              label: 'Unlock player controls',
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.30),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.lock_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
