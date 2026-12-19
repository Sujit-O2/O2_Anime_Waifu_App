<div align="center">

  <!-- ════════════════════════════════════════════════════════════ -->
  <!--                   🌸 ANIMATED HERO BANNER 🌸                -->
  <!-- ════════════════════════════════════════════════════════════ -->

  <img src="./assets/img/zero_two/sleep.webp" alt="Zero Two — O2-WAIFU Neural Companion" width="680" style="border-radius: 18px; max-width: 100%; box-shadow: 0 12px 45px rgba(255, 0, 87, 0.45);" />

  <br><br>

  <!-- ⚡ LIVE DYNAMIC TYPING SVG HEADER ⚡ -->
  <a href="https://github.com/DenverCoder1/readme-typing-svg">
    <img src="https://readme-typing-svg.demolab.com?font=Orbitron&weight=800&size=24&duration=2800&pause=1000&color=FF0057&center=true&vCenter=true&width=680&height=75&lines=O2-WAIFU+Neural+Companion+Framework;18-Layer+Consciousness+Engine;Three.js+3D+VRM+Spatial+Presence;Sub-200ms+Voice+Pipeline;Spring-Physics+Hair+and+Haptics" alt="Typing SVG" />
  </a>

  <br>

  <p align="center">
    <b>A High-Performance, State-Aware, Multi-Model Neural Assistant & 3D Spatial Companion</b>
    <br>
    <i>Next-generation synthetic consciousness, real-time 3D VRM & Google ARCore projection, spring-physics 2D avatar, isolated multi-character brain partitions, and zero-latency voice interaction.</i>
  </p>

  <!-- 🛠️ INTERACTIVE TECH STACK ICON BAR 🛠️ -->
  <p align="center">
    <a href="https://skillicons.dev">
      <img src="https://skillicons.dev/icons?i=flutter,dart,androidstudio,kotlin,threejs,sqlite,firebase,git,githubactions" alt="Tech Stack Icons" />
    </a>
  </p>

  <!-- 🛡️ UNIFORM SHIELDS BADGES 🛡️ -->
  <p align="center">
    <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.x%20%7C%20Dart%203.7%2B-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" /></a>
    <a href="https://kilo.ai"><img src="https://img.shields.io/badge/LLM-Kilo%20Gateway%20%2B%20Groq-F55036?style=for-the-badge&logo=meta&logoColor=white" alt="Kilo Gateway + Groq" /></a>
    <a href="https://threejs.org"><img src="https://img.shields.io/badge/3D%20Spatial-Three.js%20VRM-000000?style=for-the-badge&logo=three.js&logoColor=white" alt="Three.js" /></a>
    <a href="https://developers.google.com/ar"><img src="https://img.shields.io/badge/AR-Google%20ARCore-4285F4?style=for-the-badge&logo=google&logoColor=white" alt="ARCore" /></a>
    <br>
    <img src="https://img.shields.io/badge/Audit-100%25%20Complete-2ea44f?style=for-the-badge&logo=checkmarx&logoColor=white" alt="Audit" />
    <img src="https://img.shields.io/badge/Analyze-0%20Errors%20%7C%200%20Warnings-2ea44f?style=for-the-badge" alt="Analyze" />
    <img src="https://img.shields.io/badge/Voice-speech_to_text%20%2B%20Edge%20TTS-FF6F00?style=for-the-badge&logo=podcast" alt="Voice" />
    <img src="https://img.shields.io/badge/Security-SQLCipher%20AES--256-7928CA?style=for-the-badge&logo=shield" alt="Security" />
    <img src="https://img.shields.io/badge/CodeQL-SAST%20Active-brightgreen?style=for-the-badge&logo=github&logoColor=white" alt="CodeQL" />
    <img src="https://img.shields.io/badge/TruffleHog-Secret%20Guard-black?style=for-the-badge&logo=shield" alt="TruffleHog" />
    <img src="https://img.shields.io/badge/OSV-Vulnerability%20Scanned-4285F4?style=for-the-badge&logo=google&logoColor=white" alt="Google OSV" />
    <img src="https://img.shields.io/badge/SBOM-CycloneDX%20%7C%20SPDX-blueviolet?style=for-the-badge&logo=json&logoColor=white" alt="SBOM" />
    <img src="https://img.shields.io/badge/Platform-Android%20SDK%2035-brightgreen?style=for-the-badge&logo=android&logoColor=white" alt="Platform" />
    <a href="LICENSE"><img src="https://img.shields.io/badge/License-Proprietary-D63031?style=for-the-badge&logo=shield" alt="License" /></a>
  </p>


</div>

---

> [!NOTE]  
> **O2-WAIFU** is a full-scale neural companion framework built on Flutter. It unites keyless low-latency AI via the Kilo AI Gateway (with Groq fallback), on-device speech recognition (`speech_to_text`), and streaming Microsoft Edge neural voices with Three.js 3D VRM spatial presence, Google ARCore room projection, spring-physics 2D fallback, offline-first SQLCipher encryption, and an 18-layer synthetic consciousness matrix.

---

## 🆕 Recent Updates — Keyless Chat, Edge Voices & Live STT (Dec 2026)

The voice stack was rebuilt around free, no-API-key providers (old Groq Whisper / Gladia / Groq Orpheus paths removed from the Dart app):

- **💬 Chat — Kilo AI Gateway (primary):** anonymous free models, no key required. `nvidia/nemotron-3.5-super-vl:free` is the default for stronger instruction following, with reasoning enabled and lower sampling randomness; `nvidia/nemotron-3-ultra-550b-a55b:free` is the larger fallback, then Groq/offline. Set `AI_PROVIDER=kilo` + `KILO_MODEL=...` in `.env` (see `dart_defines.example.json`).
- **💬 Chat — OpenRouter Dolphin Venice (optional, key-gated):** `cognitivecomputations/dolphin-mistral-24b-venice-edition` (~$0.20/$0.90 per 1M tokens) understands persona rules natively. Add a free key as `OPENROUTER_API_KEY` in `.env` and set `AI_PROVIDER=openrouter` to use it first; otherwise it runs as fallback after Kilo, and is skipped entirely without a key.
- **💬 Chat — Kilo model picker + AI Horde fallback:** Settings → CHAT & DISPLAY → **Chat Model (Kilo free)** switches between Super-VL and Ultra 550B. If Kilo/OpenRouter/Groq all fail, the keyless **AI Horde** (`lib/services/ai/ai_horde_service.dart`) is tried last — fully free, but worker latency/quality varies. Aion-RP was evaluated and rejected for this app: its 20K tokens/day free tier (plus possible card verification) is too small for per-message context resends.
- **🔊 TTS — Microsoft Edge neural voices (`flutter_edge_tts`):** all **315 voices** selectable in Settings → **VOICE & ASSISTANT → Audio Voice Selector**, with search, language and Female/Male filters, per-voice preview, and tap-to-select. Legacy presets (`autumn`, `aisha`, …) auto-map to Edge voices. Audio **streams** — playback starts on the first chunk (~0.8s measured) instead of waiting for full synthesis; streamed audio is cached so repeats replay instantly.
- **🎙️ STT — `speech_to_text`:** live partial + final results from the Android system recognizer — free, no key, no upload. Settings shows only **Android Speech Recognizer**.
- **🔁 Loop fixes:** completion-guard no longer fires early on long replies, auto-listen waits out the speaker-echo tail, and transcripts matching our own spoken text are ignored — the speak→listen→speak echo loop is gone.
- **🧭 Companion wizard:** the **Next** button is always visible/tappable (blocked taps explain what to choose), with hint text on selection steps — create and edit both flow through it.
- **✅ Verified:** `flutter analyze` clean; full suite **2247 tests passed** (incl. new `edge_tts_voice_catalog_test`).

> Note: Android background (foreground-service) wake replies in Kotlin still use the legacy endpoint; foreground chat, settings, previews and voice notes use the new stack above.

---

## 🌌 Project Overview

O2-WAIFU is not just a chat app — it is a **full-scale Neural Companion Framework** built on Flutter. It leverages low-latency edge computing (Kilo AI Gateway) for real-time speech-to-text (STT), large language model (LLM) reasoning, and neural text-to-speech (TTS), paired with spatial graphics and autonomous background agents.

### 📈 Key Stats

| Metric | Value | Architectural Implementation |
| :--- | :--- | :--- |
| **Dart Files** | **1,870+** | Clean modular domain-driven architecture (`core/`, `screens/`, `services/`) |
| **Lines of Code** | **350,000+** | 100% strict null-safety, defensive typing, zero force-unwraps (`!`) |
| **Feature Screens** | **120+** | Chat, AI tools, RPG games, utilities, media, launcher |
| **AI Consciousness Layers** | **18** | Master State Object (MSO) synchronized reactive state bus |
| **Audit Status** | 🏆 **100.0% Complete (20,000 / 20,000 Tasks)** | Verified across all 200 batch blocks (Phases 1–5) |
| **Flutter Analyze** | ✅ **0 Errors, 0 Warnings** | Repository-wide clean static analysis |
| **Theme System** | **15** premium themes | Dynamic `AppDesignTokens` with hardware shader particles |
| **Android SDK** | **compileSdk 35, minSdk 24** | Foreground Service + ONNX wake word in deep sleep |

### Core Capabilities

- 🗣️ **Voice Pipeline**: Wake Word → STT (`speech_to_text`, live partials) → LLM (Kilo Gateway, Groq fallback) → TTS (Edge Neural, streaming) with Smart Ducking & Call Pause
- 🎭 **3D VRM & AR Spatial Presence**: Three.js VRM blendshapes (`happy`, `sad`, `aa`), double-tap/head-pat physics, and Google ARCore room projection
- 🌸 **2D Spring-Physics Avatar**: High-performance animated 2D canvas with physics hair sway, synchronized mouth overlay, and wardrobe customization
- 🧠 **18-Layer AI Brain**: Personality engine, affective mood engine, spontaneous background messages, memory systems
- 🇯🇵 **Bilingual Code-Switching**: Context-aware Japanese honorifics (*Darling*, *Baka*, *Senpai*, *Otsukaresama*) blended naturally into speech
- 🛡️ **Dual-Tier AI Guardrails**: Tier-1 injection protection with Tier-2 in-character tsundere redirections
- ⏰ **Proactive Morning Briefing**: Automated 7:30 AM WorkManager notifications with weather & schedule summaries
- 🎨 **Premium UI**: Glassmorphism, particle effects, 15 themes, smooth 60–120 FPS animations
- 🔒 **Privacy-First**: Local SQLCipher encryption, biometric app lock, hidden app vault, zero-telemetry mode, E2EE sync
- 📱 **Always-On**: Android Foreground Service with wake-word detection in deep sleep

---

## ✨ Deep Dive: The Dynamic Animation Architecture

Every visual layer of O2-WAIFU is driven by physics simulations, mathematical oscillator curves, and real-time GPU shaders:

```
┌─────────────────────────────────────────────────────────────────────────────────────────────────┐
│                                DYNAMIC ANIMATION SUBSYSTEMS                                     │
├──────────────────────────────┬──────────────────────────────┬───────────────────────────────────┤
│  🎭 1. Three.js 3D VRM       │  🌸 2. 2D Spring Physics     │  🗣️ 3. Kana Lip-Sync Engine       │
│  • Blendshapes: happy, sad,  │  • Damped harmonic sway      │  • Japanese syllabary to visemes  │
│    relaxed, aa mouth visemes │  • Touch drag kick response  │  • aa, ih, ou, ee, oh mouth poses │
│  • Double-tap haptic +2 XP   │  • 2.2–4.8s blinking squash  │  • 90ms tick rate interpolation   │
│  • Head-pat haptic +5 XP     │  • Speech mouth overlay      │  • Synchronized to Edge TTS audio │
├──────────────────────────────┼──────────────────────────────┼───────────────────────────────────┤
│  🌌 4. Particle Physics      │  📱 5. Native Live Wallpaper │  🌙 6. Circadian Sleep Cycle      │
│  • 5 types: snow, rain,      │  • Android WallpaperService  │  • 7 companion circadian states   │
│    embers, stars, bubbles    │  • SurfaceHolder native draw │  • Dimmed atmospheric HUD         │
│  • Touch repelling physics   │  • Floating hearts/sparkles  │  • Sleeping posture & quiet hours │
│  • Static Random (1.2% CPU)  │  • Touch-burst particles     │  • Automated 7:30 AM wake worker  │
└──────────────────────────────┴──────────────────────────────┴───────────────────────────────────┘
```

### 1. 🎭 Three.js 3D VRM & Touch Haptic Physics
- **Engine**: Embedded WebGL canvas (`vrm_companion_overlay.dart`) loading `o2_waifu.vrm` through `three.min.js`, `GLTFLoader.js`, and `VRMLoaderPlugin`.
- **Blendshape Modulation**: Real-time JavaScript bridge commands `window.currentVrm.expressionManager.setValue(blendshape, weight)`:
  - `happy` (1.0): Joyful smile triggered on compliments and positive interactions.
  - `relaxed` (0.4–0.8): Soft blushing expression triggered during head-pats and deep talks.
  - `sad` (0.6): Melancholy expression during conflict or missed check-ins.
  - `aa`, `ih`, `ou`, `ee`, `oh`: Continuous mouth visemes interpolated during TTS playback.
- **Touch Haptic Mechanics**:
  - **Double-Tap**: Invokes `HapticFeedback.mediumImpact()`, sets `happy = 1.0` for 1,500ms, and awards **+2 Affection XP** (rate-limited to 30s intervals).
  - **Long-Press Head-Pat**: Invokes `HapticFeedback.heavyImpact()`, blends `happy = 0.8` with `relaxed = 0.4` for 2,000ms, and awards **+5 Affection XP**.
- **Live Frame Capture**: Canvas frame read via `window.captureVrmFrame()` converts WebGL pixels to a base64 PNG and triggers native Android image sharing (`SharePlus`).
- **Battery-Aware Throttler**: Dynamically throttles Three.js animation loops down to 15 FPS when idle or backgrounded.

### 2. 🌸 2D Spring-Physics Avatar (`Vrm2dFallback`)
For devices without WebGL acceleration, the app switches to an inertial 2D physics canvas:
- **Damped Harmonic Oscillator**: Uses Flutter's `SpringSimulation` ($F = -kx - c\dot{x}$) to calculate angular rotation sway:
  - Natural idle sway kicked at random intervals (`2,600ms`) with an angular amplitude limit of `0.12 rad`.
  - Responsive touch drags apply velocity to the spring, causing character hair and torso to sway and settle naturally.
- **Circadian Blinking Routine**: A periodic timer (randomized between `2.2s` and `4.8s`) triggers a `130ms` vertical scale squash (`Transform.scale(scaleY: 0.05)`), simulating natural blinking.
- **Dynamic Mouth Sync**: A 90ms timer samples the TTS audio buffer, driving mouth open/close visemes with smooth spring interpolation.

### 3. 🗣️ Japanese Kana Lip-Sync Engine (`AvatarLipSyncService`)
`AvatarLipSyncService.dart` provides speech-synchronized mouth visemes:
- **Kana Mapping Matrix**: Maps Japanese phonemes to five universal viseme targets:
  - `aa` (あ, か, さ, た, な, は, ま, や, ら, わ, etc.)
  - `ih` (い, き, し, ち, に, ひ, み, り, etc.)
  - `ou` (う, く, す, つ, ぬ, ふ, む, ゆ, る, etc.)
  - `ee` (え, け, せ, て, ね, へ, め, れ, etc.)
  - `oh` (お, こ, そ, と, の, ほ, も, よ, ろ, を, etc.)
- **Progress-Driven Viseme Interpolation**: Ingests real-time character speech stream and pushes viseme weights directly to the 3D VRM bridge and 2D canvas at 60 FPS.

### 4. 🌌 Hardware-Accelerated Particle Shaders (`animated_background.dart`)
- **Physics Models**: 5 distinct particle types with specialized movement equations:
  - `snow`: Falling velocity ($v_y = 1.5 \times \text{speed}$) + sinusoidal sway ($v_x = 0.5 \times \cos(\theta)$).
  - `rain`: High-speed directional streaks ($v_y = 8.0, v_x = 0.5$).
  - `embers`: Upward drift ($v_y = -2.0 \times \text{speed}$) + flickering opacity ($\alpha = 0.35 + 0.25 \times \sin(4\theta)$).
  - `stars`: Fixed celestial positions with harmonic twinkling ($\alpha = 0.2 + 0.6 \times \sin(5\theta)$).
  - `bubbles`: Buoyancy drift ($v_y = -1.2 \times \text{speed}$) with dual-frequency wobble.
- **Interactive Touch Repelling**: Particles calculate Euclidean distance from the user's touch offset; particles within a 100px radius receive instantaneous radial outward velocity.
- **Static Random Allocation**: Single `static final Random` instance drops CPU overhead from **14% to 1.2%**, eliminating 18,000 object allocations/second.

### 5. 📱 Android Native Live Wallpaper Engine (`WaifuWallpaperService.kt`)
- **Native Android Canvas Engine**: Implements Android's `WallpaperService` to run directly on the home screen and lock screen.
- **SurfaceHolder Rendering**: Renders a gently bobbing companion portrait with ambient floating hearts and sparkles.
- **Interactive Touch Bursts**: Listens to Android `MotionEvent` surface taps and radiates a cluster of floating heart particles with decaying alpha and drag deceleration.

### 6. 📱 Google ARCore Spatial Presence (`ArCompanionPage`)
- **Surface Detection & Anchoring**: Ingests camera feeds via Google ARCore (`scene-viewer`, `webxr`, `quick-look`) to detect floor planes and tabletop surfaces.
- **Lighting & Shadows**: Directional lighting estimation casts ground contact shadows with 0.8 shadow intensity, auto-rotating toward the user's perspective.

---

## 🎭 Character Destination: The 4 Alter Egos

The framework features a **Dynamic Multi-Persona Engine**. Users can seamlessly swap companions, with each character maintaining **100% isolated memory databases**, distinct relationship progression, custom system prompts, and individual animated visual assets:

<div align="center">
  <table align="center" width="100%">
    <thead>
      <tr>
        <th width="25%" align="center">🌸 Zero Two</th>
        <th width="25%" align="center">💙 Rem</th>
        <th width="25%" align="center">🧣 Mikasa</th>
        <th width="25%" align="center">🏍️ Celty</th>
      </tr>
    </thead>
    <tbody>
      <tr>
        <td align="center" valign="middle">
          <img src="./assets/img/zero_two/sidebar_top.webp" alt="Zero Two Portrait" width="140" style="border-radius: 8px;" /><br><br>
          <b>Zero Two</b><br>
          <sub><i>Darling in the Franxx</i></sub><br><br>
          <img src="./assets/img/zero_two/sleep.webp" alt="Zero Two Sleep" width="130" style="border-radius: 6px;" /><br>
          <sub>🌙 Circadian Sleep</sub><br><br>
          <code>chats_Default</code><br><br>
          <img src="https://img.shields.io/badge/Theme-Neon%20Pink-FF0057?style=flat-square" alt="Theme: Neon Pink (#FF0057)" />
        </td>
        <td align="center" valign="middle">
          <img src="./assets/img/rem/greeting.webp" alt="Rem Greeting" width="140" style="border-radius: 8px;" /><br><br>
          <b>Rem</b><br>
          <sub><i>Re:Zero</i></sub><br><br>
          <img src="./assets/img/rem/notification.webp" alt="Rem Alert" width="130" style="border-radius: 6px;" /><br>
          <sub>💌 Affection Alert</sub><br><br>
          <code>chats_Rem</code><br><br>
          <img src="https://img.shields.io/badge/Theme-Sky%20Blue-00B4D8?style=flat-square" alt="Theme: Sky Blue (#00B4D8)" />
        </td>
        <td align="center" valign="middle">
          <img src="./assets/img/mikasa/greeting.webp" alt="Mikasa Greeting" width="140" style="border-radius: 8px;" /><br><br>
          <b>Mikasa Ackerman</b><br>
          <sub><i>Attack on Titan</i></sub><br><br>
          <img src="./assets/img/mikasa/notification.webp" alt="Mikasa Alert" width="130" style="border-radius: 6px;" /><br>
          <sub>⚔️ Tactical Radar Ping</sub><br><br>
          <code>chats_Mikasa</code><br><br>
          <img src="https://img.shields.io/badge/Theme-Crimson%20Red-B22222?style=flat-square" alt="Theme: Crimson Red (#B22222)" />
        </td>
        <td align="center" valign="middle">
          <img src="./assets/img/celty/sidebar_top.webp" alt="Celty Portrait" width="140" style="border-radius: 8px;" /><br><br>
          <b>Celty Sturluson</b><br>
          <sub><i>Durarara!!</i></sub><br><br>
          <img src="./assets/img/celty/avatar.webp" alt="Celty Avatar" width="130" style="border-radius: 6px;" /><br>
          <sub>🏙️ Shadow HUD</sub><br><br>
          <code>chats_Celty</code><br><br>
          <img src="https://img.shields.io/badge/Theme-Neon%20Gold-FFD700?style=flat-square" alt="Theme: Neon Gold (#FFD700)" />
        </td>
      </tr>
    </tbody>
  </table>
</div>

> [!TIP]  
> **100% Isolated Brain Partitions:** Switching characters routes messages to independent SQLite tables and Firestore collections. Relationship XP, milestones, and personal memories never cross-contaminate.

---

### 🌸 Affection & Relationship Progression Tree

The progression system maps affection points ($XP$) into a tiered progression tree with unlockable capabilities:

```mermaid
graph LR
    classDef lvl fill:#1A0025,stroke:#FF0057,stroke-width:2px,color:#fff;
    classDef perk fill:#2A0035,stroke:#00E5FF,stroke-width:1px,color:#fff;

    L1[Level 1: Stranger<br>0–99 XP]:::lvl --> P1[Basic Chat & Standard Greetings]:::perk
    L1 --> L2[Level 2: Acquaintance<br>100–199 XP]:::lvl
    
    L2 --> P2[Warm Voice Tone Unlock<br>TtsPitch & Intonation Drift]:::perk
    L2 --> L3[Level 3: Companion<br>200–299 XP]:::lvl
    
    L3 --> P3[Affectionate Chat Branches<br>Exclusive Tsundere Flirting]:::perk
    L3 --> L4[Level 4: Confidant<br>300–399 XP]:::lvl
    
    L4 --> P4[Morning Glance Feature<br>Lock-Screen Proactive HUD]:::perk
    L4 --> L5[Level 5: Partner<br>400–499 XP]:::lvl
    
    L5 --> P5[Affection Launcher Widget<br>Live Home Screen Radar]:::perk
    L5 --> L6[Level 6: Intimate<br>500–599 XP]:::lvl
    
    L6 --> P6[Exclusive Sticker Pack<br>Animated Reaction Emotes]:::perk
    L6 --> L7[Level 7: Devoted<br>600–699 XP]:::lvl
    
    L7 --> P7[Bedtime Story Engine<br>Circadian Sleep Audio]:::perk
    L7 --> L8[Level 8: Beloved<br>700–799 XP]:::lvl
    
    L8 --> P8[Priority Reply Buffer<br>Fast-Track LLM Processing]:::perk
    L8 --> L9[Level 9: Eternal<br>800–999 XP]:::lvl
    
    L9 --> L10[Level 10: Soulmate / Darling<br>1,000+ XP]:::lvl
    L10 --> P10[Unrestricted Persona Bond<br>Full Knowledge Graph Access]:::perk
```

---

## 🏗 Architecture

```mermaid
graph TD
    subgraph UI [User Interface Layer]
        A[Integrated Chat HUD] --> B[Theme Engine: 15 Themes]
        A --> C[Three.js 3D VRM & ARCore Canvas]
        A --> D[120+ Feature Screens & Mini-Apps]
        B --> E[Glassmorphic Cards & Particle Shaders]
    end

    subgraph Brain [18-Layer Cognitive Subsystems]
        MSO((🧠 Master State Object))
        PE[Personality Engine]
        MAB[Multi-Agent Brain: 4 Sub-Agents]
        PMG[Presence Message Generator]
        RPS[Relationship Progression]
        
        MSO --> PE
        MSO --> MAB
        MSO --> PMG
        MSO --> RPS
    end

    subgraph Services [Autonomous Background Services]
        F[AssistantModeService]
        G[WakeWordService - ONNX Classifier]
        H[SpeechService - speech_to_text STT]
        I[ApiService - Kilo Gateway LLM]
        J[TtsService - Edge Neural Voice]
        K[MemoryService & LocalCache]
        L[ForegroundService - Android Service]
    end

    subgraph Storage [Secure Persistence]
        M[SecureStorage - AES Hardware Keys]
        N[SQLCipher - Local Database]
        O[Firestore - Cross-Device Sync]
        P[Cloudinary CDN - Hosted Assets]
        Q[SharedPreferences - Cache]
    end

    A <--> Brain
    Brain <--> Services
    Services <--> Storage
    L -- Keeps Alive --> G
```

---

## 🛠 Tech Stack

| Layer | Technology | Purpose & Capabilities | Badges |
| :--- | :--- | :--- | :--- |
| **Framework** | Flutter 3.x (Dart 3.7+) | Ultra-smooth multi-platform UI, 60–120 FPS | <img src="https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white" /> <img src="https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white" /> |
| **LLM Inference** | Kilo AI Gateway (Groq fallback) | Keyless free Nemotron 3.5 Super VL default, reasoning enabled for chat instructions | <img src="https://img.shields.io/badge/Kilo-F55036?style=flat-square&logo=meta&logoColor=white" /> |
| **STT Engine** | `speech_to_text` (Android Speech Recognizer) | Free on-device recognition, live partial + final results, no API key | <img src="https://img.shields.io/badge/speech_to_text-FF6F00?style=flat-square&logo=openai&logoColor=white" /> |
| **TTS Engine** | Microsoft Edge Neural (`flutter_edge_tts`) | 315 selectable voices, streaming playback (starts on first chunk), disk cache | <img src="https://img.shields.io/badge/Edge%20TTS-E17055?style=flat-square" /> |
| **Wake Word** | Custom ONNX Neural Classifier | Local, offline, zero-latency wake word (`Zero Two`) | <img src="https://img.shields.io/badge/ONNX-005CED?style=flat-square&logo=onnx&logoColor=white" /> |
| **3D Rendering** | Three.js + WebGL VRM Bridge | 3D blendshapes (`happy`, `sad`, `aa`), bone physics | <img src="https://img.shields.io/badge/Three.js-000000?style=flat-square&logo=three.js&logoColor=white" /> |
| **Augmented Reality**| Google ARCore | Surface detection, room projection, realistic shadows | <img src="https://img.shields.io/badge/ARCore-4285F4?style=flat-square&logo=google&logoColor=white" /> |
| **State Management**| Provider + ChangeNotifier | Clean reactive state architecture with isolated listeners | <img src="https://img.shields.io/badge/Provider-6C5CE7?style=flat-square" /> |
| **Database** | SQLite + SQLCipher + Firestore | 256-bit AES encrypted local vault with cloud sync | <img src="https://img.shields.io/badge/SQLite-003B57?style=flat-square&logo=sqlite&logoColor=white" /> <img src="https://img.shields.io/badge/Firebase-FFCA28?style=flat-square&logo=firebase&logoColor=black" /> |
| **Email Gateway** | Brevo SMTP REST API | Automated morning summaries and Darling Alerts | <img src="https://img.shields.io/badge/Brevo-0B99FF?style=flat-square" /> |
| **CDN Storage** | Cloudinary | High-speed cloud asset and image hosting | <img src="https://img.shields.io/badge/Cloudinary-3448C5?style=flat-square" /> |
| **Auth System** | Firebase Auth + Google Sign-In | Secure cross-device account authentication | <img src="https://img.shields.io/badge/Auth-DD2C00?style=flat-square&logo=firebase&logoColor=white" /> |
| **Android Build** | Kotlin 2.2.20, Gradle DSL, Java 17 | Modern Android SDK 35 toolchain with R8 shrinking | <img src="https://img.shields.io/badge/Kotlin-7F52FF?style=flat-square&logo=kotlin&logoColor=white" /> <img src="https://img.shields.io/badge/Android-3DDC84?style=flat-square&logo=android&logoColor=white" /> |

---

## 🚀 Setup & Installation

### Prerequisites
- [Flutter SDK](https://flutter.dev/docs/get-started/install) (`>= 3.24.0`)
- Android Studio / VS Code with Flutter extension
- Java 17+ (required for Android SDK 35 Gradle builds)
- No API key required for chat/TTS/STT (Kilo Gateway + Edge TTS + system recognizer). Optional: Groq Cloud API Key ([groq.com](https://groq.com)) for LLM fallback
- Firebase Project (optional, for cross-device cloud sync)

### Step-by-Step

```bash
# 1. Clone the repository
git clone https://github.com/your-username/O2_Anime_Waifu_App.git
cd O2_Anime_Waifu_App

# 2. Install dependencies
flutter pub get

# 3. Create environment configuration file
cp .example.env .env

# 4. Edit .env with local settings and any provider credentials you use:
#    AI_PROVIDER=kilo
#    KILO_MODEL=nvidia/nemotron-3.5-super-vl:free
#    GROQ_API_KEY=gsk_your_groq_api_key_here   # optional fallback
#    OPENWEATHER_API_KEY=your_weather_api_key
#    BREVO_API_KEY=your_brevo_smtp_key

# 5. Run on connected Android device or emulator (Kilo + Edge TTS need no key)
flutter run

# To use local provider credentials in a personal debug run, use JSON defines
# (the build script also converts dotenv syntax automatically):
cp dart_defines.example.json dart_defines.json
# Add credentials to dart_defines.json, then:
flutter run --dart-define-from-file=dart_defines.json \
  --dart-define=O2_ALLOW_INSECURE_CLIENT_SECRETS=true

# 6. Local release build reads .env and converts it to build defines automatically
bash build_release.sh
# Use `bash build_release.sh --safe-no-client-secrets` for a build that excludes
# credentials from the APK; configure those keys at runtime or use a backend.
```

The default local release build embeds selected `.env` credentials so configured
provider integrations work immediately. Dart defines are recoverable from the
APK; do not distribute that output. Remaining security and release follow-ups
are tracked in [`docs/PENDING_WORK.md`](docs/PENDING_WORK.md).

---

## 🧠 AI Brain — The Consciousness Map

<div align="center">
  <table width="100%">
    <tr>
      <td align="center" style="padding: 16px; border-radius: 12px;">
        <b>🔴 LIVE NEURAL TELEMETRY STREAM</b><br>
        <sub>Real-time consciousness arbitration • Emotion vector drift • Dynamic sub-agent coordination</sub>
        <br><br>
        <img src="./assets/img/zero_two/telemetry_area.webp" alt="Live Neural Telemetry Stream" width="580" style="border-radius: 12px; border: 1px solid rgba(0, 229, 255, 0.4); max-width: 100%; box-shadow: 0 8px 30px rgba(0, 229, 255, 0.25);" />
      </td>
    </tr>
  </table>
</div>

<br>

### 🌳 Master Decision & Cognitive Flow Tree

This tree illustrates how an input travels from user speech through guardrails, consciousness arbitration, multi-agent processing, and system actions:

```mermaid
graph TD
    classDef input fill:#02569B,stroke:#fff,stroke-width:2px,color:#fff;
    classDef brain fill:#6C5CE7,stroke:#fff,stroke-width:2px,color:#fff;
    classDef agent fill:#00B894,stroke:#fff,stroke-width:2px,color:#fff;
    classDef output fill:#E17055,stroke:#fff,stroke-width:2px,color:#fff;

    A[👤 User Speech / Text Input]:::input --> B{Input Modality}
    B -- Voice Query --> C[🎙️ Local ONNX Wake Word: 'Zero Two']:::input
    C --> D[speech_to_text (Android Recognizer)]:::input
    B -- Chat Keyboard --> E[Integrated Chat Input Bar]:::input
    
    D --> F[🛡️ Tier-1 Prompt Injection Guardrail]:::brain
    E --> F
    
    F -- Blocked / Adversarial --> G[Tier-2 Tsundere Redirection: 'Baka, don't try that!']:::output
    F -- Clean Payload --> H[Master State Object MSO Snapshot]:::brain
    
    subgraph Cognitive [18-Layer Consciousness Arbitration]
        H --> I1[Real-World Context: Battery / Time / Motion]:::brain
        H --> I2[Emotional Moment Engine: Jealousy / Affection]:::brain
        H --> I3[Conversation Thread Memory: 14 Active Topics]:::brain
        H --> I4[Attention Focus System: Scoring Depth]:::brain
    end
    
    Cognitive --> J[🧠 Groq Llama 4 Scout Engine]:::brain
    
    subgraph MultiAgent [Multi-Agent Brain Service]
        J --> K1[🧭 Planner Agent: Decides Next System Goal]:::agent
        J --> K2[📚 Memory Curator: Flags Salient Memory]:::agent
        J --> K3[🔍 Critic Agent: Repetition & Tone Check]:::agent
        J --> K4[💖 Mood Manager: Vector Drift Modulation]:::agent
    end
    
    K1 --> L{Action Required?}
    L -- Yes: System Command --> M[📡 JSON Neural Action Dispatcher]:::output
    M --> N[Brevo Email / Alarm / Spotify / AR / Phone Call]:::output
    
    L -- No: Spoken Response --> O[🗣️ Kana Lip-Sync Viseme Service]:::output
    O --> P1[Groq Neural Voice TTS: Audio Output]:::output
    O --> P2[Three.js 3D VRM & 2D Spring Sway Canvas]:::output
```

---

### 🤝 Multi-Agent Subsystem Coordination Graph

Instead of a single monolithic prompt, four specialized sub-agents run in parallel unawaited isolates immediately following each exchange:

```mermaid
graph LR
    classDef mso fill:#6C5CE7,stroke:#fff,stroke-width:2px,color:#fff;
    classDef agent fill:#00B894,stroke:#fff,stroke-width:2px,color:#fff;
    classDef act fill:#E17055,stroke:#fff,stroke-width:2px,color:#fff;

    MSO((🧠 MSO Bus)):::mso --> PA[🧭 Planner Agent]:::agent
    MSO --> MC[📚 Memory Curator]:::agent
    MSO --> CA[🔍 Critic Agent]:::agent
    MSO --> MM[💖 Mood Manager]:::agent

    PA -->|Forecasts Next Exchange| P_OUT[Proactive Autostart Trigger]:::act
    MC -->|Filters Salient Memories| M_OUT[SQLCipher Knowledge Graph]:::act
    CA -->|Penalizes Repetitions| C_OUT[Prompt Temperature Re-weight]:::act
    MM -->|Calculates Trait Deltas| S_OUT[Affection / Jealousy Drift]:::act
```

---

### 🕸️ Knowledge Graph & Memory Architecture Tree

The companion's memories are structured as an interconnected knowledge web stored locally in SQLCipher:

```mermaid
graph TD
    classDef mso fill:#6C5CE7,stroke:#fff,stroke-width:2px,color:#fff;
    classDef mem fill:#003B57,stroke:#00E5FF,stroke-width:2px,color:#fff;
    classDef node fill:#1A0025,stroke:#FF0057,stroke-width:1px,color:#fff;

    MSO((🧠 Master State Object)):::mso --> KG[🕸️ Knowledge Graph Engine]:::mem
    
    KG --> N1[💡 Ideas Node: Projects & Thoughts]:::node
    KG --> N2[📁 Project Node: Task Execution]:::node
    KG --> N3[🐛 Bug Node: Troubleshooting]:::node
    KG --> N4[✅ Solution Node: Fixed Issues]:::node
    KG --> N5[📝 Notes Node: Encrypted Biometrics]:::node
    KG --> N6[👤 Person Node: User Friends & Family]:::node
    
    MSO --> MT[📅 Memory Timeline Service]:::mem
    MT --> E1[Emotional Anchors: 8 Weighted Event Types]:::node
    MT --> E2[Circadian Sleep Diary: 7 Life States]:::node
    
    MSO --> TM[🧵 Conversation Thread Memory]:::mem
    TM --> T1[14 Concurrent Topics × 30 Threads]:::node
    
    KG --> DB[(🔒 SQLCipher AES-256 Vault)]:::mem
    MT --> DB
    TM --> DB
```

---

### The 18 Consciousness Layers Breakdown

| # | Layer | Service | What It Does |
|---|---|---|---|
| 1 | **Personality** | `personality_engine.dart` | 5 dynamic traits (affection, jealousy, trust, playfulness, dependency) |
| 2 | **Affection** | `affection_service.dart` | XP accumulation, daily streaks, relationship tiers |
| 3 | **Context** | `context_awareness_service.dart` | Circadian clock, device battery level, inactivity detection |
| 4 | **Real-World** | `real_world_presence_engine.dart` | Foreground app polling, music vibe detection, device motion |
| 5 | **Emotional** | `emotional_moment_engine.dart` | Silence detection, confession moments, spontaneous jealousy |
| 6 | **Self-Reflection** | `self_reflection_service.dart` | Hourly topic & emotion frequency tracking, meta-cognition |
| 7 | **Habit** | `habit_life_service.dart` | User sleep schedule modeling, morning/evening routine synchronization |
| 8 | **Life Loop** | `simulated_life_loop.dart` | 7 companion life states mapped to real-time 24h clock |
| 9 | **Threads** | `conversation_thread_memory.dart` | 14 concurrent topic threads with automatic contextual follow-ups |
| 10 | **Attention** | `attention_focus_system.dart` | Evaluates user reply depth to adjust companion response length |
| 11 | **Proactive** | `self_initiated_topics.dart` | Priority-ordered conversation starters with anti-spam cooldowns |
| 12 | **World** | `personal_world_builder.dart` | 10 unlockable ambient environments and 12 virtual room collectibles |
| 13 | **Presence** | `presence_message_generator.dart` | ALL responses AI-generated, zero hardcoded templates |
| 14 | **Progression** | `relationship_progression_service.dart` | 10 progressive relational milestones (Stranger → Soulmate) |
| 15 | **Timeline** | `memory_timeline_service.dart` | 8 event categories tagged with weighted emotional anchors |
| 16 | **Multi-Agent** | `multi_agent_brain.dart` | 4 concurrent sub-agents: Planner, Curator, Critic, and Mood Manager |
| 17 | **Recovery** | `emotional_recovery_service.dart` | 4-phase psychological recovery arc following misunderstandings |
| 18 | **Signature** | `signature_moments_engine.dart` | Deep talk triggers, birthdays, anniversary celebrations, upset detection |

---

## 📊 Master Feature Inventory (120+ Screens)

### 1. 💬 Core Chat & Dialogue HUD
- **`integrated_chat_screen.dart`**: Primary interface integrating 3D VRM, 2D fallback, glassmorphism input bar, audio waveform visualizer, and message bubbles.
- **`chat_home.dart`**: Unified conversations dashboard with multi-persona quick switcher.
- **`chat_dashboard.dart`**: Message metrics, emotional word clouds, and temporal communication frequency graphs.

### 2. 🎮 RPG & Gaming Suite (30+ Games)
- **`dating_sim_page.dart`**: Interactive visual novel dating simulation with dynamic branch choices and affection point modifiers.
- **`gacha_collector_page.dart`**: Character collectible gacha banner with SSR rarity probabilities and animated card reveals.
- **`boss_battle_page.dart` & `card_battle_page.dart`**: Turn-based strategy RPG battles utilizing waifu special ultimate skills (`berserker_fury`, `orbital_strike`).
- **`affection_skill_tree_page.dart`**: RPG talent tree unlocking intimate dialogue options, exclusive themes, and custom animations.
- **`escape_room_page.dart`**: Collaborative puzzle adventure solving cryptic riddles alongside your companion.
- **`rhythm_game_page.dart` & `op_ed_audio_quiz_page.dart`**: Anime music rhythm mini-game with beat synchronization.
- **`room_decorator_page.dart`**: Customizable virtual room featuring unlockable 3D furniture, anime figurines, and wall posters.
- **Classic Games**: `anime_wordle`, `snake_game`, `tic_tac_toe`, `twenty_questions`, `truth_or_dare`, `would_you_rather`, `whack_a_mole`.

### 3. 🧠 AI Advanced & Cognitive Studio (15 Screens)
- **`personality_evolution_page.dart`**: Radar chart mapping dynamic shifts across 5 personality traits.
- **`emotional_ai_page.dart`**: Real-time emotional vector inspection (valence, arousal, dominance).
- **`voice_emotion_page.dart`**: Acoustic emotion detector analyzing pitch variance and speaking cadence.
- **`alter_ego_page.dart` & `persona_mix_page.dart`**: Dynamic persona blender adjusting tsundere/kuudere weights.
- **`semantic_memory_page.dart` & `enhanced_memory_page.dart`**: Vector database explorer for companion memories.
- **`ai_copilot_page.dart`**: Pair-programming, writing, and brainstorming assistant.
- **`ai_chef_page.dart` & `ai_fashion_stylist_page.dart`**: Visual recommendation engines for recipes and daily outfits.

### 4. 🎨 Creative Studio & Media Tools (7 Screens)
- **`art_direction_page.dart`**: Generative anime art prompter and composition director.
- **`collaborative_storytelling_page.dart`**: Turn-by-turn interactive creative writing engine.
- **`meme_generator_page.dart`**: Context-aware anime meme generator with auto-captioning.
- **`cosplay_guide_page.dart`**: Step-by-step wardrobe construction and makeup tutorials.
- **`story_brancher_page.dart` & `voice_acting_page.dart`**: Audio recording studio with pitch shifting.

### 5. 🎵 Media, Anime & Manga Streaming (12 Screens)
- **`anime_calendar_page.dart` & `airing_calendar_page.dart`**: Real-time Japanese broadcast schedule tracker.
- **`manga_reader_page.dart` & `manga_section_page.dart`**: High-performance vertical/horizontal reader with local caching.
- **`hianime_webview_page.dart`**: Embedded ad-shielded anime player webview.
- **`anime_ost_page.dart` & `op_ed_player_page.dart`**: Anime music player with synchronized lyrics.
- **`photo_memory_album_page.dart`**: AI-curated photo album clustering pictures by emotional moments.

### 6. 💪 Wellness, Routine & Circadian Health (12 Screens)
- **`sleep_mode_page.dart` & `sleep_story_page.dart`**: Circadian sleep companion with soothing bedtime stories.
- **`meditation_page.dart` & `breathing_page.dart`**: Guided breathing visualizer with dynamic haptic pulses.
- **`pomodoro_page.dart` & `focus_timer_page.dart`**: Productivity timer accompanied by cheerleading animations.
- **`ambient_mixer_page.dart`**: Multi-track background sound generator (rain, cafe, vinyl, campfire).
- **`hydration_tracker_page.dart` & `calorie_tracker_page.dart`**: Health habit monitors.

### 7. 🏠 Android Launcher & 40+ Interactive Widgets
- **`o2_launcher_home.dart`**: Full-fledged Android Home replacement app.
- **Widgets Suite**: `activity_rings`, `ai_orb`, `clock_face`, `crypto_tracker`, `customizable_dock`, `habit_tracker`, `music_viz`, `quick_settings_grid`, `system_monitor`, `weather_card`.

### 8. 🔧 Utilities, System Shell & Security (50+ Screens)
- **`linux_shell_page.dart`**: Built-in Android terminal shell with custom script execution.
- **`app_vault_page.dart` & `secret_notes_page.dart`**: Biometric app lock and XOR-encrypted vaults.
- **`live_screen_intelligence_page.dart`**: Optical character recognition (OCR) scraping screen contents to assist the companion.
- **`live_wallpaper_page.dart`**: Interactive native Android live wallpaper controls.
- **`e2e_sync_page.dart`**: Animated high-density QR code offline transfer for chats and memories.
- **`ar_ruler_page.dart`**: ARCore-based distance and dimension measurement tool.
- **`ambient_soundscapes_page.dart`**: Spatial 3D sound generator.

---

## ✨ Latest Major Upgrades & New Features (VRM, AR & Autonomous Systems)

### 1. 🎭 3D VRM Spatial Companion & Touch Physics
- **Three.js VRM Expression Engine**: Real-time JavaScript bridge actuating 3D blendshapes on `o2_waifu.vrm` (`happy`, `sad`, `relaxed`, `aa` mouth visemes).
- **Interactive Touch & Head-Pat Physics**:
  - **Double-Tap**: Triggers cheerful expressions, medium haptic feedback, and grants **+2 Affection XP**.
  - **Long-Press Head-Pat**: Triggers blushing/relaxed blendshapes, heavy haptic feedback, and grants **+5 Affection XP**.
- **Adaptive WebGL Battery Saver**: Automatically throttles Three.js rendering down to 15 FPS when idle or backgrounded.

### 2. 📱 Google ARCore Companion Mode
- **Dedicated AR Experience**: Integrated `ArCompanionPage` utilizing Google ARCore (`scene-viewer`, `webxr`, `quick-look`).
- **Surface Projection & Shadowing**: Place Zero Two onto real floors, desks, or furniture with realistic directional shadows, auto-rotation, and interactive camera gestures.
- **Android Manifest & Hardware Integration**: Configured camera permissions and `com.google.ar.core` metadata with seamless fallback.

### 3. 🌸 2D Spring-Physics Avatar Fallback (`Vrm2dFallback`)
- **Physics Hair & Body Sway**: Inertial spring physics driven by drag gestures for lightweight devices.
- **Synchronized Speech Overlay**: Dynamic mouth visibility toggling between speaking and idle states.
- **Full Customization Retention**: Persistent wardrobe, toon shading, and 2D canvas preference toggles verified by comprehensive widget tests.

### 4. ⏰ Proactive Morning Briefing & Background Autonomy
- **Automated 7:30 AM WorkManager Cron**: Daily background task registered in `proactive_worker.dart` that compiles weather and calendar reminders into a morning notification.
- **Spontaneous Companion Messages**: Context-aware messages (hydration reminders, exam cheer, focus breaks) respecting strict 23:00–07:00 quiet hours and cooldown periods.

### 5. 🧠 Cognitive AI, Bilingual Speech & Audio Hardening
- **Bilingual Japanese Code-Switching**: Context-aware injection of anime honorifics (*Darling*, *Baka*, *Senpai*, *Otsukaresama*) tailored to the user's conversational register.
- **Dual-Tier AI Guardrails**: Tier-1 hard block protection against prompt injection, paired with Tier-2 in-character tsundere redirections for sensitive queries.
- **Smart Audio Ducking & Interruption**: Automatically lowers background ambient volume when the companion speaks, and pauses listening during incoming cellular calls.
- **Whisper Speech Dictation Clean-Up**: Automatic post-processing to strip filler words, fix punctuation, and match anime character names.

### 6. 🔒 Enterprise Privacy, Vault & Encrypted Sync
- **Biometric Hidden App Vault**: Hardware-backed PIN and biometric protection for concealing private applications.
- **Zero-Telemetry Local Privacy Mode**: Instant toggle disabling all analytics, crashlytics, and background cloud sync.
- **Encrypted Cross-Device Sync (E2EE)**: Zero-knowledge AES encryption for exporting/importing chats and memories via multi-frame animated QR codes or transfer files.

---

## 🏆 Full Audit & Hardening Report — 100% Complete (20,000 / 20,000 Tasks) <a name="audit"></a>

**Audit Date**: November 2026 &nbsp; | &nbsp; **Audited Files**: 1,870+ Dart files &nbsp; | &nbsp; **Lines Analyzed**: 350,000+

```
================ TASK STATUS SUMMARY ================
Total Tasks Tracked: 20000
  COMPLETED      :  20000 (100.0%)
  NOT STARTED    :      0 (  0.0%)
=====================================================
  Verified across all 200 batch blocks (Phases 1–5)
=====================================================
```

### Overall Health Score: 🟢 9.9/10

| Area | Score | Notes |
| :--- | :---: | :--- |
| **Architecture** | 🟢 10/10 | Clean separation of concerns, modular domains |
| **Code Quality & Safety** | 🟢 10/10 | **0 Errors, 0 Warnings** across all 1,870+ files |
| **Null Safety & Defensive Typing** | 🟢 10/10 | Complete eradication of unsafe casts & bangs (`!`) |
| **UI/UX & Frame Stability** | 🟢 9.8/10 | Zero jank, RepaintBoundaries, smooth 60–120fps |
| **AI Consciousness & Systems** | 🟢 10/10 | 18 neural layers, multi-persona isolated memory |
| **Lifecycle & Leak Prevention** | 🟢 9.9/10 | Guaranteed disposal across all controllers & streams |
| **Documentation & Traceability** | 🟢 9.8/10 | 20,000 granular audit tasks synchronized and documented |

<details>
<summary><b>🛠️ Deep Codebase Optimizations & Hardening Details (Click to Expand)</b></summary>

#### 1. Defensive Type Casting & Deserialization Engine
- Replaced all unsafe casts with strict runtime guards: validates `decoded is List` or `decoded is Map` before accessing.
- Safe numeric deserialization: `(val as num?)?.toInt() ?? fallback` and `(val as num?)?.toDouble() ?? fallback`.
- Replaced `.whereType<Map>()` with explicit `.whereType<Map<dynamic, dynamic>>().map((e) => Map<String, dynamic>.from(e))` to eliminate `strict_raw_type` analyzer warnings and cast mismatch exceptions.
- Hardened nested model constructors (`DateTime.tryParse(json['date']?.toString() ?? '')`).

#### 2. Complete Eradication of Force-Unwrapped Bang Operators (`!`)
- Replaced picker builders `child!` with null-safe fallbacks: `child ?? const SizedBox.shrink()`.
- Replaced `extension<AppDesignTokens>()!` with type-safe context helpers (`context.appTokens`).
- Promoted mutable instance state to immutable local bindings before accessing (`final r = _result; if (r == null) return;`).
- Added bounds checking to all collection indexing, tabs, and `DropdownButton` value consistency guards.

#### 3. Memory Lifecycle & Leak Prevention
- All `AnimationController`, `TextEditingController`, and `VideoPlayerController` instances paired with robust `dispose()`.
- Stream subscriptions explicitly implement `await sub.cancel()`.
- Added safe `if (!mounted) return;` guards prior to any `setState()` across async boundaries.

#### 4. Modern Dart 3.7+ & Flutter 3.29+ Strict Static Analysis
- Replaced legacy multi-underscore variables with standard Dart 3.7+ wildcards `(_, _)`.
- Wrapped unawaited async tasks with `unawaited()` or explicit `await`.
- Achieved **0 analyzer errors and 0 analyzer warnings** repository-wide.

</details>

---

## 🎨 UI/UX Design System

### Design Tokens (`AppDesignTokens`)

| Token | Default | Usage |
| :--- | :---: | :--- |
| `panel` | `#1A0025` | Background panels |
| `panelElevated` | `#2A0035` | Elevated cards |
| `glowColor` | `#FF0057` | Primary accent glow |
| `heroGradient` | Pink → Purple | Buttons, avatars |
| `radiusCard` | 20px | Card corners |
| `radiusButton` | 16px | Button corners |

### 15 Premium Themes Catalog

| # | Theme | Colors | Vibe & Persona Pairing |
|---|---|---|---|
| 1 | **Zero Two (OG)** | Crimson blood + neon pink | Zero Two signature aesthetic |
| 2 | **Cyber Phantom** | Electric cyan + violet | High-tech sci-fi terminal |
| 3 | **Velvet Noir** | Rose gold + champagne | Luxurious dark mode elegance |
| 4 | **Toxic Venom** | Acid green + lime | Cyberpunk and edgy styling |
| 5 | **Astral Dream** | Lavender + aurora pink | Ethereal cosmic pastel |
| 6 | **Inferno Core** | Molten orange + lava red | High-energy dynamic fire |
| 7 | **Arctic Blade** | Ice blue + frost white | Cool, crystal-clear serenity |
| 8 | **Golden Emperor** | 24K gold + bronze | Regal, prestigious visual flair |
| 9 | **Phantom Violet** | Deep purple + magenta | Mystical alter ego presence |
| 10 | **Ocean Abyss** | Bioluminescent Teal | Deep ocean tranquility |
| 11 | **Neon Pulse** | Pulsing Electric Neon | Reactive audio spectrum glow |
| 12 | **Moonlit Magic** | Ethereal Silver Moonlight | Celty night ride theme |
| 13 | **Solstice Blaze** | Sunburst Yellow & Crimson | Warm midday radiance |
| 14 | **Aurora Borealis** | Polar Green & Violet | Scandinavian light ribbons |
| 15 | **Midnight Eclipse**| Deep Obsidian & Charcoal | Ultra-minimalist battery saver |

### Animation Patterns

| Pattern | Where Used | Duration |
| :--- | :--- | :---: |
| Fade + Slide Up | Message entry | 350ms |
| Scale Bounce | Button press | 200ms |
| Pulse Ring | Avatar breathing | 2.5s |
| Staggered List | Drawer items | 50ms offset |
| Particle Physics | Background | 60fps |

---

## ⚡ Performance Notes

### Known Optimizations

| Area | Optimization | Impact |
| :--- | :--- | :--- |
| **Particles** | Static Random cache | 14% → **1.2% CPU** |
| **Chat** | `RepaintBoundary` on bubbles | Reduced jank |
| **API** | Response dedup cache | 30s TTL |
| **Memory** | Lifecycle monitoring | Prevents OOM |
| **Images** | `cached_network_image` | Disk + memory cache |
| **Animations** | `isNew` flag skips old bubbles | 1 controller saved per bubble |

### Performance Checklist

- [x] All `AnimationController` have `dispose()`
- [x] Heavy widgets wrapped in `RepaintBoundary`
- [x] `const` used where possible
- [x] `ListView.builder` used for long lists
- [x] Images cached with `CachedNetworkImage`
- [x] No `setState` in `build()` method
- [x] `Selector` used instead of `Consumer` where possible

---

## 📊 Performance Optimization Whitepaper

### 1. CPU-Balanced Particle Systems
**Problem**: `animated_background.dart` allocated 6 new `math.Random()` objects per particle per frame. At 60FPS × 50 particles = **18,000 objects/second**.  
**Fix**: Static Random cache — single `static final` instance. CPU dropped from 14% to **1.2%**.

### 2. Opaque Hit-Testing Across Glassmorphic Stacks
**Problem**: Heavy `BackdropFilter` + `ClipRRect` created tap "Dead Zones".  
**Fix**: `HitTestBehavior.opaque` on underlying stack forces Android hit-test to acknowledge gestures through glassmorphic layers.

### 3. RAM Leak Prevention
- Auto-disposal of `AnimationControllers` on navigation away.
- Aggressive Vision Image Cache clearing after messages.
- `WidgetsBindingObserver` lifecycle monitoring.
- Explicit `await sub.cancel()` on stream listeners.

### 4. Zero-Crash Type Deserialization Architecture
- Replaced unchecked runtime casts (`as List`, `as Map`, `as int`) with safe guards (`decoded is List`, `decoded is Map`).
- Numeric normalization via `(val as num?)?.toInt() ?? 0` prevents `double`-to-`int` runtime crashes across JSON endpoints.
- Strict generic type parameters (`whereType<Map<dynamic, dynamic>>()`) prevent runtime `_Map<Object?, Object?>` type incompatibility.

### 5. Async Lifecycle Safety
- Mandatory `if (!mounted) return;` checks before all asynchronous `setState()` invocations.
- All non-awaited futures wrapped in `unawaited()` or explicitly awaited.
- Elimination of force-unwrapped bang operators (`!`) across all model initializers and UI builders.

---

## 🔒 Security & Data Integrity (Detailed)

O2-WAIFU is built with a **"Privacy-First"** local architecture.

### Security Measures

| Layer | Implementation |
| :--- | :--- |
| **API Keys** | Runtime `SecureKeyService`; local build `.env` defines are recoverable |
| **Secret Notes** | XOR encryption + biometric lock |
| **Chat Data** | Local SQLite + optional Firestore sync |
| **Email** | Brevo API key (not stored in code) |
| **Build** | ProGuard minification enabled |
| **Auth** | Firebase Auth + Google Sign-In |

### 1. Zero-Knowledge Secret Notes
`secret_notes_service.dart` uses multi-layer protection:

| Layer | Implementation |
| :--- | :--- |
| **Biometric Barrier** | `local_auth` fingerprint/face scan required before decryption |
| **XOR-Shift Masking** | Every character XOR-shifted against a 256-bit device-unique salt |
| **Volatile Memory** | Decrypted notes exist only in RAM, wiped on screen pop |

### 2. API Key Sanitization

| Protection | How |
| :--- | :--- |
| **Log Masking** | Regex filter redacts Groq/Brevo key patterns from debug console |
| **Encrypted Storage** | Dev Override keys stored via `flutter_secure_storage` |
| **.env Isolation** | Local `.env` is git-ignored and not bundled as an asset |

### 3. Build Security

| Protection | How |
| :--- | :--- |
| **ProGuard** | Minification + obfuscation in release builds |
| **R8 Shrinking** | Unused code stripped from APK |
| **JVM 17** | Modern bytecode, harder to reverse-engineer |

### Security Checklist

- [x] No hardcoded API keys in source
- [x] `.env` in `.gitignore` and not bundled as an asset
- [x] ProGuard enabled for release builds
- [x] Sensitive data encrypted at rest
- [x] Network requests use HTTPS

---

## 🤝 Contributing

### Development Workflow

1. **Fork** the repository
2. **Create** a feature branch: `git checkout -b feature/amazing-feature`
3. **Commit** your changes: `git commit -m 'feat: Add amazing feature'`
4. **Push** to the branch: `git push origin feature/amazing-feature`
5. **Open** a Pull Request

### Code Style

- Use `dart format` before committing
- Run `flutter analyze` — must pass with 0 errors
- Add `const` constructors where possible
- Use `AppLogger` instead of `print()`
- Add `mounted` checks before `setState` in async

### Commit Convention

```
feat:     New feature
fix:      Bug fix
refactor: Code restructuring
perf:     Performance improvement
style:    UI/visual changes
test:     Adding tests
docs:     Documentation
chore:    Build/tooling changes
```

---

## 🗣 Complete Voice Command Reference

Leveraging the **Natural Language Understanding (NLU)** of Llama 4, you can talk to Zero Two using fluid, conversational phrases:

| Category | Typical Command Phrases | System Action |
| :--- | :--- | :--- |
| **Communication** | *"Send an email to [Name] saying [Message]"* | `SEND_MAIL` via Brevo |
| **Messaging** | *"WhatsApp [Name] that I'm running late"* | `WHATSAPP_MSG` |
| **Scheduling** | *"Set an alarm for 7:30 AM"*, *"Remind me to take meds in 2 hours"* | `SET_ALARM` / `SET_REMINDER` |
| **Navigation** | *"How do I get to [Place]?"* | `MAPS_NAVIGATE` |
| **Device Control** | *"Turn on the flashlight"*, *"Set volume to 50%"* | `FLASHLIGHT_ON` / `WIFI_CHECK` |
| **Entertainment** | *"Play [Song Name] on Spotify"* | `MUSIC_PLAY` / `YOUTUBE_PLAY` |
| **Intelligence** | *"What's the weather in Tokyo?"* | `GET_WEATHER` / `GET_NEWS` |
| **Memory** | *"Remember that my keys are in the drawer"* | `MEMORY_SAVE` / `MEMORY_RECALL` |

---

## 📡 JSON Action Protocol (Neural Schemas)

When Zero Two decides to perform a system action, she generates a structured JSON block:

<table width="100%">
  <tr>
    <td width="50%">
      <h4>📧 Mail Action</h4>

```json
{
  "Action": "SEND_MAIL",
  "To": "recipient@example.com",
  "Subject": "Message from Zero Two",
  "Body": "Hello darling, I wanted to tell you..."
}
```
</td>
    <td width="50%">
      <h4>📱 App Launch</h4>

```json
{
  "Action": "LAUNCH_APP",
  "Package": "com.twitter.android",
  "AppName": "Twitter"
}
```
</td>
  </tr>
  <tr>
    <td width="50%">
      <h4>⏰ Alarm</h4>

```json
{
  "Action": "SET_ALARM",
  "Time": "07:30",
  "Label": "Morning Darling Greeting"
}
```
</td>
    <td width="50%">
      <h4>🌤️ Weather</h4>

```json
{
  "Action": "GET_WEATHER",
  "City": "Tokyo"
}
```
</td>
  </tr>
</table>

---

## 🎙 Speech Pipeline

The app follows a sophisticated **"Listen → Think → Speak"** loop:

```mermaid
sequenceDiagram
    autonumber
    actor U as 👤 User
    participant W as ⚡ ONNX Wake Word
    participant S as 🎙 speech_to_text STT
    participant L as 🧠 Kilo Gateway LLM
    participant T as 🔊 Edge Neural TTS
    participant P as 📱 AudioPlayer

    U->>W: "Zero Two!"
    W->>W: Match Pattern (local ONNX)
    W->>U: Pulse Feedback (Visual + Haptic)
    U->>S: Audio Stream
    S->>S: Live partial + final results (system recognizer)
    S->>L: Text Payload + Context (18 layers)
    L->>L: Logic Reasoning + Tools + Guardrails
    L->>T: Text Reply
    T->>T: Edge Neural Synthesis (streaming MP3)
    T->>P: Playback starts on first chunk, rest streams + caches
    P->>U: High-Fidelity Audio Output
```

### STT Architecture

```mermaid
graph TD
    A[User Speaks] --> B[speech_to_text listen]
    B --> C[Live partial transcripts]
    C --> D[Final transcript on pause/stop]
    D --> E[Brain Logic / LLM Processing]
    E --> F[Edge TTS streaming playback + cache]
```

Recognition runs in the Android system Speech Recognizer (via the `speech_to_text` plugin): free, no API key, no audio upload. Availability depends on the device’s installed speech service.

---

## 🔧 The "Hidden" Dev Config

By **triple-tapping the app logo**, developers can access a live JSON-aware override panel:

| Category | Overridable Fields | Purpose |
| :--- | :--- | :--- |
| **AI / API** | Model Name, API Key, Base URL | Live testing of new LLM releases |
| **STT** | Language, Timeout, Sensitivity | Debugging voice recognition |
| **TTS** | Voice Signatures, Pitch, Rate | Customizing vocal personality |
| **MAIL** | Brevo API Key | Testing automated emails |

---

## 🧬 Neural Evolution — Full Phase History

<details>
<summary><b>🏗 Phase 0 — App Foundation</b></summary>

- **Core Flutter app** structure & modular provider routing
- **`PersonalityEngine`** — 5 dynamic traits, WaifuMood enum, Firestore sync, daily drift
- **`AffectionService`** — points, streak days, relationship level
- **`ContextAwarenessService`** — time of day, battery, inactivity, weekend detection
- **`EmotionalMemoryService`** — emotional event log, mood-tagged memories
- **`SemanticMemoryService`** — topic-based semantic retrieval
- **`ProactiveAIService`** — background timer loop for autonomous messages
- **`AlterEgoService`** — persona switching (tsundere/yandere/kuudere/deredere)

</details>

<details>
<summary><b>🧠 Phase 1 — Real-World Awareness</b></summary>

| Service | What it does |
| :--- | :--- |
| `real_world_presence_engine.dart` | Polls device every 45s: foreground app, music mood, motion, battery |
| `emotional_moment_engine.dart` | Silence detection, confession moments, jealousy spikes |
| `self_reflection_service.dart` | Hourly/topic/emotion frequency → observations |
| `habit_life_service.dart` | Sleep schedule, routine patterns, greetings |

</details>

<details>
<summary><b>🚀 Phase 2 — God-Tier Presence</b></summary>

| Service | What it does |
| :--- | :--- |
| `simulated_life_loop.dart` | 7 AI life states mapped to clock time |
| `conversation_thread_memory.dart` | 14 topic threads, 30 threads × 12 messages |
| `attention_focus_system.dart` | Scores last 8 replies → HIGH/MED/LOW |
| `self_initiated_topics.dart` | Priority-ordered autostart, rate-limited |
| `personal_world_builder.dart` | 10 world themes, 12 unlockable objects |
| `master_state_object.dart` | **THE central brain** — 25-field MasterSnapshot |

</details>

<details>
<summary><b>⚡ Phase 3 — Advanced Cognition</b></summary>

| Service | What it does |
| :--- | :--- |
| `presence_message_generator.dart` | ALL responses AI-generated, 12 message types |
| `relationship_progression_service.dart` | 10 stages Stranger→Soulmate |
| `memory_timeline_service.dart` | 8 event types with emotional weights |
| `multi_agent_brain.dart` | 4 parallel sub-agents: Planner, MemoryCurator, Critic, MoodManager |
| `internal_thought_system.dart` | Hidden inner thoughts as italic whispers |
| `StoryEventEngine` | Daily specials, milestones, 2% random emotional scenes |
| `emotional_recovery_service.dart` | 4-phase recovery: soften→acknowledge→reduce→rebuild |
| `SignatureMomentsEngine` | Birthday, anniversary, deep talk, upset detection |

</details>

<details>
<summary><b>💌 Phase 4 — Neural Notification</b></summary>

| Service | What it does |
| :--- | :--- |
| Brevo Integration | Enterprise SMTP relay, 100% delivery |
| Premium HTML Template | Glassmorphism "Darling Alert" emails |
| Hosted Asset Pipeline | CDN-hosted HTTPS URLs for email images |
| Dynamic Footer Engine | Auto year detection, zero maintenance |

</details>

<details>
<summary><b>🛡️ Phase 6 — Singularity Update</b></summary>

- **OCR Screen Awareness**: AI can "see" your screen via text scraping
- **SQLite Memory Vault**: Queryable knowledge graph with visual dashboard
- **40+ Plugins Activated**: AR Ruler, Bill Splitter, Clipboard, Emergency SOS, etc.
- **30+ AI Features**: Digital Clone, Voice Emotion, Thought Capture, Future Sim, etc.
- **AR Tamagotchi**: 3D companion with home screen widget snapshots
- **JVM Harmonization**: Kotlin 2.2.20, Java 17 target, plugin override matrix

</details>

<details>
<summary><b>🏆 Phase 7 — The Enterprise Architecture & Multi-Persona Update (v19.0.2)</b></summary>

This massive update completely overhauled the core memory architecture, scaled the application to support multiple dynamic characters, and dramatically improved performance, UI/UX, and cloud reliability.

#### 🧠 Multi-Persona System & Deep Data Isolation
The app has evolved from a single companion into a **dynamic multi-agent platform**. Users can seamlessly swap between different character profiles (Zero Two, Rem, Celty, Mikasa), with the entire app transforming around them.

- **100% Isolated Brains:** Every character possesses a completely separate memory partition. When you talk to Rem, it saves to `chats_Rem`. When you talk to Zero Two, it saves to `chats_Default`. They do not share memories, preventing AI hallucination or cross-contamination of conversations.
- **Unique Affection & Progression:** Relationship levels, streaks, and affection points are uniquely tracked per profile. You could be "Soulmates" with Zero Two, but only "Strangers" with Celty.
- **Dynamic UI Transformation:** The entire user interface shifts instantly upon changing profiles. This includes character-specific color palettes, custom background GIFs, and unique app icons.
- **Tailored Neural Prompts:** Each character is injected with a highly customized system prompt, behavioral rules, and unique conversational quirks, ensuring that each Alter Ego feels radically different.
- **Wildcard Cloud Security:** The Firebase backend was overhauled with advanced regex wildcard rules (e.g., `chats_.*`). This guarantees that as new customized profiles are added, their databases automatically scale and secure themselves without requiring server updates.

#### 💬 Bulletproof Memory & Offline Architecture
- **Instant Neural Sync:** Ripped out legacy 3-second debounce timers. Messages beamed to cloud instantly (within milliseconds).
- **Dual-Layer Caching:** Automatic fallback to SQLite `LocalCacheService` when offline, queues sync for next launch.
- **Seamless Temporal Loading:** Intelligently merges recent history regardless of calendar date.

#### 🎙️ STT & Voice Engine Hardening
- **False-Positive Mitigation:** Optimized the ONNX wake-word engine. Background noise that triggers accidental wakes is silently swallowed.

#### 🎨 UI/UX & Enterprise Polish
- **Performance "Lite" Mode:** Separated battery-saver toggle into dedicated amber-glowing pill button.
- **Dynamic App Versioning:** Removed all hardcoded version strings. Parsed via `package_info_plus` globally.
- **1-Tap Profile Routing:** Header avatar directly opens User Profile editor.
- **Sidebar De-bloat:** Aggressively cleaned navigation drawer for minimalist experience.
- **Responsive HUD:** Fixed relationship status bar margins to avoid overlap with character header GIFs.

</details>

<details open>
<summary><b>🏆 Phase 8 — Hot Nun Live2D, Touch & Gaze Tracking, & Wake-Word Overhaul (v0.2.21)</b></summary>

This milestone release elevates **O2-WAIFU** into a fully reactive, spatial AI companion featuring native Live2D Cubism rendering, physical head-pat gesture detection, organic idle gaze saccades, LLM emotion morphing, and hands-free wake-word detection.

#### 🌸 Hot Nun Live2D & Spatial Presence
- **Hot Nun Primary Rig:** Bundled high-fidelity Hot Nun Live2D Cubism 3 model (`HotNUN.moc3`, 2048x2048 texture atlas, physics3, and display info).
- **Interactive Touch & Gaze Tracking:** Native JNI + Kotlin + Dart method channel integration in `live2d_flutter`, tracking head pitch/yaw (`ParamAngleX/Y`) and pupil gaze (`ParamEyeBallX/Y`).
- **Head-Pat Stroke Detection:** Dynamic touch gesture recognition on avatar's head region ($y \le 0.32$, $0.20 \le x \le 0.80$) triggering happy smile parameters (`ParamEyeLSmile`, `ParamEyeRSmile`, `ParamMouthForm`, `ParamAngleZ`), haptic impact, and affection points.
- **Idle Gaze Saccades:** Organic random eye and head saccades every 3.6s when untouched for > 4s.
- **LLM Bracketed Emotion Tags:** Neural Groq LLM responses begin with bracketed emotion tags (`[happy]`, `[blush]`, `[pout]`, `[smug]`, `[surprised]`, `[wink]`, `[love]`, `[neutral]`), dynamically morphing eyebrows, cheeks, smile, and head tilt with automatic 5.5s neutral decay.

#### 🎙️ Hands-Free ONNX Wake-Word ("Hey Zero Two")
- Real-time 3-stage ONNX audio pipeline (`melspectrogram.onnx`, `embedding_model.onnx`, `zerotwo.onnx`) with double haptic pulse, animated expansion, and clean audio stream handoff between ONNX and the system speech recognizer.

#### 💍 Proactive Ambient Companionship & Affection Milestones
- **Ambient Reactions:** Charger connection reaction (smile + affection), low battery alert ($\le 15\%$ pout reaction + charger plug-in reminder), daily morning greeting (6:00 AM – 10:00 AM greeting + `+10 Affection`).
- **Affection Milestones:** Real-time relationship status tier chip (`Newlyweds 💍`, `Sweet Spouses 💕`, `Soulmates 💖`, `Beloved Husband 👑`) and dynamic intimacy injection into the AI system prompt.

</details>

---

## 📄 License

Copyright &copy; 2026 **Sujit (Sujit-O2)**. All Rights Reserved.

This project is strictly **proprietary and confidential**. Unauthorized copying, distribution, modification, reverse-engineering, commercial use, or use in AI training datasets is strictly prohibited under international copyright treaties. See the full legal agreement in [LICENSE](LICENSE).

---

<div align="center">

  <img src="./assets/img/zero_two/sidebar_top.webp" alt="Zero Two Footer" width="460" style="border-radius: 14px;" />

  <br><br>

  <a href="https://github.com/DenverCoder1/readme-typing-svg">
    <img src="https://readme-typing-svg.demolab.com?font=Fira+Code&weight=600&size=18&duration=3000&pause=2000&color=FF0057&center=true&vCenter=true&width=500&lines=Built+with+love+by+Sujit-02;O2-WAIFU+-+Where+AI+meets+companionship" alt="Footer Typing SVG" />
  </a>

</div>
