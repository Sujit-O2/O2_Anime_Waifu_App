import 'dart:ui';
import 'package:anime_waifu/models/companion/companion_plan.dart';
import 'package:anime_waifu/models/companion/companion_state.dart';
import 'package:anime_waifu/screens/companion/companion_engine_page.dart';
import 'package:anime_waifu/services/companion/autonomous_companion_engine.dart';
import 'package:flutter/material.dart';

class CompanionBanner extends StatefulWidget {
  const CompanionBanner({super.key});

  @override
  State<CompanionBanner> createState() => _CompanionBannerState();
}

class _CompanionBannerState extends State<CompanionBanner> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.4, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AutonomousCompanionEngine.instance,
      builder: (context, _) {
        final eng = AutonomousCompanionEngine.instance;
        final state = eng.state;
        final plan = eng.activePlan;
        if (plan == null && state.mode == CompanionMode.idle) return const SizedBox.shrink();

        final isWorking = state.mode == CompanionMode.executing;
        final needsApproval = state.mode == CompanionMode.awaitingApproval || eng.awaitingApproval;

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
                    colors: needsApproval
                        ? [const Color(0x33FF6B9D), const Color(0x221A1025)]
                        : isWorking
                            ? [const Color(0x33B57BFF), const Color(0x221A1025)]
                            : [const Color(0x22FFFFFF), const Color(0x111A1025)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: needsApproval ? const Color(0xAAFF6B9D) : const Color(0x66B57BFF),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (needsApproval ? const Color(0x66FF6B9D) : const Color(0x44B57BFF)).withOpacity(_pulse.value),
                      blurRadius: 18,
                      spreadRadius: 1,
                    )
                  ],
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CompanionEnginePage()));
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        _Orb(pulsing: isWorking || needsApproval, color: needsApproval ? const Color(0xFFFF6B9D) : const Color(0xFFB57BFF)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                needsApproval ? 'O2 needs approval' : isWorking ? 'O2 is working' : 'O2 Companion',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                state.statusMessage ?? plan?.goal ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 11),
                              ),
                              if (isWorking || needsApproval) ...[
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: state.progress.clamp(0.0, 1.0),
                                    minHeight: 4,
                                    backgroundColor: Colors.white.withOpacity(0.12),
                                    valueColor: AlwaysStoppedAnimation<Color>(needsApproval ? const Color(0xFFFF6B9D) : const Color(0xFFB57BFF)),
                                  ),
                                ),
                              ]
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: Colors.white.withOpacity(0.7)),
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
            ? [BoxShadow(color: color.withOpacity(0.9), blurRadius: 10, spreadRadius: 2)]
            : [BoxShadow(color: color.withOpacity(0.5), blurRadius: 6, spreadRadius: 1)],
      ),
    );
  }
}
