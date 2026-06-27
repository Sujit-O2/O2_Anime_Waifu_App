import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';

/// Recent apps row — shows last 4 recently opened apps with glass icons.
class RecentAppsWidget extends StatefulWidget {
  const RecentAppsWidget({super.key});

  @override
  State<RecentAppsWidget> createState() => _RecentAppsWidgetState();
}

class _RecentAppsWidgetState extends State<RecentAppsWidget> {
  final List<_RecentApp> _recentApps = [];

  @override
  void initState() {
    super.initState();
    _loadRecentApps();
  }

  Future<void> _loadRecentApps() async {
    try {
      final apps = await LauncherMemoryService.instance.getRecentApps(limit: 4);
      if (mounted && apps.isNotEmpty) {
        setState(() {
          _recentApps.addAll(apps.map((a) => _RecentApp(
            name: a['app_name'] ?? a['name'] ?? 'App',
            packageName: a['package_name'] ?? a['packageName'] ?? '',
          )));
        });
      }
    } catch (_) {
      // Fallback: show placeholder apps
      if (mounted) {
        setState(() {
          _recentApps.addAll([
            _RecentApp(name: 'WhatsApp', packageName: 'com.whatsapp'),
            _RecentApp(name: 'Chrome', packageName: 'com.android.chrome'),
            _RecentApp(name: 'Camera', packageName: 'com.android.camera'),
            _RecentApp(name: 'Settings', packageName: 'com.android.settings'),
          ]);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'RECENT APPS',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.3),
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 2.5,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: _recentApps.take(4).map((app) {
            return _RecentAppIcon(
              name: app.name,
              packageName: app.packageName,
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _RecentApp {
  final String name;
  final String packageName;
  _RecentApp({required this.name, required this.packageName});
}

class _RecentAppIcon extends StatelessWidget {
  final String name;
  final String packageName;

  const _RecentAppIcon({required this.name, required this.packageName});

  Color get _iconColor {
    final hash = name.hashCode;
    final colors = [
      const Color(0xFFFF2D6F),
      const Color(0xFF8B5CF6),
      const Color(0xFF06B6D4),
      const Color(0xFFF59E0B),
      const Color(0xFF00E676),
      const Color(0xFFE11D48),
    ];
    return colors[hash.abs() % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        AndroidBridge.instance.openApp(packageName);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _iconColor.withValues(alpha: 0.15),
                  _iconColor.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _iconColor.withValues(alpha: 0.15),
                width: 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: _iconColor.withValues(alpha: 0.08),
                  blurRadius: 8,
                  spreadRadius: -2,
                ),
              ],
            ),
            child: Center(
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: GoogleFonts.outfit(
                  color: _iconColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            name.length > 10 ? '${name.substring(0, 10)}...' : name,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 10,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
