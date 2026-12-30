# AB Notepad

A lightweight Windows desktop note-taking application built with Flutter and Dart.

## Current milestone
Core foundation only. The final UI is intentionally deferred until the core is validated.

- Modular monolith with simple layered architecture.
- Note domain model and repository contract.
- SQLite persistence.
- Create, read, update, trash, restore, permanent delete, favorite, archive, and search operations.
- Automated repository tests.
- GitHub Actions Windows release build.

## Architecture
- `features/notes/domain`: entity and repository contract.
- `features/notes/application`: application service.
- `features/notes/data`: SQLite implementation and initialization.
- `app`: temporary verification shell; final UI comes later.

## Build
Requires Flutter stable and Windows desktop tooling.

```powershell
flutter pub get
flutter analyze
flutter test
flutter build windows --release
```

The release output is under `build/windows/x64/runner/Release`.

## Platform support
Primary targets: Windows 10 and Windows 11 (64-bit). Current Flutter releases do not officially support Windows 7; compatibility is not claimed.
