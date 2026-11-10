import 'dart:async';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:anime_waifu/services/utilities_core/news_service.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'premium_glass_card.dart';
import 'launcher_widget_spacing.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// NewsHeadlinesWidget — Live news headlines with refresh and open-on-tap.
///
/// Premium glass card showing top news stories. Tap any headline to open
/// in browser. Auto-refreshes every 15 minutes.
class NewsHeadlinesWidget extends StatefulWidget {
  const NewsHeadlinesWidget({super.key});

  @override
  State<NewsHeadlinesWidget> createState() => _NewsHeadlinesWidgetState();
}

class _NewsHeadlinesWidgetState extends State<NewsHeadlinesWidget>
    with TickerProviderStateMixin {
  List<NewsItem> _headlines = [];
  bool _isLoading = true;
  Timer? _refreshTimer;

  late AnimationController _pulseController;
  late AnimationController _slideController;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadNews();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _pulseController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  void _initAnimations() {
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(
      const Duration(minutes: 15),
      (_) => _loadNews(),
    );
  }

  Future<void> _loadNews() async {
    setState(() => _isLoading = true);

    final data = await NewsService.getTopHeadlinesData();
    if (!mounted) return;

    final items = data.map((m) {
      return NewsItem(
        title: m['title'] as String? ?? '',
        source: m['source'] as String? ?? 'News',
        url: m['url'] as String? ?? '',
        publishedAt:
            DateTime.tryParse(m['publishedAt'] as String? ?? '')?.toLocal() ??
            DateTime.now(),
      );
    }).toList();

    setState(() {
      _headlines = items;
      _isLoading = false;
    });
    _slideController.forward(from: 0);
  }

  Future<void> _openArticle(NewsItem item) async {
    HapticGate.run(HapticFeedback.lightImpact);
    if (item.url.isEmpty) return;
    final uri = Uri.parse(item.url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [LauncherColors.secondary, AppPalette.cFF7C3AED],
      ),
      accentColor: GlassAccents.purple,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
          if (_isLoading)
            _buildLoadingState()
          else if (_headlines.isEmpty)
            _buildEmptyState()
          else
            _buildHeadlinesList(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const GlassCardHeader(
          title: 'Headlines',
          icon: Icons.newspaper_rounded,
          accentColor: Colors.white,
        ),
        const Spacer(),
        GestureDetector(
          onTap: _loadNews,
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (_, _) => Icon(
              Icons.refresh_rounded,
              color: Colors.white.withValues(
                alpha: 0.4 + _pulseController.value * 0.3,
              ),
              size: LauncherWidgetSpacing.iconMedium,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingState() {
    return Column(
      children: List.generate(3, (i) {
        return Container(
          height: LauncherWidgetSpacing.large,
          margin: const EdgeInsets.only(
            bottom: LauncherWidgetSpacing.itemSpacing,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1 + (i / 10)),
            borderRadius: BorderRadius.circular(
              LauncherWidgetSpacing.radiusTiny,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: LauncherWidgetSpacing.small,
      ),
      child: Row(
        children: [
          Icon(
            Icons.cloud_off_rounded,
            color: Colors.white.withValues(alpha: 0.4),
            size: LauncherWidgetSpacing.iconMedium,
          ),
          const SizedBox(width: LauncherWidgetSpacing.small),
          Expanded(
            child: Text(
              "Couldn't load headlines. Tap refresh to try again.",
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: LauncherWidgetSpacing.fontMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeadlinesList() {
    return AnimatedBuilder(
      animation: _slideController,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_slideController.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - t)),
            child: child,
          ),
        );
      },
      child: Column(children: _headlines.map(_buildHeadlineItem).toList()),
    );
  }

  Widget _buildHeadlineItem(NewsItem item) {
    final timeAgo = _getTimeAgo(item.publishedAt);

    return GestureDetector(
      onTap: () => _openArticle(item),
      child: Container(
        margin: const EdgeInsets.only(
          bottom: LauncherWidgetSpacing.itemSpacing,
        ),
        padding: const EdgeInsets.all(LauncherWidgetSpacing.small + 2),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(
            LauncherWidgetSpacing.radiusMedium,
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.12),
            width: 0.5,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dot indicator
            Container(
              width: LauncherWidgetSpacing.tiny + 2,
              height: LauncherWidgetSpacing.tiny + 2,
              margin: const EdgeInsets.only(
                top: LauncherWidgetSpacing.tiny + 1,
              ),
              decoration: const BoxDecoration(
                color: LauncherColors.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: LauncherWidgetSpacing.small),
            // Title + meta
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: LauncherWidgetSpacing.fontMedium,
                      fontWeight: FontWeight.w500,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: LauncherWidgetSpacing.tiny),
                  Row(
                    children: [
                      Text(
                        item.source,
                        style: GoogleFonts.outfit(
                          color: LauncherColors.accent.withValues(alpha: 0.7),
                          fontSize: LauncherWidgetSpacing.fontTiny,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: LauncherWidgetSpacing.small - 2),
                      Text(
                        '· $timeAgo',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.3),
                          fontSize: LauncherWidgetSpacing.fontTiny,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              Icons.open_in_new_rounded,
              color: Colors.white.withValues(alpha: 0.2),
              size: LauncherWidgetSpacing.iconSmall - 1,
            ),
          ],
        ),
      ),
    );
  }

  String _getTimeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class NewsItem {
  final String title;
  final String source;
  final String url;
  final DateTime publishedAt;

  const NewsItem({
    required this.title,
    required this.source,
    required this.url,
    required this.publishedAt,
  });
}
