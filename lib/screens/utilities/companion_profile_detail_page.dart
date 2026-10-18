import 'package:anime_waifu/models/ai_companion_profile.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/profile/profile_service.dart';
import 'package:anime_waifu/core/providers/companion_profile_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CompanionProfileDetailPage extends StatefulWidget {
  const CompanionProfileDetailPage({
    super.key,
    required this.profile,
    required this.onEdit,
    required this.onActivate,
  });
  final AICompanionProfile profile;
  final VoidCallback onEdit;
  final VoidCallback onActivate;

  @override
  State<CompanionProfileDetailPage> createState() =>
      _CompanionProfileDetailPageState();
}

class _CompanionProfileDetailPageState
    extends State<CompanionProfileDetailPage> {
  List<Map<String, Object?>> _memories = [];
  bool _loadingMemories = true;

  @override
  void initState() {
    super.initState();
    _loadMemories();
  }

  Future<void> _loadMemories() async {
    try {
      final memories = await ProfileService.instance.getMemories(
        widget.profile.id,
      );
      if (mounted)
        setState(() {
          _memories = memories;
          _loadingMemories = false;
        });
    } catch (_) {
      if (mounted) setState(() => _loadingMemories = false);
    }
  }

  Future<void> _addMemory() async {
    final input = TextEditingController();
    var type = 'fact';
    var importance = 5;
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add a companion memory'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: input,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'What should this companion remember?',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Memory type'),
                items: const [
                  DropdownMenuItem(value: 'fact', child: Text('Fact')),
                  DropdownMenuItem(
                    value: 'preference',
                    child: Text('Preference'),
                  ),
                  DropdownMenuItem(value: 'event', child: Text('Event')),
                ],
                onChanged: (v) => setDialogState(() => type = v ?? type),
              ),
              Row(
                children: [
                  const Text('Importance'),
                  Expanded(
                    child: Slider(
                      value: importance.toDouble(),
                      min: 1,
                      max: 10,
                      divisions: 9,
                      onChanged: (v) =>
                          setDialogState(() => importance = v.round()),
                    ),
                  ),
                  Text('$importance'),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, input.text.trim().isNotEmpty),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (save == true && mounted) {
      await ProfileService.instance.addMemory(
        profileId: widget.profile.id,
        type: type,
        content: input.text.trim(),
        importance: importance,
      );
      if (!mounted) return;
      await context.read<CompanionProfileProvider>().refreshMemories(
        widget.profile.id,
      );
      await _loadMemories();
    }
    input.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profiles = context.watch<CompanionProfileProvider>().profiles;
    final profile = profiles.firstWhere(
      (item) => item.id == widget.profile.id,
      orElse: () => widget.profile,
    );
    final daysUntilNextStage = profile.daysUntilNextRelationshipStage;
    final waifu = WaifuProfiles.getById(profile.personaId);
    final accent = profile.theme.color;
    return Scaffold(
      appBar: AppBar(
        title: Text(profile.name),
        actions: [
          IconButton(
            tooltip: 'Edit profile',
            onPressed: widget.onEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addMemory,
        icon: const Icon(Icons.add),
        label: const Text('Add memory'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      waifu.avatar,
                      width: 96,
                      height: 118,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 96,
                        height: 118,
                        color: accent.withValues(alpha: .14),
                        child: Icon(Icons.face, color: accent, size: 40),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.name,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(waifu.name),
                        Text(
                          '${_label(profile.personality.name)} · ${_label(profile.behavior.name)}',
                        ),
                        Text(
                          '${_label(profile.gender.name)} · ${_label(profile.theme.name)}',
                        ),
                        Text(
                          profile.voice == CompanionVoice.appDefault
                              ? 'Voice · app default'
                              : 'Voice · ${_label(profile.voice.name)}',
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: widget.onActivate,
                          icon: const Icon(Icons.chat_bubble_outline),
                          label: const Text('Chat with this companion'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Personality traits',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _TraitRow(
                    label: 'Affection',
                    value: profile.affection,
                    color: accent,
                  ),
                  _TraitRow(
                    label: 'Playfulness',
                    value: profile.playfulness,
                    color: accent,
                  ),
                  _TraitRow(
                    label: 'Jealousy',
                    value: profile.jealousy,
                    color: accent,
                  ),
                  _TraitRow(
                    label: 'Trust',
                    value: profile.trust,
                    color: accent,
                  ),
                  _TraitRow(
                    label: 'Dependency',
                    value: profile.dependency,
                    color: accent,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Profile activity',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Created ${_date(profile.createdAt)}'),
                  Text('Last selected ${_date(profile.lastUsedAt)}'),
                  const SizedBox(height: 12),
                  Text(
                    'Relationship · ${profile.relationshipStage}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${profile.relationshipActiveDays} active chat '
                    '${profile.relationshipActiveDays == 1 ? 'day' : 'days'}',
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Grows through conversations over time. Progress never '
                    'drops if you take a break.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: profile.relationshipStageProgress,
                    semanticsLabel: 'Progress to next relationship stage',
                    color: accent,
                  ),
                  if (daysUntilNextStage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Next stage in $daysUntilNextStage active '
                        '${daysUntilNextStage == 1 ? 'day' : 'days'}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<CompanionMood>(
                    initialValue: profile.companionMood,
                    decoration: const InputDecoration(
                      labelText: 'Companion mood',
                      helperText: 'Sets the tone used in companion replies.',
                    ),
                    items: CompanionMood.values
                        .map(
                          (mood) => DropdownMenuItem(
                            value: mood,
                            child: Text(mood.label),
                          ),
                        )
                        .toList(),
                    onChanged: (mood) async {
                      if (mood != null) {
                        await context
                            .read<CompanionProfileProvider>()
                            .setCompanionMood(mood, profileId: profile.id);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<CompanionRelationshipArc>(
                    initialValue: profile.relationshipArc,
                    decoration: const InputDecoration(
                      labelText: 'Relationship arc',
                      helperText:
                          'Choose how your companion’s familiarity grows. Breaks never reduce progress.',
                    ),
                    items: CompanionRelationshipArc.values
                        .map(
                          (arc) => DropdownMenuItem(
                            value: arc,
                            child: Text(arc.label),
                          ),
                        )
                        .toList(),
                    onChanged: (arc) async {
                      if (arc != null) {
                        await context
                            .read<CompanionProfileProvider>()
                            .setRelationshipArc(arc, profileId: profile.id);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: accent.withValues(alpha: 0.14),
                child: Icon(Icons.insights_rounded, color: accent),
              ),
              title: const Text('Your week together'),
              subtitle: Text(profile.relationshipWeeklyGrowthSummary()),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Memories (${_memories.length})',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                onPressed: _addMemory,
                tooltip: 'Add memory',
                icon: Icon(Icons.add_circle_outline, color: accent),
              ),
            ],
          ),
          if (_loadingMemories)
            const Center(child: CircularProgressIndicator())
          else if (_memories.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No companion-specific memories yet. Add facts, preferences, or events to keep this profile’s context separate.',
                ),
              ),
            )
          else
            for (final memory in _memories)
              Card(
                child: ListTile(
                  leading: Icon(
                    _memoryIcon(memory['memory_type'] as String? ?? 'fact'),
                    color: accent,
                  ),
                  title: Text(memory['content'] as String? ?? ''),
                  subtitle: Text(
                    '${_label(memory['memory_type'] as String? ?? 'fact')} · importance ${memory['importance']}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Delete memory',
                    onPressed: () async {
                      await ProfileService.instance.deleteMemory(
                        memory['id'] as int,
                      );
                      if (!context.mounted) return;
                      await context
                          .read<CompanionProfileProvider>()
                          .refreshMemories(widget.profile.id);
                      await _loadMemories();
                    },
                  ),
                ),
              ),
        ],
      ),
    );
  }

  static String _date(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  static String _label(String value) => value
      .replaceAllMapped(RegExp(r'[A-Z]'), (m) => ' ${m[0]}')
      .replaceFirstMapped(RegExp(r'^[a-z]'), (m) => m[0]!.toUpperCase());
  static IconData _memoryIcon(String type) => switch (type) {
    'preference' => Icons.favorite_outline,
    'event' => Icons.event_outlined,
    _ => Icons.lightbulb_outline,
  };
}

class _TraitRow extends StatelessWidget {
  const _TraitRow({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final int value;
  final Color color;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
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
