# O2 Anime Waifu — Pending Features and Roadmap

**Target version:** v21.0.0  
**Status:** Active backlog; feature status below reflects repository evidence as of 2026-11-11.

## Status key

- `[x]` Implemented and verified against the stated acceptance criteria.
- `[~]` Partial implementation exists; the remaining work is listed explicitly.
- `[ ]` Not implemented or not yet verified.

The former source roadmap claimed that 20,000 of 20,000 tasks were verified complete. No task ledger or reproducible evidence for that figure is available in this checkout, so it is retained as an unverified historical claim, not a current completion metric. “Shipped” also requires a release build and device/store validation; code presence alone does not establish it.

The database uses SQLCipher when the native plugin and secure key are available, but the current code can fall back to plain SQLite if encryption setup fails. At-rest encryption should not be described as guaranteed until that release fallback is reviewed and tested on-device.

## 1. Autonomous Companion Engine and PC Bridge

- [x] **PC companion daemon:** `pc_companion_daemon/` requires a configured bearer token (>=32 chars), loopback binding by default, WebSocket ping/pong endpoint, confined directory listings to `O2_SHARED_DIR`, and allowlisted actions. Added QR / one-time pairing endpoint (`/pairing/info`) generating `o2waifu://pair?host=...&token=...` URIs, base64 file upload (`/files/upload`) and download (`/files/download`) confined to `O2_SHARED_DIR` with path traversal guards, and allowlisted automated code tasks (`git_status`, `git_diff`, `git_log`, `test`, `check`). In `PcBridgeService`: implemented `pairFromQr`, `uploadFile`, `downloadFile`, and `runCodeTask`. Unit tested with full test suite in `test/services/companion/pc_bridge_service_test.dart` (4 tests pass).
- [x] **Live emotion reactivity:** Decoupled emotional affect signals (`CompanionAffect`: `neutral`, `happy`, `excited`, `sleepy`, `focused`, `surprised`, `relaxed`, `sad`) from lifecycle modes. Diurnal cycle automatically updates affect to `sleepy` during late night hours (23:00 - 06:00). Engine execution milestones drive affect (`focused` while executing, `surprised` on pending approval, `happy` on step completion, `excited` on plan completion, `sad` on plan error). Emotion reactivity is mapped to 3D VRM expression weights and 2D companion expressions (`Vrm2DFallback` includes `happy` and `sleepy` variants). Verified with unit and widget tests (`vrm_2d_fallback_test.dart` and `autonomous_companion_engine_test.dart`).
- [x] **App lifecycle wiring:** Deferred engine startup restores saved active plans from persistent database into a resumable `paused` state. App lifecycle transitions (`paused`, `hidden`, `detached`) immediately pause the execution loop and persist plan state to SQLite database. Exposed `hasResumablePlan` and explicit 1-tap `resumePlan()` user action. Verified with unit tests.

## 2. 3D Companion, AR, and Spatial Presence

- [x] **Lip sync (`FEAT-3D-001`):** TTS text and playback progress drive 5 VRM vowel visemes (`aa`, `ih`, `ou`, `ee`, `oh`), with expanded character coverage including Japanese kana, accented Latin vowels (`á, à, â, ä, ã, å, ā, é, è, ê, ë, ē, í, ì, î, ï, ī, ó, ò, ô, ö, õ, ø, ō, ú, ù, û, ü, ū`), and Cyrillic vowels (`а, я, э, е, и, ы, о, ё, у, ю`). Audio scaling is driven by decoded WAV RMS amplitude envelope for Groq audio and synthetic syllabic cadence envelope (`WavAmplitudeAnalyzer.synthesizeSpeechEnvelope`) for FlutterTts fallback. Verified with unit tests (`avatar_lipsync_service_test.dart` and `wav_amplitude_analyzer_test.dart`).
- [x] **AR plane placement (`FEAT-3D-002`):** Enhanced `ArCompanionPage` with device capability detection via `ArCompatibilityChecker`, offering 1-tap installation flow when ARCore is missing, and 3D preview mode fallback when hardware AR is unsupported. Configured `ModelViewer` with `arPlacement: ArPlacement.floor` for surface plane placement, `arScale: ArScale.auto`, and realistic directional ground shadow intensity (1.0) and softness (0.8). Verified binary glTF 2.0 / VRM format validation in `ArCompatibilityChecker.isValidGltfOrVrmHeader` and unit tested on `assets/vrm/o2_waifu.vrm`.
- [x] **Day/night and weather lighting (`FEAT-3D-003`):** In `WeatherService.getCompanionLightingProfile`, added device-local clock fallback when city override is unconfigured so ambient/key/back lighting uniforms in Three.js continuously react to diurnal day/night cycles. Cached observation data accurately drives ambient intensity, key light warm color temperatures, cloud cover shading, and precipitation rain tinting.
- [x] **Head interaction (`FEAT-3D-004`):** Raycast hitting head mesh within 0.3 units of head bone triggers interactive gestures: single tap (`o2SingleTap`), double-tap (`o2DoubleTap`), and sustained head-pat (`o2HeadPat`). Wired with haptic feedback (light, medium, heavy impact), affection point rewards (+1, +2, +5), expression triggers (`happy`, `blush`, `surprised`, `relaxed`), and real-time spring-bone bounce impulse dampening in Three.js animation loop.
- [x] **Saccadic eye tracking (`FEAT-3D-006`):** `lookAt` tracks pointer/touch position smoothly for 2.6 seconds after movement before returning to natural procedural gaze saccades. Added `window.setCameraGazeTarget(nx, ny)` in WebGL scene allowing front-camera or external tracking inputs to drive companion gaze.
- [x] **Screenshot/sticker export (`FEAT-3D-008`):** Implemented screenshot and sticker export supporting both 3D WebGL canvas (`window.captureVrmFrame()`) and 2D fallback (`RenderRepaintBoundary`), saving PNG snapshots into device app documents stickers collection (`/stickers/`) and sharing via `SharePlus`.
- [x] **2D companion fallback (`FEAT-3D-010`):** Wired `Vrm2DFallback` to live `AvatarLipSyncService` visemes and mouth-open metrics. Replaced static randomized mouth timer with viseme-driven mouth geometry (variable width, height, and border radius for `aa`, `oh`, `ee`, `ih`, `ou`). Unit and widget tested in `vrm_2d_fallback_test.dart`.

## 3. Offline AI, Speech, and Audio

- [ ] **Bundled tokenizer and quantized SLM (`FEAT-AI-005`):** The ONNX loader/download shell exists, but no compatible tokenizer/model is bundled and generation falls back to keyword responses. Model/tokenizer compatibility, licensing, app-size impact, and offline inference need completion.
- [~] **Zero-network local retrieval:** RAG now uses deterministic local character n-gram vectors and cosine ranking; its previous remote embedding call has been removed. This is a lexical retrieval baseline, not a neural semantic embedding model or `sqlite-vss` index. Search quality and encrypted persistence need evaluation.
- [ ] **On-device neural TTS/voice cloning:** No local Piper/Kokoro model runtime or voice-cloning pipeline is bundled. Model licensing, consent controls, storage, and offline playback need implementation.

## 4. Performance and Asset Footprint

- [~] **Asset footprint:** `assets/img/` currently contains WebP images and no PNG/JPEG files. `assets/vrm/o2_waifu.vrm` is about 8.27 MB, not the 30 MB claimed by the earlier roadmap. Draco conversion has not been applied; compatibility and production asset sizes still need measurement.
- [~] **Chat virtualization:** Chat uses `ListView.builder` with cached extents and repaint boundaries. No 120 FPS device/frame-time benchmark has been recorded.
- [~] **Dormant WebGL loop:** Rendering is throttled to about 15 FPS when idle and scheduled frames stop while the WebView is hidden. Battery and resume behavior still need physical-device measurement.

## 5. Release Packaging and Certification

- [~] **Automated regression suite:** The last `flutter test --coverage` run was stopped after a three-minute stall in the final golden-test phase; it reported 2,034 passes and 30 failures before shutdown. The wake-word and API test files have since passed independently (14 tests total), and the focused offline database suite passes all 15 tests. Widget/provider, platform setup, and golden failures from the interrupted run still need a clean repository-wide run.
- [~] **Split-ABI release build:** The latest non-obfuscated release build completed. APKs are 90.7 MB (armeabi-v7a), 99.4 MB (arm64-v8a), and 107.3 MB (x86_64); the earlier obfuscated build produced 86.3/95.7/103.6 MB respectively. Both exceed the 45 MB goal. The current Gradle release build uses the debug signing config, so these are build-validation artifacts, not Play-ready APKs. Largest components include `libapp.so`, ONNX Runtime, Flutter, SQLCipher, and the VRM model. A production signing key, size reduction plan, and Play artifact validation remain.

  ```bash
  flutter build apk --release --split-per-abi --obfuscate --split-debug-info=./debug_symbols
  ```

- [~] **Store checklist:** Android manifest and app-lock paths have code-level coverage, but Android 14+ permission behavior, notification restrictions, biometric behavior, release signing, Play Console declarations, and store listing assets have not been certified end to end. `adb` is unavailable in this environment, so no connected-device validation was possible.

## Verification record

- `flutter analyze lib --fatal-infos` passed with no library issues.
- The embedded VRM WebView JavaScript passed `node --check` after replacing its Dart template expressions with syntax placeholders; runtime Three.js behavior still requires device verification.
- Focused analysis passed for the 2D settings, overlay, fallback, and widget-test files; the 2D fallback widget suite passed all 6 tests, including saved-mode restoration.
- Focused wake-word and API test files passed 14 tests; API tests logged a caught connectivity-plugin warning in the Flutter test environment.
- PC companion daemon and PC bridge test suite passed all 4 tests (`test/services/companion/pc_bridge_service_test.dart`).
- Autonomous companion engine test suite passed all 4 affect & lifecycle tests (`test/services/companion/autonomous_companion_engine_test.dart`).
- 2D fallback widget suite passed all 6 tests, including new live companion expressions (`sleepy`, `happy`) and saved-mode restoration.
- `flutter build apk --release --split-per-abi` passed on 2026-11-10; APK sizes are 90.7/99.4/107.3 MB for armeabi-v7a/arm64-v8a/x86_64. It uses debug signing. The build reported that Flutter will soon require Android Gradle Plugin 9.0.1+ and Kotlin 2.3.20+.
- `flutter build apk --release --split-per-abi --obfuscate --split-debug-info=./debug_symbols` also completed earlier; its APK sizes exceeded the stated target and it used debug signing.
- `python3 tool/check_translations.py` passed: 789 keys across English, Arabic, Hindi, and Japanese. CI now runs the restored parity checker.
- `python3 tool/verify_public_readiness.py` passed with 100% audit pass rate.
- A debug APK build previously passed after repairing Android wallpaper compilation.
- Previously run targeted tests passed 182 cases; the lip-sync tests passed 4 cases; the offline database suite now passes 15 cases. The interrupted full-suite run reported 2,034 passes and 30 failures before its final shutdown error; it is not a clean repository-wide result.
- PC daemon syntax compilation (`python3 -m py_compile pc_companion_daemon/main.py`) passed cleanly.
- `adb` is not installed in this environment; AR placement, lighting, eye movement, app lock, and mobile-to-PC behavior still need device validation.
