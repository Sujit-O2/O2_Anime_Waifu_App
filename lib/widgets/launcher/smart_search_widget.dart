import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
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
  List<String> _results = [];

  void _search(String query) {
    if (query.trim().isEmpty) {
      setState(() => _results = []);
      return;
    }
    final lower = query.toLowerCase();
    // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.getInstalledApps().then((apps) {
      final installed = <String>[];
      for (final app in apps) {
        if (app.name.toLowerCase().contains(lower) ||
            app.packageName.toLowerCase().contains(lower)) {
          installed.add(app.name);
          if (installed.length >= 5) break;
        }
      }
      if (mounted) setState(() => _results = installed);
    });
  }

  void _openApp(String name) {
    HapticGate.run(HapticFeedback.lightImpact);
    // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.openApp(name);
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
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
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
                borderRadius: BorderRadius.circular(LauncherWidgetSpacing.radiusMedium),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: LauncherWidgetSpacing.medium,
                vertical: LauncherWidgetSpacing.small,
              ),
            ),
          ),
          if (_results.isNotEmpty) ...[
            const SizedBox(height: LauncherWidgetSpacing.small),
            ..._results.map(
              (r) => GestureDetector(
                onTap: () => _openApp(r),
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
                      Text(
                        r,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: LauncherWidgetSpacing.fontMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: LauncherWidgetSpacing.small),
          Wrap(
            spacing: LauncherWidgetSpacing.small,
            runSpacing: LauncherWidgetSpacing.small,
            children: [
              _buildSuggestion('Weather'),
              _buildSuggestion('News'),
              _buildSuggestion('Crypto'),
              _buildSuggestion('Music'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestion(String label) {
    return GestureDetector(
      onTap: () {
        _controller.text = label;
        _search(label);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: LauncherWidgetSpacing.medium,
          vertical: LauncherWidgetSpacing.tiny,
        ),
        decoration: BoxDecoration(
          color: LauncherColors.cyan.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(LauncherWidgetSpacing.radiusSmall),
          border: Border.all(
            color: LauncherColors.cyan.withValues(alpha: 0.3),
            width: 0.5,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: LauncherWidgetSpacing.fontSmall,
          ),
        ),
      ),
    );
  }
}
