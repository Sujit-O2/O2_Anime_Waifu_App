# Pending Work

Consolidated follow-up tracker for work that remains unverified, incomplete, or
deferred. Status reviewed on 2026-12-19. Supporting docs below describe the
implemented behavior; this file is the single task checklist.

## Build and verification

- [ ] Manually verify custom persona creation, avatar selection, activation,
  and chat prompt identity. — Requires a connected Android device. Cannot be
  done in CLI. Steps: Settings → Companion Profiles → ＋ → fill name/traits →
  pick avatar → activate → send a message and confirm the system prompt uses
  the custom persona name and traits.
- [ ] Verify selected custom persona restoration after sign-in on another
  device. — Blocked on avatar sync implementation (below) and a second device.

## Custom persona avatar cross-device sync

- [ ] Add `avatarUrl` field (nullable `String`) to `CustomPersona` model, with
  `toMap`/`fromMap` round-trip and backward-compatible default of `null`.
- [ ] On custom persona save: if Cloudinary is configured, upload the image at
  `avatarPath` and store the returned HTTPS URL in `avatarUrl`.
- [ ] On persona display/restore: prefer `avatarUrl` (network image) over
  `avatarPath` (local file); fall back to bundled asset placeholder when both
  are absent.
- [ ] Add unit tests: `avatarUrl` survives `toMap`/`fromMap`; upload is skipped
  when Cloudinary keys are empty; fallback renders without error.

## Credential security

- [ ] Rotate any provider credentials that were included in a distributed
  asset bundle or app build, if any were distributed.
- [ ] Keep production provider credentials behind an authenticated backend.
- [ ] Replace the legacy `VAULT_KEY` override only after a versioned
  re-encryption migration preserves existing vault data.
