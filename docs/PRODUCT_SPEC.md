# Product Spec — Camera-Aiming Coach (v1)

## 1. Problem

Blind and low-vision users regularly use apps like Seeing AI and Be My AI to
read mail, prescriptions, labels, and signs. Those apps read text and describe
scenes well. What they do poorly is help the user **aim the camera** in the
first place. A sighted user frames a document in half a second by looking at the
screen. A blind user gets no such feedback and commonly ends up with:

- the document partly out of frame,
- heavy skew (photographed at an angle),
- motion blur,
- glare washing out part of the page,
- the camera too far (text too small to OCR) or too close (cropped).

The downstream reader then fails or, worse, returns a **confident but wrong**
partial reading. The user has no way to know the input was bad.

**Camera-Aiming Coach fixes exactly this one step and nothing else.**

## 2. Goal

Provide continuous, low-latency, non-visual guidance that walks the user's hand
to a good camera pose, confirms framing is stable, captures **one** high-quality
frame, and hands it off to a reader the user already trusts.

## 3. Users & primary interaction

- **Primary users:** blind and low-vision people, using VoiceOver (iOS) or
  TalkBack (Android).
- **Primary channel:** audio (spoken cues + short earcons) and haptics. The
  visual UI is secondary and must never be required to operate the app.
- **Assumption:** the user is holding the phone and can move it; the target is a
  roughly planar document/object or a scene at arm's length to a few meters.

## 4. Core behavior

The camera runs an on-device vision pipeline that, per frame, produces
`FrameMetrics`:

| Metric | Meaning | Source |
|--------|---------|--------|
| `edgeCoverage` | fraction of the target's rectangle detected inside the frame (0–1) | rectangle/edge detection |
| `framingOffset` | target-center offset from frame-center, normalized (dx, dy) | rectangle centroid |
| `fillRatio` | fraction of frame area the target occupies (proxy for distance) | rectangle area |
| `skewAngle` | dominant edge angle vs. horizontal, degrees | edge orientation |
| `blurScore` | 0 (sharp) → 1 (blurred), from focus/variance-of-Laplacian | focus metric |
| `glareRatio` | fraction of target area that is blown-out highlight | luminance histogram |
| `motion` | device motion magnitude (from IMU) used to detect "held steady" | Core Motion / SensorManager |

The **Guidance Engine** (a pure state machine, platform-agnostic in design)
maps a short history of `FrameMetrics` to at most one `GuidanceCue`:

```
SEARCHING  → no target found            → "point at the document"
FRAMING    → target found, needs pose    → "move left" / "tilt down" / "closer" / "farther"
QUALITY    → framed, but blur/glare      → "hold steadier" / "reduce glare, tilt slightly"
STABILIZING→ good pose, confirming        → "hold steady…"
CAPTURING  → confirmed stable N frames    → earcon + "capturing" → capture one frame
HANDOFF    → frame captured               → "captured, opening reader"
ERROR      → pipeline stall / permission  → audible error + recovery instruction
```

Key rules:

- **One cue at a time.** A new cue interrupts only if it is more urgent or the
  situation materially changed (hysteresis; see engine implementation).
- **Highest-impact correction first.** If the target is both off-center and
  blurry, fix framing before nagging about blur.
- **Conservative capture.** `CAPTURING` requires all quality gates to pass for
  `N` consecutive frames while motion is below a threshold. See risk #6 in the
  [threat model](SECURITY_THREAT_MODEL.md).
- **Never silent.** Any stall (no frames for `T` ms), permission loss, or
  internal error transitions to `ERROR` with an audible cue. See risk #13.

## 5. Capture & handoff

On `CAPTURING`, capture a single full-resolution frame. Then:

1. **Strip EXIF geolocation** and any other location metadata by default
   (threat model #3).
2. Hold the frame in memory only. Do **not** write to disk or the photo library
   unless the user explicitly chose "save."
3. Hand off via the platform share mechanism (iOS share sheet / Android
   `ACTION_SEND`) to a downstream reader, **or** to an opt-in cloud fallback if
   and only if the user selected one through an accessible confirmation.
4. After handoff, discard the in-memory frame unless the user opted to save.

The handoff payload conforms to
[`mobile/shared/contracts/capture-handoff.schema.json`](../mobile/shared/contracts/capture-handoff.schema.json).

## 6. Accessibility requirements (hard gates)

- All consent, permission, and settings screens pass VoiceOver **and** TalkBack
  audits before release — enforced in CI.
- Spoken cues respect the user's screen-reader speech rate and are routed so
  they duck / coexist with VoiceOver, never fight it.
- Haptics convey state independently of audio (usable with sound off / in noise).
- Every actionable element has a meaningful accessibility label, and the reading
  order is logical. See [`ACCESSIBILITY_GUIDELINES.md`](ACCESSIBILITY_GUIDELINES.md).

## 7. Privacy & security posture

- On-device in, on-device out during aiming. No login for core features.
- No image in crash reports/analytics.
- Cloud fallback is opt-in per use and only over zero-data-retention vendors.

Full analysis: [`SECURITY_THREAT_MODEL.md`](SECURITY_THREAT_MODEL.md),
[`PRIVACY_POLICY.md`](PRIVACY_POLICY.md).

## 8. Non-goals (v1)

Outdoor navigation, obstacle/mobility guidance, face detection or recognition,
real-time video description, and cloud OCR-by-default. Explicitly **not** a
safety-critical device — see [`legal/DISCLAIMER.md`](../legal/DISCLAIMER.md).

## 9. Success metrics

- **First-good-frame time:** median time from app open to confirmed capture.
- **Capture precision:** fraction of confirmed captures the downstream reader
  accepts (proxy: OCR confidence / character count) — measured to keep false
  "good frame" rate low.
- **Retry rate:** how often users re-aim after a capture (lower is better).
- **A11y task success:** blind-user testing task completion without sighted help.
- **Zero** images transmitted without explicit per-use consent (audited).

## 10. Platform targets

- **iOS first:** AVFoundation capture, Vision framework (`VNDetectRectangles`,
  focus/quality signals), Core Motion, `AVSpeechSynthesizer`, Core Haptics.
- **Android second:** CameraX, ML Kit / TFLite, SensorManager, `TextToSpeech`,
  `VibratorManager`. Architecture mirrors iOS; the guidance core is shared in
  design and duplicated in Kotlin.
