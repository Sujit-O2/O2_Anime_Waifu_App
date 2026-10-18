import 'package:flutter/material.dart';

/// A stylized non-interrupting card widget promoting premium features.
class PremiumUpsellCard extends StatelessWidget {
  /// The title displayed on the card. Defaults to "Unlock Premium".
  final String title;

  /// An optional descriptive subtitle explaining premium benefits.
  final String? description;

  /// The label for the primary action button.
  final String actionLabel;

  /// Callback invoked when the user taps the action button.
  final VoidCallback? onAction;

  /// Optional callback invoked when the user dismisses the card.
  final VoidCallback? onDismiss;

  /// Optional leading icon widget.
  final Widget? icon;

  /// Padding for the card content.
  final EdgeInsetsGeometry padding;

  /// Margin around the card.
  final EdgeInsetsGeometry margin;

  const PremiumUpsellCard({
    super.key,
    this.title = 'Unlock Premium',
    this.description = 'Enjoy unlimited conversations, exclusive personalities, and priority responses.',
    this.actionLabel = 'Upgrade Now',
    this.onAction,
    this.onDismiss,
    this.icon,
    this.padding = const EdgeInsets.all(16.0),
    this.margin = const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 3,
      margin: margin,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.0),
        side: BorderSide(
          color: colorScheme.primary.withValues(alpha: 0.2),
          width: 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colorScheme.primaryContainer.withValues(alpha: 0.4),
              colorScheme.surface,
            ],
          ),
        ),
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                icon ??
                    Container(
                      padding: const EdgeInsets.all(8.0),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.workspace_premium_rounded,
                        color: colorScheme.primary,
                        size: 24.0,
                      ),
                    ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                if (onDismiss != null)
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20.0),
                    tooltip: 'Dismiss',
                    onPressed: onDismiss,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
              ],
            ),
            if (description != null) ...[
              const SizedBox(height: 8.0),
              Text(
                description!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.8),
                ),
              ),
            ],
            const SizedBox(height: 12.0),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.arrow_forward_rounded, size: 18.0),
                label: Text(actionLabel),
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
