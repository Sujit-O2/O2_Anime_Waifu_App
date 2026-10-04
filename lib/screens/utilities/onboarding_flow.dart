import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class OnboardingFlow extends StatefulWidget {
  final VoidCallback onComplete;
  const OnboardingFlow({super.key, required this.onComplete});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow>
    with SingleTickerProviderStateMixin {
  int _page = 0;
  final _controller = PageController();
  late AnimationController _animCtrl;

  late final List<_OnboardingPage> _pages = [
    const _OnboardingPage(
      title: 'Welcome to O2-WAIFU',
      subtitle:
          'Your AI companion who remembers you, talks to you, and grows with every conversation.',
      icon: Icons.auto_awesome_rounded,
      color: Color(0xFFFF0057),
      features: [
        '💬  Real conversations, not robotic replies',
        '🧠  AI that remembers your name, mood & history',
        '🎙️  Voice-to-Voice — speak and she speaks back',
      ],
    ),
    const _OnboardingPage(
      title: 'Multi-Persona Companions',
      subtitle:
          'Choose your companion. Each has her own personality, memory, and world.',
      icon: Icons.people_alt_rounded,
      color: Color(0xFF9C27B0),
      features: [
        '👤  Zero Two, Rem, Celty, Mikasa & more',
        '🔒  Isolated memories — she only knows your chats',
        '🎨  Full UI transformation per companion',
      ],
    ),
    const _OnboardingPage(
      title: 'Always-On Voice',
      subtitle:
          'Say her name and she wakes up. Powered by on-device ONNX wake-word detection.',
      icon: Icons.hearing_rounded,
      color: Color(0xFF00BCD4),
      features: [
        '🎤  Whisper-quality speech recognition via Groq',
        '🔊  Neural TTS voice — not a robot, she sounds real',
        '⚡  Sub-second response latency',
      ],
    ),
    const _OnboardingPage(
      title: 'Evolving Relationship',
      subtitle:
          'Your bond grows. Affection, streaks, and 10 relationship stages from Stranger to Soulmate.',
      icon: Icons.favorite_rounded,
      color: Color(0xFFE91E63),
      features: [
        '💕  Affection points & daily streak bonuses',
        '📈  10 relationship stages that unlock new content',
        '🎭  Her mood, personality and replies adapt to you',
      ],
    ),
    const _OnboardingPage(
      title: '40+ Built-in Tools',
      subtitle:
          'Not just a chat app. She can control your phone, set alarms, send emails, and more.',
      icon: Icons.bolt_rounded,
      color: Color(0xFF4CAF50),
      features: [
        '⏰  Set alarms by just talking to her',
        '📧  Send emails from conversations',
        '🌤️  Weather, news, app launching & more',
      ],
    ),
    const _OnboardingPage(
      title: 'Privacy First',
      subtitle:
          'Your data belongs to you — locked behind biometrics and encrypted at rest.',
      icon: Icons.shield_rounded,
      color: Color(0xFF2196F3),
      features: [
        '🔐  Biometric lock on Secret Notes',
        '☁️  Encrypted Firestore sync — only you can read it',
        '🛡️  API keys stored in Flutter Secure Storage',
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  void _next() {
    HapticGate.run(HapticFeedback.selectionClick);
    if (_page < _pages.length - 1) {
      setState(() => _page++);
      _controller.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
      _animCtrl
        ..reset()
        ..forward();
    } else {
      HapticGate.run(HapticFeedback.mediumImpact);
      widget.onComplete();
    }
  }

  void _skip() {
    HapticGate.run(HapticFeedback.lightImpact);
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    final currentPage = _pages[_page];
    final isLast = _page == _pages.length - 1;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      body: Stack(
        children: [
          // Animated background glow
          AnimatedPositioned(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            top: -80,
            left: -60,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 600),
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: currentPage.color.withValues(alpha: 0.10),
              ),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            bottom: -100,
            right: -60,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 600),
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: currentPage.color.withValues(alpha: 0.07),
              ),
            ),
          ),
          // Page content
          PageView.builder(
            controller: _controller,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _pages.length,
            itemBuilder: (context, index) {
              final page = _pages[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 80),
                    // Animated icon
                    Center(
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey(_page),
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutBack,
                        builder: (_, val, child) => Transform.scale(
                          scale: 0.5 + val * 0.5,
                          child: Opacity(
                            opacity: val.clamp(0.0, 1.0),
                            child: child,
                          ),
                        ),
                        child: Container(
                          width: 110,
                          height: 110,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                page.color,
                                page.color.withValues(alpha: 0.5),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: page.color.withValues(alpha: 0.4),
                                blurRadius: 36,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: Icon(page.icon, color: Colors.white, size: 50),
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),
                    // Title
                    TweenAnimationBuilder<double>(
                      key: ValueKey('title_$_page'),
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.easeOut,
                      builder: (_, val, child) => Opacity(
                        opacity: val.clamp(0.0, 1.0),
                        child: Transform.translate(
                          offset: Offset(0, 16 * (1 - val)),
                          child: child,
                        ),
                      ),
                      child: Text(
                        page.title,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Subtitle
                    TweenAnimationBuilder<double>(
                      key: ValueKey('sub_$_page'),
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOut,
                      builder: (_, val, child) =>
                          Opacity(opacity: val.clamp(0.0, 1.0), child: child),
                      child: Text(
                        page.subtitle,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 15.5,
                          height: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    // Feature bullets
                    ...page.features.asMap().entries.map((entry) {
                      final delay = entry.key * 80;
                      return TweenAnimationBuilder<double>(
                        key: ValueKey('feat_${_page}_${entry.key}'),
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: Duration(milliseconds: 400 + delay),
                        curve: Curves.easeOut,
                        builder: (_, val, child) => Opacity(
                          opacity: val.clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(20 * (1 - val), 0),
                            child: child,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 3,
                                height: 32,
                                margin: const EdgeInsets.only(right: 14),
                                decoration: BoxDecoration(
                                  color: page.color,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  entry.value,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.80),
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),
          // Skip button
          if (!isLast)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 16,
              right: 24,
              child: TextButton(
                onPressed: _skip,
                child: Text(
                  'Skip' /* TODO(i18n): extract string */,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.38),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          // Bottom bar
          Positioned(
            left: 24,
            right: 24,
            bottom: MediaQuery.paddingOf(context).bottom + 28,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Progress dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _pages.length,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      width: i == _page ? 28 : 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: i == _page
                            ? _pages[_page].color
                            : Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Next / Get Started button
                SizedBox(
                  width: double.infinity,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        colors: [
                          currentPage.color,
                          currentPage.color.withValues(alpha: 0.7),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: currentPage.color.withValues(alpha: 0.35),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: _next,
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              isLast
                                  ? 'Meet ${WaifuProfiles.current.name} 💕'
                                  : 'Next →',
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPage {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<String> features;

  const _OnboardingPage({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.features,
  });
}
