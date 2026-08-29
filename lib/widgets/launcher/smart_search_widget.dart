import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/core/launcher_colors.dart';
import 'premium_glass_card.dart';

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
    final installed = <String>[];
    AndroidBridge.instance.getInstalledApps().then((apps) {
      for (final app in apps) {
        if (app.name.toLowerCase().contains(lower) || app.packageName.toLowerCase().contains(lower)) {
          installed.add(app.name);
          if (installed.length >= 5) break;
        }
      }
      if (mounted) setState(() => _results = installed);
    });
  }

  void _openApp(String name) {
    HapticFeedback.lightImpact();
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
          Row(
            children: [
              const Icon(Icons.search_rounded, color: GlassAccents.cyan, size: 16),
              const SizedBox(width: 8),
              Text('SMART SEARCH', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.4), fontSize: 10, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            onChanged: _search,
            style: GoogleFonts.outfit(color: Colors.white, fontSize: 12),
            decoration: InputDecoration(
              hintText: 'Search apps...',
              hintStyle: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.4), fontSize: 12),
              prefixIcon: Icon(Icons.search, color: Colors.white.withValues(alpha: 0.3), size: 18),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          if (_results.isNotEmpty) ...[
            const SizedBox(height: 8),
            ..._results.map((r) => GestureDetector(
              onTap: () => _openApp(r),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.apps_rounded, color: Colors.white.withValues(alpha: 0.5), size: 14),
                    const SizedBox(width: 8),
                    Text(r, style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.7), fontSize: 11)),
                  ],
                ),
              ),
            )),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: LauncherColors.cyan.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: LauncherColors.cyan.withValues(alpha: 0.3), width: 0.5),
        ),
        child: Text(label, style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.8), fontSize: 10)),
      ),
    );
  }
}
