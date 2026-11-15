import 'dart:ui';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:anime_waifu/models/companion/companion_state.dart';
import 'package:anime_waifu/screens/companion/companion_engine_page.dart';
import 'package:anime_waifu/services/companion/autonomous_companion_engine.dart';
import 'package:flutter/material.dart';

class CompanionQuickCard extends StatelessWidget {
  const CompanionQuickCard({super.key});

  static String _modeLabel(CompanionMode m) {
    switch (m) {
      case CompanionMode.idle:
        return 'IDLE';
      case CompanionMode.planning:
        return 'PLANNING';
      case CompanionMode.executing:
        return 'EXECUTING';
      case CompanionMode.awaitingApproval:
        return 'APPROVAL';
      case CompanionMode.paused:
        return 'PAUSED';
      case CompanionMode.error:
        return 'ERROR';
    }
  }

  static Color _modeColor(CompanionMode m) {
    switch (m) {
      case CompanionMode.idle:
        return AppPalette.cFF22C55E;
      case CompanionMode.planning:
      case CompanionMode.executing:
        return AppPalette.cFFB57BFF;
      case CompanionMode.awaitingApproval:
        return AppPalette.cFFFF6B9D;
      case CompanionMode.paused:
        return AppPalette.cFFFFC107;
      case CompanionMode.error:
        return AppPalette.cFFEF4444;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AutonomousCompanionEngine.instance,
      builder: (context, _) {
        final eng = AutonomousCompanionEngine.instance;
        final plan = eng.activePlan;
        final state = eng.state;
        final mode = state.mode;
        final accent = _modeColor(mode);
        final isWorking =
            mode == CompanionMode.executing || mode == CompanionMode.planning;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    colors: [
                      accent.withOpacity(0.2),
                      AppPalette.c181A1025,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: accent.withOpacity(0.6)),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withOpacity(0.3),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CompanionEnginePage(),
                      ),
                    ),
                    child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [accent, accent.withOpacity(0.6)],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withOpacity(0.5),
                                blurRadius: 14,
                              ),
                            ],
                          ),
                          child: isWorking
                              ? const Padding(
                                  padding: EdgeInsets.all(9),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'O2 Companion',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      color: accent.withOpacity(0.25),
                                      border: Border.all(
                                        color: accent.withOpacity(0.5),
                                      ),
                                    ),
                                    child: Text(
                                      _modeLabel(mode),
                                      style: TextStyle(
                                        color: accent,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                plan == null
                                    ? 'Give her a goal · Plan · Approve · Execute'
                                    : (state.statusMessage ?? plan.goal),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: Colors.white.withOpacity(0.1),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                            ),
                          ),
                          child: const Text(
                            'Open',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
