# Secrets — references only, never values

**No secret value is ever committed to this repository.** This directory holds
only *references* (resource names / paths) to secrets that live in a managed
secret store (e.g., cloud secret manager), injected at deploy time.

## Rules

- Commit reference identifiers only, e.g.
  `projects/example/secrets/ocr-api-key/versions/latest` — never the key.
- Application code reads a `*_SECRET_REF` env var (see `.env.example`) and
  resolves the actual value at runtime from the secret store.
- `.gitignore` blocks `*.value` / `*.secret` files as a backstop.
- Rotation is handled in the secret store; the reference is stable, the value
  rotates behind it.
- CI secret-scanning (`dependency-scan.yml` / `sast.yml`) fails the build if a
  literal-looking credential is detected in a diff.

## Example (reference file, safe to commit)

```
# ocr-api-key.ref
store: gcp-secret-manager
name:  projects/example/secrets/ocr-api-key
version: latest
```
