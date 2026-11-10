import 'package:flutter/material.dart';

const int kRomanceThreshold = 80;
const int kFriendshipThreshold = 40;

enum DatingEnding {
  romance('romance'),
  friendship('friendship'),
  distant('distant');

  const DatingEnding(this.id);

  final String id;
}

DatingEnding endingForAffection(int affection) {
  if (affection >= kRomanceThreshold) {
    return DatingEnding.romance;
  }
  if (affection >= kFriendshipThreshold) {
    return DatingEnding.friendship;
  }
  return DatingEnding.distant;
}

class DatingSimChoice {
  const DatingSimChoice({
    required this.text,
    required this.affectionDelta,
    this.nextSceneIndex,
    this.outcomeText,
  });

  final String text;
  final int affectionDelta;
  final int? nextSceneIndex;
  final String? outcomeText;
}

class DatingSimScene {
  const DatingSimScene({
    required this.dialogue,
    required this.background,
    this.choices = const [],
  });

  final String dialogue;
  final String background;
  final List<DatingSimChoice> choices;

  bool get isChoice => choices.isNotEmpty;
}

class DatingChapter {
  const DatingChapter({required this.scenes});

  final List<DatingSimScene> scenes;
}

class DatingSimProgress {
  const DatingSimProgress({
    this.chapterIndex = 0,
    this.sceneIndex = 0,
    this.affection = 0,
    this.ending = DatingEnding.distant,
  });

  final int chapterIndex;
  final int sceneIndex;
  final int affection;
  final DatingEnding ending;

  bool get isFinished => chapterIndex >= 3;
}

class DatingCgEntry {
  const DatingCgEntry({
    required this.id,
    required this.asset,
    required this.unlocked,
  });

  final String id;
  final String asset;
  final bool unlocked;
}

List<DatingChapter> buildDatingSimScript() {
  return const [
    DatingChapter(
      scenes: [
        DatingSimScene(
          dialogue: 'A shy smile and a warm hello open the night.',
          background: 'assets/bgs/bg_ch1_01_bg.webp',
          choices: [
            DatingSimChoice(text: 'Ask about their favorite anime', affectionDelta: 18),
            DatingSimChoice(text: 'Compliment their style', affectionDelta: 12),
            DatingSimChoice(text: 'Stay quiet and listen', affectionDelta: -6),
          ],
        ),
        DatingSimScene(
          dialogue: 'You share a laugh over an inside joke.',
          background: 'assets/bgs/bg_ch1_02_bg.webp',
          choices: [
            DatingSimChoice(text: 'Lean in closer', affectionDelta: 16),
            DatingSimChoice(text: 'Give them space', affectionDelta: 6),
            DatingSimChoice(text: 'Let the silence linger', affectionDelta: -10),
          ],
        ),
        DatingSimScene(
          dialogue: 'A gentle hush falls over the café as the music swells.',
          background: 'assets/bgs/bg_ch1_03_bg.webp',
          choices: [
            DatingSimChoice(text: 'Invite them to dinner', affectionDelta: 20),
            DatingSimChoice(text: 'Offer a small dessert', affectionDelta: 10),
            DatingSimChoice(text: 'Turn the moment into a joke', affectionDelta: -8),
          ],
        ),
        DatingSimScene(
          dialogue: 'The evening closes with a soft promise to meet again.',
          background: 'assets/bgs/bg_ch1_04_bg.webp',
        ),
        DatingSimScene(
          dialogue: 'A playful challenge sparks a deeper connection.',
          background: 'assets/bgs/bg_ch1_05_bg.webp',
          choices: [
            DatingSimChoice(text: 'Take the challenge', affectionDelta: 14),
            DatingSimChoice(text: 'Let them win', affectionDelta: 8),
            DatingSimChoice(text: 'Tease them back', affectionDelta: -4),
          ],
        ),
      ],
    ),
    DatingChapter(
      scenes: [
        DatingSimScene(
          dialogue: 'Their eyes light up at your thoughtful question.',
          background: 'assets/bgs/bg_ch2_01_bg.webp',
          choices: [
            DatingSimChoice(text: 'Ask about their dream trip', affectionDelta: 17),
            DatingSimChoice(text: 'Share your favorite childhood memory', affectionDelta: 13),
            DatingSimChoice(text: 'Check your phone instead', affectionDelta: -12),
          ],
        ),
        DatingSimScene(
          dialogue: 'A faint blush appears when you match their rhythm.',
          background: 'assets/bgs/bg_ch2_02_bg.webp',
          choices: [
            DatingSimChoice(text: 'Hold eye contact a little longer', affectionDelta: 16),
            DatingSimChoice(text: 'Laugh and look away', affectionDelta: 5),
            DatingSimChoice(text: 'Pretend not to notice', affectionDelta: -9),
          ],
        ),
        DatingSimScene(
          dialogue: 'The moon rises and your conversation deepens.',
          background: 'assets/bgs/bg_ch2_03_bg.webp',
          choices: [
            DatingSimChoice(text: 'Share your true feelings', affectionDelta: 24),
            DatingSimChoice(text: 'Keep it playful', affectionDelta: 10),
            DatingSimChoice(text: 'Back away from the topic', affectionDelta: -14),
          ],
        ),
        DatingSimScene(
          dialogue: 'A quiet pause settles between you, full of possibility.',
          background: 'assets/bgs/bg_ch2_04_bg.webp',
        ),
        DatingSimScene(
          dialogue: 'The night becomes a memory worth revisiting.',
          background: 'assets/bgs/bg_ch2_05_bg.webp',
          choices: [
            DatingSimChoice(text: 'Plan another date', affectionDelta: 20),
            DatingSimChoice(text: 'Keep the moment simple', affectionDelta: 12),
            DatingSimChoice(text: 'Leave without a promise', affectionDelta: -15),
          ],
        ),
      ],
    ),
    DatingChapter(
      scenes: [
        DatingSimScene(
          dialogue: 'The final chapter begins with a promise of forever.',
          background: 'assets/bgs/bg_ch3_01_bg.webp',
          choices: [
            DatingSimChoice(text: 'Ask them to stay by your side', affectionDelta: 30),
            DatingSimChoice(text: 'Whisper a sweet secret', affectionDelta: 18),
            DatingSimChoice(text: 'Wait for them to decide first', affectionDelta: -16),
          ],
        ),
        DatingSimScene(
          dialogue: 'The world feels smaller and kinder when they smile at you.',
          background: 'assets/bgs/bg_ch3_02_bg.webp',
          choices: [
            DatingSimChoice(text: 'Kiss their hand', affectionDelta: 26),
            DatingSimChoice(text: 'Watch the sunset with them', affectionDelta: 18),
            DatingSimChoice(text: 'Look away and hesitate', affectionDelta: -10),
          ],
        ),
        DatingSimScene(
          dialogue: 'A final choice tells the whole story.',
          background: 'assets/bgs/bg_ch3_03_bg.webp',
          choices: [
            DatingSimChoice(text: 'Confess your feelings fully', affectionDelta: 32),
            DatingSimChoice(text: 'Promise a future together', affectionDelta: 28),
            DatingSimChoice(text: 'Hold hands and stay in the moment', affectionDelta: -6),
          ],
        ),
        DatingSimScene(
          dialogue: 'The stars above seem to answer the night.',
          background: 'assets/bgs/bg_ch3_04_bg.webp',
        ),
        DatingSimScene(
          dialogue: 'Your fate settles into place as the story closes.',
          background: 'assets/bgs/bg_ch3_05_bg.webp',
          choices: [
            DatingSimChoice(text: 'Choose a romantic ending', affectionDelta: 40),
            DatingSimChoice(text: 'Choose a gentle friendship', affectionDelta: 12),
            DatingSimChoice(text: 'Walk away uncertain', affectionDelta: -22),
          ],
        ),
      ],
    ),
  ];
}

class DatingSimEngine {
  DatingSimEngine({List<DatingChapter>? script})
      : script = script ?? buildDatingSimScript();

  final List<DatingChapter> script;

  int get maxAffection => 140;

  DatingSimScene? sceneAt(DatingSimProgress progress) {
    if (progress.chapterIndex >= script.length) return null;
    final chapter = script[progress.chapterIndex];
    if (progress.sceneIndex >= chapter.scenes.length) {
      return null;
    }
    return chapter.scenes[progress.sceneIndex];
  }

  DatingSimProgress advance(DatingSimProgress progress, DatingSimChoice? choice) {
    var chapterIndex = progress.chapterIndex;
    var sceneIndex = progress.sceneIndex;
    var affection = progress.affection;

    if (choice != null) {
      affection += choice.affectionDelta;
    }

    sceneIndex += 1;
    if (sceneIndex >= script[chapterIndex].scenes.length) {
      chapterIndex += 1;
      sceneIndex = 0;
    }

    if (chapterIndex >= script.length) {
      final ending = endingForAffection(affection);
      return DatingSimProgress(
        chapterIndex: chapterIndex,
        sceneIndex: sceneIndex,
        affection: affection,
        ending: ending,
      );
    }

    final ending = endingForAffection(affection);
    return DatingSimProgress(
      chapterIndex: chapterIndex,
      sceneIndex: sceneIndex,
      affection: affection,
      ending: ending,
    );
  }
}

List<DatingCgEntry> buildCgGallery({
  Set<String> unlockedEndingIds = const {},
  int reachedChapter = 0,
}) {
  final entries = <DatingCgEntry>[];
  for (var i = 0; i < 3; i++) {
    entries.add(
      DatingCgEntry(
        id: 'chapter_$i',
        asset: 'assets/cg/chapter_${i}_bg.webp',
        unlocked: i <= reachedChapter,
      ),
    );
  }

  for (final ending in DatingEnding.values) {
    entries.add(
      DatingCgEntry(
        id: 'ending_${ending.id}',
        asset: 'assets/cg/ending_${ending.id}_bg.webp',
        unlocked: unlockedEndingIds.contains(ending.id),
      ),
    );
  }

  return entries;
}

class DatingSimPage extends StatelessWidget {
  const DatingSimPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scenes = <String>[
      'Ask about their favorite anime and share your own picks.',
      'Compliment their style and tell them they look radiant today.',
      'Invite them to a cozy date night with tea and a late-night show.',
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Dating Sim')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: scenes.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final line = scenes[index];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Text('${index + 1}'),
              ),
              title: Text(line),
            ),
          );
        },
      ),
    );
  }
}
