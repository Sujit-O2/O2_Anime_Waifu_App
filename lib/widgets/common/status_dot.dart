/// AM5 — Accessible status dot with semantic description.
///
/// Every colored indicator must announce its meaning to screen readers,
/// e.g. `StatusDot.online()` reads "Status: online".
library;

import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_palette.dart';

class StatusDot extends StatelessWidget {
  final Color color;
  final String statusLabel;
  final double size;

  const StatusDot({
    super.key,
    required this.color,
    required this.statusLabel,
    this.size = 10,
  });

  const StatusDot.online({super.key, this.size = 10})
    : color = AppPalette.cFF34D399,
      statusLabel = 'online';

  const StatusDot.offline({super.key, this.size = 10})
    : color = AppPalette.cFF64748B,
      statusLabel = 'offline';

  const StatusDot.busy({super.key, this.size = 10})
    : color = AppPalette.cFFFBBF24,
      statusLabel = 'busy';

  const StatusDot.error({super.key, this.size = 10})
    : color = AppPalette.cFFF87171,
      statusLabel = 'error';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Status: $statusLabel',
      excludeSemantics: false,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 6),
          ],
        ),
      ),
    );
  }
}
