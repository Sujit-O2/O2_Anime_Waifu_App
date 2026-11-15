import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:math';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class JournalingAssistantPage extends StatefulWidget {
  // TODO: Ensure TextEditingController is disposed

  const JournalingAssistantPage({super.key});
  @override
  State<JournalingAssistantPage> createState() =>
      _JournalingAssistantPageState();
}

class _JournalingAssistantPageState extends State<JournalingAssistantPage>
    with TickerProviderStateMixin {
  // TODO: Ensure TextEditingController is disposed

  final _entryCtrl = TextEditingController();
  List<Map<String, dynamic>> _entries = [];
  String _selectedMood = '';
  bool _showPrompts = false;
  int _streak = 0;

  late AnimationController _moodBreathCtrl;
  late AnimationController _entryAnimCtrl;

  static const _moods = ['😊', '😌', '😔', '😤', '😰', '🥰', '🤔', '😴'];
  static const _prompts = [
    'What are you grateful for today?',
    'What made you smile today?',
    'What challenged you today?',
    'What did you learn recently?',
    'How did you help someone today?',
    'What are your goals for tomorrow?',
    'What memory made you laugh?',
    'What would you do differently?',
  ];

  @override
  void initState() {
    super.initState();
    _moodBreathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _entryAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _loadEntries();
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _moodBreathCtrl.dispose();
    _entryAnimCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadEntries() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString('journal_entries') ?? '[]';
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _entries = decoded
            .whereType<Map<dynamic, dynamic>>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _entries.sort((a, b) => ((b['time'] as num?)?.toInt() ?? 0)
            .compareTo((a['time'] as num?)?.toInt() ?? 0));
        _calculateStreak();
      }
    } catch (e, st) {
      AppLogger.error('Error', 'Exception caught', e, st);
      if (kDebugMode)
        AppLogger.debug('Auto', '[Journaling] _loadEntries failed: $e');
    }
    if (mounted) setState(() {});
  }

  void _calculateStreak() {
    _streak = 0;
    final now = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final day = now.subtract(Duration(days: i));
      final hasEntry = _entries.any((e) {
        final timeMs = (e['time'] as num?)?.toInt();
        if (timeMs == null) return false;
        final entryDay = DateTime.fromMillisecondsSinceEpoch(timeMs);
        return entryDay.year == day.year &&
            entryDay.month == day.month &&
            entryDay.day == day.day;
      });
      if (hasEntry) {
        _streak++;
      } else if (i > 0) {
        break;
      }
    }
  }

  Future<void> _saveEntry() async {
    if (_entryCtrl.text.trim().isEmpty || _selectedMood.isEmpty) return;
    HapticGate.run(HapticFeedback.mediumImpact);

    final entry = {
      'text': _entryCtrl.text.trim(),
      'mood': _selectedMood,
      'time': DateTime.now().millisecondsSinceEpoch,
      'prompt': _showPrompts
          ? _prompts[DateTime.now().millisecond % _prompts.length]
          : null,
    };

    setState(() {
      _entries.insert(0, entry);
      _calculateStreak();
    });
    _entryCtrl.clear();
    setState(() {
      _selectedMood = '';
      _showPrompts = false;
    });

    final prefs = PrefsCache.instance;
    await prefs.setString('journal_entries', jsonEncode(_entries));
  }

  Future<void> _deleteEntry(int idx) async {
    setState(() => _entries.removeAt(idx));
    final prefs = PrefsCache.instance;
    await prefs.setString('journal_entries', jsonEncode(_entries));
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
              _buildStreakBar(tokens, theme),
              Expanded(child: _buildEntriesList(tokens)),
              _buildInputArea(tokens, theme),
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
          Icon(Icons.auto_stories, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'Journal Assistant',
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

  Widget _buildStreakBar(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _streakItem('🔥', '$_streak', 'Day Streak', tokens),
          _streakItem('📝', '${_entries.length}', 'Entries', tokens),
          _streakItem('📅', _getWeekCount(), 'This Week', tokens),
        ],
      ),
    );
  }

  String _getWeekCount() {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    return _entries
        .where((e) {
          final t = DateTime.fromMillisecondsSinceEpoch(e['time'] as int);
          return t.isAfter(weekStart);
        })
        .length
        .toString();
  }

  Widget _streakItem(
    String emoji,
    String value,
    String label,
    AppDesignTokens tokens,
  ) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        Text(
          value,
          style: GoogleFonts.outfit(
            color: tokens.onSurface,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildEntriesList(AppDesignTokens tokens) {
    if (_entries.isEmpty) {
      return _buildEmptyState(tokens);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _entries.length,
      itemBuilder: (_, i) {
        final entry = _entries[i];
        final time = DateTime.fromMillisecondsSinceEpoch(entry['time'] as int);
        return SlideTransition(
          position: Tween<Offset>(begin: const Offset(0.3, 0), end: Offset.zero)
              .animate(
                CurvedAnimation(
                  parent: _entryAnimCtrl,
                  curve: Interval(
                    (i / _entries.length).clamp(0, 0.8),
                    1.0,
                    curve: Curves.easeOutCubic,
                  ),
                ),
              ),
          child: Dismissible(
            key: Key('${entry['time']}'),
            onDismissed: (_) => _deleteEntry(i),
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: tokens.glowColor.withValues(alpha: 0.2),
              ),
              child: Icon(Icons.delete, color: tokens.glowColor),
            ),
            child: GlassCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        entry['mood'] ?? '',
                        style: const TextStyle(fontSize: 20),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${time.day}/${time.month}/${time.year} • ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                          style: GoogleFonts.outfit(
                            color: tokens.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    entry['text'] ?? '',
                    style: GoogleFonts.outfit(
                      color: tokens.onSurface,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(AppDesignTokens tokens) {
    return AnimatedBuilder(
      animation: _moodBreathCtrl,
      builder: (context, _) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  for (int i = 0; i < 4; i++)
                    Transform.translate(
                      offset: Offset(
                        sin(_moodBreathCtrl.value * 2 * pi + i * pi / 2) * 20,
                        cos(_moodBreathCtrl.value * 2 * pi + i * pi / 2) * 15,
                      ),
                      child: Opacity(
                        opacity:
                            0.1 +
                            0.05 * sin(_moodBreathCtrl.value * 2 * pi + i),
                        child: Text(
                          ['📖', '✨', '🌸', '💭'][i],
                          style: const TextStyle(fontSize: 28),
                        ),
                      ),
                    ),
                  Icon(Icons.book_outlined, size: 64, color: tokens.textMuted),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'No entries yet',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Start journaling to build your streak!',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInputArea(AppDesignTokens tokens, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.panelElevated,
        border: Border(top: BorderSide(color: tokens.outline)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: _moods.map((m) {
              final selected = _selectedMood == m;
              return GestureDetector(
                onTap: () => setState(() => _selectedMood = m),
                child: AnimatedBuilder(
                  animation: _moodBreathCtrl,
                  builder: (context, child) {
                    final breathScale = 1.0 + (_moodBreathCtrl.value * 0.06);
                    final isBreathing = selected;
                    return Transform.scale(
                      scale: isBreathing ? breathScale : 1.0,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected
                              ? theme.colorScheme.primary.withValues(alpha: 0.2)
                              : null,
                          border: selected
                              ? Border.all(
                                  color: theme.colorScheme.primary,
                                  width: 2,
                                )
                              : null,
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: theme.colorScheme.primary.withValues(
                                      alpha: 0.3 * _moodBreathCtrl.value,
                                    ),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          m,
                          style: TextStyle(fontSize: selected ? 26 : 20),
                        ),
                      ),
                    );
                  },
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => setState(() => _showPrompts = !_showPrompts),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: _showPrompts
                    ? theme.colorScheme.primary.withValues(alpha: 0.2)
                    : tokens.panelMuted,
                border: Border.all(
                  color: _showPrompts
                      ? theme.colorScheme.primary
                      : tokens.outline,
                ),
              ),
              child: Text(
                _showPrompts
                    ? _prompts[DateTime.now().millisecond % _prompts.length]
                    : '💡 Need a prompt?',
                style: GoogleFonts.outfit(
                  color: _showPrompts
                      ? theme.colorScheme.primary
                      : tokens.textMuted,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _entryCtrl,
                  maxLines: 3,
                  minLines: 1,
                  style: GoogleFonts.outfit(
                    color: tokens.onSurface,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Write your thoughts...',
                    hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _saveEntry,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary,
                        theme.colorScheme.primary.withValues(alpha: 0.8),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.send, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
