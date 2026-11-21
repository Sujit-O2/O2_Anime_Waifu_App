import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'companion_action.dart';
import 'companion_quick_actions_settings.dart';

/// Settings UI for the avatar launcher. Plugged into the main Settings page as
/// its own collapsible section.
class CompanionQuickActionsSettingsSection extends StatefulWidget {
  const CompanionQuickActionsSettingsSection({super.key});

  @override
  State<CompanionQuickActionsSettingsSection> createState() =>
      _CompanionQuickActionsSettingsSectionState();
}

class _CompanionQuickActionsSettingsSectionState
    extends State<CompanionQuickActionsSettingsSection> {
  late double _speed;

  @override
  void initState() {
    super.initState();
    _speed = context.read<CompanionQuickActionsSettings>().animationSpeed;
  }

  void _tap() => HapticGate.run(HapticFeedback.selectionClick);

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<CompanionQuickActionsSettings>();
    final accent = Theme.of(context).colorScheme.primary;
    _speed = settings.animationSpeed;

    final ordered = <CompanionActionDefinition>[];
    for (final id in settings.order) {
      final definition = CompanionActionCatalog.find(id);
      if (definition != null) ordered.add(definition);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _switchRow(
          icon: Icons.touch_app_rounded,
          label: 'Enable launcher',
          subtitle: 'Tap Zero Two in the message bar to open shortcuts',
          value: settings.enabled,
          accent: accent,
          onChanged: (value) {
            _tap();
            settings.setEnabled(value);
          },
        ),
        _switchRow(
          icon: Icons.label_outline_rounded,
          label: 'Show shortcut labels',
          subtitle: 'Display names under the icons',
          value: settings.showLabels,
          accent: accent,
          onChanged: (value) {
            _tap();
            settings.setShowLabels(value);
          },
        ),
        _switchRow(
          icon: Icons.animation_outlined,
          label: 'Animations',
          subtitle: 'Staggered open and close transitions',
          value: settings.animationsEnabled,
          accent: accent,
          onChanged: (value) {
            _tap();
            settings.setAnimationsEnabled(value);
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
          child: Row(
            children: [
              Icon(Icons.speed_rounded, size: 18, color: accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Animation speed',
                      style: GoogleFonts.outfit(fontSize: 13),
                    ),
                    Slider(
                      value: _speed,
                      min: 0.5,
                      max: 2,
                      divisions: 6,
                      activeColor: accent,
                      label: '${_speed.toStringAsFixed(1)}x',
                      onChanged: (value) {
                        _tap();
                        settings.setAnimationSpeed(value);
                      },
                    ),
                  ],
                ),
              ),
              Text(
                '${_speed.toStringAsFixed(1)}x',
                style: GoogleFonts.outfit(fontSize: 11, color: accent),
              ),
            ],
          ),
        ),
        _switchRow(
          icon: Icons.vibration_rounded,
          label: 'Haptic feedback',
          subtitle: 'Vibrate when a shortcut runs',
          value: settings.hapticsEnabled,
          accent: accent,
          onChanged: (value) {
            _tap();
            settings.setHapticsEnabled(value);
          },
        ),
        _switchRow(
          icon: Icons.auto_awesome_outlined,
          label: 'Auto-close after action',
          subtitle: 'Collapse the launcher once a shortcut is used',
          value: settings.autoCloseAfterAction,
          accent: accent,
          onChanged: (value) {
            _tap();
            settings.setAutoCloseAfterAction(value);
          },
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Text(
            'SHORTCUTS',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.2,
              color: Colors.white54,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        for (final definition in ordered)
          _shortcutRow(definition, settings, accent, ordered.length),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
          child: Row(
            children: [
              Expanded(
                child: PopupMenuButton<String>(
                  enabled: settings.enabled,
                  color: const Color(0xFF211827),
                  onSelected: (id) {
                    _tap();
                    settings.addAction(id);
                  },
                  itemBuilder: (context) => [
                    for (final definition in CompanionActionCatalog.definitions)
                      if (definition.supported &&
                          !settings.enabledIds.contains(definition.id))
                        PopupMenuItem<String>(
                          value: definition.id,
                          child: Row(
                            children: [
                              Icon(definition.icon, size: 17, color: accent),
                              const SizedBox(width: 10),
                              Expanded(child: Text(definition.label)),
                              Text(
                                definition.category.label,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white38,
                                ),
                              ),
                            ],
                          ),
                        ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: accent.withValues(alpha: 0.4)),
                      color: accent.withValues(alpha: 0.08),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 17, color: accent),
                        const SizedBox(width: 8),
                        Text(
                          'Add shortcut',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () {
                  _tap();
                  settings.resetToDefaults();
                },
                icon: const Icon(Icons.restore_rounded, size: 16),
                label: const Text('Reset'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _switchRow({
    required IconData icon,
    required String label,
    required String subtitle,
    required bool value,
    required Color accent,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 19, color: accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: GoogleFonts.outfit(fontSize: 13)),
                Text(
                  subtitle,
                  style: GoogleFonts.outfit(
                    fontSize: 10.5,
                    color: Colors.white38,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _shortcutRow(
    CompanionActionDefinition definition,
    CompanionQuickActionsSettings settings,
    Color accent,
    int total,
  ) {
    final index = settings.order.indexOf(definition.id);
    final enabled = settings.isActionEnabled(definition.id);
    final pinned = settings.isPinned(definition.id);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Row(
        children: [
          Icon(
            definition.icon,
            size: 17,
            color: enabled ? accent : Colors.white30,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        definition.label,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 12.5,
                          color: enabled ? Colors.white : Colors.white38,
                        ),
                      ),
                    ),
                    if (!definition.supported) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          color: Colors.orange.withValues(alpha: 0.15),
                        ),
                        child: const Text(
                          'SOON',
                          style: TextStyle(
                            fontSize: 8,
                            color: Colors.orangeAccent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  definition.supported
                      ? definition.description
                      : definition.pendingNote ?? 'Pending implementation',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 9.5,
                    color: Colors.white30,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
            icon: Icon(
              pinned ? Icons.star_rounded : Icons.star_border_rounded,
              size: 17,
              color: pinned ? Colors.amberAccent : Colors.white30,
            ),
            tooltip: pinned ? 'Unpin favorite' : 'Pin favorite',
            onPressed: () {
              _tap();
              settings.togglePinned(definition.id);
            },
          ),
          _arrow(
            icon: Icons.keyboard_arrow_up_rounded,
            enabled: index > 0,
            onTap: () {
              _tap();
              settings.moveAction(definition.id, true);
            },
          ),
          _arrow(
            icon: Icons.keyboard_arrow_down_rounded,
            enabled: index < total - 1,
            onTap: () {
              _tap();
              settings.moveAction(definition.id, false);
            },
          ),
          Switch.adaptive(
            value: enabled,
            onChanged: definition.supported
                ? (value) {
                    _tap();
                    settings.setActionEnabled(definition.id, value);
                  }
                : null,
          ),
          if (enabled)
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 26, height: 26),
              icon: const Icon(
                Icons.close_rounded,
                size: 15,
                color: Colors.white30,
              ),
              tooltip: 'Remove shortcut',
              onPressed: () {
                _tap();
                settings.removeAction(definition.id);
              },
            ),
        ],
      ),
    );
  }

  Widget _arrow({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 24, height: 28),
      icon: Icon(icon, size: 17),
      color: enabled ? Colors.white70 : Colors.white12,
      onPressed: enabled ? onTap : null,
    );
  }
}
