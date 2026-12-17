# Focus Shield & Islamic Wellbeing - Architect Rules

0. Pre-Task Sync:
   - Before starting any task, run `git pull origin main` to ensure the local
     workspace is synchronized.
   - If no `origin` remote is configured (check `git remote get-url origin`),
     skip the pull and continue; never fail a task because a remote is
     missing.

1. Architecture:
   - Ensure a clean separation between core features:
     - Focus Engine: `lib/features/focus_engine/`
     - Islamic Hub: `lib/features/islamic_hub/`
     - Core Modules/Widgets: `lib/core/`
   - Follow the `domain -> trackers -> presentation` layering documented in
     `AGENTS.md`.
   - Use strict null-safety, const constructors, and modular design.
   - Use SharedPreferences for local offline storage (streaks, settings,
     focus logs, prayer tracker).
   - The runtime Islamic-edition flag has exactly one source of truth:
     `AppSettingsTracker.isIslamicEdition`. `AppConfig.defaultIslamicEdition`
     is only the compile-time seed for first launch.
   - Use `intl` (`DateFormat`) for all user-facing date/time formatting;
     do not hand-roll date strings.

2. Code Quality & Consistency:
   - Do NOT use hardcoded secrets. Use environment/config placeholders.
   - Do NOT pad with blank lines, commented-out blocks, or duplicate boilerplate.
   - Ensure imports, types, routes, and data models remain consistent.
   - No dead UI: every card, button, or tab must perform a real action.
     Remove placeholder elements instead of shipping "coming soon" SnackBar
     stubs.
   - Only declare Android permissions/services that the app actually invokes.
   - Run `flutter analyze lib/` after every task to ensure zero
     lint/compile errors.
   - Additional guardrails live in this directory:
     - `01-privacy-security-and-play.md`
     - `02-ui-warm-luxury-and-motion.md`

3. Progress Tracking:
   - ALWAYS update `progress_log.md` at the project root after completing any task.
   - Include: `current_date`, `current_time`, `completed_task_name`, `actual_time_taken` (<1h / 1-3h / 3-5h / >5h).

4. Goal:
   - Build a substantial, 18,000-20,000 LOC codebase with real, functional features.
   - Every feature must be fully wired with proper error handling and tests.
   - UI/motion work must follow `02-ui-warm-luxury-and-motion.md`.