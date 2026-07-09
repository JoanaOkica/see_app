# Model Card — Document/Object Boundary & Quality Detector

_This model exists only to help a user **aim**. It does not read, describe, or
identify content. Its outputs are the `FrameMetrics` consumed by the on-device
Guidance Engine._

## Overview

| Field | Value |
|-------|-------|
| Purpose | Detect a document/object rectangle and estimate framing, skew, blur, and glare from a live camera frame, on-device |
| Inputs | Single camera frame (downscaled), on-device only; never transmitted |
| Outputs | `FrameMetrics` scalars (see `mobile/shared/contracts/frame-metrics.schema.json`) — **no** pixels, no text, no identity |
| Runs | Fully offline. iOS: Core ML + Vision. Android: TFLite / ML Kit |
| Not for | Reading text, describing scenes, recognizing faces, or navigation |

## Intended use

- Real-time (≥ ~15 fps target) guidance while the user moves the phone.
- Planar documents, cards, labels, and reasonably compact objects at arm's
  length to a few meters, in typical indoor/handheld conditions.

## Out-of-scope / non-goals

- **No face detection or recognition** (v1). Incidental faces are not analyzed.
- Not validated for outdoor navigation, moving subjects, or safety-critical use.
- Not a reading engine; downstream OCR/VLM quality is out of scope.

## Known limitations & failure modes

| Condition | Effect | Mitigation in-app |
|-----------|--------|-------------------|
| Very low light | Rectangle confidence drops; blur high | Guidance falls back to "point at target" / audible low-light hint |
| Low-contrast document on similar background | Missed/again unstable edges | Conservative capture won't fire; user hears continued framing cues |
| Extreme skew (> ~45°) | Skew estimate saturates | `rotateLevel` cue; capture gated |
| Glossy/laminated surfaces | Glare over-reported | `reduceGlare` cue; user tilts to break reflection |
| Non-rectangular objects | `edgeCoverage` unreliable | Framing uses fill/center fallbacks; capture stays conservative |
| Motion blur while walking | High blur + high motion | Steadiness gate prevents capture; never a false "good frame" |

## Fairness considerations

Because users are blind/low-vision and cannot correct for a biased detector by
looking, robustness across conditions is a **safety** property, not just
accuracy. The eval set (`ml/eval/`) is stratified to check the detector does not
systematically underperform on:

- **Skin tone / hands in frame** — hands commonly hold or frame documents; the
  detector must not degrade by hand skin tone (measured, not assumed).
- **Document types** — printed vs. handwritten, glossy vs. matte, colored paper.
- **Lighting** — warm/cool/mixed, backlit, dim.
- **Devices** — a range of sensor qualities, not just flagship phones.

Per-stratum precision/recall and false-"good-frame" rate are reported; a
regression in any stratum blocks release. See `ml/eval/README.md`.

## Metrics that matter most

- **False "good frame" rate** (the safety-critical one — threat model #6): a
  frame the model deems capturable that the downstream reader rejects. Tuned to
  be low even at the cost of more retries.
- Rectangle detection precision/recall; skew/blur/glare estimation error.
- On-device latency and battery/thermal budget.

## Ethical & privacy notes

- The model runs on-device; frames are never logged or transmitted for
  inference. Training data is sourced with consent and does not include users'
  captured documents.
- No biometric processing.

## Maintenance

- Re-evaluate on the stratified set before every model bump.
- Version the model alongside the app; document the change here.
