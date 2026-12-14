# TipsyTy

Track drinks per day and see them on a color-coded calendar.

## Setup
1. `brew install xcodegen`, then `xcodegen generate` (re-run whenever you add or remove files; `project.yml` is the source of truth).
2. Open `TipsyTy.xcodeproj`, pick your team under Signing & Capabilities, and run.

## Running on your iPhone
- Change `PRODUCT_BUNDLE_IDENTIFIER` (and the App Group ID in `project.yml` and `AppSettings.swift`) to something unique to you.
- The App Group is there so the Phase 3 widget can share the database. If signing with a free Apple ID rejects it, delete the `entitlements` block in `project.yml` for now.

## Debug launch arguments (Debug builds)
- `-seedSampleData` fills an empty database with ~5 months of fake history.
- `-startTab calendar|stats|settings` opens on that tab.
- `-calendarMode Year` opens the calendar in year view.

## Tests
`xcodebuild test -scheme TipsyTy -destination 'platform=iOS Simulator,name=iPhone 17'`
