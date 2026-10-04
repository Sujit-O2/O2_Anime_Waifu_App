import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';
import 'package:anime_waifu/widgets/launcher/app_icon.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/widgets/launcher/launcher_widget_spacing.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// SmartSuggestionsWidget — predicts the apps you're likely to want right now.
///
/// Blends three signals:
///  1. A time-of-day model the launcher learns from your taps (strongest)
///  2. Real device usage stats — most used today (UsageStatsManager)
///  3. Recently used apps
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
    // TODO(Architecture): Migrate WidgetsBinding.instance to DI
WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    // TODO(Architecture): Migrate WidgetsBinding.instance to DI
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
      } catch (e, st) { AppLogger.warn('SmartSuggestionsWidget', 'Caught: $e', e, st); }

      // 2. Real device usage today
      try {
        final usage = await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.getUsageStats();
        final top = usage.apps.take(10).toList();
        for (var i = 0; i < top.length; i++) {
          add(top[i].packageName, top[i].name, (top.length - i) * 1.0);
        }
      } catch (e, st) { AppLogger.warn('SmartSuggestionsWidget', 'Caught: $e', e, st); }

      // 3. Recent apps
      try {
        final recents = await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.getRecentApps(limit: 8);
        for (var i = 0; i < recents.length; i++) {
          add(recents[i].packageName, recents[i].name,
              (recents.length - i) * 0.8);
        }
      } catch (e, st) { AppLogger.warn('SmartSuggestionsWidget', 'Caught: $e', e, st); }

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
    } catch (_, st) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  void _open(_Suggestion s) {
    HapticGate.run(HapticFeedback.lightImpact);
LauncherMemoryService.instance.recordAppOpen(s.packageName, s.name);
    // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.openApp(s.packageName);
  }

  @override
  Widget build(BuildContext context) {
    if (_loaded && _suggestions.isEmpty) return const SizedBox.shrink();

    return PremiumGlassCard(
      accentColor: GlassAccents.purple,
      padding: const EdgeInsets.fromLTRB(
        LauncherWidgetSpacing.cardPaddingHorizontal,
        LauncherWidgetSpacing.cardPaddingVertical,
        LauncherWidgetSpacing.cardPaddingHorizontal,
        LauncherWidgetSpacing.cardPaddingVertical,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: GlassCardHeader(
                  title: 'SUGGESTED FOR YOU',
                  icon: Icons.auto_awesome_rounded,
                  accentColor: GlassAccents.purple,
                ),
              ),
              Text(
                _periodLabel,
                style: GoogleFonts.outfit(
                  color: LauncherColors.secondary.withValues(alpha: 0.7),
                  fontSize: LauncherWidgetSpacing.fontSmall,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
          _loaded
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final s in _suggestions)
                      _SuggestionTile(
                        suggestion: s,
                        onTap: () => _open(s),
                      ),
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
                        valueColor:
                            AlwaysStoppedAnimation(Color(0x998B5CF6)),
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
            const SizedBox(height: LauncherWidgetSpacing.small),
            Text(
              suggestion.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: LauncherWidgetSpacing.fontSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
