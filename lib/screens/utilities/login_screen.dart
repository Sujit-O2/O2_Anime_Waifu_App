import 'package:anime_waifu/core/di/service_locator.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/utils/full_bleed_image_resolution.dart';
import 'package:anime_waifu/config/app_themes.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback? onDone;
  const LoginScreen({super.key, this.onDone});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  late final AnimationController _enterCtrl;
  late final AnimationController _pulseCtrl;
  late final AnimationController _floatCtrl;
  late final Animation<double> _heroFade;
  late final Animation<double> _pulse;
  late final Animation<double> _float;

  bool _loading = false;
  bool _obscure = true;
  String? _error;
  bool _isSignUp = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _heroFade = CurvedAnimation(
      parent: _enterCtrl,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _pulse = Tween<double>(
      begin: 0.6,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat(reverse: true);
    _float = Tween<double>(
      begin: -8,
      end: 8,
    ).animate(CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut));

    _enterCtrl.forward();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _enterCtrl.dispose();
    _pulseCtrl.dispose();
    _floatCtrl.dispose();
    super.dispose();
  }

  // ── Auth ───────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text.trim();
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Please fill in all fields.');
      return;
    }
    _setLoading(true);
    try {
      if (_isSignUp) {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: pass,
        );
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: pass,
        );
      }
      if (mounted) widget.onDone?.call();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String msg = e.message ?? 'Authentication failed.';
      if (e.code == 'weak-password')
        msg = 'Password is too weak (min 6 chars).';
      if (e.code == 'email-already-in-use')
        msg = 'Account already exists. Sign in instead.';
      if (e.code == 'user-not-found')
        msg = 'No account found. Sign up instead.';
      if (e.code == 'wrong-password') msg = 'Wrong password.';
      if (e.code == 'invalid-email') msg = 'Invalid email address.';
      if (e.code == 'network-request-failed') msg = 'No internet connection.';
      setState(() => _error = msg);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Enter your email to reset password.');
      return;
    }
    _setLoading(true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        setState(() => _error = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Reset email sent!' /* TODO(i18n): extract string */,
              style: GoogleFonts.outfit(),
            ),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = e.message ?? 'Reset failed.');
    } catch (_) {
      if (mounted) setState(() => _error = 'Unexpected error.');
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool v) {
    if (mounted)
      setState(() {
        _loading = v;
        if (v) _error = null;
      });
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: LauncherColors.surfaceDark,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: SizedBox(
              height: size.height,
              child: Stack(
                children: [
                  // ── Character art ────────────────────────────────────
                  FadeTransition(
                    opacity: _heroFade,
                    child: SizedBox.expand(
                      child: Image.asset(
                        WaifuProfiles.current.outfit,
                        cacheWidth: fullBleedImageCacheWidth(context),
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                        filterQuality: FilterQuality.medium,
                        errorBuilder: (_, _, _) => Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFF2A0030),
                                LauncherColors.surfaceDark,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // ── Gradient overlay ─────────────────────────────────
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.35, 0.62, 1.0],
                        colors: [
                          Color(0x00000000),
                          Color(0x22000000),
                          Color(0xCC08000F),
                          LauncherColors.surfaceDark,
                        ],
                      ),
                    ),
                  ),

                  // ── Glow orbs ───────────────────────────────────────
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, _) => Stack(
                      children: [
                        Positioned(
                          top: size.height * 0.28,
                          left: -40,
                          child: _glowOrb(
                            tokens.glowColor,
                            200,
                            _pulse.value * 0.18,
                          ),
                        ),
                        Positioned(
                          top: size.height * 0.18,
                          right: -30,
                          child: _glowOrb(
                            const Color(0xFF00D1FF),
                            160,
                            _pulse.value * 0.12,
                          ),
                        ),
                        Positioned(
                          top: size.height * 0.35,
                          right: size.width * 0.15,
                          child: _glowOrb(
                            tokens.tertiary,
                            100,
                            _pulse.value * 0.10,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Top badge + branding ─────────────────────────────
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      child: FadeTransition(
                        opacity: _heroFade,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    color: Colors.white.withValues(alpha: 0.08),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.12,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Color(0xFF00FF88),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'NEURAL CORE ONLINE' /* TODO(i18n): extract string */,
                                        style: GoogleFonts.jetBrainsMono(
                                          color: Colors.white.withValues(
                                            alpha: 0.6,
                                          ),
                                          fontSize: 9,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            // Floating Zero Two logo
                            AnimatedBuilder(
                              animation: _float,
                              builder: (_, child) => Transform.translate(
                                offset: Offset(0, _float.value),
                                child: child,
                              ),
                              child: ShaderMask(
                                shaderCallback: (b) => LinearGradient(
                                  colors: [
                                    tokens.glowColor,
                                    const Color(0xFFFF6BA8),
                                    tokens.tertiary,
                                  ],
                                ).createShader(b),
                                child: Text(
                                  '02' /* TODO(i18n): extract string */,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white,
                                    fontSize: 64,
                                    fontWeight: FontWeight.w900,
                                    height: 1.0,
                                    letterSpacing: -2,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'O2-WAIFU' /* TODO(i18n): extract string */,
                              style: GoogleFonts.jetBrainsMono(
                                color: Colors.white.withValues(alpha: 0.3),
                                fontSize: 11,
                                letterSpacing: 6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // ── Feature pills (floating) ─────────────────────────
                  Positioned(
                    top: size.height * 0.42,
                    left: 20,
                    child: FadeTransition(
                      opacity: _heroFade,
                      child: _featurePill(Icons.auto_awesome, 'AI Companion'),
                    ),
                  ),
                  Positioned(
                    top: size.height * 0.48,
                    right: 24,
                    child: FadeTransition(
                      opacity: _heroFade,
                      child: _featurePill(Icons.psychology, 'Smart Memory'),
                    ),
                  ),
                  Positioned(
                    top: size.height * 0.55,
                    left: 32,
                    child: FadeTransition(
                      opacity: _heroFade,
                      child: _featurePill(Icons.favorite, 'Always Yours'),
                    ),
                  ),

                  // ── Login card ──────────────────────────────────────
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _buildCard(size),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _glowOrb(Color color, double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: alpha),
          blurRadius: size * 0.8,
          spreadRadius: size * 0.3,
        ),
      ],
    ),
  );

  Widget _featurePill(IconData icon, String text) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: 0.06),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: tokens.glowColor.withValues(alpha: 0.7)),
          const SizedBox(width: 6),
          Text(
            text,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(Size size) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF1A0025).withValues(alpha: 0.92),
                Theme.of(
                  context,
                ).scaffoldBackgroundColor.withValues(alpha: 0.96),
              ],
            ),
            border: const Border(
              top: BorderSide(color: Color(0x33FF0057), width: 1.2),
              left: BorderSide(color: Color(0x22FF0057), width: 0.8),
              right: BorderSide(color: Color(0x22FF0057), width: 0.8),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              28,
              28,
              28,
              MediaQuery.viewInsetsOf(context).bottom + 32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: Colors.white.withValues(alpha: 0.15),
                    ),
                  ),
                ),

                // Title
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 28,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [tokens.glowColor, tokens.tertiary],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isSignUp ? 'Create Account' : 'Welcome Back',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isSignUp
                              ? 'Join Zero Two now'
                              : 'Darling, I missed you',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.4),
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Email
                _field(
                  controller: _emailCtrl,
                  hint: 'Email address',
                  icon: Icons.alternate_email_rounded,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),

                // Password
                _field(
                  controller: _passCtrl,
                  hint: 'Password',
                  icon: Icons.lock_outline_rounded,
                  obscure: _obscure,
                  suffix: GestureDetector(
                    onTap: () => setState(() => _obscure = !_obscure),
                    child: Icon(
                      _obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: Colors.white.withValues(alpha: 0.30),
                      size: 20,
                    ),
                  ),
                ),

                // Forgot password
                if (!_isSignUp)
                  Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: _resetPassword,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Forgot password?' /* TODO(i18n): extract string */,
                          style: GoogleFonts.outfit(
                            color: tokens.glowColor.withValues(alpha: 0.7),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),

                const SizedBox(height: 18),

                // Error
                if (_error != null) ...[
                  _errorBanner(),
                  const SizedBox(height: 14),
                ],

                // Submit button
                _primaryButton(
                  _isSignUp ? 'CREATE ACCOUNT' : 'SIGN IN',
                  _submit,
                ),
                const SizedBox(height: 14),

                // Toggle
                Center(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _isSignUp = !_isSignUp;
                      _error = null;
                    }),
                    child: RichText(
                      text: TextSpan(
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.4),
                          fontSize: 13,
                        ),
                        children: [
                          TextSpan(
                            text: _isSignUp
                                ? 'Already have an account? '
                                : "Don't have an account? ",
                          ),
                          TextSpan(
                            text: _isSignUp ? 'Sign In' : 'Sign Up',
                            style: TextStyle(
                              color: tokens.glowColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                Center(
                  child: Text(
                    '${sl<AppConfig>().appVersion} · Zero Two' /* TODO(i18n): extract string */,
                    style: GoogleFonts.jetBrainsMono(
                      color: Colors.white.withValues(alpha: 0.12),
                      fontSize: 9,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    Widget? suffix,
    TextInputType? keyboardType,
  }) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withValues(alpha: 0.05),
        border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        style: GoogleFonts.outfit(color: Colors.white, fontSize: 14),
        cursorColor: tokens.glowColor,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.22),
            fontSize: 14,
          ),
          prefixIcon: Icon(
            icon,
            color: tokens.glowColor.withValues(alpha: 0.7),
            size: 20,
          ),
          suffixIcon: suffix != null
              ? Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: suffix,
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 18,
            horizontal: 4,
          ),
        ),
      ),
    );
  }

  Widget _errorBanner() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      color: Colors.redAccent.withValues(alpha: 0.08),
      border: Border.all(color: Colors.redAccent.withValues(alpha: 0.2)),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.error_outline_rounded,
          color: Colors.redAccent,
          size: 16,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            _error!,
            style: GoogleFonts.outfit(
              color: Colors.redAccent.withValues(alpha: 0.9),
              fontSize: 12,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _primaryButton(String label, VoidCallback onTap) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(colors: [tokens.glowColor, tokens.tertiary]),
          boxShadow: [
            BoxShadow(
              color: tokens.glowColor.withValues(alpha: 0.4),
              blurRadius: 24,
              offset: const Offset(0, 8),
              spreadRadius: -4,
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _loading ? null : onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Text(
                  label,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    );
  }
}
