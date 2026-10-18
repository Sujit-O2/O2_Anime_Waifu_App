import 'package:flutter/material.dart';

/// Confirmation dialog for unsaved profile changes (Target Epic PROFILE-002).
class UnsavedChangesDialog extends StatelessWidget {
  const UnsavedChangesDialog({super.key});

  /// Empty show method for Epic PROFILE-002.
  static Future<bool?> show([BuildContext? context]) async {
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

/// Extension providing instance-level show method if called on an instance.
extension UnsavedChangesDialogExtension on UnsavedChangesDialog {
  /// Empty show method for Epic PROFILE-002.
  Future<bool?> show([BuildContext? context]) {
    return UnsavedChangesDialog.show(context);
  }
}
