# Security & Privacy Threat Model — Camera-Aiming Coach

*This is a structured product-risk read, not legal advice. Pair it with a
qualified accessibility/privacy attorney before launch.*

## 1. Why this app's liability profile is unusual

Two facts make Camera-Aiming Coach riskier than a typical consumer camera app:

1. **The camera is pointed at exactly the sensitive stuff.** By design, users
   aim at material they cannot read themselves: prescriptions, mail, ID cards,
   bank statements, medical forms. A generic "we collect usage data" posture is
   insufficient.
2. **The user cannot visually verify what the app just did.** A sighted user who
   mis-taps "share" sees the mistake. A blind user relies entirely on the app's
   spoken confirmation being *accurate*. This raises the bar on every consent
   and confirmation flow, and makes a wrong spoken confirmation a security
   event, not just a UX bug.

## 2. Assets

- **A1 — Live camera buffers** during aiming (in memory, never persisted).
- **A2 — The captured frame** (in memory; possibly sensitive document).
- **A3 — User's spoken/haptic trust** — the integrity of confirmations.
- **A4 — Device location / EXIF metadata.**
- **A5 — Any opt-in cloud credentials / config.**

## 3. Trust boundaries

```
[ camera sensor ] → (on-device vision) → (guidance engine) → (speech/haptics)
                                             │
                                    [ TRUST BOUNDARY: capture ]
                                             │
                                   in-memory frame (A2)
                                             │
                          ┌──────────────────┴───────────────────┐
                 [ TRUST BOUNDARY: share sheet ]      [ TRUST BOUNDARY: network ]
                          │                                       │
                 third-party reader app                 opt-in ZDR cloud vendor
                 (out of our control)                   (contractual controls)
```

Everything left of "capture" stays on-device. Crossing either boundary requires
explicit, accessible, per-use consent.

## 4. Risk register

| # | Risk | Impact | Mitigation | Where enforced |
|---|------|--------|-----------|----------------|
| 1 | **Sensitive image capture** — frames may contain financial/medical/identity docs | High | On-device-only by default; never upload without explicit per-action consent; auto-discard captured frame after handoff unless user opts to save | `Capture/`, `PRIVACY_POLICY.md` |
| 2 | **Cloud OCR/VLM retention** — vendors may log/retain/train on images | High | Use zero-data-retention (ZDR) API tiers only; contractually forbid training use; disclose vendor in privacy policy; cloud fallback strictly opt-in | `backend/`, `.env.example` |
| 3 | **EXIF/location leakage** — images carry GPS revealing home/work | Medium | Strip EXIF geolocation before any storage/transmission, by default | `Capture/ExifSanitizer`, `SecurityTests` |
| 4 | **Biometric/face data** — incidental faces captured | Medium | No face detection/recognition in v1; if added, treat as biometric data under BIPA/GDPR (explicit consent, no sharing) | Product scope |
| 5 | **Inaccessible consent screens** — if the permission UI isn't screen-reader usable, users grant broad access just to get past it | High (unique) | Every consent screen passes VoiceOver **and** TalkBack before release; never treat "tap through" as informed consent | `Consent/`, `accessibility-ci.yml` |
| 6 | **Misleading confidence** — "capturing" on a bad frame → bad downstream data | Medium-High | Conservative multi-frame confidence gates; audible "capture uncertain, try again" instead of false positive | `GuidanceEngine`, unit tests |
| 7 | **Supply-chain / dependency risk** — malicious or vulnerable ML/audio libs | Medium | SBOM generation, automated dependency scan in CI, pinned versions, license review | `dependency-scan.yml` |
| 8 | **Adversarial/malformed images** — crafted input crashes pipeline or, in cloud mode, prompt-injects a VLM | Low-Medium | Validate/normalize frame before handoff; treat any VLM output as untrusted text, never auto-executed | `Capture/`, `backend/api/` |
| 9 | **Crash reports leak image content** — analytics/crash SDKs grab screenshots or in-memory buffers | Medium | Configure crash reporting to exclude camera buffers/PII; audit SDK defaults | `.env.example`, `SecurityTests` |
| 10 | **Account/auth risk** — future sync accounts become an entry point to stored captures | Medium | No accounts in v1; if added: MFA, encryption at rest, no plaintext capture tied to identity | Product scope |
| 11 | **Regulatory exposure** — GDPR, CCPA/CPRA, ADA Title III, EU Accessibility Act | Medium-High | Data minimization by design; screen-reader-accessible, plain-language privacy policy; legal review before EU/US launch | `docs/`, `legal/` |
| 12 | **Physical-safety liability** — users distracted by aiming feedback in public | Low-Medium | In-app + store-listing disclaimer: not a mobility/navigation aid; don't use while crossing streets | `legal/DISCLAIMER.md` |
| 13 | **Silent failure / no fallback** — crash/hang mid-capture with no audio cue | Medium | Every failure state produces an audible signal; watchdog timer on the vision pipeline | `GuidanceEngine` ERROR state, watchdog |
| 14 | **Third-party downstream handoff** — receiving app's data practices are outside our control | Medium | Disclose clearly at point of handoff; pass no more than necessary (e.g., no location) | `Capture/Handoff`, `PRIVACY_POLICY.md` |

## 5. Data-flow principle

**Default posture: on-device in, on-device out.** A captured frame leaves the
device only if (a) the user explicitly chose a cloud-based downstream feature,
and (b) that choice was confirmed through an accessible, unambiguous prompt —
never a buried settings toggle. See [`DATA_FLOW_DIAGRAM.md`](DATA_FLOW_DIAGRAM.md).

## 6. Regulatory notes (non-exhaustive — get legal review)

- **ADA Title III / EU Accessibility Act (in force 2025):** the app's *own*
  interface must meet accessibility standards. An inaccessible accessibility app
  is both ironic and a real liability.
- **GDPR / CCPA:** minimize collection; any stored image/usage data needs a
  lawful basis, retention limit, and deletion path.
- **BIPA (Illinois) & similar:** avoid face-matching unless prepared for its
  consent/storage requirements.
- **COPPA:** if minors could reasonably use it, avoid account/data collection
  that triggers COPPA, or age-gate.

## 7. Pre-launch security & accessibility checklist

- [ ] Threat model reviewed and signed off (this document)
- [ ] All consent/permission screens tested with VoiceOver **and** TalkBack
- [ ] EXIF stripped from any stored/shared image by default (test: `SecurityTests`)
- [ ] No image data in crash reports/analytics — verified by SDK config audit
- [ ] Cloud fallback (if any) uses ZDR-tier API and is opt-in per use
- [ ] SBOM generated; dependency scan passing in CI
- [ ] Confidence thresholds tuned to avoid false "capture good" signals
- [ ] Disclaimer language reviewed by counsel (not a navigation/safety device)
- [ ] Privacy policy is itself screen-reader accessible and in plain language
- [ ] Incident response plan exists for exposure of sensitive user-captured docs
      ([`INCIDENT_RESPONSE_PLAN.md`](INCIDENT_RESPONSE_PLAN.md))
