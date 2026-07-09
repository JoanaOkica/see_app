# Camera-Aiming Coach

**Camera-Aiming Coach helps blind and low-vision users physically aim a phone
camera at a document, object, or scene — the step that happens _before_ any OCR,
description, or identification.**

Existing tools (Seeing AI, Be My AI, Google Lookout, …) do the reading and
describing well. They do the *aiming* badly: a blind user has no way to know the
page is half out of frame, tilted 30°, glared out by a window, or too blurry to
read. Camera-Aiming Coach does exactly one thing and tries to do it excellently:
give **continuous, low-latency spoken and haptic guidance** until the frame is
well-composed, then capture a single high-quality frame and hand it off to
whatever reader the user already trusts.

```
   ┌─────────────┐   metrics   ┌──────────────┐   cues   ┌──────────────┐
   │   Camera    │────────────▶│  Guidance    │─────────▶│ Speech +     │
   │  (on-device │  edges/skew │  Engine      │ tilt down│ Haptic out   │
   │   Vision)   │  blur/glare │ (state m/c)  │ steady…  │ (VoiceOver-  │
   └─────────────┘  framing    └──────┬───────┘          │  aware)      │
                                       │ CAPTURE          └──────────────┘
                                       ▼
                               ┌──────────────┐   share sheet / URL
                               │   Capture +  │─────────────────────▶ downstream
                               │   Handoff    │   (OCR / VLM app)      reader
                               └──────────────┘
```

## What it is / isn't (v1)

**Is:** an on-device aiming assistant. Audio and haptics are the **primary**
interface, not a supplement to a visual UI.

**Isn't (non-goals for v1):** outdoor navigation, face identification, real-time
video description, cloud OCR. See [`legal/DISCLAIMER.md`](legal/DISCLAIMER.md) —
this is **not a safety-critical navigation or mobility aid.**

## Design principles

1. **On-device in, on-device out.** During aiming, no image leaves the phone.
   A frame is transmitted only if the user explicitly picks a downstream feature
   that requires it, confirmed through an accessible prompt. See
   [`docs/DATA_FLOW_DIAGRAM.md`](docs/DATA_FLOW_DIAGRAM.md).
2. **Never a silent failure.** Every error, timeout, or degraded state produces
   an audible (and haptic) signal. A blind user cannot see a frozen screen.
3. **Conservative capture.** The engine says "capturing" only when framing is
   confirmed stable across several frames. A false "good frame" is worse than
   asking the user to try again.
4. **Accessible-first, tested-first.** Every consent, permission, and settings
   screen is tested with VoiceOver **and** TalkBack *before* it ships, enforced
   in CI (`.github/workflows/accessibility-ci.yml`).
5. **No account, no tracking.** Core functionality requires no login. Nothing is
   stored or transmitted unless the user opts in per action.

## Repository layout

| Path | What lives here |
|------|-----------------|
| `docs/` | Product spec, threat model, privacy policy, data-flow, a11y guidelines, incident response |
| `mobile/ios/` | iOS app (Swift) — **primary target**. Vision, Audio, Capture, Consent, Settings + tests |
| `mobile/android/` | Android app (Kotlin) — second target, mirrors the iOS architecture |
| `mobile/shared/` | On-device model files + cross-platform data contracts (JSON Schema) |
| `ml/` | Model training, evaluation (accuracy + fairness), and the model card |
| `backend/` | **Optional**, minimal — only exists if an opt-in cloud fallback is offered |
| `legal/` | Terms, disclaimer, accessibility statement |
| `.github/workflows/` | CI, SAST, dependency/SBOM scan, accessibility regression |

## The core loop (where the value is)

The heart of the app is the **Guidance Engine**: a platform-agnostic state
machine that consumes per-frame `FrameMetrics` (edge coverage, skew angle, blur,
glare, framing offset) and emits at most one `GuidanceCue` at a time, with
hysteresis so it doesn't chatter. It is implemented identically in intent on both
platforms:

- iOS: [`mobile/ios/Sources/Audio/GuidanceEngine.swift`](mobile/ios/Sources/Audio/GuidanceEngine.swift)
- Android: [`mobile/android/app/src/main/kotlin/audio/GuidanceEngine.kt`](mobile/android/app/src/main/kotlin/audio/GuidanceEngine.kt)

The engine is pure and fully unit-tested — it has no dependency on the camera,
speech, or haptics, which makes the "capturing" decision auditable (risk #6 in
the [threat model](docs/SECURITY_THREAT_MODEL.md)).

## Build order

Per [the spec](docs/PRODUCT_SPEC.md), we build in this order:

1. On-device edge/skew/blur/glare detection + audio/haptic feedback loop (**the core value**)
2. Accessible consent/permissions flow (built and tested *with* the loop, not after)
3. Local-only capture and handoff (share sheet to existing OCR apps)
4. Optional opt-in cloud fallback — only once zero-data-retention agreements are confirmed
5. Settings, preferences, accessibility statement, legal docs

## Getting started

- iOS: see [`mobile/ios/README.md`](mobile/ios/README.md)
- Android: see [`mobile/android/README.md`](mobile/android/README.md)
- Contributing & accessibility bar: [`docs/ACCESSIBILITY_GUIDELINES.md`](docs/ACCESSIBILITY_GUIDELINES.md)

## Status

v1 in development. This repository is an architecture-complete scaffold: the
platform-agnostic guidance core and its tests are real and runnable in logic;
the camera/vision/audio bindings are structured for implementation against the
platform SDKs.

## License

See [`LICENSE`](LICENSE).
