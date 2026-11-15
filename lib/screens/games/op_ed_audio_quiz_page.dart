import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

/// FEAT-GAME-003 — Anime OP/ED Audio Quiz.
///
/// Fetches trending anime with YouTube trailers from AniList (same
/// GraphQL pattern as `OpEdPlayerPage`), plays a 5-second clip of the
/// trailer via a `youtube-nocookie` embed in an [InAppWebView] (the
/// YouTube IFrame API auto-pauses the player after 5s; a Dart-side
/// timer is a fallback in case the API script is blocked), and asks
/// which anime it is from 4 multiple-choice options. Score rewards
/// speed; correct answers build a streak.
class OpEdAudioQuizPage extends StatefulWidget {
  const OpEdAudioQuizPage({super.key});

  @override
  State<OpEdAudioQuizPage> createState() => _OpEdAudioQuizPageState();
}

class _QuizAnime {
  const _QuizAnime({required this.title, required this.youtubeId});

  final String title;
  final String youtubeId;
}

class _Question {
  const _Question({required this.answer, required this.options});

  final _QuizAnime answer;

  /// Exactly 4 titles, including [answer.title], shuffled.
  final List<String> options;
}

class _OpEdAudioQuizPageState extends State<OpEdAudioQuizPage> {
  static const String _anilistBase = 'https://graphql.anilist.co';
  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  static const int _questionCount = 10;
  static const Duration _clipLength = Duration(seconds: 5);
  static const Duration _answerTimeLeft = Duration(seconds: 15);

  final Random _rng = Random();

  bool _loading = true;
  String? _error;
  List<_Question> _questions = const [];
  int _round = 0;

  int _score = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _correctCount = 0;
  String? _selected;
  bool _revealed = false;
  bool _finished = false;

  InAppWebViewController? _webViewController;
  Timer? _clipTimer;
  Timer? _answerTimer;
  double _answerFraction = 1.0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadQuestions());
  }

  @override
  void dispose() {
    _clipTimer?.cancel();
    _answerTimer?.cancel();
    super.dispose();
  }

  // ── AniList ──────────────────────────────────────────────────────────

  Future<void> _loadQuestions() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    const query = r'''
      query($perPage: Int) {
        Page(perPage: $perPage) {
          media(type: ANIME, sort: TRENDING_DESC) {
            id
            title { romaji english }
            trailer { youtubeId }
          }
        }
      }
    ''';
    try {
      final resp = await secureHttpClient
          .post(
            Uri.parse(_anilistBase),
            headers: _headers,
            body: jsonEncode({
              'query': query,
              'variables': {'perPage': 50},
            }),
          )
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) {
        throw Exception('AniList HTTP ${resp.statusCode}');
      }
      final decoded = jsonDecode(resp.body);
      if (decoded is! Map<String, dynamic>) {
        throw Exception('Unexpected AniList response');
      }
      final media =
          (decoded['data']?['Page'] as Map<String, dynamic>?)?['media']
              as List? ??
          [];
      final seenIds = <String>{};
      final pool = <_QuizAnime>[];
      for (final value in media.whereType<Map<String, dynamic>>()) {
        final trailer = value['trailer'] as Map<String, dynamic>?;
        final youtubeId = trailer?['youtubeId'] as String?;
        if (youtubeId == null || youtubeId.isEmpty) continue;
        final id = '${value['id']}';
        if (!seenIds.add(id)) continue;
        final titleMap = value['title'] as Map<String, dynamic>? ?? {};
        final title =
            titleMap['english'] as String? ??
            titleMap['romaji'] as String? ??
            'Unknown';
        pool.add(_QuizAnime(title: title, youtubeId: youtubeId));
      }
      if (pool.length < 4) {
        throw Exception(
          'Not enough anime with trailers (found ${pool.length}, need 4)',
        );
      }
      if (!mounted) return;
      setState(() {
        _questions = _buildQuestions(pool);
        _round = 0;
        _score = 0;
        _streak = 0;
        _bestStreak = 0;
        _correctCount = 0;
        _selected = null;
        _revealed = false;
        _finished = false;
        _loading = false;
      });
      _startAnswerTimer();
    } catch (e, st) {
      AppLogger.debug('OpEdQuiz', 'load failed: $e', e, st);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load quiz: $e';
      });
    }
  }

  List<_Question> _buildQuestions(List<_QuizAnime> pool) {
    final shuffled = [...pool]..shuffle(_rng);
    final count = min(_questionCount, shuffled.length);
    final questions = <_Question>[];
    for (var i = 0; i < count; i++) {
      final answer = shuffled[i];
      final distractors = pool.where((a) => a.title != answer.title).toList()
        ..shuffle(_rng);
      final options = [answer.title, ...distractors.take(3).map((a) => a.title)]
        ..shuffle(_rng);
      questions.add(_Question(answer: answer, options: options));
    }
    return questions;
  }

  // ── Clip playback (5s, youtube-nocookie embed + IFrame API) ──────────

  InAppWebViewInitialData _clipData(String youtubeId) {
    final html =
        '''
<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html,body{margin:0;padding:0;background:#000;height:100%}
#player{width:100%;height:100%}
</style></head><body>
<div id="player"></div>
<script src="https://www.youtube.com/iframe_api"></script>
<script>
var player;
window.__stopClip = function(){ if (player) { try { player.pauseVideo(); } catch(e) { /* player may be unready */ } } };
function onYouTubeIframeAPIReady() {
  player = new YT.Player('player', {
    videoId: '$youtubeId',
    playerVars: {start: 0, autoplay: 1, controls: 0, rel: 0, modestbranding: 1, playsinline: 1},
    events: {
      onReady: function(e) {
        e.target.playVideo();
        setTimeout(function(){ window.__stopClip(); }, 5000);
      }
    }
  });
}
</script>
</body></html>
''';
    return InAppWebViewInitialData(
      data: html,
      baseUrl: WebUri('https://www.youtube-nocookie.com/'),
      encoding: 'utf-8',
    );
  }

  void _scheduleClipStop() {
    _clipTimer?.cancel();
    _clipTimer = Timer(_clipLength, () async {
      // Fallback in case the in-page IFrame API timer did not fire.
      try {
        await _webViewController?.evaluateJavascript(
          source: 'window.__stopClip && window.__stopClip();',
        );
      } catch (e, st) {
        AppLogger.debug('OpEdQuiz', 'clip stop failed: $e', e, st);
      }
    });
  }

  // ── Timers / answering ───────────────────────────────────────────────

  void _startAnswerTimer() {
    _answerTimer?.cancel();
    _answerFraction = 1.0;
    final totalMs = _answerTimeLeft.inMilliseconds;
    final start = DateTime.now();
    _answerTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      final elapsed = DateTime.now().difference(start).inMilliseconds;
      final fraction = (1 - elapsed / totalMs).clamp(0.0, 1.0);
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _answerFraction = fraction);
      if (fraction <= 0) {
        timer.cancel();
        _answer(null); // Timeout counts as wrong.
      }
    });
  }

  void _answer(String? choice) {
    if (_revealed || _finished) return;
    _answerTimer?.cancel();
    _clipTimer?.cancel();
    unawaited(
      _webViewController?.evaluateJavascript(
        source: 'window.__stopClip && window.__stopClip();',
      ),
    );
    final correct = choice != null && choice == _current.answer.title;
    setState(() {
      _selected = choice;
      _revealed = true;
      if (correct) {
        _correctCount++;
        _streak++;
        if (_streak > _bestStreak) _bestStreak = _streak;
        // Speed bonus: up to +50 points for answering instantly.
        _score += 100 + (_answerFraction * 50).round();
      } else {
        _streak = 0;
      }
    });
  }

  void _next() {
    if (_round + 1 >= _questions.length) {
      setState(() => _finished = true);
      return;
    }
    setState(() {
      _round++;
      _selected = null;
      _revealed = false;
    });
    _startAnswerTimer();
  }

  _Question get _current => _questions[_round];

  // ── UI ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('OP/ED Audio Quiz')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _buildError()
          : _finished
          ? _buildResult()
          : _buildQuiz(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: _loadQuestions, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }

  Widget _buildQuiz() {
    final q = _current;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Round ${_round + 1}/${_questions.length}'),
              const Spacer(),
              Text('Score: $_score'),
              const SizedBox(width: 12),
              Text('Streak: $_streak'),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: _answerFraction,
            minHeight: 6,
            backgroundColor: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest,
          ),
          const SizedBox(height: 4),
          Text(
            _revealed ? 'Revealed' : 'Listen, then pick the anime!',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: InAppWebView(
                key: ValueKey('${q.answer.youtubeId}-$_round'),
                initialData: _clipData(q.answer.youtubeId),
                initialSettings: InAppWebViewSettings(
                  javaScriptEnabled: true,
                  mediaPlaybackRequiresUserGesture: false,
                  allowsInlineMediaPlayback: true,
                  domStorageEnabled: true,
                  mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
                ),
                onWebViewCreated: (controller) {
                  _webViewController = controller;
                  _scheduleClipStop();
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final option in q.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _optionButton(q, option),
            ),
          if (_revealed) ...[
            const SizedBox(height: 8),
            Text(
              _selected == q.answer.title
                  ? 'Correct! +${100 + (_answerFraction * 50).round()} pts'
                  : _selected == null
                  ? 'Time up! It was ${q.answer.title}'
                  : 'Wrong — it was ${q.answer.title}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _next,
              child: Text(
                _round + 1 >= _questions.length ? 'See results' : 'Next',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _optionButton(_Question q, String option) {
    final isAnswer = option == q.answer.title;
    final isSelected = option == _selected;
    Color? background;
    if (_revealed && isAnswer) {
      background = Colors.green.shade700;
    } else if (_revealed && isSelected && !isAnswer) {
      background = Colors.red.shade700;
    }
    return OutlinedButton(
      onPressed: _revealed ? null : () => _answer(option),
      style: OutlinedButton.styleFrom(
        backgroundColor: background,
        foregroundColor: background != null ? Colors.white : null,
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      child: Text(option, textAlign: TextAlign.center),
    );
  }

  Widget _buildResult() {
    final total = _questions.length;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Quiz complete!',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            Text(
              'Score: $_score',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text('Correct: $_correctCount/$total'),
            Text('Best streak: $_bestStreak'),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _loadQuestions,
              child: const Text('Play again'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back'),
            ),
          ],
        ),
      ),
    );
  }
}
