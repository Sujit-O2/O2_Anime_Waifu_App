import 'dart:math' as math;
import 'dart:typed_data';

import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/widgets/launcher/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_device_apps/flutter_device_apps.dart';

/// Opens the futuristic radial app launcher.
///
/// Installed apps are arranged on concentric circular rings around a fixed
/// central close button. Features:
/// - Real installed application launcher icons (supports adaptive icons, original colors)
/// - Multi-ring concentric positioning with dynamic spacing to prevent icon/label overlap
/// - Scaling for 81+ installed applications across concentric rings and clean pages
/// - Real-time application search and alphabetical navigation
/// - Circular angular rotation by dragging with inertia physics
/// - Fixed central close hub and Android back navigation support
/// - Touch disambiguation to prevent accidental launches during dragging
Future<void> showAppsCarouselSheet(BuildContext context) {
  HapticGate.run(HapticFeedback.lightImpact);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.82),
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

/// Unified model for an installed app with its decoded icon bytes.
class RadialAppItemData {
  final String packageName;
  final String name;
  final Uint8List? iconBytes;
  final bool isSystemApp;

  const RadialAppItemData({
    required this.packageName,
    required this.name,
    this.iconBytes,
    this.isSystemApp = false,
  });

  RadialAppItemData copyWith({Uint8List? iconBytes}) {
    return RadialAppItemData(
      packageName: packageName,
      name: name,
      iconBytes: iconBytes ?? this.iconBytes,
      isSystemApp: isSystemApp,
    );
  }
}

/// Specification for a single concentric circular ring.
class RingSpec {
  final int index;
  final double radius;
  final int capacity;
  final int count;

  const RingSpec({
    required this.index,
    required this.radius,
    required this.capacity,
    required this.count,
  });
}

/// Slot mapping an app to a specific concentric ring and polar coordinates.
class RadialSlot {
  final RadialAppItemData app;
  final double radius;
  final double angle;
  final int index;
  final int ring;

  const RadialSlot({
    required this.app,
    required this.radius,
    required this.angle,
    required this.index,
    required this.ring,
  });
}

class RadialLayoutPlanner {
  static const double iconSize = 40;
  static const double itemWidth = 52;
  static const double itemHeight = 58;
  static const double hubRadius = 34;
  static const double radialGap = 78;
  static const double tangentialSpacing = 82;
  static const double edgeMargin = 8;
  static const int maxRings = 5;
  static const List<int> preferredCapacities = <int>[8, 14, 24, 32, 40];

  static double get innerRadius => math.max(
    hubRadius + itemHeight / 2 + 6,
    tangentialSpacing / (2 * math.sin(math.pi / 8)),
  );

  static double maxRadius(
    Size size, {
    required double topReserved,
    required double bottomReserved,
  }) {
    final availableH = math.max(
      160.0,
      size.height - topReserved - bottomReserved,
    );
    final byWidth = size.width / 2 - itemWidth / 2 - edgeMargin;
    final byHeight = availableH / 2 - itemHeight / 2 - edgeMargin;
    return math.max(40.0, math.min(byWidth, byHeight));
  }

  static Offset wheelCenter(
    Size size, {
    required double topReserved,
    required double bottomReserved,
  }) {
    final availableH = math.max(
      160.0,
      size.height - topReserved - bottomReserved,
    );
    return Offset(size.width / 2, topReserved + availableH / 2);
  }

  static int capacityForRadius(double radius) {
    if (radius <= 0) return 0;
    if (radius * 2 < tangentialSpacing) return 1;
    final ratio = (tangentialSpacing / (radius * 2)).clamp(-1.0, 1.0);
    return math.max(1, (math.pi / math.asin(ratio)).floor());
  }

  static int ringCount(double maxRadius) {
    if (maxRadius <= innerRadius) return 1;
    final count = 1 + ((maxRadius - innerRadius) / radialGap).floor();
    return count.clamp(1, maxRings);
  }

  static List<RingSpec> plan({
    required int appCount,
    required double maxRadius,
  }) {
    if (appCount <= 0) return <RingSpec>[];

    final ringsCount = ringCount(maxRadius);
    final radii = <double>[];
    if (ringsCount == 1) {
      radii.add(maxRadius);
    } else {
      final step = (maxRadius - innerRadius) / (ringsCount - 1);
      for (var i = 0; i < ringsCount; i++) {
        radii.add(innerRadius + step * i);
      }
    }

    final rings = <RingSpec>[];
    var remaining = appCount;
    for (var i = 0; i < radii.length && remaining > 0; i++) {
      final geometric = capacityForRadius(radii[i]);
      final preferred = i < preferredCapacities.length
          ? preferredCapacities[i]
          : 40 + (i - preferredCapacities.length + 1) * 8;
      final capacity = math.min(preferred, geometric);
      if (capacity <= 0) continue;
      final count = math.min(remaining, capacity);
      rings.add(
        RingSpec(index: i, radius: radii[i], capacity: capacity, count: count),
      );
      remaining -= count;
    }
    return rings;
  }

  static int capacity(double maxRadius) {
    return plan(
      appCount: 100000,
      maxRadius: maxRadius,
    ).fold<int>(0, (sum, ring) => sum + ring.capacity);
  }

  static double phaseForRing(int index, int count) {
    if (index <= 0 || count <= 0) return 0;
    return (math.pi / count) * (index.isOdd ? 1.0 : 0.5);
  }
}

class _RadialAppLauncherState extends State<_RadialAppLauncher>
    with TickerProviderStateMixin {
  static const double _iconSize = RadialLayoutPlanner.iconSize;
  static const double _itemWidth = RadialLayoutPlanner.itemWidth;
  static const double _hubRadius = RadialLayoutPlanner.hubRadius;

  late final AnimationController _enterController;
  late final AnimationController _decayController;
  Animation<double>? _decayAnimation;

  final TextEditingController _searchController = TextEditingController();
  List<RadialAppItemData> _allApps = <RadialAppItemData>[];
  List<RadialAppItemData> _filteredApps = <RadialAppItemData>[];

  bool _loading = true;
  String? _error;
  int _page = 0;
  double _rotation = 0.0;
  bool _closing = false;
  bool _isDragging = false;
  double _dragDistance = 0.0;
  DateTime? _lastDragEndTime;
  Offset? _lastPanPos;
  double _lastAngularVelocity = 0.0;
  DateTime? _lastPanTime;

  String _searchQuery = '';
  String? _selectedAlpha;
  String? _focusedPackage;
  Size _viewportSize = Size.zero;
  EdgeInsets _viewPadding = EdgeInsets.zero;

  // In-memory cache for loaded icon bytes across instances
  static final Map<String, Uint8List?> _globalIconCache = {};

  @override
  void initState() {
    super.initState();
    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..forward();

    _decayController = AnimationController(vsync: this);
    _decayController.addListener(_onDecayTick);

    _searchController.addListener(_onSearchChanged);
    _loadApps();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _decayController.removeListener(_onDecayTick);
    _decayController.dispose();
    _enterController.dispose();
    super.dispose();
  }

  void _onDecayTick() {
    if (_decayAnimation != null && mounted) {
      setState(() {
        _rotation = _decayAnimation!.value;
      });
    }
  }

  void _onSearchChanged() {
    if (!mounted) return;
    setState(() {
      _searchQuery = _searchController.text.trim();
      _selectedAlpha = null;
      _filteredApps = _filterApps();
      _page = 0;
    });
  }

  void _onAlphaTap(String? letter) {
    HapticGate.run(HapticFeedback.selectionClick);
    if (!mounted) return;
    setState(() {
      if (_selectedAlpha == letter) {
        _selectedAlpha = null;
      } else {
        _selectedAlpha = letter;
      }
      _searchQuery = '';
      _searchController.clear();
      _filteredApps = _filterApps();
      _page = 0;
      _focusedPackage = null;
    });
  }

  Future<void> _loadApps() async {
    try {
      List<RadialAppItemData> apps = <RadialAppItemData>[];

      try {
        final bridgeApps = await AndroidBridge.instance.getInstalledApps(
          includeSystem: true,
          includeIcons: true,
        );
        if (bridgeApps.isNotEmpty) {
          apps = bridgeApps
              .map((a) {
                final pkg = a.packageName;
                final bytes = a.iconBytes;
                if (bytes != null && bytes.isNotEmpty) {
                  _globalIconCache[pkg] = bytes;
                  AppIcon.cacheIcon(pkg, bytes);
                }
                return RadialAppItemData(
                  packageName: pkg,
                  name: a.name.trim().isNotEmpty ? a.name.trim() : pkg,
                  iconBytes: AppIcon.getCachedIcon(pkg),
                  isSystemApp: a.isSystemApp,
                );
              })
              .where((a) => a.packageName.isNotEmpty)
              .toList();
        }
      } catch (e) {
        AppLogger.warn(
          'RadialAppLauncher',
          'AndroidBridge.getInstalledApps failed: $e',
        );
      }

      if (apps.isEmpty) {
        try {
          final deviceApps = await FlutterDeviceApps.listApps(
            includeSystem: true,
            onlyLaunchable: true,
            includeIcons: true,
          );

          apps = deviceApps
              .map((a) {
                final pkg = a.packageName ?? '';
                final name = (a.appName != null && a.appName!.trim().isNotEmpty)
                    ? a.appName!.trim()
                    : pkg;
                final bytes = a.iconBytes;
                if (bytes != null && bytes.isNotEmpty) {
                  _globalIconCache[pkg] = bytes;
                  AppIcon.cacheIcon(pkg, bytes);
                }
                return RadialAppItemData(
                  packageName: pkg,
                  name: name,
                  iconBytes: AppIcon.getCachedIcon(pkg),
                  isSystemApp: a.isSystem ?? false,
                );
              })
              .where((a) => a.packageName.isNotEmpty)
              .toList();
        } catch (e) {
          AppLogger.warn(
            'RadialAppLauncher',
            'FlutterDeviceApps.listApps fallback: $e',
          );
        }
      }

      apps.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

      if (!mounted) return;
      setState(() {
        _allApps = apps;
        _filteredApps = _filterApps();
        _loading = false;
        _error = apps.isEmpty ? 'No applications found' : null;
      });

      _lazyLoadMissingIcons(apps);
    } catch (e, st) {
      AppLogger.error('RadialAppLauncher', 'load failed', e, st);
      if (!mounted) return;
      setState(() {
        _error = 'Could not load applications';
        _loading = false;
      });
    }
  }

  void _lazyLoadMissingIcons(List<RadialAppItemData> apps) {
    for (final app in apps) {
      if (app.iconBytes != null && app.iconBytes!.isNotEmpty) continue;
      () async {
        final bytes = await AppIcon.getIcon(app.packageName);
        if (bytes != null && bytes.isNotEmpty && mounted) {
          _globalIconCache[app.packageName] = bytes;
          AppIcon.cacheIcon(app.packageName, bytes);
          setState(() {
            _allApps = _allApps.map((a) {
              if (a.packageName == app.packageName) {
                return a.copyWith(iconBytes: bytes);
              }
              return a;
            }).toList();
            _filteredApps = _filterApps();
          });
        }
      }();
    }
  }

  List<RadialAppItemData> _filterApps() {
    final query = _searchQuery.toLowerCase();
    final alpha = _selectedAlpha?.toLowerCase();
    final result = <RadialAppItemData>[];

    for (final app in _allApps) {
      final name = app.name.toLowerCase();
      final packageName = app.packageName.toLowerCase();
      if (query.isNotEmpty &&
          !name.contains(query) &&
          !packageName.contains(query)) {
        continue;
      }
      if (alpha != null && alpha.isNotEmpty && !name.startsWith(alpha)) {
        continue;
      }
      result.add(app);
    }
    return result;
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    HapticGate.run(HapticFeedback.lightImpact);
    await _enterController.reverse();
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _onBackgroundTap() {
    if (_closing || _isDragging) return;
    if (_lastDragEndTime != null &&
        DateTime.now().difference(_lastDragEndTime!).inMilliseconds < 220) {
      return;
    }
    _close();
  }

  Future<void> _launch(RadialAppItemData app) async {
    if (_closing) return;
    HapticGate.run(HapticFeedback.selectionClick);
    setState(() => _focusedPackage = app.packageName);

    try {
      bool opened = false;
      try {
        opened = await FlutterDeviceApps.openApp(app.packageName);
      } catch (_) {
        // best-effort: failure is non-critical
      }

      if (!opened) {
        opened = await AndroidBridge.instance.openApp(app.packageName);
      }

      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } catch (e, st) {
      AppLogger.error('RadialAppLauncher', 'openApp failed', e, st);
    }
  }

  void _onAppTap(RadialAppItemData app) {
    if (_closing || _isDragging) return;
    if (_lastDragEndTime != null &&
        DateTime.now().difference(_lastDragEndTime!).inMilliseconds < 220) {
      return;
    }
    _launch(app);
  }

  void _changePage(int delta) {
    final maxRadius = _calculateMaxRadius();
    final totalPages = _pageCount(maxRadius);
    final nextPage = (_page + delta).clamp(0, totalPages - 1);
    if (nextPage != _page) {
      HapticGate.run(HapticFeedback.lightImpact);
      setState(() {
        _page = nextPage;
        _rotation = 0.0;
        _focusedPackage = null;
      });
    }
  }

  ({double top, double bottom}) get _reservedSpace {
    return (top: _viewPadding.top + 130.0, bottom: _viewPadding.bottom + 68.0);
  }

  double _calculateMaxRadius() {
    final reserved = _reservedSpace;
    return RadialLayoutPlanner.maxRadius(
      _viewportSize,
      topReserved: reserved.top,
      bottomReserved: reserved.bottom,
    );
  }

  Offset _calculateWheelCenter() {
    final reserved = _reservedSpace;
    return RadialLayoutPlanner.wheelCenter(
      _viewportSize,
      topReserved: reserved.top,
      bottomReserved: reserved.bottom,
    );
  }

  List<RingSpec> _planRings(int totalAppsOnPage, double maxRadius) {
    return RadialLayoutPlanner.plan(
      appCount: totalAppsOnPage,
      maxRadius: maxRadius,
    );
  }

  int _pageCapacity(double maxRadius) {
    return math.max(1, RadialLayoutPlanner.capacity(maxRadius));
  }

  int _pageCount(double maxRadius) {
    if (_filteredApps.isEmpty) return 1;
    final capacity = _pageCapacity(maxRadius);
    return math.max(1, (_filteredApps.length / capacity).ceil());
  }

  List<RadialAppItemData> _currentPageApps(double maxRadius) {
    if (_filteredApps.isEmpty) return <RadialAppItemData>[];
    final capacity = _pageCapacity(maxRadius);
    final start = _page * capacity;
    if (start >= _filteredApps.length) return <RadialAppItemData>[];
    final end = math.min(start + capacity, _filteredApps.length);
    return _filteredApps.sublist(start, end);
  }

  List<RadialSlot> _buildSlots(List<RadialAppItemData> apps, double maxRadius) {
    if (apps.isEmpty) return <RadialSlot>[];
    final plan = _planRings(apps.length, maxRadius);
    final slots = <RadialSlot>[];
    var appIdx = 0;

    for (final ring in plan) {
      if (ring.count <= 0) continue;
      final phaseOffset = RadialLayoutPlanner.phaseForRing(
        ring.index,
        ring.count,
      );

      const startAngle = -math.pi / 2.0; // 12 o'clock top anchor

      for (var i = 0; i < ring.count && appIdx < apps.length; i++) {
        final angle = startAngle + phaseOffset + (2 * math.pi * i / ring.count);
        slots.add(
          RadialSlot(
            app: apps[appIdx],
            radius: ring.radius,
            angle: angle,
            index: appIdx,
            ring: ring.index,
          ),
        );
        appIdx++;
      }
    }
    return slots;
  }

  void _onPanStart(DragStartDetails details) {
    _decayController.stop();
    _lastPanPos = details.globalPosition;
    _lastPanTime = DateTime.now();
    _dragDistance = 0.0;
    _isDragging = false;
    _lastAngularVelocity = 0.0;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final currentPos = details.globalPosition;
    final lastPos = _lastPanPos;
    final now = DateTime.now();

    if (lastPos != null) {
      final delta = (currentPos - lastPos).distance;
      _dragDistance += delta;
      if (_dragDistance > 7.0) {
        _isDragging = true;
      }

      final center = _calculateWheelCenter();
      final r = (currentPos - center).distance;

      // Only calculate angular rotation if touch is outside the central close hub
      if (r > _hubRadius) {
        final aPrev = math.atan2(
          lastPos.dy - center.dy,
          lastPos.dx - center.dx,
        );
        final aCurr = math.atan2(
          currentPos.dy - center.dy,
          currentPos.dx - center.dx,
        );
        var dAngle = aCurr - aPrev;

        // Wrap around -pi .. pi boundary
        if (dAngle > math.pi) dAngle -= 2 * math.pi;
        if (dAngle < -math.pi) dAngle += 2 * math.pi;

        final dt = _lastPanTime != null
            ? math.max(
                0.001,
                (now.difference(_lastPanTime!).inMicroseconds) / 1000000.0,
              )
            : 0.016;

        setState(() {
          _rotation += dAngle;
          _lastAngularVelocity = dAngle / dt;
        });
      }
    }

    _lastPanPos = currentPos;
    _lastPanTime = now;
  }

  void _onPanEnd(DragEndDetails details) {
    _lastDragEndTime = DateTime.now();
    _lastPanPos = null;

    final vY = details.velocity.pixelsPerSecond.dy;
    final vX = details.velocity.pixelsPerSecond.dx;

    // Detect distinct vertical swipe for page transitions
    if (vY.abs() > 320 && vY.abs() > vX.abs() * 1.5) {
      if (vY < -320) {
        _changePage(1); // Swipe up -> next page
      } else if (vY > 320) {
        _changePage(-1); // Swipe down -> previous page
      }
      _isDragging = false;
      return;
    }

    // Run smooth inertia decay animation on release
    if (_lastAngularVelocity.abs() > 0.6) {
      final targetDelta = (_lastAngularVelocity * 0.28).clamp(
        -math.pi * 1.5,
        math.pi * 1.5,
      );
      final startRot = _rotation;
      final endRot = _rotation + targetDelta;

      _decayAnimation = Tween<double>(begin: startRot, end: endRot).animate(
        CurvedAnimation(parent: _decayController, curve: Curves.decelerate),
      );
      _decayController.duration = const Duration(milliseconds: 650);
      _decayController.forward(from: 0.0);
    }

    if (_isDragging) {
      Future.delayed(const Duration(milliseconds: 120), () {
        if (mounted) setState(() => _isDragging = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _onBackgroundTap,
          onPanStart: _onPanStart,
          onPanUpdate: _onPanUpdate,
          onPanEnd: _onPanEnd,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final mediaSize = MediaQuery.sizeOf(context);
              _viewportSize = Size(
                constraints.maxWidth.isFinite
                    ? constraints.maxWidth
                    : mediaSize.width,
                constraints.maxHeight.isFinite
                    ? constraints.maxHeight
                    : mediaSize.height,
              );
              _viewPadding = MediaQuery.paddingOf(context);

              final maxRadius = _calculateMaxRadius();
              final pageCount = _pageCount(maxRadius);
              if (_page >= pageCount) _page = math.max(0, pageCount - 1);
              final pageApps = _currentPageApps(maxRadius);
              final slots = _buildSlots(pageApps, maxRadius);
              final center = _calculateWheelCenter();

              return Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(
                            0.0,
                            (center.dy / _viewportSize.height) * 2.0 - 1.0,
                          ),
                          radius: 0.95,
                          colors: [
                            LauncherColors.secondary.withValues(alpha: 0.16),
                            LauncherColors.accent.withValues(alpha: 0.08),
                            Colors.black.withValues(alpha: 0.88),
                          ],
                          stops: const [0.0, 0.55, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: _viewPadding.top + 10,
                    left: 18,
                    right: 18,
                    child: _buildSearchField(),
                  ),
                  Positioned(
                    top: _viewPadding.top + 58,
                    left: 0,
                    right: 0,
                    child: _buildAlphaChips(),
                  ),
                  Positioned(
                    top: _viewPadding.top + 98,
                    left: 0,
                    right: 0,
                    child: _buildHeaderPill(pageCount),
                  ),
                  Positioned(
                    left: center.dx - maxRadius - 16,
                    top: center.dy - maxRadius - 16,
                    width: (maxRadius + 16) * 2,
                    height: (maxRadius + 16) * 2,
                    child: AnimatedBuilder(
                      animation: _enterController,
                      builder: (context, _) {
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            _buildDecorativeRings(slots, maxRadius),
                            for (final slot in slots)
                              _buildRadialAppItemWidget(slot, slots.length),
                            _buildFixedCenterHub(),
                          ],
                        );
                      },
                    ),
                  ),
                  Positioned(
                    bottom: _viewPadding.bottom + 16,
                    left: 0,
                    right: 0,
                    child: _buildFooter(pageCount),
                  ),
                  if (_loading || _error != null)
                    Center(child: _buildStatusOverlay()),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.16),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Search ${_allApps.length} apps...',
          hintStyle: TextStyle(
            color: Colors.white.withValues(alpha: 0.42),
            fontSize: 13,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: Colors.white.withValues(alpha: 0.55),
            size: 19,
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  color: Colors.white.withValues(alpha: 0.6),
                  onPressed: () {
                    _searchController.clear();
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 10,
          ),
        ),
      ),
    );
  }

  List<String> get _alphaLetters {
    final letters = <String>{};
    for (final app in _allApps) {
      final name = app.name.trim();
      if (name.isNotEmpty) {
        letters.add(name[0].toUpperCase());
      }
    }
    return letters.toList()..sort();
  }

  Widget _buildAlphaChips() {
    final letters = _alphaLetters;
    if (letters.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 32,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        itemCount: letters.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            final isAllSelected =
                _selectedAlpha == null && _searchQuery.isEmpty;
            return GestureDetector(
              onTap: () => _onAlphaTap(null),
              child: Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: isAllSelected
                      ? LauncherColors.accent
                      : Colors.white.withValues(alpha: 0.08),
                  border: Border.all(
                    color: isAllSelected
                        ? LauncherColors.accentSoft
                        : Colors.white.withValues(alpha: 0.12),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  'ALL',
                  style: TextStyle(
                    color: isAllSelected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.7),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            );
          }

          final letter = letters[index - 1];
          final selected = _selectedAlpha == letter;

          return GestureDetector(
            onTap: () => _onAlphaTap(letter),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                    ? LauncherColors.accent
                    : Colors.white.withValues(alpha: 0.07),
                border: Border.all(
                  color: selected
                      ? LauncherColors.accentSoft
                      : Colors.white.withValues(alpha: 0.10),
                  width: 0.8,
                ),
              ),
              child: Text(
                letter,
                style: TextStyle(
                  color: selected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.72),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderPill(int pageCount) {
    final title = _searchQuery.isNotEmpty
        ? 'SEARCH  ·  ${_filteredApps.length}'
        : (_selectedAlpha != null
              ? 'LETTER $_selectedAlpha  ·  ${_filteredApps.length}'
              : 'ALL APPS  ·  ${_filteredApps.length}');

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: LauncherColors.accent.withValues(alpha: 0.25),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.apps_rounded,
              size: 14,
              color: LauncherColors.accent,
            ),
            const SizedBox(width: 7),
            Text(
              title,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDecorativeRings(List<RadialSlot> slots, double maxRadius) {
    final uniqueRadii = <double>{};
    for (final slot in slots) {
      uniqueRadii.add(slot.radius);
    }

    return IgnorePointer(
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final radius in uniqueRadii)
            Container(
              width: radius * 2,
              height: radius * 2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: LauncherColors.secondary.withValues(alpha: 0.14),
                  width: 1.0,
                ),
              ),
            ),
          Container(
            width: maxRadius * 2,
            height: maxRadius * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: LauncherColors.accent.withValues(alpha: 0.07),
                width: 0.8,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRadialAppItemWidget(RadialSlot slot, int totalOnPage) {
    final stagger = totalOnPage <= 1
        ? 0.0
        : slot.index / (totalOnPage - 1) * 0.35;
    final interval = Interval(
      stagger,
      math.min(1.0, stagger + 0.65),
      curve: Curves.easeOutCubic,
    );
    final progress = interval
        .transform(_enterController.value)
        .clamp(0.0, 1.0)
        .toDouble();

    final currentAngle = slot.angle + _rotation;
    final dx = slot.radius * math.cos(currentAngle);
    final dy = slot.radius * math.sin(currentAngle);

    final isSelected = _focusedPackage == slot.app.packageName;

    return Transform.translate(
      offset: Offset(dx, dy),
      child: Opacity(
        opacity: progress,
        child: Transform.scale(
          scale: 0.9 + (0.1 * progress),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _onAppTap(slot.app),
            onLongPress: () {
              HapticGate.run(HapticFeedback.selectionClick);
              setState(() => _focusedPackage = slot.app.packageName);
            },
            child: RadialAppItem(
              app: slot.app,
              iconSize: _iconSize,
              itemWidth: _itemWidth,
              isSelected: isSelected,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFixedCenterHub() {
    final pulse = 1.0 + math.sin(_enterController.value * math.pi) * 0.04;

    return Transform.scale(
      scale: pulse,
      child: GestureDetector(
        onTap: _close,
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [LauncherColors.accent, LauncherColors.secondary],
            ),
            boxShadow: [
              BoxShadow(
                color: LauncherColors.accent.withValues(alpha: 0.42),
                blurRadius: 22,
                spreadRadius: 2,
              ),
            ],
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.28),
              width: 1.2,
            ),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.close_rounded,
            key: ValueKey('radial_close_button'),
            color: Colors.white,
            size: 26,
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(int pageCount) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (pageCount > 1) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < pageCount; i++)
                GestureDetector(
                  onTap: () {
                    HapticGate.run(HapticFeedback.selectionClick);
                    setState(() {
                      _page = i;
                      _rotation = 0.0;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    width: i == _page ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: i == _page
                          ? LauncherColors.accent
                          : Colors.white.withValues(alpha: 0.28),
                      boxShadow: i == _page
                          ? [
                              BoxShadow(
                                color: LauncherColors.accent.withValues(
                                  alpha: 0.6,
                                ),
                                blurRadius: 6,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        Text(
          pageCount > 1
              ? 'drag to rotate · page ${_page + 1}/$pageCount · tap to open'
              : 'drag to rotate · tap to open',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.44),
            fontSize: 11,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusOverlay() {
    if (_error != null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 32),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        ),
        child: Text(
          _error!,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.85),
            fontSize: 13,
          ),
        ),
      );
    }
    return const CircularProgressIndicator(color: LauncherColors.accent);
  }
}

/// A single application item in the radial wheel.
///
/// Displays:
/// - Real launcher icon without any pink background or generated letter replacements
/// - Neutral fallback container only when icon bytes cannot be retrieved
/// - Crisp, readable application label with text shadow
/// - Subtle selection aura when focused
class RadialAppItem extends StatelessWidget {
  final RadialAppItemData app;
  final double iconSize;
  final double itemWidth;
  final bool isSelected;

  const RadialAppItem({
    super.key,
    required this.app,
    required this.iconSize,
    required this.itemWidth,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final bytes = app.iconBytes;

    return SizedBox(
      width: itemWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon presentation
          Container(
            width: iconSize,
            height: iconSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: LauncherColors.accent.withValues(alpha: 0.75),
                        blurRadius: 14,
                        spreadRadius: 2,
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: bytes != null && bytes.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      bytes,
                      width: iconSize,
                      height: iconSize,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                      gaplessPlayback: true,
                    ),
                  )
                : Container(
                    width: iconSize,
                    height: iconSize,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                        width: 0.8,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.apps_rounded,
                      size: iconSize * 0.52,
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                  ),
          ),
          const SizedBox(height: 4),
          // Readable label with subtle drop shadow
          SizedBox(
            width: itemWidth,
            child: Text(
              app.name.trim().isEmpty ? '?' : app.name.trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Outfit',
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.15,
                shadows: [
                  Shadow(color: Colors.black, blurRadius: 4),
                  Shadow(color: Colors.black, blurRadius: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
