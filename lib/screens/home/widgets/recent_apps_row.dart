import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class RecentAppsRow extends StatelessWidget {
  final List<RecentApp> apps;
  final Function(RecentApp)? onAppTap;

  const RecentAppsRow({
    super.key,
    this.apps = const [],
    this.onAppTap,
  });

  @override
  Widget build(BuildContext context) {
    if (apps.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent',
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.4),
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: apps.length,
              separatorBuilder: (_, __) => const SizedBox(width: 16),
              itemBuilder: (context, i) {
                final app = apps[i];
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onAppTap?.call(app);
                  },
                  child: SizedBox(
                    width: 60,
                    child: Column(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: Colors.white.withValues(alpha: 0.08),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.06),
                            ),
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
                                      size: 24,
                                    ),
                                  ),
                                )
                              : Icon(
                                  Icons.apps_rounded,
                                  color: Colors.white.withValues(alpha: 0.5),
                                  size: 24,
                                ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          app.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 10,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class RecentApp {
  final String name;
  final String packageName;
  final Uint8List? icon;

  const RecentApp({
    required this.name,
    required this.packageName,
    this.icon,
  });
}
