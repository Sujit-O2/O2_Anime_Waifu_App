import 'package:flutter/material.dart';

/// Shared responsive horizontal padding for the O2 launcher screens.
///
/// Consolidated from three duplicated copies (o2_launcher_home,
/// widgets/launcher/launcher_top_bar, screens/launcher/widgets/launcher_top_bar).
double getLauncherHorizontalPadding(BuildContext context) {
  const double narrowBreakpoint = 380.0;
  return MediaQuery.sizeOf(context).width < narrowBreakpoint ? 16.0 : 20.0;
}
