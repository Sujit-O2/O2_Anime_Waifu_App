import 'package:flutter/material.dart';
import 'package:anime_waifu/widgets/launcher/section_header.dart';
import 'package:anime_waifu/widgets/launcher/gradient_chip.dart';

class SuggestionsChips extends StatelessWidget {
  final List<String> suggestions;
  final Function(String)? onSuggestionTap;

  const SuggestionsChips({
    super.key,
    required this.suggestions,
    this.onSuggestionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(label: 'Suggestions'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: suggestions.map((s) {
            return GradientChip(
              label: s,
              onTap: () => onSuggestionTap?.call(s),
            );
          }).toList(),
        ),
      ],
    );
  }
}
