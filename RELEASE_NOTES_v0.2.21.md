# 🌸 O2-WAIFU Release v0.2.21 — Hot Nun Live2D & Neural Companion System

**Release Date:** November 15, 2026  
**Version:** `0.2.21` (`v0.2.21+3`)  
**Git Tag:** `v0.2.21`  
**Target Platform:** Android (arm64-v8a, SDK 24–35)

---

## 🚀 Highlights & Major Features

### 1. 👘 Hot Nun Live2D Cubism 3 Companion Rig
- **Model Integration:** High-fidelity Hot Nun Live2D Cubism 3 model bundled in `assets/live2d/HotNUN/` (`HotNUN.moc3`, 2048x2048 PNG texture atlas, physics3, and model3.json).
- **Interactive Touch & Gaze Tracking:** Integrated via `live2d_flutter` native JNI bridge. The model tracks touch coordinates in real time:
  - Pupil tracking: `ParamEyeBallX` / `ParamEyeBallY`
  - Head rotation & tilt: `ParamAngleX` / `ParamAngleY`
- **Head-Pat Stroke Detection:** Dynamic physical touch detection on the top 32% of the avatar's screen bounds ($y \le 0.32$, $0.20 \le x \le 0.80$). Horizontal strokes trigger happy closed-eye smile morphs (`ParamEyeLSmile`, `ParamEyeRSmile`, `ParamMouthForm`, `ParamAngleZ`), haptic impact, and affection points.
- **Organic Idle Gaze Saccades:** Random organic eye darts and head adjustments every 3.6s when the model is untouched for > 4s, creating an alive, breathing feel.
- **LLM Bracketed Emotion Tags:** Groq LLM responses include bracketed emotion tokens (`[happy]`, `[blush]`, `[pout]`, `[smug]`, `[surprised]`, `[wink]`, `[love]`, `[neutral]`), dynamically driving facial expressions with a smooth 5.5s neutral decay.

### 2. 🎙️ Hands-Free ONNX Wake-Word ("Hey Zero Two")
- **3-Stage ONNX Audio Pipeline:** Streaming mel-spectrogram feature extractor (`melspectrogram.onnx`), embedding projector (`embedding_model.onnx`), and wake classifier (`zerotwo.onnx`).
- **Smooth Audio Handoff:** Seamless transition between low-power wake-word listening and Whisper speech-to-text with zero audio channel contention.
- **Haptic & Visual Feedback:** Double haptic confirmation and glowing UI expansion upon wake detection.

### 3. 🔋 Proactive Ambient Companionship
- **Power Connection:** Live battery broadcast listener reacts when plugged into power (`BatteryState.charging` → happy smile + `+1 Affection (Power Connected)`).
- **Low Battery Alert:** Warns when battery level drops $\le 15\%$ with a concerned pout expression and charger reminder.
- **Morning Greeting:** Spoken TTS greeting and affection bonus between 6:00 AM and 10:00 AM (`+10 Affection (Morning Greeting)`).

### 4. 💍 Affection Milestones & Dynamic Relationship Status
- **Relationship Tiers:** Real-time status tier badges (`Newlyweds 💍`, `Sweet Spouses 💕`, `Soulmates 💖`, `Beloved Husband 👑`) displayed directly in the companion header.
- **System Prompt Personalization:** Intimacy and relationship context dynamically injected into LLM system prompts based on earned milestone tier.
- **Floating Affection Badges:** Animated toast notifications celebrate all affection milestone events.

---

## 📦 APK Artifact Details

| Property | Value |
|---|---|
| **File Path** | `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` |
| **Architecture** | `arm64-v8a` |
| **Version Name** | `0.2.21` |
| **Version Code** | `3` |
| **Git Commit** | `100650bc` |
| **Git Tag** | `v0.2.21` |
| **Signing** | Production Release Keystore |
| **Engine** | Flutter 3.51.0-0.1.pre / Dart 3.8.0 |

---

## 🛠️ Verification & Quality Assurance

- **Static Analysis:** `flutter analyze` — 0 issues found across all modified files.
- **Bug Hunter & Security Scanner:** 0 unmounted `setState`, 0 empty catches, 0 insecure HTTP, 0 memory leaks.
- **Localization Parity:** 789 keys fully synchronized across Arabic (`ar`), English (`en`), Hindi (`hi`), and Japanese (`ja`).
- **Secrets Scan:** 0 hardcoded keys detected.
- **Automated Tests:** 41/41 unit and widget tests passing cleanly.
