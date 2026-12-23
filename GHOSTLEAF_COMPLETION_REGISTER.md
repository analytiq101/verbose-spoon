# GhostLeaf Completion Register

**Last updated:** 2026-12-23  
**Repository:** analytiq101/verbose-spoon  
**Branch:** ghostleaf/security-hardening-audit  
**Parent source checkpoint for this grouped batch:** f040a76b8d731b4dad194cd264aa568c8e029e16  
**Latest completed workflow:** Build #210 — run 51244345676 — success  
**Latest device-confirmed APK:** Build #206 — artifact GhostLeaf-Test-206, ID 17622418608

## Current status

- Browser launches and installs on the Motorola Edge 20 Fusion / Android 13 (user-confirmed on Build #206).
- Pull-to-refresh works (user-confirmed).
- Webpage-content long-press menu works (user-confirmed; this is not the tab long-press menu).
- YouTube's own “All” and “Any time” filter menus open and selections respond (user-confirmed on Build #206).
- Fullscreen orientation source fix is committed and Build #210 CI passed; physical orientation/transition-lag acceptance is still pending.
- The grouped source batch is included in the current branch commit. CI verification is pending; this commit is intended to trigger one comprehensive workflow.

## Verified checkpoints

### Build #206 — physical device and CI
- Workflow run: 51237919189.
- Artifact: GhostLeaf-Test-206, artifact ID 17622418608.
- User confirmed install/launch, pull-to-refresh, webpage-content long-press and YouTube filter menus on Android 13.
- CI passed build/sign-release jobs, UI contracts 87/87, Dart tests 84, request-filter runtime 34 cases, Gradle compilation, split-ABI APK creation and signing/checksum steps.
- Optional engine-check was skipped. The artifact is DEBUG-signed and is not a production release.

### Build #210 — fullscreen source checkpoint
- Workflow run: 51244345676.
- Commit: f040a76b8d731b4dad194cd264aa568c8e029e16.
- Build and sign-release jobs succeeded; optional engine-check was skipped.
- Artifact: GhostLeaf-Test-210, artifact ID 17626600333.
- This run predates the pending grouped remediation below. It does not verify the new password-vault, identity-lock, clear-data or awaited-exit changes.
- Fullscreen orientation/transition behaviour has not yet been tested on the phone.

## Grouped source batch included in the current commit

### Source and tests
1. tooling/generate-source.sh
   - Per-identity tab/history persistence locks and generation epochs.
   - Clear-data gate prevents new navigation while cleanup is active.
   - History and tab deletion is transactional; stale asynchronous writes are invalidated and serialized.
   - Lock/PIN configuration uses one atomic SQL row update; in-memory settings roll back on persistence failure.
   - PIN comparison, pepper/HMAC output and password-blob plaintext byte arrays are cleared in finally blocks.
   - Password vault input is obscured by default with explicit reveal; malformed data is not treated as empty; save/delete commits memory only after persistence succeeds.
   - App background/explicit Exit awaits tab persistence before returning success; an app-state generation guard prevents stale background completion from locking identities after resume.
   - Clear-data UI says GeckoView cleanup was requested and does not claim verified disk erasure.
   - Four Dart PasswordStore regression tests are generated.
2. tooling/verify-ui-contracts.py
   - Added source contracts for atomic lock state, buffer cleanup, password-vault integrity, clear-data serialization and awaited exit persistence.
3. GHOSTLEAF_SECURITY_AUDIT.md
   - Added GL-SEC-021 through GL-SEC-029 with remediation status and open review items.
4. GHOSTLEAF_DEVELOPMENT_LOG.md
   - Records this grouped batch, prior verified checkpoints and the next test gate.
5. GHOSTLEAF_DEVICE_TEST_CHECKLIST.md
   - Preserves Build #206 device confirmations and adds acceptance cases for the next grouped APK.

## Open findings and limitations

- GL-SEC-020: improved but still partial. GeckoView's clearDataForSessionContext() has no completion callback. The UI reports clear_requested; physical disk erasure and durable process-death retry are not proven.
- GL-SEC-026: policy review required for a session download already in final vault-import state when its identity locks.
- GL-SEC-027: pending Gecko wipe markers accumulate and are retried on each runtime start; safe retention policy remains open.
- GL-SEC-028: Quick Panic and Activity teardown can wait for download cleanup on the UI thread.
- GL-SEC-029: native identity/vault transaction, corruption, clear-data concurrency and process-death regression tests remain incomplete.
- GL-SEC-030: lifecycle generation guard is in source; CI and device acceptance are pending.
- DNS rebinding and Tor remote-DNS behaviour still need security review and device/network testing.
- Screenshot protection, app-lock, Home/Back/Exit, file picker, JavaScript prompts, UPI, Web Share, background audio, downloads/vault recovery and identity lifecycle still require phone acceptance where unchecked in the checklist.
- Production signing is not configured. Workflow artifacts use a debug signing fallback when no production keystore is supplied.
- Dependency provenance and lockfile/reproducibility review remain open.
- The user-requested independent LeafShield engine remains a separate project scope; GhostLeaf must keep its working browser integration and avoid third-party filter-list/extension dependencies.

## Workflow discipline

- Do not trigger individual diagnostic or one-fix workflows.
- Commit the complete source, tests, verifier and records as one grouped commit.
- Run one comprehensive workflow only after the grouped batch is ready.
- Do not mark a finding fixed until the relevant automated tests pass; require phone verification for device-dependent behaviour.
- Preserve the working YouTube filter, pull-to-refresh and webpage-content long-press behaviour.

## Next task

Build #211 is an intermediate run and predates the lifecycle-generation follow-up. Inspect the corrected follow-up workflow and its artifact, then use that APK for the new device-acceptance checklist. Keep unresolved items visible rather than calling GhostLeaf complete.
