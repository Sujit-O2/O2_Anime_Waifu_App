import re

content = open('lib/screens/media/watch_history_page.dart').read()
replacement_card = """  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Continue watching ${entry.animeTitle}, Episode ${entry.episodeNumber}',
      value: entry.progressText,
      child: Container(
        width: 132,
        margin: const EdgeInsets.only(right: 10),"""

content = content.replace("""  Widget build(BuildContext context) {
    return Container(
      width: 132,
      margin: const EdgeInsets.only(right: 10),""", replacement_card)

# Close Semantics
content = content.replace("""          ),
        ],
      ),
    );
  }
}
class _ContinueCard extends StatelessWidget {""", """          ),
        ],
      ),
      ),
    );
  }
}
class _ContinueCard extends StatelessWidget {""")
# Wait, this regex is prone to error for closing brackets. Let me use a safer approach for the closing bracket.
