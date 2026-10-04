import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/utils/highlight_text.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class ChatSearchPage extends StatefulWidget {
  const ChatSearchPage({super.key});
  @override
  State<ChatSearchPage> createState() => _ChatSearchPageState();
}

class _ChatSearchPageState extends State<ChatSearchPage> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  List<Map<String, dynamic>> _results = [];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _search(String query) {
    setState(() => _query = query);
    if (query.trim().isEmpty) {
      setState(() => _results = []);
      return;
    }

    try {
      final messages = context.read<ChatProvider>().messages;
      final q = query.toLowerCase();
      _results = messages
          .where((m) => m.content.toLowerCase().contains(q))
          .map(
            (m) => {
              'text': m.content,
              'isUser': m.role == 'user',
              'time': m.timestamp,
            },
          )
          .toList();
    } catch (e, st) {
      if (kDebugMode) AppLogger.debug('Auto', '[ChatSearch] search failed: $e');
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tokens.panelMuted, tokens.panel, tokens.panelMuted],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildHeader(tokens, theme),
              _buildSearchBar(tokens, theme),
              if (_query.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.15,
                          ),
                        ),
                        child: Text(
                          '${_results.length}',
                          style: GoogleFonts.outfit(
                            color: theme.colorScheme.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'result${_results.length == 1 ? '' : 's'} found',
                        style: GoogleFonts.outfit(
                          color: tokens.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(child: _buildResults(tokens)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: tokens.onSurface,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
            ),
            child: Icon(
              Icons.search,
              color: theme.colorScheme.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Chat Search',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassCard(
        padding: const EdgeInsets.all(4),
        child: TextField(
          controller: _searchCtrl,
          onChanged: _search,
          autofocus: true,
          style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Search your conversations...',
            hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
            prefixIcon: Icon(Icons.search, color: tokens.textMuted, size: 20),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.clear, color: tokens.textMuted, size: 18),
                    onPressed: () {
                      _searchCtrl.clear();
                      _search('');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResults(AppDesignTokens tokens) {
    if (_query.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tokens.panelElevated,
              ),
              child: Icon(Icons.search, size: 32, color: tokens.textMuted),
            ),
            const SizedBox(height: 12),
            Text(
              'Type to search your chats',
              style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 14),
            ),
          ],
        ),
      );
    }

    if (_results.isEmpty) {
      return Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🔍', style: TextStyle(fontSize: 40)),
            const SizedBox(height: 8),
            Text(
              'No results for "$_query"',
              style: GoogleFonts.outfit(color: tokens.textMuted),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _results.length,
      itemBuilder: (_, i) {
        final result = _results[i];
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 300 + i * 50),
          curve: Curves.easeOutCubic,
          builder: (_, opacity, child) => Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(0, 15 * (1 - opacity)),
              child: child,
            ),
          ),
          child: GlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            (result['isUser']
                                    ? const Color(0xFF4CAF50)
                                    : tokens.glowColor)
                                .withValues(alpha: 0.15),
                      ),
                      child: Icon(
                        result['isUser'] ? Icons.person : Icons.smart_toy,
                        size: 12,
                        color: result['isUser']
                            ? const Color(0xFF4CAF50)
                            : tokens.glowColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      result['isUser'] ? 'You' : WaifuProfiles.current.name,
                      style: GoogleFonts.outfit(
                        color: result['isUser']
                            ? const Color(0xFF4CAF50)
                            : tokens.glowColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text.rich(
                  TextSpan(
                    children: buildHighlightedSpans(
                      result['text'] ?? '',
                      _query,
                      GoogleFonts.outfit(
                        color: tokens.onSurface,
                        fontSize: 13,
                        height: 1.4,
                      ),
                      Colors.yellowAccent.withValues(alpha: 0.5),
                      context: context,
                    ),
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
