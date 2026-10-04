import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/screens/media/book_reader_page.dart';
import 'package:anime_waifu/widgets/app_cached_image.dart';

import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/anime_media/free_apis_service.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/core/async/safe_async.dart';

class BookRecommenderPage extends StatefulWidget {
  const BookRecommenderPage({super.key});
  @override
  State<BookRecommenderPage> createState() => _BookRecommenderPageState();
}

class _BookRecommenderPageState extends State<BookRecommenderPage>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _books = [];
  bool _loading = false;
  final _searchCtrl = TextEditingController();
  String _selectedGenre = 'Romance';
  late AnimationController _fadeCtrl;

  static const _genres = [
    'Romance',
    'Fantasy',
    'Anime',
    'Manga',
    'Adventure',
    'Mystery',
    'Sci-Fi',
    'Drama',
  ];

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _searchBooks('romance love story');
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchBooks(String query) async {
    setState(() {
      _loading = true;
      _books = [];
    });
    _fadeCtrl.reset();
    try {
      // Merge 3 free sources for max free-to-read coverage `lib/services/anime_media/free_apis_service.dart:309`
      final results =
          await Future.wait([
            FreeApisService.instance.searchBooks(query, limit: 8),
            FreeApisService.instance.searchGutenbergBooks(query, limit: 8),
            FreeApisService.instance.searchGoogleBooks(query, limit: 8),
          ]).timeout(
            const Duration(seconds: 8),
            onTimeout: () => [
              <Map<String, dynamic>>[],
              <Map<String, dynamic>>[],
              <Map<String, dynamic>>[],
            ],
          );
      final merged = <Map<String, dynamic>>[
        ...results[0],
        ...results[1],
        ...results[2],
      ];
      // Deduplicate by title+author, keep first (OpenLibrary preferred for full read)
      final seen = <String>{};
      final deduped = <Map<String, dynamic>>[];
      for (final b in merged) {
        final key = '${b['title']}_${b['author']}'.toLowerCase();
        if (!seen.contains(key)) {
          seen.add(key);
          deduped.add(b);
        }
      }
      if (mounted) {
        setState(() => _books = deduped.take(20).toList());
        _fadeCtrl.forward();
        safeUnawaited(
          () => AffectionService.instance.addPoints(1),
          context: 'book_recommender_page.addPoints',
        );
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[BookRecommender] _searchBooks failed: $e');
      if (mounted) setState(() => _books = []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FeaturePageV2(
      title: 'BOOK PICKS',
      subtitle: '📚 Let\'s find something amazing to read',
      onBack: () => Navigator.pop(context),
      content: Column(
        children: [
          // Search bar
          AnimatedEntry(
            index: 0,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.amberAccent.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    const Icon(
                      Icons.search_rounded,
                      color: Colors.amberAccent,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        cursorColor: Colors.amberAccent,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Search any book or author...',
                          hintStyle: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.30),
                            fontSize: 13,
                          ),
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onSubmitted: (q) => _searchBooks(q.trim()),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _searchBooks(_searchCtrl.text.trim()),
                      child: Container(
                        margin: const EdgeInsets.all(6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amberAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'GO',
                          style: GoogleFonts.outfit(
                            color: Colors.amberAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Genre chips
          AnimatedEntry(
            index: 1,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: _genres.map((g) {
                  final sel = g == _selectedGenre;
                  return GestureDetector(
                    onTap: () {
                      if (!mounted) return;
                      setState(() => _selectedGenre = g);
                      _searchBooks(g.toLowerCase());
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: sel
                            ? Colors.amberAccent.withValues(alpha: 0.18)
                            : Colors.white.withValues(alpha: 0.04),
                        border: Border.all(
                          color: sel ? Colors.amberAccent : Colors.white12,
                        ),
                      ),
                      child: Text(
                        g,
                        style: GoogleFonts.outfit(
                          color: sel
                              ? Colors.amberAccent
                              : Colors.white.withValues(alpha: 0.54),
                          fontSize: 12,
                          fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Books list
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.amberAccent,
                    ),
                  )
                : _books.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('📚', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 12),
                        Text(
                          'No books found',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.38),
                          ),
                        ),
                      ],
                    ),
                  )
                : FadeTransition(
                    opacity: _fadeCtrl,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: _books.length,
                      itemBuilder: (ctx, i) => AnimatedEntry(
                        index: 2 + i,
                        child: _buildBookCard(_books[i]),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookCard(Map<String, dynamic> book) {
    final readUrl = book['readUrl']?.toString();
    final readLabel = book['readLabel']?.toString() ?? 'Read';
    final canRead = readUrl != null && readUrl.isNotEmpty;
    return GestureDetector(
      onTap: () => HapticGate.run(HapticFeedback.selectionClick),
      child: GlassCard(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover
            GestureDetector(
              onTap: canRead ? () => _openReader(book) : null,
              child: Container(
                width: 64,
                height: 90,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                ),
                clipBehavior: Clip.antiAlias,
                child: book['cover'] != null
                    ? AppCachedImage(
                        url: book['cover'],
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        color: Colors.amberAccent.withValues(alpha: 0.1),
                        child: const Center(
                          child: Text('📖', style: TextStyle(fontSize: 28)),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book['title'] ?? 'Unknown',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'by ${book['author'] ?? 'Unknown'}',
                    style: GoogleFonts.outfit(
                      color: Colors.amberAccent.withValues(alpha: 0.8),
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (book['year'] != null && book['year'] != '?') ...[
                    const SizedBox(height: 2),
                    Text(
                      'Published ${book['year']}',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 11,
                      ),
                    ),
                  ],
                  if ((book['subjects'] as List?)?.isNotEmpty == true) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: ((book['subjects'] as List?)?.take(3) ?? [])
                          .map(
                            (s) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.amberAccent.withValues(
                                  alpha: 0.08,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                s.toString().length > 20
                                    ? '${s.toString().substring(0, 20)}...'
                                    : s.toString(),
                                style: GoogleFonts.outfit(
                                  color: Colors.amberAccent.withValues(
                                    alpha: 0.6,
                                  ),
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (canRead)
                        GestureDetector(
                          onTap: () => _openReader(book),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amberAccent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.amberAccent.withValues(
                                  alpha: 0.28,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.menu_book_rounded,
                                  color: Colors.amberAccent,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  readLabel,
                                  style: GoogleFonts.outfit(
                                    color: Colors.amberAccent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _openDetails(book),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Text(
                            'Details',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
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
    );
  }

  void _openReader(Map<String, dynamic> book) {
    final url = book['readUrl']?.toString();
    if (url == null || url.isEmpty) {
      HapticGate.run(HapticFeedback.lightImpact);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No free copy found — try Gutenberg search',
            style: GoogleFonts.outfit(),
          ),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return;
    }
    HapticGate.run(HapticFeedback.mediumImpact);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookReaderPage(
          readUrl: url,
          title: book['title']?.toString() ?? 'Reader',
          readLabel: book['readLabel']?.toString() ?? 'Reader',
        ),
      ),
    );
  }

  void _openDetails(Map<String, dynamic> book) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1A0A2E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              book['title']?.toString() ?? '',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'by ${book['author']}',
              style: GoogleFonts.outfit(
                color: Colors.amberAccent,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Free APIs: OpenLibrary (archive.org/stream) streams full books when ia present; Gutenberg (gutendex.com) always free; Google Books preview. Tap Read to stream in-app via BookReader.',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 11,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _sheetBtn(
                    icon: Icons.menu_book_rounded,
                    label: 'Read Now',
                    color: Colors.amberAccent,
                    onTap: () {
                      Navigator.pop(ctx);
                      _openReader(book);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _sheetBtn(
                    icon: Icons.search_rounded,
                    label: 'Gutenberg',
                    color: Colors.tealAccent,
                    onTap: () async {
                      Navigator.pop(ctx);
                      final q = book['title']?.toString() ?? '';
                      final res = await FreeApisService.instance
                          .searchGutenbergBooks(q, limit: 5);
                      if (res.isNotEmpty && mounted) _openReader(res.first);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheetBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.22)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
