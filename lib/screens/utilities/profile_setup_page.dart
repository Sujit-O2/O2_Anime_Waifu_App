import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/screens/utilities/companion_selection_page.dart';
import 'package:anime_waifu/screens/utilities/editable_profile_page.dart';
// `onboardingAccentOr` and the step-event model are shared with the first-run
// flow this wizard is chained after.
import 'package:anime_waifu/screens/utilities/onboarding_copy.dart';
import 'package:anime_waifu/screens/utilities/onboarding_flow.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';

enum _SkipChoice { skip, openSettings }

/// Five-step profile wizard plus the companion phase.
///
/// P1 fixes applied here:
///  * sub-step index and every collected value are persisted as you go, so a
///    killed first run resumes instead of restarting (T1);
///  * real [Form]/[TextFormField] validation with inline errors instead of a
///    name SnackBar that only fired five steps later (T2);
///  * Back navigation and an honest Skip that links to the settings editor
///    (T3);
///  * a determinate progress indicator that reflects true position in both
///    phases (T4).
class ProfileSetupPage extends StatefulWidget {
  const ProfileSetupPage({
    super.key,
    required this.onComplete,
    this.onStepEvent,
  });

  final VoidCallback onComplete;

  /// Optional first-run analytics hook; see [OnboardingFlow.onStepEvent].
  final OnboardingStepEventCallback? onStepEvent;

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage>
    with SingleTickerProviderStateMixin {
  static const String _tag = 'ProfileSetup';
  static const int _stepCount = 5;
  static const int _phaseCount = 2;

  int _mainPhase = 0; // 0 = Profile, 1 = Companion

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _locationCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  String _gender = '';
  DateTime? _dob;
  int _step = 0;

  /// Furthest sub-step reached — persisted, so stepping back does not lower the
  /// resume point.
  int _furthestStep = 0;

  AutovalidateMode _autoValidate = AutovalidateMode.disabled;
  bool _resumed = false;
  bool _saving = false;

  /// The wizard is done once the companion phase has been reached, even when
  /// the user skipped it — abandonment must not be reported after that.
  bool get _completed => _mainPhase == 1;

  late final AnimationController _fadeCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _fadeCtrl,
    curve: Curves.easeOut,
  );

  String get _stepId => _mainPhase == 1 ? 'companion' : 'profile_$_step';

  @override
  void initState() {
    super.initState();
    _fadeCtrl.forward();
    _prefillFromService();
    _restoreStep();
    _emit(OnboardingStepPhase.enter, _stepId, 'start');
  }

  @override
  void dispose() {
    if (!_completed) {
      _emit(OnboardingStepPhase.abandon, _stepId, 'dispose');
    }
    _nameCtrl.dispose();
    _locationCtrl.dispose();
    _emailCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  // ── Resume + partial save (T1) ─────────────────────────────────────────────

  void _prefillFromService() {
    try {
      final UserProfileService service = UserProfileService.instance;
      _nameCtrl.text = service.name;
      _locationCtrl.text = service.location;
      _emailCtrl.text = service.email;
      _gender = service.gender;
      _dob = service.dob;
    } catch (e, st) {
      AppLogger.warn(_tag, 'Could not prefill profile: $e', e, st);
    }
  }

  void _restoreStep() {
    int stored = 0;
    try {
      stored = PrefsCache.instance.getInt(PrefsKeys.onboardingProfileStep) ?? 0;
    } catch (e, st) {
      AppLogger.debug(_tag, 'Could not read resume step: $e', e, st);
      stored = 0;
    }
    if (stored < 0 || stored >= _stepCount) {
      _step = 0;
      _furthestStep = 0;
      return;
    }
    _step = stored;
    _furthestStep = stored;
    _resumed = stored > 0;
  }

  void _persistStepIndex() {
    if (_step > _furthestStep) _furthestStep = _step;
    unawaited(_writeInt(PrefsKeys.onboardingProfileStep, _furthestStep));
  }

  Future<void> _clearResumeKey() async {
    try {
      await PrefsCache.instance.remove(PrefsKeys.onboardingProfileStep);
    } catch (e, st) {
      AppLogger.warn(_tag, 'Could not clear resume key: $e', e, st);
    }
  }

  /// Write-through: each sub-step's value is saved the moment it is entered,
  /// so a name typed at step 0 survives a restart (T1).
  Future<void> _persistStep(int index) async {
    try {
      if (index == 0) {
        await UserProfileService.instance.update(name: _nameCtrl.text.trim());
      } else if (index == 1) {
        await UserProfileService.instance.update(gender: _gender);
      } else if (index == 2) {
        final DateTime? dob = _dob;
        if (dob != null) {
          await UserProfileService.instance.update(dob: dob);
        }
      } else if (index == 3) {
        await UserProfileService.instance.update(
          location: _locationCtrl.text.trim(),
        );
      } else if (index == 4) {
        await UserProfileService.instance.update(email: _emailCtrl.text.trim());
      }
    } catch (e, st) {
      AppLogger.warn(_tag, 'Partial save failed for step $index: $e', e, st);
    }
  }

  Future<void> _writeInt(String key, int value) async {
    try {
      await PrefsCache.instance.setInt(key, value);
    } catch (e, st) {
      AppLogger.warn(_tag, 'Could not persist $key: $e', e, st);
    }
  }

  // ── Validation (T2) ────────────────────────────────────────────────────────

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  String? _validateName(String? value, OnboardingStrings copy) {
    final String name = (value ?? '').trim();
    if (name.isEmpty) return copy.t('profile.name.empty');
    if (name.length < 2) return copy.t('profile.name.tooShort');
    return null;
  }

  String? _validateEmail(String? value, OnboardingStrings copy) {
    final String email = (value ?? '').trim();
    // Genuinely optional: only rejected when something was actually typed in.
    if (email.isEmpty) return null;
    if (!_emailPattern.hasMatch(email)) return copy.t('profile.email.invalid');
    return null;
  }

  // ── Navigation ─────────────────────────────────────────────────────────────

  Future<void> _nextStep() async {
    final FormState? form = _formKey.currentState;
    if (form != null && !form.validate()) {
      // Name is validated on the step it is collected, not five steps later.
      setState(() => _autoValidate = AutovalidateMode.always);
      return;
    }
    setState(() => _autoValidate = AutovalidateMode.disabled);

    final int leaving = _step;
    await _persistStep(leaving);

    if (_step < _stepCount - 1) {
      _emit(OnboardingStepPhase.exit, 'profile_$leaving', 'advance');
      if (!mounted) return;
      setState(() {
        _step++;
        _furthestStep = _step > _furthestStep ? _step : _furthestStep;
      });
      _persistStepIndex();
      _restartFade();
      _emit(OnboardingStepPhase.enter, 'profile_$_step', 'advance');
      return;
    }

    await _completeWizard(reason: 'completed');
  }

  void _previousStep() {
    if (_step == 0) return;
    final int leaving = _step;
    _emit(OnboardingStepPhase.exit, 'profile_$leaving', 'back');
    setState(() {
      _step--;
      _autoValidate = AutovalidateMode.disabled;
    });
    _restartFade();
    _emit(OnboardingStepPhase.enter, 'profile_$_step', 'back');
  }

  void _restartFade() {
    _fadeCtrl
      ..reset()
      ..forward();
  }

  Future<void> _completeWizard({required String reason}) async {
    if (_saving || _mainPhase == 1) return;
    setState(() => _saving = true);
    try {
      await UserProfileService.instance.markSetupComplete();
    } catch (e, st) {
      AppLogger.warn(_tag, 'markSetupComplete failed: $e', e, st);
    }
    await _clearResumeKey();
    if (!mounted) return;
    setState(() {
      _saving = false;
      _mainPhase = 1;
    });
    _emit(OnboardingStepPhase.exit, 'profile_$_step', reason);
    _restartFade();
    _emit(OnboardingStepPhase.enter, 'companion', reason);
  }

  /// Honest skip: says what is lost and offers the settings editor, which
  /// already exists at [EditableProfilePage] (T3).
  Future<void> _confirmSkip() async {
    final OnboardingStrings copy = OnboardingCopy.of(context);
    final _SkipChoice? choice = await showModalBottomSheet<_SkipChoice>(
      context: context,
      backgroundColor: Colors.black.withValues(alpha: 0.92),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  copy.t('profile.skipTitle'),
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  copy.t('profile.skipBody'),
                  style: GoogleFonts.outfit(
                    color: Colors.white70,
                    fontSize: 14.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(
                        sheetContext,
                      ).colorScheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.of(
                      sheetContext,
                    ).pop(_SkipChoice.openSettings),
                    child: Text(
                      copy.t('profile.skipOpenSettings'),
                      style: GoogleFonts.outfit(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        child: Text(
                          copy.t('profile.keepGoing'),
                          style: GoogleFonts.outfit(color: Colors.white70),
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: () =>
                            Navigator.of(sheetContext).pop(_SkipChoice.skip),
                        child: Text(
                          copy.t('profile.skipConfirm'),
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || choice == null) return;
    if (choice == _SkipChoice.openSettings) {
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const EditableProfilePage()),
        ),
      );
      return;
    }
    await _completeWizard(reason: 'skipped');
  }

  void _emit(OnboardingStepPhase phase, String stepId, String? reason) {
    final OnboardingStepEventCallback? sink = widget.onStepEvent;
    if (sink == null) return;
    try {
      sink(OnboardingStepEvent(stepId: stepId, phase: phase, reason: reason));
    } catch (e, st) {
      AppLogger.warn(_tag, 'onStepEvent threw: $e', e, st);
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final OnboardingStrings copy = OnboardingCopy.of(context);
    final Color accent = onboardingAccentOr(
      Theme.of(context).colorScheme.primary,
    );

    return Scaffold(
      body: WaifuBackground(
        opacity: 0.15,
        child: Stack(
          children: <Widget>[
            Container(
              color: Colors.black.withValues(alpha: 0.6),
              width: double.infinity,
              height: double.infinity,
            ),
            SafeArea(
              child: Column(
                children: <Widget>[
                  _buildProgressHeader(copy, accent),
                  Expanded(
                    child: FadeTransition(
                      opacity: _fade,
                      child: _mainPhase == 0
                          ? _buildProfilePhase(copy, accent)
                          : CompanionSelectionPage(
                              isStandalone: false,
                              onComplete: widget.onComplete,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Determinate progress across both phases: the wizard owns
  /// `_stepCount + 1` units and the companion phase is the last one (T4).
  double get _progress {
    const int total = _stepCount + 1;
    final int done = _mainPhase == 1 ? total : _step + 1;
    return (done / total).clamp(0.0, 1.0);
  }

  Widget _buildProgressHeader(OnboardingStrings copy, Color accent) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            label: _mainPhase == 1
                ? copy.t('companion.title')
                : copy.t('profile.step', <String, String>{
                    'current': '${_step + 1}',
                    'total': '$_stepCount',
                  }),
            value: '${(_progress * 100).round()}%',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: _progress,
                minHeight: 4,
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Text(
                _mainPhase == 1
                    ? copy.t('companion.title')
                    : copy.t('profile.step', <String, String>{
                        'current': '${_step + 1}',
                        'total': '$_stepCount',
                      }),
                style: GoogleFonts.outfit(
                  color: accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              if (_mainPhase == 0)
                Text(
                  '$_stepCount / $_phaseCount',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.35),
                    fontSize: 12,
                  ),
                ),
            ],
          ),
          if (_resumed && _mainPhase == 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                copy.t('profile.resumed'),
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.45),
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProfilePhase(OnboardingStrings copy, Color accent) {
    return Form(
      key: _formKey,
      autovalidateMode: _autoValidate,
      child: Column(
        children: <Widget>[
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (_step == 0)
                    _buildNameStep(copy, accent)
                  else if (_step == 1)
                    _buildGenderStep(copy, accent)
                  else if (_step == 2)
                    _buildDobStep(copy, accent)
                  else if (_step == 3)
                    _buildLocationStep(copy, accent)
                  else
                    _buildEmailStep(copy, accent),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 8, 32, 24),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    if (_step > 0)
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white70,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                            minimumSize: const Size(0, 56),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: _previousStep,
                          child: Text(
                            copy.t('common.back'),
                            style: GoogleFonts.outfit(fontSize: 16),
                          ),
                        ),
                      ),
                    if (_step > 0) const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 56,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: _saving
                              ? null
                              : () => unawaited(_nextStep()),
                          child: Text(
                            _step == _stepCount - 1
                                ? copy.t('profile.nextCompanion')
                                : copy.t('profile.continue'),
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _saving ? null : () => unawaited(_confirmSkip()),
                  child: Text(
                    copy.t('profile.skip'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontSize: 13.5,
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

  Widget _optionalBadge(OnboardingStrings copy, {bool optional = true}) {
    if (!optional) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        copy.t('common.optional'),
        style: GoogleFonts.outfit(
          color: Colors.white.withValues(alpha: 0.55),
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _title(String text, OnboardingStrings copy, {bool optional = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
        ),
        if (optional) ...<Widget>[
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _optionalBadge(copy),
          ),
        ],
      ],
    );
  }

  Widget _subtitle(String text) {
    return Text(
      text,
      style: GoogleFonts.outfit(color: Colors.white70, fontSize: 15.5),
    );
  }

  TextStyle _fieldStyle() =>
      GoogleFonts.outfit(color: Colors.white, fontSize: 19);

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    Color? accent,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.outfit(color: Colors.white30),
      prefixIcon: Icon(icon, color: Colors.white54),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.1),
      errorStyle: GoogleFonts.outfit(color: Colors.redAccent, fontSize: 12.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: accent ?? Colors.white.withValues(alpha: 0.3),
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.4),
      ),
    );
  }

  Widget _buildNameStep(OnboardingStrings copy, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _title(copy.t('profile.name.title'), copy),
        const SizedBox(height: 12),
        _subtitle(copy.t('profile.name.desc')),
        const SizedBox(height: 28),
        TextFormField(
          controller: _nameCtrl,
          style: _fieldStyle(),
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          autofocus: false,
          validator: (String? value) => _validateName(value, copy),
          onFieldSubmitted: (_) => unawaited(_nextStep()),
          decoration: _fieldDecoration(
            hint: copy.t('profile.name.hint'),
            icon: Icons.person,
            accent: accent,
          ),
        ),
      ],
    );
  }

  Widget _buildEmailStep(OnboardingStrings copy, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _title(copy.t('profile.email.title'), copy, optional: true),
        const SizedBox(height: 12),
        _subtitle(copy.t('profile.email.desc')),
        const SizedBox(height: 28),
        TextFormField(
          controller: _emailCtrl,
          style: _fieldStyle(),
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          validator: (String? value) => _validateEmail(value, copy),
          onFieldSubmitted: (_) => unawaited(_nextStep()),
          decoration: _fieldDecoration(
            hint: copy.t('profile.email.hint'),
            icon: Icons.email,
            accent: accent,
          ),
        ),
      ],
    );
  }

  Widget _buildLocationStep(OnboardingStrings copy, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _title(copy.t('profile.location.title'), copy, optional: true),
        const SizedBox(height: 12),
        _subtitle(copy.t('profile.location.desc')),
        const SizedBox(height: 28),
        TextFormField(
          controller: _locationCtrl,
          style: _fieldStyle(),
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => unawaited(_nextStep()),
          decoration: _fieldDecoration(
            hint: copy.t('profile.location.hint'),
            icon: Icons.location_on,
            accent: accent,
          ),
        ),
      ],
    );
  }

  Widget _buildGenderStep(OnboardingStrings copy, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _title(copy.t('profile.gender.title'), copy, optional: true),
        const SizedBox(height: 12),
        _subtitle(copy.t('profile.gender.desc')),
        const SizedBox(height: 28),
        Row(
          children: <Widget>[
            Expanded(
              child: _buildGenderOption(
                copy.t('gender.male'),
                Icons.male,
                accent,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildGenderOption(
                copy.t('gender.female'),
                Icons.female,
                accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildGenderOption(
          copy.t('gender.nonBinary'),
          Icons.transgender,
          accent,
        ),
        const SizedBox(height: 16),
        _buildGenderOption(
          copy.t('gender.preferNot'),
          Icons.remove_circle_outline,
          accent,
        ),
      ],
    );
  }

  Widget _buildGenderOption(String label, IconData icon, Color accent) {
    final bool selected = _gender == label;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: () => setState(() => _gender = selected ? '' : label),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.15)
                : Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? accent : Colors.white.withValues(alpha: 0.15),
            ),
          ),
          child: Column(
            children: <Widget>[
              Icon(
                icon,
                color: selected ? accent : Colors.white.withValues(alpha: 0.54),
                size: 30,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  color: selected ? Colors.white : Colors.white70,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDobStep(OnboardingStrings copy, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _title(copy.t('profile.dob.title'), copy, optional: true),
        const SizedBox(height: 12),
        _subtitle(copy.t('profile.dob.desc')),
        const SizedBox(height: 28),
        InkWell(
          onTap: () => unawaited(_pickDob()),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: accent.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: <Widget>[
                const Icon(Icons.cake, color: Colors.white54),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    _dob == null
                        ? copy.t('profile.dob.pick')
                        : '${_dob!.day}/${_dob!.month}/${_dob!.year}',
                    style: GoogleFonts.outfit(
                      color: _dob == null ? Colors.white54 : Colors.white,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_dob != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _dob = null),
              icon: const Icon(Icons.close, size: 18),
              label: Text(
                copy.t('profile.dob.clear'),
                style: GoogleFonts.outfit(color: Colors.white70),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _pickDob() async {
    final DateTime now = DateTime.now();
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    setState(() => _dob = date);
    unawaited(_persistStep(2));
  }
}
