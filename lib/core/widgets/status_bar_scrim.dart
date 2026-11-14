import 'package:flutter/material.dart';

/// Dark scrim painted over the status-bar band while the system status bar
/// is revealed (bar height in `MediaQuery.padding.top` > 0).
///
/// The app runs `SystemUiMode.immersiveSticky`, so `padding.top` is 0 in the
/// normal state. Opening the keyboard resizes the window and makes Android
/// re-show the status bar; `padding.top` then jumps to the bar height and
/// every `SafeArea`/`AppBar` header slides down by that amount. Without a
/// scrim, the exposed strip at the tip of the window shows the raw page
/// colour — on light themes that is the scaffold's near-white background,
/// i.e. a white block appearing above the header exactly when typing starts.
///
/// The scrim only exists while the band is non-zero, so immersive screens
/// are untouched in their normal state.
class StatusBarScrim extends StatelessWidget {
  const StatusBarScrim({super.key, required this.child});

  final Widget child;

  /// Near-black at 80%: reads as a status-bar scrim over light pages and is
  /// nearly invisible over the app's dark pages/images.
  static const Color color = Color(0xCC0B0B12);

  /// Test hook — the painted band only exists while bars are revealed.
  static const ValueKey<String> scrimKey = ValueKey('status-bar-scrim');

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    if (top <= 0) return child;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        PositionedDirectional(
          start: 0,
          end: 0,
          top: 0,
          height: top,
          child: const IgnorePointer(
            child: ExcludeSemantics(
              child: ColoredBox(key: scrimKey, color: color),
            ),
          ),
        ),
      ],
    );
  }
}
