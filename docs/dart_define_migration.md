# dart-define Migration Guide

> **AJ7** — Migrate secrets from `.env` file to `--dart-define` / `--dart-define-from-file`
> so they are **never bundled in the APK binary** as readable asset text.

---

## Why .env is a Security Risk

When `.env` is listed in `pubspec.yaml` under `flutter.assets`, Flutter embeds it
verbatim inside the APK. Anyone who runs `apktool` on the release APK can extract the
full `.env` with every API key in plain text.

`--dart-define` compiles values into the Dart binary at build time — they are not
stored as recoverable plaintext in the APK.

---

## Migration Path

### Option A — `--dart-define-from-file` (recommended)

Flutter 3.17+ supports a JSON file for all defines at once.

**1. Create `dart_defines.json`** (never commit — add to `.gitignore`):

```json
{
  "API_KEY": "gsk_xxxx",
  "GROQ_API_KEY": "gsk_xxxx",
  "OPENAI_API_KEY": "",
  "OPENWEATHER_API_KEY": "abc123",
  "DEFAULT_CITY": "Bhubaneswar",
  "BREVO_API_KEY": "",
  "CLOUDINARY_API_KEY": "",
  "CLOUDINARY_API_SECRET": "",
  "CLOUDINARY_CLOUD_NAME": "",
  "CLOUDINARY_FOLDER": "o2_waifu",
  "CLOUDINARY_VIDEO_FOLDER": "",
  "CLOUDINARY_VIDEO_PREFIX": "",
  "CLOUDINARY_VIDEO_PUBLIC_IDS": "",
  "CLOUDINARY_VIDEO_URLS": "",
  "SENDER_EMAIL": "",
  "MODEL": "openai/gpt-oss-120b",
  "API_URL": ""
}
```

**2. Add `dart_defines.json` to `.gitignore`:**

```
dart_defines.json
```

**3. Run / build with `--dart-define-from-file`:**

```bash
# Development
flutter run --dart-define-from-file=dart_defines.json

# Release APK
flutter build apk --release --dart-define-from-file=dart_defines.json \
  --obfuscate --split-debug-info=./debug_info

# Release AAB
flutter build appbundle --release --dart-define-from-file=dart_defines.json \
  --obfuscate --split-debug-info=./debug_info
```

**4. Update `build_release.sh`** to accept an optional `--dart-defines` flag:

```bash
DART_DEFINES_FILE="${DART_DEFINES_FILE:-dart_defines.json}"
DART_DEFINES_FLAG=""
if [[ -f "$DART_DEFINES_FILE" ]]; then
  DART_DEFINES_FLAG="--dart-define-from-file=$DART_DEFINES_FILE"
fi

flutter build apk --release $DART_DEFINES_FLAG ...
```

---

### Option B — Individual `--dart-define` flags

For CI secrets (GitHub Actions Secrets → env vars):

```yaml
- name: Build release APK
  env:
    API_KEY: ${{ secrets.GROQ_API_KEY }}
    OPENWEATHER_API_KEY: ${{ secrets.OPENWEATHER_API_KEY }}
  run: |
    flutter build apk --release \
      --dart-define=API_KEY=$API_KEY \
      --dart-define=OPENWEATHER_API_KEY=$OPENWEATHER_API_KEY \
      --obfuscate --split-debug-info=./debug_info
```

---

## Reading dart-define Values in Dart

`AppConfig` already supports **dual-read**: `--dart-define` is checked first,
then `.env` as fallback (for backward-compatible local development).

```dart
// AppConfig._read() — already updated
String _read(String key, {String fallback = ''}) {
  // 1. Check --dart-define (compiled in at build time, not in APK as text)
  final defined = _dartDefines[key];
  if (defined != null && defined.isNotEmpty) return defined.trim();
  // 2. Fallback to .env for local dev
  return (dotenv.env[key] ?? fallback).replaceAll('"', '').trim();
}
```

The static `_dartDefines` map is populated via `const String.fromEnvironment`:

```dart
static const _dartDefines = <String, String>{
  'API_KEY':              String.fromEnvironment('API_KEY'),
  'GROQ_API_KEY':        String.fromEnvironment('GROQ_API_KEY'),
  'OPENWEATHER_API_KEY': String.fromEnvironment('OPENWEATHER_API_KEY'),
  // ... all keys
};
```

---

## Transition Checklist

- [ ] Create `dart_defines.json` from `.env` contents
- [ ] Add `dart_defines.json` to `.gitignore`
- [ ] Add GitHub Secrets for all keys (Settings → Secrets → Actions)
- [ ] Update `build_release.sh` to pass `--dart-define-from-file`
- [ ] Update `.github/workflows/ci.yml` release job to use `--dart-define` from secrets
- [ ] Once CI is verified, remove `.env` from `pubspec.yaml` assets
- [ ] Remove `flutter_dotenv` dependency from `pubspec.yaml` (optional — keep for local dev)

---

## Current AppConfig — Dual-read Support

`AppConfig._read()` has been updated to check `--dart-define` values first.
See `lib/core/app_config.dart` — the `_dartDefines` map and updated `_read()` method.

---

> **Note:** `.env` still works during local development via `flutter run` without
> any `--dart-define-from-file` flag. The dual-read means zero breaking changes.
