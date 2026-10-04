import 'package:flutter/material.dart';

import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';

import 'admin_panel_page.dart';
import 'discord_integration_panel_page.dart';

/// T6: ID-based category selection instead of raw list indexing.
enum AdminToolCategory { userManagement, integrations, system }

/// Actions that run in-place callbacks instead of navigating.
enum AdminToolAction { systemHealth, backup, systemLogs }

/// T3: Strongly typed model replacing hardcoded string-keyed maps.
/// Routes always reference [AppRouter] constants, never raw strings.
class AdminToolModel {
  const AdminToolModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.route,
    this.page,
    this.action,
    this.isSensitive = false,
    this.requiresConfirmation = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final String? route;
  final Widget? page;
  final AdminToolAction? action;
  final bool isSensitive;
  final bool requiresConfirmation;
}

class AdminCategory {
  const AdminCategory({
    required this.id,
    required this.title,
    required this.shortLabel,
    required this.icon,
    required this.items,
  });

  final AdminToolCategory id;
  final String title;
  final String shortLabel;
  final IconData icon;
  final List<AdminToolModel> items;
}

/// Catalog builder — titles/subtitles are re-localized per build, but the
/// widget instances and icons stay constant so the list is cheap to rebuild.
List<AdminCategory> buildAdminCategories(AppLocalizations l10n) {
  return [
    AdminCategory(
      id: AdminToolCategory.userManagement,
      title: l10n.adminCategoryUserManagement,
      shortLabel: l10n.adminCategoryUsersShort,
      icon: Icons.people_rounded,
      items: [
        AdminToolModel(
          id: 'admin-dashboard',
          title: l10n.adminToolDashboardTitle,
          subtitle: l10n.adminToolDashboardSubtitle,
          icon: Icons.admin_panel_settings_rounded,
          page: const AdminPanelPage(),
        ),
      ],
    ),
    AdminCategory(
      id: AdminToolCategory.integrations,
      title: l10n.adminCategoryIntegrations,
      shortLabel: l10n.adminCategoryIntegrationsShort,
      icon: Icons.webhook_rounded,
      items: [
        AdminToolModel(
          id: 'discord-webhooks',
          title: l10n.adminToolDiscordTitle,
          subtitle: l10n.adminToolDiscordSubtitle,
          icon: Icons.webhook_rounded,
          page: const DiscordIntegrationPanelPage(),
        ),
      ],
    ),
    AdminCategory(
      id: AdminToolCategory.system,
      title: l10n.adminCategorySystem,
      shortLabel: l10n.adminCategorySystemShort,
      icon: Icons.settings_rounded,
      items: [
        AdminToolModel(
          id: 'system-health',
          title: l10n.adminToolSystemHealthTitle,
          subtitle: l10n.adminToolSystemHealthSubtitle,
          icon: Icons.health_and_safety_rounded,
          action: AdminToolAction.systemHealth,
          isSensitive: true,
          requiresConfirmation: true,
        ),
        AdminToolModel(
          id: 'backup-restore',
          title: l10n.adminToolBackupTitle,
          subtitle: l10n.adminToolBackupSubtitle,
          icon: Icons.backup_rounded,
          action: AdminToolAction.backup,
          isSensitive: true,
          requiresConfirmation: true,
        ),
        AdminToolModel(
          id: 'system-logs',
          title: l10n.adminToolSystemLogsTitle,
          subtitle: l10n.adminToolSystemLogsSubtitle,
          icon: Icons.terminal_rounded,
          route: AppRouter.appLogs,
          action: AdminToolAction.systemLogs,
        ),
      ],
    ),
  ];
}
