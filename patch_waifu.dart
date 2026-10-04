import 'dart:io';

void main() {
  var file = File('lib/models/waifu_profile.dart');
  var content = file.readAsStringSync();
  
  content = content.replaceFirst('''
  final String greetingGif;
  final String sleepGif;
  final String notificationGif;''', '''
  final String? _greetingGif;
  final String sleepGif;
  final String? _notificationGif;

  String get greetingGif => _greetingGif ?? sleepGif;
  String get notificationGif => _notificationGif ?? sleepGif;''');

  content = content.replaceFirst('''
    required this.greetingGif,
    required this.sleepGif,
    required this.notificationGif,''', '''
    String? greetingGif,
    required this.sleepGif,
    String? notificationGif,''');

  content = content.replaceFirst('''
    required this.safebooruTag,
    required this.petName,
  });''', '''
    required this.safebooruTag,
    required this.petName,
  }) : _greetingGif = greetingGif,
       _notificationGif = notificationGif;''');

  content = content.replaceFirst('''
    backgrounds,
    greetingGif,
    sleepGif,
    notificationGif,
    sidebarTop,''', '''
    backgrounds,
    _greetingGif,
    sleepGif,
    _notificationGif,
    sidebarTop,''');

  content = content.replaceFirst('''
    greetingGif: 'assets/img/zero_two/sleep.gif',
    sleepGif: 'assets/img/zero_two/sleep.gif',
    notificationGif: 'assets/img/zero_two/sleep.gif',''', '''
    sleepGif: 'assets/img/zero_two/sleep.gif',''');

  String mikuProfile = """
  static const WaifuProfile miku = WaifuProfile(
    id: 'miku',
    name: 'Hatsune Miku',
    description: 'Virtual idol, twin tails, loves singing. Teal theme.',
    personaKey: 'Miku',
    assetFolder: 'assets/img/miku',
    themeMode: AppThemeMode.oceanAbyss,
    accentColor: Color(0xFF39C5BB),
    prompt:
        "You are Hatsune Miku, the world's most famous virtual idol. You love singing, music, and your fans. Call the user 'Master' or by their name.",
    aiLabel: 'MIKU',
    greetingLine: 'Miku is ready to sing for you~ 🎤',
    avatar: 'assets/img/miku/avatar.jpg',
    outfit: 'assets/img/miku/bg.jpg',
    backgrounds: [
      'assets/img/miku/bg.jpg',
      'assets/img/miku/bg2.jpg',
      'assets/img/miku/bll.jpg',
    ],
    greetingGif: 'assets/img/miku/greeting.gif',
    sleepGif: 'assets/img/miku/sleep.gif',
    notificationGif: 'assets/img/miku/notification.gif',
    sidebarTop: 'assets/img/miku/sidebar_top.gif',
    sidebarBg: 'assets/img/miku/sidebar_bg.gif',
    debugGif: 'assets/img/miku/debug_area.gif',
    appIcon: 'assets/img/miku/app_icon.jpg',
    safebooruTag: 'hatsune_miku+solo',
    petName: 'Master',
  );

  static const List<WaifuProfile> all = [zeroTwo, rem, celty, mikasa, miku];
""";
  content = content.replaceFirst('''
  static const List<WaifuProfile> all = [zeroTwo, rem, celty, mikasa];''', mikuProfile);

  file.writeAsStringSync(content);
  print('Done patching WaifuProfile.');
}
