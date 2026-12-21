# 📜 Changelog — O2-WAIFU Neural Companion

All notable changes, security enhancements, and major architectural releases for **O2-WAIFU** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [v1.2.1] — 2026-12-21

### Fixed
- **Voice/text mail command detection**: recognizes `mail/email/e-mail` and common speech typos (`makle`, `mial`, `maile`, `emial`), so phrases like "send me a mail" or "send makle..." now trigger the send-mail flow instead of being ignored.
- **"Send me a mail"** resolves to the saved owner email and asks for the message body when missing; vague requests like "send mail to this mail" now prompt for a recipient and body.

### Changed
- **Missed-call auto-reply (Call Monitor)**: replies are written in a cute, warm voice as the companion (owner's wife) introducing herself, telling the caller the owner missed the call, and asking if they needed something (e.g. "Hi, this is Zero Two, Sujit's wife~ ... Did you need something from Sujit?"). Keeps replies respectful and never claims to be an AI/bot/waifu.

---

## [v1.2.0] — LEO — 2026-12-20

### Major Release
- Mail Dashboard with sender/receiver identity, delivery metrics, recent mail, and inline template images.
- Gmail SMTP is the default mail provider; Resend and Brevo remain fallbacks.
- Launcher orb Settings action, one launcher entry, and fixed Dashboard / Phone Black Box layouts.
- CPU telemetry uses Android hardware CPU counters with fallback sources.
- AI provider fallback continues after Kilo and retries reasoning-only empty completions.

## [v0.2.22] — 2026-12-20

### Call Monitor and AI Reliability
- Missed-call handling now works from both notification-listener components, with component-accurate Notification Access checks.
- Call-monitor replies use the active companion identity and owner profile name/gender, ask what happened instead of whether the owner is okay, and dedupe repeated calls from the same number.
- AI requests retry reasoning-only empty completions with a larger token budget instead of treating HTTP 200 as a failure.

### Launcher and Telemetry
- Fixed infinite-width `TextButton` layouts that rendered the dashboard and Phone Black Box as black screens.
- Added a Settings action to the launcher orb and removed the duplicate launcher entry.
- CPU telemetry now uses Android hardware CPU counters with frequency/load/process fallbacks.

## [Unreleased] — 2026-12-18

### AI Chat Rule Following
- Switched Kilo's default from Nemotron 3.5 Lightning to Nemotron 3.5 Super VL and migrated stored Lightning selections.
- Enabled Kilo model reasoning, lowered sampling temperature, and moved explicit custom chat rules after companion profile guidance.
- Updated the Kilo model picker and fallback to currently available free models.

## [Unreleased] — 2026-12-12

### 🎙️ Keyless Voice Stack Rebuild (Chat / STT / TTS)
- **Chat — Kilo AI Gateway primary**: anonymous free models (`nvidia/nemotron-3.5-lightning:free` with thinking disabled, ~0.8–1.4s measured replies), `nemotron-3.5-super-vl:free` fallback, then Groq/offline. New `lib/services/ai/kilo_gateway_service.dart`; configure via `AI_PROVIDER` / `KILO_MODEL` in `.env`.
- **Chat — OpenRouter Dolphin Venice (optional)**: new `lib/services/ai/openrouter_service.dart` (`OPENROUTER_API_KEY` / `OPENROUTER_MODEL`); `AI_PROVIDER=openrouter` uses Dolphin first, otherwise fallback after Kilo. Skipped without a key.
- **Chat — Kilo model picker + AI Horde fallback**: Settings model picker (Lightning/Super-VL/Ultra 550B/Nano-Omni, persisted as `kilo_model_v1`); slow models get a 45s budget then fall back to Lightning. Keyless AI Horde (`lib/services/ai/ai_horde_service.dart`, anonymous key) runs as last cloud fallback before Groq/offline.
- **TTS — Microsoft Edge neural voices (`flutter_edge_tts`)**: replaced Groq Orpheus in `TtsService`. All 315 voices browsable in Settings → VOICE & ASSISTANT → **Audio Voice Selector** (search, language + Female/Male filters, tap-to-preview with self-intro line, tap-to-select). Legacy presets auto-map via `EdgeTtsVoiceCatalog`. Playback **streams** (starts on first chunk, ~0.8s measured) and caches for instant repeats; voice list preloads at startup.
- **STT — `speech_to_text`**: replaced record→Groq Whisper and Gladia paths (both removed, incl. `gladia_stt_service.dart` and Groq wake verification). Live partial + final results from the Android system recognizer; no key, no upload.
- **Echo-loop fixes**: completion guard no longer fires early on long replies (8–120s window); auto-listen waits 800ms after speech ends; transcripts matching our own spoken text are dropped as self-echo.
- **Companion wizard**: Next button always visible/tappable with explanatory messages and step hints (create + edit flows).
- **Verified**: `flutter analyze` clean; full suite **2247 tests passed** (new `edge_tts_voice_catalog_test`).

> Android background foreground-service (Kotlin) wake replies still use the legacy endpoint; foreground chat/settings/previews/voice notes use the new stack.

---

## [v0.2.21] — 2026-11-15

### 🌸 Hot Nun Live2D & Neural Companion System
- **Hot Nun Primary Live2D Rig**: Bundled high-fidelity Hot Nun Live2D Cubism 3 model (`HotNUN.moc3`, 2048x2048 texture atlas, physics3, and display info).
- **Interactive Touch & Gaze Tracking**: Full native JNI + Kotlin + Dart method channel integration in `live2d_flutter`, tracking head pitch/yaw (`ParamAngleX/Y`) and pupil gaze (`ParamEyeBallX/Y`).
- **Head-Pat Stroke Detection**: Dynamic touch gesture recognition on avatar's head region ($y \le 0.32$, $0.20 \le x \le 0.80$) triggering happy smile parameters (`ParamEyeLSmile`, `ParamEyeRSmile`, `ParamMouthForm`, `ParamAngleZ`), haptic impact, and affection points.
- **Idle Gaze Saccades**: Organic random eye and head saccades every 3.6s when untouched for > 4s.
- **LLM Bracketed Emotion Tags**: Neural Groq LLM responses begin with bracketed emotion tags (`[happy]`, `[blush]`, `[pout]`, `[smug]`, `[surprised]`, `[wink]`, `[love]`, `[neutral]`), dynamically morphing eyebrows, cheeks, smile, and head tilt with automatic 5.5s neutral decay.
- **Hands-Free ONNX Wake-Word ("Hey Zero Two")**: Real-time 3-stage ONNX audio pipeline (`melspectrogram.onnx`, `embedding_model.onnx`, `zerotwo.onnx`) with double haptic pulse, animated expansion, and clean audio stream handoff between ONNX and Whisper STT.
- **Proactive Ambient Companionship**:
  - Charger connection reaction (`BatteryState.charging` → happy smile + `+1 Affection (Power Connected)`).
  - Low battery alert ($\le 15\%$ → pout reaction + charger plug-in reminder).
  - Daily morning greeting (6:00 AM – 10:00 AM → TTS spoken greeting + `+10 Affection (Morning Greeting)`).
- **Affection & Intimacy Milestones**:
  - Real-time relationship status tier chip in header (`Newlyweds 💍`, `Sweet Spouses 💕`, `Soulmates 💖`, `Beloved Husband 👑`).
  - Dynamic intimacy injection into AI system prompt based on earned affection level and points.
  - Floating animated affection toast badges for all reward events.

---

## [Unreleased] — 2026-11-11

### 🛡️ Security & Supply-Chain Fortress Overhaul
- **Added GitHub CodeQL Analysis (`.github/workflows/codeql.yml`)**: Automated SAST engine scanning workflows, Python tools, and web code for CWE vulnerabilities.
- **Added TruffleHog Deep Secret Scan (`.github/workflows/secret_scan.yml`)**: Continuous Git commit and PR credential scanning matching 800+ secret patterns.
- **Added Google OSV Vulnerability Scanner (`.github/workflows/osv_scan.yml`)**: Scans dependencies against Google's global `osv.dev` database with SARIF reporting.
- **Added CycloneDX & SPDX SBOM Generator (`.github/workflows/sbom.yml`)**: Automated Software Bill of Materials generation meeting EO 14028 cybersecurity compliance.
- **Added Sigstore Cryptographic Build Attestation (`.github/workflows/release.yml`)**: Releases are signed with immutable cryptographic provenance.
- **Added PR Defense & Anti-Tampering Shield (`.github/workflows/pr_defense.yml`)**: Blocks PRs leaking secrets or modifying critical workflows.
- **Added CODEOWNERS Governance (`.github/CODEOWNERS`)**: Requires `@Sujit-O2` explicit sign-off on all incoming Pull Requests.
- **Added Local Pre-Commit Security Guard (`tool/pre_commit_security_hook.sh`)**: Intercepts secrets and bugs in <3s locally before commits are saved.
- **Added Flutter Bug Hunter Engine (`tool/bug_hunter.py`)**: Custom static analysis catching unmounted `setState` across async gaps and controller memory leaks.
- **Added Public Readiness Auditor (`tool/verify_public_readiness.py`)**: Exhaustive pre-flight verification ensuring repository safety for public deployment.
- **Restored Play Store Size Budget Monitor (`tool/check_size_budget.py`)**: Guarantees asset payload stays under 120 MB in CI release builds.
- **Added Automated Stale Bot (`.github/workflows/stale.yml`)**: Closes abandoned issues and PRs automatically.
- **Added Automated Release Drafter (`.github/workflows/release_notes.yml`)**: Generates structured release notes on version tags.

### 🌸 Features & UI
- **2D Companion Fallback Expressions**: Added live companion expression overlays and emotion reactivity for 2D fallback mode.
- **2D Mode SharedPreferences Persistence**: Persists user's 2D/3D companion preference across app restarts.
- **VRM Spatial Raycasting**: Projected head bounding raycast within 0.3 units for realistic touch and gaze follow.
- **Interactive Alter Egos Table**: Centered visual matrix with custom CSS badges and sleep avatar banner.

### ⚖️ Legal & Governance
- **Official Proprietary License (`LICENSE`)**: Formal all-rights-reserved source code agreement prohibiting unauthorized distribution, decompilation, and AI training.
- **Security & DMCA Policy (`SECURITY.md`)**: Responsible vulnerability disclosure and DMCA copyright infringement notice.

### Settings, Profile & Voice Routing (2026-11-21)
- **Live Settings Search**: Added registry-backed, case-insensitive search across real settings with partial matching, ranked results, clear/empty states, route navigation, and keyed section anchors for in-page jumps.
- **My Profile Management**: Replaced the bare profile screen with a real account-management UI: gallery avatar picker with permission/error handling, username persistence, input validation, account creation info, edit/save/cancel flow, and drawer identity refresh.
- **Profile Summary in Settings**: Added an account card showing the current name, username/email, join date, and public-profile shortcut alongside the existing My Profile tile.
- **Voice & App Resolution**: Added conversation intent classification and app-registry resolution with alias scoring, ambiguity handling, and wiring through the voice fast-path and native launcher.
- **Verification**: `flutter analyze` is clean and targeted settings/route tests pass; fixed app-registry and open-app compile errors found during full-project validation.

### Companion Quick Actions — Avatar Launcher (2026-11-21)
- **Existing Avatar as Launcher**: Tapping the Zero Two avatar already in the chat composer now toggles a compact quick-action panel directly above the input. The avatar image, size, and resting appearance are unchanged; long-press still opens the assistant overlay.
- **Horizontal Animated Menu**: 31 supported shortcuts are grouped into Character, Games, Surprise, Voice, Effects, and More rows with horizontal scrolling, staggered fade/scale entrance, category filtering, an expandable “All” row, and tap-outside/Android-back dismissal.
- **Reused Companion Systems**: Shortcuts drive existing features only — mood/expression engines and particle effects, in-chat AI prompts and mini-games, full-screen game routes, voice/tts lip-sync, emotional-moment events, and the existing assistant overlay. No duplicate voice or game engine was introduced.
- **Modular Registry**: `lib/features/companion_actions/` defines a stable ID catalogue, metadata, and a central `CompanionActionRegistry`; chat registers handlers at runtime and the input bar only reads from the registry, so new shortcuts can be added without editing the composer.
- **Customization & Persistence**: New **Settings → Companion Quick Actions** section controls which actions are enabled, pinned, reordered, and labeled, plus animation speed, haptics, and auto-close. Choices persist locally through `SettingsRepository`/`PrefsCache` and reload at app bootstrap.
- **Pending Features Clearly Marked**: Pose and pose-transition shortcuts remain non-executable with `SOON` badges and explanatory snackbars instead of dead buttons.
- **Verification**: `flutter analyze` is clean; new registry/settings/launcher tests in `test/features/companion_actions/` pass. Full `flutter test` passes 2,157 tests with one unrelated pre-existing asset-allowlist failure.

---

## [v8.0.0] — 2026-10-19
- **Three.js 3D VRM Spatial Presence**: Real-time 3D avatar rendering with spring-bone physics and hair dynamics.
- **Google ARCore Room Projection**: Augmented reality companion placement on detected ground planes.
- **Sub-200ms Voice Pipeline**: Groq Whisper STT + local ONNX neural voice streaming.
- **18-Layer Consciousness Engine**: State-aware emotional matrix with multi-character isolated brain partitions.
- **SQLCipher AES-256 Storage**: Offline-first biometric vault and zero-knowledge encrypted secret notes.
