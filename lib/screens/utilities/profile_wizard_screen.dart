import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/core/providers/companion_profile_provider.dart';
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/core/providers/theme_provider.dart';
import 'package:anime_waifu/models/ai_companion_profile.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/waifu_profile_applier.dart';
import 'package:anime_waifu/utils/o2_haptics.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Five-stage companion creation and editing flow.
class ProfileWizardScreen extends StatefulWidget {
  const ProfileWizardScreen({
    super.key,
    this.initialProfile,
    this.initialPreset,
    this.initialPersonaId,
    this.onboardingMode = false,
  });

  final AICompanionProfile? initialProfile;
  final CompanionPreset? initialPreset;
  final String? initialPersonaId;
  final bool onboardingMode;

  @override
  State<ProfileWizardScreen> createState() => _ProfileWizardScreenState();
}

class _ProfileWizardScreenState extends State<ProfileWizardScreen> {
  final _nameController = TextEditingController();
  final _nameFormKey = GlobalKey<FormState>();
  int _step = 0;
  bool? _quickSetup;
  bool _saving = false;
  String _personaId = WaifuProfiles.defaultId;
  CompanionPreset? _preset;
  CompanionGender _gender = CompanionGender.female;
  CompanionPersonality _personality = CompanionPersonality.deredere;
  CompanionBehavior _behavior = CompanionBehavior.romantic;
  CompanionVoice _voice = CompanionVoice.appDefault;
  CompanionTheme _theme = CompanionTheme.zeroTwoPink;
  int _affection = 50,
      _playfulness = 50,
      _jealousy = 30,
      _trust = 50,
      _dependency = 40;

  bool get _isEditing => widget.initialProfile != null;

  /// Explains why the wizard cannot advance yet, or `null` when it can.
  /// The Continue button stays visible and tappable so the next step is
  /// never missing — tapping it while blocked shows this hint instead.
  String? get _continueBlocker {
    if (_step == 1 && _quickSetup == null) {
      return 'Choose Quick setup or Custom setup to continue.';
    }
    if (_step == 2 && _quickSetup == true && _preset == null) {
      return 'Pick a preset to continue.';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    final profile = widget.initialProfile;
    if (profile != null) {
      _nameController.text = profile.name;
      _personaId = profile.personaId;
      _gender = profile.gender;
      _personality = profile.personality;
      _behavior = profile.behavior;
      _voice = profile.voice;
      _theme = profile.theme;
      _affection = profile.affection;
      _playfulness = profile.playfulness;
      _jealousy = profile.jealousy;
      _trust = profile.trust;
      _dependency = profile.dependency;
      _quickSetup = false;
    } else {
      _nameController.text = widget.initialPreset?.name ?? '';
      _personaId =
          widget.initialPreset?.personaId ??
          widget.initialPersonaId ??
          WaifuProfiles.defaultId;
      _quickSetup = widget.initialPreset != null;
      _applyPreset(widget.initialPreset);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _applyPreset(CompanionPreset? preset) {
    if (preset == null) return;
    _preset = preset;
    _personaId = preset.personaId;
    _personality = preset.personality;
    _behavior = preset.behavior;
    _theme = preset.theme;
    _affection = preset.affection;
    _playfulness = preset.playfulness;
    _jealousy = preset.jealousy;
    _trust = preset.trust;
    _dependency = preset.dependency;
  }

  void _continue() {
    final blocker = _continueBlocker;
    if (blocker != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(blocker)));
      return;
    }
    if (_step == 3 && !(_nameFormKey.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a companion name (at least 2 characters).'),
        ),
      );
      return;
    }
    O2Haptics.tap();
    if (_step < 4) setState(() => _step++);
  }

  Future<void> _save() async {
    if (_saving) return;
    final themeProvider = context.read<ThemeProvider>();
    setState(() => _saving = true);
    try {
      final profiles = context.read<CompanionProfileProvider>();
      final initial = widget.initialProfile;
      AICompanionProfile profile;
      if (initial == null) {
        profile = await profiles.create(
          name: _nameController.text.trim(),
          personaId: _personaId,
          gender: _gender,
          personality: _personality,
          behavior: _behavior,
          voice: _voice,
          theme: _theme,
          affection: _affection,
          playfulness: _playfulness,
          jealousy: _jealousy,
          trust: _trust,
          dependency: _dependency,
        );
      } else {
        profile = initial.copyWith(
          name: _nameController.text.trim(),
          personaId: _personaId,
          gender: _gender,
          personality: _personality,
          behavior: _behavior,
          voice: _voice,
          theme: _theme,
          affection: _affection,
          playfulness: _playfulness,
          jealousy: _jealousy,
          trust: _trust,
          dependency: _dependency,
        );
        await profiles.update(profile);
      }

      if (!mounted) return;
      context.read<ChatProvider>().setActiveCompanionProfile(profile.id);
      if (widget.onboardingMode) {
        await WaifuProfileApplier.apply(context, profile.personaId);
        await themeProvider.setAccentColor(profile.theme.color);
        if (!mounted) return;
        Navigator.of(context).pop(profile);
        return;
      }
      await profiles.select(profile);
      if (!mounted) return;
      await WaifuProfileApplier.apply(context, profile.personaId);
      await themeProvider.setAccentColor(profile.theme.color);
      O2Haptics.success();
      if (mounted) {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(AppRouter.launcherHome, (_) => false);
        }
      }
    } catch (error) {
      if (mounted) {
        O2Haptics.error();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save this profile: $error')),
        );
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _theme.color;
    final titles = [
      'Welcome',
      'Choose your setup',
      'Configure',
      'Name your companion',
      'Review',
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit companion' : 'New companion'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'STEP ${_step + 1} OF 5',
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.6,
                        ),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: (_step + 1) / 5,
                        color: accent,
                        minHeight: 5,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        titles[_step],
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(.035, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: SingleChildScrollView(
                      key: ValueKey(_step),
                      padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
                      child: _buildStep(context, accent),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
                  child: Row(
                    children: [
                      if (_step > 0)
                        OutlinedButton.icon(
                          onPressed: _saving
                              ? null
                              : () {
                                  O2Haptics.tap();
                                  setState(() => _step--);
                                },
                          icon: const Icon(Icons.arrow_back),
                          label: const Text('Back'),
                        ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: _saving
                            ? null
                            : (_step == 4 ? _save : _continue),
                        icon: _saving
                            ? const SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                _step == 4 ? Icons.check : Icons.arrow_forward,
                              ),
                        label: Text(
                          _saving
                              ? 'Saving…'
                              : _step == 4
                              ? (_isEditing ? 'Save profile' : 'Create profile')
                              : 'Next',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep(BuildContext context, Color accent) {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.diversity_3_rounded, color: accent, size: 64),
            const SizedBox(height: 16),
            Text(
              'Create a companion that feels like yours.',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            const Text(
              'Choose a character, tune their personality, and give them a name. Each companion keeps a separate chat history.',
            ),
          ],
        );
      case 1:
        return Column(
          children: [
            _ChoiceTile(
              icon: Icons.bolt_rounded,
              title: 'Quick setup',
              subtitle: 'Start from a balanced preset, then make it yours.',
              selected: _quickSetup == true,
              onTap: () {
                O2Haptics.tap();
                setState(() => _quickSetup = true);
              },
            ),
            const SizedBox(height: 12),
            _ChoiceTile(
              icon: Icons.tune_rounded,
              title: 'Custom setup',
              subtitle: 'Choose every personality and behavior setting.',
              selected: _quickSetup == false,
              onTap: () {
                O2Haptics.tap();
                setState(() => _quickSetup = false);
              },
            ),
            const SizedBox(height: 16),
            const Text(
              'Tap one option above, then press Next below.',
              textAlign: TextAlign.center,
            ),
          ],
        );
      case 2:
        return _quickSetup == true
            ? _presetChoices(accent)
            : _customConfiguration(context, accent);
      case 3:
        return Form(
          key: _nameFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This is how your companion introduces themselves in chat.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                autofocus: true,
                maxLength: 32,
                decoration: const InputDecoration(
                  labelText: 'Companion name',
                  hintText: 'Enter a name',
                ),
                validator: (v) => (v?.trim().length ?? 0) < 2
                    ? 'Use at least 2 characters.'
                    : null,
              ),
            ],
          ),
        );
      default:
        final waifu = WaifuProfiles.getById(_personaId);
        return Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset(
                        waifu.avatar,
                        width: 82,
                        height: 100,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 82,
                          height: 100,
                          color: accent.withValues(alpha: .14),
                          child: Icon(Icons.face, color: accent, size: 32),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _nameController.text.trim(),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          Text('${waifu.name} · ${_label(_personality.name)}'),
                          Text(
                            '${_label(_behavior.name)} style · ${_label(_gender.name)}',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _TraitPreview(label: 'Affection', value: _affection, color: accent),
            _TraitPreview(
              label: 'Playfulness',
              value: _playfulness,
              color: accent,
            ),
            _TraitPreview(label: 'Jealousy', value: _jealousy, color: accent),
            _TraitPreview(label: 'Trust', value: _trust, color: accent),
            _TraitPreview(
              label: 'Dependency',
              value: _dependency,
              color: accent,
            ),
            const SizedBox(height: 8),
            const Text(
              'You can change these settings later. Chat history is stored separately for this profile.',
            ),
          ],
        );
    }
  }

  Widget _presetChoices(Color accent) => Column(
    children: [
      const Text(
        'Tap a preset, then press Next below.',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 12),
      for (final preset in AICompanionPresets.all)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _ChoiceTile(
            icon: Icons.auto_awesome_rounded,
            title: preset.name,
            subtitle: preset.description,
            selected: _preset?.id == preset.id,
            accent: preset.theme.color,
            onTap: () {
              O2Haptics.tap();
              setState(() => _applyPreset(preset));
            },
          ),
        ),
      if (_preset == null)
        Text('Choose a preset to continue.', style: TextStyle(color: accent)),
    ],
  );

  Widget _customConfiguration(BuildContext context, Color accent) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _dropdown<String>(
        'Character appearance',
        _personaId,
        WaifuProfiles.all
            .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
            .toList(),
        (v) => setState(() => _personaId = v),
      ),
      _dropdown<CompanionGender>(
        'Gender',
        _gender,
        CompanionGender.values
            .map((v) => DropdownMenuItem(value: v, child: Text(_label(v.name))))
            .toList(),
        (v) => setState(() => _gender = v),
      ),
      _dropdown<CompanionPersonality>(
        'Personality',
        _personality,
        CompanionPersonality.values
            .map((v) => DropdownMenuItem(value: v, child: Text(_label(v.name))))
            .toList(),
        (v) => setState(() => _personality = v),
      ),
      _dropdown<CompanionBehavior>(
        'Behavior style',
        _behavior,
        CompanionBehavior.values
            .map((v) => DropdownMenuItem(value: v, child: Text(_label(v.name))))
            .toList(),
        (v) => setState(() => _behavior = v),
      ),
      _dropdown<CompanionVoice>(
        'Voice',
        _voice,
        CompanionVoice.values
            .map(
              (v) => DropdownMenuItem(
                value: v,
                child: Text(
                  v == CompanionVoice.appDefault
                      ? 'Use app voice'
                      : _label(v.name),
                ),
              ),
            )
            .toList(),
        (v) => setState(() => _voice = v),
      ),
      _dropdown<CompanionTheme>(
        'Accent color',
        _theme,
        CompanionTheme.values
            .map((v) => DropdownMenuItem(value: v, child: Text(_label(v.name))))
            .toList(),
        (v) => setState(() => _theme = v),
      ),
      const SizedBox(height: 10),
      _traitSlider(
        'Affection',
        _affection,
        accent,
        (v) => setState(() => _affection = v),
      ),
      _traitSlider(
        'Playfulness',
        _playfulness,
        accent,
        (v) => setState(() => _playfulness = v),
      ),
      _traitSlider(
        'Jealousy',
        _jealousy,
        accent,
        (v) => setState(() => _jealousy = v),
      ),
      _traitSlider('Trust', _trust, accent, (v) => setState(() => _trust = v)),
      _traitSlider(
        'Dependency',
        _dependency,
        accent,
        (v) => setState(() => _dependency = v),
      ),
    ],
  );

  Widget _dropdown<T>(
    String label,
    T value,
    List<DropdownMenuItem<T>> items,
    ValueChanged<T> onChanged,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: DropdownButtonFormField<T>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: items,
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    ),
  );

  Widget _traitSlider(
    String label,
    int value,
    Color accent,
    ValueChanged<int> onChanged,
  ) => Row(
    children: [
      SizedBox(width: 104, child: Text(label)),
      Expanded(
        child: Slider(
          value: value.toDouble(),
          min: 0,
          max: 100,
          divisions: 20,
          activeColor: accent,
          onChanged: (v) => onChanged(v.round()),
        ),
      ),
      SizedBox(width: 34, child: Text('$value', textAlign: TextAlign.end)),
    ],
  );

  static String _label(String value) => value
      .replaceAllMapped(RegExp(r'[A-Z]'), (m) => ' ${m[0] ?? ''}')
      .replaceFirstMapped(RegExp(r'^[a-z]'), (m) => m[0]?.toUpperCase() ?? '');
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.accent,
  });
  final IconData icon;
  final String title, subtitle;
  final bool selected;
  final VoidCallback onTap;
  final Color? accent;
  @override
  Widget build(BuildContext context) {
    final color = accent ?? Theme.of(context).colorScheme.primary;
    return Card(
      color: selected ? color.withValues(alpha: .12) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: selected ? color : Colors.white12),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: color),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: selected ? Icon(Icons.check_circle, color: color) : null,
      ),
    );
  }
}

class _TraitPreview extends StatelessWidget {
  const _TraitPreview({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final int value;
  final Color color;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        SizedBox(width: 100, child: Text(label)),
        Expanded(
          child: LinearProgressIndicator(
            value: value / 100,
            color: color,
            minHeight: 6,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(width: 30, child: Text('$value')),
      ],
    ),
  );
}
