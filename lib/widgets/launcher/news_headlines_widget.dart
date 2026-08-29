import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:anime_waifu/services/utilities_core/news_service.dart';
import 'package:anime_waifu/core/launcher_colors.dart';
import 'premium_glass_card.dart';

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
    HapticFeedback.lightImpact();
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
        colors: [
          LauncherColors.secondary,
          Color(0xFF7C3AED),
        ],
      ),
      accentColor: GlassAccents.purple,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 12),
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
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            Icons.newspaper_rounded,
            color: Colors.white.withValues(alpha: 0.9),
            size: 13,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'HEADLINES',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
        const Spacer(),
        GestureDetector(
          onTap: _loadNews,
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (_, __) => Icon(
              Icons.refresh_rounded,
              color: Colors.white.withValues(alpha: 0.4 + _pulseController.value * 0.3),
              size: 16,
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
          height: 16,
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1 + (i / 10)),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(
            Icons.cloud_off_rounded,
            color: Colors.white.withValues(alpha: 0.4),
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "Couldn't load headlines. Tap refresh to try again.",
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 11,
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
      child: Column(
        children: _headlines.map((item) {
          return _buildHeadlineItem(item);
        }).toList(),
      ),
    );
  }

  Widget _buildHeadlineItem(NewsItem item) {
    final timeAgo = _getTimeAgo(item.publishedAt);
    
    return GestureDetector(
      onTap: () => _openArticle(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.12),
            width: 0.5,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(top: 6),
              decoration: const BoxDecoration(
                color: LauncherColors.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        item.source,
                        style: GoogleFonts.outfit(
                          color: LauncherColors.accent.withValues(alpha: 0.7),
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '· $timeAgo',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.3),
                          fontSize: 9,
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
              size: 12,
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
