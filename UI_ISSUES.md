# O2 Anime Waifu App — Outstanding UI Issues

> **Re-audited:** Aug 29, 2026 | **Scope:** `lib/`
> A full re-audit found ~120 of the original ~130 entries already resolved in code.
> Only the items below remain genuinely open (verified against the current source).

## Hardcoded Colors (systematic)
| Area | Issue | Fix |
|------|-------|-----|
| `lib/` (1737 `Color(0xFF...)`) | Hardcoded color literals project-wide | Introduce `AppColors`/`AppDesignTokens`; migrate screens & widgets |
| `widgets/best_records_display_widget.dart` | `Color(0xFF17111E)`, `Color(0xFF0D0D1A)` | Theme tokens |
| `widgets/chat_dashboard.dart` | `TextStyle` w/o theme, role colors | `textTheme`/`colorScheme` |
| `widgets/connectivity_banner.dart` | `Colors.redAccent/pinkAccent/white` | Theme colors |
| `widgets/reaction_picker_sheet.dart` | `Colors.transparent` + literals | Theme tokens |
| `widgets/milestone_celebration.dart` | `Colors.black54/white` | Theme colors |
| `widgets/screenshot_capture.dart` | `Colors.deepPurple/pinkAccent` | Theme colors |
| `widgets/waifu_background.dart` | `Colors.black` tint | Theme color |
| `config/app_themes.dart` | `Colors.white/pinkAccent` in snackBar | `colorScheme` |
| `widgets/launcher/*` (20+ files) | `Colors.white.withValues(...)` | `AppDesignTokens`/theme |
| `widgets/premium_chat_bubble.dart` (17) | Hardcoded colors (117,192-194,288,674) | Theme tokens |

## Accessibility
| Area | Issue | Fix |
|------|-------|-----|
| All files (only 41 `Semantics`) | Near-zero semantics | Add `Semantics` to interactive elements |

## Responsive Design
| Area | Issue | Fix |
|------|-------|-----|
| `screens/launcher/app_drawer_page.dart` | Fixed 4-col grid | `LayoutBuilder` |
| All screens | Fixed px, no breakpoints | Responsive breakpoints |

## Internationalization
| Area | Issue | Fix |
|------|-------|-----|
| `l10n/` | `.arb` exist but not wired everywhere; user-facing strings still hardcoded | Complete `.arb` rollout + `AppLocalizations` |

## Widget-Specific
| File | Line | Issue | Fix |
|------|------|-------|-----|
| `widgets/main_bottom_nav.dart` | 21–42 | Static `_items` list | Configurable |
| `widgets/premium_chat_bubble.dart` | 186–191 | `Placeholder` hardcoded color | Theme tokens |
| `widgets/liveliness_widgets.dart` | 836–905 | `StreakBadge` name collision | Rename one |

## Utils / Models
| File | Issue | Fix |
|------|-------|-----|
| `utils/performance_utils.dart` | `ImageCacheConfig` conflicts `PerformanceConfig` | Consolidate |
| `utils/api_call.dart` | Rate limit no retry indication | Return cooldown |
| `utils/api_call.dart` | `http.Client` not disposed at shutdown | Add `dispose()` (refresh closes stale) |
| `utils/smooth_animations.dart` | Slow long-list anims | Cap duration |
| `utils/performance_utils.dart` | `AppTextStyles` GoogleFonts at load | Lazy init |
| `utils/performance_utils.dart` | `PerformanceMonitor` no `reset()` | Add |
| `utils/o2_async_utils.dart` | `Debouncer`/`Throttler` dup | Consolidate |
| `utils/o2_extensions.dart` | `static` in extension ignored | Standalone fn |
| `utils/lazy_service_loader.dart` | No thread-safety | `_pending` map |
| `models/anime_models.dart` | No `fromJson`/`toJson` | Add/remove |
| `models/manga_models.dart` | Hardcoded MangaDex URL | Constant |
| `utils/o2_utils.dart` | Exports only 4 files | Export all |
| `config/optimized_performance.dart` | `canHandleHeavyAnimations` px only | CPU/tier check |
| `config/optimized_performance.dart` | `AnimatedBuilder` version check | Check version |
| `config/app_themes.dart` | `appTokens` catches generic `Exception` | Specific types |
| `config/app_themes.dart` | Top-level `_lerp` fn | Static method |
| `config/app_themes.dart` | Hardcoded `'YOU'`/`'ZERO TWO'` | l10n |
| All timer pages | No persistence across bg | `SharedPreferences` |
| `wellness/pomodoro_page.dart` | Cyclic ternary chain | List + index |
| `wellness/meditation_guide_page.dart` | Slider unbounded | `min`/`max` |
| `wellness/habit_tracker_page.dart` | O(n) streak per toggle | Cache/incremental |
| `wellness/hydration_nutrition_page.dart` | Hardcoded 2500/2000 | User-config |
| `wellness/health_dashboard_page.dart` | Hardcoded 10000 steps | User-config |
| `admin/discord_integration_panel_page.dart` | Hardcoded `'user123'` | `FirebaseAuth` UID |
| `ai_advanced/voice_conversation_page.dart` | Key via `String.fromEnvironment` | `dotenv` |
| `social/ai_pen_pal_page.dart` | Fake AI replies | Real service |
| `admin/cloud_sync_page.dart` | Fake `Future.delayed(2s)` | Real/labeled stub |

## Architectural
| Issue | Scope | Fix |
|-------|-------|-----|
| God objects | `_ChatHomePageState`(3500+), `o2_launcher_home`(2500+) | Extract to smaller files |
| `SharedPreferences` overuse | services/ | Migrate to SQLite |
| Inconsistent error handling | All files | `ErrorHandler` pattern |
| No error+retry states | screens/ | `_error` state + retry |
| Duplicate files | `mood_tracker`/`mood_tracking`, `cloud_sync`×2 | Consolidate |
| Hardcoded API URLs | `api.groq.com` ×20 | Centralize constants |
| `part of main.dart` | 16 files | Standalone widgets |
| No singleton `dispose()` | `ProactiveAIService`, `RealWorldPresenceEngine` | Lifecycle cleanup |
| Widgets in services layer | services/ | Move to `lib/widgets/` |

## LOW (remaining)
| File | Issue | Fix |
|------|-------|-----|
| `widgets/milestone_celebration.dart` | `Future.delayed` no cancel | Cancel in dispose |
| `widgets/premium_animations.dart` | `HeartBurstOverlay._entry` static | Debounce |
| `widgets/particle_effects_engine.dart` | Static `_sakuraPath` mutable | Instance-level |
| `widgets/premium_ui_kit.dart` | Google Fonts per widget | Cache `TextTheme` |
