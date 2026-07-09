# Incident Response Plan — Camera-Aiming Coach

This plan is scoped to the app's actual risk surface. Because the app is
**on-device by default with no accounts and no image storage**, the most severe
incidents involve either (a) a defect that causes image data to leave the device
against policy, or (b) exposure via the optional cloud fallback. Physical-safety
and accessibility-failure incidents are also covered because of this app's user
base.

## 1. Severity levels

| Sev | Definition | Example |
|-----|------------|---------|
| **SEV-1** | Confirmed exposure of user-captured image data, or images transmitted without consent | Bug uploads frames during aiming; ZDR vendor found retaining images |
| **SEV-2** | Vulnerability that *could* expose image/PII, not yet exploited; or a silent-failure defect that could mislead a blind user | EXIF not stripped on a save path; false "capturing" on bad frames |
| **SEV-3** | Accessibility regression breaking core eyes-free use; degraded but non-exposing bug | Consent screen unlabeled; guidance speech fights VoiceOver |
| **SEV-4** | Minor issue, no data or safety impact | Cosmetic visual glitch |

## 2. Roles

- **Incident Commander (IC):** coordinates response, owns the timeline.
- **Security lead:** technical containment and root cause.
- **Accessibility lead:** required on any SEV-3 and any SEV involving consent/
  confirmation flows (a wrong spoken confirmation is a security issue here).
- **Legal/Privacy:** engaged immediately on SEV-1/SEV-2 for breach-notification
  obligations (GDPR 72-hour clock, CCPA, state laws).
- **Comms:** user-facing and, if required, regulator-facing messaging — must be
  screen-reader accessible.

## 3. Reporting intake

- Public disclosure: `security@example.invalid` (PGP key published).
- A `SECURITY.md` in the repo points here and sets expectations.
- Acknowledge external reports within **1 business day**.

## 4. Response workflow

1. **Detect & triage** — assign severity within 2 hours of confirmation.
2. **Contain** —
   - Disable the offending path via remote feature flag where possible (e.g.,
     force-disable cloud fallback).
   - For a client bug, prepare an expedited app-store release; publish an
     in-app, screen-reader-accessible advisory.
3. **Eradicate** — root-cause fix + regression test (add to `SecurityTests`).
4. **Recover** — verify the data-flow invariants
   ([`DATA_FLOW_DIAGRAM.md`](DATA_FLOW_DIAGRAM.md) §3) hold again.
5. **Notify** — Legal drives breach notification if personal/image data was
   exposed. Assume captured documents are highly sensitive (medical/financial/
   identity) and notify conservatively.
6. **Post-incident review** — blameless write-up within 5 business days:
   timeline, root cause, what detection missed, action items.

## 5. Specific playbooks

### 5.1 Image data left the device without consent (SEV-1)
- Kill switch the cloud fallback flag immediately.
- Identify affected version range and code path.
- If a ZDR vendor is involved, invoke the contractual incident clause; obtain
  written confirmation of deletion and non-training.
- Notify affected users where identifiable; otherwise publish a broad advisory.

### 5.2 Silent failure / misleading confirmation (SEV-2/3)
- Treat as safety-relevant: a blind user may have acted on a wrong confirmation.
- Fix, add a regression test to the Guidance Engine suite, and publish an
  advisory describing the affected behavior in plain language.

### 5.3 Accessibility regression on consent/permission (SEV-3)
- Roll back the screen if possible; block release until the a11y CI gate passes.
- Re-run manual VoiceOver + TalkBack verification before re-release.

## 6. Prevention (feeds back into the pipeline)

- Data-flow invariant tests (`security/`) run in CI on every PR.
- Dependency + SBOM scanning (`dependency-scan.yml`) and SAST (`sast.yml`).
- Accessibility regression gate (`accessibility-ci.yml`).
- Every SEV-1/2 review must add or strengthen an automated check.

## 7. Contacts (fill in before launch)

| Role | Contact |
|------|---------|
| Incident Commander | `ic@example.invalid` |
| Security | `security@example.invalid` |
| Accessibility | `a11y@example.invalid` |
| Legal/Privacy | `legal@example.invalid` |
