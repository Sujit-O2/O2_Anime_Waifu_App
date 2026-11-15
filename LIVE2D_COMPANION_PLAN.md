# O2 Waifu Companion — Live2D Migration Plan & Progress

> Status doc — what changed, why, and what's next.
> Last updated: 2026-11-14

---

## 🎯 The Goal

Your original ask: *"i want 3d but then waifu style need to be 2d like it can move but
then skin tone need to be 2d anime like"* → we tried fixing the **3D VRM** WebView
approach first, then you pivoted to **Live2D** (a pre-made anime model plugged straight
into Flutter), which is a **better fit**: it's genuinely 2D-anime-looking, moves, talks,
and has zero WebView bugs.

**Decision (yours):** `Live2D replaces VRM` — VRM fixes were landed first so the repo
stays green, then Live2D becomes the companion.

---

## ✅ Phase 1 — VRM bug fixes (DONE, committed)

Commit: `340cb316` on `feat/new-bug-fix-new-features`

Fixed the long-standing 3D companion bugs before pivoting:

| Bug | Root cause | Fix |
|---|---|---|
| Black screen | Asset server `documentRoot` was `./` → `rootBundle.load('assets/…')` never matched the `./assets/…` keys | `documentRoot: 'assets'`, URLs are now `http://127.0.0.1:8095/vrm/…` (`vrm_companion_service.dart`) |
| Whole-app lag on open | Overlay was mounted TWICE (launcher home + chat inside `IndexedStack`) → server bind race + two WebViews | Single instance mounted at `LauncherShell` level only |
| Not full-page | Overlay was a floating panel | Slides in from the right as a full page (280ms anim), stays alive Offstage when collapsed |
| No anime look | Materials were standard/Phong | `applyAnimeToonShading()` — MToon tightening + `MeshToonMaterial` conversion, anime gradient backdrop |
| Back button | Chat's `EmbeddedBackBridge` has ONE handler slot | `VrmCompanionOverlay.handleBack()` runs first in `LauncherShell._handleBack()` |

Also fixed during this phase: an extra `}` at line 1213 that closed the State class
early (92 analyzer errors → 0). Verified with `flutter analyze` (clean) +
`flutter test` (13/13 passed). Pre-commit hooks passed.

---

## 📦 Phase 2 — Model shootout (DONE)

You sent 3 zips. I unpacked, inspected moc3 versions, motion/expressions counts,
licenses, and APK weight:

| | **Kei** | **Lisette** ✅ | **镜流 Jingliu** |
|---|---|---|---|
| Source | Official Live2D sample | Fan rig (Pocket Mirror character) | Fan model (Honkai Star Rail) |
| moc3 version | v5 (newest) | v3 | v4 |
| Motions | 4 (lip-sync demos) | **21** (idle/walk/hello/jump/scissors…) | **0** ❌ |
| Expressions | 0 | **15** (angry/sad/shy/tear/frenzy…) | **0** ❌ |
| model3.json wired? | ✅ | ❌ **was missing Motions+Expressions — I registered them** | ✅ (nothing to play) |
| License | Official, app use allowed | Fan rig, credit required (no explicit license) ⚠️ | HoYoverse IP ❌ |
| APK weight | ~2MB | ~38MB | ~12MB |
| Lip-sync ready | Purpose-built | Standard `ParamMouthOpenY` present ✅ | — |

**Your pick: Lisette** ("use this as it supports all things") — most movements &
expressions. I flagged the license caveat (fan model — credit the rigger
`shiranui_bzw` + character `Pocket Mirror / AstralShiftPro`, see
`assets/models/lisette/` → original `READ_ME.txt` credits).

### What I did for Lisette
1. Copied full runtime → `assets/models/lisette/` (moc3, 4096 textures, physics,
   `Animations/`, `Expressions/`)
2. **Rewrote `Lisette.model3.json`** to register everything:
   - Motions: `Idle` (9), `Action` (9), `Expression` (3)
   - Expressions: all 15 (`angry`, `sad`, `shy`, `tear`, `frenzy`, `tongue_out`…)
   - Without this, `startMotion()`/`setExpression()` would silently fail
3. Verified params in `Lisette.cdi3.json`:
   `ParamMouthOpenY`, `ParamMouthForm`, `ParamEyeLOpen/R`, `ParamAngleX/Y/Z` — all
   standard lip-sync IDs present
4. Added to `pubspec.yaml`:
   - `live2d_flutter: 1.0.3` (pub.dev, BSD-3, Android min API 24 — your app is 24 ✅)
   - asset dir `assets/models/lisette/`
5. Removed the rejected Kei files (`assets/models/kei/`)
6. `flutter pub get` → OK ("Changed 1 dependency")

---

## 🗣️ Voice + lip-sync (ALREADY BUILT IN YOUR APP)

You asked whether the waifu's voice will move her mouth — **yes, and you already have
the whole pipeline**:

```
AI reply → TtsService / OnDeviceNeuralTtsService (her voice)
        → AvatarLipSyncService  ← wired at chat_home_page.dart:659
             ├─ setSpeechText()          → viseme per char (a/i/u/e/o + kana)
             ├─ updateSpeechProgress()   → mouth follows playback
             └─ setAudioAmplitudeEnvelope() → mouth matches real loudness
        → mouthOpen (0..1) + viseme weights
        → [NEW] Live2D setParameter('ParamMouthOpenY', value)  ← Kei/Lisette mouth
```

Existing service: `lib/services/avatar/avatar_lipsync_service.dart` (312 lines,
supports English vowels + full Japanese kana, amplitude envelope, 90ms tick loop).
The VRM overlay already listened to it — the Live2D overlay will do the same, mapped
onto `ParamMouthOpenY` / `ParamMouthForm`.

---

## ✅ Phase 3 — DONE (verified: `flutter analyze` clean, all 2146 tests green)

- [x] Study `live2d_flutter` API from pub cache (`Live2DViewController`,
      `loadModel`, `startMotion(group:, index:, priority:)`, `setExpression`,
      `setParameter`, `setRenderingPaused`, `Live2DViewState`)
- [x] Study existing `VrmCompanionOverlay` UX to mirror it (draggable chip →
      full page slide-in → back handling → keep-alive)
- [x] **Vendored `live2d_flutter` 1.0.3** into `packages/live2d_flutter/` — the
      pub.dev archive omits its declared `assets/web/*` (broke asset bundling
      for every consumer); web runtime rebuilt offline from `web_runtime/`,
      provenance in `README.vendor.md`, root pubspec uses the path dependency.
- [x] **Created `lib/widgets/live2d/live2d_companion_overlay.dart`**:
      - Same UX: draggable chip (tap → full page from right), `handleBack()` static
      - `Live2DView` + controller; loads `assets/models/lisette/Lisette.model3.json`
      - Lip-sync via **expressions** (`ls_{mood}_{level}` composites, indices
        16–81) — NOT `setParameter` (its queue is wiped by `LoadParameters()`
        before render) and NOT motion restarts (they leak a `CubismMotion`/call)
      - Idle/mood expression from companion affect; tap → `Action` Wave one-shot
      - Error UI + retry, keep-alive via Offstage, `setRenderingPaused(true)` when
        collapsed or app backgrounded (lifecycle-aware)
      - **Perf/full-screen pass**: single stable tree (platform view never
        re-parented), engine ticks rebuild only scoped status dots, Offstage
        engages only after the slide-out dismisses, and `_fullScreen` is now
        truly edge-to-edge (model at 0,0,0,0 + floating control pill).
- [x] Mounted in `LauncherShell` (single shared instance, `handleBack()` wired)
      + `ChatHomePage` (gated `!embedInShell && _navIndex == 0`)
- [x] Credit notice (overlay dialog: AstralShiftPro / shiranui_bzw / Live2D Inc.)
      + `assets/ATTRIBUTION.json` ledger entries
- [x] `flutter analyze` clean + **all 2146 tests pass** (this branch) — commit
      pending your go-ahead (see `ISSUES_AND_FIXES.md` for the full fix ledger)

### Then (Phase 4 — later)
- [ ] Amplitude lip-sync tuning (mouth curve, smoothing)
- [ ] On-device test: open/close, back button, TTS talking, full screen, expressions
- [ ] Optionally retire VRM files (`assets/vrm/`, three.js web assets,
      `VrmCompanionService`) once Live2D is verified on device

---

## 📁 Key files

| File | Role |
|---|---|
| `lib/widgets/live2d/live2d_companion_overlay.dart` | **NEW — built, rewritten for perf/full screen** |
| `lib/widgets/vrm/vrm_companion_overlay.dart` | Old VRM overlay (kept for now, mount points being swapped) |
| `lib/services/avatar/avatar_lipsync_service.dart` | Existing lip-sync engine (reuse as-is) |
| `assets/models/lisette/` | Lisette runtime + wired `model3.json` |
| `pubspec.yaml` | `live2d_flutter: path: packages/live2d_flutter` + asset dirs |
| `lib/screens/home/launcher_shell.dart` | Single overlay mount + back handling |
| `lib/screens/chat/chat_home_page.dart:5854` | Chat mount (gated `!embedInShell`) |

---

## ⚠️ Notes / risks

1. **Lisette license**: fan-made — no explicit license. Credit required:
   character © AstralShiftPro (Pocket Mirror), rig © shiranui_bzw. Fine for personal/
   small use; if you ever publish commercially, double-check with the creator.
2. **38MB assets**: Lisette's 4096 textures dominate. If APK size bites, downscale
   to 2048 (≈6MB) — visual difference minimal at phone sizes.
3. **Native plugin**: `live2d_flutter` has Android native code → **full rebuild**
   needed (`flutter run` fresh), hot reload won't pick it up.
4. **Web platform**: would need network access to `cubism.live2d.com` for Cubism
   Core — Android is unaffected (bundled native SDK).
5. **Kei/Jingliu/Lisette zips** — deleted from the project root (model payload
   already extracted under `assets/models/lisette/`).
