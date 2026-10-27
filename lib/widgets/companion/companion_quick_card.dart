import 'dart:ui';
import 'package:anime_waifu/screens/companion/companion_engine_page.dart';
import 'package:anime_waifu/services/companion/autonomous_companion_engine.dart';
import 'package:flutter/material.dart';

class CompanionQuickCard extends StatelessWidget {
  const CompanionQuickCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AutonomousCompanionEngine.instance,
      builder: (context, _) {
        final eng = AutonomousCompanionEngine.instance;
        final plan = eng.activePlan;
        final state = eng.state;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    colors: [Color(0x33B57BFF), Color(0x181A1025)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: const Color(0x66B57BFF)),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CompanionEnginePage())),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(colors: [Color(0xFFB57BFF), Color(0xFFFF6B9D)]),
                            boxShadow: [BoxShadow(color: const Color(0x66B57BFF), blurRadius: 14)],
                          ),
                          child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('O2-Autonomous Companion', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                              const SizedBox(height: 2),
                              Text(
                                plan == null ? 'Give her a goal • Plan • Approve • Execute' : (state.statusMessage ?? plan.goal),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: Colors.white.withOpacity(0.1),
                            border: Border.all(color: Colors.white.withOpacity(0.2)),
                          ),
                          child: const Text('Open', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                        )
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
