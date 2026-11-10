import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:flutter/material.dart';

/// FEAT-GAME-006 — Affection Skill Tree & Perks.
///
/// Tree of unlock nodes tied to [AffectionService] level
/// (`level = points / 100 + 1`). A node is claimable once the user's
/// level reaches its [SkillNode.requiredLevel]; claiming persists the
/// node id, and toggleable perks persist an enabled flag per node.
enum SkillNodeState { locked, claimable, claimed }

class SkillNode {
  const SkillNode({
    required this.id,
    required this.requiredLevel,
    required this.title,
    required this.description,
    this.hasToggle = false,
  });

  final String id;
  final int requiredLevel;
  final String title;
  final String description;

  /// Whether this perk can be switched on/off once claimed.
  final bool hasToggle;
}

class AffectionSkillTree {
  const AffectionSkillTree._();

  static const String claimedKey = 'skill_tree_claimed_v1';
  static String perkKey(String nodeId) => 'skill_tree_perk_${nodeId}_v1';

  static const List<SkillNode> nodes = <SkillNode>[
    SkillNode(
      id: 'voice_tone',
      requiredLevel: 2,
      title: 'Warm Voice Tone',
      description: 'Unlocks a warmer voice tone for spoken replies.',
      hasToggle: true,
    ),
    SkillNode(
      id: 'extra_dialogue',
      requiredLevel: 3,
      title: 'New Dialogue Lines',
      description: 'Unlocks affectionate dialogue lines in chat.',
      hasToggle: true,
    ),
    SkillNode(
      id: 'morning_glance',
      requiredLevel: 4,
      title: 'Morning Glance',
      description: 'Enables the lock-screen companion glance.',
      hasToggle: true,
    ),
    SkillNode(
      id: 'launcher_widget',
      requiredLevel: 5,
      title: 'Launcher Widget Perk',
      description: 'Unlocks the affection launcher widget.',
      hasToggle: true,
    ),
    SkillNode(
      id: 'sticker_pack',
      requiredLevel: 6,
      title: 'Sticker Pack',
      description: 'Unlocks a bonus sticker set.',
    ),
    SkillNode(
      id: 'bedtime_story',
      requiredLevel: 7,
      title: 'Bedtime Stories',
      description: 'Unlocks longer bedtime story sessions.',
      hasToggle: true,
    ),
    SkillNode(
      id: 'priority_replies',
      requiredLevel: 8,
      title: 'Priority Replies',
      description: 'Your messages get priority replies from your waifu.',
      hasToggle: true,
    ),
  ];

  /// Pure state resolution — no persistence access. Unit-testable.
  static SkillNodeState stateFor({
    required SkillNode node,
    required int level,
    required Set<String> claimed,
  }) {
    if (claimed.contains(node.id)) return SkillNodeState.claimed;
    if (level >= node.requiredLevel) return SkillNodeState.claimable;
    return SkillNodeState.locked;
  }

  static Set<String> claimedIds() =>
      (PrefsCache.getStringList(claimedKey) ?? const <String>[]).toSet();

  static Future<void> claim(String nodeId) async {
    final claimed = claimedIds()..add(nodeId);
    await PrefsCache.setStringList(claimedKey, claimed.toList());
  }

  static bool perkEnabled(String nodeId) =>
      PrefsCache.getBool(perkKey(nodeId)) ?? true;

  static Future<void> setPerkEnabled(String nodeId, bool enabled) =>
      PrefsCache.setBool(perkKey(nodeId), enabled);
}

class AffectionSkillTreePage extends StatefulWidget {
  const AffectionSkillTreePage({super.key});

  @override
  State<AffectionSkillTreePage> createState() => _AffectionSkillTreePageState();
}

class _AffectionSkillTreePageState extends State<AffectionSkillTreePage> {
  Set<String> _claimed = AffectionSkillTree.claimedIds();

  @override
  void initState() {
    super.initState();
    AffectionService.instance.addListener(_onAffection);
  }

  @override
  void dispose() {
    AffectionService.instance.removeListener(_onAffection);
    super.dispose();
  }

  void _onAffection() {
    if (mounted) setState(() {});
  }

  Future<void> _claim(SkillNode node) async {
    await AffectionSkillTree.claim(node.id);
    if (!mounted) return;
    setState(() => _claimed = AffectionSkillTree.claimedIds());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${node.title} unlocked!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final affection = AffectionService.instance;
    final level = affection.level;
    return Scaffold(
      appBar: AppBar(title: const Text('Affection Skill Tree')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Level $level · ${affection.points} points · ${affection.levelName}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Reach the required level to claim each perk. '
            'Claimed perks with a switch can be toggled on or off.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          for (final node in AffectionSkillTree.nodes)
            _SkillNodeTile(
              node: node,
              state: AffectionSkillTree.stateFor(
                node: node,
                level: level,
                claimed: _claimed,
              ),
              perkEnabled: AffectionSkillTree.perkEnabled(node.id),
              onClaim: () => _claim(node),
              onToggle: (enabled) async {
                await AffectionSkillTree.setPerkEnabled(node.id, enabled);
                if (mounted) setState(() {});
              },
            ),
        ],
      ),
    );
  }
}

class _SkillNodeTile extends StatelessWidget {
  const _SkillNodeTile({
    required this.node,
    required this.state,
    required this.perkEnabled,
    required this.onClaim,
    required this.onToggle,
  });

  final SkillNode node;
  final SkillNodeState state;
  final bool perkEnabled;
  final VoidCallback onClaim;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final leading = switch (state) {
      SkillNodeState.locked => Icons.lock_outline,
      SkillNodeState.claimable => Icons.lock_open,
      SkillNodeState.claimed => Icons.check_circle,
    };
    return Card(
      child: ListTile(
        leading: Icon(leading),
        title: Text('${node.title} · Lv.${node.requiredLevel}'),
        subtitle: Text(
          state == SkillNodeState.locked
              ? 'Reach level ${node.requiredLevel} to unlock. ${node.description}'
              : node.description,
        ),
        trailing: switch (state) {
          SkillNodeState.locked => null,
          SkillNodeState.claimable => FilledButton(
            onPressed: onClaim,
            child: const Text('Claim'),
          ),
          SkillNodeState.claimed => node.hasToggle
              ? Switch(value: perkEnabled, onChanged: onToggle)
              : const Icon(Icons.check),
        },
      ),
    );
  }
}
