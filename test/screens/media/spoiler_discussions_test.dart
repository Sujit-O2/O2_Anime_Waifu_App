import 'package:anime_waifu/screens/media/spoiler_discussions_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('findSpoilerKeywords', () {
    test('matches case-insensitively and de-duplicates', () {
      final found = findSpoilerKeywords(
        'The ENDING shocked me, that ending!',
        ['ending', 'ENDING', 'dies'],
      );
      expect(found, ['ending']);
    });

    test('returns empty when nothing matches', () {
      expect(findSpoilerKeywords('Lovely episode', ['dies', 'ending']), isEmpty);
    });

    test('ignores blank keywords', () {
      expect(findSpoilerKeywords('dies', [' ', '']), isEmpty);
    });
  });

  group('shouldBlurPost', () {
    test('tagged spoilers always blur', () {
      const post = DiscussionPost(
        id: '1',
        animeTitle: 'Show',
        body: 'A harmless take',
        isSpoiler: true,
      );
      expect(shouldBlurPost(post: post, keywords: const []), isTrue);
    });

    test('keyword hits blur even without the tag', () {
      const post = DiscussionPost(
        id: '2',
        animeTitle: 'Show',
        body: 'He dies in episode 9',
      );
      expect(shouldBlurPost(post: post, keywords: ['dies']), isTrue);
    });

    test('clean posts do not blur', () {
      const post = DiscussionPost(
        id: '3',
        animeTitle: 'Show',
        body: 'Great animation this week',
      );
      expect(shouldBlurPost(post: post, keywords: ['dies']), isFalse);
    });
  });

  group('keywordsForAnime', () {
    test('merges defaults with per-anime extras, keyed case-insensitively', () {
      final keywords = keywordsForAnime('My Show', {
        'my show': ['secret-name'],
      });
      expect(keywords, containsAll(['dies', 'secret-name']));
    });

    test('unknown anime gets defaults only', () {
      expect(keywordsForAnime('Other', const {}), defaultSpoilerKeywords);
    });
  });

  group('DiscussionPost json round-trip', () {
    test('toJson/fromJson preserves fields', () {
      const original = DiscussionPost(
        id: 'abc',
        animeTitle: 'Show',
        body: 'Take',
        isSpoiler: true,
        author: 'Zero Two',
      );
      final restored = DiscussionPost.fromJson(original.toJson());
      expect(restored.id, 'abc');
      expect(restored.animeTitle, 'Show');
      expect(restored.body, 'Take');
      expect(restored.isSpoiler, isTrue);
      expect(restored.author, 'Zero Two');
    });
  });
}
