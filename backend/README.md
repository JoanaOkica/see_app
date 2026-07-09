# Backend — OPTIONAL, minimal, off by default

**The core app needs no backend.** Aiming, capture, and local handoff are fully
on-device with no account. This directory exists only for the *optional,
opt-in* cloud reading fallback (build order step 4), and it should stay as small
as possible.

## When this exists at all

Only if a user explicitly enables a cloud-based downstream reader **and** the
required zero-data-retention (ZDR) vendor agreements are in place
(threat model #2). It is compiled out / disabled unless
`CLOUD_FALLBACK_ENABLED=true` (see `.env.example`).

## Hard requirements if enabled

- **Zero data retention.** The chosen OCR/VLM vendor must contractually not
  retain or train on submitted images. The vendor is disclosed in the privacy
  policy before the user can opt in.
- **Stateless pass-through.** The API does not store images. It forwards a
  single, already-EXIF-stripped frame to the ZDR vendor and returns text.
- **No image in logs.** Request/response logging must exclude image bytes
  (threat model #9).
- **Untrusted output.** Any text returned from a VLM is treated as untrusted and
  never executed or interpreted as a command (threat model #8).
- **Minimal auth.** No user accounts in v1; if abuse controls are needed, use
  anonymous, rotating tokens — never PII-linked identity.

## Layout

```
backend/
  api/          # stateless handoff endpoint (only if enabled)
  auth/         # anonymous abuse-control tokens (no PII)
  infra/
    terraform/  # infra as code
    secrets/    # references only — NEVER committed values
```

See `infra/secrets/README.md` for how secrets are referenced, never stored.
