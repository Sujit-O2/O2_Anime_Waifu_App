import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'premium_glass_card.dart';
import 'launcher_widget_spacing.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class SmartSearchWidget extends StatefulWidget {
  const SmartSearchWidget({super.key});

  @override
  State<SmartSearchWidget> createState() => _SmartSearchWidgetState();
}

class _SmartSearchWidgetState extends State<SmartSearchWidget> {
  final _controller = TextEditingController();
  List<InstalledApp> _results = [];
  bool _searching = false;

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _results = [];
        _searching = false;
      });
      return;
    }
    final lower = query.toLowerCase();
    setState(() => _searching = true);
    try {
      final apps = await AndroidBridge.instance.getInstalledApps();
      if (!mounted || _controller.text.trim().toLowerCase() != lower) return;
      setState(() {
        _results = apps
            .where(
              (app) =>
                  app.name.toLowerCase().contains(lower) ||
                  app.packageName.toLowerCase().contains(lower),
            )
            .take(5)
            .toList();
        _searching = false;
      });
    } catch (e) {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _openApp(InstalledApp app) {
    HapticGate.run(HapticFeedback.lightImpact);
    AndroidBridge.instance.openApp(app.packageName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppPalette.cFF0F172A, AppPalette.cFF1E293B],
      ),
      accentColor: GlassAccents.cyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GlassCardHeader(
            title: 'SMART SEARCH',
            icon: Icons.search_rounded,
            accentColor: GlassAccents.cyan,
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
          TextField(
            controller: _controller,
            onChanged: _search,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: LauncherWidgetSpacing.fontBody,
            ),
            decoration: InputDecoration(
              hintText: 'Search apps...',
              hintStyle: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: LauncherWidgetSpacing.fontBody,
              ),
              prefixIcon: Icon(
                Icons.search,
                color: Colors.white.withValues(alpha: 0.3),
                size: LauncherWidgetSpacing.iconLarge,
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(
                  LauncherWidgetSpacing.radiusMedium,
                ),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: LauncherWidgetSpacing.medium,
                vertical: LauncherWidgetSpacing.small,
              ),
            ),
          ),
          if (_searching)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_results.isNotEmpty) ...[
            const SizedBox(height: LauncherWidgetSpacing.small),
            ..._results.map(
              (app) => GestureDetector(
                onTap: () => _openApp(app),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LauncherWidgetSpacing.medium,
                    vertical: LauncherWidgetSpacing.small,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.apps_rounded,
                        color: Colors.white.withValues(alpha: 0.5),
                        size: LauncherWidgetSpacing.iconMedium,
                      ),
                      const SizedBox(width: LauncherWidgetSpacing.small),
                      Expanded(
                        child: Text(
                          app.name,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: LauncherWidgetSpacing.fontMedium,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (_controller.text.trim().isNotEmpty &&
              !_searching &&
              _results.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'No installed app matches that search.',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.45),
                  fontSize: LauncherWidgetSpacing.fontSmall,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
