import 'package:flutter/material.dart';

/// Dark scrim painted over the status-bar band ONLY while the keyboard is
/// revealed (bar height in `MediaQuery.padding.top` > 0 AND
/// `viewInsets.bottom` > 0).
///
/// The app runs `SystemUiMode.immersiveSticky`, so `padding.top` is 0 in the
/// normal state. Opening the keyboard resizes the window and makes Android
/// re-show the status bar; `padding.top` then jumps to the bar height and
/// every `SafeArea`/`AppBar` header slides down by that amount. Without a
/// scrim, the exposed strip at the tip of the window shows the raw page
/// colour — on light themes that is the scaffold's near-white background,
/// i.e. a white block appearing above the header exactly when typing starts.
///
/// Gating on the keyboard too keeps the clock/battery area unpainted in
/// normal use — some devices report `padding.top > 0` permanently, which made
/// the band cover the status-bar icons all the time.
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
    final keyboardRevealed = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (top <= 0 || !keyboardRevealed) return child;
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
