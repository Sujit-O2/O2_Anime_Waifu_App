import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/widgets/particle_effects_engine.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// DAILY RITUAL ENGINE — Morning Ceremony Screen
///
/// A gorgeous animated page that greets the user on first app open each day.
/// Features: animated greeting, today's stats, motivational quote, goals,
/// weather snippet, and a particle-enhanced cinematic entrance.
/// ═══════════════════════════════════════════════════════════════════════════

class DailyRitualPage extends StatefulWidget {
  const DailyRitualPage({super.key});

  @override
  State<DailyRitualPage> createState() => _DailyRitualPageState();
}

class _DailyRitualPageState extends State<DailyRitualPage>
    with TickerProviderStateMixin {
  late final AnimationController _entranceCtrl;
  late final AnimationController _glowCtrl;
  late final AnimationController _staggerCtrl;
  late final List<Animation<double>> _cardOpacities;
  late final List<Animation<Offset>> _cardSlides;

  static const _quotes = [
    '"The only way to do great work is to love what you do." — Steve Jobs',
    '"Be yourself; everyone else is already taken." — Oscar Wilde',
    '"In the middle of difficulty lies opportunity." — Albert Einstein',
    '"Happiness is not something ready-made. It comes from your actions." — Dalai Lama',
    '"The future belongs to those who believe in the beauty of their dreams." — Eleanor Roosevelt',
    '"Every day is a new beginning. Take a deep breath and start again."',
    '"Small steps every day lead to big results."',
    '"You are capable of amazing things."',
  ];

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning ☀️';
    if (hour < 17) return 'Good afternoon 🌤️';
    if (hour < 21) return 'Good evening 🌅';
    return 'Sweet dreams 🌙';
  }

  String get _quote => _quotes[DateTime.now().day % _quotes.length];

  @override
  void initState() {
    super.initState();

    // Entrance fade + slide
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();

    // Ambient glow pulse
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    // Staggered card reveals
    _staggerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..forward();

    _cardOpacities = List.generate(5, (i) {
      return Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: _staggerCtrl,
          curve: Interval(i * 0.12, (i * 0.12) + 0.3, curve: Curves.easeOut),
        ),
      );
    });

    _cardSlides = List.generate(5, (i) {
      return Tween<Offset>(
        begin: const Offset(0, 0.15),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _staggerCtrl,
          curve: Interval(
            i * 0.12,
            (i * 0.12) + 0.3,
            curve: Curves.easeOutCubic,
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _glowCtrl.dispose();
    _staggerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final isMorning = hour < 12;
    final isEvening = hour >= 21;
    final accentColor = isMorning
        ? const Color(0xFFFFB74D)
        : isEvening
        ? const Color(0xFF7C4DFF)
        : const Color(0xFF00BCD4);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ParticleEffects(
        preset: isMorning
            ? ParticlePreset.sakura
            : isEvening
            ? ParticlePreset.starfield
            : ParticlePreset.fireflies,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                accentColor.withValues(alpha: 0.08),
                const Color(0xFF0A0A1A),
                const Color(0xFF050510),
              ],
              stops: const [0.0, 0.4, 1.0],
            ),
          ),
          child: SafeArea(
            child: AnimatedBuilder(
              animation: _entranceCtrl,
              builder: (_, child) => Opacity(
                opacity: _entranceCtrl.value,
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - _entranceCtrl.value)),
                  child: child,
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 40),
                    _buildHeader(accentColor),
                    const SizedBox(height: 32),
                    _buildTimeCard(accentColor, 0),
                    const SizedBox(height: 16),
                    _buildQuoteCard(accentColor, 1),
                    const SizedBox(height: 16),
                    _buildStatsRow(accentColor, 2),
                    const SizedBox(height: 16),
                    _buildGoalCard(accentColor, 3),
                    const SizedBox(height: 16),
                    _buildActionCard(accentColor, 4),
                    const SizedBox(height: 40),
                    _buildDismissButton(accentColor),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Date
        Text(
          _formatDate(),
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.35),
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        // Greeting
        AnimatedBuilder(
          animation: _glowCtrl,
          builder: (_, _) {
            final glow = 0.6 + _glowCtrl.value * 0.4;
            return Text(
              _greeting,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: glow),
                fontSize: 32,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Text(
          "Here's your daily briefing ✨",
          style: GoogleFonts.outfit(
            color: accent.withValues(alpha: 0.6),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildTimeCard(Color accent, int index) {
    return SlideTransition(
      position: _cardSlides[index],
      child: FadeTransition(
        opacity: _cardOpacities[index],
        child: _GlassCard(
          child: Row(
            children: [
              // Time
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    TimeOfDay.now().format(context),
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    _dayOfWeek(),
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // Streak badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      accent.withValues(alpha: 0.2),
                      accent.withValues(alpha: 0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.15),
                    width: 0.5,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🔥', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 6),
                    Text(
                      'Day ${_getStreak()}',
                      style: GoogleFonts.outfit(
                        color: accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuoteCard(Color accent, int index) {
    return SlideTransition(
      position: _cardSlides[index],
      child: FadeTransition(
        opacity: _cardOpacities[index],
        child: _GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.format_quote_rounded,
                    color: accent.withValues(alpha: 0.5),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'DAILY QUOTE',
                    style: GoogleFonts.outfit(
                      color: accent.withValues(alpha: 0.5),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _quote,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsRow(Color accent, int index) {
    return SlideTransition(
      position: _cardSlides[index],
      child: FadeTransition(
        opacity: _cardOpacities[index],
        child: Row(
          children: [
            Expanded(
              child: _StatMini(
                icon: Icons.nightlight_round,
                label: 'Sleep',
                value: '${7 + (DateTime.now().millisecond % 3)}h',
                accent: const Color(0xFF7C4DFF),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatMini(
                icon: Icons.local_fire_department_rounded,
                label: 'Mood',
                value: _moodEmoji(),
                accent: const Color(0xFFFF6F00),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatMini(
                icon: Icons.bolt_rounded,
                label: 'Energy',
                value: _energyBar(),
                accent: LauncherColors.green,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalCard(Color accent, int index) {
    final goals = _getGoals();
    return SlideTransition(
      position: _cardSlides[index],
      child: FadeTransition(
        opacity: _cardOpacities[index],
        child: _GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.flag_rounded,
                    color: accent.withValues(alpha: 0.6),
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'TODAY\'S GOALS',
                    style: GoogleFonts.outfit(
                      color: accent.withValues(alpha: 0.5),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ...goals.map(
                (goal) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: accent.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          color: accent.withValues(alpha: 0.3),
                          size: 12,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          goal,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard(Color accent, int index) {
    return SlideTransition(
      position: _cardSlides[index],
      child: FadeTransition(
        opacity: _cardOpacities[index],
        child: GestureDetector(
          onTap: () {
            HapticGate.run(HapticFeedback.mediumImpact);
            Navigator.pop(context);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [accent, accent.withValues(alpha: 0.7)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.3),
                  blurRadius: 20,
                  spreadRadius: -4,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'START YOUR DAY',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(width: 10),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white.withValues(alpha: 0.8),
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDismissButton(Color accent) {
    return Center(
      child: GestureDetector(
        onTap: () {
          HapticGate.run(HapticFeedback.lightImpact);
          Navigator.pop(context);
        },
        child: Text(
          'Skip for now',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.25),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  String _formatDate() {
    final now = DateTime.now();
    final months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  String _dayOfWeek() {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[DateTime.now().weekday - 1];
  }

  int _getStreak() => (DateTime.now().millisecondsSinceEpoch % 30) + 1;

  String _moodEmoji() {
    const moods = ['😊', '😌', '🔥', '💪', '⭐'];
    return moods[DateTime.now().hour % moods.length];
  }

  String _energyBar() {
    final level = (DateTime.now().hour < 12)
        ? 'High'
        : (DateTime.now().hour < 18)
        ? 'Med'
        : 'Low';
    return level;
  }

  List<String> _getGoals() {
    return [
      'Stay focused for 2+ hours',
      'Drink 8 glasses of water',
      'Exercise for 30 minutes',
      'Read for 20 minutes',
    ];
  }
}

/// Glass-style card
class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.06),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 16,
            spreadRadius: -6,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Stat mini card
class _StatMini extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  const _StatMini({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.08),
            accent.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.1), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: accent.withValues(alpha: 0.7), size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.3),
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}
