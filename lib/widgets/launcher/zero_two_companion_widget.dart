import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/constants.dart' show PrefsCache;
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/widgets/launcher/launcher_widget_spacing.dart';
import 'package:anime_waifu/core/launcher_colors.dart';

/// ZeroTwoCompanionWidget — the launcher's waifu personality.
///
/// Zero Two reacts to the time of day and to you: tap the card to pet her,
/// which raises affection, plays a rotating in-character line, and bumps a
/// daily-visit streak. All state persists locally — no network, no accounts.
class ZeroTwoCompanionWidget extends StatefulWidget {
  const ZeroTwoCompanionWidget({super.key});

  @override
  State<ZeroTwoCompanionWidget> createState() => _ZeroTwoCompanionWidgetState();
}

class _ZeroTwoCompanionWidgetState extends State<ZeroTwoCompanionWidget>
    with SingleTickerProviderStateMixin {
  static const _kAffection = 'z2_affection';
  static const _kStreak = 'z2_streak';
  static const _kLastDay = 'z2_last_day';
  static const _kLineIdx = 'z2_line_idx';

  static const _pink = LauncherColors.accent;

  static const List<String> _lines = [
    'Took you long enough, Darling ♡',
    "You're mine, and I'm yours.",
    'Found my Darling~',
    'Let’s do everything together.',
    'Don’t keep me waiting next time.',
    'I could get used to this.',
    'Stay close to me, okay?',
    'My Darling always comes back ♡',
  ];

  int _affection = 0;
  int _streak = 1;
  int _lineIdx = 0;

  late final AnimationController _bounce;

  @override
  void initState() {
    super.initState();
    _bounce = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      lowerBound: 0,
      upperBound: 1,
    );
    _load();
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  int get _todayIndex {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day).millisecondsSinceEpoch ~/ 86400000;
  }

  void _load() {
    try {
      final p = PrefsCache.instance;
      _affection = p.getInt(_kAffection) ?? 0;
      _lineIdx = (p.getInt(_kLineIdx) ?? 0) % _lines.length;
      final lastDay = p.getInt(_kLastDay) ?? -1;
      final savedStreak = p.getInt(_kStreak) ?? 1;

      if (lastDay == _todayIndex) {
        _streak = savedStreak;
      } else if (lastDay == _todayIndex - 1) {
        _streak = savedStreak + 1; // consecutive day
        p.setInt(_kStreak, _streak);
      } else {
        _streak = 1; // streak reset
        p.setInt(_kStreak, _streak);
      }
      p.setInt(_kLastDay, _todayIndex);
    } catch (_) {
      // Prefs unavailable — fall back to safe defaults, never throw.
    }
    if (mounted) setState(() {});
  }

  void _pet() {
    HapticFeedback.mediumImpact();
    final p = PrefsCache.instance;
    setState(() {
      _affection = (_affection + 1).clamp(0, 999);
      _lineIdx = (_lineIdx + 1) % _lines.length;
    });
    p.setInt(_kAffection, _affection);
    p.setInt(_kLineIdx, _lineIdx);
    _bounce.forward(from: 0);
  }

  // Mood scales with time of day + how much she likes you.
  String get _mood {
    final h = DateTime.now().hour;
    if (_affection >= 100) return 'Smitten';
    if (_affection >= 40) return 'Happy';
    if (h < 5 || h >= 22) return 'Sleepy';
    if (h < 12) return 'Playful';
    if (h < 18) return 'Curious';
    return 'Cozy';
  }

  IconData get _moodIcon {
    switch (_mood) {
      case 'Smitten':
        return Icons.favorite_rounded;
      case 'Happy':
        return Icons.sentiment_very_satisfied_rounded;
      case 'Sleepy':
        return Icons.bedtime_rounded;
      case 'Playful':
        return Icons.auto_awesome_rounded;
      case 'Curious':
        return Icons.travel_explore_rounded;
      default:
        return Icons.local_fire_department_rounded;
    }
  }

  // 0–5 filled hearts based on affection toward the next 100-pt tier.
  int get _hearts => ((_affection % 100) / 20).floor().clamp(0, 5);

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: _pink,
      onTap: _pet,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _MiniHeader(),
              const Spacer(),
              _chip('🔥 $_streak d'),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
          Row(
            children: [
              _avatar(),
              const SizedBox(width: LauncherWidgetSpacing.medium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(_moodIcon, color: _pink, size: LauncherWidgetSpacing.iconMedium),
                        const SizedBox(width: LauncherWidgetSpacing.small),
                        Text(
                          _mood,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: LauncherWidgetSpacing.fontTitle,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: LauncherWidgetSpacing.tiny),
                    Text(
                      _lines[_lineIdx],
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: LauncherWidgetSpacing.fontMedium,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: LauncherWidgetSpacing.small),
                    Row(
                      children: [
                        for (int i = 0; i < 5; i++)
                          Padding(
                            padding: const EdgeInsets.only(right: 3),
                            child: Icon(
                              i < _hearts
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: i < _hearts
                                  ? _pink
                                  : Colors.white.withValues(alpha: 0.25),
                              size: LauncherWidgetSpacing.iconSmall,
                            ),
                          ),
                        const Spacer(),
                        Text(
                          'Lv ${(_affection ~/ 100) + 1}',
                          style: GoogleFonts.orbitron(
                            color: _pink.withValues(alpha: 0.8),
                            fontSize: LauncherWidgetSpacing.fontSmall,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.small),
          Center(
            child: Text(
              'tap to pet ♡',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.3),
                fontSize: 9,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar() {
    return AnimatedBuilder(
      animation: _bounce,
      builder: (context, child) {
        // Quick squash-and-stretch bounce on pet.
        final t = Curves.elasticOut.transform(_bounce.value);
        final scale = 1.0 + (t * 0.12) - (_bounce.value * 0.04);
        return Transform.scale(scale: scale, child: child);
      },
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _pink.withValues(alpha: 0.6), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: _pink.withValues(alpha: 0.35),
              blurRadius: 16,
              spreadRadius: -2,
            ),
          ],
        ),
        child: ClipOval(
          child: Image.asset(
            'assets/img/z12.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, _, _) => Container(
              color: _pink.withValues(alpha: 0.15),
              child: const Icon(Icons.favorite_rounded,
                  color: _pink, size: 24),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _pink.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _pink.withValues(alpha: 0.2), width: 0.5),
      ),
      child: Text(
        text,
        style: GoogleFonts.orbitron(
          color: _pink.withValues(alpha: 0.85),
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MiniHeader extends StatelessWidget {
  const _MiniHeader();

  @override
  Widget build(BuildContext context) {
    const pink = LauncherColors.accent;
    return Row(
      children: [
        Container(
          width: LauncherWidgetSpacing.iconContainerSmall,
          height: LauncherWidgetSpacing.iconContainerSmall,
          decoration: BoxDecoration(
            color: pink.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(LauncherWidgetSpacing.radiusTiny),
          ),
          child: const Icon(Icons.favorite_rounded, color: pink, size: LauncherWidgetSpacing.iconSmall),
        ),
        const SizedBox(width: LauncherWidgetSpacing.small),
        Text(
          'ZERO TWO',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: LauncherWidgetSpacing.fontTiny,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }
}
