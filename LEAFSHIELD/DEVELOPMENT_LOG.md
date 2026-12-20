# LeafShield development log

## 2026-12-20 — NSFW core v1.0 implementation

- Repository: `analytiq101/verbose-spoon`
- Branch: `leafshield/nsfw-v1`
- Initial implementation commit: `641b83ae338bc3f50e07052e639d7370dd44bd73`
- Added `LEAFSHIELD/nsfw/domains.json`: independently curated 28-domain seed.
- Added `index.mjs`: hostname normalization, exact/subdomain matching and explicit exceptions.
- Added regression tests for domain matching, malformed URLs and false-positive boundaries.
- Added a dedicated GitHub Actions workflow.
- CI run `50636876202` completed successfully. Syntax check and initial regression test step both passed.

## 2026-12-20 — Signed update verification

- Added `update.mjs`: Ed25519 signature verification over exact payload bytes, expiry validation, list identity validation, domain validation and monotonic semantic-version checks.
- Added tests for valid signatures, tampering, rollback, expiry, invalid domains and missing pinned keys.
- Corrected semantic-version validation after source inspection.
- The signed-update batch has not yet received a confirmed CI run. Do not mark it green until the updated workflow executes.
- No production signing key or public-key pin is configured yet. No remote downloader or Android key-persistence integration is claimed.
- The 28-domain seed remains incomplete and requires ongoing review.
