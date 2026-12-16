# StraK

Offline activity & procrastination tracker for Android. Track what you plan, what you actually do, and how much you put things off — then get a rule-based weekly read on your own behavior. 100% local: no accounts, no backend, no internet permission.

This project incorporates significant inspiration and code patterns from [Streak](https://github.com/therealshammz/streak) by the same author — a minimal habit tracker that helped shape the habit tracking, focus sessions, and statistics features in StraK.

## Features

- **Daily activity tracking** — 10 student-oriented presets seeded on first launch plus fully custom activities, with categories, priority, subtasks, and recurrence (daily / weekly / specific days)
- **Three completion types** — binary checkbox, partial percentage, or Pomodoro timer (25/5 by default, configurable)
- **Planned vs actual time** — every completion logs planned duration against actual time spent
- **Procrastination scoring** — 0–100 score per completion, computed from start delay (delay-based) or deadline proximity (deadline-window ratio), with per-activity and per-category aggregation
- **Behavior insights** — rule-based engine produces plain-language insights on duration accuracy, timing patterns, consistency, and procrastination/productivity trends
- **Habit tracker** — positive, negative, and quantitative habits with streaks, check-ins, relapse logging, current and longest streaks
- **Focus sessions** — Pomodoro-style focus timer integrated with habits, with session history and statistics
- **Quantitative habits** — track water intake, reading progress, or any custom metric with daily/weekly/monthly charts
- **Notes & journey** — add notes to habits with date tracking, planned/completed status, and photo support
- **Vacation mode** — pause habit tracking during vacation periods
- **Analytics** — week/month/past-year ranges with completion rate, focus time, streaks, category breakdown, daily completion chart, and procrastination insights
- **Statistics** — overview stats, streak charts, monthly/weekday distribution, per-habit breakdown
- **Reminders** — per-activity reminders and a configurable daily reminder via `flutter_local_notifications`
- **CSV export** — export activities, completions, and habits to CSV and share via the Android share sheet
- **Backup & restore** — full database backup and restore including habits, notes, and focus sessions; JSON backups are portable and can also import Streak backups, with optional daily/weekly automatic backups
- **Import from other apps** — import habits and completion history from Loop Habit Tracker (CSV/zip), HabitKit, Habitica, and HabitBull/generic CSVs
- **App lock** — optional biometric lock with a configurable grace period after leaving the app
- **Celebrations** — confetti, fireworks, surprise, or none when completing habits
- **Dark mode** and Pomodoro duration settings

## Tech Stack

| Layer | Choice |
|---|---|
| Framework | Flutter (Dart SDK ^3.12.2), Android-only |
| Storage | sqflite — local SQLite, manual migrations (v6) |
| State management | flutter_riverpod (hand-written providers) |
| Navigation | go_router (ShellRoute bottom nav) |
| Charts | fl_chart |
| Notifications | flutter_local_notifications |
| Export | csv + share_plus |
| Settings | shared_preferences |

## Architecture

Feature-first clean architecture. Each feature lives under `lib/features/<name>/`:

```
data/          # datasources (DB access), repository implementations
domain/        # entities (pure Dart business logic), repository interfaces
presentation/  # screens and widgets
providers/     # Riverpod providers for the feature
```

- **Features**: activities, analytics, export, habits, focus, home, pomodoro, procrastination, search, settings, statistics
- **Core** (`lib/core/`): database, router, theme, global providers
- **Shared** (`lib/shared/`): cross-feature utilities and widgets
- Providers are hand-written (no codegen)
- Scoring logic (`ProcrastinationEngine`, `BehaviourEngine`, `AnalyticsService`) is pure Dart and unit-testable without UI

### Database

Schema and migrations in `lib/core/database/database_service.dart` (version 6). IDs are TEXT (UUIDs for user-created rows; seeded rows use deterministic slugs like `cat_*`/`preset_*`). Foreign keys are enforced. Tables: `activities`, `categories`, `subtasks`, `timer_sessions`, `completions`, `habits`, `habit_checkins`, `habit_notes`, `focus_sessions`, `daily_summaries`. Default categories and student presets are seeded on first launch and on upgrade.

## Screens

Bottom nav (ShellRoute): Home · Tasks · Analytics · Habits · Settings

Push routes:

- `/activities/new`, `/activities/:id/edit` — activity form (add/edit)
- `/activities/:id` — activity detail (subtasks, timer, completions)
- `/habits/new` — habit form
- `/habits/:id` — habit detail (streaks, check-ins, relapse log, focus sessions, notes)
- `/habits/:id/edit` — edit habit
- `/habits/:id/notes` — habit notes/journey
- `/habits/:id/quant-stats` — quantitative habit statistics
- `/focus` — focus session setup
- `/focus/timer/:sessionId` — focus timer
- `/statistics` — overall statistics
- `/search` — activity search

## Getting Started

Prerequisites:

- Flutter SDK (stable channel, Dart ^3.12.2)
- JDK 17 (required by the Android build config)
- Android SDK with platform tools, or a device with USB debugging

```bash
flutter pub get
flutter run                  # debug run on device/emulator
flutter build apk --release  # output: build/app/outputs/flutter-apk/app-release.apk
```

To install without building: download the latest signed APK from [Releases](https://github.com/therealshammz/strak/releases).

Release signing uses `android/key.properties` when present (standard Flutter keystore properties); otherwise the build falls back to the debug key so `flutter build apk --release` works out of the box for personal installs. Supply a real release keystore before publishing.

## Testing

```bash
flutter test
```

Currently 146 tests cover the procrastination engine, behavior insights engine, analytics service, CSV export, backup parsing/restore, automatic backup cadence, import parsers (Loop, HabitKit, Habitica, HabitBull/CSV), app-lock grace-period logic, settings persistence/reactivity, celebration overlay selection, sqflite persistence round trips (habits, notes, focus sessions), database migrations (v1/v3 → v6, fresh-create seed), habit entity methods, quant stats, focus stats, and an app render smoke test.

## Attribution

This project incorporates significant inspiration and code patterns from [Streak](https://github.com/InlitX/streak) by InlitX — a minimal habit tracker that helped shape the habit tracking, focus sessions, and statistics features in StraK.

## Status

Core tracking, completion flows, procrastination scoring, behavior insights, habits (positive/negative/quantitative), focus sessions, notes/journey, vacation mode, analytics, statistics, reminders, CSV export, backup/restore, imports from other habit apps, app lock, and celebrations are implemented. The Pomodoro timer persists sessions (`timer_sessions`) and surfaces an active-timer banner on Home, but the dedicated Pomodoro screens are stubs. CI runs analyze + tests + release APK build on every push.

## License

MIT © StraK contributors
