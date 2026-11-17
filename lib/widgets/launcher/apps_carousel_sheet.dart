import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

/// Smooth "rotatable" app picker — a cover-flow style carousel of installed
/// apps in a bottom sheet. Tapping an icon launches the app.
Future<void> showAppsCarouselSheet(BuildContext context) {
  HapticGate.run(HapticFeedback.lightImpact);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AppsCarouselSheet(),
  );
}

class _AppsCarouselSheet extends StatefulWidget {
  const _AppsCarouselSheet();

  @override
  State<_AppsCarouselSheet> createState() => _AppsCarouselSheetState();
}

class _AppsCarouselSheetState extends State<_AppsCarouselSheet> {
  late final PageController _controller;
  List<InstalledApp> _apps = <InstalledApp>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.42);
    _loadApps();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadApps() async {
    try {
      final apps = await AndroidBridge.instance.getInstalledApps();
      apps.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      if (!mounted) return;
      setState(() {
        _apps = apps;
        _loading = false;
      });
    } catch (e, st) {
      AppLogger.error('AppsCarouselSheet', 'load failed', e, st);
      if (!mounted) return;
      setState(() {
        _error = 'Could not load apps';
        _loading = false;
      });
    }
  }

  Future<void> _launch(InstalledApp app) async {
    HapticGate.run(HapticFeedback.selectionClick);
    try {
      await AndroidBridge.instance.openApp(app.packageName);
      if (mounted) Navigator.of(context).pop();
    } catch (e, st) {
      AppLogger.error('AppsCarouselSheet', 'openApp failed', e, st);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Center(
      child: ClipPath(
        clipper: _SemicircleClipper(),
        child: Container(
          width: size.width * 0.8,
          height: size.height * 0.4,
          color: const Color(0xFF16121F),
          child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            child: Row(
              children: [
                const Icon(Icons.apps_rounded, size: 18, color: LauncherColors.accent),
                const SizedBox(width: 8),
                const Text(
                  'All Apps',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
                const Spacer(),
                if (!_loading && _error == null)
                  Text(
                    '${_apps.length}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    ),
  ),
);
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: LauncherColors.accent),
      );
    }
    if (_error != null) {
      return Center(
        child: Text(
          _error!,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
        ),
      );
    }
    if (_apps.isEmpty) {
      return Center(
        child: Text(
          'No apps found',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
        ),
      );
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return PageView.builder(
          controller: _controller,
          itemCount: _apps.length,
          itemBuilder: (context, index) {
            final offset = (_controller.hasClients
                    ? _controller.page ?? 0.0
                    : index.toDouble()) -
                index.toDouble();
            return _AppCarouselItem(
              app: _apps[index],
              offset: offset,
              onTap: () => _launch(_apps[index]),
            );
          },
        );
      },
    );
  }
}

/// One cover-flow card: rotates and scales with its distance from the center.
class _AppCarouselItem extends StatelessWidget {
  const _AppCarouselItem({
    required this.app,
    required this.offset,
    required this.onTap,
  });

  final InstalledApp app;
  final double offset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final clamped = offset.clamp(-1.0, 1.0);
    final scale = 1.0 - clamped.abs() * 0.22;
    final rotation = clamped * 0.45;
    final opacity = 1.0 - clamped.abs() * 0.45;

    return GestureDetector(
      onTap: onTap,
      child: Center(
        child: Transform.rotate(
          angle: rotation,
          child: Transform.scale(
            scale: scale,
            child: Opacity(
              opacity: opacity.clamp(0.35, 1.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [LauncherColors.secondary, LauncherColors.accent],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: LauncherColors.accent.withValues(alpha: 0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: FutureBuilder<Uint8List?>(
                      future: AndroidBridge.instance.getAppIcon(app.packageName),
                      builder: (context, snapshot) {
                        final bytes = snapshot.data;
                        if (bytes != null && bytes.isNotEmpty) {
                          return ClipOval(
                            child: Image.memory(
                              bytes,
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                            ),
                          );
                        }
                        return Text(
                          app.name.isEmpty ? '?' : app.name[0].toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Text(
                      app.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SemicircleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, size.height);
    path.arcToPoint(
      Offset(size.width, size.height),
      radius: Radius.circular(size.width / 2),
      clockwise: false,
    );
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
