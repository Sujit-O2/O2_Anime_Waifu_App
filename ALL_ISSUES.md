# O2 Anime Waifu App - Complete UI & Logic Issue Audit

> **Generated:** July 25, 2026  
> **Last Updated:** Aug 29, 2026 — cleaned: DONE rows removed (batch A-D v2)
> **Codebase:** `lib/` (200+ Dart files across screens, services, widgets, models, config, core, utils)  
> **Total Issues Found:** 332  
> **Issues Fixed:** 207 (archived - removed from this file)
> **Issues Remaining:** 92 (only NOT DONE shown below)
> **Issues N/A (file removed):** 24

## 1.4 Low Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 59 | `core/base_repository.dart` | 259-281 | `UserRepository`/`MessageRepository` are example implementations | Remove or move to test | NOT DONE |

---

# PART 2: SCREENS

## 2.3 Medium Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 115 | `admin/discord_integration_panel_page.dart` | 68 | **Hardcoded user ID `'user123'`** | Use `FirebaseAuth.instance.currentUser?.uid` | NOT DONE |
| 116 | `admin/cloud_sync_page.dart` | 162-180 | **Fake sync** — `Future.delayed(2s)` | Implement real sync or mark as stub | NOT DONE |

## 2.4 Low Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 118 | `launcher/o2_launcher_home.dart` | 2081-2098 | Redundant if-else chain — all branches do same thing | Simplify to single call | NOT DONE |
| 123 | `wellness/mood_tracker_page.dart` | 106-137 | UI updated before async save — may show lost data | Show loading indicator | NOT DONE |
| 124 | `wellness/focus_timer_page.dart` | 64-68 | `ScaffoldMessenger` without `mounted` check | Add `if (!mounted) return;` | NOT DONE |
| 125 | `wellness/sleep_mode_page.dart` | 70 | Force-unwrap `child!` in time picker | Use `child ?? const SizedBox.shrink()` | NOT DONE |
| 126 | `games/tic_tac_toe_page.dart` | 49 | `_uid` creates new auth instance per access | Cache the UID | NOT DONE |
| 129 | `wellness/calorie_tracker_page.dart` | 51-53 | Date comparison using `startsWith` — fragile | Use proper DateTime comparison | NOT DONE |
| 130 | All timer pages | — | No persistent timer state across app backgrounding | Save timer state to SharedPreferences | NOT DONE |

---

# PART 3: SERVICES



## 3.4 Low Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 173 | `accessibility_service.dart` | 4, 50-51 | Hardcoded padding/border radius | Extract to constants | NOT DONE |
| 174 | `voice_response_service.dart` | 9 | `FlutterTts` never disposed | Add `dispose()` | NOT DONE |
| 175 | `voice_response_service.dart` | 19 | `getVoices` returns `Future<dynamic>` | Use typed API | NOT DONE |
| 176 | `personality_engine.dart` | 237-249 | `WaifuMood` enum has hardcoded colors | Move to theme constants | NOT DONE |
| 177 | `emotional_moment_engine.dart` | 59 | Unused `name` parameter | Remove or use | NOT DONE |
| 178 | `personality_evolution_service.dart` | 152 | Debug log prints List instead of count | Fix to `.length` | NOT DONE |
| 179 | `performance_monitoring_service.dart` | 23 | `'anonymous'` userId logged | Only log for authenticated users | NOT DONE |
| 180 | `voice_clone_training_service.dart` | 158-165 | Mock training implementation left in | Mark with TODO | NOT DONE |
| 181 | `anime_media/anime_service.dart` | 10 | Mutable static `currentSource` | Use dependency injection | NOT DONE |

---

# PART 4: WIDGETS

## 4.1 Critical Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 187 | `persona_creator.dart` | 94-103 | **`_savePersona` allows empty name/description** | Add validation | NOT DONE |

## 4.2 High Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 197 | `empty_chat_state.dart` | 82 | **Hardcoded chip background** | Use `theme.chipTheme` | NOT DONE |

## 4.3 Medium Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 209 | `premium_input_bar.dart` | 200-201 | `BackdropFilter` recomputes every frame | Cache blur | NOT DONE |
| 212 | `best_records_display_widget.dart` | 250 | Hardcoded `Color(0xFF17111E)` | Use theme | NOT DONE |
| 213 | `best_records_display_widget.dart` | 413 | Hardcoded `Color(0xFF0D0D1A)` | Use theme tokens | NOT DONE |
| 214 | `chat_dashboard.dart` | 62-64 | Hardcoded `TextStyle` without theme | Use `theme.textTheme.titleLarge` | NOT DONE |
| 215 | `o2_error_screen.dart` | 28 | Hardcoded `Color(0xFF0A0B14)` | Use theme | NOT DONE |
| 216 | `o2_error_screen.dart` | 122-146 | Debug info always shown | Gate on `kDebugMode` | NOT DONE |
| 217 | `premium_page_route.dart` | 81-82 | `exitAnimation` declared but never used | Remove | NOT DONE |
| 218 | `theme_animation_helpers.dart` | 256, 311 | Uses `3.14` instead of `math.pi` | Use `math.pi` constant | NOT DONE |
| 219 | `liveliness_widgets.dart` | 836-905 | **`StreakBadge` name conflicts** with `premium_ui_kit.dart` | Rename one | NOT DONE |
| 220 | `liveliness_widgets.dart` | 540 | Animation controller with 60s duration | Reduce duration | NOT DONE |
| 221 | `zero_two_welcome_card.dart` | 142-143 | Hardcoded asset path | Verify asset exists | NOT DONE |
| 222 | `premium_chat_bubble.dart` | 186-191 | `Placeholder` uses hardcoded color | Use theme tokens | NOT DONE |
| 223 | `premium_chat_bubble.dart` | 698 | Hardcoded gradient `Colors.purple.shade900` | Use theme tokens | NOT DONE |
| 224 | `screenshot_capture.dart` | 76 | `context.mounted` deprecated in Flutter 3.16+ | Use `mounted` from State | NOT DONE |
| 225 | `premium_input_bar.dart` | 288-295 | Emoji insertion fragile with negative `baseOffset` | Check `selection.isValid` | NOT DONE |
| 226 | `premium_ui_kit.dart` | 71-72 | `BackdropFilter` with small blur (4,4) | Make blur optional | NOT DONE |

## 4.4 Low Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 228 | `persona_creator.dart` | 109 | AppBar title not using theme | Use theme text style | NOT DONE |
| 229 | `premium_dialogs.dart` | 164 | `'Loading...'` not internationalized | Use l10n | NOT DONE |
| 231 | `premium_ui_kit.dart` | 206-213 | Hardcoded font size 14, weight w700 | Make configurable | NOT DONE |
| 232 | `main_bottom_nav.dart` | 21-42 | Static `_items` list | Make configurable | NOT DONE |
| 233 | `connectivity_banner.dart` | 135-136 | Hardcoded connection messages | Use l10n | NOT DONE |
| 234 | `inner_thoughts_bubble.dart` | 200 | `Future.delayed` no cancellation | Store timer; cancel in dispose | NOT DONE |
| 235 | `milestone_celebration.dart` | 80-81 | `Future.delayed` no cancellation | Store and cancel in dispose | NOT DONE |
| 236 | `premium_animations.dart` | 41 | `HeartBurstOverlay._entry` is static | Add debounce | NOT DONE |
| 238 | `particle_effects_engine.dart` | 568-569 | Static `_sakuraPath` shared mutable state | Consider instance-level | NOT DONE |
| 239 | `premium_ui_kit.dart` | 3 | Google Fonts used for every text widget | Cache TextTheme | NOT DONE |

---

# PART 5: MODELS / CONFIG / UTILS

## 5.1 High Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 244 | `utils/performance_utils.dart` | 49-53 | **`ImageCacheConfig` conflicts with `PerformanceConfig`** — sets different max sizes | Consolidate to one source of truth | NOT DONE |
| 246 | `utils/tts.dart` | 140 | **API key logged in debug** | Remove or redact | NOT DONE |
| 247 | `utils/load_wakeword_code.dart` | 248 | `unawaited(start())` swallows errors | Wrap in try-catch | NOT DONE |

## 5.2 Medium Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 249 | `config/app_themes.dart` | 189-196 | `appTokens` getter catches generic `Exception` | Catch specific type | NOT DONE |
| 251 | `config/new_premium_themes.dart` | 15-41 | Unused enums `NewAnimStyle`, `NewParticleType`, `NewTheme` | Integrate or remove | NOT DONE |
| 252 | `config/new_premium_themes.dart` | 78-233 | Duplicates theme data from `app_themes.dart` | Single source of truth | NOT DONE |
| 253 | `config/optimized_performance.dart` | 2 | Unused `rendering.dart` import | Remove import | NOT DONE |
| 254 | `config/optimized_performance.dart` | 78 | `canHandleHeavyAnimations` uses pixel count only | Add CPU/device-tier check | NOT DONE |
| 256 | `models/chat_message.dart` | 130 | `_parseTimestamp` treats int as millis but Firestore may send seconds | Check if `raw < 1e12` | NOT DONE |
| 257 | `models/anime_models.dart` | 4-23 | No `fromJson`/`toJson` — model is dead | Add serialization | NOT DONE |
| 258 | `models/manga_models.dart` | 30 | Hardcoded MangaDex URL | Move to constant | NOT DONE |
| 260 | `l10n/app_localizations.dart` | 7-12 | Translations hardcoded in Map — not using ARB | Migrate to `.arb` files | NOT DONE |
| 261 | `utils/o2_async_utils.dart` | 75-123 | `Debouncer`/`Throttler` duplicate `optimized_performance.dart` | Consolidate | NOT DONE |
| 262 | `utils/app_haptics.dart` + `utils/o2_haptics.dart` | — | Duplicate haptic utilities | Consolidate into one | NOT DONE |
| 264 | `utils/lazy_service_loader.dart` | 14-25 | No thread-safety for concurrent `init` | Add `_pending` map | NOT DONE |
| 265 | `utils/performance_utils.dart` | 8-45 | `AppTextStyles` uses `GoogleFonts` at class-load time | Use lazy initialization | NOT DONE |
| 266 | `utils/api_call.dart` | 440 | Error message exposes `response.body` | Log internally; show generic message | NOT DONE |
| 267 | `utils/api_call.dart` | 14 | Global `http.Client` never closed | Add `dispose()` | NOT DONE |
| 268 | `utils/smooth_animations.dart` | 102 | Long lists have very slow animations | Cap total animation duration | NOT DONE |
| 269 | `utils/load_wakeword_code.dart` | 31 | Singleton never cleared on `dispose()` | Set `_instance = null` | NOT DONE |

## 5.3 Low Issues

| # | File | Line | Issue | How to Solve | Status |
|---|------|------|-------|--------------|--------|
| 273 | `models/chat_message.dart` | 55 | `const Uuid().v4()` creates new instance each time | Use static instance | NOT DONE |
| 274 | `config/app_themes.dart` | 255-256 | Hardcoded labels `'YOU'` and `'ZERO TWO'` | Accept from l10n | NOT DONE |
| 275 | `config/app_themes.dart` | 185 | Top-level `_lerp` function | Make static method | NOT DONE |
| 276 | `config/performance_config.dart` | 18 | `listCacheExtentInt` duplicates existing constant | Remove | NOT DONE |
| 277 | `config/performance_config.dart` | 36 | `FilterQuality` imported but unused | Remove import | NOT DONE |
| 279 | `utils/stt.dart` | 17 | Naming `_rng` vs `_random` elsewhere | No change needed | NOT DONE |
| 280 | `utils/stt.dart` | 480 | File deletion fire-and-forget via microtask | Use proper async | NOT DONE |
| 283 | `utils/performance_utils.dart` | 57-76 | `PerformanceMonitor` has no cleanup | Add `reset()` method | NOT DONE |
| 284 | `utils/api_call.dart` | 188 | Modulo bias in API key selection | Use `Random.secure().nextInt()` | NOT DONE |
| 285 | `utils/api_call.dart` | 346-348 | Rate limit gives no retry indication | Return remaining cooldown | NOT DONE |
| 286 | `utils/tts.dart` | 92-104 | `_playerCompleteSub` may leak on recreate | Guard with null check | NOT DONE |
| 287 | `utils/tts.dart` | 234 | Arbitrary 100ms delay between stop/play | Document why | NOT DONE |
| 289 | `utils/o2_utils.dart` | 9-12 | Exports only 4 files | Consider exporting all | NOT DONE |
| 290 | `config/optimized_performance.dart` | 129 | `AnimatedBuilder` verify target Flutter version | Check version | NOT DONE |
| 291 | `utils/highlight_text.dart` | 29 | New `Paint` per span — minor GC pressure | Cache Paint | NOT DONE |
| 292 | `utils/o2_async_utils.dart` | 102-123 | `Throttler` duplicates one in `optimized_performance.dart` | Consolidate | NOT DONE |

---

# PART 6: ARCHITECTURAL / CROSS-CUTTING ISSUES

| # | Issue | Scope | How to Solve | Status |
|---|-------|-------|--------------|--------|
| 293 | **No internationalization (l10n)** — zero usage of ARB files; all strings hardcoded English | All 200+ files | Add `flutter_localizations` + ARB files | NOT DONE |
| 297 | **Widgets in services layer** — `AccessibleButton`, `AccessibleTextField`, `buildReplyChips`, `AdaptiveThemeWrapper`, `PinboardWidget`, `AchievementBadge`, `_LauncherSelectionDialog` | services/ | Move to `lib/widgets/` | NOT DONE |
| 300 | **No responsive design** — fixed pixel sizes, no `LayoutBuilder` for tablets | All screens | Add responsive breakpoints | NOT DONE |
| 301 | **Inconsistent error handling** — mix of `catch (_) {}`, `debugPrint`, and user-facing snackbars | All files | Standardize to `ErrorHandler` pattern | NOT DONE |
| 302 | **Missing `dispose()` on singletons** — `ProactiveAIService`, `RealWorldPresenceEngine`, `SimulatedLifeLoop` never cleaned up | services/ | Register with app lifecycle | NOT DONE |
| 303 | **No error states in UI** — most pages show loading → content, no error + retry | screens/ | Add `_error` state with retry button | NOT DONE |
| 305 | **Hardcoded API URLs** — Groq URL copy-pasted in 15+ files | ai_tools/ ai_advanced/ | Move to constants file | NOT DONE |
| 307 | **`part of main.dart` anti-pattern** — 8 files use `part of` tying to main.dart | utilities/ | Extract to standalone widgets | NOT DONE |
| 308 | **No error boundary wrapping** — none of the screen widgets have `ErrorWidget` | screens/ | Add `ErrorWidget.builder` | NOT DONE |

---