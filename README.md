# AisleCue

AisleCue is an offline-first iOS cue book for wedding officiants. Create ceremony books, organize editable cue cards, and use a focused run view to stay on track during the ceremony.

## Features

- Create and edit ceremony details and cue cards, including spoken scripts, name-pronunciation notes, reminders, and planned timing.
- Start from built-in or saved ceremony templates; search ceremony details and cue text.
- Prepare for the day with people and contact details, venue logistics, checklists, paperwork photos, and ceremony notes.
- Run a ceremony with a high-contrast cue presentation and record rehearsal timings.
- Browse ceremonies on a calendar, keep a library of readings, export or print a PDF, and share a plain-text day plan.
- Keep ceremony data on-device.

## Requirements

- Xcode 27.1 or later.
- iOS 26.0 or later for the app.
- No Swift Package Manager or CocoaPods dependencies are currently configured.

## Getting started

1. Clone the repository:

   ```sh
   git clone https://github.com/opd-ai/AisleCue.git
   cd AisleCue
   ```

2. Open `Untitled20.xcodeproj` in Xcode, select the `Untitled20` scheme, and choose an installed iOS Simulator running iOS 26 or later (for example, iPhone 17 with iOS 27.0).
3. Resolve project dependencies (the project currently has none):

   ```sh
   xcodebuild -resolvePackageDependencies -project Untitled20.xcodeproj -scheme Untitled20
   ```

## Build, run, and test

The following commands use the simulator destination available on the CI runner. Replace the destination with one listed by `xcodebuild -showdestinations` if it is not installed locally.

```sh
xcodebuild -project Untitled20.xcodeproj -scheme Untitled20 \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath build/DerivedData \
  IPHONEOS_DEPLOYMENT_TARGET=26.0 build

xcodebuild -project Untitled20.xcodeproj -scheme Untitled20 \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath build/DerivedData \
  IPHONEOS_DEPLOYMENT_TARGET=26.0 test
```

To launch from the command line, first boot an iOS 26-or-later simulator, then install and launch the built app:

```sh
xcrun simctl install booted build/DerivedData/Build/Products/Debug-iphonesimulator/Untitled20.app
xcrun simctl launch booted com.organizationName.Untitled20
```

To run from Xcode, choose the `Untitled20` scheme and an iOS 26-or-later simulator, then use **Run**. The test action runs the unit and UI test targets.

## CI and CD

The iOS CI workflow runs on pushes and pull requests targeting `main`. It selects Xcode 27.1, resolves package dependencies, builds and tests on an iOS Simulator, then launches the app and saves a launch screenshot as a workflow artifact. The separate TestFlight workflow runs for `v*` version tags or by manual dispatch; it signs and archives the app and uploads the IPA using an App Store Connect API key. Release signing secrets must be configured before a release run.

See [CI and CD setup](docs/CI-CD.md) for workflow details, secret formats, and Apple account setup.

## Project structure

- `Untitled20/` — SwiftUI app, ceremony models and views, assets, and app resources.
- `Untitled20.xcodeproj/` — Xcode project and app/test targets.
- `Untitled20Tests/` — unit tests.
- `Untitled20UITests/` — UI and launch tests.
- `.github/workflows/` — CI and TestFlight workflows.
- `docs/CI-CD.md` — CI/CD and release-signing documentation.

## License

No license has been specified. Reuse and redistribution permissions are therefore not granted by this repository.

## Contributions

Contributions should be proposed through pull requests. Please keep changes focused and include relevant tests when changing app behavior.
