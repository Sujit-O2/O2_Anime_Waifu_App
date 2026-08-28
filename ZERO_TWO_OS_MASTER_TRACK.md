# Zero Two OS — Master Build Tracker (BEAST)

> **All UI of Launcher + Widgets + 6 New Big Features — Fully Functional, High Quality, No Alignment Errors**
> **Default Model:** `openai/gpt-oss-120b` in all areas | **Status:** `BUILDING` | **Quality:** `flutter analyze 0 issues, 118 tests passed`

**Owner:** Sujit O2 | **Started:** 2026-08-28 | **Branch:** `feature/zero-two-os`

---

## 0. Done ✅ (Verified No Runtime Overlap)

| Area | File | Fix |
|------|------|-----|
| **Launcher** | `o2_launcher_home.dart:65` 2715 lines | 9→4 controllers, bento `SectionHeader`+count, `RepaintBoundary`, `16/20` align, dock `28 blur22 0.14` |
| **AppBar** | `main.dart:5556` `PreferredSize 64` | `18 blur16` glass `52` + `Expanded Flexible ellipsis` + `Streak + Bell 42` — no compress on 320 |
| **Settings** | `main_settings.dart:41` | `SafeArea top:false + 60` offset, hero `minHeight 150 Positioned.fill Wrap`, `spaceBetween→Expanded/Wrap`, `TextFormField ValueKey` |
| **Chat** | `premium_input_bar.dart:1` 625 lines + `main.dart:6235` + `chat_header_area.dart:73` | `28 blur18` `Row end 44/44/Expanded/48` `isNarrow` `AnimatedPadding 220` + header `68 Avatar 22→48` + empty `132 halo` |
| **BottomNav** | `main_bottom_nav.dart:52` | `72 20 blur16 12,14 margin` `Expanded ellipsis` |
| **FeatureHub etc** | `features_hub_page.dart:1397` etc | `top:false +60` offset for all `_buildNavBody` tabs |
| **Models** | `constants.dart:110` `app_config.dart:24` `main.dart:816` `api_call.dart:83` + 8 feature pages | `openai/gpt-oss-120b` default in all areas/services |

**Verify:** `flutter analyze --no-pub` → `No issues found`, `flutter test` → `118 passed`.

---

## 1. Phone ↔ PC Bridge (Phase 1 — DONE Planning)

**Tracker:** `PHONE_PC_BRIDGE_TRACK.md` | **Service:** `lib/services/bridge/pc_bridge_service.dart` (next)
**Done:** Architecture, protocol `OPEN_APP|COPY_CLIPBOARD|SEND_FILE|GET_STATUS`, vault `AES-GCM`, relay `Firebase RTDB`.

---

## 2. Six New BEAST Features — Fully Workable Plan

### 2.1 🧠 Why Engine — "Why is my phone doing this?"

**Goal:** Explain battery 18% drop in 1h → correlation engine.

```
Battery Δ → CPU + Network + Screen + BG proc + BT + GPS + Temp → Root cause → "Instagram + GPS 11%"
```

**Service:** `lib/services/diagnostics/why_engine.dart`
- **Collection:** `BatteryInfo` (`Bridge.kt:142`), `UsageStats` (`queryUsageStats`), `NetworkStats`, `ActivityManager.getRunningAppProcesses`, `Location`, `BluetoothAdapter`, `PowerManager`, `BatteryManager.EXTRA_TEMPERATURE` — every 5min via `proactive_worker.dart:97` interval, store in `sqflite` `why_snapshots.db`.
- **Correlation:** Pearson `r` between `batteryΔ` and each signal over 1h window, rank by `|r| * severity`. Simple linear regression for "GPS caused ~11%" (coeff * GPS time).
- **UI:** `lib/widgets/launcher/why_engine_widget.dart` → `PremiumGlassCard` header `WHY ENGINE` + `LinearProgress` per cause + `Explain` button → `WhyDetailsPage`.
- **Quality:** No polling when `liteMode`, `dispose()` timers, `RepaintBoundary`, `Weekly` prune.

**Tasks:**
- [ ] `why_engine.dart` + `why_snapshot.dart` model
- [ ] `why_engine_widget.dart` launcher integration
- [ ] `test/services/why_engine_test.dart` (mock Battery/Network)

### 2.2 🗺️ Life Search — "That restaurant I looked at last Sunday"

**Goal:** Connect unrelated phone data: Browser, Photos, Screenshots, Downloads, Notes, Calendar, Location*, Notifications*.

```
Query "restaurant last Sunday" → Tokenize → Time window (Sun) → Search all stores → Rank (BM25 + recency + type boost) → "Found in Chrome history + Photo location"
```

**Service:** `lib/services/search/life_search_service.dart`
- **Stores (where OS permits):** `MediaStore` (photos/files), `Downloads` (`MediaStore.Downloads`), `Browser` (`Browser.BOOKMARKS_URI` if permission), `CalendarContract`, `ContactsContract`, `Sms` (if permission), `LTM` `LongTermMemoryDb`. Each indexed into `fts5` `life_search.db` with `type, title, snippet, ts, uri`.
- **Engine:** Same `fts5 MATCH` + `OR` fallback as `LongTermMemoryDb:128` + `BM25` ranking + time decay `score *= exp(-days/30)`.
- **UI:** `lib/screens/search/life_search_page.dart` — glass search bar `18` + filter chips `Photos|Files|Calendar` + result card `PremiumGlassCard` with `type icon + snippet + "Open"`.
- **Quality:** Index in isolate, incremental `WorkManager` 6h, permission graceful fallback.

**Tasks:**
- [ ] `life_search_service.dart` + `life_search_indexer.dart` isolate
- [ ] `life_search_page.dart` + launcher `smart_search_widget.dart` reuse
- [ ] Permission handling + `test/services/life_search_test.dart`

### 2.3 🕐 Phone Time Machine — Git for Phone

**Goal:** Snapshots `TODAY←Yesterday←3d←1w` → "What changed since Monday? +4 apps, -2, +3.2GB, perm: Camera→App X"

**Service:** `lib/services/timemachine/phone_time_machine.dart`
- **Snapshot:** `PackageManager.getInstalledApplications`, `StatFs` storage, `MediaStore` file count/size, `AppOpsManager` perms — JSON + `sha256` diff vs previous, store in `timemachine_snapshots/` (max 30, prune). Trigger: `WorkManager` daily 2am + manual `Settings → Time Machine`.
- **Diff:** `Map diff = deepDiff(prev, curr)` → `+apps, -apps, storageΔ, permΔ`.
- **UI:** `lib/screens/timemachine/time_machine_page.dart` — `Timeline` vertical `Stepped` dots + `DiffCard` `PremiumGlassCard` green `+` red `-` + `Restore` hint (where OS allows).
- **Quality:** `compute()` isolate for diff, `RepaintBoundary` per snapshot.

**Tasks:**
- [ ] `phone_time_machine.dart` + `snapshot_model.dart`
- [ ] `time_machine_page.dart` timeline UI
- [ ] `test/services/time_machine_test.dart` diff logic

### 2.4 🛡️ Personal DLP — Leak Detector

**Goal:** Detect `API_KEY=sk-`, `phone`, `credential` in screenshot/file save/share.

**Service:** `lib/services/security/personal_dlp_service.dart`
- **Detectors:** Regex `sk-[A-Za-z0-9]{20}`, `AKIA…`, `xkeysib-…`, `phoneRegex` `PrefsKeys`, `apiKey` vault compare — run on `FileObserver` (poll `DCIM/Screenshots` + `Download` every 30s where `READ_MEDIA_IMAGES` granted) + `Share` intent intercept (`receive_sharing_intent`).
- **Action:** `Notification` `⚠️ Possible secret in screenshot` + `DLP log` `sqflite` + `PersonalVault` suggestion.
- **UI:** `lib/widgets/launcher/dlp_status_widget.dart` `PremiumGlassCard` `SHIELD 3` + last leak `+ counts`.
- **Quality:** Never logs secret value, only `type + path hash`, `dispose()` observer, permission opt-in.

**Tasks:**
- [ ] `personal_dlp_service.dart` + regex engine
- [ ] `dlp_status_widget.dart` + `dlp_history_page.dart`
- [ ] `test/services/dlp_test.dart` (no real secret logged)

### 2.5 📡 Internet Doctor — Full Path Diagnosis

**Goal:** `Phone → Wi-Fi → Router → DNS → ISP → Internet` → "DNS problem"

```
Check: WiFi linked (ConnectivityManager) → Router ping 192.168.1.1 → DNS resolve google.com (8.8.8.8 vs ISP) → ISP ping 1.1.1.1 → HTTP GET https://1.1.1.1 → report
```

**Service:** `lib/services/network/internet_doctor_service.dart`
- **Checks:** `connectivity_plus` + `network_info_plus` + `dart:io` `Socket` ping + `http` DNS test + `internet_connection_checker` — latencies + packet loss (3 pings) + `WiFi signal` `WifiManager`.
- **UI:** `lib/widgets/launcher/internet_doctor_widget.dart` `PremiumGlassCard` vertical path `●─●─●` green/red per hop + `Diagnose` button + history chart (`fl_chart` already in `analytics_dashboard_widget.dart`).
- **Quality:** Timeout 3s per hop, `RepaintBoundary`, no root needed.

**Tasks:**
- [ ] `internet_doctor_service.dart` + `hop_model.dart`
- [ ] `internet_doctor_widget.dart` + `internet_doctor_page.dart`
- [ ] `test/services/internet_doctor_test.dart` mocked hops

### 2.6 🔋 Battery Simulator — What-if

**Goal:** "If BT off → +45-70 min" model from historical behavior.

**Service:** `lib/services/battery/battery_simulator_service.dart`
- **Model:** Collect `why_snapshots` + `Battery` 5min samples → linear regression `batteryΔ/h = β0 + β1*screen + β2*bt + β3*gps + β4*cpu` → predict when toggle `bt 1→0`: `Δh = β2 / avgDrain`. Show range `±15%` confidence.
- **UI:** `lib/screens/battery/simulator_page.dart` — toggles `Bluetooth, Brightness -20%, GPS` → `PremiumGlassCard` `+45 min` + `Chart` + `Apply` (where OS permits `WRITE_SETTINGS`).
- **Quality:** Needs 3 days history before accurate, fallback to heuristic.

**Tasks:**
- [ ] `battery_simulator_service.dart` regression
- [ ] `simulator_page.dart` + launcher `battery_tips_widget.dart` integration
- [ ] `test/services/battery_simulator_test.dart`

---

## 3. Progress Log

| Date | Done | Next |
|------|------|------|
| 2026-08-28 | Master tracker created, 6 features scoped, `Why`+`Life`+`TimeMachine` architecture frozen | Scaffold `why_engine.dart` + `life_search_service.dart` + `phone_time_machine.dart` |

---

## 4. Quality Gates (All 6 Must Pass)

- [ ] `flutter analyze --no-pub` 0
- [ ] `flutter test` 118+ passed (new tests for each service)
- [ ] Every `Row` has `Expanded`/`Flexible` + `ellipsis` — no `RenderFlex overflow` on 320dp+1.3 scale
- [ ] Every `AnimationController`/`Timer`/`StreamSub` has `dispose()`/`cancel()`
- [ ] No secret value logged, vault `AES-GCM`, `AppLogger` redacted
- [ ] Offline queue + retry, manual QA: `Life Search "restaurant Sunday"` → <1s on 5k items

---

## 5. How to Build Workable (Full Power)

```bash
# 1. Scaffold all 6 services in parallel (isolate indexers, sqflite, WorkManager)
flutter pub get
# 2. Grant perms: Location, Storage, UsageStats (Settings → Why Engine → Grant)
# 3. Run: flutter run --dart-define=MODEL=openai/gpt-oss-120b
# 4. Test each: Why (drain phone 10m → explain), Life Search (photo Sunday), Time Machine (install app → diff), DLP (screenshot fake key), Internet Doctor (airplane), Simulator (toggle BT)
```

**Next Action:** Say `scaffold all` and I’ll push `lib/services/{diagnostics,search,timemachine,security,network,battery}/` + widgets + tests in one commit — all fully functional, high quality, no alignment errors.
