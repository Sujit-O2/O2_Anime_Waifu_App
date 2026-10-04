import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/core/providers/persona_provider.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

class PersonaMixPage extends StatefulWidget {
  const PersonaMixPage({super.key});

  @override
  State<PersonaMixPage> createState() => _PersonaMixPageState();
}

class _PersonaMixPageState extends State<PersonaMixPage> {
  static const _archetypes = ['tsundere', 'yandere', 'shy', 'genki', 'kuudere'];

  static const _archetypeMeta = {
    'tsundere': _ArchetypeMeta(
      'Tsundere',
      'Harsh outside, soft inside',
      Icons.whatshot,
      Color(0xFFFF6B6B),
    ),
    'yandere': _ArchetypeMeta(
      'Yandere',
      'Obsessive love',
      Icons.favorite,
      LauncherColors.accent,
    ),
    'shy': _ArchetypeMeta(
      'Shy',
      'Timid and blushing',
      Icons.face,
      Color(0xFFFF9FF3),
    ),
    'genki': _ArchetypeMeta(
      'Genki',
      'Energetic and cheerful',
      Icons.auto_awesome,
      Color(0xFFFFD93D),
    ),
    'kuudere': _ArchetypeMeta(
      'Kuudere',
      'Cool and collected',
      Icons.ac_unit,
      Color(0xFF74B9FF),
    ),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: Colors.white.withValues(alpha: 0.7),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Persona Mix',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          Consumer<PersonaProvider>(
            builder: (context, pp, _) => TextButton.icon(
              onPressed: () => pp.resetBlend(),
              icon: Icon(
                Icons.restart_alt_rounded,
                color: Colors.white.withValues(alpha: 0.54),
                size: 18,
              ),
              label: Text(
                'Reset',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.54),
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Consumer<PersonaProvider>(
        builder: (context, pp, _) {
          final blend = pp.personaBlend;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Text(
                  'Drag sliders to blend personality archetypes.\nHigher weight = stronger influence on responses.',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.54),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _archetypes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 4),
                  itemBuilder: (context, index) {
                    final key = _archetypes[index];
                    final meta = _archetypeMeta[key]!;
                    final weight = blend[key] ?? 0.0;
                    return _ArchetypeSlider(
                      key: ValueKey(key),
                      archetype: key,
                      meta: meta,
                      weight: weight,
                      onChanged: (v) => pp.setPersonaBlend(key, v),
                    );
                  },
                ),
              ),
              _buildPreview(context, blend),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPreview(BuildContext context, Map<String, double> blend) {
    final active = blend.entries.where((e) => e.value > 0).toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Active Blend',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.38),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          if (active.isEmpty)
            Text(
              'No archetypes blended — using selected persona directly',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.24),
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: active.map((e) {
                final meta = _archetypeMeta[e.key]!;
                return Chip(
                  avatar: Icon(meta.icon, size: 16, color: meta.color),
                  label: Text(
                    '${meta.label} ${(e.value * 100).toInt()}%',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                  backgroundColor: meta.color.withValues(alpha: 0.15),
                  side: BorderSide(color: meta.color.withValues(alpha: 0.3)),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _ArchetypeMeta {
  final String label;
  final String description;
  final IconData icon;
  final Color color;
  const _ArchetypeMeta(this.label, this.description, this.icon, this.color);
}

class _ArchetypeSlider extends StatelessWidget {
  final String archetype;
  final _ArchetypeMeta meta;
  final double weight;
  final ValueChanged<double> onChanged;

  const _ArchetypeSlider({
    super.key,
    required this.archetype,
    required this.meta,
    required this.weight,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final label = switch (weight) {
      0 => 'Off',
      > 0.7 => 'Strong',
      > 0.4 => 'Moderate',
      _ => 'Light',
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: weight > 0
            ? meta.color.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: weight > 0
              ? meta.color.withValues(alpha: 0.2)
              : Colors.white.withValues(alpha: 0.04),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(meta.icon, color: meta.color, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meta.label,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      meta.description,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: meta.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  label,
                  style: GoogleFonts.outfit(
                    color: meta.color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: meta.color,
              inactiveTrackColor: meta.color.withValues(alpha: 0.15),
              thumbColor: meta.color,
              overlayColor: meta.color.withValues(alpha: 0.12),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            ),
            child: Slider(value: weight, onChanged: onChanged),
          ),
        ],
      ),
    );
  }
}
