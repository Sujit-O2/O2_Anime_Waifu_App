import 'package:anime_waifu/widgets/list_skeleton.dart';
import 'package:anime_waifu/services/creative/art_direction_service.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/config/app_themes.dart';

class ArtDirectionPage extends StatefulWidget {
  const ArtDirectionPage({super.key});

  @override
  State<ArtDirectionPage> createState() => _ArtDirectionPageState();
}

class _ArtDirectionPageState extends State<ArtDirectionPage> {
  final _service = ArtDirectionService.instance;
  final _title = TextEditingController();
  final _mood = TextEditingController(text: 'bold');
  final _baseColor = TextEditingController(text: '#FF4DA6');
  DesignType _type = DesignType.ui;
  PaletteType _paletteType = PaletteType.analogous;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('art_direction'));
    _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _mood.dispose();
    _baseColor.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await _service.initialize();
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _createProject() async {
    if (_title.text.trim().isEmpty) return;
    await _service.createDesignProject(
      title: _title.text.trim(),
      type: _type,
      description: 'Created from Art Direction dashboard',
      targetAudience: 'App users',
      mood: _mood.text.trim().isEmpty ? 'balanced' : _mood.text.trim(),
    );
    _title.clear();
    if (mounted) setState(() {});
  }

  Future<void> _generatePalette() async {
    await _service.generateColorPalette(
      name: '${_mood.text.trim()} palette',
      baseColor: _baseColor.text.trim().isEmpty
          ? '#FF4DA6'
          : _baseColor.text.trim(),
      type: _paletteType,
      mood: _mood.text.trim().isEmpty ? 'balanced' : _mood.text.trim(),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final projects = _service.getProjects();
    final palettes = _service.getPalettes();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Art Direction'),
        backgroundColor: tokens.glowColor,
      ),
      body: _loading
          ? const ListSkeleton()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: tokens.glowColor.withValues(alpha: 0.05),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(_service.getArtInsights()),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _title,
                          decoration: const InputDecoration(
                            labelText: 'Project title',
                          ),
                        ),
                        TextField(
                          controller: _mood,
                          decoration: const InputDecoration(labelText: 'Mood'),
                        ),
                        DropdownButtonFormField<DesignType>(
                          value: _type,
                          decoration: const InputDecoration(
                            labelText: 'Design type',
                          ),
                          items: DesignType.values
                              .map(
                                (type) => DropdownMenuItem(
                                  value: type,
                                  child: Text(type.label),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) setState(() => _type = value);
                          },
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _createProject,
                            icon: const Icon(Icons.dashboard_customize_rounded),
                            label: const Text('Create Project'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _baseColor,
                          decoration: const InputDecoration(
                            labelText: 'Base hex color',
                          ),
                        ),
                        DropdownButtonFormField<PaletteType>(
                          value: _paletteType,
                          decoration: const InputDecoration(
                            labelText: 'Palette type',
                          ),
                          items: PaletteType.values
                              .map(
                                (type) => DropdownMenuItem(
                                  value: type,
                                  child: Text(type.label),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null)
                              setState(() => _paletteType = value);
                          },
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _generatePalette,
                            icon: const Icon(Icons.palette_rounded),
                            label: const Text('Generate Palette'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Projects',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                ...projects.map(
                  (project) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: tokens.glowColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.design_services_rounded,
                              color: tokens.glowColor,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  project.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${project.type.label} • ${project.mood}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.black.withValues(alpha: 0.6),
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
                const SizedBox(height: 16),
                const Text(
                  'Palettes',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                ...palettes.map(
                  (palette) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            palette.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: palette.colors
                                .map(
                                  (color) => Chip(
                                    label: Text(
                                      color,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    padding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    labelPadding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 0,
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
