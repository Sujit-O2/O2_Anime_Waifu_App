# AO1 — Migrating secrets off `assets/.env` to `--dart-define`

## Why (AO1)

`assets/.env` ships **inside the APK/IPA**. Anyone can extract it:

```bash
unzip app.apk '.env'          # or apktool d app.apk
strings libapp.so | grep gsk_ # Dart string tables are also readable
```

Treat every key in a bundled `.env` as **public**. Real secrets must arrive
via `--dart-define` (compile-time, CI-provided) and live at runtime only in
`flutter_secure_storage` (`SecureKeyService`, AO2–AO4/AO29).

## Priority order (implemented in `lib/core/app_config.dart`)

1. `--dart-define=KEY=value` → `String.fromEnvironment('KEY')`
2. Local dev-only `.env` file (untracked, **not** in `flutter.assets`)
3. `SecureKeyService` dev overrides (encrypted at rest)

## Steps

```bash
# dev (local .env file still works — it is just never bundled)
cp .example.env .env   # fill real keys, never commit

# release — pass keys via dart-define (CI secrets)
flutter build apk --release \
  --dart-define=GROQ_API_KEY="$GROQ_API_KEY" \
  --dart-define=OPENWEATHER_API_KEY="$OPENWEATHER_API_KEY" \
  --dart-define=BREVO_API_KEY="$BREVO_API_KEY"
```

## Checklist

- [x] `pubspec.yaml` no longer lists `.env` under `flutter.assets` (AO1)
- [x] `AppConfig._read` checks `String.fromEnvironment` before `dotenv` (AJ7)
- [x] `SecureKeyService` holds runtime overrides (AO2–AO4)
- [x] `.env` stays git-ignored; `.example.env` holds placeholders only
- [ ] CI passes **all** production keys via `--dart-define` (repo owner)
- [ ] Rotate any key that ever shipped inside an asset bundle
