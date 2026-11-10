import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/o2_haptics.dart';
import 'package:anime_waifu/widgets/premium_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'admin_tool_model.dart';
import 'admin_tool_tile.dart';

class AdminHubPage extends StatefulWidget {
  const AdminHubPage({super.key});

  @override
  State<AdminHubPage> createState() => _AdminHubPageState();
}

// T12: State restoration for selected category + search query.
class _AdminHubPageState extends State<AdminHubPage> with RestorationMixin {
  final RestorableString _selectedCategoryName = RestorableString(
    AdminToolCategory.userManagement.name,
  );
  late final RestorableTextEditingController _searchController;

  AdminToolCategory get _selectedCategoryId =>
      AdminToolCategory.values.firstWhere(
        (e) => e.name == _selectedCategoryName.value,
        orElse: () => AdminToolCategory.userManagement,
      );

  @override
  String? get restorationId => 'admin_hub_page';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_selectedCategoryName, 'selected_category');
    registerForRestoration(_searchController, 'search_query');
  }

  @override
  void initState() {
    super.initState();
    _searchController = RestorableTextEditingController();
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _selectedCategoryName.dispose();
    super.dispose();
  }

  // T2: Error boundary around navigation + actions. T11: confirm sensitive.
  Future<void> _handleToolTap(
    AdminToolModel tool,
    AppLocalizations l10n,
  ) async {
    O2Haptics.tap();
    try {
      if (tool.requiresConfirmation) {
        final confirmed = await PremiumDialogs.showConfirmation(
          context: context,
          title: l10n.adminConfirmTitle(tool.title),
          message: l10n.adminConfirmBody,
          confirmText: l10n.confirm,
          cancelText: l10n.cancel,
          isDestructive: tool.isSensitive,
        );
        if (!mounted || confirmed != true) return;
      }
      if (!mounted) return;
      final page = tool.page;
      final route = tool.route;
      final action = tool.action;
      if (page != null) {
        await Navigator.push(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => page,
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position:
                          Tween<Offset>(
                            begin: const Offset(0.1, 0.0),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutCubic,
                            ),
                          ),
                      child: child,
                    ),
                  );
                },
            transitionDuration: const Duration(milliseconds: 350),
          ),
        );
      } else if (route != null) {
        await Navigator.pushNamed(context, route);
      } else if (action != null) {
        _runToolAction(tool, l10n);
      }
    } catch (e, st) {
      AppLogger.error(
        'AdminHub',
        'Tool navigation failed for ${tool.id}',
        e,
        st,
      );
      if (!mounted) return;
      showErrorSnackbar(context, l10n.errorGeneric);
    }
  }

  void _runToolAction(AdminToolModel tool, AppLocalizations l10n) {
    try {
      final action = tool.action;
      if (action == null) return;
      switch (action) {
        case AdminToolAction.systemHealth:
          showSuccessSnackbar(context, l10n.adminSystemOk);
        case AdminToolAction.backup:
          showSuccessSnackbar(context, l10n.adminBackupInfo);
        case AdminToolAction.systemLogs:
          Navigator.pushNamed(context, AppRouter.appLogs);
      }
    } catch (e, st) {
      AppLogger.error('AdminHub', 'Tool action failed for ${tool.id}', e, st);
      if (!mounted) return;
      showErrorSnackbar(context, l10n.errorGeneric);
    }
  }

  @override
  Widget build(BuildContext context) {
    // T13: Cache colorScheme + tokens once per build; pass down to children.
    final ColorScheme colors = Theme.of(context).colorScheme;
    final AppDesignTokens tokens = context.appTokens;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<AdminCategory> categories = buildAdminCategories(l10n);
    final AdminCategory selectedCategory = categories.firstWhere(
      (c) => c.id == _selectedCategoryId,
      orElse: () => categories.first,
    );
    final String query = _searchController.value.text.trim().toLowerCase();
    final List<AdminToolModel> visibleItems = query.isEmpty
        ? selectedCategory.items
        : selectedCategory.items.where((t) {
            return t.title.toLowerCase().contains(query) ||
                t.subtitle.toLowerCase().contains(query) ||
                selectedCategory.title.toLowerCase().contains(query);
          }).toList();

    return FeaturePageV2(
      title: l10n.adminHubTitle,
      subtitle: l10n.adminHubSubtitle,
      onBack: () => Navigator.pop(context),
      actions: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: colors.primary.withValues(alpha: 0.22)),
          ),
          child: Text(
            l10n.adminToolsCount(visibleItems.length),
            style: GoogleFonts.outfit(
              color: colors.primary,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _AdminHeaderCard(l10n: l10n),
          ),
          // T7: Isolate category strip repaints.
          RepaintBoundary(
            child: SizedBox(
              height: 76,
              // T4: Builder-based lazy list with bounded cache.
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                addRepaintBoundaries: true,
                addAutomaticKeepAlives: false,
                cacheExtent: 200,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final cat = categories[idx];
                  final bool isSelected = cat.id == _selectedCategoryId;
                  // T5: Expose selection state to screen readers.
                  return Semantics(
                    button: true,
                    selected: isSelected,
                    label: cat.title,
                    child: GestureDetector(
                      onTap: () {
                        O2Haptics.tap();
                        setState(
                          () => _selectedCategoryName.value = cat.id.name,
                        );
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          gradient: isSelected
                              ? tokens.glassGradient
                              : LinearGradient(
                                  colors: [tokens.panelElevated, tokens.panel],
                                ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isSelected
                                ? colors.primary.withValues(alpha: 0.4)
                                : tokens.outline,
                            width: isSelected ? 1.5 : 1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: colors.primary.withValues(
                                      alpha: 0.18,
                                    ),
                                    blurRadius: 20,
                                    spreadRadius: -4,
                                  ),
                                ]
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                cat.icon,
                                color: isSelected
                                    ? colors.primary
                                    : tokens.textMuted,
                                size: 20,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              cat.shortLabel,
                              style: GoogleFonts.outfit(
                                color: isSelected
                                    ? colors.primary
                                    : tokens.textMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          // T14: Search filter for admin tools.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: V2SearchBar(
              hintText: l10n.adminSearchHint,
              controller: _searchController.value,
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            // T8: Empty state for categories with no (matching) tools.
            child: visibleItems.isEmpty
                ? EmptyState(
                    icon: query.isEmpty
                        ? Icons.admin_panel_settings_outlined
                        : Icons.search_off_rounded,
                    title: query.isEmpty
                        ? l10n.adminEmptyCategoryTitle
                        : l10n.adminEmptyTitle,
                    subtitle: query.isEmpty
                        ? l10n.adminEmptyCategorySubtitle
                        : l10n.adminEmptySubtitle,
                    buttonText: query.isEmpty ? null : l10n.adminClearSearch,
                    onButtonPressed: query.isEmpty
                        ? null
                        : () {
                            _searchController.value.clear();
                            setState(() {});
                          },
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: visibleItems.length,
                    addRepaintBoundaries: true,
                    addAutomaticKeepAlives: false,
                    cacheExtent: 240,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, idx) => AdminTile(
                      key: ValueKey(visibleItems[idx].id),
                      tool: visibleItems[idx],
                      colors: colors,
                      tokens: tokens,
                      onTap: () => _handleToolTap(visibleItems[idx], l10n),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _AdminHeaderCard extends StatelessWidget {
  const _AdminHeaderCard({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final AppDesignTokens tokens = context.appTokens;
    return GlassCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(18),
      glow: true,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colors.primary.withValues(alpha: 0.30),
                  colors.tertiary.withValues(alpha: 0.12),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.primary.withValues(alpha: 0.28)),
            ),
            child: ExcludeSemantics(
              child: Icon(
                Icons.admin_panel_settings,
                color: colors.primary,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.adminHubTitle,
                  style: GoogleFonts.outfit(
                    color: colors.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.adminHeaderBlurb,
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
