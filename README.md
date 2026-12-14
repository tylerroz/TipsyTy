# TipsyTy

Track drinks per day and see them on a color-coded calendar.

## Layout
- `TipsyTy/` – the app (screens, settings, Siri shortcuts, notification handling)
- `TipsyTyWidget/` – the widget extension
- `Shared/` – code compiled into both: data model, stats, intents, reminder scheduling, widget views
- `TipsyTyTests/` – unit tests

## Setup
1. `brew install xcodegen`, then `xcodegen generate` (re-run whenever you add or remove files; `project.yml` is the source of truth).
2. Open `TipsyTy.xcodeproj`, pick your team under Signing & Capabilities for **both** the TipsyTy and TipsyTyWidget targets, and run.

## Running on your iPhone
- Signing uses the personal team M4VSZ673U3 and bundle IDs under `com.tylerroz.tipsyty`. To use another team, change `DEVELOPMENT_TEAM`, the bundle IDs and the App Group in `project.yml`.
- The App Group (`group.com.tylerroz.tipsyty`) is also set in `Shared/Support/AppSettings.swift`; the app and widget share the database and settings through it.

## Debug launch arguments (Debug builds)
- `-seedSampleData` fills an empty database with ~5 months of fake history.
- `-startTab calendar|stats|settings` opens on that tab.
- `-calendarMode Year` opens the calendar in year view.
- `-editDay 2026-12-08` (with `-startTab calendar`) opens that day's editor.
- `-widgetGallery` shows every widget at its real size instead of the app.

## Tests
`xcodebuild test -scheme TipsyTy -destination 'platform=iOS Simulator,name=iPhone 17'`
