/// AM9 — Localized AI feedback strings.
///
/// Canonical message keys for AI / assistant feedback surfaced in chat,
/// search, and tool pages. ARB entries (`aiFeedback*`, see `app_en.arb`)
/// are the source of truth; this helper provides:
///
/// 1. A locale-aware lookup that does NOT depend on regenerated
///    `AppLocalizations` getters (safe until `flutter gen-l10n` runs).
/// 2. English fallbacks so callers never render null.
library;

import 'package:flutter/widgets.dart';

/// Stable keys for AI feedback copy.
abstract final class AiFeedbackKey {
  static const String thinking = 'thinking';
  static const String listening = 'listening';
  static const String generating = 'generating';
  static const String searchNoResults = 'searchNoResults';
  static const String searchHint = 'searchHint';
  static const String shareDone = 'shareDone';
  static const String draftRestored = 'draftRestored';
  static const String loadFailed = 'loadFailed';
}

const Map<String, Map<String, String>> _aiFeedbackStrings = {
  'en': {
    AiFeedbackKey.thinking: 'Thinking…',
    AiFeedbackKey.listening: 'Listening…',
    AiFeedbackKey.generating: 'Generating…',
    AiFeedbackKey.searchNoResults: 'No results — try a different search',
    AiFeedbackKey.searchHint: 'Try "restaurant last Sunday"',
    AiFeedbackKey.shareDone: 'Shared',
    AiFeedbackKey.draftRestored: 'Draft restored',
    AiFeedbackKey.loadFailed: 'Something went wrong — pull to retry',
  },
  'ar': {
    AiFeedbackKey.thinking: '…أفكر',
    AiFeedbackKey.listening: '…أستمع',
    AiFeedbackKey.generating: '…جارٍ التوليد',
    AiFeedbackKey.searchNoResults: 'لا نتائج — جرّب بحثًا مختلفًا',
    AiFeedbackKey.searchHint: 'جرّب "مطعم الأحد الماضي"',
    AiFeedbackKey.shareDone: 'تمت المشاركة',
    AiFeedbackKey.draftRestored: 'تمت استعادة المسودة',
    AiFeedbackKey.loadFailed: 'حدث خطأ — اسحب لإعادة المحاولة',
  },
  'hi': {
    AiFeedbackKey.thinking: 'सोच रही हूँ…',
    AiFeedbackKey.listening: 'सुन रही हूँ…',
    AiFeedbackKey.generating: 'बना रही हूँ…',
    AiFeedbackKey.searchNoResults: 'कोई परिणाम नहीं — कुछ और खोजें',
    AiFeedbackKey.searchHint: '"पिछले रविवार रेस्टोरेंट" आज़माएँ',
    AiFeedbackKey.shareDone: 'शेयर किया गया',
    AiFeedbackKey.draftRestored: 'ड्राफ़्ट बहाल किया गया',
    AiFeedbackKey.loadFailed: 'कुछ गड़बड़ हुई — पुनः प्रयास करें',
  },
  'ja': {
    AiFeedbackKey.thinking: '考え中…',
    AiFeedbackKey.listening: '聞き取り中…',
    AiFeedbackKey.generating: '生成中…',
    AiFeedbackKey.searchNoResults: '結果なし — 別のキーワードで試してね',
    AiFeedbackKey.searchHint: '「先週の日曜 レストラン」を試してね',
    AiFeedbackKey.shareDone: '共有しました',
    AiFeedbackKey.draftRestored: '下書きを復元しました',
    AiFeedbackKey.loadFailed: 'エラー — 引っ張って再試行',
  },
};

/// Returns the localized AI feedback string for [key].
String aiFeedbackMessage(BuildContext context, String key) {
  final code = Localizations.localeOf(context).languageCode;
  return _aiFeedbackStrings[code]?[key] ??
      _aiFeedbackStrings['en']![key] ??
      key;
}
