# Security Policy

Camera-Aiming Coach handles the camera pointed at whatever a blind or low-vision
user is trying to read — which skews toward sensitive material (prescriptions,
mail, IDs, bank/medical documents). We take security and privacy seriously.

## Reporting a vulnerability

- Email **`security@example.invalid`** (PGP key published on our site).
- Please do **not** open a public issue for security reports.
- We acknowledge reports within **1 business day** and work the issue per our
  [Incident Response Plan](docs/INCIDENT_RESPONSE_PLAN.md).

## Scope of particular interest

- Any path where a captured image could leave the device without explicit,
  per-use consent (data-flow invariants: [`docs/DATA_FLOW_DIAGRAM.md`](docs/DATA_FLOW_DIAGRAM.md) §3).
- EXIF/location metadata surviving a save/share/upload path.
- Image data reaching crash reports, logs, or analytics.
- A misleading "capturing"/"captured" confirmation on a bad frame (a blind user
  cannot visually verify — we treat this as a security issue, not just a bug).
- Accessibility failures on consent/permission screens that could lead a user to
  grant more access than intended.

## Our safeguards

See the [threat model](docs/SECURITY_THREAT_MODEL.md) for the full risk register
and where each control is enforced, and CI (`.github/workflows/`) for SAST,
dependency/SBOM scanning, secret scanning, and accessibility regression gates.
