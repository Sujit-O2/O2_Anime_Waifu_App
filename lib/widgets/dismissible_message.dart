import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Dismissible Message Widget
/// Wraps a chat message with swipe-to-delete and long-press-to-copy
class DismissibleMessage extends StatelessWidget {
  final ChatMessage message;
  final int index;
  final Widget child;
  final VoidCallback? onDelete;
  final VoidCallback? onRegenerate;

  const DismissibleMessage({
    super.key,
    required this.message,
    required this.index,
    required this.child,
    this.onDelete,
    this.onRegenerate,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key('message_$index'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.transparent, Colors.red.withValues(alpha: 0.7)],
          ),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Delete Message'),
                content: const Text(
                  'Are you sure you want to delete this message?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            ) ??
            false;
      },
      onDismissed: (direction) {
        HapticGate.run(HapticFeedback.mediumImpact);
        onDelete?.call();
      },
      child: GestureDetector(
        onLongPress: () {
          HapticGate.run(HapticFeedback.heavyImpact);
          _showMessageOptions(context);
        },
        child: child,
      ),
    );
  }

  void _showMessageOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Copy Text'),
              onTap: () {
                Clipboard.setData(ClipboardData(text: message.content));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Copied to clipboard')),
                );
              },
            ),
            if (message.role == 'assistant' && onRegenerate != null)
              ListTile(
                leading: const Icon(Icons.refresh),
                title: const Text('Regenerate Response'),
                onTap: () {
                  Navigator.pop(ctx);
                  onRegenerate?.call();
                },
              ),
            if (onDelete != null)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Delete Message'),
                onTap: () {
                  Navigator.pop(ctx);
                  onDelete?.call();
                },
              ),
          ],
        ),
      ),
    );
  }
}
