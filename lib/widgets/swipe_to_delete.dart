import 'package:flutter/material.dart';

class SwipeToDeleteMixin {
  static Future<void> showDeleteDialog({
    required BuildContext context,
    required VoidCallback onDelete,
    required String itemCount,
  }) async {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Item'),
        content: Text('Delete $itemCount? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              onDelete();
              Navigator.pop(context);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  static Widget buildDismissibleList({
    required List<Widget> items,
    required IndexedWidgetBuilder itemBuilder,
    required Function(int index) onDelete,
  }) {
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        return Dismissible(
          key: Key('item_$index'),
          direction: DismissDirection.endToStart,
          background: Container(
            color: Colors.red,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          onDismissed: (direction) {
            onDelete(index);
          },
          confirmDismiss: (direction) async {
            return true;
          },
          child: itemBuilder(context, index),
        );
      },
    );
  }
}

extension UndoSnackbar on BuildContext {
  void showUndoSnackbar({
    required String message,
    required VoidCallback onUndo,
    Duration duration = const Duration(seconds: 5),
  }) {
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(label: 'UNDO', onPressed: onUndo),
        duration: duration,
      ),
    );
  }
}
