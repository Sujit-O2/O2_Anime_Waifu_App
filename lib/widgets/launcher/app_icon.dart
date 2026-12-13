import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_device_apps/flutter_device_apps.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'dart:async';

/// AppIcon — renders a real Android app launcher icon for [packageName],
/// with a neutral fallback while loading / when unavailable.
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

  static final Map<String, Uint8List> _cache = {};
  static final Map<String, Future<Uint8List?>> _inflight = {};

  static void cacheIcon(String pkg, Uint8List? bytes) {
    if (pkg.isNotEmpty && bytes != null && bytes.isNotEmpty) {
      _cache[pkg] = bytes;
    }
  }

  static Uint8List? getCachedIcon(String pkg) => _cache[pkg];

  static Future<Uint8List?> _load(String pkg) {
    final cached = _cache[pkg];
    if (cached != null) return Future.value(cached);
    return _inflight.putIfAbsent(pkg, () async {
      Uint8List? bytes;
      try {
        bytes = await AndroidBridge.instance.getAppIcon(pkg);
      } catch (_) {
        // best-effort: failure is non-critical
      }
      if (bytes == null || bytes.isEmpty) {
        try {
          bytes = await FlutterDeviceApps.getAppIcon(pkg);
        } catch (_) {
          // best-effort: failure is non-critical
        }
      }
      if (bytes != null && bytes.isNotEmpty) {
        _cache[pkg] = bytes;
      }
      unawaited(_inflight.remove(pkg));
      return bytes;
    });
  }

  static Future<Uint8List?> getIcon(String packageName) => _load(packageName);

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
          fit: BoxFit.contain,
          gaplessPlayback: true,
        ),
      );
    }

    // Neutral fallback tile (also shown briefly while loading)
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: radius,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 0.8,
        ),
      ),
      child: Center(
        child: !_resolved
            ? SizedBox(
                width: widget.size * 0.32,
                height: widget.size * 0.32,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  valueColor: AlwaysStoppedAnimation(
                    Colors.white.withValues(alpha: 0.4),
                  ),
                ),
              )
            : Icon(
                Icons.apps_rounded,
                size: widget.size * 0.52,
                color: Colors.white.withValues(alpha: 0.55),
              ),
      ),
    );
  }
}
