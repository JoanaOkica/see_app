# CameraAimingCoach.xcodeproj

The Xcode project is a **generated artifact**, not a hand-edited binary. Rather
than commit an opaque `project.pbxproj`, we generate it from a declarative
`project.yml` with [XcodeGen](https://github.com/yonyz/XcodeGen) (or Tuist),
which keeps the project reviewable in diffs and avoids merge conflicts.

## Generate

```sh
brew install xcodegen
cd mobile/ios
xcodegen generate     # reads project.yml, writes CameraAimingCoach.xcodeproj
open CameraAimingCoach.xcodeproj
```

## Targets (defined in project.yml)

- **CameraAimingCoach** — the app: camera preview, consent/settings UI, and the
  Vision → GuidanceEngine → FeedbackPresenter loop. Depends on the SwiftPM
  `CameraAimingCoach` library for the pure core.
- **CameraAimingCoachTests** — unit + security tests (also runnable via `swift test`).
- **CameraAimingCoachUITests** — XCUITest accessibility target hosting
  `Tests/AccessibilityTests`, run under VoiceOver in CI.

## Required Info.plist keys

- `NSCameraUsageDescription` — plain-language, front-loaded purpose string
  (matches the consent screen copy; see `docs/ACCESSIBILITY_GUIDELINES.md` §5).

No location, microphone, photo-library, or contacts permission is requested in
v1.
