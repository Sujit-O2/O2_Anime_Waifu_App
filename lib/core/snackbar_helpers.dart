import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_themes.dart';

void showSuccessSnackbar(BuildContext context, String message) {
  final theme = Theme.of(context);
  final tokens = context.appTokens;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: tokens.panelElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                gradient: tokens.heroGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.check, color: theme.colorScheme.onPrimary, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: theme.colorScheme.onSurface)),
            ),
          ],
        ),
      ),
    );
}

void showUndoSnackbar(BuildContext context, String message, VoidCallback onUndo) {
  final theme = Theme.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Text(message),
        action: SnackBarAction(
          label: 'Undo',
          textColor: theme.colorScheme.tertiary,
          onPressed: onUndo,
        ),
      ),
    );
}
