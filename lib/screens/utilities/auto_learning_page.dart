import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Auto Learning v2 — AI adapts behavior based on your feedback patterns
/// with animated sliders, stats overview, and Zero Two context.
class AutoLearningPage extends StatefulWidget {
  const AutoLearningPage({super.key});
  @override
  State<AutoLearningPage> createState() => _AutoLearningPageState();
}

class _AutoLearningPageState extends State<AutoLearningPage>
    with TickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  Map<String, int> _preferences = {
    'humor': 50,
    'depth': 50,
    'emotion': 50,
    'techTalk': 50,
    'sass': 50,
    'formality': 50,
  };
  List<Map<String, dynamic>> _feedbackLog = [];
  int _totalInteractions = 0;

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('auto_learning'));
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _load();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = PrefsCache.instance;
    if (!mounted) return;
    try {
      final d = prefs.getString('auto_learning_prefs');
      if (d != null) {
        final decodedD = jsonDecode(d);
        if (decodedD is Map) {
          setState(() {
            _preferences = decodedD.map(
              (k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 50),
            );
          });
        }
      }
      final f = prefs.getString('auto_learning_feedback');
      if (f != null) {
        final decodedF = jsonDecode(f);
        if (decodedF is List) {
          setState(
            () => _feedbackLog = decodedF
                .whereType<Map<dynamic, dynamic>>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList(),
          );
        }
      }
      _totalInteractions = prefs.getInt('auto_learning_total') ?? 0;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[AutoLearning] _load failed: $e');
    }
  }

  Future<void> _save() async {
    final prefs = PrefsCache.instance;
    await prefs.setString('auto_learning_prefs', jsonEncode(_preferences));
    await prefs.setString('auto_learning_feedback', jsonEncode(_feedbackLog));
    await prefs.setInt('auto_learning_total', _totalInteractions);
  }

  void _simulateFeedback(String type, bool positive) {
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() {
      final current = _preferences[type] ?? 50;
      _preferences[type] = (current + (positive ? 5 : -5)).clamp(0, 100);
      _totalInteractions++;
      _feedbackLog.insert(0, {
        'type': type,
        'positive': positive,
        'time': DateTime.now().toIso8601String(),
      });
      if (_feedbackLog.length > 50) _feedbackLog = _feedbackLog.sublist(0, 50);
    });
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final labels = {
      'humor': (
        '😂 Humor',
        'How much humor/jokes in responses',
        Colors.amberAccent,
      ),
      'depth': ('🧠 Depth', 'Detailed vs concise answers', Colors.cyanAccent),
      'emotion': ('💕 Emotion', 'Emotional warmth level', tokens.glowColor),
      'techTalk': (
        '💻 Tech Talk',
        'Technical/code-heavy responses',
        Colors.greenAccent,
      ),
      'sass': (
        '😏 Sass Level',
        'Playful teasing intensity',
        Colors.orangeAccent,
      ),
      'formality': (
        '🎩 Formality',
        'Formal vs casual tone',
        Colors.purpleAccent,
      ),
    };

    return FeaturePageV2(
      title: 'AUTO LEARNING',
      subtitle: '$_totalInteractions interactions analyzed',
      onBack: () => Navigator.pop(context),
      content: FadeTransition(
        opacity: _fadeCtrl,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Hero Card
              AnimatedEntry(
                index: 0,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      colors: [
                        Colors.purpleAccent.withValues(alpha: 0.1),
                        Colors.cyanAccent.withValues(alpha: 0.05),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.purpleAccent.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('🧬', style: TextStyle(fontSize: 42)),
                      const SizedBox(height: 8),
                      Text(
                        'Self-Evolving AI',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'I learn from your feedback~',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.54),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Preference sliders
              ...labels.entries.map((e) {
                final info = e.value;
                final val = _preferences[e.key] ?? 50;
                return AnimatedEntry(
                  index:
                      1, // Will pop them all simultaneously or stagger if mapped with index
                  child: GlassCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              info.$1,
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '$val%',
                              style: GoogleFonts.outfit(
                                color: info.$3,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          info.$2,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.30),
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: val / 100,
                            minHeight: 6,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.06,
                            ),
                            valueColor: AlwaysStoppedAnimation(info.$3),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            _feedbackBtn(
                              '👎 Less',
                              () => _simulateFeedback(e.key, false),
                              Colors.redAccent,
                            ),
                            const SizedBox(width: 10),
                            _feedbackBtn(
                              '👍 More',
                              () => _simulateFeedback(e.key, true),
                              Colors.greenAccent,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 12),

              // Recent feedback log
              if (_feedbackLog.isNotEmpty) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'RECENT ADAPTATIONS',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.54),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                ...(_feedbackLog
                    .take(5)
                    .map(
                      (f) => Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Text(
                              f['positive'] == true ? '📈' : '📉',
                              style: const TextStyle(fontSize: 14),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${f['type']}',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.60),
                                fontSize: 12,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              f['positive'] == true ? '+5%' : '-5%',
                              style: GoogleFonts.outfit(
                                color: f['positive'] == true
                                    ? Colors.greenAccent
                                    : Colors.redAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )),
              ],

              const SizedBox(height: 16),

              // Waifu card
              AnimatedEntry(
                index: 2,
                child: WaifuCommentary(
                  text: _totalInteractions > 10
                      ? '"I\'m learning so much about you, Darling~ I\'ll become perfect for you~"'
                      : '"I\'m just getting started learning about you~ Be patient with me~"',
                  themeColor: tokens.glowColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _feedbackBtn(String label, VoidCallback onTap, Color c) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c.withValues(alpha: 0.3)),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: c,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
