# Focus Shield & Islamic Wellbeing Suite

This repository contains a Flutter Android-first mobile project that supports **two editions** from a single codebase:

- **Universal Focus Shield Edition** (for all users)
- **Islamic Wellbeing Suite Edition** (adds spiritual wellbeing features)

## Dual-Edition Vision

The app ships with one shared focus/productivity core and an optional Islamic spiritual layer.

- When `isIslamicEdition = false`:
  - Universal Focus Shield experience
  - App blocking and usage limiting
  - Doom-scrolling friction timer and distraction shield
- When `isIslamicEdition = true`:
  - Everything in Universal Focus Shield
  - 5 daily prayer (Namaz) tracker
  - Quran streak logging and reading plans
  - Dhikr counter, Dua library, fasting and charity logs
  - Hijri calendar with Islamic event chips

## How to Toggle Edition

The runtime edition is a single source of truth: `AppSettingsTracker`
(`lib/core/settings/app_settings_tracker.dart`), persisted in
SharedPreferences and toggled live from **Settings > Islamic Hub**
(bottom nav > Settings gear).

`AppConfig.defaultIslamicEdition` in `lib/app_config.dart` is only the
compile-time default used on first launch:

```dart
class AppConfig {
  static const bool defaultIslamicEdition = true;
}
```

UI code must read the tracker via `context.watch<AppSettingsTracker>()`;
never read `AppConfig` for runtime behavior.

## Folder Structure

```text
lib/
  app_config.dart
  core/
    backup/
    constants/
    settings/
    theme/
    widgets/
  features/
    focus_engine/
      domain/
      presentation/
      trackers/
    islamic_hub/
      domain/
      presentation/
      trackers/
android/
  app/
    src/
      main/
        kotlin/com/example/wellbeing_and_islamic_app/
          MainActivity.kt
```

## UI and Theme

- Modern dark foundation using slate/navy: `#0F172A`
- Emerald and indigo accent palette
- Home dashboard with bottom navigation:
  - **Focus Engine** tab is always available
  - **Islamic Hub** tab appears only when Islamic edition is enabled

## Getting Started

```bash
flutter pub get
flutter run
```

## Test

```bash
flutter test
```
