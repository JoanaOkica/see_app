# Data Flow Diagram — Camera-Aiming Coach

This document traces every path a byte of image data can take, so the
privacy claims in [`PRIVACY_POLICY.md`](PRIVACY_POLICY.md) and
[`SECURITY_THREAT_MODEL.md`](SECURITY_THREAT_MODEL.md) are auditable.

## 1. Overview

```
                         ON-DEVICE (nothing leaves here during aiming)
 ┌───────────────────────────────────────────────────────────────────────────┐
 │                                                                             │
 │  ┌──────────┐    frames     ┌───────────────┐   FrameMetrics                │
 │  │  Camera  │──────────────▶│ Vision        │──────────────┐               │
 │  │ (sensor) │  (in memory)  │ pipeline      │              ▼               │
 │  └──────────┘               └───────────────┘      ┌───────────────┐        │
 │       │                                             │  Guidance     │        │
 │       │  IMU (motion)  ────────────────────────────▶│  Engine       │        │
 │       │                                             └──────┬────────┘        │
 │       │                                                    │ GuidanceCue     │
 │       │                                                    ▼                 │
 │       │                                          ┌───────────────────┐       │
 │       │                                          │ Speech + Haptic   │       │
 │       │                                          │ output            │       │
 │       │                                          └───────────────────┘       │
 │       │                                                                       │
 │       │  on CAPTURING                                                         │
 │       ▼                                                                       │
 │  ┌──────────────┐   strip EXIF/GPS   ┌──────────────────┐                    │
 │  │ Captured     │───────────────────▶│ In-memory frame  │                    │
 │  │ frame (raw)  │   (default)        │ (sanitized)      │                    │
 │  └──────────────┘                    └───────┬──────────┘                    │
 │                                              │                               │
 └──────────────────────────────────────────────┼───────────────────────────────┘
                                                │
                     user chooses (accessible, per-use confirmation)
             ┌──────────────────────┬───────────┴───────────┬─────────────────────┐
             ▼                      ▼                       ▼                     ▼
      ┌────────────┐        ┌──────────────┐        ┌───────────────┐     ┌────────────┐
      │ Discard    │        │ Save locally │        │ Share sheet → │     │ Cloud ZDR  │
      │ (default   │        │ (device      │        │ other reader  │     │ reader     │
      │ after      │        │  storage,    │        │ app           │     │ (OPT-IN    │
      │ handoff)   │        │  EXIF-clean) │        │ (EXIF-clean)  │     │  ONLY)     │
      └────────────┘        └──────────────┘        └───────────────┘     └─────┬──────┘
                                                                                │
                                                                    TRUST BOUNDARY: network
                                                                                │
                                                                          ┌─────▼──────┐
                                                                          │ Vendor     │
                                                                          │ (no        │
                                                                          │ retention, │
                                                                          │ no training)│
                                                                          └────────────┘
```

## 2. Path-by-path

### 2.1 Aiming (default, always)
- Camera frames and IMU data are consumed by the on-device Vision pipeline and
  Guidance Engine.
- **No frame is written to disk, and nothing is transmitted.**
- Only derived, non-reversible scalars (`FrameMetrics`) reach the engine — not
  the pixels.

### 2.2 Capture
- On the `CAPTURING` decision, one full-resolution frame is captured to memory.
- **EXIF geolocation and other location metadata are stripped by default**
  (`Capture/ExifSanitizer`).

### 2.3 Disposition (user chooses, per capture)
| Choice | Persisted? | Network? | Notes |
|--------|-----------|----------|-------|
| Discard (default) | No | No | In-memory frame released after handoff |
| Save locally | Yes, device storage | No | EXIF-stripped |
| Share to app | Depends on receiver | No (our side) | Receiver's policy applies; we disclose at handoff |
| Cloud ZDR reader | No (vendor ZDR) | **Yes, opt-in** | Only with explicit per-use confirmation |

### 2.4 Diagnostics (opt-in)
- Crash and usage diagnostics, if the user enables them, carry **no image data
  and no camera buffers** — verified by `SecurityTests` and SDK config audit
  (threat model #9).

## 3. Invariants (enforced & tested)

1. No network call originates from the aiming or capture code paths.
2. Any image written to storage or a network boundary passes through
   `ExifSanitizer` first.
3. The cloud path is unreachable unless `CLOUD_FALLBACK_ENABLED` **and** a
   per-use user confirmation are both true.
4. Diagnostics payloads are asserted to exclude image/pixel data.

These invariants are the subject of `mobile/*/…/security/` tests.
