import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;
  AppLocalizations(this.locale);

  static final Map<Locale, Map<String, String>> _localizedValues = {
    const Locale('en', ''): const {'appTitle': 'Anime Waifu', 'onboardingWelcome': 'Welcome to Your AI Companion', 'onboardingDesc': 'Your personal anime-style AI assistant.', 'btnContinue': 'Continue', 'btnGetStarted': 'Get Started', 'settingsTitle': 'Settings', 'appLockTitle': 'App Lock', 'appLockDesc': 'Protect your chats with biometric or PIN', 'backupTitle': 'Encrypted Backup', 'backupDesc': 'Securely backup your chat history', 'searchHint': 'Search conversations...', 'noMessages': 'No messages yet.', 'typeMessage': 'Type your message...', 'send': 'Send', 'voiceInput': 'Voice Input', 'camera': 'Camera', 'gallery': 'Gallery', 'settings': 'Settings', 'about': 'About', 'help': 'Help', 'logout': 'Logout'},
    const Locale('hi', ''): const {'appTitle': 'एनिमे वाफु', 'onboardingWelcome': 'अपने AI साथी के स्वागत है', 'onboardingDesc': 'बातचीत, आवाज़ और अधिक के लिए अपना व्यक्तिगत एनिमे-शैली AI सहायक।', 'btnContinue': 'जारी रखें', 'btnGetStarted': 'शुरू करें', 'settingsTitle': 'सेटिंग्स', 'appLockTitle': 'ऐप लॉक', 'appLockDesc': 'बायोमेट्रिक या पिन के साथ अपनी बातचीत की सुरक्षा', 'backupTitle': 'एन्क्रिप्टेड बैकअप', 'backupDesc': 'अपने चैट इतिहास का सुरक्षित बैकअप', 'searchHint': 'बातचीत ढूंढें...', 'noMessages': 'अभी तक कोई संदेश नहीं। एक बातचीत शुरू करें!', 'typeMessage': 'अपना संदेश टाइप करें...', 'send': 'भेजें', 'voiceInput': 'आवाज़ में दर्ज करें', 'camera': 'कैमरा', 'gallery': 'गैलरी', 'settings': 'सेटिंग्स', 'about': 'बारे में', 'help': 'मदद', 'logout': 'लॉग आउट'},
    const Locale('ja', ''): const {'appTitle': 'アニメワフー', 'onboardingWelcome': 'あなたのAIアシスタントへようこそ', 'onboardingDesc': '会話、音声、その他すべてのための、あなたのパーソナルアニメスタイルAIアシスタント。', 'btnContinue': '続ける', 'btnGetStarted': '始める', 'settingsTitle': '設定', 'appLockTitle': 'アプリロック', 'appLockDesc': 'バイオメトリックまたはPINでチャットを保護', 'backupTitle': '暗号化バックアップ', 'backupDesc': 'チャット履歴の安全なバックアップ', 'searchHint': '会話を検索...', 'noMessages': 'まだメッセージはありません。会話を始めましょう！', 'typeMessage': 'メッセージを入力してください...', 'send': '送る', 'voiceInput': '音声入力', 'camera': 'カメラ', 'gallery': 'ギャラリー', 'settings': '設定', 'about': 'について', 'help': 'ヘルプ', 'logout': 'ログアウト'},
    const Locale('ar', ''): const {'appTitle': 'أنيمي وافو', 'onboardingWelcome': 'مرحباً بك في مساعدك الذكي', 'onboardingDesc': 'مساعد ذكي شخصي بنمط الأنيمي للمحادثات والصوت وغيرها.', 'btnContinue': 'متابعة', 'btnGetStarted': 'ابدأ', 'settingsTitle': 'الإعدادات', 'appLockTitle': 'قفل التطبيق', 'appLockDesc': 'حماية محادثاتك بختم الأصابع أو رمز PIN', 'backupTitle': 'نسخة احتياطية مشفرة', 'backupDesc': 'نسخة احتياطية آمنة لسجل محادثاتك', 'searchHint': 'ابحث عن المحادثات...', 'noMessages': 'لا توجد رسائل بعد. ابدأ محادثة!', 'typeMessage': 'اكتب رسالتك...', 'send': 'إرسال', 'voiceInput': 'إدخال صوتي', 'camera': 'الكاميرا', 'gallery': 'المعرض', 'settings': 'الإعدادات', 'about': 'عن', 'help': 'مساعدة', 'logout': 'تسجيل الخروج'},
  };

  String get(String key) {
    return _localizedValues[locale]?[key] ?? _localizedValues[const Locale('en', '')]?[key] ?? key;
  }

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }
}

class AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return const ['en', 'hi', 'ja', 'ar'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) {
    return Future<AppLocalizations>.value(AppLocalizations(locale));
  }

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) {
    return false;
  }
}