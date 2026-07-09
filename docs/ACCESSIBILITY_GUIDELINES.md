# Accessibility Guidelines — Camera-Aiming Coach

Accessibility is not a feature of this app; it **is** the app. These guidelines
are normative: a change that violates them should not ship. The core rule:

> **Audio and haptics are the primary interface. The visual UI must never be
> required to operate any core function.**

## 1. Hard gates (CI-enforced)

- Every consent, permission, and settings screen is tested with **VoiceOver
  (iOS)** and **TalkBack (Android)** before merge — see
  [`accessibility-ci.yml`](../.github/workflows/accessibility-ci.yml).
- No control without a meaningful accessibility label.
- No information conveyed by color, position, or a visual-only cue alone.
- The app is fully operable one-handed and eyes-free.

## 2. Spoken guidance

- **Coexist with the screen reader, don't fight it.** Guidance speech is routed
  so it ducks or interleaves with VoiceOver/TalkBack rather than talking over
  it. On iOS, post guidance through an audio session configured with
  `.duckOthers` / use `UIAccessibility` announcements where appropriate; on
  Android, request transient audio focus and respect TalkBack.
- **Respect the user's speech rate and language.** Do not hardcode a rate;
  read the system/screen-reader setting.
- **Terse, consistent verbs.** Use a fixed vocabulary: `left`, `right`, `up`,
  `down`, `tilt down`, `tilt up`, `closer`, `farther`, `hold steady`,
  `capturing`, `captured`. Consistency lets expert users react instantly.
- **One cue at a time.** Never queue a backlog of stale directions; the newest
  correct instruction supersedes the old one (the Guidance Engine enforces this).

## 3. Haptics

- Haptics must convey state **independently of audio**, for use with sound off,
  in a noisy room, or by deaf-blind users.
- Suggested mapping (tunable in Settings):
  - light tick — a directional correction is active
  - rising pattern — getting closer to good framing
  - steady pulse — "hold steady"
  - single strong confirmation — "captured"
  - distinct error buzz — `ERROR` state
- Never rely on haptics alone either; audio and haptics are redundant channels.

## 4. Earcons (non-speech audio)

- Short, distinct earcons for state transitions (found target, stabilizing,
  capture, error) let expert users skip listening to full words.
- Earcons are additive; the spoken cue always remains available.

## 5. Consent & permission screens

- Written in plain language, front-loading the consequence ("This lets the app
  use your camera to help you aim. Pictures stay on your phone.").
- The default focus order reads purpose → what happens to data → the choice.
- **Never** treat a screen reader's "swipe past / tap through" as informed
  consent (threat model #5). The affirmative action must be an explicit,
  clearly-labeled control.
- Provide an audible confirmation of the resulting state ("Camera access on.").

## 6. Error & degraded states (never silent — threat model #13)

- Every failure (permission denied/revoked, camera unavailable, pipeline stall,
  low light) produces an audible + haptic signal and a spoken recovery hint.
- A watchdog announces if the vision pipeline stops producing frames.

## 7. Visual UI (secondary, but still accessible)

- Even though secondary, the visual layer must meet WCAG 2.2 AA: contrast ≥
  4.5:1 for text, large tap targets (≥ 44×44 pt iOS / 48×48 dp Android), Dynamic
  Type / font scaling support, and no essential info lost at 200% text size.
- Respect Reduce Motion and high-contrast settings.

## 8. Testing expectations

- **Automated:** XCUITest (iOS) and Espresso/UI Automator (Android) accessibility
  assertions run in CI (labels present, focus order, no unlabeled controls).
- **Manual, pre-release:** a blind or low-vision tester completes the core task
  (open → aim → capture → hand off) with VoiceOver and TalkBack, no sighted help.
- **Regression:** the a11y CI job fails the build on any unlabeled interactive
  element on consent/permission/settings screens.

## 9. Definition of done for any UI change

- [ ] Works fully eyes-free with the screen reader on.
- [ ] All interactive elements labeled; focus order verified.
- [ ] State conveyed via **both** audio and haptics.
- [ ] No new failure mode is silent.
- [ ] Screen-reader test added/updated and passing in CI.
