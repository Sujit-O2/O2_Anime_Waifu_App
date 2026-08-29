import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';
import 'package:anime_waifu/widgets/launcher/app_icon.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/core/launcher_colors.dart';

/// SmartSuggestionsWidget — predicts the apps you're likely to want right now.
///
/// Blends three signals:
///  1. A time-of-day model the launcher learns from your taps (strongest)
///  2. Real device usage stats — most used today (UsageStatsManager)
///  3. Recently used apps
///
/// Tapping an app launches it and feeds the learning model, so suggestions
/// get sharper over time.
class SmartSuggestionsWidget extends StatefulWidget {
  const SmartSuggestionsWidget({super.key});

  @override
  State<SmartSuggestionsWidget> createState() => _SmartSuggestionsWidgetState();
}

class _SmartSuggestionsWidgetState extends State<SmartSuggestionsWidget>
    with WidgetsBindingObserver {
  List<_Suggestion> _suggestions = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  String get _periodLabel {
    final h = DateTime.now().hour;
    if (h < 5) return 'Late night';
    if (h < 12) return 'Morning';
    if (h < 17) return 'Afternoon';
    if (h < 21) return 'Evening';
    return 'Night';
  }

  Future<void> _load() async {
    try {
      final scores = <String, double>{};
      final names = <String, String>{};

      void add(String pkg, String name, double weight) {
        if (pkg.isEmpty) return;
        scores[pkg] = (scores[pkg] ?? 0) + weight;
        if (name.isNotEmpty) names[pkg] = name;
      }

      // 1. Learned time-of-day model (strongest signal)
      try {
        final hour = DateTime.now().hour;
        final hourly =
            await LauncherMemoryService.instance.getHourlySuggestions(hour);
        for (var i = 0; i < hourly.length; i++) {
          final row = hourly[i];
          add(
            row['package_name'] as String? ?? '',
            row['app_name'] as String? ?? '',
            (hourly.length - i) * 3.0,
          );
        }
      } catch (_) {}

      // 2. Real device usage today
      try {
        final usage = await AndroidBridge.instance.getUsageStats();
        final top = usage.apps.take(10).toList();
        for (var i = 0; i < top.length; i++) {
          add(top[i].packageName, top[i].name, (top.length - i) * 1.0);
        }
      } catch (_) {}

      // 3. Recent apps
      try {
        final recents = await AndroidBridge.instance.getRecentApps(limit: 8);
        for (var i = 0; i < recents.length; i++) {
          add(recents[i].packageName, recents[i].name, (recents.length - i) * 0.8);
        }
      } catch (_) {}

      final ranked = scores.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      final result = ranked
          .take(5)
          .map((e) => _Suggestion(packageName: e.key, name: names[e.key] ?? ''))
          .where((s) => s.name.isNotEmpty)
          .toList();

      if (mounted) {
        setState(() {
          _suggestions = result;
          _loaded = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loaded = true);
      }
    }
  }

  void _open(_Suggestion s) {
    HapticFeedback.lightImpact();
    LauncherMemoryService.instance.recordAppOpen(s.packageName, s.name);
    AndroidBridge.instance.openApp(s.packageName);
  }

  @override
  Widget build(BuildContext context) {
    // Hide entirely until we have something to suggest.
    if (_loaded && _suggestions.isEmpty) return const SizedBox.shrink();

    return PremiumGlassCard(
      accentColor: GlassAccents.purple,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                color: LauncherColors.secondary.withValues(alpha: 0.8),
                size: 13,
              ),
              const SizedBox(width: 8),
              Text(
                'SUGGESTED FOR YOU',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.45),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              Text(
                _periodLabel,
                style: GoogleFonts.outfit(
                  color: LauncherColors.secondary.withValues(alpha: 0.7),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _loaded
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final s in _suggestions)
                      _SuggestionTile(suggestion: s, onTap: () => _open(s)),
                    // Pad out so a short list stays left-aligned-ish
                    for (var i = _suggestions.length; i < 5; i++)
                      const SizedBox(width: 56),
                  ],
                )
              : const SizedBox(
                  height: 70,
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Color(0x998B5CF6)),
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

class _Suggestion {
  final String packageName;
  final String name;
  const _Suggestion({required this.packageName, required this.name});
}

class _SuggestionTile extends StatelessWidget {
  final _Suggestion suggestion;
  final VoidCallback onTap;

  const _SuggestionTile({required this.suggestion, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 56,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              name: suggestion.name,
              packageName: suggestion.packageName,
              size: 46,
            ),
            const SizedBox(height: 6),
            Text(
              suggestion.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
