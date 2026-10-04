import 'package:flutter/material.dart';
import 'package:anime_waifu/services/diagnostics/why_engine.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/screens/diagnostics/why_details_page.dart';

/// Launcher widget summarizing the top battery-drain cause.
class WhyEngineWidget extends StatefulWidget {
  const WhyEngineWidget({super.key});

  @override
  State<WhyEngineWidget> createState() => _WhyEngineWidgetState();
}

class _WhyEngineWidgetState extends State<WhyEngineWidget> {
  WhyExplanation? _explanation;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final exp = await // TODO(Architecture): Migrate WhyEngine.instance to DI
WhyEngine.instance.explainBatteryDrop();
    if (!mounted) return;
    setState(() {
      _explanation = exp;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final top = _explanation?.causes.isNotEmpty == true
        ? _explanation!.causes.first
        : null;
    return PremiumGlassCard(
      accentColor: LauncherColors.accent,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const WhyDetailsPage()),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insights_rounded, color: LauncherColors.accent),
              const SizedBox(width: 8),
              Text('WHY ENGINE',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 12),
          if (_loading)
            const LinearProgressIndicator()
          else if (top == null)
            Text(_explanation?.summary ?? 'Not enough data yet.')
          else ...[
            Text(top.label, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: top.contributionPercent / 100,
              color: LauncherColors.accent,
            ),
            const SizedBox(height: 4),
            Text('≈ ${top.contributionPercent.toStringAsFixed(0)}% of drain'),
          ],
        ],
      ),
    );
  }
}
