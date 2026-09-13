# O2 Waifu App — Dynamic Persona System Status

> Last updated: 2026-09-12 23:06 IST
> 0 compile errors | 43 tests passing

---

## 🤖 AGENT 2 — Game Screens Color Dynamization (Section E: screens/games/)

**Status:** 🔄 IN PROGRESS — replacing all hardcoded pink/purple colors with `context.appTokens` / `V2Theme.*Of(context)` tokens

### ✅ Done (12 / 19)
- [x] `tic_tac_toe_page.dart` ✅
- [x] `rock_paper_scissors_page.dart` ✅
- [x] `drawing_duel_page.dart` ✅
- [x] `word_association_page.dart` ✅
- [x] `card_battle_page.dart` ✅
- [x] `escape_room_page.dart` ✅
- [x] `whack_a_mole_page.dart` ✅
- [x] `rhythm_game_page.dart` ✅
- [ ] `games_hub_page.dart` 🔄
- [ ] `spinner_wheel_page.dart` 🔄
- [ ] `word_puzzle_page.dart` 🔄
- [ ] `story_adventure_page.dart` 🔄
- [x] `roleplay_scenario_page.dart` ✅
- [x] `twenty_questions_page.dart` ✅
- [x] `virtual_date_page.dart` ✅
- [ ] `daily_couple_challenge_page.dart` 🔄
- [ ] `gacha_collector_page.dart` 🔄
- [ ] `story_mode_page.dart` 🔄
- [ ] `global_quest_board_page.dart` 🔄

### 🎯 Strategy
- `Colors.pinkAccent` → `V2Theme.primaryColorOf(context)` / `tokens.glowColor`
- `Color(0xFFFF0057)` / `Color(0xFFFF4D8D)` / `Color(0xFFFF4081)` / `Color(0xFFDB2777)` → `tokens.glowColor`
- `Color(0xFF7C3AED)` / `Color(0xFFAA00FF)` / `Color(0xFF9B59B6)` / `Color(0xFFBB52FF)` → `tokens.tertiary`
- `LinearGradient(colors: [Color(0xFFDB2777), Color(0xFF7C3AED)])` → `tokens.heroGradient`
- Hardcoded `'Zero Two'` strings → `WaifuProfiles.current.name`
- `V2Theme.surfaceDark` → `V2Theme.surfaceDarkOf(context)`
- Semantic/gameplay colors (gold=score, green=win, red=error/lives) kept as-is

---@

## ✅ COMPLETED

### 1. Asset Folder Normalization
All 4 waifu packs have identical canonical structure:
```
assets/img/<id>/
  avatar.jpg        — profile pic, chat header, welcome card
  app_icon.jpg      — in-app icon, drawer, launcher
  bg.jpg            — primary background, outfit
  bg2.jpg           — secondary background pool
  bll.jpg           — chat bubble background
  greeting.gif      — splash screen, empty chat greeting
  sleep.gif         — sleep mode screen
  notification.gif  — push notification large icon
  sidebar_top.gif   — drawer top animation
  sidebar_bg.gif    — drawer/about section bg
  debug_area.gif    — debug panel bg
```
- Zero Two ✅ | Rem ✅ | Celty ✅ | Mikasa ✅
- Deleted `assets/gif/` folder entirely
- Deleted all stray global images (`assets/img/bg.jpg`, `z2s.jpg`, `front.png`, `logi.jpg` etc.)

### 2. Theme Switches Per Character
- Zero Two → `AppThemeMode.zeroTwo` (red)
- Rem → `AppThemeMode.arcticBlade` (ice blue)
- Celty → `AppThemeMode.cyberPhantom` (cyan)
- Mikasa → `AppThemeMode.infernoCore` (orange)
- `WaifuProfileApplier.apply()` calls `ThemeProvider.setMode(profile.themeMode)` on switch

### 3. App Icon Changes Per Character
- `SettingsProvider.appIconImageAsset` → reads `WaifuProfiles.current.appIcon`
- `WaifuProfileApplier` calls `clearCustomAppIcon()` on switch so waifu icon shows
- Launcher icon in `pubspec.yaml` still hardcoded to `zero_two/app_icon.jpg` (requires rebuild)

### 4. Chat History Isolation
- `_saveMemory()` / `_loadMemory()` pass `personaId: _selectedPersona`
- `FirestoreService.saveChatHistory()` / `loadChatHistory()` use `personaId` to namespace
- Each waifu gets its own isolated chat doc in Firestore (`chats_{personaId}`)
- Local cache also isolated (`local_chat_cache_v1_{personaId}`)

### 5. All Images Dynamic (No Globals)
Every `Image.asset` call resolves from `WaifuProfiles.current.*`:
- Avatar → `WaifuProfiles.current.avatar`
- Outfit → `WaifuProfiles.current.outfit` / `SettingsProvider.selectedOutfit`
- Background → `WaifuProfiles.current.backgrounds` pool
- GIFs → `WaifuProfiles.current.greetingGif/sleepGif/notificationGif/sidebarTop/sidebarBg/debugGif`
- App icon → `WaifuProfiles.current.appIcon`
- `AppAssets` class is fully dynamic (getters, not constants)

### 6. All UI Names Dynamic
Every hardcoded "Zero Two" in UI now uses `WaifuProfiles.current.name`:
- Chat header, typing indicator, input hint, welcome card subtitle
- Integrated chat screen (header, typing, profile — 4 places)
- Settings persona display, drawer Switch Companion badge
- Email sender name, conversation context widget, chat cards
- Launcher home chat tile subtitle
- Export chat labels, chat search results, chat analytics
- Game score labels (tic-tac-toe, RPS, drawing duel, word association)
- Proactive notifications, alarm service, selfie prompt
- Overlay permission dialog, milestone celebration
- Debug alarm, premium settings wake word hint, life sim, pinned messages

### 7. Switch Companion Button
- Main drawer: "Switch Companion" tile opens `CompanionSelectionPage`
- Shows current waifu name as badge
- Settings: "Manage AI Companion" tile

### 8. Delete Profile + Cleanup Data
- `FirestoreService.deletePersonaData(personaId)` — deletes cloud doc + local cache
- `FirestoreService.deleteCustomPersona(personaId)` — deletes from custom_personas + data

### 9. Custom Persona Firestore Sync
- `saveCustomPersona(Map)` — saves to `custom_personas/{uid}`
- `loadCustomPersonas()` — loads from Firestore
- `deleteCustomPersona(id)` — removes from Firestore + persona data

### 10. Legacy Chat Migration
- `migrateLegacyChats(waifuId)` — moves `chats/{uid}` → `chats_{waifuId}/{uid}`
- Runs once on startup in `_loadPersonaAndSmartSettings()`
- Idempotent — safe to call multiple times

### 11. Version Dynamic
- `premium_drawer.dart` reads `PackageInfo.fromPlatform().version`
- Displays `{waifuName} v{version}` — no more hardcoded `v9.3`

---

## ❌ NOT YET DONE

### 🔴 HIGH PRIORITY

#### A. Profile Selection Right After Login
**Current flow:** Login → Onboarding check → ProfileSetupPage (Phase 1: name/gender → Phase 2: pick waifu) → Chat
**Expected flow:** Login → Pick Waifu IMMEDIATELY → Chat

- After successful sign-in/sign-up, show `CompanionSelectionPage` BEFORE entering main chat
- Skip Phase 1 (name/gender) — not needed at login
- First-time users pick their waifu right after auth
- Returning users skip this (already have a saved persona)
- **Files to modify:**
  - `lib/screens/utilities/login_screen.dart` — after `signInWithEmailAndPassword` / `createUserWithEmailAndPassword`, navigate to `CompanionSelectionPage`
  - OR `lib/main.dart` — after auth check, if no persona saved yet, force `CompanionSelectionPage` before chat

#### B. Dynamic Launcher Icon (Home Screen Icon Changes Per Waifu)
**Current state:** Launcher icon is hardcoded to `ic_launcher.png` (Zero Two) at build time
**Expected:** When user selects Rem, the home screen icon changes to Rem's icon. Same for all 4 waifus.

**Implementation plan:**
1. **Generate mipmap resources** for each waifu:
   - Copy `assets/img/<id>/app_icon.jpg` → `android/app/src/main/res/mipmap-<density>/ic_launcher_<id>.png` (all 5 densities: mdpi, hdpi, xhdpi, xxhdpi, xxxhdpi)
   - Keep `ic_launcher.png` as default (Zero Two)
2. **Add activity-aliases** in `AndroidManifest.xml` (one per waifu):
   ```xml
   <activity-alias android:name=".IconZeroTwo" android:enabled="true" android:icon="@mipmap/ic_launcher_zero_two" android:targetActivity=".MainActivity">
     <intent-filter><action android:name="android.intent.action.MAIN"/><category android:name="android.intent.category.LAUNCHER"/></intent-filter>
   </activity-alias>
   <activity-alias android:name=".IconRem" android:enabled="false" android:icon="@mipmap/ic_launcher_rem" android:targetActivity=".MainActivity">...</activity-alias>
   <activity-alias android:name=".IconCelty" android:enabled="false" android:icon="@mipmap/ic_launcher_celty" android:targetActivity=".MainActivity">...</activity-alias>
   <activity-alias android:name=".IconMikasa" android:enabled="false" android:icon="@mipmap/ic_launcher_mikasa" android:targetActivity=".MainActivity">...</activity-alias>
   ```
3. **Platform channel** (`com.o2waifu/icon_switcher`) in `MainActivity.kt`:
   - `enableAlias(aliasName: String)` — disables all aliases, enables the requested one
   - Uses `PackageManager.setComponentEnabledSetting()` to toggle
4. **Flutter service** `LauncherIconService`:
   - `switchIcon(waifuId: String)` — calls platform channel
   - Called from `WaifuProfileApplier.apply()` on persona switch
5. **iOS**: Not supported at runtime (Apple restrictions). Launcher icon stays as default on iOS.

**Files to create/modify:**
- `android/app/src/main/AndroidManifest.xml` — add 4 activity-aliases
- `android/app/src/main/res/mipmap-*/ic_launcher_rem.png` etc. — generated icons
- `android/app/src/main/kotlin/.../MainActivity.kt` — add method channel handler
- `lib/services/launcher_icon_service.dart` — new Flutter service
- `lib/services/waifu_profile_applier.dart` — call `LauncherIconService.switchIcon()` on apply

#### C. Dynamic App Name (Label Under Icon)
**Current state:** App name hardcoded as `"Zero Two"` in `AndroidManifest.xml`
**Expected:** App name changes to match selected waifu (e.g., "Rem", "Celty")

**Implementation plan:**
- Android: Use `PackageManager.setApplicationLabel()` via platform channel (same channel as icon)
- Note: Some Android launchers cache the label and may not update immediately — requires app restart or launcher refresh
- iOS: Not possible at runtime (Apple restriction)

**Files to modify:**
- `android/app/src/main/kotlin/.../MainActivity.kt` — add `setAppName(name: String)` handler
- `lib/services/launcher_icon_service.dart` — add `switchName()` method
- `lib/services/waifu_profile_applier.dart` — call on apply

#### D. Remaining Hardcoded `assets/img/zero_two` Fallbacks (6 places)
These files still default to Zero Two asset paths instead of resolving from `WaifuProfiles.current`:

| File | Line | Current | Fix |
|------|------|---------|-----|
| `settings_provider.dart` | 128 | `selectedOutfit = 'assets/img/zero_two/bg.jpg'` | Use `WaifuProfiles.current.outfit` |
| `settings_provider.dart` | 447 | `?? 'assets/img/zero_two/bg.jpg'` | Use `WaifuProfiles.current.outfit` |
| `proactive_worker.dart` | 296 | `String waifuIcon = 'assets/img/zero_two/avatar.jpg'` | Already reads prefs above — remove redundant default |
| `proactive_worker.dart` | 308 | `waifuIcon = 'assets/img/zero_two/avatar.jpg'` | Already handled — remove dead else branch |
| `proactive_worker.dart` | 314 | `rootBundle.load('assets/img/zero_two/avatar.jpg')` | Use `waifuIcon` variable (already set above) |
| `proactive_engine_service.dart` | 251 | `rootBundle.load('assets/img/zero_two/avatar.jpg')` | Use prefs-resolved icon path |

#### E. Hardcoded Colors — 70+ files, 400+ instances (THE BIG ONE)
**Every screen uses Zero Two's palette.** When user picks Rem (blue), buttons/accents/gradients are still pink. Must replace ALL with `tokens.primary`, `Theme.of(context).colorScheme.primary`, or `WaifuProfiles.current.accentColor`.

**🔴 CRITICAL (core UI — affects every screen):**

| File | Lines | Colors | Instances |
|------|-------|--------|-----------|
| `o2_premium_kit.dart` | 14-21 | `O2Colors.neonPink/Cyan/Purple/Gold` — master palette definition | 8 |
| `inner_thoughts_bubble.dart` | 79-172 | `Color(0xFFBB52FF)` purple + dark backgrounds | 6 |
| `error_boundary.dart` | 110-213 | `Color(0xFFFF0057)` + `Color(0xFFAA00FF)` gradients | 4 |
| `o2_background_engine.dart` | 32-78 | `Color(0xFFFF0057)` in aurora/particle palettes | 4 |
| `holographic_card.dart` | 31-34 | Pink/Cyan/Purple gradient defaults | 4 |
| `optimized_background.dart` | 311-335 | Particle colors (sakura pink, ember orange, leaf green) | 4 |
| `shimmer_loading.dart` | 23-24 | `Color(0xFF1A1A2E)` / `Color(0xFF2A2A4E)` base/highlight | 2 |

**🔴 HIGH (frequently visible widgets):**

| File | Lines | Colors | Instances |
|------|-------|--------|-----------|
| `about_page.dart` | 191-1021 | `Colors.pinkAccent/purpleAccent/cyanAccent` throughout | 30+ |
| `zero_two_welcome_card.dart` | 109-263 | `Color(0xFFFF4D8D)` + `Color(0xFF9B59B6)` | 12 |
| `chat_header_area.dart` | 239-251 | `Colors.pinkAccent` heart badge | 5 |
| `premium_drawer.dart` | 179-609 | `Colors.pinkAccent` + `Color(0xFFFF4081)` | 3 |
| `chat_dashboard.dart` | 35-37 | `Color(0xFFFF4081)` + `Color(0xFFAA00FF)` role colors | 2 |
| `app_lock_wrapper.dart` | 271-439 | `Colors.pinkAccent` + `Color(0xFF9B59B6)` | 6 |
| `milestone_celebration.dart` | 117-190 | Pink + purple gradients | 5 |
| `liveliness_widgets.dart` | 167-1047 | `Color(0xFFFF4FA8)` + `Color(0xFFBB52FF)` emotion colors | 15 |
| `anime_visual_effects.dart` | 78-403 | `Colors.pinkAccent` + gradient colors | 3 |
| `frosted_glass_card.dart` | 66 | `Colors.pinkAccent` default glow | 1 |
| `best_records_display_widget.dart` | 143-288 | `Colors.pinkAccent` | 3 |
| `empty_chat_state.dart` | 42 | `Colors.pinkAccent` fallback | 1 |
| `theme_animation_helpers.dart` | 504 | `Colors.pinkAccent` cursor | 1 |
| `screenshot_capture.dart` | 82-95 | Pink/purple gradient | 2 |
| `error_boundary.dart` | 191-213 | `Color(0xFFFF0057)` + `Color(0xFFAA00FF)` | 4 |
| `particle_effects_engine.dart` | 354 | `Color(0xFFFFB7C5)` sakura | 1 |
| `o2_map_widget.dart` | 314-404 | `Color(0xFFFF0057)` heatmap/marker | 4 |
| `premium_animations.dart` | 200 | `Colors.pink` confetti | 1 |
| `launcher/calendar_preview_widget.dart` | 80 | `Colors.pink` event dot | 1 |
| `launcher/music_viz_widget.dart` | 31-50 | `Colors.pink` visualization | 2 |

**🔴 HIGH (login + onboarding — first impression):**

| File | Lines | Colors | Instances |
|------|-------|--------|-----------|
| `login_screen.dart` | 201-612 | `Color(0xFFFF0057)` + `Color(0xFFAA00FF)` gradients | 15 |
| `onboarding_flow.dart` | 21-33 | `Color(0xFFFF0057)` + `Color(0xFFAA00FF)` | 2 |
| `theme_switcher_page.dart` | 89-108 | `Color(0xFFFF4081)` accent returns | 2 |
| `theme_accent_page.dart` | 23 | `Color(0xFFFF4081)` accent in list | 1 |

**🔴 HIGH (feature screens — 400+ total instances):**

| Folder | Files | Total Instances |
|--------|-------|----------------|
| `screens/games/` | 15+ files | 80+ (`Colors.pinkAccent` everywhere) |
| `screens/social/` | 12+ files | 60+ (memory, relationship, love pages) |
| `screens/wellness/` | 10+ files | 30+ (sleep, study, mood, pomodoro) |
| `screens/ai_tools/` | 8+ files | 25+ (writing, poem, journal) |
| `screens/ai_advanced/` | 4+ files | 10+ (therapist, fashion, conversation) |
| `screens/utilities/` | 15+ files | 50+ (couples, star map, voice call, drawer) |
| `screens/media/` | 4+ files | 10+ (manga, web streamers) |
| `screens/rituals/` | 2+ files | 15+ (diary, quote) |
| `screens/financial/` | 3+ files | 5+ |
| `screens/memory_ai/` | 1+ file | 4+ |
| `screens/creative/` | 1+ file | 4+ |
| `screens/admin/` | 2+ files | 5+ |

**Fix strategy:**
1. Create a `AppThemeTokens` helper that exposes `primary`, `secondary`, `accent` from current theme
2. Replace all `Colors.pinkAccent` → `tokens.primary`
3. Replace all `Color(0xFFFF0057)` → `tokens.primary`
4. Replace all `Color(0xFFFF4D8D)` → `tokens.primary`
5. Replace all `Color(0xFF9B59B6)` → `tokens.secondary`
6. Replace all `Color(0xFFBB52FF)` → `tokens.secondary`
7. Replace all `Color(0xFFAA00FF)` → `tokens.secondary`
8. Replace all `Color(0xFFFF4081)` → `tokens.primary`
9. Replace all `Color(0xFFFF4FA8)` → `tokens.primary`
10. Replace all `Color(0xFFE91E8C)` → `tokens.primary`
11. Keep semantic colors (green=success, red=error, yellow=warning) as-is

#### F. Hardcoded Dark Background Colors (~15 files)
These use hardcoded dark colors instead of `theme.scaffoldBackgroundColor`:

| File | Lines | Hardcoded |
|------|-------|-----------|
| `time_machine_page.dart` | 44,63 | `Color(0xFF0A0012)`, `Color(0xFF05000A)` |
| `personal_dlp_page.dart` | 47 | `Color(0xFF05000A)` |
| `life_search_page.dart` | 55 | `Color(0xFF05000A)` |
| `internet_doctor_page.dart` | 34 | `Color(0xFF05000A)` |
| `god_mode_page.dart` | 60,64 | `Color(0xFF05000A)` |
| `why_engine_page.dart` | 43 | `Color(0xFF05000A)` |
| `simulator_page.dart` | 39,41 | `Color(0xFF05000A)` |
| `launcher_shell.dart` | 118 | `Color(0xFF05000A)` |
| `sleep_story_page.dart` | 142 | `Color(0xFF0D0018)` |
| `pomodoro_page.dart` | 208 | `Color(0xFF0A0808)` |
| `mood_tracker_page.dart` | 211 | `Color(0xFF0A0B14)` |
| `mood_tracking_page.dart` | 165 | `Color(0xFF6C1B7A)`, `Color(0xFF1A0D2E)` |
| `focus_timer_page.dart` | 164 | `Color(0xFF0D0018)` |
| `memory_stack_page.dart` | 145 | `Color(0xFF080C18)` |
| `writing_helper_page.dart` | 137 | `Color(0xFF0A0612)` |

**Fix:** Replace with `Theme.of(context).scaffoldBackgroundColor` or `tokens.background`.

#### G. Hardcoded Name Strings in UI (5 files)
| File | Line | Hardcoded | Fix |
|------|------|-----------|-----|
| `waifu_voice_call_screen.dart` | 19 | default `waifuName = 'Zero Two'` | Use `WaifuProfiles.current.name` |
| `onboarding_flow.dart` | 25 | `'Zero Two stays ready...'` | `'${WaifuProfiles.current.name} stays ready...'` |
| `card_battle_page.dart` | 200 | `'Zero Two'` enemy label | Use `WaifuProfiles.current.name` or game enemy concept |
| `life_advice_page.dart` | 31 | `{'label': 'Zero Two', ...}` | `{'label': WaifuProfiles.current.name, ...}` |
| `chat_header_area.dart` | 239-251 | `Colors.pinkAccent` heart badge | Use `tokens.primary` |

#### H. Notifications Not Fully Synced Per Character
**Current state:** Notification avatar (large icon) resolves per waifu ✅ but everything else is hardcoded Zero Two pink.

**Issues in `proactive_worker.dart`:**
| Line | Hardcoded | Fix |
|------|-----------|-----|
| 250 | Channel ID `'zero_two_checkin_v2'` | Use `'${waifuId}_checkin_v2'` per persona |
| 251 | Channel name `'Zero Two Messages'` | Use `'${waifuName} Messages'` |
| 258 | LED color `Color(0xFFFF0057)` pink | Use waifu's accent color |
| 332 | Notification color `Color(0xFFFF4FA8)` pink | Use waifu's accent color |
| 333 | LED color `Color(0xFFFF4FA8)` pink | Use waifu's accent color |
| — | `notification.gif` not used | Use `WaifuProfiles.current.notificationGif` as BigPicture expanded style |

**Issues in `proactive_engine_service.dart`:**
| Line | Hardcoded | Fix |
|------|-----------|-----|
| 281 | Channel ID `'zero_two_checkin_v2'` | Use waifu-scoped channel ID |
| 289 | Color `Color(0xFFFF4FA8)` pink | Use waifu's accent color |
| — | `notification.gif` not used | Use as BigPicture expanded notification image |

**Also:** Each persona should have its OWN notification channel so Android shows separate channel settings per waifu. Currently all share one channel → switching waifu doesn't change notification appearance until channel is recreated.

**Fix:**
1. Create per-waifu channel: `${waifuId}_checkin_v2` with name `${waifuName} Messages`
2. Use `WaifuProfiles.current.accentColor` for notification color + LED
3. Load `WaifuProfiles.current.notificationGif` as `BigPictureStyleInformation` image (the animated GIF shows as a static frame in notifications)
4. Delete old channel on persona switch so new one takes effect

### 🟡 MEDIUM PRIORITY

#### H. Game Content Data (8 files)
These games have hardcoded Zero Two as game content/characters. They work but show "Zero Two" regardless of selected persona. Low priority — cosmetic only.

| File | What's hardcoded |
|------|-----------------|
| `cosplay_guide_page.dart` | Zero Two cosplay entry in list |
| `life_advice_page.dart` | Zero Two as character option |
| `gacha_collector_page.dart` | Zero Two card in starter deck |
| `waifu_tier_list_page.dart` | Zero Two in tier list |
| `card_battle_page.dart` | "Zero Two" as enemy name |
| `boss_battle_page.dart` | Quiz answer "Zero Two" |
| `battle_cry_page.dart` | Zero Two in team roster |
| `mass_resurgence_page.dart` | Zero Two in team roster |

#### I. Theme Switcher Display Name
- `theme_switcher_page.dart:44` — returns `'Zero Two'` for `AppThemeVariant.zerTwo`
- This is the **theme's name** (like "Sakura", "Night Mode"), not a UI label
- Correct as-is — but could be made dynamic if you want the theme name to match the waifu

#### J. Multiple Personas Page
- `multiple_personas_page.dart:32` — static persona list with Zero Two as first entry
- This is a **feature page** listing all available personas, not a dynamic label
- Correct as-is

#### K. Voice Command Normalizer
- `voice_command_normalizer.dart` — hardcoded "zero two" in voice command patterns
- These are **wake word / command detection** strings, must match actual voice input
- Correct as-is unless you want voice commands to change per persona

#### L. Localized Strings (l10n)
- `app_en.arb`, `app_localizations.dart` — `"zeroTwo": "Zero Two"`
- These are **translation keys**, the string "Zero Two" is the English translation
- Correct as-is — l10n is for static translatable content

#### M. Per-Persona Theme Accent Override
- `WaifuProfileApplier` clears manual accent on switch (`setAccentColor(null)`)
- User can re-override accent after switching
- If you want each waifu to have a **locked** accent that can't be overridden, need to add logic

#### N. Custom Persona Prompt Routing
- `SystemPromptBuilder._buildSinglePersonaPrompt()` has legacy `switch` for old persona keys
- Custom personas route through `PersonaProvider` but their prompt is stored in `customPersonasList` pref
- Works but could be cleaner — custom persona prompts should come from Firestore

### H. Onboarding Flow Per-Persona
- `profile_setup_page.dart` — 2-phase setup (profile + companion)
- Currently defaults to Zero Two theme during setup
- Could show the selected waifu's theme/assets during onboarding

### I. Notification Channel Name
- `proactive_worker.dart` — notification channel hardcoded as `"o2_waifu_checkin"`
- Should include waifu name so notifications are visually distinct per persona
- Low priority — cosmetic

---

## 📋 BUILD PRIORITY ORDER

### Phase 1 — Core Identity (makes app feel different per profile)
1. **🔴 E. Hardcoded Colors — 70+ files, 400+ instances** — the BIG one, replace all pink with `tokens.primary`
2. **🔴 B. Dynamic Launcher Icon** — activity-aliases + platform channel + mipmap resources
3. **🔴 C. Dynamic App Name** — `PackageManager.setApplicationLabel()` via same channel
4. **🔴 H. Notifications synced per character** — per-waifu channel, accent color, notification.gif as big picture
5. **🔴 A. Login → Pick Waifu immediately** — first-time UX

### Phase 2 — Cleanup
6. **🔴 D. Hardcoded asset fallbacks (6 places)** — `settings_provider.dart`, `proactive_worker.dart`, `proactive_engine_service.dart`
7. **🔴 G. Hardcoded name strings (5 files)** — `waifu_voice_call_screen`, `onboarding_flow`, `card_battle`, `life_advice`
8. **🟡 F. Hardcoded dark backgrounds (~15 files)** — replace with `theme.scaffoldBackgroundColor`
9. **🟡 I. Game content data (8 files)** — make game rosters use current persona
10. **🟡 J. Onboarding theme** — show selected waifu's theme during setup
11. **🟡 K. Custom persona prompt from Firestore** — cleaner architecture
12. **🟢 L. Locked accent per waifu** — if desired
