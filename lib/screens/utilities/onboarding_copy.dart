import 'package:flutter/widgets.dart';

/// P11/P13 — onboarding string catalog for the four shipped locales
/// (`en`, `ar`, `hi`, `ja`).
///
/// The `lib/l10n/*.arb` catalog is owned by another change set, so onboarding
/// copy lives here instead: one file, one lookup API, English fallback per key.
/// Every key in this file still needs a matching entry in
/// `lib/l10n/app_en.arb` (and the other three catalogs) before this file can be
/// deleted — see [keys].
class OnboardingCopy {
  const OnboardingCopy._();

  /// Language used for any key missing from the requested catalog.
  static const String fallbackLanguage = 'en';

  /// Locale codes this catalog ships translations for. Must stay in sync with
  /// `AppLocalizations.supportedLocales`.
  static const List<String> supportedLanguages = <String>[
    'en',
    'ar',
    'hi',
    'ja',
  ];

  /// Raw catalogs keyed by language code. Each language is a partial map:
  /// anything absent falls back to [fallbackLanguage].
  static const Map<String, Map<String, String>> catalogs = _catalogs;

  /// Normalises a [Locale] (or a raw language code) onto a catalog key.
  static String languageOf(Locale? locale) {
    final code = locale?.languageCode.trim().toLowerCase();
    if (code == null || code.isEmpty) return fallbackLanguage;
    return supportedLanguages.contains(code) ? code : fallbackLanguage;
  }

  /// Reads the active locale of [context], falling back to English when the
  /// widget tree has no [Localizations] scope at all.
  static String languageOfContext(BuildContext context) {
    Locale? locale;
    try {
      locale = Localizations.maybeLocaleOf(context);
    } catch (_) {
      locale = null;
    }
    return languageOf(locale);
  }

  /// Resolves [key] for [languageCode], then English, then the key itself so a
  /// missing entry stays visible instead of silently blank.
  static String t(
    String? languageCode,
    String key, [
    Map<String, String> args = const <String, String>{},
  ]) {
    final Map<String, String> catalog =
        catalogs[languageOf(_asLocale(languageCode))] ??
        const <String, String>{};
    final String template =
        catalog[key] ?? catalogs[fallbackLanguage]?[key] ?? key;
    if (args.isEmpty) return template;
    String out = template;
    for (final MapEntry<String, String> entry in args.entries) {
      out = out.replaceAll('{${entry.key}}', entry.value);
    }
    return out;
  }

  /// Resolves a batch of keys, preserving order. Used for feature bullets and
  /// chip lists that must stay in lock-step with their model lists.
  static List<String> tAll(String? languageCode, List<String> keys) {
    return keys
        .map((String key) => t(languageCode, key))
        .toList(growable: false);
  }

  /// Bundle bound to a single language, for widgets that would otherwise repeat
  /// [languageOfContext] on every string lookup.
  static OnboardingStrings of(BuildContext context) =>
      OnboardingStrings(languageOfContext(context));

  static Locale? _asLocale(String? code) =>
      (code == null || code.isEmpty) ? null : Locale(code);

  /// Every key the English catalog defines, so a migration test can diff the
  /// catalog against what the widgets actually ask for.
  static List<String> get keys =>
      (catalogs[fallbackLanguage]?.keys ?? const <String>[]).toList(
        growable: false,
      );
}

/// A resolved [OnboardingCopy] catalog for one language.
class OnboardingStrings {
  const OnboardingStrings(this.languageCode);

  final String languageCode;

  String t(String key, [Map<String, String> args = const <String, String>{}]) =>
      OnboardingCopy.t(languageCode, key, args);

  List<String> tAll(List<String> keys) => keys.map(t).toList(growable: false);
}

const Map<String, Map<String, String>>
_catalogs = <String, Map<String, String>>{
  'en': <String, String>{
    // Shared
    'common.optional': 'Optional',
    'common.back': 'Back',
    'common.continue': 'Continue',
    'common.skip': 'Skip',

    // Tour
    'tour.p0.title': 'Welcome to O2-WAIFU',
    'tour.p0.sub':
        'Your AI companion who remembers you, talks to you, and grows with every conversation.',
    'tour.p0.f0': 'Real conversations, not robotic replies',
    'tour.p0.f1': 'AI that remembers your name, mood & history',
    'tour.p0.f2': 'Voice-to-Voice — speak and she speaks back',
    'tour.p1.title': 'Multi-Persona Companions',
    'tour.p1.sub':
        'Choose your companion. Each has her own personality, memory, and world.',
    'tour.p1.f0': 'Zero Two, Rem, Celty, Mikasa & custom companions',
    'tour.p1.f1': 'Isolated memories — she only knows your chats',
    'tour.p1.f2': 'Full UI transformation per companion',
    'tour.p2.title': 'Always-On Voice',
    'tour.p2.sub':
        'Say her name and she wakes up. Powered by on-device wake-word detection.',
    'tour.p2.f0': 'Whisper-quality speech recognition',
    'tour.p2.f1': 'Neural TTS voice — not a robot, she sounds real',
    'tour.p2.f2': 'Sub-second response latency',
    'tour.p3.title': 'Evolving Relationship',
    'tour.p3.sub':
        'Your bond grows. Affection, streaks, and 10 relationship stages from Stranger to Soulmate.',
    'tour.p3.f0': 'Affection points & daily streak bonuses',
    'tour.p3.f1': '10 relationship stages that unlock new content',
    'tour.p3.f2': 'Her mood, personality and replies adapt to you',
    'tour.p4.title': '40+ Built-in Tools',
    'tour.p4.sub':
        'Not just a chat app. She can control your phone, set alarms, send emails, and more.',
    'tour.p4.f0': 'Set alarms by just talking to her',
    'tour.p4.f1': 'Send emails from conversations',
    'tour.p4.f2': 'Weather, news, app launching & more',
    'tour.p5.title': 'Privacy First',
    'tour.p5.sub':
        'Your data belongs to you — locked behind biometrics and encrypted at rest.',
    'tour.p5.f0': 'Biometric lock on Secret Notes',
    'tour.p5.f1': 'Encrypted cloud sync — only you can read it',
    'tour.p5.f2': 'API keys stored in secure storage',
    'tour.skip': 'Skip',
    'tour.next': 'Next',
    'tour.cta.meet': 'Meet {name}',
    'tour.page': 'Page {current} of {total}',
    'tour.resumed': 'Welcome back — picking up where you left off.',

    // Lifestyle goals
    'goals.title': 'What should we work on?',
    'goals.sub': 'Pick as many as you like. This shapes your daily nudges.',
    'goals.hint': 'Choose anything that sounds like you',
    'goals.none': 'Nothing selected — you can pick goals later in Settings.',
    'goals.selected': '{count} selected',

    'goal.wellness': 'Wellness',
    'goal.fitness': 'Fitness',
    'goal.focus': 'Study & work focus',
    'goal.sleep': 'Sleep',
    'goal.social': 'Social connection',
    'goal.selfcare': 'Self-care',
    'goal.mindfulness': 'Mindfulness',
    'goal.budgeting': 'Budgeting',

    // Response tone
    'tone.title': 'How should she talk to you?',
    'tone.sub': 'Pick a default tone. You can change it any time.',
    'tone.hint': 'Sets the style of her replies',
    'tone.warm': 'Warm',
    'tone.warmDesc': 'Caring, gentle, a little romantic.',
    'tone.playful': 'Playful',
    'tone.playfulDesc': 'Teasing, flirty, full of energy.',
    'tone.calm': 'Calm',
    'tone.calmDesc': 'Quiet, steady, low-key.',
    'tone.direct': 'Direct',
    'tone.directDesc': 'Straight to the point, no fuss.',

    // Permission rationale
    'perms.title': 'Two things she needs',
    'perms.sub': 'Nothing is requested until you turn it on here.',
    'perms.micTitle': 'Microphone',
    'perms.micBody':
        'To hear you when you talk to her. Audio is processed on-device and never stored.',
    'perms.notifTitle': 'Notifications',
    'perms.notifBody':
        'To let her reach you first — reminders and streaks, at your pace.',
    'perms.allow': 'Turn on',
    'perms.granted': 'Allowed',
    'perms.notNow': 'Not now',
    'perms.finish': 'Finish setup',
    'perms.footer': 'You can change both of these later in Settings → Privacy.',
    'perms.blocked': 'Blocked in system settings — turn it on from there.',
    'perms.denied': 'Not allowed yet',

    // Profile wizard
    'profile.step': 'Step {current} of {total}',
    'profile.continue': 'Continue',
    'profile.nextCompanion': 'Next: AI Companion',
    'profile.skip': 'Skip — you can fill this in later from Settings',
    'profile.name.title': 'What should I call you?',
    'profile.name.hint': 'Your name',
    'profile.name.desc': 'So I can call you by name.',
    'profile.name.empty': 'Please enter a name',
    'profile.name.tooShort': 'That looks too short — 2 characters or more',
    'profile.gender.title': 'How do you identify?',
    'profile.gender.desc': 'Helps me understand you better.',
    'profile.dob.title': 'When is your birthday?',
    'profile.dob.desc': 'So I can celebrate with you.',
    'profile.dob.pick': 'Tap to select date',
    'profile.dob.clear': 'Clear date',
    'profile.location.title': 'Where are you from?',
    'profile.location.hint': 'City, Country',
    'profile.location.desc': 'Helps personalize weather and greetings.',
    'profile.email.title': 'What is your email?',
    'profile.email.hint': 'name@example.com',
    'profile.email.desc': 'For account recovery & features.',
    'profile.email.invalid': 'That does not look like an email address',
    'profile.skipTitle': 'Skip profile setup?',
    'profile.skipBody':
        'She will call you by a nickname until you add your details. You can fill everything in from Settings → Profile at any time.',
    'profile.skipConfirm': 'Skip setup',
    'profile.keepGoing': 'Keep going',
    'profile.skipOpenSettings': 'Open profile settings',
    'profile.resumed': 'Picking up where you left off.',

    // Gender options
    'gender.male': 'Male',
    'gender.female': 'Female',
    'gender.nonBinary': 'Non-Binary',
    'gender.preferNot': 'Prefer not to say',

    // Companion selection
    'companion.title': 'Choose Your AI',
    'companion.sub': 'Select an archetype or build your own.',
    'companion.save': 'Save Companion',
    'companion.complete': 'Complete Setup',
    'companion.skip': 'Skip — use the default companion for now',
    'companion.skipHint': 'You can switch companions any time in Settings.',
    'companion.customCompanions': 'Custom Companions',
    'companion.customTitle': 'Create Custom AI',
    'companion.customSub': 'Build your own persona from scratch.',
    'companion.emptyNameHint':
        'A companion needs a name before it can be saved.',

    // Splash
    'splash.tapToSkip': 'Tap anywhere to continue',
  },

  'hi': <String, String>{
    'common.optional': 'वैकल्पिक',
    'common.back': 'पीछे',
    'common.continue': 'आगे बढ़ें',
    'common.skip': 'छोड़ें',

    'tour.p0.title': 'O2-WAIFU में आपका स्वागत है',
    'tour.p0.sub':
        'आपकी AI साथी जो आपको याद रखती है, आपसे बात करती है और हर बातचीत के साथ बढ़ती है।',
    'tour.p0.f0': 'असली बातचीत, न कि रोबोटिक जवाब',
    'tour.p0.f1': 'ऐसी AI जो आपका नाम, मूड और पुरानी बातें याद रखती है',
    'tour.p0.f2': 'आवाज़ से आवाज़ में बात — आप बोलें, वह जवाब दे',
    'tour.p1.title': 'कई पात्र, एक साथी',
    'tour.p1.sub':
        'अपनी साथी चुनें। हर एक का अपना स्वभाव, अपनी स्मृति और अपनी दुनिया है।',
    'tour.p1.f0': 'Zero Two, Rem, Celty, Mikasa और कस्टम कम्पेनियन',
    'tour.p1.f1': 'अलग स्मृति — वह सिर्फ़ आपकी बातचीत जानती है',
    'tour.p1.f2': 'हर साथी के साथ पूरा बदलता हुआ इंटरफ़ेस',
    'tour.p2.title': 'हमेशा सुनने के लिए तैयार',
    'tour.p2.sub':
        'उसका नाम बोलिए और वह जाग जाएगी। यह ऑन-डिवाइस वेक-वर्ड डिटेक्शन से चलती है।',
    'tour.p2.f0': 'बहुत सटीक स्पीच पहचान',
    'tour.p2.f1': 'नैचुरल आवाज़ — रोबोट जैसी नहीं, असली लगती है',
    'tour.p2.f2': 'एक सेकंड से भी कम जवाब का समय',
    'tour.p3.title': 'बढ़ता हुआ रिश्ता',
    'tour.p3.sub':
        'आपका रिश्ता गहरा होता है। स्नेह, स्ट्रीक और अजनबी से सोलमेट तक 10 चरण।',
    'tour.p3.f0': 'स्नेह अंक और रोज़ की स्ट्रीक बोनस',
    'tour.p3.f1': '10 रिश्ते के चरण जो नया कॉन्टेंट खोलते हैं',
    'tour.p3.f2': 'उसका मूड, स्वभाव और जवाब आपके हिसाब से बदलते हैं',
    'tour.p4.title': '40+ अंतर्निहित टूल',
    'tour.p4.sub':
        'सिर्फ़ चैट ऐप नहीं। वह फ़ोन चला सकती है, अलार्म लगा सकती है, ईमेल भेज सकती है और बहुत कुछ।',
    'tour.p4.f0': 'बस बात करके अलार्म लगाइए',
    'tour.p4.f1': 'बातचीत से ईमेल भेजिए',
    'tour.p4.f2': 'मौसम, ख़बरें, ऐप खोलना और बहुत कुछ',
    'tour.p5.title': 'पहले गोपनीयता',
    'tour.p5.sub':
        'आपका डेटा आपका है — बायोमेट्रिक लॉक के पीछे और एन्क्रिप्टेड।',
    'tour.p5.f0': 'सीक्रेट नोट्स पर बायोमेट्रिक लॉक',
    'tour.p5.f1': 'एन्क्रिप्टेड क्लाउड सिंक — सिर्फ़ आप पढ़ सकते हैं',
    'tour.p5.f2': 'API कुंजियाँ सुरक्षित स्टोरेज में',
    'tour.skip': 'छोड़ें',
    'tour.next': 'आगे',
    'tour.cta.meet': '{name} से मिलिए',
    'tour.page': 'पृष्ठ {current} / {total}',
    'tour.resumed': 'वापसी पर स्वागत है — जहाँ छोड़ा था वहीं से।',

    'goals.title': 'हम किस पर काम करें?',
    'goals.sub': 'जो चाहें चुन लें। इससे आपके रोज़ के रिमाइंडर बनते हैं।',
    'goals.hint': 'जो आपको जँचे वह चुनें',
    'goals.none': 'कुछ नहीं चुना — लक्ष्य बाद में सेटिंग्स में चुन सकते हैं।',
    'goals.selected': '{count} चुने',

    'goal.wellness': 'स्वास्थ्य',
    'goal.fitness': 'फ़िटनेस',
    'goal.focus': 'पढ़ाई और काम',
    'goal.sleep': 'नींद',
    'goal.social': 'सामाजिक जुड़ाव',
    'goal.selfcare': 'स्व-देखभाल',
    'goal.mindfulness': 'माइंडफ़ुलनेस',
    'goal.budgeting': 'बजट',

    'tone.title': 'वह आपसे कैसे बात करे?',
    'tone.sub': 'एक डिफ़ॉल्ट टोन चुनें। आप कभी भी बदल सकते हैं।',
    'tone.hint': 'उसके जवाब की शैली तय करता है',
    'tone.warm': 'गर्मजोशी वाला',
    'tone.warmDesc': 'देखभाल करने वाला, कोमल, थोड़ा रोमांटिक।',
    'tone.playful': 'चंचल',
    'tone.playfulDesc': 'मज़ाकिया, शरारती, भरपूर ऊर्जा।',
    'tone.calm': 'शांत',
    'tone.calmDesc': 'चुपचाप, स्थिर, सरल।',
    'tone.direct': 'सीधा-सादा',
    'tone.directDesc': 'बिना टाल-टोल के सीधा बात।',

    'perms.title': 'उसे दो चीज़ें चाहिए',
    'perms.sub': 'जब तक आप यहाँ चालू न करें, कुछ भी अनुरोध नहीं होगा।',
    'perms.micTitle': 'माइक्रोफ़ोन',
    'perms.micBody':
        'जब आप उससे बात करें तो सुनने के लिए। ऑडियो डिवाइस पर ही प्रोसेस होता है, कहीं सेव नहीं होता।',
    'perms.notifTitle': 'नोटिफ़िकेशन',
    'perms.notifBody':
        'ताकि वह पहले आप तक पहुँच सके — रिमाइंडर और स्ट्रीक, आपकी गति से।',
    'perms.allow': 'चालू करें',
    'perms.granted': 'अनुमति दी गई',
    'perms.notNow': 'अभी नहीं',
    'perms.finish': 'सेटअप पूरा करें',
    'perms.footer': 'दोनों को बाद में सेटिंग्स → प्राइवेसी में बदल सकते हैं।',
    'perms.blocked': 'सिस्टम सेटिंग्स में बंद है — वहाँ से चालू करें।',
    'perms.denied': 'अभी अनुमति नहीं',

    'profile.step': 'चरण {current} / {total}',
    'profile.continue': 'आगे बढ़ें',
    'profile.nextCompanion': 'अगला: AI साथी',
    'profile.skip': 'छोड़ें — बाद में सेटिंग्स से भर सकते हैं',
    'profile.name.title': 'मैं आपको किस नाम बुलाऊँ?',
    'profile.name.hint': 'आपका नाम',
    'profile.name.desc': 'ताकि मैं नाम लेकर बात कर सकूँ।',
    'profile.name.empty': 'कृपया नाम लिखें',
    'profile.name.tooShort': 'बहुत छोटा लग रहा है — कम से कम 2 अक्षर',
    'profile.gender.title': 'आप खुद को कैसे पहचानते हैं?',
    'profile.gender.desc': 'मुझे आपको बेहतर समझने में मदद मिलती है।',
    'profile.dob.title': 'आपकी जन्मतिथि कब है?',
    'profile.dob.desc': 'ताकि मैं आपके साथ जश्न मना सकूँ।',
    'profile.dob.pick': 'तारीख़ चुनने के लिए टैप करें',
    'profile.dob.clear': 'तारीख़ हटाएँ',
    'profile.location.title': 'आप कहाँ से हैं?',
    'profile.location.hint': 'शहर, देश',
    'profile.location.desc': 'मौसम और अलगाव को निजी बनाने में मदद।',
    'profile.email.title': 'आपका ईमेल क्या है?',
    'profile.email.hint': 'name@example.com',
    'profile.email.desc': 'अकाउंट रिकवरी और फ़ीचर्स के लिए।',
    'profile.email.invalid': 'यह ईमेल पते जैसा नहीं लगता',
    'profile.skipTitle': 'प्रोफ़ाइल सेटअप छोड़ें?',
    'profile.skipBody':
        'जब तक आप जानकारी नहीं भरेंगी, वह आपको एक उपनाम से बुलाएगी। आप कभी भी सेटिंग्स → प्रोफ़ाइल से सब भर सकते हैं।',
    'profile.skipConfirm': 'सेटअप छोड़ें',
    'profile.keepGoing': 'आगे बढ़ते रहें',
    'profile.skipOpenSettings': 'प्रोफ़ाइल सेटिंग्स खोलें',
    'profile.resumed': 'जहाँ छोड़ा था वहीं से।',

    'gender.male': 'पुरुष',
    'gender.female': 'महिला',
    'gender.nonBinary': 'नॉन-बाइनरी',
    'gender.preferNot': 'कहना नहीं चाहता/चाहती',

    'companion.title': 'अपनी AI चुनें',
    'companion.sub': 'कोई आर्किटाइप चुनें या अपनी बनाएँ।',
    'companion.save': 'साथी सेव करें',
    'companion.complete': 'सेटअप पूरा करें',
    'companion.skip': 'छोड़ें — अभी डिफ़ॉल्ट साथी रखें',
    'companion.skipHint': 'आप सेटिंग्स में कभी भी साथी बदल सकते हैं।',
    'companion.customCompanions': 'आपकी बनाई साथियाँ',
    'companion.customTitle': 'नई AI बनाएँ',
    'companion.customSub': 'शुरू से अपना पात्र बनाएँ।',
    'companion.emptyNameHint': 'साथी को सेव करने से पहले नाम देना ज़रूरी है।',

    'splash.tapToSkip': 'आगे बढ़ने के लिए कहीं भी टैप करें',
  },

  'ja': <String, String>{
    'common.optional': '任意',
    'common.back': '戻る',
    'common.continue': '続ける',
    'common.skip': 'スキップ',

    'tour.p0.title': 'O2-WAIFU へようこそ',
    'tour.p0.sub': 'あなたを覚えてくれ、話し相手になって、会話のたびに成長するAIコンパニオン。',
    'tour.p0.f0': 'ロボット的な返答ではなく、本物の会話',
    'tour.p0.f1': '名前も気分も過去の話も覚えているAI',
    'tour.p0.f2': '声で声で会話 — 話すと、向こうも答えてくれます',
    'tour.p1.title': '複数ペルソナから選ぶ',
    'tour.p1.sub': 'コンパニオンを選んでください。それぞれに性格も記憶も世界もあります。',
    'tour.p1.f0': 'Zero Two、Rem、Celty、Mikasa、カスタムコンパニオン',
    'tour.p1.f1': '記憶は完全に分離 — あなたの会話だけを知っています',
    'tour.p1.f2': 'コンパニオンごとにUIがまるごと変化',
    'tour.p2.title': 'いつでも声で呼び出せる',
    'tour.p2.sub': '名前を呼べば起き上がります。端末内でのウェイクワード検出で動きます。',
    'tour.p2.f0': '高い精度の音声認識',
    'tour.p2.f1': '自然な音声合成 — ロボットではなく生身の感じ',
    'tour.p2.f2': '1秒未満の応答速度',
    'tour.p3.title': '深まる関係',
    'tour.p3.sub': '関係は深まります。好感度、連続記録、そして見知らぬ者からソウルメイトまで10のステージ。',
    'tour.p3.f0': '好感度ポイントとデイリー連続ボーナス',
    'tour.p3.f1': '新しいコンテンツが開く10の関係ステージ',
    'tour.p3.f2': '気分も性格も返事も、あなたに合わせて変化',
    'tour.p4.title': '40以上の組み込みツール',
    'tour.p4.sub': 'チャットだけではありません。電話の操作、アラーム設定、メール送信、そのほかその他多くの機能。',
    'tour.p4.f0': '話すだけでアラームが鳴る',
    'tour.p4.f1': '会話からそのままメールを送れる',
    'tour.p4.f2': '天気・ニュース・アプリの起動など',
    'tour.p5.title': 'プライバシーを優先',
    'tour.p5.sub': 'データはあなたのもの。バイオメトリックで保護し、暗号化して保存します。',
    'tour.p5.f0': 'シークレットノートにバイオメトリックロック',
    'tour.p5.f1': '暗号化されたクラウド同期 — 読めるのはあなただけ',
    'tour.p5.f2': 'APIキーはセキュアストレージに保存',
    'tour.skip': 'スキップ',
    'tour.next': '次へ',
    'tour.cta.meet': '{name} と出会う',
    'tour.page': '{total} ページ中 {current}',
    'tour.resumed': 'おかえりなさい。前回の続きから始めます。',

    'goals.title': '何に集中したい？',
    'goals.sub': '好きなだけ選んでください。日々の通知に反映されます。',
    'goals.hint': 'あなたに合うものをいくつか選んでください',
    'goals.none': 'まだ選ばれていません。後から設定で選べます。',
    'goals.selected': '{count} 件選択中',

    'goal.wellness': 'ウェルネス',
    'goal.fitness': 'フィットネス',
    'goal.focus': '勉強・仕事への集中',
    'goal.sleep': '睡眠',
    'goal.social': 'つながり',
    'goal.selfcare': 'セルフケア',
    'goal.mindfulness': 'マインドフルネス',
    'goal.budgeting': '家計管理',

    'tone.title': 'どんな話し方を希望？',
    'tone.sub': '既定のトーンを選んでください。いつでも変更できます。',
    'tone.hint': '返答のスタイルを決めます',
    'tone.warm': '温かい',
    'tone.warmDesc': 'やさしく、ややロマンチックに。',
    'tone.playful': 'いたずら',
    'tone.playfulDesc': '冗談めかして、元気いっぱい。',
    'tone.calm': '落ち着き',
    'tone.calmDesc': '静かで落ち着き、簡潔に。',
    'tone.direct': '率直',
    'tone.directDesc': '回り道なしで、結論から。',

    'perms.title': '彼女に必要な2つのこと',
    'perms.sub': 'ここでオンにするまで、許可は求められません。',
    'perms.micTitle': 'マイク',
    'perms.micBody': '話しかけるときに声を聞くためです。音声は端末内で処理され、保存されません。',
    'perms.notifTitle': '通知',
    'perms.notifBody': '彼女から先に連絡できるように。リマインダーと連続記録は、あなたのペースで。',
    'perms.allow': 'オンにする',
    'perms.granted': '許可済み',
    'perms.notNow': '今はしない',
    'perms.finish': '設定を完了',
    'perms.footer': 'どちらもあとから 設定 → プライバシー で変更できます。',
    'perms.blocked': 'システム設定でブロック中です。そちらからオンにしてください。',
    'perms.denied': 'まだ許可されていません',

    'profile.step': 'ステップ {current} / {total}',
    'profile.continue': '続ける',
    'profile.nextCompanion': '次：AIコンパニオン',
    'profile.skip': 'スキップ — 後で 設定 から入力できます',
    'profile.name.title': 'あなたを何と呼べばいい？',
    'profile.name.hint': 'お名前',
    'profile.name.desc': '名前を呼べるようにするための質問です。',
    'profile.name.empty': '名前を入力してください',
    'profile.name.tooShort': '短すぎます。2文字以上入力してください',
    'profile.gender.title': 'あなたのジェンダーは？',
    'profile.gender.desc': 'あなたを理解するのに役立ちます。',
    'profile.dob.title': 'お誕生日は？',
    'profile.dob.desc': 'お祝いに使えるようにするためです。',
    'profile.dob.pick': 'タップして日付を選択',
    'profile.dob.clear': '日付を消去',
    'profile.location.title': 'お住まいはどこですか？',
    'profile.location.hint': '都市、国',
    'profile.location.desc': '天気や挨拶のパーソナライズに使います。',
    'profile.email.title': 'メールアドレスは？',
    'profile.email.hint': 'name@example.com',
    'profile.email.desc': 'アカウント復旧と一部機能のために使います。',
    'profile.email.invalid': 'メールアドレスの形式が正しくありません',
    'profile.skipTitle': 'プロフィール設定をスキップしますか？',
    'profile.skipBody': '詳細を入力するまで、彼女は呼び方を決められません。あとから 設定 → プロフィール で入力できます。',
    'profile.skipConfirm': 'スキップする',
    'profile.keepGoing': 'そのままで進める',
    'profile.skipOpenSettings': 'プロフィール設定を開く',
    'profile.resumed': '前回の続きから始めます。',

    'gender.male': '男性',
    'gender.female': '女性',
    'gender.nonBinary': 'ノンバイナリー',
    'gender.preferNot': '回答しない',

    'companion.title': 'AIを選ぶ',
    'companion.sub': '型を選ぶか、自分で作る。',
    'companion.save': 'コンパニオンを保存',
    'companion.complete': '設定完了',
    'companion.skip': 'スキップ — 標準のコンパニオンを使います',
    'companion.skipHint': '設定からいつでも切り替えられます。',
    'companion.customCompanions': 'カスタムコンパニオン',
    'companion.customTitle': 'カスタムAIを作る',
    'companion.customSub': 'ゼロから自分だけのキャラを。',
    'companion.emptyNameHint': '保存するには名前が必要です。',

    'splash.tapToSkip': 'どこかをタップでスキップ',
  },

  'ar': <String, String>{
    'common.optional': 'اختياري',
    'common.back': 'رجوع',
    'common.continue': 'متابعة',
    'common.skip': 'تخطٍّ',

    'tour.p0.title': 'مرحبًا بك في O2-WAIFU',
    'tour.p0.sub':
        'رفيق ذكاء اصطناعي يتذكّرك، ويتحدّث معك، وينمو مع كل محادثة.',
    'tour.p0.f0': 'محادثات حقيقية، لا ردود روبوتية',
    'tour.p0.f1': 'ذكاء اصطناعي يتذكّر اسمك ومزاجك وتاريخك',
    'tour.p0.f2': 'صوت بصوت — تحدّث وهي تردّ عليك',
    'tour.p1.title': 'شخصيات متعددة',
    'tour.p1.sub': 'اختر رفيقك. لكل شخصية شخصيتهاها وذاكرتها وعالمها الخاص.',
    'tour.p1.f0': 'Zero Two وRem وCelty وMikasa والرفاق المخصصون',
    'tour.p1.f1': 'ذاكرة معزولة — لا تعرف إلا محادثاتك',
    'tour.p1.f2': 'تغيير كامل للواجهة مع كل شخصية',
    'tour.p2.title': 'صوت يعمل دائمًا',
    'tour.p2.sub':
        'اذكر اسمها فتستيقظ. يعمل على اكتشاف الكلمة المفتاح داخل الجهاز.',
    'tour.p2.f0': 'تعرّف على الصوت بدقة عالية',
    'tour.p2.f1': 'صوت طبيعي مولّد — ليس روبوتيًا',
    'tour.p2.f2': 'استجابة في أقل من ثانية',
    'tour.p3.title': 'علاقة تتطوّر',
    'tour.p3.sub': 'علاقتك تنمو. مودّة وسلسلة و10 مراحل من الغريب إلى القرين.',
    'tour.p3.f0': 'نقاط مودّة ومكافآت السلسلة اليومية',
    'tour.p3.f1': '10 مراحل علاقة تفتح محتوى جديدًا',
    'tour.p3.f2': 'مزاجها وشخصيتها وردودها تتكيّف معك',
    'tour.p4.title': 'أكثر من 40 أداة مدمجة',
    'tour.p4.sub':
        'ليست مجرد محادثة. تتحكم بهاتفك، تضبط المنبهات، ترسل البريد، والمزيد.',
    'tour.p4.f0': 'اضبط المنبهات بالكلام فقط',
    'tour.p4.f1': 'أرسل بريدًا إلكترونيًا من المحادثة',
    'tour.p4.f2': 'الطقس والأخبار وتشغيل التطبيقات والمزيد',
    'tour.p5.title': 'الخصوصية أولًا',
    'tour.p5.sub': 'بياناتك لك — خلف قفل حيوي ومشفّرة عند التخزين.',
    'tour.p5.f0': 'قفل حيوي على الملاحظات السرية',
    'tour.p5.f1': 'مزامنة سحابية مشفّرة — أنت وحدك تقرأها',
    'tour.p5.f2': 'مفاتيح API في تخزين آمن',
    'tour.skip': 'تخطٍّ',
    'tour.next': 'التالي',
    'tour.cta.meet': 'تعرّف على {name}',
    'tour.page': 'الصفحة {current} من {total}',
    'tour.resumed': 'أهلًا بعودتك — نكمل من حيث توقفت.',

    'goals.title': 'على ماذا نعمل؟',
    'goals.sub': 'اختر ما تشاء. هذا يحدد تنبيهاتك اليومية.',
    'goals.hint': 'اختر ما يناسبك',
    'goals.none': 'لم تختر شيئًا — يمكنك اختيار الأهداف لاحقًا من الإعدادات.',
    'goals.selected': '{count} محدّد',

    'goal.wellness': 'العافية',
    'goal.fitness': 'اللياقة',
    'goal.focus': 'تركيز الدراسة والعمل',
    'goal.sleep': 'النوم',
    'goal.social': 'التواصل الاجتماعي',
    'goal.selfcare': 'العناية بالنفس',
    'goal.mindfulness': 'اليقظة الذهنية',
    'goal.budgeting': 'الميزانية',

    'tone.title': 'كيف تتحدّث معك؟',
    'tone.sub': 'اختر أسلوبًا افتراضيًا. يمكنك تغييره في أي وقت.',
    'tone.hint': 'يحدد أسلوب ردودها',
    'tone.warm': 'دافئ',
    'tone.warmDesc': 'عناية ولطف ولمسة رومانسية.',
    'tone.playful': 'مرح',
    'tone.playfulDesc': 'ساخر ومليء بالحيوية.',
    'tone.calm': 'هادئ',
    'tone.calmDesc': 'ساكن وثابت وبسيط.',
    'tone.direct': 'مباشر',
    'tone.directDesc': 'يذهب إلى جوهر الأمر بلا لفّ ودوران.',

    'perms.title': 'شيئان تحتاجهما',
    'perms.sub': 'لن يُطلب أي إذن حتى تفعّله من هنا.',
    'perms.micTitle': 'الميكروفون',
    'perms.micBody':
        'لسماعك عندما تتحدّث إليها. الصوت يُعالَج على الجهاز ولا يُخزَّن.',
    'perms.notifTitle': 'الإشعارات',
    'perms.notifBody': 'لتصل إليك أولاً — تذكيرات وسلسلة، بالإيقاع الذي تريد.',
    'perms.allow': 'تفعيل',
    'perms.granted': 'مسموح',
    'perms.notNow': 'ليس الآن',
    'perms.finish': 'إنهاء الإعداد',
    'perms.footer': 'يمكنك تغيير كليهما لاحقًا من الإعدادات ← الخصوصية.',
    'perms.blocked': 'محجوب في إعدادات النظام — فعّله من هناك.',
    'perms.denied': 'غير مسموح بعد',

    'profile.step': 'الخطوة {current} من {total}',
    'profile.continue': 'متابعة',
    'profile.nextCompanion': 'التالي: الرفيق الذكي',
    'profile.skip': 'تخطٍّ — يمكنك استكماله لاحقًا من الإعدادات',
    'profile.name.title': 'بماذا أناديك؟',
    'profile.name.hint': 'اسمك',
    'profile.name.desc': 'حتى أناديك باسمك.',
    'profile.name.empty': 'الرجاء إدخال الاسم',
    'profile.name.tooShort': 'يبدو قصيرًا جدًا — حرفان على الأقل',
    'profile.gender.title': 'كيف تُعرّف نفسك؟',
    'profile.gender.desc': 'يساعدني على فهمك بشكل أفضل.',
    'profile.dob.title': 'متى عيد ميلادك؟',
    'profile.dob.desc': 'حتى أحتفل معك.',
    'profile.dob.pick': 'اضغط لاختيار التاريخ',
    'profile.dob.clear': 'مسح التاريخ',
    'profile.location.title': 'من أين أنت؟',
    'profile.location.hint': 'المدينة، الدولة',
    'profile.location.desc': 'يساعد في تخصيص الطقس والتحيات.',
    'profile.email.title': 'ما بريدك الإلكتروني؟',
    'profile.email.hint': 'name@example.com',
    'profile.email.desc': 'لاستعادة الحساب وبعض الميزات.',
    'profile.email.invalid': 'لا يبدو عنوان بريد إلكترونيًا',
    'profile.skipTitle': 'تخطَّ إعداد الملف الشخصي؟',
    'profile.skipBody':
        'ستناديك بلقب مؤقت حتى تضيف تفاصيلك. يمكنك ملء كل شيء لاحقًا من الإعدادات ← الملف الشخصي.',
    'profile.skipConfirm': 'تخطَّ الإعداد',
    'profile.keepGoing': 'متابعة كما هي',
    'profile.skipOpenSettings': 'فتح إعدادات الملف الشخصي',
    'profile.resumed': 'نكمل من حيث توقفت.',

    'gender.male': 'ذكر',
    'gender.female': 'أنثى',
    'gender.nonBinary': 'غير ثنائي',
    'gender.preferNot': 'أفضّل عدم الإجابة',

    'companion.title': 'اختر ذكاءك الاصطناعي',
    'companion.sub': 'اختر نموذجًا جاهزًا أو اصنع خاصتك.',
    'companion.save': 'حفظ الرفيق',
    'companion.complete': 'إتمام الإعداد',
    'companion.skip': 'تخطٍّ — استخدم الرفيق الافتراضي الآن',
    'companion.skipHint': 'يمكنك تبديل الرفيق في أي وقت من الإعدادات.',
    'companion.customCompanions': 'رفقات مخصّصة',
    'companion.customTitle': 'أنشئ ذكاءً خاصًا',
    'companion.customSub': 'ابنِ شخصيتك من الصفر.',
    'companion.emptyNameHint': 'يحتاج الرفيق إلى اسم قبل الحفظ.',

    'splash.tapToSkip': 'اضغط في أي مكان للمتابعة',
  },
};
