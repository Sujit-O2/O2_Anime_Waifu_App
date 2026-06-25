import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BottomDock extends StatelessWidget {
  final List<DockApp> apps;
  final Function(DockApp)? onAppTap;
  final VoidCallback? onDrawerTap;

  const BottomDock({
    super.key,
    this.apps = const [],
    this.onAppTap,
    this.onDrawerTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            const Color(0xFF0A0015).withValues(alpha: 0.6),
          ],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final app in apps.take(4))
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                onAppTap?.call(app);
              },
              child: _DockIcon(app: app),
            ),
          // App drawer button
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              onDrawerTap?.call();
            },
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.white.withValues(alpha: 0.06),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Icon(
                Icons.grid_view_rounded,
                color: Colors.white.withValues(alpha: 0.5),
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DockIcon extends StatelessWidget {
  final DockApp app;
  const _DockIcon({required this.app});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 56,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: Colors.white.withValues(alpha: 0.08),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: app.icon != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Image.memory(
                      app.icon!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.apps_rounded,
                        color: Colors.white.withValues(alpha: 0.5),
                        size: 22,
                      ),
                    ),
                  )
                : Icon(
                    Icons.apps_rounded,
                    color: Colors.white.withValues(alpha: 0.5),
                    size: 22,
                  ),
          ),
        ],
      ),
    );
  }
}

class DockApp {
  final String name;
  final String packageName;
  final Uint8List? icon;

  const DockApp({
    required this.name,
    required this.packageName,
    this.icon,
  });
}
