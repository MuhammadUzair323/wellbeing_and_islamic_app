# 01 - Privacy, Security & Play-Store Guardrails

## Local-first, always
- All app data (focus logs, prayer/Quran/Dhikr/Dua logs, streaks, settings,
  screen-time and mood entries) stays on-device in SharedPreferences.
- No accounts, no login, no sign-up, no telemetry, no analytics SDKs, no
  network calls for core features. If a future feature needs data, it must
  be opt-in and offline-first with explicit user consent.
- No PII is ever collected, transmitted, or stored in a shareable form
  beyond the user's own on-device logs.

## Secrets
- No hardcoded secrets, API keys, tokens, or credentials anywhere in
  `lib/`, `android/`, configs, or test fixtures. Use environment/config
  placeholders if a value must be configurable.

## Input & deep-link safety
- Every user-controlled string (backup JSON, session labels, notes, dua
  searches) must be validated and parsed with typed, fail-safe decoding
  (`jsonDecode` in try/catch, enum `firstWhere` with `orElse`, clamped
  numerics).
- Deep links / intents received from the system must be treated as
  untrusted input: validate schemes and parameters before acting.
- Clipboard restore paths (Settings > backup) must validate before
  mutating and preview the effect (key count, replace vs merge).

## Randomness
- Use `dart:math` `Random()` only for cosmetic/UI randomness (confetti,
  shuffling displays).
- Use `Random.secure()` / platform secure APIs for anything
  security-sensitive (ids that must not be guessable, tokens,
  salted values).

## Backups
- Backups are unencrypted JSON of the whole local store. Any UI that
  shares/copies/restores a backup must clearly state that backups are
  unencrypted and that "Replace" removes current local data first.

## Android permissions
- Declare only permissions and system services that the app actually
  invokes from a real code path (MethodChannel or equivalent).
- No inert/placeholder `<service>` declarations, no unused
  `uses-permission` entries. If a service or permission is removed from
  use, remove it from `AndroidManifest.xml` in the same commit.
- Accessibility and overlay permissions are high-risk on the Play Store:
  they may only be added when a shipped feature genuinely requires them
  and the reason is documented here.

## No dead UI
- Every visible card, button, chip, or tab must perform a real,
  user-visible action. Never ship placeholder "coming soon" SnackBar
  stubs — remove the element instead.