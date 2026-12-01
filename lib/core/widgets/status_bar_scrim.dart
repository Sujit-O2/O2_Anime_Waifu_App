import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
class StatusBarScrim extends StatefulWidget {
  const StatusBarScrim({super.key, required this.child});

  final Widget child;

  /// Opaque near-black so a light page can never bleed through the band.
  static const Color color = Color(0xFF0B0B12);

  /// Test hook — the painted band only exists while bars are revealed.
  static const ValueKey<String> scrimKey = ValueKey('status-bar-scrim');

  @override
  State<StatusBarScrim> createState() => _StatusBarScrimState();
}

class _StatusBarScrimState extends State<StatusBarScrim> {
  bool? _keyboardVisible;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final viewPaddingTop = MediaQuery.viewPaddingOf(context).top;
    final keyboardRevealed = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (_keyboardVisible != keyboardRevealed) {
      _keyboardVisible = keyboardRevealed;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
        }
      });
    }
    if (!keyboardRevealed) return widget.child;
    final scrimHeight = top > 0
        ? top + 2.0
        : viewPaddingTop > 0
            ? viewPaddingTop + 2.0
            : 24.0;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        PositionedDirectional(
          start: 0,
          end: 0,
          top: 0,
          height: scrimHeight,
          child: const IgnorePointer(
            child: ExcludeSemantics(
              child: ColoredBox(
                key: StatusBarScrim.scrimKey,
                color: StatusBarScrim.color,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
