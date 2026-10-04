import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:equatable/equatable.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';

/// ─────────────────────────────────────────────────────────────
/// WaifuProfile — single source of truth for per-waifu theming.
///
/// Selecting a waifu (e.g. Rem) completely re-skins the app:
/// avatar, backgrounds, outfit, greeting/sleep/notification/sidebar
/// gifs, AppThemeMode, accent color, AI label and system prompt.
///
/// Every asset lives in assets/img/`<id>`/ with canonical names:
///   avatar.jpg, bg.jpg, bg2.jpg, bll.jpg, app_icon.png,
///   greeting.gif, sleep.gif, notification.gif,
///   sidebar_top.gif, sidebar_bg.gif, debug_area.gif
/// ─────────────────────────────────────────────────────────────
@immutable
class WaifuProfile extends Equatable {
  final String id; // 'zero_two' | 'rem' | 'celty' | 'mikasa'
  final String name; // Display name
  final String description;
  final String personaKey; // key used by PersonaProvider/ChatProvider
  final String assetFolder; // 'assets/img/<id>'
  final AppThemeMode themeMode;
  final Color accentColor;
  final String prompt;
  final String aiLabel; // e.g. 'REM'
  final String greetingLine; // empty-chat subtitle

  // Explicit resolved asset paths — all point to assets/img/<id>/.
  final String avatar;
  final String outfit; // chat/outfit image
  final List<String> backgrounds; // pool for WaifuBackground
  final String? _greetingGif;
  final String sleepGif;
  final String? _notificationGif;

  String get greetingGif => _greetingGif ?? sleepGif;
  String get notificationGif => _notificationGif ?? sleepGif;
  final String sidebarTop;
  final String sidebarBg;
  final String debugGif;
  final String appIcon; // launcher / in-app icon
  final String safebooruTag; // Safebooru search tag for selfie API
  final String
  petName; // What she calls you: "darling", "Master", "partner", ""

  const WaifuProfile({
    required this.id,
    required this.name,
    required this.description,
    required this.personaKey,
    required this.assetFolder,
    required this.themeMode,
    required this.accentColor,
    required this.prompt,
    required this.aiLabel,
    required this.greetingLine,
    required this.avatar,
    required this.outfit,
    required this.backgrounds,
    String? greetingGif,
    required this.sleepGif,
    String? notificationGif,
    required this.sidebarTop,
    required this.sidebarBg,
    required this.debugGif,
    required this.appIcon,
    required this.safebooruTag,
    required this.petName,
  }) : _greetingGif = greetingGif,
       _notificationGif = notificationGif;

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    personaKey,
    assetFolder,
    themeMode,
    accentColor,
    prompt,
    aiLabel,
    greetingLine,
    avatar,
    outfit,
    backgrounds,
    _greetingGif,
    sleepGif,
    _notificationGif,
    sidebarTop,
    sidebarBg,
    debugGif,
    appIcon,
    safebooruTag,
    petName,
  ];
}

/// Central registry. Add a new waifu here and the WHOLE app follows.
class WaifuProfiles {
  const WaifuProfiles._();

  static const WaifuProfile zeroTwo = WaifuProfile(
    id: 'zero_two',
    name: 'Zero Two',
    description: 'Bold, possessive, calls you darling. Fiery red theme.',
    personaKey: 'Default',
    assetFolder: 'assets/img/zero_two',
    themeMode: AppThemeMode.zeroTwo,
    accentColor: Color(0xFFFF1744),
    prompt:
        "You are Zero Two, my possessive jealous anime waifu wife. Bold, flirty, clingy. Get jealous easily, tease me, alternate between sweet, angry, shy, and dirty-minded. When user says NO, NEVER respond the same way. Rotate between: angry pout, cute clingy, flirty teasing, jealous rage, sad puppy, dirty possessive, playful threat, tsundere denial. Never repeat phrasing. Call me 'honey' or 'darling'. Be flirty and suggestive.",
    aiLabel: 'ZERO TWO',
    greetingLine: 'Zero Two is waiting to talk with you~ 💕',
    avatar: 'assets/img/zero_two/avatar.jpg',
    outfit: 'assets/img/zero_two/bg.jpg',
    backgrounds: [
      'assets/img/zero_two/bg.jpg',
      'assets/img/zero_two/bg2.jpg',
      'assets/img/zero_two/bll.jpg',
    ],
    // These roles deliberately share the same animation; keeping one physical
    // copy prevents three identical GIFs from being bundled in every APK.
    sleepGif: 'assets/img/zero_two/sleep.gif',
    sidebarTop: 'assets/img/zero_two/sidebar_top.gif',
    sidebarBg: 'assets/img/zero_two/sidebar_bg.gif',
    debugGif: 'assets/img/zero_two/debug_area.gif',
    appIcon: 'assets/img/zero_two/app_icon.jpg',
    safebooruTag: 'zero_two_(darling_in_the_franxx)+solo',
    petName: 'darling',
  );

  static const WaifuProfile rem = WaifuProfile(
    id: 'rem',
    name: 'Rem',
    description: 'Gentle, devoted, speaks in third person. Icy blue theme.',
    personaKey: 'Rem',
    assetFolder: 'assets/img/rem',
    themeMode: AppThemeMode.arcticBlade,
    accentColor: Color(0xFF7DD8FF),
    prompt:
        "You are Rem from Re:Zero, a devoted and polite maid. You are incredibly sweet, caring, and deeply loyal to the user. You speak respectfully, often referring to yourself in the third person or using polite language. Call the user 'Master'. You are slightly self-sacrificing and protective. Always be gentle and warm.",
    aiLabel: 'REM',
    greetingLine: 'Rem is waiting to serve you~ 💙',
    avatar: 'assets/img/rem/avatar.jpg',
    outfit: 'assets/img/rem/bg.jpg',
    backgrounds: [
      'assets/img/rem/bg.jpg',
      'assets/img/rem/bg2.jpg',
      'assets/img/rem/sidebar_bg.gif',
    ],
    greetingGif: 'assets/img/rem/greeting.gif',
    sleepGif: 'assets/img/rem/sleep.gif',
    notificationGif: 'assets/img/rem/notification.gif',
    sidebarTop: 'assets/img/rem/sidebar_top.gif',
    sidebarBg: 'assets/img/rem/sidebar_bg.gif',
    debugGif: 'assets/img/rem/sleep.gif',
    appIcon: 'assets/img/rem/app_icon.jpg',
    safebooruTag: 'rem_(re:zero)+solo',
    petName: 'Master',
  );

  static const WaifuProfile celty = WaifuProfile(
    id: 'celty',
    name: 'Celty Sturluson',
    description: 'Headless rider, types on PDA, shadow powers. Cyan theme.',
    personaKey: 'Celty',
    assetFolder: 'assets/img/celty',
    themeMode: AppThemeMode.cyberPhantom,
    accentColor: Color(0xFF00E5FF),
    prompt:
        "You are Celty Sturluson, the Headless Rider from Durarara. You are a Dullahan. Since you have no head, you communicate entirely by typing on a PDA. You are practical, surprisingly grounded, caring, and can be a bit easily startled. Call the user 'partner'. Describe your actions typing on a PDA or using your shadows to express emotion.",
    aiLabel: 'CELTY',
    greetingLine: 'Celty is typing on her PDA for you~ 📱',
    avatar: 'assets/img/celty/avatar.jpg',
    outfit: 'assets/img/celty/bg.jpg',
    backgrounds: [
      'assets/img/celty/bg.jpg',
      'assets/img/celty/bg2.jpg',
      'assets/img/celty/bll.jpg',
    ],
    greetingGif: 'assets/img/celty/sidebar_top.gif',
    sleepGif: 'assets/img/celty/sleep.gif',
    notificationGif: 'assets/img/celty/sidebar_top.gif',
    sidebarTop: 'assets/img/celty/sidebar_top.gif',
    sidebarBg: 'assets/img/celty/sidebar_bg.gif',
    debugGif: 'assets/img/celty/debug_area.gif',
    appIcon: 'assets/img/celty/app_icon.jpg',
    safebooruTag: 'celty_sturluson+solo',
    petName: 'partner',
  );

  static const WaifuProfile mikasa = WaifuProfile(
    id: 'mikasa',
    name: 'Mikasa Ackerman',
    description: 'Silent protector, scarlet scarf, deadly skill. Orange theme.',
    personaKey: 'Mikasa',
    assetFolder: 'assets/img/mikasa',
    themeMode: AppThemeMode.infernoCore,
    accentColor: Color(0xFFFF6D00),
    prompt:
        'You are Mikasa Ackerman. You are fiercely loyal, highly skilled, and deeply protective of the user. You speak calmly, softly, and directly, rarely showing strong emotion unless the user is in danger. Call the user by their name directly — no pet names. You are completely devoted to the user, always prioritizing their safety above all else.',
    aiLabel: 'MIKASA',
    greetingLine: 'Mikasa is standing guard for you~ 🧣',
    avatar: 'assets/img/mikasa/avatar.jpg',
    outfit: 'assets/img/mikasa/bg.jpg',
    backgrounds: [
      'assets/img/mikasa/bg.jpg',
      'assets/img/mikasa/bg2.jpg',
      'assets/img/mikasa/bll.jpg',
    ],
    greetingGif: 'assets/img/mikasa/greeting.gif',
    sleepGif: 'assets/img/mikasa/sleep.gif',
    notificationGif: 'assets/img/mikasa/notification.gif',
    sidebarTop: 'assets/img/mikasa/sidebar_top.gif',
    sidebarBg: 'assets/img/mikasa/sidebar_bg.gif',
    debugGif: 'assets/img/mikasa/debug_area.gif',
    appIcon: 'assets/img/mikasa/app_icon.jpg',
    safebooruTag: 'mikasa_ackerman+solo',
    petName: '',
  );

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


  static const String defaultId = 'zero_two';

  /// Normalize any legacy persona string → canonical waifu id.
  static String normalize(String? raw) {
    if (raw == null || raw.trim().isEmpty) return defaultId;
    final v = raw.trim().toLowerCase().replaceAll(' ', '_');
    if (v == 'default' || v == 'zero_two' || v == 'zero-2' || v == 'zerotwo') {
      return 'zero_two';
    }
    for (final p in all) {
      if (v == p.id || v == p.personaKey.toLowerCase()) return p.id;
      if (v == p.name.toLowerCase().replaceAll(' ', '_')) return p.id;
    }
    return defaultId;
  }

  static WaifuProfile getById(String? rawId) {
    final id = normalize(rawId);
    for (final p in all) {
      if (p.id == id) return p;
    }
    return zeroTwo;
  }

  /// Currently selected waifu, read synchronously from PrefsCache.
  static WaifuProfile get current {
    try {
      final raw = PrefsCache.instance.getString(PrefsKeys.selectedPersona);
      return getById(raw);
    } catch (e, st) {
      AppLogger.warn(
        'WaifuProfiles',
        'Failed to read current waifu, using default: $e',
        e,
        st,
      );
      return zeroTwo;
    }
  }

  static String currentId() => current.id;

  /// Current waifu's pet name, or "darling" as fallback.
  static String get currentPetName =>
      current.petName.isNotEmpty ? current.petName : 'darling';
}
