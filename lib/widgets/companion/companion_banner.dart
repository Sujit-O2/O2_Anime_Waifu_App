import 'dart:ui';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:anime_waifu/models/companion/companion_state.dart';
import 'package:anime_waifu/screens/companion/companion_engine_page.dart';
import 'package:anime_waifu/services/companion/autonomous_companion_engine.dart';
import 'package:flutter/material.dart';

class CompanionBanner extends StatefulWidget {
  const CompanionBanner({super.key});

  @override
  State<CompanionBanner> createState() => _CompanionBannerState();
}

class _CompanionBannerState extends State<CompanionBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  static String _modeLabel(CompanionMode m) {
    switch (m) {
      case CompanionMode.idle:
        return 'IDLE';
      case CompanionMode.planning:
        return 'PLANNING';
      case CompanionMode.executing:
        return 'EXECUTING';
      case CompanionMode.awaitingApproval:
        return 'AWAITING APPROVAL';
      case CompanionMode.paused:
        return 'PAUSED';
      case CompanionMode.error:
        return 'ERROR';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AutonomousCompanionEngine.instance,
      builder: (context, _) {
        final eng = AutonomousCompanionEngine.instance;
        final state = eng.state;
        final plan = eng.activePlan;
        final mode = state.mode;
        final isWorking = mode == CompanionMode.executing ||
            mode == CompanionMode.planning;
        final needsApproval =
            mode == CompanionMode.awaitingApproval || eng.awaitingApproval;
        final isError = mode == CompanionMode.error;
        final isPaused = mode == CompanionMode.paused;

        // Always show the banner (even idle) so it's discoverable
        final accent = needsApproval
            ? AppPalette.cFFFF6B9D
            : isError
                ? AppPalette.cFFEF4444
                : isWorking
                    ? AppPalette.cFFB57BFF
                    : isPaused
                        ? AppPalette.cFFFFC107
                        : AppPalette.cFF22C55E;

        final title = needsApproval
            ? 'O2 needs your approval'
            : isError
                ? 'O2 hit an error'
                : isWorking
                    ? 'O2 is working…'
                    : isPaused
                        ? 'O2 is paused'
                        : plan != null
                            ? 'O2 Companion — done'
                            : 'O2 Companion';

        final subtitle = state.statusMessage ??
            plan?.goal ??
            'Tap to give her a goal';

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    colors: [
                      accent.withOpacity(0.2),
                      AppPalette.c1A1A1025,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: accent.withOpacity(0.6)),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withOpacity(_pulse.value * 0.5),
                      blurRadius: 18,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CompanionEnginePage(),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        _Orb(
                          pulsing: isWorking || needsApproval || isError,
                          color: accent,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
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
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 11,
                                ),
                              ),
                              if (isWorking || needsApproval) ...[
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: state.progress.clamp(0.0, 1.0),
                                    minHeight: 4,
                                    backgroundColor:
                                        Colors.white.withOpacity(0.12),
                                    valueColor:
                                        AlwaysStoppedAnimation<Color>(accent),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.white.withOpacity(0.7),
                        ),
                      ],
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

class _Orb extends StatelessWidget {
  const _Orb({required this.pulsing, required this.color});
  final bool pulsing;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: pulsing
            ? [
                BoxShadow(
                  color: color.withOpacity(0.9),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ]
            : [
                BoxShadow(
                  color: color.withOpacity(0.5),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ],
      ),
    );
  }
}
