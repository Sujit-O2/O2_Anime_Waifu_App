import 'dart:math' as math;
import 'dart:typed_data';

import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

/// Opens a futuristic radial app launcher.
///
/// Installed apps are placed on concentric rings around a central hub instead
/// of a grid or list. Drag horizontally to rotate the rings, swipe vertically
/// to move between pages when there are many apps, tap an icon to launch it,
/// tap outside or press Android back to dismiss.
Future<void> showAppsCarouselSheet(BuildContext context) {
  HapticGate.run(HapticFeedback.lightImpact);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.78),
    transitionDuration: Duration.zero,
    pageBuilder: (context, animation, secondaryAnimation) =>
        const _RadialAppLauncher(),
  );
}

class _RadialAppLauncher extends StatefulWidget {
  const _RadialAppLauncher();

  @override
  State<_RadialAppLauncher> createState() => _RadialAppLauncherState();
}

class _RadialAppLauncherState extends State<_RadialAppLauncher>
    with TickerProviderStateMixin {
  static const int _maxRingsPerPage = 7;
  static const double _startRadius = 92.0;
  static const double _minSpacing = 54.0;

  late final AnimationController _enter;
  List<InstalledApp> _apps = <InstalledApp>[];
  bool _loading = true;
  String? _error;
  int _page = 0;
  double _rotation = 0.0;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )..forward();
    _loadApps();
  }

  @override
  void dispose() {
    _enter.dispose();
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
      AppLogger.error('RadialAppLauncher', 'load failed', e, st);
      if (!mounted) return;
      setState(() {
        _error = 'Could not load apps';
        _loading = false;
      });
    }
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    HapticGate.run(HapticFeedback.lightImpact);
    await _enter.reverse();
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _launch(InstalledApp app) async {
    if (_closing) return;
    HapticGate.run(HapticFeedback.selectionClick);
    try {
      await AndroidBridge.instance.openApp(app.packageName);
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } catch (e, st) {
      AppLogger.error('RadialAppLauncher', 'openApp failed', e, st);
    }
  }

  void _changePage(int delta) {
    final pageCount = _pageCount(_maxRadius);
    final next = (_page + delta).clamp(0, pageCount - 1);
    if (next != _page) {
      HapticGate.run(HapticFeedback.lightImpact);
      setState(() => _page = next);
    }
  }

  double get _maxRadius {
    final size = MediaQuery.sizeOf(context);
    return math.min(size.width, size.height) * 0.40;
  }

  int _ringCapacity(double radius) {
    return math.max(6, (2 * math.pi * radius / _minSpacing).floor());
  }

  int _pageCapacity(double maxRadius) {
    var total = 0;
    for (var ring = 0; ring < _maxRingsPerPage; ring++) {
      final step = (maxRadius - _startRadius) /
          math.max(1, _maxRingsPerPage - 1);
      total += _ringCapacity(_startRadius + ring * step);
    }
    return total;
  }

  int _pageCount(double maxRadius) {
    if (_apps.isEmpty) return 1;
    final capacity = _pageCapacity(maxRadius);
    return math.max(1, (_apps.length / capacity).ceil());
  }

  List<InstalledApp> _currentPageApps(double maxRadius) {
    if (_apps.isEmpty) return <InstalledApp>[];
    final capacity = _pageCapacity(maxRadius);
    final start = _page * capacity;
    if (start >= _apps.length) return <InstalledApp>[];
    final end = math.min(start + capacity, _apps.length);
    return _apps.sublist(start, end);
  }

  List<_RadialSlot> _buildSlots(
    List<InstalledApp> apps,
    double maxRadius,
  ) {
    if (apps.isEmpty) return <_RadialSlot>[];

    var ringCount = 3;
    while (ringCount < _maxRingsPerPage) {
      final step = (maxRadius - _startRadius) / math.max(1, ringCount - 1);
      var total = 0;
      for (var r = 0; r < ringCount; r++) {
        total += _ringCapacity(_startRadius + r * step);
      }
      if (total >= apps.length) break;
      ringCount++;
    }

    final step = (maxRadius - _startRadius) / math.max(1, ringCount - 1);
    final slots = <_RadialSlot>[];
    var index = 0;
    for (var ring = 0; ring < ringCount && index < apps.length; ring++) {
      final radius = _startRadius + ring * step;
      final capacity = _ringCapacity(radius);
      final count = math.min(capacity, apps.length - index);
      final phase = ring.isOdd ? math.pi / count : -math.pi / 2;

      for (var i = 0; i < count; i++) {
        slots.add(_RadialSlot(
          app: apps[index + i],
          radius: radius,
          angle: phase + 2 * math.pi * i / count,
          index: index + i,
          ring: ring,
        ));
      }
      index += count;
    }
    return slots;
  }

  @override
  Widget build(BuildContext context) {
    final maxRadius = _maxRadius;
    final pageCount = _pageCount(maxRadius);
    if (_page >= pageCount) _page = pageCount - 1;
    final pageApps = _currentPageApps(maxRadius);
    final slots = _buildSlots(pageApps, maxRadius);
    final canvas = maxRadius * 2 + 96;
    final totalOnPage = slots.length;

    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _close,
                onHorizontalDragUpdate: (details) {
                  setState(() {
                    _rotation += details.primaryDelta! * 0.006;
                  });
                },
                onVerticalDragEnd: (details) {
                  final dy = details.primaryVelocity ?? 0;
                  if (dy < -180) {
                    _changePage(1);
                  } else if (dy > 180) {
                    _changePage(-1);
                  }
                },
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        LauncherColors.secondary.withValues(alpha: 0.10),
                        Colors.black.withValues(alpha: 0.82),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.paddingOf(context).top + 16,
              left: 0,
              right: 0,
              child: _buildHeader(pageCount),
            ),
            Center(
              child: AnimatedBuilder(
                animation: _enter,
                builder: (context, _) {
                  return SizedBox(
                    width: canvas,
                    height: canvas,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        _buildDecorativeRings(slots, maxRadius),
                        for (final slot in slots)
                          _buildAnimatedApp(slot, totalOnPage),
                        _buildCenterHub(),
                      ],
                    ),
                  );
                },
              ),
            ),
            Positioned(
              bottom: MediaQuery.paddingOf(context).bottom + 18,
              left: 0,
              right: 0,
              child: _buildFooter(pageCount),
            ),
            if (_loading || _error != null)
              Center(child: _buildStatus()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(int pageCount) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    LauncherColors.accent.withValues(alpha: 0.16),
                    LauncherColors.secondary.withValues(alpha: 0.12),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.apps_rounded,
                      size: 16, color: LauncherColors.accent),
                  const SizedBox(width: 8),
                  Text(
                    'ALL APPS  ·  ${_apps.length}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.86),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (pageCount > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.swipe_rounded,
                  size: 13, color: Colors.white.withValues(alpha: 0.40)),
              const SizedBox(width: 4),
              Text(
                'swipe up · page ${_page + 1}/$pageCount',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.40),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildDecorativeRings(List<_RadialSlot> slots, double maxRadius) {
    final rings = <double>{};
    for (final slot in slots) {
      rings.add(slot.radius);
    }
    return IgnorePointer(
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final radius in rings)
            Container(
              width: radius * 2,
              height: radius * 2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: LauncherColors.secondary.withValues(alpha: 0.10),
                  width: 1,
                ),
              ),
            ),
          Container(
            width: maxRadius * 2 + 28,
            height: maxRadius * 2 + 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: LauncherColors.accent.withValues(alpha: 0.06),
                width: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedApp(_RadialSlot slot, int total) {
    final stagger = total <= 1 ? 0.0 : slot.index / (total - 1) * 0.40;
    final interval = Interval(
      stagger,
      math.min(1.0, stagger + 0.60),
      curve: Curves.easeOutBack,
    );
    final progress = interval.transform(_enter.value).clamp(0.0, 1.08);

    final angle = slot.angle + _rotation + (1 - progress) * 0.5;
    final radius = slot.radius * progress;
    final dx = radius * math.cos(angle);
    final dy = radius * math.sin(angle);
    final scale = (0.35 + 0.65 * progress).clamp(0.0, 1.08);

    return Transform.translate(
      offset: Offset(dx, dy),
      child: Transform.scale(
        scale: scale,
        child: Opacity(
          opacity: progress.clamp(0.0, 1.0),
          child: _RadialAppItem(
            app: slot.app,
            onTap: () => _launch(slot.app),
          ),
        ),
      ),
    );
  }

  Widget _buildCenterHub() {
    final pulse = 1.0 + math.sin(_enter.value * math.pi) * 0.06;
    return Transform.scale(
      scale: pulse,
      child: GestureDetector(
        onTap: _close,
        child: Container(
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [LauncherColors.accent, LauncherColors.secondary],
            ),
            boxShadow: [
              BoxShadow(
                color: LauncherColors.accent.withValues(alpha: 0.45),
                blurRadius: 28,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
        ),
      ),
    );
  }

  Widget _buildStatus() {
    if (_error != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          _error!,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.75)),
        ),
      );
    }
    return const CircularProgressIndicator(color: LauncherColors.accent);
  }

  Widget _buildFooter(int pageCount) {
    return IgnorePointer(
      child: Column(
        children: [
          if (pageCount > 1)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < pageCount; i++)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: i == _page
                          ? LauncherColors.accent
                          : Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
              ],
            ),
          if (pageCount > 1) const SizedBox(height: 10),
          Text(
            'drag to rotate  ·  tap an app to open',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.38),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _RadialSlot {
  final InstalledApp app;
  final double radius;
  final double angle;
  final int index;
  final int ring;

  const _RadialSlot({
    required this.app,
    required this.radius,
    required this.angle,
    required this.index,
    required this.ring,
  });
}

class _RadialAppItem extends StatelessWidget {
  final InstalledApp app;
  final VoidCallback onTap;

  const _RadialAppItem({required this.app, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 62,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [LauncherColors.secondary, LauncherColors.accent],
                ),
                boxShadow: LauncherColors.glassShadow(
                  LauncherColors.accent,
                  opacity: 0.30,
                ),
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
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                      ),
                    );
                  }
                  return Text(
                    app.name.isEmpty ? '?' : app.name[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 5),
            Text(
              app.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.82),
                fontSize: 9,
                fontWeight: FontWeight.w600,
                shadows: const [
                  Shadow(color: Colors.black, blurRadius: 4),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
