import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/core/providers/companion_profile_provider.dart';
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/core/providers/theme_provider.dart';
import 'package:anime_waifu/models/ai_companion_profile.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/screens/utilities/companion_profile_detail_page.dart';
import 'package:anime_waifu/screens/utilities/profile_wizard_screen.dart';
import 'package:anime_waifu/services/waifu_profile_applier.dart';
import 'package:anime_waifu/utils/o2_haptics.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CompanionProfilesPage extends StatelessWidget {
  const CompanionProfilesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CompanionProfileProvider>();
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Companion profiles')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editProfile(context),
        icon: const Icon(Icons.add),
        label: const Text('Create profile'),
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : provider.profiles.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.diversity_3, size: 58, color: colors.primary),
                    const SizedBox(height: 14),
                    Text(
                      'Create your first companion',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Choose a character, personality, and conversation style.',
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: () => _editProfile(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Get started'),
                    ),
                    for (final preset in AICompanionPresets.all)
                      TextButton(
                        onPressed: () => _createPreset(context, preset),
                        child: Text('Quick start · ${preset.name}'),
                      ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                const Text(
                  'Each profile keeps its own chat history and personality settings.',
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final preset in AICompanionPresets.all)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ActionChip(
                            avatar: Icon(
                              Icons.auto_awesome,
                              size: 17,
                              color: preset.theme.color,
                            ),
                            label: Text('Quick start · ${preset.name}'),
                            onPressed: () => _createPreset(context, preset),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final profile in provider.profiles)
                  _ProfileCard(
                    profile: profile,
                    active: profile.id == provider.active?.id,
                    onTap: () => _activate(context, profile),
                    onEdit: () => _editProfile(context, profile),
                    onDetails: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CompanionProfileDetailPage(
                          profile: profile,
                          onActivate: () => _activate(context, profile),
                          onEdit: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ProfileWizardScreen(initialProfile: profile),
                            ),
                          ),
                        ),
                      ),
                    ),
                    onDelete: () => _delete(context, profile),
                  ),
              ],
            ),
    );
  }

  static Future<void> _activate(
    BuildContext context,
    AICompanionProfile profile,
  ) async {
    O2Haptics.tap();
    await context.read<CompanionProfileProvider>().select(profile);
    if (!context.mounted) return;
    context.read<ChatProvider>().setActiveCompanionProfile(profile.id);
    final themeProvider = context.read<ThemeProvider>();
    try {
      await WaifuProfileApplier.apply(context, profile.personaId);
      await themeProvider.setAccentColor(profile.theme.color);
    } catch (_) {
      // Profile activation remains available even if an optional reskin fails.
    }
    if (context.mounted) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRouter.launcherHome,
          (route) => false,
        );
      }
    }
  }

  static Future<void> _delete(
    BuildContext context,
    AICompanionProfile profile,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${profile.name}?'),
        content: const Text(
          'This removes the profile and its profile-specific memories. Existing character chat history remains in its original archive.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      final provider = context.read<CompanionProfileProvider>();
      final wasActive = provider.active?.id == profile.id;
      await provider.delete(profile.id);
      O2Haptics.success();
      if (!context.mounted) return;
      final nextProfile = provider.active;
      context.read<ChatProvider>().setActiveCompanionProfile(nextProfile?.id);
      if (wasActive && nextProfile != null)
        await _activate(context, nextProfile);
    }
  }

  static Future<void> _createPreset(
    BuildContext context,
    CompanionPreset preset,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileWizardScreen(initialPreset: preset),
      ),
    );
  }

  static Future<void> _editProfile(
    BuildContext context, [
    AICompanionProfile? initial,
  ]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileWizardScreen(initialProfile: initial),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.active,
    required this.onTap,
    required this.onEdit,
    required this.onDetails,
    required this.onDelete,
  });
  final AICompanionProfile profile;
  final bool active;
  final VoidCallback onTap, onEdit, onDetails, onDelete;

  @override
  Widget build(BuildContext context) {
    final waifu = WaifuProfiles.getById(profile.personaId);
    final accent = profile.theme.color;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .96, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, scale, child) => Opacity(
        opacity: scale.clamp(0, 1),
        child: Transform.scale(scale: scale, child: child),
      ),
      child: Card(
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: active ? accent : Colors.white12,
            width: active ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(
                    waifu.avatar,
                    width: 74,
                    height: 92,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 74,
                      height: 92,
                      color: accent.withValues(alpha: .16),
                      child: Icon(Icons.face_rounded, color: accent, size: 34),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              profile.name,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (active)
                            Icon(Icons.check_circle, color: accent, size: 19),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${waifu.name} · ${profile.personality.name} · ${profile.behavior.name}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: [
                          IconButton(
                            tooltip: 'Details',
                            visualDensity: VisualDensity.compact,
                            onPressed: onDetails,
                            icon: const Icon(Icons.info_outline, size: 19),
                          ),
                          IconButton(
                            tooltip: 'Edit',
                            visualDensity: VisualDensity.compact,
                            onPressed: onEdit,
                            icon: const Icon(Icons.edit_outlined, size: 19),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            visualDensity: VisualDensity.compact,
                            onPressed: onDelete,
                            icon: const Icon(Icons.delete_outline, size: 19),
                          ),
                        ],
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
}
