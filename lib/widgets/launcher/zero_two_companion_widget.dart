import 'dart:async';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/widgets/launcher/launcher_widget_spacing.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// ZeroTwoCompanionWidget — the launcher's waifu personality.
///
/// Zero Two reacts to the time of day and to you: tap the card to pet her,
/// which raises affection, plays a rotating in-character line, and bumps a
/// daily-visit streak. Petting adds points to the shared affection level.
class ZeroTwoCompanionWidget extends StatefulWidget {
  const ZeroTwoCompanionWidget({super.key});

  @override
  State<ZeroTwoCompanionWidget> createState() => _ZeroTwoCompanionWidgetState();
}

class _ZeroTwoCompanionWidgetState extends State<ZeroTwoCompanionWidget>
    with SingleTickerProviderStateMixin {
  String get _profileKey => WaifuProfiles.current.id;
  String get _kLegacyAffection => 'waifu_companion_${_profileKey}_affection';
  String get _kAffectionMigrated =>
      'waifu_companion_${_profileKey}_affection_migrated';
  String get _kStreak => 'waifu_companion_${_profileKey}_streak';
  String get _kLastDay => 'waifu_companion_${_profileKey}_last_day';
  String get _kLineIdx => 'waifu_companion_${_profileKey}_line_idx';
  Color get _accent => WaifuProfiles.current.accentColor;

  static List<String> get _lines {
    final pcc =
        WaifuProfiles.currentPetName[0].toUpperCase() +
        WaifuProfiles.currentPetName.substring(1);
    final name = WaifuProfiles.current.name;
    return [
      '$name is happy to see you, $pcc ♡',
      'Let\'s make today count together.',
      'I\'m right here when you need me.',
      'Stay close, $pcc.',
      'I could get used to this.',
      'You always know where to find me.',
    ];
  }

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
      unawaited(_migrateLegacyAffection());
    } catch (e) {
      // Prefs unavailable — fall back to safe defaults, never throw.
    }
    if (mounted) setState(() {});
  }

  Future<void> _migrateLegacyAffection() async {
    if (PrefsCache.getBool(_kAffectionMigrated) == true) return;
    final oldPoints = PrefsCache.getInt(_kLegacyAffection) ?? 0;
    if (oldPoints > 0) {
      await AffectionService.instance.addPoints(oldPoints);
    }
    await PrefsCache.setBool(_kAffectionMigrated, true);
  }

  void _pet() {
    HapticGate.run(HapticFeedback.mediumImpact);
    final p = PrefsCache.instance;
    setState(() {
      _lineIdx = (_lineIdx + 1) % _lines.length;
    });
    p.setInt(_kLineIdx, _lineIdx);
    unawaited(AffectionService.instance.addPoints(1));
    _bounce.forward(from: 0);
  }

  // Mood scales with time of day + how much she likes you.
  String get _mood {
    final h = DateTime.now().hour;
    final affection = AffectionService.instance.points;
    if (affection >= 100) return 'Smitten';
    if (affection >= 40) return 'Happy';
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

  // Each heart represents 20 points toward the next 100-point level.
  int get _hearts =>
      ((AffectionService.instance.points % 100) / 20).floor().clamp(0, 5);

  @override
  Widget build(BuildContext context) {
    final waifu = WaifuProfiles.current;
    return AnimatedBuilder(
      animation: AffectionService.instance,
      builder: (context, _) => PremiumGlassCard(
        accentColor: waifu.accentColor,
        onTap: _pet,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: GlassCardHeader(
                    title: waifu.aiLabel,
                    icon: Icons.favorite_rounded,
                    accentColor: waifu.accentColor,
                  ),
                ),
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
                          Icon(
                            _moodIcon,
                            color: _accent,
                            size: LauncherWidgetSpacing.iconMedium,
                          ),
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
                          Tooltip(
                            message:
                                '${AffectionService.instance.points % 100}/100 affection points. Each heart marks a 20-point step toward the next level.',
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (int i = 0; i < 5; i++)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 3),
                                    child: Icon(
                                      i < _hearts
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      color: i < _hearts
                                          ? _accent
                                          : Colors.white.withValues(
                                              alpha: 0.25,
                                            ),
                                      size: LauncherWidgetSpacing.iconSmall,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Lv ${AffectionService.instance.level}',
                            style: GoogleFonts.orbitron(
                              color: _accent.withValues(alpha: 0.8),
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
                'tap to pet · each heart = 20 affection points',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.3),
                  fontSize: LauncherWidgetSpacing.fontTiny,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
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
        width: LauncherWidgetSpacing.iconContainerLarge + 24,
        height: LauncherWidgetSpacing.iconContainerLarge + 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _accent.withValues(alpha: 0.6), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: _accent.withValues(alpha: 0.35),
              blurRadius: 16,
              spreadRadius: -2,
            ),
          ],
        ),
        child: ClipOval(
          child: Image.asset(
            WaifuProfiles.current.avatar,
            cacheWidth: 300,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, _, _) => Container(
              color: _accent.withValues(alpha: 0.15),
              child: const Icon(
                Icons.favorite_rounded,
                color: Colors.white,
                size: LauncherWidgetSpacing.iconLarge,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LauncherWidgetSpacing.small,
        vertical: LauncherWidgetSpacing.tiny,
      ),
      decoration: BoxDecoration(
        color: _accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(LauncherWidgetSpacing.radiusSmall),
        border: Border.all(color: _accent.withValues(alpha: 0.2), width: 0.5),
      ),
      child: Text(
        text,
        style: GoogleFonts.orbitron(
          color: _accent.withValues(alpha: 0.85),
          fontSize: LauncherWidgetSpacing.fontTiny,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
