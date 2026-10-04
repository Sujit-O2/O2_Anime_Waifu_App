import 'package:anime_waifu/widgets/list_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/services/diagnostics/why_engine.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

/// Full breakdown of battery-drain causes.
class WhyDetailsPage extends StatefulWidget {
  const WhyDetailsPage({super.key});

  @override
  State<WhyDetailsPage> createState() => _WhyDetailsPageState();
}

class _WhyDetailsPageState extends State<WhyDetailsPage> {
  WhyExplanation? _explanation;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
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
    final causes = _explanation?.causes ?? const <WhyCause>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Why is my battery dropping?')),
      body: _loading
          ? const ListSkeleton()
          : causes.isEmpty
              ? Center(
                  child: Text(_explanation?.summary ?? 'Collecting data…'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: causes.length,
                  itemBuilder: (_, i) {
                    final c = causes[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: PremiumGlassCard(
                        accentColor: LauncherColors.accent,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.label,
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: c.contributionPercent / 100,
                              color: LauncherColors.accent,
                            ),
                            const SizedBox(height: 4),
                            Text(
                                '${c.contributionPercent.toStringAsFixed(0)}% · r=${c.correlation.toStringAsFixed(2)}'),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
