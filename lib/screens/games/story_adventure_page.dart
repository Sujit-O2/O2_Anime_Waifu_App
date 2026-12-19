import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/core/async/safe_async.dart';
import 'package:anime_waifu/models/waifu_profile.dart';

class StoryAdventurePage extends StatefulWidget {
  const StoryAdventurePage({super.key});
  @override
  State<StoryAdventurePage> createState() => _StoryAdventurePageState();
}

class _StoryScenario {
  final String id;
  final String emoji;
  final String title;
  final String description;
  final Color color;

  const _StoryScenario({
    required this.id,
    required this.emoji,
    required this.title,
    required this.description,
    required this.color,
  });
}

class _StoryAdventurePageState extends State<StoryAdventurePage>
    with SingleTickerProviderStateMixin {
  static const _scenarios = [
    _StoryScenario(
      id: 'space',
      emoji: '🚀',
      title: 'Space Mission',
      description:
          'You and your companion explore uncharted territory together.',
      color: Colors.indigo,
    ),
    _StoryScenario(
      id: 'cafe',
      emoji: '☕',
      title: 'Rainy Café Day',
      description: 'A peaceful date at a cosy café while rain falls outside.',
      color: Colors.brown,
    ),
    _StoryScenario(
      id: 'beach',
      emoji: '🌊',
      title: 'Beach Adventure',
      description: 'A summer day exploring a secret beach together.',
      color: Colors.blue,
    ),
    _StoryScenario(
      id: 'festival',
      emoji: '🏮',
      title: 'Night Festival',
      description: 'Wandering hand in hand through a magical lantern festival.',
      color: Colors.deepOrange,
    ),
    _StoryScenario(
      id: 'survival',
      emoji: '🌲',
      title: 'Forest Survival',
      description: 'Lost together in a magical forest, you find a way forward.',
      color: Colors.green,
    ),
    _StoryScenario(
      id: 'library',
      emoji: '📚',
      title: 'Magical Library',
      description: 'Exploring an enchanted library full of impossible books.',
      color: Colors.teal,
    ),
  ];

  _StoryScenario? _selected;
  List<Map<String, String>> _storyMessages = [];
  bool _loading = false;
  String _userChoice = '';
  bool _started = false;
  late AnimationController _animCtrl;

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('story_adventure'));
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _loadStory();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  static const _storyKey = 'story_adventure_v1';

  Future<void> _loadStory() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString(_storyKey);
    if (raw != null) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        final scenId = data['scenarioId'] as String?;
        if (scenId != null) {
          if (!mounted) return;
          setState(() {
            _selected = _scenarios.isNotEmpty
                ? _scenarios.firstWhere(
                    (s) => s.id == scenId,
                    orElse: () => _scenarios[0],
                  )
                : null;
            _storyMessages = (data['messages'] as List<dynamic>)
                .map((e) => Map<String, String>.from(e as Map))
                .toList();
            _started = _storyMessages.isNotEmpty;
          });
        }
      } catch (e, st) {
        if (kDebugMode) AppLogger.error('Auto', '', e, st);
      }
    }
  }

  Future<void> _saveStory() async {
    final prefs = PrefsCache.instance;
    await prefs.setString(
      _storyKey,
      jsonEncode({'scenarioId': _selected?.id, 'messages': _storyMessages}),
    );
  }

  Future<void> _startStory(_StoryScenario scenario) async {
    setState(() {
      _selected = scenario;
      _storyMessages = [];
      _started = true;
      _loading = true;
    });
    try {
      final systemPrompt =
          'You are ${WaifuProfiles.current.name}, the user’s companion. '
          'You are narrating an interactive story called "${scenario.title}". '
          'Setting: ${scenario.description} '
          'Start the story with 2-3 vivid sentences, then present 3 short choices for the user labeled A, B, and C. '
          'Format choices as: "A) ...", "B) ...", "C) ..." on new lines.';
      final reply = await ApiService().sendConversation([
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': 'Begin the story!'},
      ]);
      if (!mounted) return;
      setState(() {
        _storyMessages.add({'role': 'assistant', 'content': reply});
      });
      safeUnawaited(
        () => AffectionService.instance.addPoints(2),
        context: 'story_adventure_page.addPoints',
      );
      await _saveStory();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _storyMessages.add({
          'role': 'assistant',
          'content': 'Something interrupted our adventure... Try again!',
        });
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendChoice(String choice) async {
    if (choice.trim().isEmpty) return;
    setState(() {
      _storyMessages.add({'role': 'user', 'content': choice});
      _loading = true;
      _userChoice = '';
    });
    try {
      final systemPrompt =
          'You are ${WaifuProfiles.current.name}, narrating "${_selected!.title}". '
          'Continue the interactive story based on the user\'s choice. '
          'Write 2-3 sentences advancing the plot, then present 3 new choices labeled A, B, C. '
          'Keep the story going for at least 5 exchanges. After that, you may end it with a sweet conclusion.';
      final msgs = [
        {'role': 'system', 'content': systemPrompt},
        ..._storyMessages,
      ];
      final reply = await ApiService().sendConversation(msgs);
      if (!mounted) return;
      setState(() {
        _storyMessages.add({'role': 'assistant', 'content': reply});
      });
      safeUnawaited(
        () => AffectionService.instance.addPoints(1),
        context: 'story_adventure_page.addPoints',
      );
      await _saveStory();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _storyMessages.add({
          'role': 'assistant',
          'content': 'The adventure pauses... Try again!',
        });
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _resetStory() {
    setState(() {
      _selected = null;
      _storyMessages = [];
      _started = false;
      _userChoice = '';
    });
    PrefsCache.instance.remove(_storyKey);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white.withValues(alpha: 0.7),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _started && _selected != null
              ? '${_selected!.emoji} ${_selected!.title}'
              : 'STORY ADVENTURE',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
        centerTitle: true,
        actions: [
          if (_started)
            IconButton(
              icon: Icon(
                Icons.refresh_rounded,
                color: Colors.white.withValues(alpha: 0.38),
              ),
              onPressed: _resetStory,
              tooltip: 'New Story',
            ),
        ],
      ),
      body: _started ? _buildStoryView() : _buildScenarioPicker(),
    );
  }

  Widget _buildScenarioPicker() {
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.1,
      ),
      itemCount: _scenarios.length,
      itemBuilder: (ctx, i) {
        final s = _scenarios[i];
        return GestureDetector(
          onTap: () => _startStory(s),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: s.color.withValues(alpha: 0.1),
              border: Border.all(color: s.color.withValues(alpha: 0.3)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(s.emoji, style: const TextStyle(fontSize: 32)),
                const SizedBox(height: 8),
                Text(
                  s.title,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  s.description,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.38),
                    fontSize: 10,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStoryView() {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            children: [
              ..._storyMessages.map((msg) {
                final isUser = msg['role'] == 'user';
                return Container(
                  margin: EdgeInsets.only(
                    top: 8,
                    left: isUser ? 40 : 0,
                    right: isUser ? 0 : 40,
                  ),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: isUser
                        ? Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.15)
                        : Colors.white.withValues(alpha: 0.04),
                    border: Border.all(
                      color: isUser
                          ? Theme.of(
                              context,
                            ).colorScheme.primary.withValues(alpha: 0.3)
                          : Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Text(
                    msg['content'] ?? '',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 13,
                      height: 1.6,
                    ),
                  ),
                );
              }),
              if (_loading)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${WaifuProfiles.current.name} is weaving the story~',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(
                            alpha: 0.38,
                          ) /* TODO(i18n) */,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // Input area
        if (!_loading)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.white.withValues(alpha: 0.05),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: TextField(
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                      cursorColor: Theme.of(context).colorScheme.primary,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        hintText: 'Type A, B, C or a custom choice…',
                        hintStyle: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.24),
                          fontSize: 13,
                        ),
                      ),
                      onChanged: (v) => _userChoice = v,
                      onSubmitted: (v) => _sendChoice(v),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _sendChoice(_userChoice),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          Theme.of(context).colorScheme.primary,
                          Theme.of(context).colorScheme.secondary,
                        ],
                      ),
                    ),
                    child: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 18,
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
