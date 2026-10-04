import sys

def modify(filepath):
    with open(filepath, 'r') as f:
        content = f.read()

    # i18n
    content = content.replace("'🎉 Level $_level Complete!'", "'🎉 Level $_level Complete!' /* TODO(i18n) */")
    content = content.replace("'Moves'", "'Moves' /* TODO(i18n) */")
    content = content.replace("'Score'", "'Score' /* TODO(i18n) */")
    content = content.replace("'Bonus'", "'Bonus' /* TODO(i18n) */")
    content = content.replace("'Level ${_level + 1}'", "'Level ${_level + 1}' /* TODO(i18n) */")
    content = content.replace("'Memory Match'", "'Memory Match' /* TODO(i18n) */")
    content = content.replace("'Level $_level • ${_cards.length ~/ 2} Pairs'", "'Level $_level • ${_cards.length ~/ 2} Pairs' /* TODO(i18n) */")

    # types
    content = content.replace("final pairs = ", "final int pairs = ")
    content = content.replace("final emojiSubset = ", "final List<String> emojiSubset = ")
    content = content.replace("final tiles = ", "final List<_CardTile> tiles = ")
    content = content.replace("final first = ", "final _CardTile first = ")
    content = content.replace("final bonus = ", "final int bonus = ")
    content = content.replace("final tokens = ", "final AppDesignTokens tokens = ")
    content = content.replace("final theme = ", "final ThemeData theme = ")
    content = content.replace("final cols = ", "final int cols = ")
    content = content.replace("final card = ", "final _CardTile card = ")
    content = content.replace("final revealed = ", "final bool revealed = ")
    content = content.replace("final isMatched = ", "final bool isMatched = ")
    content = content.replace("final bounce = ", "final double bounce = ")
    content = content.replace("final isNew = ", "final bool isNew = ")

    with open(filepath, 'w') as f:
        f.write(content)

modify('lib/screens/games/memory_match_page.dart')
