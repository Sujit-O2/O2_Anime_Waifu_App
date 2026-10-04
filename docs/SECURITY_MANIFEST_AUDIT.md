# AO46 + AO52 — Android manifest security audit

## AO46 — `android:exported` audit (2026-10-04)

| Component | `exported` | Verdict |
|---|---|---|
| `.MainActivity` (launcher, `action.MAIN` + `category.HOME`) | `true` | REQUIRED — launcher entry must be exported; has no sensitive intent actions beyond MAIN. |
| All other activities/services/receivers | (none declared exported) | OK — nothing else is exported; no sensitive activity accepts unvalidated intents. |

Rule: any future `exported="true"` component must validate its incoming
intent (action + extras allowlist) — see `UrlAllowlist` (AO24/AO25).

## AO52 — Auto-Backup (2026-10-04)

- `android:allowBackup="false"` + `fullBackupContent`/`dataExtractionRules`
  → `@xml/backup_rules` which excludes `sharedpref`, `database`, `file`,
  `external` domains.
- Rationale: unencrypted `SharedPreferences` (legacy key material, chat
  cache) must never be backed up to the user's Google account.
- Secrets live in `flutter_secure_storage` (Keystore, excluded from backup
  by the OS) — AO2–AO4/AO29.
