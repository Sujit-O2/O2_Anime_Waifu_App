import 'dart:typed_data';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'dart:async';

/// AppIcon — renders a real Android app launcher icon for [packageName],
/// with a colored letter-tile fallback while loading / when unavailable.
///
/// Icons are fetched once per package and cached in-memory across the app,
/// so repeated use (Recent Apps, Screen Time, App Drawer) is cheap.
class AppIcon extends StatefulWidget {
  final String packageName;
  final String name;
  final double size;
  final double borderRadius;

  const AppIcon({
    super.key,
    required this.packageName,
    required this.name,
    this.size = 48,
    this.borderRadius = 14,
  });

  // package -> icon bytes (null = tried and failed)
  static final Map<String, Uint8List?> _cache = {};
  static final Map<String, Future<Uint8List?>> _inflight = {};

  static Future<Uint8List?> _load(String pkg) {
    if (_cache.containsKey(pkg)) return Future.value(_cache[pkg]);
    return _inflight.putIfAbsent(pkg, () async {
      final bytes = await AndroidBridge.instance.getAppIcon(pkg);
      _cache[pkg] = bytes;
      unawaited(_inflight.remove(pkg));
      return bytes;
    });
  }

  @override
  State<AppIcon> createState() => _AppIconState();
}

class _AppIconState extends State<AppIcon> {
  Uint8List? _bytes;
  bool _resolved = false;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(AppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.packageName != widget.packageName) {
      _resolved = false;
      _bytes = null;
      _resolve();
    }
  }

  Future<void> _resolve() async {
    if (widget.packageName.isEmpty) {
      if (mounted) setState(() => _resolved = true);
      return;
    }
    final bytes = await AppIcon._load(widget.packageName);
    if (mounted) {
      setState(() {
        _bytes = bytes;
        _resolved = true;
      });
    }
  }

  Color get _fallbackColor {
    final hash = widget.name.hashCode;
    const colors = [
      LauncherColors.accent,
      LauncherColors.secondary,
      LauncherColors.cyan,
      LauncherColors.gold,
      LauncherColors.green,
      AppPalette.cFFE11D48,
    ];
    return colors[hash.abs() % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.borderRadius);

    final bytes = _bytes;
    if (bytes != null) {
      return ClipRRect(
        borderRadius: radius,
        child: Image.memory(
          bytes,
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      );
    }

    // Fallback letter tile (also shown briefly while loading)
    final color = _fallbackColor;
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.18),
            color.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: radius,
        border: Border.all(color: color.withValues(alpha: 0.15), width: 0.8),
      ),
      child: Center(
        child: !_resolved
            ? SizedBox(
                width: widget.size * 0.3,
                height: widget.size * 0.3,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  valueColor: AlwaysStoppedAnimation(
                    color.withValues(alpha: 0.5),
                  ),
                ),
              )
            : Text(
                widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?',
                style: GoogleFonts.outfit(
                  color: color,
                  fontSize: widget.size * 0.38,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}
