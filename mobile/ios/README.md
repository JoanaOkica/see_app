# Camera-Aiming Coach — iOS (primary target)

iOS is the primary platform: it has the most mature on-device Vision APIs and
the most mature screen reader (VoiceOver).

## Layout

```
Sources/
  Vision/        FrameMetrics, FrameAnalyzer (VNDetectRectangles + blur/glare)
  Audio/         GuidanceEngine (pure core), GuidanceCue, thresholds, FeedbackPresenter
  Capture/       ExifSanitizer, CaptureHandoff, FrameCaptureCoordinator
  Consent/       CameraPermissionFlow (accessible, explicit-affirmative)
  Settings/      SettingsStore (local-only preferences)
Tests/
  UnitTests/         GuidanceEngine + permission-flow logic
  SecurityTests/     EXIF stripping + handoff invariants (data-flow §3)
  AccessibilityTests/ VoiceOver XCUITest for consent/permission screens
```

## The two ways to build

**1. SwiftPM (core logic + unit/security tests, no signing needed):**

```sh
cd mobile/ios
swift build
swift test          # runs UnitTests + SecurityTests
```

This builds the platform-agnostic core — the Guidance Engine, capture/handoff
invariants, EXIF sanitizer, consent-flow logic — and runs its tests on a plain
macOS runner. This is what `ci.yml` executes.

**2. Xcode project (full app + accessibility XCUITest):**

`CameraAimingCoach.xcodeproj` builds the app shell (camera preview, consent UI,
settings), wires the Vision pipeline to `AVCaptureVideoDataOutput`, and hosts the
`AccessibilityTests` XCUITest target run under VoiceOver in `accessibility-ci.yml`.

> The `.xcodeproj` is a generated artifact and is intentionally not hand-committed
> as binary plist soup. Generate it with your tool of choice (XcodeGen /
> Tuist) from `project.yml`, or open the package in Xcode. See
> [`CameraAimingCoach.xcodeproj/README.md`](CameraAimingCoach.xcodeproj/README.md).

## Where to start reading

`Sources/Audio/GuidanceEngine.swift` — the heart of the app. It's pure, so you
can understand the entire "when do we capture" decision without touching a
camera, and `Tests/UnitTests/GuidanceEngineTests.swift` pins down its behavior.

## Accessibility bar

Every consent/permission/settings screen must pass VoiceOver testing before
merge. See [`../../docs/ACCESSIBILITY_GUIDELINES.md`](../../docs/ACCESSIBILITY_GUIDELINES.md).
