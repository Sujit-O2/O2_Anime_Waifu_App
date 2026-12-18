import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/di/service_locator.dart';
import 'dart:async' show unawaited;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';

/// AI Writing Coach — Analyze and improve your writing with Groq AI-powered feedback.
/// Falls back to local heuristics when no API key is configured.
class AIWritingCoachPage extends StatefulWidget {
  const AIWritingCoachPage({super.key});
  @override
  State<AIWritingCoachPage> createState() => _AIWritingCoachPageState();
}

enum DiffSegmentType { added, removed, unchanged }

class _DiffSegment {
  final DiffSegmentType type;
  final String text;
  const _DiffSegment(this.type, this.text);
}

class _WordDiffResult {
  final List<_DiffSegment> segments;
  final int added;
  final int removed;
  final int unchanged;
  const _WordDiffResult({
    required this.segments,
    required this.added,
    required this.removed,
    required this.unchanged,
  });
}

class _AIWritingCoachPageState extends State<AIWritingCoachPage>
    with SingleTickerProviderStateMixin {
  final _inputCtrl = TextEditingController();
  final _focusNode = FocusNode();
  late AnimationController _fadeCtrl;
  List<Map<String, dynamic>> _history = [];
  Map<String, dynamic>? _currentAnalysis;
  bool _analyzing = false;
  String _selectedMode = 'General';
  bool _usedAi = false;

  static const List<Map<String, String>> _analysisModes = [
    {'label': 'General', 'icon': '✨', 'desc': 'Overall writing feedback'},
    {'label': 'Grammar', 'icon': '📝', 'desc': 'Fix grammar & punctuation'},
    {'label': 'Clarity', 'icon': '💡', 'desc': 'Improve clarity & readability'},
    {'label': 'Tone', 'icon': '🎭', 'desc': 'Adjust tone & style'},
    {'label': 'Concise', 'icon': '✂️', 'desc': 'Reduce wordiness'},
    {'label': 'Creative', 'icon': '🎨', 'desc': 'Enhance creative expression'},
  ];

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('ai_writing_coach'));
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _loadHistory();
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _focusNode.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final p = PrefsCache.instance;
    try {
      final raw = p.getString('writing_coach_history') ?? '[]';
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _history = decoded
            .whereType<Map<dynamic, dynamic>>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[WritingCoach] Load failed: $e');
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveHistory() async {
    final p = PrefsCache.instance;
    await p.setString('writing_coach_history', jsonEncode(_history));
  }

  // ── Main analyze: tries Groq API first, falls back to local heuristics ──

  Future<void> _analyze() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _analyzing) return;

    setState(() {
      _analyzing = true;
      _currentAnalysis = null;
      _usedAi = false;
    });
    _focusNode.unfocus();
    HapticGate.run(HapticFeedback.mediumImpact);

    Map<String, dynamic> analysis;
    try {
      analysis = await _callAiApi(text, _selectedMode);
      _usedAi = true;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[WritingCoach] API failed, using local: $e');
      analysis = _performLocalAnalysis(text, _selectedMode);
      _usedAi = false;
    }

    if (!mounted) return;
    setState(() {
      _currentAnalysis = analysis;
      _analyzing = false;
    });
    _fadeCtrl.forward(from: 0);

    _history.insert(0, {
      'text': text,
      'mode': _selectedMode,
      'score': analysis['score'],
      'feedback': analysis['summary'],
      'ai': _usedAi,
      'time': DateTime.now().millisecondsSinceEpoch,
    });
    if (_history.length > 50) _history = _history.sublist(0, 50);
    await _saveHistory();
  }

  // ── Groq API call ────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> _callAiApi(String text, String mode) async {
    final apiKey = sl<AppConfig>().groqApiKey;
    if (apiKey.isEmpty) throw Exception('No API key configured');

    final modeInstructions = {
      'General':
          'Provide overall writing feedback covering grammar, clarity, tone, and conciseness.',
      'Grammar':
          'Focus exclusively on grammar, punctuation, and spelling errors. List each issue found.',
      'Clarity':
          'Focus on clarity and readability. Identify confusing sentences and suggest clearer alternatives.',
      'Tone':
          'Analyze the tone and style. Suggest adjustments for consistency and impact.',
      'Concise':
          'Identify wordiness and suggest more concise alternatives. Reduce unnecessary words.',
      'Creative':
          'Evaluate creative expression. Suggest ways to make the writing more vivid and engaging.',
    };

    final systemPrompt =
        '''You are an expert writing coach. Analyze the user's writing and provide feedback.

${modeInstructions[mode] ?? modeInstructions['General']}

Respond ONLY with valid JSON (no markdown fences) in this format:
{
  "score": <int 0-100>,
  "summary": "<1-2 sentence assessment>",
  "suggestions": ["<suggestion 1>", "<suggestion 2>"],
  "strengths": ["<strength 1>", "<strength 2>"],
  "improved_version": "<optional polished version of the text>"
}

Score guidelines:
- 90-100: Excellent, publication-ready
- 70-89: Good, minor improvements needed
- 50-69: Average, several issues to address
- Below 50: Needs significant work

Keep suggestions and strengths to 2-4 items each. Be specific and actionable.''';

    final response = await secureHttpClient
        .post(
          Uri.parse(ApiConfig.groqChatUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': 'openai/gpt-oss-120b',
            'messages': AiRequestContextLimiter.limitConversationText([
              {'role': 'system', 'content': systemPrompt},
              {'role': 'user', 'content': text},
            ]),
            'temperature': 0.3,
            'max_tokens': 1024,
          }),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('API error ${response.statusCode}');
    }

    final decodedBody = jsonDecode(response.body);
    if (decodedBody is! Map) {
      throw Exception('Invalid API response format');
    }
    final json = Map<String, dynamic>.from(decodedBody);
    final choices = json['choices'];
    String respContent = '';
    if (choices is List && choices.isNotEmpty) {
      final firstChoice = choices.first;
      if (firstChoice is Map) {
        final message = firstChoice['message'];
        if (message is Map) {
          respContent = message['content']?.toString() ?? '';
        }
      }
    }
    if (respContent.isEmpty) throw Exception('Empty API response');

    // Strip markdown fences if the model wrapped the JSON
    var clean = respContent.trim();
    if (clean.startsWith('```')) {
      clean = clean.replaceFirst(RegExp(r'^```\w*\n?'), '');
      clean = clean.replaceFirst(RegExp(r'\n?```$'), '');
    }
    final decodedAi = jsonDecode(clean);
    final aiJson = decodedAi is Map
        ? Map<String, dynamic>.from(decodedAi)
        : <String, dynamic>{};

    final words = text
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final sentences = text
        .split(RegExp(r'[.!?]+'))
        .where((s) => s.trim().isNotEmpty)
        .toList();

    final rawSuggestions = aiJson['suggestions'];
    final suggestions = rawSuggestions is List
        ? rawSuggestions.map((e) => e.toString()).toList()
        : <String>[];

    final rawStrengths = aiJson['strengths'];
    final strengths = rawStrengths is List
        ? rawStrengths.map((e) => e.toString()).toList()
        : <String>[];

    return {
      'score': ((aiJson['score'] as num?)?.toInt() ?? 70).clamp(0, 100),
      'summary': aiJson['summary']?.toString() ?? 'Analysis complete.',
      'suggestions': suggestions,
      'strengths': strengths,
      'improved_version': aiJson['improved_version']?.toString(),
      'stats': {
        'words': words.length,
        'sentences': sentences.length,
        'avgWordsPerSentence': sentences.isEmpty
            ? 0
            : (words.length / sentences.length).round(),
        'uniqueWords': words.map((w) => w.toLowerCase()).toSet().length,
      },
      'mode': mode,
    };
  }

  // ── Local heuristic fallback (used when API is unavailable) ──────────────

  Map<String, dynamic> _performLocalAnalysis(String text, String mode) {
    final words = text
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final sentences = text
        .split(RegExp(r'[.!?]+'))
        .where((s) => s.trim().isNotEmpty)
        .toList();
    final avgWordsPerSentence = sentences.isEmpty
        ? 0.0
        : words.length / sentences.length;

    int score = 70;
    final suggestions = <String>[];
    final strengths = <String>[];

    if (words.length < 10) {
      suggestions.add(
        'Your text is quite short. Consider expanding for more impact.',
      );
      score -= 10;
    } else if (words.length > 300) {
      suggestions.add('Long text detected. Break it into shorter paragraphs.');
    } else {
      strengths.add('Good text length for readability.');
      score += 5;
    }

    if (avgWordsPerSentence > 25) {
      suggestions.add(
        'Avg sentence length is ${avgWordsPerSentence.round()} words. Try shorter sentences.',
      );
      score -= 10;
    } else if (avgWordsPerSentence > 0 && avgWordsPerSentence < 15) {
      strengths.add('Nice sentence length — easy to read.');
      score += 5;
    }

    final lowerWords = words.map((w) => w.toLowerCase()).toList();
    final uniqueWords = lowerWords.toSet();
    final repetitionRatio = 1 - (uniqueWords.length / words.length);
    if (repetitionRatio > 0.3) {
      suggestions.add(
        'High word repetition (${(repetitionRatio * 100).round()}%). Use synonyms.',
      );
      score -= 10;
    } else {
      strengths.add('Good vocabulary variety.');
      score += 5;
    }

    if (!text.contains(RegExp(r'[.!?]$')) && words.length > 5) {
      suggestions.add('Missing ending punctuation.');
      score -= 5;
    }

    switch (mode) {
      case 'Grammar':
        if (text.contains(RegExp(r'\s{2,}'))) {
          suggestions.add('Extra spaces detected between words.');
          score -= 5;
        }
        if (text.isNotEmpty && text[0] == text[0].toUpperCase()) {
          strengths.add('Proper sentence capitalization.');
        }
        break;
      case 'Clarity':
        if (avgWordsPerSentence > 20) {
          suggestions.add('For clarity, aim for sentences under 20 words.');
          score -= 5;
        }
        if (text.contains(
          RegExp(
            r'\b(very|really|quite|just|actually)\b',
            caseSensitive: false,
          ),
        )) {
          suggestions.add(
            'Filler words detected. Removing them strengthens writing.',
          );
          score -= 5;
        }
        break;
      case 'Tone':
        if (text.contains(
          RegExp(r'\b(maybe|perhaps|sort of|kind of)\b', caseSensitive: false),
        )) {
          suggestions.add('Hedging language detected. Be more direct.');
          score -= 5;
        }
        break;
      case 'Concise':
        if (text.contains(
          RegExp(
            r'\b(in order to|due to the fact that|at this point in time)\b',
            caseSensitive: false,
          ),
        )) {
          suggestions.add('Wordy phrases detected. Use shorter alternatives.');
          score -= 10;
        }
        break;
      case 'Creative':
        if (words.length > 20) {
          strengths.add('Good foundation for creative expression.');
          score += 5;
        }
        break;
      default:
        if (words.length > 20) strengths.add('Solid text length.');
        break;
    }

    score = score.clamp(0, 100);

    return {
      'score': score,
      'summary': suggestions.isEmpty
          ? 'Great writing! No major issues found.'
          : suggestions.join('\n'),
      'suggestions': suggestions,
      'strengths': strengths,
      'stats': {
        'words': words.length,
        'sentences': sentences.length,
        'avgWordsPerSentence': avgWordsPerSentence.round(),
        'uniqueWords': uniqueWords.length,
      },
      'mode': mode,
    };
  }

  // ── UI ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return FeaturePageV2(
      title: 'AI WRITING COACH',
      subtitle: '${_history.length} analyses',
      onBack: () => Navigator.pop(context),
      actions: [
        GestureDetector(
          onTap: _loadHistory,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: Icon(
              Icons.history_rounded,
              color: Colors.white.withValues(alpha: 0.38),
              size: 20,
            ),
          ),
        ),
      ],
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Mode selector
          SizedBox(
            height: 48,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _analysisModes.length,
              itemBuilder: (ctx, i) {
                final mode = _analysisModes[i];
                final modeLabel = mode['label'] ?? '';
                final selected = _selectedMode == modeLabel;
                return GestureDetector(
                  onTap: () => setState(() => _selectedMode = modeLabel),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.cyanAccent.withValues(alpha: 0.15)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? Colors.cyanAccent.withValues(alpha: 0.5)
                            : Colors.white12,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '${mode['icon']} ${mode['label']}',
                        style: GoogleFonts.outfit(
                          color: selected
                              ? Colors.cyanAccent
                              : Colors.white.withValues(alpha: 0.54),
                          fontSize: 12,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          // Input area
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white12),
              ),
              child: TextField(
                controller: _inputCtrl,
                focusNode: _focusNode,
                maxLines: 6,
                minLines: 4,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.5,
                ),
                cursorColor: Colors.cyanAccent,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(16),
                  hintText: 'Paste or type your text here...',
                  hintStyle: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.24),
                  ),
                  suffixIcon: _inputCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.clear_rounded,
                            color: Colors.white.withValues(alpha: 0.24),
                            size: 18,
                          ),
                          onPressed: () {
                            _inputCtrl.clear();
                            setState(() => _currentAnalysis = null);
                          },
                        )
                      : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Analyze button
          GestureDetector(
            onTap: _inputCtrl.text.trim().isEmpty || _analyzing
                ? null
                : _analyze,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  gradient: _inputCtrl.text.trim().isNotEmpty && !_analyzing
                      ? const LinearGradient(
                          colors: [Color(0xFF00BCD4), Color(0xFF0097A7)],
                        )
                      : null,
                  color: _inputCtrl.text.trim().isEmpty || _analyzing
                      ? Colors.white.withValues(alpha: 0.06)
                      : null,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _inputCtrl.text.trim().isNotEmpty && !_analyzing
                        ? Colors.cyanAccent.withValues(alpha: 0.4)
                        : Colors.white12,
                  ),
                ),
                child: Center(
                  child: _analyzing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.cyanAccent,
                          ),
                        )
                      : Text(
                          'Analyze Writing',
                          style: GoogleFonts.outfit(
                            color: _inputCtrl.text.trim().isNotEmpty
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.24),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Results
          if (_currentAnalysis != null) ...[
            FadeTransition(
              opacity: _fadeCtrl,
              child: _buildAnalysisResults(_currentAnalysis!),
            ),
          ],
          // History
          if (_currentAnalysis == null && _history.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Recent Analyses',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.38),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ...List.generate(_history.length.clamp(0, 5), (i) {
              final h = _history[i];
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 3,
                ),
                child: GlassCard(
                  child: Row(
                    children: [
                      Text(
                        h['mode']?.toString() ?? '',
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          h['text']?.toString() ?? '',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.54),
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (h['ai'] == true)
                        const Padding(
                          padding: EdgeInsets.only(right: 6),
                          child: Icon(
                            Icons.auto_awesome,
                            color: Colors.cyanAccent,
                            size: 12,
                          ),
                        ),
                      Text(
                        '${(h['score'] as num?)?.toInt() ?? 0}/100',
                        style: GoogleFonts.outfit(
                          color: _scoreColor((h['score'] as num?)?.toInt() ?? 0),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Color _scoreColor(int score) {
    if (score >= 80) return Colors.greenAccent;
    if (score >= 60) return Colors.amberAccent;
    return Colors.redAccent;
  }

  Widget _buildAnalysisResults(Map<String, dynamic> analysis) {
    final score = (analysis['score'] as num?)?.toInt() ?? 0;
    final rawSuggestions = analysis['suggestions'];
    final suggestions = rawSuggestions is List
        ? rawSuggestions.map((e) => e.toString()).toList()
        : <String>[];
    final rawStrengths = analysis['strengths'];
    final strengths = rawStrengths is List
        ? rawStrengths.map((e) => e.toString()).toList()
        : <String>[];
    final stats = analysis['stats'] is Map
        ? Map<String, dynamic>.from(analysis['stats'] as Map)
        : <String, dynamic>{};
    final improved = analysis['improved_version']?.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Score card
          GlassCard(
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: score / 100,
                        strokeWidth: 5,
                        backgroundColor: Colors.white12,
                        color: _scoreColor(score),
                      ),
                      Text(
                        '$score',
                        style: GoogleFonts.outfit(
                          color: _scoreColor(score),
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Writing Score',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.54),
                              fontSize: 11,
                            ),
                          ),
                          if (_usedAi) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.cyanAccent.withValues(
                                  alpha: 0.15,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'AI',
                                style: GoogleFonts.outfit(
                                  color: Colors.cyanAccent,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _statChip('${stats['words'] ?? 0} words'),
                          const SizedBox(width: 6),
                          _statChip('${stats['sentences'] ?? 0} sent.'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Diff view: original vs improved
          if (improved != null && improved.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildDiffView(_inputCtrl.text.trim(), improved),
          ],
          // Strengths
          if (strengths.isNotEmpty) ...[
            const SizedBox(height: 10),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        color: Colors.greenAccent,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Strengths',
                        style: GoogleFonts.outfit(
                          color: Colors.greenAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...strengths.map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $s',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.54),
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          // Suggestions
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: 10),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.lightbulb_outline_rounded,
                        color: Colors.amberAccent,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Suggestions',
                        style: GoogleFonts.outfit(
                          color: Colors.amberAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...suggestions.map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $s',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.54),
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Diff view: side-by-side original vs improved ──────────────────────

  Widget _buildDiffView(String original, String improved) {
    final diff = _computeWordDiff(original, improved);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.compare_arrows_rounded,
                color: Colors.greenAccent,
                size: 16,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Original → Improved',
                  style: GoogleFonts.outfit(
                    color: Colors.greenAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  HapticGate.run(HapticFeedback.mediumImpact);
                  _inputCtrl.text = improved;
                  _inputCtrl.selection = TextSelection.fromPosition(
                    TextPosition(offset: improved.length),
                  );
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Improved version loaded! Tap Analyze to refine further.',
                        style: GoogleFonts.outfit(fontSize: 12),
                      ),
                      backgroundColor: const Color(0xFF1A1830),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.greenAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.greenAccent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.replay_rounded,
                        color: Colors.greenAccent,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Rewrite',
                        style: GoogleFonts.outfit(
                          color: Colors.greenAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Word count & reading time comparison
          _buildComparisonStats(original, improved),
          const SizedBox(height: 10),
          // Original text
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.redAccent.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.redAccent.withValues(alpha: 0.15),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ORIGINAL',
                  style: GoogleFonts.outfit(
                    color: Colors.redAccent.withValues(alpha: 0.7),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  original,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.54),
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Arrow
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.greenAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${diff.added} added',
                    style: GoogleFonts.outfit(
                      color: Colors.greenAccent,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${diff.removed} removed',
                    style: GoogleFonts.outfit(
                      color: Colors.redAccent.withValues(alpha: 0.7),
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${diff.unchanged} unchanged',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.38),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Improved text with highlights
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.greenAccent.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.greenAccent.withValues(alpha: 0.15),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'IMPROVED',
                  style: GoogleFonts.outfit(
                    color: Colors.greenAccent.withValues(alpha: 0.7),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 0,
                  runSpacing: 2,
                  children: diff.segments.map((seg) {
                    if (seg.type == DiffSegmentType.added) {
                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.greenAccent.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        child: Text(
                          seg.text,
                          style: GoogleFonts.outfit(
                            color: Colors.greenAccent,
                            fontSize: 13,
                            height: 1.6,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    } else if (seg.type == DiffSegmentType.removed) {
                      return const SizedBox.shrink(); // Hidden in improved view
                    }
                    return Text(
                      seg.text,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.54),
                        fontSize: 13,
                        height: 1.6,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonStats(String original, String improved) {
    final origWords = original
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
    final impWords = improved
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
    final origReadingTime = (origWords / 250).ceil();
    final impReadingTime = (impWords / 250).ceil();
    final wordDiff = impWords - origWords;
    final wordDiffPct = origWords > 0
        ? ((wordDiff / origWords) * 100).round()
        : 0;

    return Row(
      children: [
        _diffStatChip(
          '$origWords words',
          '~${origReadingTime}min read',
          Colors.white.withValues(alpha: 0.54),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Icon(
            Icons.arrow_forward_rounded,
            color: Colors.greenAccent.withValues(alpha: 0.5),
            size: 14,
          ),
        ),
        _diffStatChip(
          '$impWords words',
          '~${impReadingTime}min read',
          Colors.greenAccent,
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: wordDiff > 0
                ? Colors.greenAccent.withValues(alpha: 0.1)
                : wordDiff < 0
                ? Colors.redAccent.withValues(alpha: 0.1)
                : Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '${wordDiff > 0 ? '+' : ''}$wordDiff words (${wordDiffPct > 0 ? '+' : ''}$wordDiffPct%)',
            style: GoogleFonts.outfit(
              color: wordDiff > 0
                  ? Colors.greenAccent
                  : wordDiff < 0
                  ? Colors.redAccent.withValues(alpha: 0.8)
                  : Colors.white.withValues(alpha: 0.38),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _diffStatChip(String label, String sub, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            sub,
            style: GoogleFonts.outfit(
              color: color.withValues(alpha: 0.6),
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  _WordDiffResult _computeWordDiff(String original, String improved) {
    final origWords = original
        .split(RegExp(r'(\s+)'))
        .where((w) => w.isNotEmpty)
        .toList();
    final impWords = improved
        .split(RegExp(r'(\s+)'))
        .where((w) => w.isNotEmpty)
        .toList();

    // Simple LCS-based word diff
    final lcs = _lcs(origWords, impWords);
    final segments = <_DiffSegment>[];
    int oi = 0, ii = 0, li = 0;

    while (oi < origWords.length || ii < impWords.length) {
      if (li < lcs.length &&
          oi < origWords.length &&
          origWords[oi] == lcs[li] &&
          ii < impWords.length &&
          impWords[ii] == lcs[li]) {
        segments.add(_DiffSegment(DiffSegmentType.unchanged, '${lcs[li]} '));
        oi++;
        ii++;
        li++;
      } else if (oi < origWords.length &&
          (li >= lcs.length || origWords[oi] != lcs[li])) {
        segments.add(
          _DiffSegment(DiffSegmentType.removed, '${origWords[oi]} '),
        );
        oi++;
      } else if (ii < impWords.length &&
          (li >= lcs.length || impWords[ii] != lcs[li])) {
        segments.add(_DiffSegment(DiffSegmentType.added, '${impWords[ii]} '));
        ii++;
      } else {
        break;
      }
    }

    return _WordDiffResult(
      segments: segments,
      added: segments.where((s) => s.type == DiffSegmentType.added).length,
      removed: segments.where((s) => s.type == DiffSegmentType.removed).length,
      unchanged: segments
          .where((s) => s.type == DiffSegmentType.unchanged)
          .length,
    );
  }

  List<String> _lcs(List<String> a, List<String> b) {
    final m = a.length, n = b.length;
    final dp = List.generate(m + 1, (_) => List.filled(n + 1, 0));
    for (int i = 1; i <= m; i++) {
      for (int j = 1; j <= n; j++) {
        if (a[i - 1] == b[j - 1]) {
          dp[i][j] = dp[i - 1][j - 1] + 1;
        } else {
          dp[i][j] = dp[i - 1][j] > dp[i][j - 1] ? dp[i - 1][j] : dp[i][j - 1];
        }
      }
    }
    // Backtrack
    final result = <String>[];
    int i = m, j = n;
    while (i > 0 && j > 0) {
      if (a[i - 1] == b[j - 1]) {
        result.insert(0, a[i - 1]);
        i--;
        j--;
      } else if (dp[i - 1][j] > dp[i][j - 1]) {
        i--;
      } else {
        j--;
      }
    }
    return result;
  }

  Widget _statChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          color: Colors.white.withValues(alpha: 0.38),
          fontSize: 10,
        ),
      ),
    );
  }
}
