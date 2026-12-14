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
- Change the bundle IDs in `project.yml` (`com.tipsyty.app`, `com.tipsyty.app.widget`, `com.tipsyty.app.tests`) to something unique to you, keeping the widget's as the app's ID plus `.widget`.
- Change the App Group (`group.com.tipsyty.shared`) in `project.yml` and `Shared/Support/AppSettings.swift` to match. The app and widget share the database and settings through it, so both targets need it.

## Debug launch arguments (Debug builds)
- `-seedSampleData` fills an empty database with ~5 months of fake history.
- `-startTab calendar|stats|settings` opens on that tab.
- `-calendarMode Year` opens the calendar in year view.
- `-widgetGallery` shows every widget at its real size instead of the app.

## Tests
`xcodebuild test -scheme TipsyTy -destination 'platform=iOS Simulator,name=iPhone 17'`
