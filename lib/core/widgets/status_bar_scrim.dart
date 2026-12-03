import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Dark scrim painted over the status-bar band and system navigation-bar band
/// ONLY while the keyboard is revealed (`viewInsets.bottom > 0`).
///
/// The app runs `SystemUiMode.immersiveSticky`, so `padding.top` and
/// `padding.bottom` are normally 0. Opening the keyboard resizes or overlays
/// the window and makes Android reveal the status bar and/or system
/// navigation bar; without dark scrims and a global dark [SystemUiOverlayStyle],
/// light scaffolds or Android's system contrast scrims appear as white bands
/// when typing starts.
///
/// Gating on the keyboard too keeps the clock/battery area unpainted in
/// normal use — some devices report `padding.top > 0` permanently, which made
/// the band cover the status-bar icons all the time.
class StatusBarScrim extends StatefulWidget {
  const StatusBarScrim({super.key, required this.child});

  final Widget child;

  /// Opaque near-black so a light page can never bleed through the band.
  static const Color color = Color(0xFF0B0B12);

  /// Shared dark overlay style applied globally and on AppBars so Android
  /// status/navigation/IME bars stay dark with light icons and no system
  /// contrast scrim.
  static const SystemUiOverlayStyle overlayStyle = SystemUiOverlayStyle(
    statusBarColor: color,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: color,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarDividerColor: Colors.transparent,
    systemStatusBarContrastEnforced: false,
    systemNavigationBarContrastEnforced: false,
  );

  /// Re-applies immersive sticky mode together with [overlayStyle].
  static Future<void> applyImmersiveMode() async {
    SystemChrome.setSystemUIOverlayStyle(overlayStyle);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  /// Shows the top status bar over the dark scrim while the keyboard is open
  /// (keeping the bottom navigation bar hidden) so SystemUI does not paint an
  /// un-themed light bar over the top status-bar/cutout region.
  static Future<void> applyKeyboardOpenMode() async {
    SystemChrome.setSystemUIOverlayStyle(overlayStyle);
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: <SystemUiOverlay>[SystemUiOverlay.top],
    );
  }

  /// Test hook — the painted top band only exists while bars are revealed.
  static const ValueKey<String> scrimKey = ValueKey('status-bar-scrim');

  /// Test hook — the painted bottom nav-bar band only exists while the
  /// keyboard is revealed.
  static const ValueKey<String> bottomScrimKey = ValueKey(
    'navigation-bar-scrim',
  );

  @override
  State<StatusBarScrim> createState() => _StatusBarScrimState();
}

class _StatusBarScrimState extends State<StatusBarScrim> {
  bool? _keyboardVisible;
  double _lastKnownTopPadding = 0;
  double _lastKnownBottomPadding = 0;

  Widget _buildScrimBand({
    required ValueKey<String> key,
    required double height,
    required bool isTop,
  }) {
    return PositionedDirectional(
      start: 0,
      end: 0,
      top: isTop ? 0 : null,
      bottom: isTop ? null : 0,
      height: height,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: ColoredBox(key: key, color: StatusBarScrim.color),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final viewInsetBottom = MediaQuery.viewInsetsOf(context).bottom;
    final keyboardRevealed = viewInsetBottom > 0;

    final observedTop = padding.top > 0 ? padding.top : viewPadding.top;
    if (observedTop > 0) {
      _lastKnownTopPadding = observedTop;
    }

    final observedBottom = padding.bottom > 0
        ? padding.bottom
        : viewPadding.bottom;
    if (observedBottom > 0) {
      _lastKnownBottomPadding = observedBottom;
    }

    if (_keyboardVisible != keyboardRevealed) {
      _keyboardVisible = keyboardRevealed;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(
            keyboardRevealed
                ? StatusBarScrim.applyKeyboardOpenMode()
                : StatusBarScrim.applyImmersiveMode(),
          );
        }
      });
    }
    if (!keyboardRevealed) return widget.child;

    final effectiveTop = observedTop > 0 ? observedTop : _lastKnownTopPadding;
    final topScrimHeight = effectiveTop > 0 ? effectiveTop + 2.0 : 24.0;

    final effectiveBottom = observedBottom > 0
        ? observedBottom
        : _lastKnownBottomPadding;
    final rawBottomScrimHeight = effectiveBottom > 0
        ? effectiveBottom + 2.0
        : 48.0;
    final bottomScrimHeight = math.min(viewInsetBottom, rawBottomScrimHeight);

    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        _buildScrimBand(
          key: StatusBarScrim.scrimKey,
          height: topScrimHeight,
          isTop: true,
        ),
        if (bottomScrimHeight > 0)
          _buildScrimBand(
            key: StatusBarScrim.bottomScrimKey,
            height: bottomScrimHeight,
            isTop: false,
          ),
      ],
    );
  }
}
