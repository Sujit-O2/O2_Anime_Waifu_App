# O2-WAIFU Linux Port — Complete Implementation Plan

## Table of Contents
1. [Overview](#overview)
2. [Current Architecture](#current-architecture)
3. [Linux Target Architecture](#linux-target-architecture)
4. [Package Compatibility](#package-compatibility)
5. [Voice Pipeline](#voice-pipeline)
6. [Platform Abstraction Layer](#platform-abstraction-layer)
7. [Files to Create](#files-to-create)
8. [Files to Modify](#files-to-modify)
9. [System Dependencies](#system-dependencies)
10. [Implementation Phases](#implementation-phases)
11. [Testing Checklist](#testing-checklist)
12. [Risks & Mitigations](#risks--mitigations)

---

## 1. Overview

**Project**: O2-WAIFU — Anime AI Voice Assistant  
**Current Platform**: Android (Kotlin native layer + Flutter)  
**Target Platform**: Linux Desktop (Fedora/Ubuntu)  
**Goal**: Fully functional Linux app with local voice pipeline, app launching, web search, music playback  
**Codebase**: 759 Dart files, ~296K lines, 29 Kotlin native files  

### Key Principle
- **LLM (Groq API)** stays cloud-based — it's the AI brain
- **Everything else** (TTS, STT, wake word, audio) runs **100% locally** on the user's machine

---

## 2. Current Architecture (Android)

```
┌─────────────────────────────────────────────┐
│                  Flutter UI                  │
│  (759 Dart files, 100+ screens, 18 layers)  │
├─────────────────────────────────────────────┤
│              Dart Services                   │
│  TTS (Groq Orpheus + flutter_tts fallback)  │
│  STT (Groq Whisper + Gladia streaming)      │
│  Wake Word (ONNX 3-stage pipeline in Dart)  │
│  AI Brain (18 consciousness layers)         │
│  Music (just_audio + on_audio_query)        │
├─────────────────────────────────────────────┤
│         Android Platform Channels           │
│  MethodChannel: anime_waifu/assistant_mode  │
│  MethodChannel: com.o2launcher/bridge       │
├─────────────────────────────────────────────┤
│            Kotlin Native Layer               │
│  MainActivity.kt (1510 lines)               │
│  AssistantForegroundService.kt (1815 lines) │
│  OnnxInferenceHelper.kt                     │
│  WakeAudioCapture.kt                        │
│  Bridge.kt (device control)                 │
│  BootReceiver.kt, AlarmRestartReceiver.kt   │
│  7 WidgetProviders                          │
│  WaifuNotificationListenerService.kt        │
│  AutoAnswerAccessibilityService.kt          │
├─────────────────────────────────────────────┤
│              Android OS                      │
│  Foreground Service, System Alert Window     │
│  Home Screen Widgets, Boot Persistence       │
│  42 Permissions, PiP Mode                    │
└─────────────────────────────────────────────┘
```

---

## 3. Linux Target Architecture

```
┌─────────────────────────────────────────────┐
│                  Flutter UI                  │
│  (Same 759 Dart files, platform-adapted)    │
├─────────────────────────────────────────────┤
│              Dart Services                   │
│  TTS (Piper local neural TTS)               │
│  STT (Vosk real-time local STT)             │
│  Wake Word (ONNX 3-stage in Dart Isolate)   │
│  AI Brain (18 consciousness layers) ← SAME  │
│  Music (just_audio + custom file scanner)   │
├─────────────────────────────────────────────┤
│       Platform Abstraction Layer            │
│  lib/platform/platform_adapter.dart         │
│  lib/platform/linux/linux_adapter.dart      │
├─────────────────────────────────────────────┤
│           Linux Native Layer                │
│  PipeWire/ALSA (audio capture & playback)   │
│  D-Bus (notifications, system tray)         │
│  XDG (app launching, desktop integration)   │
│  /proc (system info: battery, CPU, RAM)     │
│  arecord/aplay (audio I/O subprocess)       │
├─────────────────────────────────────────────┤
│              Linux OS                        │
│  GTK3 Window, System Tray, systemd          │
│  PulseAudio/PipeWire, XDG Desktop Entry     │
└─────────────────────────────────────────────┘
```

### What Changes vs Android
| Feature | Android | Linux |
|---------|---------|-------|
| TTS | Groq Orpheus API + flutter_tts | Piper (local neural) |
| STT | Groq Whisper API + Gladia | Vosk (local real-time) |
| Wake Word | Kotlin foreground service + ONNX | Dart Isolate + ONNX |
| Audio I/O | Android AudioRecord/AudioTrack | PipeWire/ALSA via arecord/aplay |
| App Launching | android_intent_plus | xdg-open + .desktop scanning |
| Notifications | flutter_local_notifications | D-Bus org.freedesktop.Notifications |
| System Info | Android BatteryManager, etc. | /proc, pactl, upower D-Bus |
| Background | Foreground Service | System tray + systemd user service |
| Widgets | Home Screen Widgets | Not available on Linux |
| Launcher Mode | Android Launcher | Not available on Linux |
| Phone Features | Calls, SMS, Contacts | Not available on Linux |
| Sensors | Accelerometer, Gyroscope | Not available on Linux |
| Camera/QR | mobile_scanner | Not available on Linux |
| Biometrics | local_auth | Not available on Linux |
| Permissions | Runtime permissions | No-op (Linux has none) |

---

## 4. Package Compatibility

### Keep (Cross-Platform — Works on Linux)
| Package | Version | Purpose |
|---------|---------|---------|
| flutter_dotenv | ^6.0.1 | Environment variables |
| http | ^1.6.0 | HTTP requests |
| audioplayers | ^6.8.1 | Audio playback |
| just_audio | ^0.10.6 | Music player |
| flutter_onnxruntime | ^1.8.5 | ONNX inference (wake word) |
| provider | ^6.1.5+1 | State management |
| sqflite | ^2.4.4 | SQLite database |
| firebase_core | ^4.14.0 | Firebase initialization |
| cloud_firestore | ^6.9.0 | Cloud Firestore |
| firebase_auth | ^6.6.1 | Firebase authentication |
| firebase_messaging | ^16.6.0 | FCM (limited on Linux) |
| cached_network_image | ^4.0.0 | Image caching |
| flutter_cache_manager | ^3.4.2 | File caching |
| fl_chart | ^1.2.0 | Charts/graphs |
| google_fonts | ^8.2.1 | Typography |
| url_launcher | ^6.3.2 | Open URLs/apps |
| path_provider | ^2.1.5 | File system paths |
| shared_preferences | ^2.5.5 | Key-value storage |
| connectivity_plus | ^7.3.1 | Network status (partial) |
| network_info_plus | ^8.2.1 | Network info (partial) |
| web_socket_channel | ^3.0.3 | WebSocket |
| shimmer | ^4.0.0 | Loading effects |
| glassmorphism | ^3.0.0 | Glass UI |
| get_it | ^9.2.1 | DI |
| crypto | ^3.0.7 | Hashing |
| encrypt | ^5.0.3 | Encryption |
| uuid | ^4.5.1 | UUID generation |
| intl | ^0.20.1 | Localization |
| timezone | ^0.11.0 | Timezone |
| path | ^1.9.1 | Path manipulation |
| html | ^0.15.7 | HTML parsing |
| excel | ^4.0.6 | Excel files |
| syncfusion_flutter_pdf | ^33.2.7 | PDF generation |
| qr_flutter | ^4.1.0 | QR code display |
| package_info_plus | ^10.2.1 | App info |
| video_player | ^2.14.0 | Video playback |
| share_plus | ^13.1.0 | Share content |
| flutter_secure_storage | ^11.1.0 | Encrypted storage (partial) |

### Replace (Android-Only — Needs Linux Alternative)
| Android Package | Version | Linux Replacement | Purpose |
|-----------------|---------|-------------------|---------|
| android_intent_plus | ^6.1.0 | url_launcher + Process.run | Launch apps |
| flutter_device_apps | ^0.8.1 | Custom .desktop scanner | List apps |
| home_widget | ^0.9.4 | No-op stub | Home widgets |
| on_audio_query | ^2.9.0 | Custom directory scanner | Query music |
| workmanager | ^0.10.10 | Custom Isolate scheduler | Background tasks |
| android_alarm_manager_plus | ^5.1.1 | Custom Timer/Isolate | Alarms |
| flutter_local_notifications | ^22.3.0 | D-Bus notification | Notifications |
| sensors_plus | ^7.0.0 | No-op stub | Device sensors |
| geolocator | ^14.0.3 | No-op stub | GPS location |
| flutter_contacts | ^2.5.0 | No-op stub | Contacts |
| local_auth | ^3.0.2 | No-op stub | Biometrics |
| mobile_scanner | ^7.4.1 | No-op stub | QR scanning |
| receive_sharing_intent | ^1.8.1 | No-op stub | Share intents |
| flutter_inappwebview | ^6.1.5 | url_launcher (browser) | WebView |
| audio_service | ^0.18.19 | Remove (use just_audio) | Background audio |
| record | ^7.1.0 | Custom PulseAudio capture | Audio recording |
| permission_handler | ^13.0.2 | No-op stub | Permissions |
| flutter_tts | ^4.2.3 | Piper (subprocess) | Local TTS fallback |

---

## 5. Voice Pipeline

### 5.1 TTS — Piper (Local Neural Text-to-Speech)

**Why Piper**: Sounds natural (not machine-like), fast, runs entirely offline, ~50MB model.

**Installation**:
```bash
pip3 install piper-tts  # Already installed (v1.6.0)
```

**Voice Model Download**:
```bash
mkdir -p ~/.local/share/piper-voices/en/en_US/amy/medium
cd ~/.local/share/piper-voices/en/en_US/amy/medium

# Download model files
wget https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/amy/medium/en_US-amy-medium.onnx
wget https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/amy/medium/en_US-amy-medium.onnx.json
```

**Usage from Dart**:
```dart
class LinuxTtsService {
  Future<void> speak(String text) async {
    // 1. Write text to temp file
    final tempFile = File('/tmp/piper_input.txt');
    await tempFile.writeAsString(text);
    
    // 2. Run Piper
    final result = await Process.run('piper', [
      '--model', '/home/user/.local/share/piper-voices/en/en_US/amy/medium/en_US-amy-medium.onnx',
      '--output_file', '/tmp/piper_output.wav',
    ], stdin: tempFile.openRead());
    
    // 3. Play audio
    await Process.run('aplay', ['/tmp/piper_output.wav']);
  }
}
```

**Fallback**: flite → espeak-ng (both already installed)

### 5.2 STT — Vosk (Local Real-Time Speech-to-Text)

**Why Vosk**: Lightweight, real-time, offline, good accuracy, small model (~50MB).

**Installation**:
```bash
pip3 install vosk
```

**Model Download**:
```bash
mkdir -p ~/.local/share/vosk-models
cd ~/.local/share/vosk-models

# Small model (fast, ~50MB)
wget https://alphacephei.com/vosk/models/vosk-model-small-en-us-0.15.zip
unzip vosk-model-small-en-us-0.15.zip
```

**Usage from Dart**:
```dart
class LinuxSttService {
  Future<String> transcribe(File audioFile) async {
    final result = await Process.run('python3', ['-c', '''
import json
import wave
from vosk import Model, KaldiRecognizer

model = Model("~/.local/share/vosk-models/vosk-model-small-en-us-0.15")
wf = wave.open("${audioFile.path}", "rb")
rec = KaldiRecognizer(model, wf.getframerate())
rec.SetWords(True)

while True:
    data = wf.readframes(4000)
    if len(data) == 0:
        break
    rec.AcceptWaveform(data)

result = json.loads(rec.FinalResult())
print(result.get("text", ""))
''']);
    return result.stdout.toString().trim();
  }
}
```

### 5.3 Audio Capture — PipeWire/ALSA

**Available Devices** (from pactl list sources short):
```
51  alsa_output...monitor    PipeWire  s32le 2ch 48000Hz  (speaker monitor)
52  alsa_input...Mic2        PipeWire  s32le 2ch 48000Hz  (laptop mic)
53  alsa_input...Mic1        PipeWire  s32le 2ch 48000Hz  (laptop mic)
182 bluez_input...           PipeWire  float32le 1ch 48000Hz  (Bluetooth headset)
```

**Recording from Dart**:
```dart
class LinuxAudioCapture {
  Future<File> recordAudio({Duration duration = const Duration(seconds: 20)}) async {
    final outputPath = '/tmp/recording.wav';
    
    // Record 16kHz mono WAV using arecord
    await Process.run('arecord', [
      '-f', 'S16_LE',     // 16-bit signed LE
      '-r', '16000',      // 16kHz sample rate
      '-c', '1',          // mono
      '-t', 'wav',        // WAV format
      '-d', duration.inSeconds.toString(),
      '-D', 'default',    // default PulseAudio device
      outputPath,
    ]);
    
    return File(outputPath);
  }
}
```

### 5.4 Wake Word — ONNX in Dart Isolate

**Existing Code**: lib/utils/load_wakeword_code.dart (568 lines) — already runs ONNX inference in Dart.

**What Changes**:
- On Android: Kotlin AssistantForegroundService captures audio → feeds to Dart ONNX
- On Linux: Dart Isolate captures audio via arecord → feeds to same ONNX pipeline

```dart
class LinuxWakeWordService {
  Isolate? _isolate;
  
  Future<void> start() async {
    await _loadModels();
    _isolate = await Isolate.spawn(_audioCaptureLoop, messages);
  }
  
  static void _audioCaptureLoop(SendPort sendPort) {
    while (true) {
      final chunk = _recordChunk(); // 10ms at 16kHz
      sendPort.send(chunk);
    }
  }
}
```

---

## 6. Platform Abstraction Layer

### 6.1 Abstract Interface

```dart
// lib/platform/platform_adapter.dart

abstract class PlatformAdapter {
  Future<void> initialize();
  Future<void> dispose();
  
  // TTS
  Future<void> speak(String text);
  Future<bool> get isSpeaking;
  Future<void> stopSpeaking();
  
  // STT
  Future<File> recordAudio({Duration maxDuration});
  Future<String> transcribe(File audioFile);
  Stream<double> get microphoneAmplitude;
  
  // Wake Word
  Future<void> startWakeWordDetection(WakeWordCallback callback);
  Future<void> stopWakeWordDetection();
  
  // App Launcher
  Future<bool> launchApp(String appName);
  Future<List<AppInfo>> getInstalledApps();
  Future<void> openUrl(String url);
  
  // System
  Future<SystemInfo> getSystemInfo();
  Future<void> showNotification({required String title, required String body});
  Future<void> setClipboard(String text);
  Future<String> getClipboard();
  
  // Music
  Future<List<SongInfo>> scanMusicLibrary();
  
  // Permissions (no-op on Linux)
  Future<bool> hasPermission(String permission);
  Future<void> requestPermission(String permission);
}
```

### 6.2 Platform Factory

```dart
// lib/platform/platform_factory.dart

import 'dart:io';

PlatformAdapter createPlatformAdapter() {
  if (Platform.isLinux) return LinuxAdapter();
  if (Platform.isAndroid) return AndroidAdapter();
  return StubAdapter();
}
```

### 6.3 Linux Implementation

```dart
// lib/platform/linux/linux_adapter.dart

class LinuxAdapter implements PlatformAdapter {
  final _audioCapture = LinuxAudioCapture();
  final _tts = LinuxTtsService();
  final _stt = LinuxSttService();
  final _wakeWord = LinuxWakeWordService();
  final _appLauncher = LinuxAppLauncher();
  final _notifications = LinuxNotificationService();
  final _systemInfo = LinuxSystemInfo();
  final _musicScanner = LinuxMusicScanner();
  
  @override
  Future<void> speak(String text) => _tts.speak(text);
  
  @override
  Future<File> recordAudio({Duration maxDuration = const Duration(seconds: 20)}) =>
      _audioCapture.record(maxDuration: maxDuration);
  
  @override
  Future<String> transcribe(File audioFile) => _stt.transcribe(audioFile);
  
  @override
  Future<bool> launchApp(String appName) => _appLauncher.launch(appName);
  
  @override
  Future<void> showNotification({required String title, required String body}) =>
      _notifications.show(title: title, body: body);
}
```

---

## 7. Files to Create

### Platform Abstraction
| File | Lines (est.) | Purpose |
|------|-------------|---------|
| lib/platform/platform_adapter.dart | ~80 | Abstract interface |
| lib/platform/platform_factory.dart | ~20 | OS detection factory |
| lib/platform/android/android_adapter.dart | ~150 | Wraps existing Android code |
| lib/platform/linux/linux_adapter.dart | ~200 | Main Linux adapter |
| lib/platform/stub/stub_adapter.dart | ~100 | No-op fallback |

### Linux Services
| File | Lines (est.) | Purpose |
|------|-------------|---------|
| lib/platform/linux/linux_audio_capture.dart | ~120 | PulseAudio/ALSA mic recording |
| lib/platform/linux/linux_tts_service.dart | ~100 | Piper TTS + flite/espeak fallback |
| lib/platform/linux/linux_stt_service.dart | ~120 | Vosk STT via Python subprocess |
| lib/platform/linux/linux_wake_word.dart | ~150 | ONNX pipeline in Dart Isolate |
| lib/platform/linux/linux_app_launcher.dart | ~130 | xdg-open + .desktop scanning |
| lib/platform/linux/linux_notification.dart | ~80 | D-Bus notifications |
| lib/platform/linux/linux_music_scanner.dart | ~100 | ~/Music directory scanner |
| lib/platform/linux/linux_system_info.dart | ~100 | /proc, pactl, upower |
| lib/platform/linux/linux_tts_fallback.dart | ~60 | flite/espeak fallback |

### Stubs (No-Op)
| File | Lines (est.) | Purpose |
|------|-------------|---------|
| lib/platform/stubs/permission_stub.dart | ~30 | Always-grant permissions |
| lib/platform/stubs/sensors_stub.dart | ~20 | No-op sensors |
| lib/platform/stubs/contacts_stub.dart | ~20 | No-op contacts |
| lib/platform/stubs/biometric_stub.dart | ~15 | No-op biometrics |
| lib/platform/stubs/qr_stub.dart | ~15 | No-op QR scanner |
| lib/platform/stubs/geolocator_stub.dart | ~15 | No-op GPS |

### Config & Packaging
| File | Lines (est.) | Purpose |
|------|-------------|---------|
| com.example.anime_waifu.desktop | ~12 | XDG desktop entry |
| setup_linux.sh | ~80 | One-time setup script |

**Total new files**: ~25  
**Total new code**: ~2,500 lines

---

## 8. Files to Modify

### Critical Changes
| File | Change | Lines Affected |
|------|--------|----------------|
| pubspec.yaml | Add Linux deps, conditional platform deps | ~20 lines |
| lib/main.dart | Platform adapter init, remove Android-only bootstrap | ~50 lines |
| lib/utils/tts.dart | Add Piper fallback path | ~30 lines |
| lib/utils/stt.dart | Add Vosk fallback path | ~30 lines |
| lib/services/launcher/android_bridge.dart | Abstract to platform adapter | ~40 lines |
| lib/services/integrations/open_app_service.dart | Add Platform.isLinux branches | ~20 lines |
| lib/services/audio_voice/music_service.dart | Add Platform.isLinux branches | ~15 lines |
| lib/core/providers/settings_provider.dart | Add Platform.isLinux branches | ~10 lines |
| lib/services/security/personal_dlp_service.dart | Add Platform.isLinux branches | ~10 lines |
| lib/services/search/life_search_service.dart | Add Platform.isLinux branches | ~10 lines |
| lib/services/timemachine/phone_time_machine.dart | Add Platform.isLinux branches | ~10 lines |
| lib/widgets/premium_chat_bubble.dart | Add Platform.isLinux branches | ~10 lines |
| linux/CMakeLists.txt | Add PulseAudio, ALSA deps | ~10 lines |

**Total files modified**: ~13  
**Total lines changed**: ~250

---

## 9. System Dependencies

### Fedora Installation
```bash
sudo dnf install -y \
  gtk3-devel \
  gstreamer1-devel \
  gstreamer1-plugins-base \
  gstreamer1-plugins-good \
  gstreamer1-plugins-bad-free \
  flite-devel \
  espeak-ng-devel \
  pulseaudio-libs-devel \
  alsa-lib-devel \
  cmake \
  ninja-build \
  clang \
  pkgconf \
  python3-pip \
  xdg-utils
```

### Python Packages
```bash
pip3 install piper-tts vosk
```

### Voice Models
```bash
# Piper voice (Amy - American English, medium quality, ~50MB)
mkdir -p ~/.local/share/piper-voices/en/en_US/amy/medium
cd ~/.local/share/piper-voices/en/en_US/amy/medium
wget https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/amy/medium/en_US-amy-medium.onnx
wget https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/amy/medium/en_US-amy-medium.onnx.json

# Vosk model (small, fast, ~50MB)
mkdir -p ~/.local/share/vosk-models
cd ~/.local/share/vosk-models
wget https://alphacephei.com/vosk/models/vosk-model-small-en-us-0.15.zip
unzip vosk-model-small-en-us-0.15.zip
```

---

## 10. Implementation Phases

### Phase 1: Foundation — Compile on Linux (Days 1-3)

**Goal**: App builds and runs on Linux with UI visible, chat works.

**Tasks**:
1. Create lib/platform/platform_adapter.dart (abstract interface)
2. Create lib/platform/platform_factory.dart (OS detection)
3. Create lib/platform/stub/stub_adapter.dart (no-op for all methods)
4. Create lib/platform/android/android_adapter.dart (wrap existing MethodChannel calls)
5. Create lib/platform/linux/linux_adapter.dart (stub all methods initially)
6. Create stub files for Android-only packages (permission, sensors, etc.)
7. Update pubspec.yaml — add conditional dependencies
8. Add Platform.isLinux checks to 8 files with Platform.isAndroid
9. Fix main.dart bootstrap for Linux (skip Android-specific init)
10. Build: flutter build linux --debug
11. Run and verify UI renders, chat works with Groq API

**Deliverable**: App window opens, can chat with AI.

### Phase 2: Local Voice Pipeline (Days 4-6)

**Goal**: Full voice interaction — mic → STT → LLM → TTS → speaker.

**Tasks**:
1. Download Piper en_US-amy-medium model (~50MB)
2. Download Vosk vosk-model-small-en-us-0.15 (~50MB)
3. Create lib/platform/linux/linux_audio_capture.dart
4. Create lib/platform/linux/linux_tts_service.dart
5. Create lib/platform/linux/linux_stt_service.dart
6. Update lib/utils/tts.dart — add Piper path
7. Update lib/utils/stt.dart — add Vosk path
8. Test: speak → transcribe → LLM respond → speak back

**Deliverable**: Voice conversation works end-to-end locally.

### Phase 3: System Integration (Days 7-8)

**Goal**: App interacts with Linux desktop.

**Tasks**:
1. Create lib/platform/linux/linux_app_launcher.dart
2. Create lib/platform/linux/linux_notification.dart
3. Create lib/platform/linux/linux_system_info.dart
4. Create lib/platform/linux/linux_music_scanner.dart
5. Test all integrations

**Deliverable**: Can launch apps, get notifications, play music, see system info.

### Phase 4: Wake Word Background (Days 9-10)

**Goal**: "Zero Two" wake word detection running in background.

**Tasks**:
1. Create lib/platform/linux/linux_wake_word.dart
2. Add system tray icon (optional)
3. Test wake word detection accuracy

**Deliverable**: Say "Zero Two" → app activates listening mode.

### Phase 5: Polish & Packaging (Days 11-14)

**Goal**: Production-ready Linux app.

**Tasks**:
1. Create com.example.anime_waifu.desktop (XDG desktop entry)
2. Create setup_linux.sh (one-time setup script)
3. Create AppImage packaging
4. Add auto-start on login
5. Performance optimization
6. Full testing of all features
7. Update TODO.md to mark Linux support as complete

**Deliverable**: Installable Linux app with all features working.

---

## 11. Testing Checklist

### Build & Launch
- [ ] flutter build linux --debug succeeds
- [ ] flutter build linux --release succeeds
- [ ] App window opens with correct size
- [ ] UI renders correctly (no visual glitches)
- [ ] All 100+ screens navigate correctly

### Chat & AI
- [ ] Type message → Groq LLM responds
- [ ] Response appears in chat bubble
- [ ] All 18 AI consciousness layers function
- [ ] Multi-persona system works
- [ ] Chat history persists in SQLite

### Voice Pipeline
- [ ] Microphone records audio (arecord)
- [ ] Vosk transcribes speech to text
- [ ] Piper speaks response (natural voice)
- [ ] flite/espeak fallback works
- [ ] Silence detection auto-stops recording
- [ ] Voice latency < 500ms total

### Wake Word
- [ ] "Zero Two" detected from mic
- [ ] False positive rate acceptable
- [ ] Detection works in background
- [ ] Wake → listen → respond → back to idle

### System Integration
- [ ] Launch apps by name (e.g., "open firefox")
- [ ] Desktop notifications appear
- [ ] System info shows (battery, CPU, RAM)
- [ ] Music player finds and plays local files
- [ ] Clipboard copy/paste works

### Firebase
- [ ] Firebase Auth login works
- [ ] Firestore chat sync works
- [ ] FCM notifications work (if supported)

### Performance
- [ ] App starts in < 3 seconds
- [ ] UI stays at 60fps
- [ ] Voice pipeline latency < 500ms
- [ ] Memory usage < 500MB
- [ ] CPU usage < 20% idle

---

## 12. Risks & Mitigations

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| flutter_onnxruntime doesn't work on Linux | High — wake word breaks | Low | Test early in Phase 1; fallback to pocketsphinx |
| Piper voice quality too low | Medium | Low | Use en_US-amy-medium or en_US-lessac-medium |
| Vosk accuracy insufficient | Medium | Medium | Upgrade to larger model or use faster-whisper |
| Audio latency too high | Medium | Medium | Use PulseAudio low-latency mode, reduce buffer |
| Firebase SDK issues on Linux | High | Low | Firebase Flutter supports Linux; test in Phase 1 |
| 759 files need conditional imports | High | Low | Use adapter pattern, minimal per-file changes |
| Bluetooth mic not detected | Low | Medium | Use laptop mic as default, Bluetooth as option |
| System tray not supported on all DEs | Low | High | Make tray optional, app runs in window |
| AppImage size too large | Low | Low | Use --compressed flag |

---

## 13. Success Criteria

The Linux port is complete when:

1. App builds and runs on Linux without errors
2. Chat with AI works (type → Groq LLM → response)
3. Voice works end-to-end locally (mic → Vosk → LLM → Piper → speaker)
4. Wake word "Zero Two" works
5. Can launch apps by voice command
6. Desktop notifications work
7. Music player works with local files
8. All 100+ screens are accessible
9. Performance is acceptable (60fps, <500ms voice latency)
10. Can be packaged as AppImage for distribution

---

**Total Estimated Effort**: 10-14 days  
**Total New Code**: ~2,500 lines  
**Total Modified Code**: ~250 lines  
**New Dependencies**: Piper TTS, Vosk STT (both local, offline)
