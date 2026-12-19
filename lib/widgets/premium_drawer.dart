import 'package:flutter/material.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/core/router/app_info_cache.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/core/theme/app_contrast.dart';
import 'package:anime_waifu/core/widgets/optimized_image.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// PREMIUM NAVIGATION DRAWER — v2 Enhanced UI
/// ═══════════════════════════════════════════════════════════════════════════

/// The identity fields the drawer header renders.
@immutable
class DrawerIdentity {
  const DrawerIdentity({
    required this.name,
    required this.email,
    this.avatarUrl,
  });

  final String name;
  final String email;
  final String? avatarUrl;

  /// Placeholder email shown when the profile has no address on file.
  static const String unknownEmail = 'Not signed in';

  /// Reads the signed-in identity from the profile store. Never throws: an
  /// unset profile degrades to the same placeholders the drawer's callers used
  /// to pass in.
  factory DrawerIdentity.fromProfile() {
    final UserProfileService profile = UserProfileService.instance;
    final String email = profile.email.trim();
    final String avatar = profile.avatarUrl.trim();
    return DrawerIdentity(
      name: profile.displayName,
      email: email.isEmpty ? unknownEmail : email,
      avatarUrl: avatar.isEmpty ? null : avatar,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DrawerIdentity &&
          other.name == name &&
          other.email == email &&
          other.avatarUrl == avatarUrl;

  @override
  int get hashCode => Object.hash(name, email, avatarUrl);
}

/// App-lifetime holder for the drawer identity.
///
/// `UserProfileService` is a plain singleton (no notifications), so this
/// [ValueNotifier] is the reactive boundary: it notifies only when one of the
/// fields the drawer actually shows changes, which keeps the drawer header from
/// rebuilding on unrelated profile writes.
class DrawerIdentityNotifier extends ValueNotifier<DrawerIdentity> {
  DrawerIdentityNotifier._() : super(const DrawerIdentity(name: '', email: ''));

  static final DrawerIdentityNotifier instance = DrawerIdentityNotifier._();

  /// Re-reads the profile store; notifies listeners only on a real change.
  void syncFromProfile() => value = DrawerIdentity.fromProfile();
}

/// Entrance timeline of the drawer. A single [AnimationController] drives every
/// slot; each slot finishes at its own absolute point on this timeline, which is
/// exactly what the per-row `TweenAnimationBuilder`s used to do.
const Duration _kTimeline = Duration(milliseconds: 800);

/// Shell slide/fade window (unchanged feel).
const Duration _kShell = Duration(milliseconds: 400);

/// Per-section windows, matching the previous implicit-animation durations.
const Duration _kProfile = Duration(milliseconds: 500);
const Duration _kStats = Duration(milliseconds: 600);
const Duration _kMain = Duration(milliseconds: 500);
const Duration _kCustomize = Duration(milliseconds: 600);
const Duration _kAdvanced = Duration(milliseconds: 700);
const Duration _kFooter = Duration(milliseconds: 800);

/// Window (at the end of a slot's own window) during which a deferred gradient
/// cross-fades from a flat colour to the real gradient.
const Duration _kSettle = Duration(milliseconds: 140);

class PremiumDrawer extends StatefulWidget {
  final int currentIndex;
  final Function(int) onNavigate;

  /// Optional overrides. When null the value is taken from
  /// [DrawerIdentityNotifier] so the drawer works without caller plumbing.
  final String? userName;
  final String? userEmail;
  final String? userAvatarUrl;

  final int affectionPoints;
  final int streakDays;
  final String relationshipLevel;

  const PremiumDrawer({
    super.key,
    required this.currentIndex,
    required this.onNavigate,
    this.userName,
    this.userEmail,
    this.userAvatarUrl,
    required this.affectionPoints,
    required this.streakDays,
    required this.relationshipLevel,
  });

  @override
  State<PremiumDrawer> createState() => _PremiumDrawerState();
}

/// One slot of the staggered entrance: [value] runs `0 → 1` over the slot's
/// window, [settle] runs `0 → 1` over the last [_kSettle] of that window and is
/// used to defer gradient painting until the slot is at rest.
class _Slot {
  const _Slot(this.value, this.settle);

  final Animation<double> value;
  final Animation<double> settle;
}

class _PremiumDrawerState extends State<PremiumDrawer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animCtrl;
  late final List<CurvedAnimation> _curves;
  late final Map<Duration, _Slot> _slots;

  late Animation<double> _shellFade;
  late Animation<Offset> _shellSlide;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: _kTimeline);
    _curves = <CurvedAnimation>[];

    /// `0 → 1` curve over the last [_kSettle] of [slot]'s own window, so the
    /// gradient hand-off always completes inside the shared timeline.
    Animation<double> settleCurve(Duration slot) {
      final double total = _kTimeline.inMicroseconds.toDouble();
      final CurvedAnimation animation = CurvedAnimation(
        parent: _animCtrl,
        curve: Interval(
          (slot.inMicroseconds - _kSettle.inMicroseconds) / total,
          slot.inMicroseconds / total,
          curve: Curves.easeOut,
        ),
      );
      _curves.add(animation);
      return animation;
    }

    /// `0 → 1` curve over [slot] on the shared timeline.
    Animation<double> window(Duration slot, Curve curve) {
      final CurvedAnimation animation = CurvedAnimation(
        parent: _animCtrl,
        curve: Interval(
          0,
          slot.inMicroseconds / _kTimeline.inMicroseconds,
          curve: curve,
        ),
      );
      _curves.add(animation);
      return animation;
    }

    _shellFade = window(_kShell, Curves.easeOut);
    _shellSlide = Tween<Offset>(
      begin: const Offset(-0.05, 0),
      end: Offset.zero,
    ).animate(window(_kShell, Curves.easeOutCubic));

    _slots = <Duration, _Slot>{
      for (final Duration slot in const <Duration>[
        _kProfile,
        _kStats,
        _kMain,
        _kCustomize,
        _kAdvanced,
        _kFooter,
      ])
        slot: _Slot(window(slot, Curves.easeOutCubic), settleCurve(slot)),
    };
    DrawerIdentityNotifier.instance.syncFromProfile();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Re-read the profile whenever the inherited environment changes (theme,
    // locale, MediaQuery) so a rename made elsewhere in the session shows up.
    DrawerIdentityNotifier.instance.syncFromProfile();
    if (MediaQuery.disableAnimationsOf(context)) {
      // Accessibility: jump straight to the resting state.
      _animCtrl.value = 1;
    } else if (!_animCtrl.isCompleted) {
      _animCtrl.forward();
    }
  }

  @override
  void dispose() {
    for (final CurvedAnimation curve in _curves) {
      curve.dispose();
    }
    _animCtrl.dispose();
    super.dispose();
  }

  Animation<double> _slotSettle(Duration slot) =>
      _slots[slot]?.settle ?? const AlwaysStoppedAnimation<double>(1.0);

  /// Wraps [child] in the staggered slide/fade for [slot]. [slide] is the
  /// starting offset in logical pixels (the old translate offsets); pass
  /// [Offset.zero] for a fade-only slot.
  Widget _entrance(Duration slot, Offset slide, Widget child) {
    final _Slot? spec = _slots[slot];
    if (spec == null) return child;
    return AnimatedBuilder(
      animation: spec.value,
      child: child,
      builder: (context, child) {
        final double t = spec.value.value;
        return Opacity(
          opacity: t,
          child: slide == Offset.zero
              ? (child ?? const SizedBox.shrink())
              : Transform.translate(
                  offset: Offset(slide.dx * (1 - t), slide.dy * (1 - t)),
                  child: child,
                ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final AppLocalizations? l10n = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );

    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: ValueListenableBuilder<DrawerIdentity>(
        valueListenable: DrawerIdentityNotifier.instance,
        builder: (context, identity, _) {
          final String userName = widget.userName ?? identity.name;
          final String userEmail = widget.userEmail ?? identity.email;
          final String? userAvatarUrl =
              widget.userAvatarUrl ?? identity.avatarUrl;

          return SlideTransition(
            position: _shellSlide,
            child: FadeTransition(
              opacity: _shellFade,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      theme.scaffoldBackgroundColor,
                      Color.lerp(
                            theme.scaffoldBackgroundColor,
                            theme.colorScheme.primary,
                            0.05,
                          ) ??
                          theme.scaffoldBackgroundColor,
                    ],
                  ),
                  border: Border(
                    right: BorderSide(
                      color: theme.colorScheme.primary.withValues(alpha: 0.15),
                      width: 1.2,
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: 0.08),
                      blurRadius: 20,
                      offset: const Offset(2, 0),
                    ),
                  ],
                ),
                child: SafeArea(
                  child: Column(
                    children: [
                      // ── Profile Header ───────────────────────────────────
                      _entrance(
                        _kProfile,
                        const Offset(0, 12),
                        _ProfileHeader(
                          userName: userName,
                          userEmail: userEmail,
                          userAvatarUrl: userAvatarUrl,
                          relationshipLevel: widget.relationshipLevel,
                          settle: _slotSettle(_kProfile),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // ── Stats Row ────────────────────────────────────────
                      _entrance(
                        _kStats,
                        const Offset(0, 10),
                        _StatsRow(
                          affectionPoints: widget.affectionPoints,
                          streakDays: widget.streakDays,
                          settle: _slotSettle(_kStats),
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        child: Divider(
                          color: tokens.outline.withValues(alpha: 0.5),
                          height: 1,
                          thickness: 0.5,
                        ),
                      ),

                      // ── Navigation Items ────────────────────────────────
                      Expanded(
                        child: RepaintBoundary(
                          child: ListView(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            physics: const BouncingScrollPhysics(),
                            children: [
                              _entrance(
                                _kMain,
                                const Offset(-10, 0),
                                _NavSection(
                                  title: 'MAIN',
                                  items: [
                                    _NavItem(
                                      icon: Icons.chat_bubble_rounded,
                                      label: 'Chat',
                                      index: 1,
                                      accentColor: tokens.glowColor,
                                    ),
                                    const _NavItem(
                                      icon: Icons.notifications_rounded,
                                      label: 'Notifications',
                                      index: 1,
                                      accentColor: Colors.amber,
                                    ),
                                    const _NavItem(
                                      icon: Icons.video_library_rounded,
                                      label: 'Media',
                                      index: 2,
                                      accentColor: Colors.redAccent,
                                    ),
                                    const _NavItem(
                                      icon: Icons.apps_rounded,
                                      label: 'All Features',
                                      route: '/comprehensive-features-hub',
                                      accentColor: Colors.tealAccent,
                                      badge: 'NEW',
                                    ),
                                  ],
                                  currentIndex: widget.currentIndex,
                                  onNavigate: widget.onNavigate,
                                  settle: _slotSettle(_kMain),
                                ),
                              ),
                              const SizedBox(height: 10),
                              _entrance(
                                _kCustomize,
                                const Offset(-10, 0),
                                _NavSection(
                                  title: 'CUSTOMIZE',
                                  items: [
                                    const _NavItem(
                                      icon: Icons.palette_rounded,
                                      label: 'Themes',
                                      index: 4,
                                      accentColor: Colors.purpleAccent,
                                    ),
                                    _NavItem(
                                      icon: Icons.settings_rounded,
                                      label: 'Settings',
                                      semanticsLabel: l10n?.settings,
                                      index: 3,
                                      accentColor: Colors.blueGrey,
                                    ),
                                  ],
                                  currentIndex: widget.currentIndex,
                                  onNavigate: widget.onNavigate,
                                  settle: _slotSettle(_kCustomize),
                                ),
                              ),
                              const SizedBox(height: 10),
                              _entrance(
                                _kAdvanced,
                                const Offset(-10, 0),
                                _NavSection(
                                  title: 'ADVANCED',
                                  items: const [
                                    _NavItem(
                                      icon: Icons.code_rounded,
                                      label: 'Dev Config',
                                      index: 5,
                                      accentColor: Colors.greenAccent,
                                    ),
                                    _NavItem(
                                      icon: Icons.bug_report_rounded,
                                      label: 'Debug',
                                      index: 6,
                                      accentColor: Colors.orangeAccent,
                                    ),
                                  ],
                                  currentIndex: widget.currentIndex,
                                  onNavigate: widget.onNavigate,
                                  settle: _slotSettle(_kAdvanced),
                                ),
                              ),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),

                      // ── Footer ───────────────────────────────────────────
                      _entrance(
                        _kFooter,
                        Offset.zero,
                        FutureBuilder<PackageInfo>(
                          future: appPackageInfo(),
                          builder: (context, snapshot) {
                            return _DrawerFooter(
                              aboutLabel: l10n?.about,
                              onAboutTap: () {
                                Navigator.pop(context);
                                widget.onNavigate(7);
                              },
                              // Empty while the platform channel is still in
                              // flight (or if it failed) — the footer then
                              // renders the name without a version suffix.
                              appVersion: snapshot.data?.version ?? '',
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Paints [gradient] only once the drawer entrance has settled.
///
/// While the entrance runs the box paints a flat blend of the gradient stops (a
/// solid fill — no per-frame shader work) and the real gradient cross-fades in
/// over [_kSettle] once the slot comes to rest. At rest `settle` is `1` and the
/// widget paints one plain decorated `Container` — no extra layers at all — so
/// the resting pixels are identical to the original implementation.
///
/// During the cross-fade the padding is applied *inside* the gradient box so the
/// gradient still covers the padded area; the outer box keeps the border and the
/// flat fill.
class _DeferredGradient extends StatelessWidget {
  const _DeferredGradient({
    required this.gradient,
    required this.settle,
    required this.child,
    this.padding,
    this.borderRadius,
    this.border,
    this.shadows,
    this.margin,
  });

  final LinearGradient gradient;
  final Animation<double> settle;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final BoxBorder? border;
  final List<BoxShadow>? shadows;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settle,
      child: child,
      builder: (context, child) {
        final double t = settle.value;
        if (t >= 1) {
          // At rest: one decorated `Container`, exactly as before — the border
          // paints over the gradient and the gradient covers the padded area.
          return Container(
            margin: margin,
            padding: padding,
            decoration: _boxDecoration(gradient),
            child: child,
          );
        }
        return Container(
          margin: margin,
          decoration: _boxDecoration(null),
          child: Padding(
            padding: padding ?? EdgeInsets.zero,
            child: t <= 0
                // Entrance phase: flat fill, no shader work per frame.
                ? (child ?? const SizedBox.shrink())
                // Hand-off: cross-fade from the flat colour to the gradient.
                : Opacity(
                    opacity: t,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: gradient,
                        borderRadius: borderRadius,
                      ),
                      child: child,
                    ),
                  ),
          ),
        );
      },
    );
  }

  /// The box decoration for this surface. A null [gradient] paints the flat
  /// stand-in colour used while the entrance animation runs.
  BoxDecoration _boxDecoration(Gradient? paint) => BoxDecoration(
    color: paint == null ? _flatColor : null,
    gradient: paint,
    borderRadius: borderRadius,
    border: border,
    boxShadow: shadows,
  );

  /// Flat stand-in used while the entrance runs.
  Color get _flatColor =>
      AppContrast.lerpOr(gradient.colors.first, gradient.colors.last, 0.5);
}

// ─────────────────────────────────────────────────────────────────────────────
// Profile Header
// ─────────────────────────────────────────────────────────────────────────────

class _ProfileHeader extends StatelessWidget {
  final String userName;
  final String userEmail;
  final String? userAvatarUrl;
  final String relationshipLevel;
  final Animation<double> settle;

  const _ProfileHeader({
    required this.userName,
    required this.userEmail,
    required this.relationshipLevel,
    required this.settle,
    this.userAvatarUrl,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;

    return _DeferredGradient(
      settle: settle,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          theme.colorScheme.primary.withValues(alpha: 0.18),
          theme.colorScheme.tertiary.withValues(alpha: 0.1),
        ],
      ),
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(
        color: theme.colorScheme.primary.withValues(alpha: 0.25),
        width: 1.2,
      ),
      shadows: [
        BoxShadow(
          color: theme.colorScheme.primary.withValues(alpha: 0.1),
          blurRadius: 24,
          offset: const Offset(0, 4),
        ),
      ],
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                WaifuProfiles.current.sidebarTop,
                cacheWidth: 600,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.low,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            Container(
              color: theme.colorScheme.surface.withValues(alpha: 0.55),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Semantics(
                  container: true,
                  label: '$userName, $userEmail',
                  excludeSemantics: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Avatar with glow ring
                      _AvatarWidget(
                        avatarUrl: userAvatarUrl,
                        primaryColor: theme.colorScheme.primary,
                        tertiaryColor: theme.colorScheme.tertiary,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                color: theme.colorScheme.onSurface,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Flexible(
                              child: Text(
                                userEmail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                softWrap: false,
                                style: GoogleFonts.outfit(
                                  color: tokens.textMuted,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _RelationshipBadge(level: relationshipLevel),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarWidget extends StatelessWidget {
  final String? avatarUrl;
  final Color primaryColor;
  final Color tertiaryColor;

  const _AvatarWidget({
    this.avatarUrl,
    required this.primaryColor,
    required this.tertiaryColor,
  });

  /// Ring diameter at the reference width the drawer was tuned for.
  static const double _kRingSize = 62;

  /// Scales the avatar with the viewport: unchanged at ~400dp (phones), a
  /// little smaller on narrow phones, and only mildly larger on tablets so the
  /// desktop composition is preserved.
  static double _ringSize(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final double scale = (width / 400).clamp(0.84, 1.25);
    return (_kRingSize * scale).clamp(52.0, 78.0);
  }

  @override
  Widget build(BuildContext context) {
    final double ring = _ringSize(context);
    final double scale = ring / _kRingSize;
    final double inner = ring * (56 / _kRingSize);
    final double inset = 3 * scale;
    final double dot = 14 * scale;
    final currentAvatarUrl = avatarUrl;

    return Stack(
      children: [
        // Glow ring
        Container(
          width: ring,
          height: ring,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [primaryColor, tertiaryColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withValues(alpha: 0.4),
                blurRadius: 16 * scale,
                spreadRadius: 0,
              ),
            ],
          ),
        ),
        // Avatar
        PositionedDirectional(
          start: inset,
          top: inset,
          child: Container(
            width: inner,
            height: inner,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  primaryColor.withValues(alpha: 0.8),
                  tertiaryColor.withValues(alpha: 0.8),
                ],
              ),
            ),
            child: currentAvatarUrl != null
                ? ClipOval(
                    child: Image.network(
                      currentAvatarUrl,
                      fit: BoxFit.cover,
                      // AQ59: the avatar is `inner` logical px; decoding a
                      // remote 2000px portrait at full size is pure waste.
                      cacheWidth: ImageDecodeBudget.tile(
                        inner,
                        MediaQuery.devicePixelRatioOf(context),
                      ),
                      cacheHeight: ImageDecodeBudget.tile(
                        inner,
                        MediaQuery.devicePixelRatioOf(context),
                      ),
                      errorBuilder: (_, _, _) => Icon(
                        Icons.person_rounded,
                        size: 28 * scale,
                        color: Colors.white,
                      ),
                    ),
                  )
                : Icon(
                    Icons.person_rounded,
                    size: 28 * scale,
                    color: Colors.white,
                  ),
          ),
        ),
        // Online indicator
        PositionedDirectional(
          end: 2 * scale,
          bottom: 2 * scale,
          child: Container(
            width: dot,
            height: dot,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.greenAccent,
              border: Border.all(
                color: Theme.of(context).scaffoldBackgroundColor,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.greenAccent.withValues(alpha: 0.6),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RelationshipBadge extends StatelessWidget {
  final String level;

  const _RelationshipBadge({required this.level});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary.withValues(alpha: 0.25),
            theme.colorScheme.tertiary.withValues(alpha: 0.15),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.favorite_rounded,
              size: 11,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              level,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: theme.colorScheme.primary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stats Row
// ─────────────────────────────────────────────────────────────────────────────

class _StatsRow extends StatelessWidget {
  final int affectionPoints;
  final int streakDays;
  final Animation<double> settle;

  const _StatsRow({
    required this.affectionPoints,
    required this.streakDays,
    required this.settle,
  });

  @override
  Widget build(BuildContext context) {
    final tokens =
        Theme.of(context).extension<AppDesignTokens>() ??
        AppDesignTokens.fallback();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _StatCard(
              icon: Icons.favorite_rounded,
              label: 'Affection',
              value: _formatNumber(affectionPoints),
              color: tokens.glowColor,
              settle: settle,
              gradient: LinearGradient(
                colors: [LauncherColors.accentSoft, tokens.glowColor],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _StatCard(
              icon: Icons.local_fire_department_rounded,
              label: 'Streak',
              value: '$streakDays days',
              color: Colors.orange,
              settle: settle,
              gradient: const LinearGradient(
                colors: [AppPalette.cFFFF9800, AppPalette.cFFFF5722],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatNumber(int n) {
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
    return n.toString();
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    this.icon,
    this.label,
    this.value,
    this.color,
    this.gradient,
    required this.settle,
  });
  final IconData? icon;
  final String? label;
  final String? value;
  final Color? color;
  final LinearGradient? gradient;
  final Animation<double> settle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statGrad =
        gradient ??
        LinearGradient(
          colors: [
            (color ?? theme.colorScheme.primary).withValues(alpha: 0.15),
            (color ?? theme.colorScheme.primary).withValues(alpha: 0.05),
          ],
        );
    return _DeferredGradient(
      settle: settle,
      gradient: statGrad,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: (color ?? theme.colorScheme.primary).withValues(alpha: 0.15),
        width: 0.8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null)
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: (color ?? theme.colorScheme.primary).withValues(
                  alpha: 0.12,
                ),
              ),
              child: ExcludeSemantics(
                child: Icon(
                  icon,
                  color: color ?? theme.colorScheme.primary,
                  size: 16,
                ),
              ),
            ),
          if (icon != null) const SizedBox(height: 8),
          Text(
            value ?? '',
            style: GoogleFonts.outfit(
              color: theme.colorScheme.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
            textAlign: TextAlign.center,
          ),
          if (label case final lbl? when lbl.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              lbl,
              style: GoogleFonts.outfit(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                fontSize: 10,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

class _NavSection extends StatelessWidget {
  final String title;
  final List<_NavItem> items;
  final int currentIndex;
  final Function(int) onNavigate;

  /// Gradient hand-off for this section (see [_DeferredGradient]).
  final Animation<double> settle;

  const _NavSection({
    required this.title,
    required this.items,
    required this.currentIndex,
    required this.onNavigate,
    required this.settle,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Text(
            title,
            style: GoogleFonts.outfit(
              color: tokens.textMuted.withValues(alpha: 0.7),
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
        ),
        ...items.map(
          (item) => _NavItemWidget(
            item: item,
            isActive: item.index != null && currentIndex == item.index,
            onNavigate: onNavigate,
            settle: settle,
          ),
        ),
      ],
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final int? index;
  final String? route;
  final Color accentColor;
  final String? badge;

  /// Overrides the rendered [label] for assistive technologies when a localized
  /// string exists for it.
  final String? semanticsLabel;

  const _NavItem({
    required this.icon,
    required this.label,
    this.index,
    this.route,
    required this.accentColor,
    this.badge,
    this.semanticsLabel,
  });

  /// Single announcement for the item: label plus the "NEW" badge, when present.
  String get semanticLabel {
    final String base = semanticsLabel ?? label;
    return badge == null ? base : '$base, $badge';
  }
}

class _NavItemWidget extends StatefulWidget {
  final _NavItem item;
  final bool isActive;
  final Function(int) onNavigate;

  /// Gradient hand-off for this row (see [_DeferredGradient]).
  final Animation<double> settle;

  const _NavItemWidget({
    required this.item,
    required this.isActive,
    required this.onNavigate,
    required this.settle,
  });

  @override
  State<_NavItemWidget> createState() => _NavItemWidgetState();
}

class _NavItemWidgetState extends State<_NavItemWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressCtrl;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      lowerBound: 0.95,
      upperBound: 1.0,
      value: 1.0,
    );
    _scaleAnim = _pressCtrl;
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) => _pressCtrl.reverse();
  void _onTapUp(TapUpDetails _) => _pressCtrl.forward();
  void _onTapCancel() => _pressCtrl.forward();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final item = widget.item;
    final isActive = widget.isActive;
    final accent = isActive ? theme.colorScheme.primary : item.accentColor;
    final LinearGradient activeGradient = LinearGradient(
      colors: [
        theme.colorScheme.primary.withValues(alpha: 0.18),
        theme.colorScheme.primary.withValues(alpha: 0.06),
      ],
    );

    return Semantics(
      button: true,
      selected: isActive,
      label: item.semanticLabel,
      // Icon, badge and active dot are decoration next to the label above, so
      // the row is dropped from the semantics tree entirely.
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        onTap: () {
          HapticGate.run(HapticFeedback.selectionClick);
          Navigator.pop(context);
          final route = item.route;
          final index = item.index;
          if (route != null) {
            AppRouter.push(context, route);
          } else if (index != null) {
            widget.onNavigate(index);
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: ScaleTransition(
            scale: _scaleAnim,
            // N3: while the entrance animation runs the active row paints a
            // flat tint; the real gradient is handed over once it has settled.
            child: AnimatedBuilder(
              animation: widget.settle,
              builder: (context, child) {
                final bool settled = widget.settle.value >= 1;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: isActive && settled ? activeGradient : null,
                    color: isActive && !settled
                        ? theme.colorScheme.primary.withValues(alpha: 0.12)
                        : null,
                    borderRadius: BorderRadius.circular(14),
                    border: isActive
                        ? Border.all(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.35,
                            ),
                            width: 1,
                          )
                        : null,
                  ),
                  child: child,
                );
              },
              child: Row(
                children: [
                  // Icon container
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isActive
                          ? accent.withValues(alpha: 0.2)
                          : tokens.panelMuted,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: isActive
                          ? [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.25),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: ExcludeSemantics(
                      child: Icon(
                        item.icon,
                        size: 18,
                        color: isActive ? accent : tokens.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.label,
                      style: GoogleFonts.outfit(
                        color: isActive
                            ? theme.colorScheme.onSurface
                            : tokens.textSoft,
                        fontSize: 14,
                        fontWeight: isActive
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  // Badge
                  if (item.badge case final badge? when badge.isNotEmpty)
                    AnimatedBuilder(
                      animation: widget.settle,
                      builder: (context, child) {
                        final bool settled = widget.settle.value >= 1;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: settled
                                ? LinearGradient(
                                    colors: [
                                      item.accentColor,
                                      item.accentColor.withValues(alpha: 0.7),
                                    ],
                                  )
                                : null,
                            color: settled ? null : item.accentColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: child,
                        );
                      },
                      child: ExcludeSemantics(
                        child: Text(
                          badge,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  // Active indicator dot
                  if (isActive && item.badge == null)
                    ExcludeSemantics(
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent,
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.6),
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Footer
// ─────────────────────────────────────────────────────────────────────────────

class _DrawerFooter extends StatelessWidget {
  final VoidCallback onAboutTap;
  final String appVersion;

  /// Localized label for the About entry point when available.
  final String? aboutLabel;

  const _DrawerFooter({
    required this.onAboutTap,
    required this.appVersion,
    this.aboutLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final String about = aboutLabel ?? 'About';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: tokens.outline.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Semantics(
            button: true,
            label: about,
            excludeSemantics: true,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onAboutTap,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: tokens.textMuted,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        about,
                        style: GoogleFonts.outfit(
                          color: tokens.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.primary.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${WaifuProfiles.current.name}${appVersion.isNotEmpty ? ' v$appVersion' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: tokens.textSoft.withValues(alpha: 0.6),
                    fontSize: 10,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.primary.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
