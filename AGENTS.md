# AGENTS.md - Agent Guide for `wellbeing_and_islamic_app`

## Project
Flutter Android-first app: **Focus Shield** (focus/productivity core) with
an optional **Islamic Wellbeing Suite** layer, in one codebase. 100%
local/offline — no accounts, no PII, no telemetry (see
`.clinerules/01-privacy-security-and-play.md`).

## Rule files
All agent work must follow the guardrails in `.clinerules/`:
- `.clinerules/00-architecture-and-quality.md` — architecture, sync,
  quality, progress log
- `.clinerules/01-privacy-security-and-play.md` — privacy/security
- `.clinerules/02-ui-warm-luxury-and-motion.md` — visual & motion
  language

## Code layout
Every feature follows `domain -> trackers -> presentation`:
- `domain/` — pure data models + enums + JSON mappers (no Flutter
  imports where possible)
- `trackers/` — `ChangeNotifier` state managers; own all
  SharedPreferences (de)serialization and streak/math logic
- `presentation/` — pages and widgets; read trackers via
  `context.watch/read`; contain no storage logic
- `lib/core/` — shared theme, backup service, settings tracker,
  constants, and reusable widgets shared across features

Edition flag: runtime value lives ONLY in
`AppSettingsTracker.isIslamicEdition` (persisted, live-updating via
`context.watch`). `AppConfig.defaultIslamicEdition` is the compile-time
seed for first launch only.

## Definition of done
After any change:
1. `flutter analyze` → zero issues
2. `flutter test` → all tests pass
3. Update `progress_log.md` (date, time, task, actual time taken)
4. Commit with a descriptive message; no scratch files in the repo root