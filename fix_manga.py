import re

with open("lib/models/manga_models.dart", "r") as f:
    code = f.read()

manga_item_from_json = """  factory MangaItem.fromJson(Map<String, dynamic> json) {
    final attrs = json['attributes'] as Map? ?? {};
    final titleMap = attrs['title'] as Map? ?? {};
    final title = (titleMap['en'] ?? titleMap.values.firstOrNull ?? '').toString();

    final descMap = attrs['description'] as Map? ?? {};
    final description = (descMap['en'] ?? descMap.values.firstOrNull ?? '').toString();

    final rels = json['relationships'] as List? ?? [];
    String? coverFileName;
    for (final r in rels) {
      if (r is Map) {
        if (r['type'] == 'cover_art') {
          final coverAttrs = r['attributes'] as Map?;
          coverFileName = coverAttrs?['fileName']?.toString();
          break;
        }
      }
    }

    final tagList = (attrs['tags'] as List? ?? []).map((t) {
      if (t is Map) {
        final tAttrs = t['attributes'] as Map? ?? {};
        final nameMap = tAttrs['name'] as Map? ?? {};
        return (nameMap['en'] ?? '').toString();
      }
      return '';
    }).where((t) => t.isNotEmpty).toList();

    final langs = (attrs['availableTranslatedLanguages'] as List? ?? []).map((e) => e.toString()).toList();

    return MangaItem(
      id: json['id'].toString(),
      title: title,
      description: description,
      status: attrs['status']?.toString() ?? 'unknown',
      contentRating: attrs['contentRating']?.toString() ?? 'safe',
      year: attrs['year'] as int?,
      coverFileName: coverFileName,
      tags: List<String>.unmodifiable(tagList),
      availableLanguages: List<String>.unmodifiable(langs),
    );
  }"""

code = re.sub(r"  factory MangaItem\.fromJson.*?  }", manga_item_from_json, code, flags=re.DOTALL)

tag_item_from_json = """  factory TagItem.fromJson(Map<String, dynamic> json) {
    final attrs = json['attributes'] as Map? ?? {};
    final nameMap = attrs['name'] as Map? ?? {};
    return TagItem(
      id: json['id'].toString(),
      name: (nameMap['en'] ?? '').toString(),
      group: attrs['group']?.toString() ?? '',
    );
  }"""

code = re.sub(r"  factory TagItem\.fromJson.*?  }", tag_item_from_json, code, flags=re.DOTALL)

with open("lib/models/manga_models.dart", "w") as f:
    f.write(code)
