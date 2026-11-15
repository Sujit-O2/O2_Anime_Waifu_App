import 'dart:async' show unawaited;
import 'package:anime_waifu/config/app_palette.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:math';

import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

/// Boss Battles — Anime trivia boss fights with HP bars and power-ups.
class BossBattlePage extends StatefulWidget {
  const BossBattlePage({super.key});
  @override
  State<BossBattlePage> createState() => _BossBattlePageState();
}

class _BossBattlePageState extends State<BossBattlePage>
    with TickerProviderStateMixin {
  int _bossHp = 100, _playerHp = 100;
  int _bossLevel = 1, _streak = 0, _score = 0;
  bool _loading = true, _gameOver = false, _bossDefeated = false;
  String? _currentQ;
  List<String> _options = [];
  String? _correctAnswer;
  String? _selectedAnswer;
  late AnimationController _shakeCtrl;
  late Animation<double> _shakeAnim;

  static const _bosses = [
    _Boss('👹 Goblin Slayer', 80, AppPalette.cFF4CAF50, 'Easy'),
    _Boss('🐉 Shenron', 120, AppPalette.cFFFFC107, 'Medium'),
    _Boss('😈 Sukuna', 160, AppPalette.cFFF44336, 'Hard'),
    _Boss('💀 Muzan', 200, AppPalette.cFF9C27B0, 'Nightmare'),
    _Boss('🌟 Goku Ultra', 250, AppPalette.cFFFF9800, 'God'),
  ];

  _Boss get _currentBoss => _bosses[min(_bossLevel - 1, _bosses.length - 1)];

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('boss_battle'));
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnim = Tween<double>(
      begin: 0,
      end: 10,
    ).animate(CurvedAnimation(parent: _shakeCtrl, curve: Curves.elasticIn));
    _startBoss();
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  Future<void> _startBoss() async {
    setState(() {
      _bossHp = _currentBoss.maxHp;
      _playerHp = 100;
      _bossDefeated = false;
      _gameOver = false;
    });
    await _loadQuestion();
  }

  Future<void> _loadQuestion() async {
    setState(() {
      _loading = true;
      _selectedAnswer = null;
    });
    try {
      final resp = await secureHttpClient
          .get(Uri.parse('https://api.jikan.moe/v4/random/anime'))
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        final anime = decoded is Map<String, dynamic> ? decoded['data'] : null;
        if (anime is! Map) {
          _loadOfflineQuestion();
          if (mounted) setState(() => _loading = false);
          return;
        }
        final title = anime['title']?.toString() ?? 'Unknown';
        final rawGenres = anime['genres'];
        final genres = <String>[];
        if (rawGenres is List) {
          for (final g in rawGenres) {
            if (g is Map && g['name'] != null) {
              genres.add(g['name'].toString());
            }
          }
        }

        int year = 0;
        if (anime['year'] != null) {
          year = int.tryParse(anime['year'].toString()) ?? 0;
        } else if (anime['aired'] is Map) {
          final prop = (anime['aired'] as Map)['prop'];
          if (prop is Map && prop['from'] is Map) {
            final fromYear = (prop['from'] as Map)['year'];
            if (fromYear != null) {
              year = int.tryParse(fromYear.toString()) ?? 0;
            }
          }
        }

        int episodes = 0;
        if (anime['episodes'] != null) {
          episodes = int.tryParse(anime['episodes'].toString()) ?? 0;
        }

        final type = anime['type']?.toString() ?? 'TV';

        final rng = Random();
        final qType = rng.nextInt(4); // 4 possible question types now

        if (qType == 0 && genres.isNotEmpty) {
          _currentQ = 'What genre is "$title"?';
          final correct = genres[rng.nextInt(genres.length)];
          _correctAnswer = correct;
          _options = _generateFakeOptions(correct, [
            'Action',
            'Romance',
            'Comedy',
            'Horror',
            'Sci-Fi',
            'Fantasy',
            'Mystery',
            'Drama',
            'Sports',
            'Slice of Life',
          ]);
        } else if (qType == 1 && year > 0) {
          _currentQ = 'When did "$title" air?';
          _correctAnswer = '$year';
          _options = _generateNumericOptions(year, 3);
        } else if (qType == 2 && episodes > 0 && episodes < 2000) {
          // New episode count question to fix the unused variable
          _currentQ = 'How many episodes does "$title" have?';
          _correctAnswer = '$episodes';
          _options = _generateNumericOptions(
            episodes,
            episodes > 100 ? 50 : (episodes > 24 ? 12 : 3),
          );
        } else {
          _currentQ = '"$title" is a ___?';
          _correctAnswer = type;
          _options = _generateFakeOptions(type, [
            'TV',
            'Movie',
            'OVA',
            'ONA',
            'Special',
          ]);
        }
      } else {
        _loadOfflineQuestion();
      }
    } catch (e, st) {
      if (kDebugMode) AppLogger.error('Auto', '', e, st);
      _loadOfflineQuestion();
    }
    if (mounted) setState(() => _loading = false);
  }

  void _loadOfflineQuestion() {
    final questions = [
      {
        'q': 'What is ${WaifuProfiles.current.name} from?',
        'a': 'Darling in the Franxx',
        'opts': [
          'Darling in the Franxx',
          'Evangelion',
          'Kill la Kill',
          'Code Geass',
        ],
      },
      {
        'q': 'Who is the main character?',
        'a': WaifuProfiles.current.name,
        'opts': [WaifuProfiles.current.name, 'Rem', 'Emilia', 'Asuna'],
      },
      {
        'q': 'What year started anime?',
        'a': '1917',
        'opts': ['1917', '1956', '1970', '1980'],
      },
      {
        'q': 'Anime is from which country?',
        'a': 'Japan',
        'opts': ['Japan', 'China', 'Korea', 'USA'],
      },
    ];
    final q = questions[Random().nextInt(questions.length)];
    _currentQ = q['q']?.toString() ?? '';
    _correctAnswer = q['a']?.toString() ?? '';
    _options = (q['opts'] as List?)?.map((e) => e.toString()).toList() ?? [];
    _options.shuffle();
  }

  List<String> _generateFakeOptions(String correct, List<String> pool) {
    final fakes = pool.where((o) => o != correct).toList()..shuffle();
    final opts = [correct, ...fakes.take(3)];
    opts.shuffle();
    return opts;
  }

  List<String> _generateNumericOptions(int correct, int spread) {
    final rng = Random();
    final opts = <String>{correct.toString()};
    while (opts.length < 4) {
      opts.add('${correct + rng.nextInt(spread * 2 + 1) - spread}');
    }
    return opts.toList()..shuffle();
  }

  void _answer(String ans) {
    if (_selectedAnswer != null) return;
    HapticFeedback.mediumImpact();
    setState(() => _selectedAnswer = ans);

    final correct = ans == _correctAnswer;

    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      setState(() {
        if (correct) {
          final dmg = 20 + (_streak * 5);
          _bossHp = max(0, _bossHp - dmg);
          _streak++;
          _score += 10 * _streak;
          if (_bossHp <= 0) {
            _bossDefeated = true;
            HapticFeedback.heavyImpact();
          }
        } else {
          _playerHp = max(0, _playerHp - 25);
          _streak = 0;
          _shakeCtrl.forward(from: 0);
          if (_playerHp <= 0) {
            _gameOver = true;
            HapticFeedback.heavyImpact();
          }
        }
      });

      if (!_gameOver && !_bossDefeated) _loadQuestion();
    });
  }

  void _nextBoss() {
    setState(() => _bossLevel++);
    _startBoss();
  }

  @override
  Widget build(BuildContext context) {
    final boss = _currentBoss;
    return FeaturePageV2(
      title: 'BOSS BATTLE Lv.$_bossLevel',
      subtitle: 'Defeat anime trivia bosses!',
      onBack: () => Navigator.pop(context),
      actions: [
        Center(
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(
              'Score: $_score',
              style: GoogleFonts.outfit(
                color: Colors.amberAccent,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
      content: FadeTransition(
        opacity: Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(parent: _shakeCtrl, curve: const Interval(0, 1)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 16),
            // Boss display
            AnimatedEntry(
              index: 0,
              child: GlassCard(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(boss.emoji, style: const TextStyle(fontSize: 64)),
                    Text(
                      boss.name,
                      style: GoogleFonts.outfit(
                        color: boss.color,
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                      ),
                    ),
                    Text(
                      boss.difficulty,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.30),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Boss HP bar
                    _hpBar('BOSS', _bossHp, boss.maxHp, boss.color),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Player HP bar
            AnimatedEntry(
              index: 1,
              child: AnimatedBuilder(
                animation: _shakeAnim,
                builder: (_, child) => Transform.translate(
                  offset: Offset(
                    _shakeAnim.value * sin(_shakeCtrl.value * pi * 4),
                    0,
                  ),
                  child: child,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: _hpBar('YOU', _playerHp, 100, Colors.cyan),
                ),
              ),
            ),
            // Streak
            if (_streak > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '🔥 Streak x$_streak (${20 + _streak * 5} dmg)',
                  style: GoogleFonts.outfit(
                    color: Colors.amber,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            const Spacer(),
            // Game state
            if (_bossDefeated)
              AnimatedEntry(
                index: 2,
                child: _resultCard(
                  '🎉 Boss Defeated!',
                  'Score: $_score',
                  Colors.greenAccent,
                  'Next Boss →',
                  _nextBoss,
                ),
              )
            else if (_gameOver)
              AnimatedEntry(
                index: 2,
                child: _resultCard(
                  '💀 Game Over',
                  'Score: $_score',
                  Colors.redAccent,
                  'Retry',
                  _startBoss,
                ),
              )
            else if (_loading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: Colors.amber),
              )
            else ...[
              AnimatedEntry(
                index: 2,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    _currentQ ?? '',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ...List.generate(
                _options.length,
                (i) => AnimatedEntry(
                  index: 3 + i,
                  child: GestureDetector(
                    onTap: () => _answer(_options[i]),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 4,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: _selectedAnswer == null
                              ? Colors.white.withValues(alpha: 0.04)
                              : _options[i] == _correctAnswer
                              ? Colors.green.withValues(alpha: 0.3)
                              : _options[i] == _selectedAnswer
                              ? Colors.red.withValues(alpha: 0.3)
                              : Colors.white.withValues(alpha: 0.03),
                          border: Border.all(
                            color: _selectedAnswer == null
                                ? Colors.white.withValues(alpha: 0.08)
                                : _options[i] == _correctAnswer
                                ? Colors.green
                                : Colors.transparent,
                          ),
                        ),
                        child: Text(
                          _options[i],
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const Spacer(),
          ],
        ),
      ),
    );
  }

  Widget _hpBar(String label, int hp, int maxHp, Color color) {
    final pct = (hp / maxHp).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade400,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '$hp/$maxHp',
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 10,
            backgroundColor: Colors.white.withValues(alpha: 0.08),
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _resultCard(
    String title,
    String sub,
    Color color,
    String btnLabel,
    VoidCallback onTap,
  ) => Container(
    margin: const EdgeInsets.all(20),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      color: color.withValues(alpha: 0.15),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          title,
          style: GoogleFonts.outfit(
            color: color,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          sub,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.54),
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: color.withValues(alpha: 0.2),
          ),
          child: Text(
            btnLabel,
            style: GoogleFonts.outfit(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Boss {
  final String name, difficulty;
  final int maxHp;
  final Color color;
  const _Boss(this.name, this.maxHp, this.color, this.difficulty);
  String get emoji => name.split(' ')[0];
}
