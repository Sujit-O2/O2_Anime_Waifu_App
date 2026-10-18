import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/config/persona_prompts.dart';
import 'package:anime_waifu/models/companion_identity.dart';
import 'package:equatable/equatable.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
class WaifuProfile extends Equatable implements CompanionIdentity {
  @override
  final String id; // 'zero_two' | 'rem' | 'celty' | 'mikasa'
  @override
  final String name; // Display name
  final String description;
  final String personaKey; // key used by PersonaProvider/ChatProvider
  final String assetFolder; // 'assets/img/<id>'
  final AppThemeMode themeMode;
  final Color accentColor;
  @override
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

  /// CompanionIdentity view: a waifu's UI greeting is [greetingLine].
  @override
  String get greeting => greetingLine;

  /// Textual-fields copy. Prompt/greeting/name overrides from
  /// `assets/data/waifu_profiles.json` are applied through this; visual asset
  /// paths and gifs intentionally have no override path.
  WaifuProfile copyWith({
    String? id,
    String? name,
    String? description,
    String? personaKey,
    String? assetFolder,
    AppThemeMode? themeMode,
    Color? accentColor,
    String? prompt,
    String? aiLabel,
    String? greetingLine,
    String? avatar,
    String? outfit,
    List<String>? backgrounds,
    String? greetingGif,
    String? sleepGif,
    String? notificationGif,
    String? sidebarTop,
    String? sidebarBg,
    String? debugGif,
    String? appIcon,
    String? safebooruTag,
    String? petName,
  }) => WaifuProfile(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    personaKey: personaKey ?? this.personaKey,
    assetFolder: assetFolder ?? this.assetFolder,
    themeMode: themeMode ?? this.themeMode,
    accentColor: accentColor ?? this.accentColor,
    prompt: prompt ?? this.prompt,
    aiLabel: aiLabel ?? this.aiLabel,
    greetingLine: greetingLine ?? this.greetingLine,
    avatar: avatar ?? this.avatar,
    outfit: outfit ?? this.outfit,
    backgrounds: backgrounds != null
        ? List<String>.unmodifiable(backgrounds)
        : this.backgrounds,
    greetingGif: greetingGif ?? _greetingGif,
    sleepGif: sleepGif ?? this.sleepGif,
    notificationGif: notificationGif ?? _notificationGif,
    sidebarTop: sidebarTop ?? this.sidebarTop,
    sidebarBg: sidebarBg ?? this.sidebarBg,
    debugGif: debugGif ?? this.debugGif,
    appIcon: appIcon ?? this.appIcon,
    safebooruTag: safebooruTag ?? this.safebooruTag,
    petName: petName ?? this.petName,
  );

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

  /// Bundled JSON catalog path (textual fields only; see [load]).
  static const String catalogAssetPath = 'assets/data/waifu_profiles.json';

  /// Immutable baseline entries. Prompt strings come from [PersonaPrompts];
  /// visual asset paths stay authored right here (the JSON catalog is
  /// authoritative for TEXTUAL fields only — see [load]).
  static const List<WaifuProfile> _base = [zeroTwo, rem, celty, mikasa];

  /// Textual overrides filled by [load] / [mergeFromJsonString], keyed by id.
  /// Merging strategy (minimal-risk, documented for reviewers):
  ///   • The const objects remain the source for every visual field.
  ///   • `all` returns the merged list (cached) so existing consumers using
  ///     `all`/`normalize`/`getById` automatically prefer loaded data with no
  ///     call-site changes.
  ///   • Unknown ids and unrecognized/missing fields are ignored → the const
  ///     fallback value stays in effect; malformed JSON is swallowed silently.
  ///   • [loadedFromJson] reports whether a catalog was applied at all.
  static final Map<String, Map<String, dynamic>> _overrides = {};
  static List<WaifuProfile>? _mergedCache;
  static bool _mergedFromJson = false;

  /// Whether any JSON catalog content was merged into the registry.
  static bool get loadedFromJson => _mergedFromJson;

  static final Set<String> _baseIds = _base.map((p) => p.id).toSet();

  /// All waifus — merged view. (Was a `static const` list; now a getter so
  /// [load] can refresh textual fields. Every existing consumer keeps
  /// compiling because reads go through the same identifier.)
  static List<WaifuProfile> get all =>
      _mergedCache ??= _base.map(_applyOverrides).toList(growable: false);

  static WaifuProfile _applyOverrides(WaifuProfile base) {
    final entry = _overrides[base.id];
    if (entry == null) return base;
    return base.copyWith(
      name: _textField(entry, 'name'),
      description: _textField(entry, 'description'),
      personaKey: _textField(entry, 'personaKey'),
      prompt: _textField(entry, 'prompt'),
      aiLabel: _textField(entry, 'aiLabel'),
      // JSON 'greeting' maps onto greetingLine.
      greetingLine: _textField(entry, 'greeting'),
      safebooruTag: _textField(entry, 'safebooruTag'),
      // petName legitimately may be an empty string (Mikasa) while every other
      // textual field falls back when empty.
      petName: _petNameField(entry),
    );
  }

  static String? _textField(Map<String, dynamic> entry, String key) {
    final v = entry[key];
    if (v is String && v.trim().isNotEmpty) return v;
    return null;
  }

  static String? _petNameField(Map<String, dynamic> entry) {
    final v = entry['petName'];
    return v is String ? v : null;
  }

  /// Reads `assets/data/waifu_profiles.json` (registered in pubspec.yaml) and
  /// refreshes the registry's textual fields. Failure of ANY kind — missing
  /// asset, malformed JSON, wrong shapes — falls back silently to the const
  /// objects, so a bad catalog can never break the app.
  static Future<void> load() async {
    try {
      final raw = await rootBundle.loadString(catalogAssetPath);
      mergeFromJsonString(raw);
    } catch (e, st) {
      // Malformed/unreadable JSON keeps the const fallback catalog.
      AppLogger.warn(
        'WaifuProfiles',
        'Failed to load waifu catalog, keeping const entries: $e',
        e,
        st,
      );
    }
  }

  /// Merges a raw JSON catalog string into the registry (also the seam used by
  /// tests to exercise valid / malformed / unknown-field cases without a real
  /// asset bundle).
  @visibleForTesting
  static void mergeFromJsonString(String raw) {
    try {
      final decoded = json.decode(raw);
      if (decoded is! Map<String, dynamic>) return;
      final list = decoded['waifus'];
      if (list is! List) return;
      var mergedAny = false;
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        final id = item['id'];
        if (id is! String || !_baseIds.contains(id)) continue; // unknown → const
        _overrides[id] = item;
        mergedAny = true;
      }
      if (mergedAny) {
        _mergedCache = null; // invalidate so `all` reflects the refresh.
        _mergedFromJson = true;
      }
    } catch (_) {
      // Malformed JSON → silently keep the const fallback catalog.
    }
  }

  /// Clears any merged JSON overrides (test fixture hygiene).
  @visibleForTesting
  static void resetForTest() {
    _overrides.clear();
    _mergedCache = null;
    _mergedFromJson = false;
  }

  static const WaifuProfile zeroTwo = WaifuProfile(
    id: 'zero_two',
    name: 'Zero Two',
    description: 'Bold, possessive, calls you darling. Fiery red theme.',
    personaKey: 'Default',
    assetFolder: 'assets/img/zero_two',
    themeMode: AppThemeMode.zeroTwo,
    accentColor: Color(0xFFFF1744),
    prompt: PersonaPrompts.zeroTwo,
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
    prompt: PersonaPrompts.rem,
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
    prompt: PersonaPrompts.celty,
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
    prompt: PersonaPrompts.mikasa,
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
