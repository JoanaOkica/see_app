# Accessibility Statement

_Last updated: 2026-07-08._

Camera-Aiming Coach is an app **for** blind and low-vision people, so its own
accessibility is a core requirement, not an afterthought. An inaccessible
accessibility app is a defect, not a cosmetic issue.

## Our commitment

- Audio and haptic feedback are the **primary** interface; the app is fully
  operable eyes-free with VoiceOver (iOS) and TalkBack (Android).
- We target conformance with **WCAG 2.2 Level AA** (as applied to mobile) and
  the platform accessibility guidelines (Apple HIG Accessibility, Android
  Accessibility). We work toward alignment with the **EN 301 549** standard
  referenced by the EU Accessibility Act.
- Every consent, permission, and settings screen is tested with VoiceOver **and**
  TalkBack before release, and screen-reader regression tests run in CI
  (see [`../docs/ACCESSIBILITY_GUIDELINES.md`](../docs/ACCESSIBILITY_GUIDELINES.md)).

## What this means in practice

- All controls have meaningful labels; reading order is logical.
- No information is conveyed by color, position, or a visual-only cue alone.
- Guidance speech respects your screen reader's speech rate and coexists with it.
- Every error or failure produces an audible and haptic signal — never a silent
  failure.
- Text supports Dynamic Type / font scaling; visual UI meets AA contrast.

## Known limitations

- v1 does not read or describe content; it only helps you aim and capture.
- Detector performance can degrade in very low light or very low contrast; the
  app stays conservative and keeps guiding rather than confirming a bad capture.

## Feedback

If you encounter an accessibility barrier, please tell us — we prioritize these
reports. Contact `a11y@example.invalid`. Include your device, OS version, and
screen reader if you can. We aim to acknowledge accessibility reports within one
business day.
