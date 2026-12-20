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
- CI run `50640412023` completed successfully after the signed-update tests and README update.
- No production signing key or public-key pin is configured yet. No remote downloader or Android key-persistence integration is claimed.
- The 28-domain seed remains incomplete and requires ongoing review.
\n\n## 2026-12-20 — Update verifier hardening\n\n- Corrected payload size enforcement to measure UTF-8 bytes, not JavaScript character count.\n- Added strict canonical Base64 validation before Ed25519 signature verification.\n- Aligned update-domain validation with the browser-independent hostname matcher’s ASCII DNS-label rules.\n- Added regression tests for invalid Base64 and multi-byte UTF-8 payloads exceeding the byte cap.\n- CI verification for this hardening commit is pending; do not mark it green until Actions completes.\n\n\n## 2026-12-20 — Atomic activation reference adapter\n\n- Added `store.mjs`: single-record atomic replacement, fsync before/after rename, strict stored-state validation, expiry checks and monotonic version enforcement.\n- Added tests for first activation, rollback/duplicate rejection, expiry, corrupted-state fail-closed behavior and preservation of the prior active record on invalid candidates.\n- This is a Node reference adapter, not yet the Android production storage implementation. App-private/no-backup storage and resistance to rooted-device or full-device-image rollback remain host-platform responsibilities.\n- CI pending for this change.\n
## 2026-12-20 — Matcher input hardening

- Added strict bare-hostname list validation for bundled and caller-supplied allow/block lists.
- Invalid custom list entries now raise a clear error instead of being silently skipped.
- Added regression cases for IDN-to-ASCII normalization, ports, IPv6, invalid DNS labels, unsupported host forms and normalized duplicates.
- Atomic activation suite passed on commit `f8a83f6b` (run `50641311306`). Matcher implementation and expanded regression tests passed on commit `2e22b9a2` (run `50641411256`).
