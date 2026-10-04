import re

with open("lib/models/manga_models.dart", "r") as f:
    code = f.read()

chapter_item_from_json = """  factory ChapterItem.fromJson(Map<String, dynamic> json) {
    final attrs = json['attributes'] as Map? ?? {};
    return ChapterItem(
      id: json['id'].toString(),
      volume: attrs['volume']?.toString(),
      chapter: attrs['chapter']?.toString(),
      title: attrs['title']?.toString(),
      publishedAt: attrs['publishAt']?.toString(),
      pageCount: (attrs['pages'] as int?) ?? 0,
    );
  }"""

code = re.sub(r"  factory ChapterItem\.fromJson.*?  }", chapter_item_from_json, code, flags=re.DOTALL)

with open("lib/models/manga_models.dart", "w") as f:
    f.write(code)
