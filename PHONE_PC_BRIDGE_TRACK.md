# Phone ↔ PC Universal Control + Automation — Build Tracker

> **Zero Two OS — Device OS Layer** | `openai/gpt-oss-120b` default | High Quality, Fully Functional

**Status:** `PLANNING → SCAFFOLDING` | **Owner:** Sujit O2 | **Started:** 2026-08-28
**Branch:** `feature/pc-bridge` | **Relay:** Firebase RTDB (v1) → Self-hosted WS (v2)

---

## 1. Vision

Turn O2-WAIFU from a **phone assistant** into a **device OS**:

> *"Darling, open VS Code on my laptop, send this photo, and copy the link to my clipboard."*
> One natural sentence → phone + PC both obey via Zero Two.

```
Phone (Zero Two)  ──AES-GCM+TLS──►  Relay (Firebase RTDB)  ──AES-GCM+TLS──►  PC Agent (Python/Node)
  AndroidBridge + AudioService                                          pyautogui / psutil / clipboard
  o2_launcher_home.dart:onCommand                                         VS Code, Spotify, Files
```

---

## 2. Architecture (v1 — No New Infra)

| Layer | Phone | Relay | PC |
|-------|-------|-------|----|
| **Auth** | `FirebaseAuth.uid` + `SecureKeyService` vault key → `AES-GCM` | RTDB rules `/bridge/{uid}` owner-only | `py` writes `uid/token` from QR |
| **Transport** | `firebase_database` `onValue` stream | `/bridge/{uid}/{deviceId}/inbox` | `firebase_admin` or `REST` poll |
| **Protocol** | `pc_bridge_service.dart` | JSON + `HMAC-SHA256` | `agent.py` dispatcher |
| **Pairing** | `qr_scanner_page.dart` generates `token = base64(uid+deviceId)` | — | Scan → writes `pairedAt` |

**Fallback:** `Cloudinary` for files >1MB (reuse `cloud_sync_page.dart:132`), `certificate_pinning_client.dart:12` for WS v2.

---

## 3. Protocol v1 (Frozen)

```json
{
  "id": "uuid-v4",
  "from": "phone|pc",
  "to": "pc|phone",
  "action": "OPEN_APP|COPY_CLIPBOARD|SEND_FILE|MEDIA_PLAY|GET_STATUS|PC_CONTROL",
  "payload": { "name": "VS Code", "text": "hello", "path": "/tmp/a.jpg" },
  "ts": 1714000000000,
  "sig": "hmac-sha256(base64)"
}
```

**Actions Implemented First:** `COPY_CLIPBOARD`, `SEND_FILE`, `OPEN_APP`, `GET_STATUS`.

---

## 4. Integration with Existing O2

| Existing | How PC Bridge Reuses |
|----------|---------------------|
| `main.dart:900 _zeroTwoSystemPrompt` `Action: OPEN_APP` / `MUSIC_PLAY` | Add `Action: PC_CONTROL` → `AndroidBridge` → `pc_bridge_service.dart` |
| `AndroidBridge` (`Bridge.kt:151 media*`) | Same channel → add `copyClipboard`, `sendFile`, `getStatus` |
| `file_intelligence_page.dart:110` | Chunk + base64 for `SEND_FILE` |
| `system_monitor_widget.dart:49` `getBatteryInfo` | PC `GET_STATUS` returns `cpu, mem, battery` same shape |
| `social_advanced/contacts_lookup` | Future: PC contacts search via same `SEARCH` |

---

## 5. Task Board — Fully Functional & High Quality

### Phase 1: Scaffold (Day 1-2) — IN PROGRESS
- [ ] `lib/services/bridge/pc_bridge_service.dart` — `init()`, `pair()`, `send()`, `listen()` + HMAC + Retry
- [ ] `lib/services/bridge/pc_bridge_models.dart` — `BridgeMessage`, `DeviceInfo` (freezed/json_serializable)
- [ ] `pc_agent/agent.py` — `firebase` REST + `pyautogui` dispatcher + `qrcode` pairing
- [ ] `firestore.rules` / `database.rules.json` — `/bridge` owner-only
- [ ] Unit tests `test/services/pc_bridge_test.dart` — HMAC, retry, offline queue

### Phase 2: Core Actions (Day 3-5)
- [ ] `COPY_CLIPBOARD` end-to-end (phone ↔ PC) + Zero Two voice `"copy this to my PC"`
- [ ] `SEND_FILE` chunked + Cloudinary fallback + progress UI (`thought_capture_page.dart` style)
- [ ] `OPEN_APP` PC side `subprocess.Popen` + allowlist
- [ ] `GET_STATUS` PC → phone widget (`system_monitor_widget.dart`)

### Phase 3: Polish & Quality (Day 6-7)
- [ ] E2E encryption audit (vault key never leaves device, log redaction)
- [ ] Offline queue (`pendingOperations` `firestore.dart:1027` pattern) + exponential backoff
- [ ] Widget `pc_status_widget.dart` for launcher (reuse `PremiumGlassCard`)
- [ ] Settings → `PC Bridge` page (reuse `advanced_settings_page.dart:162` glass header)

### Phase 4: Automation (Week 2)
- [ ] `IF Bluetooth→THEN open Spotify on PC` rule engine (reuse `proactive_worker.dart:97` interval)
- [ ] Notification mirror phone → PC (reuse `proactive_worker _showNotification`)
- [ ] Combine with #2 AI Notification Manager — summarize on PC

---

## 6. Quality Checklist (Must Be Green Before Merge)

- [ ] `flutter analyze --no-pub` → 0 issues (current 0)
- [ ] `flutter test` → 118 passed (current 118)
- [ ] No `Row` without `Expanded`/`Flexible` → no `RenderFlex overflow` on 320dp + 1.3 textScale
- [ ] All `AnimationController`/`Timer`/`Subscription` have `dispose()`/`cancel()`
- [ ] Vault key in `SecureKeyService`, never `debugPrint` payload, `AppLogger` redacted
- [ ] Offline → queue → retry, no crash when relay unreachable
- [ ] Manual QA: `copy 50MB file` → progress + resume after kill

---

## 7. Progress Log

| Date | Done | Next |
|------|------|------|
| 2026-08-28 | Tracker created, `openai/gpt-oss-120b` default set all areas, music/launcher fixes verified | Scaffold `pc_bridge_service.dart` + `agent.py` hello-world ping |

---

## 8. How to Run (High Quality DX)

```bash
# Phone
flutter pub get
flutter run  # login → Settings → PC Bridge → Scan QR

# PC Agent (Python 3.11)
cd pc_agent
pip install -r requirements.txt  # firebase-admin, websockets, pyautogui, qrcode
python agent.py --uid $(firebase auth) --token qr_token
# Test: phone say "copy hello to PC" → PC clipboard == "hello"
```

---

## 9. Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| Firebase RTDB cost | Limit `/bridge` to 1KB/msg, TTL 24h via rule, fallback WS v2 |
| PC `pyautogui` needs accessibility perm | Agent checks `SysCheck` on start, shows guide |
| Clipboard hijack | HMAC per-msg + 5min `ts` window + user confirm for `OPEN_APP` |

---

**Next Action:** Create `lib/services/bridge/` + `pc_agent/` and implement Phase 1 scaffold. Say `go` and I’ll push the first commit.
