import 'package:flutter/material.dart';

class ReactionEmojiPicker extends StatelessWidget {
  final Function(String) onSelected;
  final VoidCallback onClose;

  const ReactionEmojiPicker({super.key, required this.onSelected, required this.onClose});

  static const List<String> _emojis = ['❤️', '😘', '😂', '😢', '😠', '👍', '🎉', '✨', '💧', '🔥'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).primaryColor.withValues(alpha: 0.39)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(icon: const Icon(Icons.close, size: 18), onPressed: onClose),
          ..._emojis.map((e) => IconButton(
            icon: Text(e, style: const TextStyle(fontSize: 20)),
            onPressed: () => onSelected(e),
            splashRadius: 20,
          )),
        ],
      ),
    );
  }
}