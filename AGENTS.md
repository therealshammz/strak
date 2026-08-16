# AGENTS.md

## Project Overview

Flutter/Dart Android app for tracking activities, procrastination, and quit-habits. 100% offline, local SQLite storage, no backend.

- **Package**: `activity_tracker`
- **Application ID**: `com.procrastinationtracker.activity_tracker`
- **Platform**: Android only (no iOS config)
- **Dart SDK**: ^3.12.2
- **Flutter**: stable channel, installed at `/home/therealshammz/flutter` (bin at `~/flutter/bin/flutter`; not on PATH — use the full path or add to PATH)

## Commands

```bash
flutter run                          # Hot-reload on connected device/emulator
flutter test                         # Run all tests
flutter test test/path/to_test.dart  # Run single test file
flutter analyze                      # Static analysis (lint + type check)
flutter build apk --release          # Build release APK
flutter build apk --debug            # Build debug APK
```

**Note**: `flutter` is at `~/flutter/bin/flutter` — use the full path or add `~/flutter/bin` to PATH.

## Release Signing

- `android/key.properties` (gitignored) + `android/app/strak-release.jks` (gitignored) sign release builds.
- If `key.properties` is absent or malformed, release builds fall back to the debug key (personal installs only — supply a real keystore before distributing).

## Architecture

Feature-first clean architecture. Each feature under `lib/features/<name>/` contains:

```
data/
  datasources/     # Direct DB/external calls
  repositories/    # Repository implementations
domain/
  entities/        # Models and business logic (pure Dart, testable)
  repositories/    # Repository interfaces (abstract)
presentation/
  screens/         # UI screens
  widgets/         # Reusable widgets
providers/         # Riverpod providers for this feature
```

**Features**: activities, analytics, export, habits, home, pomodoro, procrastination, search, settings

**Core** (`lib/core/`): database, router, theme, providers, utils

**Shared** (`lib/shared/`): cross-feature utils and widgets

## State Management

**Riverpod** (flutter_riverpod). All providers defined in `lib/core/providers.dart` and feature-level `providers/` directories. Providers are manually written (no codegen — `riverpod_generator`/`build_runner` are NOT in dev_dependencies).

## Database

**sqflite** with manual migrations. Schema and migrations in `lib/core/database/database_service.dart`.

- Current version: **4** (increment `dbVersion` constant and add migration logic in `_onUpgrade`)
- Foreign keys enabled via `PRAGMA foreign_keys = ON`
- IDs are TEXT (UUIDs), not INTEGER
- Tables: activities, categories, subtasks, timer_sessions, completions, habits, habit_checkins, daily_summaries

**When changing schema**:
1. Increment `dbVersion` in `database_service.dart`
2. Add migration logic in `_onUpgrade` (check `oldVersion < newVersion`)
3. Never modify `_onCreate` for existing tables — only for new databases

## Navigation

**go_router** configured in `lib/core/router/app_router.dart`. Routes use `ShellRoute` for bottom nav (Home, Activities, Analytics, Habits, Settings) and `CustomTransitionPage` for detail/form screens.

## Testing

- Test framework: `flutter_test` + `sqflite_common_ffi` (for DB migration tests)
- Tests live in `test/` — 6 files, 60 tests: procrastination_engine, behaviour_engine, analytics_service, export_service, database_migration, widget smoke test
- Pure Dart logic (procrastination_engine, behaviour_engine, analytics_service) is unit-testable without UI
- Run specific test: `flutter test test/path/to_test.dart`

## Key Conventions

- **No backend**: all data local, no network calls, no API keys
- **Offline-first**: notifications via `flutter_local_notifications`, no Firebase
- **Immutable entities**: domain entities are plain Dart classes with final fields
- **Repository pattern**: abstract interfaces in `domain/repositories/`, implementations in `data/repositories/`
- **Provider overrides**: `main.dart` overrides `settingsRepositoryProvider` with initialized instance
- **Notifications**: manifest declares `ScheduledNotificationReceiver` + `ScheduledNotificationBootReceiver` (required by flutter_local_notifications v18); reminders are wired into activity save/update/archive/delete flows via `NotificationService`

## Common Pitfalls

- **README vs reality**: README describes planned structure; actual code uses feature-first architecture (see above)
- **Database migrations**: always test migrations by incrementing version, not by modifying existing `_onCreate`
- **Provider initialization**: `settingsRepositoryProvider` must be overridden in `ProviderScope` before use (see `main.dart`)
- **Android-only**: no iOS config exists; don't add iOS-specific code
- **CI**: GitHub Actions workflow in `.github/workflows/ci.yml` runs analyze + tests + release APK build on push/PR (pins Flutter 3.44.8); `.github/workflows/release.yml` builds a keystore-signed APK and publishes a GitHub Release on `v*` tags (keystore stored as repo secrets: KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_PASSWORD, KEY_ALIAS)
- **App data**: `android:allowBackup="false"` — keep it false (offline-first promise); CSV export sanitizes formula prefixes

## File Locations

- **Entry point**: `lib/main.dart`
- **App widget**: `lib/app.dart`
- **Router**: `lib/core/router/app_router.dart`
- **Database**: `lib/core/database/database_service.dart`
- **Global providers**: `lib/core/providers.dart`
- **Theme**: `lib/core/theme/app_theme.dart`
- **Android manifest**: `android/app/src/main/AndroidManifest.xml`
- **Gradle config**: `android/app/build.gradle.kts`
