# Camera-Aiming Coach — Android (second target)

Android mirrors the iOS architecture. The pure guidance core
(`audio/GuidanceEngine.kt`) is a faithful port of the Swift engine, with the
same states, thresholds, hysteresis, and conservative-capture logic, and the
same tests.

## Layout

```
app/src/main/kotlin/
  vision/    FrameMetrics, FrameAnalyzer (ML Kit / TFLite doc detector)
  audio/     GuidanceEngine (pure core), GuidanceCue, thresholds, FeedbackPresenter
  capture/   ExifSanitizer (AndroidX ExifInterface), CaptureHandoff
  consent/   CameraPermissionFlow (accessible, explicit-affirmative)
  settings/  Settings (local-only)
app/src/test/
  unit/          GuidanceEngine (JVM, no device)
  security/      handoff invariants (JVM)
  accessibility/ consent-flow invariants (JVM); TalkBack UI runs in androidTest
```

## Build & test

```sh
cd mobile/android
./gradlew test            # JVM unit + security + accessibility-logic tests
./gradlew connectedCheck  # instrumented TalkBack accessibility tests (device/emulator)
```

## Platform APIs

- **Camera:** CameraX `ImageAnalysis` for the live pipeline; a single
  `ImageCapture.takePicture` on the `CAPTURING` decision.
- **Vision:** ML Kit / a TFLite document-boundary model on-device (offline).
- **Motion:** `SensorManager` (accelerometer/gyro) for the steadiness signal.
- **Speech:** `TextToSpeech`, respecting the user's rate and requesting transient
  audio focus so it coexists with TalkBack.
- **Haptics:** `VibratorManager` patterns mapped from `HapticPattern`.

## Accessibility bar

Every consent/permission/settings screen must pass TalkBack testing before
merge. See [`../../docs/ACCESSIBILITY_GUIDELINES.md`](../../docs/ACCESSIBILITY_GUIDELINES.md).
