# LeafShield NSFW changelog

## 1.0.0 — 2026-12-20

- Added an independently curated 28-domain seed.
- Added strict hostname normalization and exact/subdomain matching.
- Added explicit exceptions and structured evaluation results.
- Added Node.js regression tests for matching, malformed inputs and false-positive boundaries.
- No third-party filter-list text or remote feed is bundled.

## Unreleased

- Added Ed25519 signed update-envelope verification.
- Added expiry, list identity, domain schema and monotonic-version checks.
- Added regression coverage for tampering, rollback and malformed updates.
