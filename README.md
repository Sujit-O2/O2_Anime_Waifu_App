![02](assets/img/front.png)

# 🧠 O2-WAIFU — Neural Companion Framework

> *A High-Performance, State-Aware, Multi-Model Neural Assistant*

---

## 📖 Table of Contents

- [Project Overview](#-project-overview)
- [Architecture](#-architecture)
- [Tech Stack](#-tech-stack)
- [Setup & Installation](#-setup--installation)
- [Project Structure](#-project-structure)
- [🧠 AI Brain — The Consciousness Map](#-ai-brain--the-consciousness-map)
- [📊 Feature Inventory](#-feature-inventory)
- [🔍 Full Audit Report](#-full-audit-report-)
- [📋 Status Tracker — What Needs Work](#-status-tracker--what-needs-work)
- [🛠 How to Enhance — Step-by-Step Guide](#-how-to-enhance--step-by-step-guide)
- [🎨 UI/UX Design System](#-uiux-design-system)
- [⚡ Performance Notes](#-performance-notes)
- [🔒 Security](#-security)
- [🧪 Testing & Validation](#-testing--validation)
- [🚀 Release History](#-release-history)
- [🤝 Contributing](#-contributing)
- [🗣 Voice Command Reference](#-complete-voice-command-reference)
- [📡 JSON Action Protocol](#-json-action-protocol-neural-schemas)
- [🎙 Speech Pipeline](#-speech-pipeline)
- [🔧 Dev Config](#-the-hidden-dev-config)
- [🧬 Phase History](#-neural-evolution--full-phase-history)

---

## 🌌 Project Overview

O2-WAIFU is not just a chat app — it is a **full-scale Neural Companion Framework** built on Flutter. It leverages low-latency edge computing (Groq) for real-time speech-to-text (STT), large language model (LLM) reasoning, and neural text-to-speech (TTS).

### Key Stats

| Metric | Value |
|--------|-------|
| **Dart Files** | 450+ |
| **Lines of Code** | 165,000+ |
| **Feature Screens** | 100+ |
| **AI Consciousness Layers** | 18 |
| **Theme System** | 15 premium themes |
| **Flutter Analyze** | ✅ 0 critical errors |
| **Android SDK** | compileSdk 35, minSdk 24 |

### Core Capabilities

- 🗣️ **Voice Pipeline**: Wake Word → STT (Groq Whisper) → LLM (Llama 4) → TTS (Neural Voice)
- 🧠 **18-Layer AI Brain**: Personality engine, emotion detection, proactive messaging, memory systems
- 🎨 **Premium UI**: Glassmorphism, particle effects, 15 themes, smooth animations
- 🔒 **Privacy-First**: Local encryption, biometric locks, zero-knowledge architecture
- 📱 **Always-On**: Android Foreground Service with wake-word detection in deep sleep

---

## 🏗 Architecture

```mermaid
graph TD
    subgraph UI [User Interface]
        A[Chat Screen] --> B[Theme Engine]
        A --> C[Video Player]
        A --> D[100+ Feature Screens]
        B --> E[Glassmorphism & Particles]
    end

    subgraph Brain [AI Brain / Consciousness]
        MSO[🧠 Master State Object]
        PE[Personality Engine]
        MAB[Multi-Agent Brain]
        PMG[Presence Message Generator]
        RPS[Relationship Progression]
        
        MSO --> PE
        MSO --> MAB
        MSO --> PMG
        MSO --> RPS
    end

    subgraph Services [Core Services]
        F[AssistantModeService]
        G[WakeWordService]
        H[SpeechService - STT]
        I[ApiService - LLM]
        J[TtsService - TTS]
        K[MemoryService]
        L[ForegroundService]
    end

    subgraph Data [Persistence]
        M[SharedPreferences]
        N[Groq Cloud API]
        O[Cloudinary CDN]
        P[Firestore]
        Q[SQLite]
    end

    A <--> Brain
    Brain <--> Services
    Services <--> Data
    L -- Keeps Alive --> G
```

---

## 🛠 Tech Stack

| Layer | Technology |
|-------|-----------|
| **Framework** | Flutter 3.x (Dart) |
| **LLM** | Groq API (Llama 4 Scout/Maverick) |
| **STT** | Groq Whisper / Gladia Streaming |
| **TTS** | Groq Neural Voice (Orpheus) |
| **Wake Word** | Custom ONNX Neural Classifier |
| **State Management** | Provider + ChangeNotifier |
| **Database** | SQLite + Firestore |
| **Email** | Brevo SMTP API |
| **Storage** | Cloudinary (images/video) |
| **Auth** | Firebase Auth + Google Sign-In |
| **Build** | Kotlin 2.2.20, Gradle DSL |

---

## 🚀 Setup & Installation

### Prerequisites
- Flutter SDK 3.x
- Android Studio / VS Code
- Java 17+ (for Android builds)
- Groq API key
- Firebase project (optional)

### Step-by-Step

```bash
# 1. Clone the repository
git clone https://github.com/your-repo/O2-WAIFU.git
cd O2-WAIFU

# 2. Install dependencies
flutter pub get

# 3. Create environment file
cp .example.env .env

# 4. Edit .env with your API keys
#    - GROQ_API_KEY (required)
#    - BREVO_API_KEY (for email features)
#    - OPENWEATHER_API_KEY (for weather)
#    - CLOUDINARY_URL (for media upload)

# 5. Run the app
flutter run
```

### Build for Release

```bash
# Debug build
flutter build apk --debug

# Release build
flutter build apk --release

# App Bundle (Play Store)
flutter build appbundle --release
```

---

## 📂 Project Structure

```
lib/
├── main.dart                          # App entry & bootstrap
├── config/                            # Themes, performance config
│   ├── app_themes.dart                # 15 premium themes + design tokens
│   ├── new_premium_themes.dart        # Neon Pulse, Moonlit Magic, etc.
│   └── performance_config.dart        # Frame budget settings
├── core/                              # Architecture layer
│   ├── providers/                     # State management
│   │   ├── chat_provider.dart         # Chat state
│   │   ├── settings_provider.dart     # User settings
│   │   ├── theme_provider.dart        # Theme state
│   │   └── voice_provider.dart        # Voice state
│   ├── router/                        # Navigation
│   │   └── app_router.dart            # 70+ named routes
│   ├── repositories/                  # Data repositories
│   └── constants.dart                 # App-wide constants
├── models/                            # Data schemas
│   ├── chat_message.dart              # Chat message model
│   ├── anime_models.dart              # Anime data models
│   └── manga_models.dart              # Manga data models
├── screens/                           # 100+ feature screens
│   ├── chat/                          # Core chat
│   │   └── integrated_chat_screen.dart
│   ├── ai_advanced/                   # 15 AI screens
│   ├── ai_tools/                      # 15 AI tools
│   ├── games/                         # 30+ games
│   ├── creative/                      # 7 creative tools
│   ├── educational/                   # 4 learning screens
│   ├── financial/                     # 6 finance screens
│   ├── social/                        # 15+ social screens
│   ├── wellness/                      # 12 wellness screens
│   ├── media/                         # 12 media screens
│   ├── utilities/                     # 50+ utility screens
│   └── launcher/                      # Android launcher
├── services/                          # 60+ backend services
│   ├── ai_personalization/            # 20+ AI services
│   │   ├── personality_engine.dart    # 5 dynamic traits
│   │   ├── multi_agent_brain.dart     # 4 sub-agents
│   │   └── emotional_recovery_service.dart
│   ├── memory_context/                # 10+ memory services
│   ├── games_gamification/            # 8 game systems
│   ├── database_storage/              # DB & cache
│   └── ...                            # 20+ more service dirs
├── widgets/                           # 40+ reusable widgets
│   ├── premium_chat_bubble.dart       # Chat bubbles
│   ├── premium_input_bar.dart         # Glassmorphism input
│   ├── animated_background.dart       # Particle system
│   └── launcher/                      # 40+ launcher widgets
├── utils/                             # Utilities
│   ├── api_call.dart                  # Groq API client
│   ├── tts.dart                       # Text-to-speech
│   └── stt.dart                       # Speech-to-text
└── l10n/                              # Localization (4 languages)
```

---

## 🧠 AI Brain — The Consciousness Map

```mermaid
graph TD
    classDef phase0 fill:#f9f,stroke:#333,stroke-width:2px;
    classDef phase1 fill:#bbf,stroke:#333,stroke-width:2px;
    classDef phase2 fill:#bfb,stroke:#333,stroke-width:2px;
    classDef phase3 fill:#fbb,stroke:#333,stroke-width:2px;

    MSO((🧠 Master State Object)):::phase2
    
    subgraph P1 [Phase 1: Real-World Awareness]
        RWP[RealWorldPresenceEngine]:::phase1 --> MSO
        EME[EmotionalMomentEngine]:::phase1 --> MSO
        SRS[SelfReflectionService]:::phase1 --> MSO
        HLS[HabitLifeService]:::phase1 --> MSO
    end

    subgraph P2 [Phase 2: God-Tier Presence]
        SLL[SimulatedLifeLoop]:::phase2 --> MSO
        CTM[ConversationThreadMemory]:::phase2 --> MSO
        AFS[AttentionFocusSystem]:::phase2 --> MSO
        SIT[SelfInitiatedTopics]:::phase2 --> MSO
        PWB[PersonalWorldBuilder]:::phase2 --> MSO
    end

    subgraph P3 [Phase 3: Advanced Cognition]
        PMG[PresenceMessageGenerator]:::phase3
        RPS[RelationshipProgressionService]:::phase3
        MTS[MemoryTimelineService]:::phase3
        MAB[MultiAgentBrain]:::phase3
        
        MSO --> PMG
        MSO --> RPS
        MSO --> MTS
        MSO --> MAB
    end

    subgraph P0 [Phase 0: Foundation]
        PE[PersonalityEngine]:::phase0
        AS[AffectionService]:::phase0
        CAS[ContextAwarenessService]:::phase0
        
        PE -.-> MSO
        AS -.-> MSO
        CAS -.-> MSO
    end
```

### The 18 Consciousness Layers

| # | Layer | Service | What It Does |
|---|-------|---------|--------------|
| 1 | **Personality** | `personality_engine.dart` | 5 dynamic traits (affection/jealousy/trust/playfulness/dependency) |
| 2 | **Affection** | `affection_service.dart` | Points, streak days, relationship level |
| 3 | **Context** | `context_awareness_service.dart` | Time of day, battery, weekend detection |
| 4 | **Real-World** | `real_world_presence_engine.dart` | Foreground app, music mood, motion |
| 5 | **Emotional** | `emotional_moment_engine.dart` | Silence detection, confessions, jealousy |
| 6 | **Self-Reflection** | `self_reflection_service.dart` | Hourly/topic/emotion frequency tracking |
| 7 | **Habit** | `habit_life_service.dart` | Sleep schedule, routine patterns |
| 8 | **Life Loop** | `simulated_life_loop.dart` | 7 AI life states mapped to clock time |
| 9 | **Threads** | `conversation_thread_memory.dart` | 14 topic threads with follow-up detection |
| 10 | **Attention** | `attention_focus_system.dart` | Scores last 8 replies for engagement level |
| 11 | **Proactive** | `self_initiated_topics.dart` | Priority-ordered autostart topics |
| 12 | **World** | `personal_world_builder.dart` | 10 themes, 12 unlockable objects |
| 13 | **Presence** | `presence_message_generator.dart` | ALL responses AI-generated, zero hardcoded |
| 14 | **Progression** | `relationship_progression_service.dart` | 10 stages Stranger→Soulmate |
| 15 | **Timeline** | `memory_timeline_service.dart` | 8 event types with emotional weights |
| 16 | **Multi-Agent** | `multi_agent_brain.dart` | 4 parallel sub-agents after each exchange |
| 17 | **Recovery** | `emotional_recovery_service.dart` | 4-phase recovery arc |
| 18 | **Signature** | `signature_moments_engine.dart` | Birthday, anniversary, deep talk moments |

---

## 📊 Feature Inventory

### Complete Feature Map (100+ Screens)

| Category | Count | Screens | Status |
|----------|-------|---------|--------|
| **💬 Chat Core** | 3 | integrated_chat_screen, chat_home, chat_dashboard | ✅ Stable |
| **🧠 AI Advanced** | 15 | personality_evolution, emotional_ai, voice_emotion, alter_ego, semantic_memory, smart_reply, conversation_mode, enhanced_memory, emotional_memory, emotional_recovery, self_reflection, ai_copilot, ai_chef, ai_fashion, voice_conversation | ✅ Stable |
| **🎮 Games** | 30+ | gacha, truth_or_dare, trivia, word_puzzle, boss_battle, card_battle, escape_room, rhythm_game, memory_match, rock_paper_scissors, tic_tac_toe, etc. | ⚠️ Some need polish |
| **🎨 Creative** | 7 | art_direction, collaborative_storytelling, game_master, meme_generator, cosplay_guide, story_brancher, voice_acting | ⚠️ Some need polish |
| **🎓 Educational** | 4 | language_learning, personalized_learning, skill_gap_analyzer, debate_critical_thinking | ✅ Stable |
| **💰 Financial** | 6 | budget_coach, investment_companion, smart_invoice, expense_split, goal_progress, subscription_tracker | ⚠️ Some need polish |
| **🌍 Social** | 15+ | gift_intelligence, conflict_resolution, love_calculator, achievements, leaderboard, friends, memory_wall, relationship_timeline | ✅ Stable |
| **💪 Wellness** | 12 | mood_tracking, habit_tracker, sleep_mode, meditation, hydration, stress_detection, health_dashboard, pomodoro, focus_mode | ✅ Stable |
| **🎵 Media** | 12 | anime_calendar, manga_reader, watch_history, photo_album, anime_recommender, downloads, hianime_webview | ✅ Stable |
| **🔧 Utilities** | 50+ | qr_scanner, password_generator, bill_splitter, emergency_sos, clipboard_manager, weather, news, music_player, etc. | ✅ Stable |
| **🏠 Launcher** | 40+ widgets | clock, weather, calendar, notes, music, quick_settings, habit_tracker, pomodoro, world_clock, crypto_tracker, etc. | ⚠️ Some need polish |
| **🤖 AI Tools** | 15 | code_generator, dream_interpreter, poem_generator, recipe_recommender, relationship_coach, ai_art_generator, etc. | ⚠️ Some need polish |
| **🧪 Memory & AI** | 6 | voice_clone_training, dream_journal, relationship_heatmap, smart_photo_memory, conversation_bookmarks, emotion_timeline | ✅ Stable |

---

## 🔍 Full Audit Report <a name="audit"></a>

**Audit Date**: July 23, 2026  
**Audited Files**: 450+ Dart files  
**Lines Analyzed**: 165,000+  

### Overall Health Score: 🟢 8.5/10

| Area | Score | Notes |
|------|-------|-------|
| Architecture | 🟢 9/10 | Clean separation of concerns |
| Code Quality | 🟢 8/10 | Minor warnings, no critical errors |
| UI/UX | 🟢 9/10 | Premium glassmorphism, smooth animations |
| AI Systems | 🟢 9/10 | 18 consciousness layers, impressive |
| Performance | 🟡 7/10 | Some animation overhead possible |
| Testing | 🟡 6/10 | Limited test coverage |
| Documentation | 🟡 6/10 | Code comments good, user docs sparse |

### Issues Found

#### 🟢 No Critical Issues (0)

Your project has **zero critical errors**. `flutter analyze` shows no compilation errors.

#### 🟡 Warnings (Moderate Priority)

| # | Issue | Location | Impact | Fix Difficulty |
|---|-------|----------|--------|----------------|
| W1 | `use_build_context_synchronously` | `integrated_chat_screen.dart` + others | Potential crash if user navigates during async | 🟢 Easy — add `if (!mounted) return;` before `setState` |
| W2 | Unused imports | Various screens | Code bloat, slower analysis | 🟢 Easy — remove unused imports |
| W3 | Unused fields/variables | Various providers | Memory waste | 🟢 Easy — delete unused code |
| W4 | Unawaited futures in try blocks | `anilist_provider.dart`, `hianime_provider.dart` | Silent error swallowing | 🟡 Medium — add `await` or `unawaited()` |
| W5 | `prefer_const_constructors` | ~100+ locations | Minor perf gain | 🟢 Easy — add `const` keyword |
| W6 | `prefer_single_quotes` | ~50+ locations | Style consistency | 🟢 Easy — find & replace |
| W7 | Bare `print()` calls | Some older files | Debug noise in production | 🟢 Easy — replace with `AppLogger` |

#### 🟢 Info/Style (Low Priority)

| # | Issue | Recommendation |
|---|-------|----------------|
| I1 | Inconsistent error handling patterns | Standardize try/catch with `AppLogger` |
| I2 | Some screens lack `RepaintBoundary` | Add around heavy animations |
| I3 | Missing `dispose()` in some controllers | Audit all `AnimationController` usage |
| I4 | Hardcoded strings in some screens | Extract to constants or l10n |

---

> **Note:** Looking for the development roadmap, known issues, or how to contribute? Check out the [TODO & Developer Roadmap (TODO.md)](TODO.md).

## 🎨 UI/UX Design System

### Design Tokens (`AppDesignTokens`)

| Token | Default | Usage |
|-------|---------|-------|
| `panel` | `#1A0025` | Background panels |
| `panelElevated` | `#2A0035` | Elevated cards |
| `glowColor` | `#FF0057` | Primary accent glow |
| `heroGradient` | Pink → Purple | Buttons, avatars |
| `radiusCard` | 20px | Card corners |
| `radiusButton` | 16px | Button corners |

### Theme System

15 premium themes available:

| # | Theme | Colors |
|---|-------|--------|
| 1 | Zero Two (OG) | Crimson blood + neon pink |
| 2 | Cyber Phantom | Electric cyan + violet |
| 3 | Velvet Noir | Rose gold + champagne |
| 4 | Toxic Venom | Acid green + lime |
| 5 | Astral Dream | Lavender + aurora pink |
| 6 | Inferno Core | Molten orange + lava red |
| 7 | Arctic Blade | Ice blue + frost white |
| 8 | Golden Emperor | 24K gold + bronze |
| 9 | Phantom Violet | Deep purple + magenta |
| 10 | Ocean Abyss | Deep teal + bioluminescent |
| 11 | Neon Pulse | Electric neon + pulsing |
| 12 | Moonlit Magic | Ethereal moonlight |
| 13 | Solstice Blaze | Fiery summer |
| 14 | Aurora Borealis | Northern lights |
| 15 | Midnight Eclipse | Dark luxury |

### Animation Patterns

| Pattern | Where Used | Duration |
|---------|-----------|----------|
| Fade + Slide Up | Message entry | 350ms |
| Scale Bounce | Button press | 200ms |
| Pulse Ring | Avatar breathing | 2.5s |
| Staggered List | Drawer items | 50ms offset |
| Particle Physics | Background | 60fps |

---

## ⚡ Performance Notes

### Known Optimizations

| Area | Optimization | Impact |
|------|-------------|--------|
| **Particles** | Static Random cache | 14% → 1.2% CPU |
| **Chat** | `RepaintBoundary` on bubbles | Reduced jank |
| **API** | Response dedup cache | 30s TTL |
| **Memory** | Lifecycle monitoring | Prevents OOM |
| **Images** | `cached_network_image` | Disk + memory cache |
| **Animations** | `isNew` flag skips old bubbles | 1 controller saved per bubble |

### Performance Checklist

- [ ] All `AnimationController` have `dispose()`
- [ ] Heavy widgets wrapped in `RepaintBoundary`
- [ ] `const` used where possible
- [ ] `ListView.builder` used for long lists
- [ ] Images cached with `CachedNetworkImage`
- [ ] No `setState` in `build()` method
- [ ] `Selector` used instead of `Consumer` where possible

---

## 🔒 Security

### Security Measures

| Layer | Implementation |
|-------|---------------|
| **API Keys** | `.env` file, masked in logs |
| **Secret Notes** | XOR encryption + biometric lock |
| **Chat Data** | Local SQLite + optional Firestore sync |
| **Email** | Brevo API key (not stored in code) |
| **Build** | ProGuard minification enabled |
| **Auth** | Firebase Auth + Google Sign-In |

### Security Checklist

- [ ] No hardcoded API keys in source
- [ ] `.env` in `.gitignore`
- [ ] ProGuard enabled for release builds
- [ ] Sensitive data encrypted at rest
- [ ] Network requests use HTTPS

---

## 🧪 Testing & Validation

### Running Quality Checks

```bash
# Static analysis
flutter analyze

# Run all tests
flutter test

# Check for deprecated APIs
dart fix --dry-run

# Build check
flutter build apk --debug
```

### Quality Gates

| Gate | Command | Pass Criteria |
|------|---------|---------------|
| **Analyze** | `flutter analyze` | 0 errors |
| **Tests** | `flutter test` | All pass |
| **Build** | `flutter build apk` | No errors |
| **Lint** | `dart analyze` | 0 warnings |

---

## 🚀 Release History

| Version | Name | Date | Highlights |
|---------|------|------|------------|
| v11.0.2 | LEO | Jul 2026 | 44 new screens, 87+ bug fixes |
| v8.0.3 | LEO | Jul 2026 | Lint fixes, clean analyze |
| v8.0 | Production | Jul 2026 | 185+ mounted guards, crash prevention |
| v7.0 | Hardening | Jun 2026 | Llama 4 upgrade, performance optimization |
| v6.0 | Singularity | Jun 2026 | 40+ plugins, OCR awareness, SQLite vault |
| v5.0 | Neural Notification | May 2026 | Brevo email, premium templates |
| v4.1 | Streaming Synapse | May 2026 | Dual STT, knowledge graph |
| v4.0 | Neural Awakening | May 2026 | Llama 4 Scout, ONNX wake word |
| v3.0 | Harmony | Apr 2026 | Splash, widgets, Firestore sync |
| v2.5 | Perfection | Apr 2026 | Relationship system, 20 widgets |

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

## 📄 License

This project is private. All rights reserved.

---

---

## 🗣 Complete Voice Command Reference

Leveraging the **Natural Language Understanding (NLU)** of Llama 4, you can talk to Zero Two using fluid, conversational phrases:

| Category | Typical Command Phrases | System Action |
| :--- | :--- | :--- |
| **Communication** | "Send an email to [Name] saying [Message]" | `SEND_MAIL` via Brevo |
| **Messaging** | "WhatsApp [Name] that I'm running late" | `WHATSAPP_MSG` |
| **Scheduling** | "Set an alarm for 7:30 AM", "Remind me to take meds in 2 hours" | `SET_ALARM` / `SET_REMINDER` |
| **Navigation** | "How do I get to [Place]?" | `MAPS_NAVIGATE` |
| **Device Control** | "Turn on the flashlight", "Set volume to 50%" | `FLASHLIGHT_ON` / `WIFI_CHECK` |
| **Entertainment** | "Play [Song Name] on Spotify" | `MUSIC_PLAY` / `YOUTUBE_PLAY` |
| **Intelligence** | "What's the weather in Tokyo?" | `GET_WEATHER` / `GET_NEWS` |
| **Memory** | "Remember that my keys are in the drawer" | `MEMORY_SAVE` / `MEMORY_RECALL` |

---

## 📡 JSON Action Protocol (Neural Schemas)

When Zero Two decides to perform a system action, she generates a structured JSON block:

### Mail Action
```json
{
  "Action": "SEND_MAIL",
  "To": "recipient@example.com",
  "Subject": "Message from Zero Two",
  "Body": "Hello darling, I wanted to tell you..."
}
```

### App Launch
```json
{
  "Action": "LAUNCH_APP",
  "Package": "com.twitter.android",
  "AppName": "Twitter"
}
```

### Alarm
```json
{
  "Action": "SET_ALARM",
  "Time": "07:30",
  "Label": "Morning Darling Greeting"
}
```

### Weather
```json
{
  "Action": "GET_WEATHER",
  "City": "Tokyo"
}
```

---

## 🎙 Speech Pipeline

The app follows a sophisticated "Listen → Think → Speak" loop:

```mermaid
sequenceDiagram
    participant U as User
    participant W as ONNX Wake Word
    participant S as Groq (Whisper STT)
    participant L as Groq (Llama 4 LLM)
    participant T as Groq (TTS)
    participant P as AudioPlayer

    U->>W: "Zero Two!"
    W->>W: Match Pattern (local ONNX)
    W->>U: Pulse Feedback (Visual)
    U->>S: Audio Stream
    S->>S: Transcribe (Large-v3-Turbo)
    S->>L: Text Payload + Context (18 layers)
    L->>L: Logic Reasoning + Tools
    L->>T: Text Reply
    T->>T: Neural Synthesis (Orpheus)
    T->>P: WAV Bytes
    P->>U: Audio Output
```

### STT Architecture

```mermaid
graph TD
    A[User Speaks] --> B{STT Provider Setting}
    
    B -- Groq Whisper --> C[Record Audio Buffer]
    C -- Silence Detected --> D[Upload WAV to Groq API]
    D --> E[Final Transcript]
    
    B -- Gladia Streaming --> F[Open WebSocket Connection]
    F -- Stream 250ms chunks --> G[Partial Live Transcripts]
    G -- Silence Detected --> E
    
    E --> H[Brain Logic / LLM Processing]
```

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

## 🔐 Security & Data Integrity (Detailed)

O2-WAIFU is built with a "Privacy-First" local architecture.

### 1. Zero-Knowledge Secret Notes

`secret_notes_service.dart` uses multi-layer protection:

| Layer | Implementation |
|-------|---------------|
| **Biometric Barrier** | `local_auth` fingerprint/face scan required before decryption |
| **XOR-Shift Masking** | Every character XOR-shifted against a 256-bit device-unique salt |
| **Volatile Memory** | Decrypted notes exist only in RAM, wiped on screen pop |

### 2. API Key Sanitization

| Protection | How |
|-----------|-----|
| **Log Masking** | Regex filter redacts Groq/Brevo key patterns from debug console |
| **Encrypted Storage** | Dev Override keys stored via `flutter_secure_storage` |
| **.env Isolation** | All secrets in `.env`, excluded from version control |

### 3. Build Security

| Protection | How |
|-----------|-----|
| **ProGuard** | Minification + obfuscation in release builds |
| **R8 Shrinking** | Unused code stripped from APK |
| **JVM 17** | Modern bytecode, harder to reverse-engineer |

---

## 🧬 Neural Evolution — Full Phase History

<details>
<summary><b>🏗 Phase 0 — App Foundation</b></summary>

- **Core Flutter app** structure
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
|---|---|
| `real_world_presence_engine.dart` | Polls device every 45s: foreground app, music mood, motion, battery |
| `emotional_moment_engine.dart` | Silence detection, confession moments, jealousy spikes |
| `self_reflection_service.dart` | Hourly/topic/emotion frequency → observations |
| `habit_life_service.dart` | Sleep schedule, routine patterns, greetings |

</details>

<details>
<summary><b>🚀 Phase 2 — God-Tier Presence</b></summary>

| Service | What it does |
|---|---|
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
|---|---|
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
|---|---|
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

<details open>
<summary><b>🏆 Phase 7 — The Enterprise Architecture & Multi-Persona Update (v19.0.2)</b></summary>

This massive update completely overhauled the core memory architecture, scaled the application to support multiple dynamic characters, and dramatically improved performance, UI/UX, and cloud reliability.

### 🧠 Multi-Persona System & Deep Data Isolation
The app has evolved from a single companion into a **dynamic multi-agent platform**. Users can seamlessly swap between different character profiles (Zero Two, Rem, Celty, Mikasa), with the entire app transforming around them.

- **100% Isolated Brains:** Every character possesses a completely separate memory partition. When you talk to Rem, it saves to `chats_Rem`. When you talk to Zero Two, it saves to `chats_Default`. They do not share memories, preventing AI hallucination or cross-contamination of conversations.
- **Unique Affection & Progression:** Relationship levels, streaks, and affection points are uniquely tracked per profile. You could be "Soulmates" with Zero Two, but only "Strangers" with Celty.
- **Dynamic UI Transformation:** The entire user interface shifts instantly upon changing profiles. This includes character-specific color palettes, custom background GIFs (e.g., `sleep.gif` exclusively for Zero Two), and unique app icons.
- **Tailored Neural Prompts:** Each character is injected with a highly customized system prompt, behavioral rules, and unique conversational quirks, ensuring that each Alter Ego feels radically different.
- **Wildcard Cloud Security:** The Firebase backend was overhauled with advanced regex wildcard rules (e.g., `chats_.*`). This guarantees that as new customized profiles are added, their databases automatically scale and secure themselves without requiring server updates.

### 💬 Bulletproof Memory & Offline Architecture
- **Instant Neural Sync:** Ripped out legacy 3-second debounce timers. Sent and received messages are now beamed to the cloud instantly (within milliseconds).
- **Dual-Layer Caching:** If a user loses internet or closes the app too fast, the system automatically falls back to a robust SQLite `LocalCacheService` and queues the sync for the next launch, completely eliminating dropped messages.
- **Seamless Temporal Loading:** Fixed the "Blank New Day" bug. The app intelligently merges recent history regardless of the calendar date, guaranteeing conversational context is preserved every single time the app opens.

### 🎙️ STT & Voice Engine Hardening
- **False-Positive Mitigation:** Optimized the ONNX Porcupine wake-word engine. Background noise that triggers accidental wakes is now silently swallowed, preventing the "Verifying..." UI overlay from interrupting the user experience.

### 🎨 UI/UX & Enterprise Polish
- **Performance "Lite" Mode:** Separated the battery-saver toggle into a dedicated, amber-glowing pill button in the drawer.
- **Dynamic App Versioning:** Completely removed hardcoded version strings. The app now parses `pubspec.yaml` via `package_info_plus` globally (Login, Drawer, Export, About pages).
- **1-Tap Profile Routing:** Connected the main chat screen's header avatar directly to the User Profile editor, dramatically reducing navigation friction (while preserving the 5-tap developer debug shortcut).
- **Sidebar De-bloat:** Aggressively cleaned up the navigation drawer by stripping out heavy, unused sections (Daily Rituals, Memory, Social) to provide a minimalist, distraction-free environment.
- **Responsive HUD:** Fixed relationship status bar margins so it safely avoids overlapping with character header GIFs.

</details>

---

## 📊 Performance Optimization Whitepaper

### 1. CPU-Balanced Particle Systems

**Problem**: `animated_background.dart` allocated 6 new `math.Random()` objects per particle per frame. At 60FPS × 50 particles = **18,000 objects/second**.

**Fix**: Static Random cache — single `static final` instance. CPU dropped from 14% to **1.2%**.

### 2. Opaque Hit-Testing

**Problem**: Heavy `BackdropFilter` + `ClipRRect` created tap "Dead Zones".

**Fix**: `HitTestBehavior.opaque` on underlying stack forces Android hit-test to acknowledge gestures through glassmorphism.

### 3. RAM Leak Prevention

- Auto-disposal of `AnimationControllers` on navigation away
- Aggressive Vision Image Cache clearing after messages
- `WidgetsBindingObserver` lifecycle monitoring

---

> **Built with 💕 by Sujit-02**
> 
> *O2-WAIFU — Where AI meets companionship*
