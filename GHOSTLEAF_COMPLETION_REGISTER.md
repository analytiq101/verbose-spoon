# GhostLeaf Completion Register

**Last reviewed:** 2026-12-23  
**Repository:** `analytiq101/verbose-spoon`  
**Protected baseline:** `ghostleaf/security-hardening-audit`  
**Baseline commit:** `a1a420521bf479b80e62509a799f2999a081125e`  
**Baseline workflow:** Build #162 — [run 50560720919](https://github.com/analytiq101/verbose-spoon/actions/runs/50560720919)  
**Completion work branch:** `ghostleaf/completion-hardening-20261220`

## Non-negotiable decisions

- Do not reintroduce bundled uBlock Origin (uBO); the user-directed build removes it. Keep GhostLeaf-owned filtering separate and do not add third-party filter text or extensions without explicit approval.
- Preserve the working GeckoView ChoicePrompt MENU/MULTIPLE path used by YouTube's “All” and “Any time” filters.
- Preserve pull-to-refresh and its nested-scroll guard, webpage long-press actions, Exit/Home/Back lifecycle, and screenshot protection unless a reproducible test demonstrates a regression.
- Do not merge, reset, or delete `main` or the GhostLeaf branch as routine cleanup. They have diverged and contain different project layouts.
- Do not call the browser production-ready or fully secure based only on CI.

## Verified checkpoint

Build #162 (run `50560720919`) completed successfully on `ghostleaf/security-hardening-audit`, commit `a1a420521bf479b80e62509a799f2999a081125e`.

The build job passed:
- Android scaffold generation and Gradle dependency cache setup.
- GhostLeaf source generation and Android configuration.
- Pinned uBO packaging, GeckoView registration and dashboard integration.
- Probe/Rules integration and master switch.
- Generated tracker-rule and request-filter runtime tests.
- Pull-to-refresh nested-scroll regression guard.
- Flutter analysis, UI integration contracts and Dart tests.
- Native Kotlin security-policy tests.
- Split-ABI release APK compilation.

The sign-release job completed and produced the Build #162 artifact. The workflow's signing script explicitly uses Flutter's DEBUG signature when `KEYSTORE_BASE64` is absent. Therefore the successful signing job alone does **not** prove a production signature. The artifact must be treated as a test build unless the release keystore and certificate pin were configured and verified.

Artifact: `GhostLeaf-Test-162`, ID `17339665134`, archive SHA-256 `0dda04f16fe4c7686008a4fc5e2f0d6091f4b5de4b41bda06ecee979e6d74478`.

## Completion status

Status meanings:
- **Implemented / CI passed:** source and automated checks are present; real-device behaviour may still be unverified.
- **Device pending:** requires the target Android phone and cannot be truthfully closed by CI.
- **Open:** implementation, evidence, or release configuration is still missing.

| Area | Current status | Completion evidence still required |
|---|---|---|
| YouTube filter menus (MENU/MULTIPLE) | Implemented; protected from unrelated edits | Re-test “All” and “Any time” on the target phone |
| Pull-to-refresh / nested scrolling | Implemented; CI regression guard passed | Phone test on normal and nested-scroll pages |
| Webpage long-press menu | Implemented; static contracts exist | Test plain text, links, images and media on phone |
| Exit / Home / Back | Implemented; static contracts exist | Phone lifecycle acceptance |
| Screenshot protection | Implemented; ON by default and authenticated opt-out | Verify capture blocking and biometric/PIN gate on phone |
| Home, navigation, bookmarks and tabs | Implemented; source contracts exist | Test real taps and persistence |
| Identity separation / lock | Implemented with key-cache and teardown hardening | Concurrent-operation, process-death, unlock and data-isolation tests |
| uBO packaging / dashboard | Implemented; CI passed | Verify installation, updates, private identity behaviour and dashboard on phone |
| GhostLeaf request rules / Probe → Rules | Implemented; runtime and CI checks passed | False-positive, identity-isolation and live-tab refresh acceptance |
| Vault integrity | Fail-closed and atomic-write remediation recorded | Corruption, tamper, interrupted-write and recovery tests |
| Downloads | Size limits, stream cancellation, socket pinning and cleanup implemented | Slow-stream, cancellation race, identity lock and plaintext cleanup tests |
| DNS/private-network guard | Partial mitigation; DNS checks and runtime tests exist | Gecko socket/resolver rebinding proof and Tor remote-DNS device tests |
| JavaScript dialogs / file upload | Implemented; CI passed | File URI, cancel, multiple-file and page-prompt phone tests |
| Fullscreen / PiP | Implemented; CI passed | Phone video, orientation, lifecycle, identity and screenshot tests |
| HTTP opt-in | Implemented, default OFF; CI passed | Normal/private/Tor/Banking-only and local-IP phone tests |
| Web Share API | Implemented; CI passed | Share success, cancellation and chooser failure tests |
| Background audio | Foreground media service implemented; CI passed | Home/screen-off, controls, focus and identity teardown phone tests |
| Automated UI behaviour | Static contracts plus three new BookmarksScreen widget tests (empty state, open-result navigation, delete-and-refresh) added; test execution pending | Expand coverage to Home/Search/Tabs/More and execute the new tests in CI |
| Dependency reproducibility | GeckoView pinned to Build #171's resolved `162.0.20261214154921`; CI guard added; Pub lockfile captured but not committed; transitive verification open | Verify the exact pin in the next build, commit/enforce `pubspec.lock`, and add reviewed Gradle verification metadata for transitive artifacts |
| Production signing | Not verified as production | User-controlled release keystore, protected secrets, certificate SHA-256 repository variable and verified signed APK |
| Branch reconciliation | Open; deliberately isolated | Explicit reviewed migration plan; preserve GhostLeaf and LeafShield history |

## Security work still open

1. **GL-SEC-006 — DNS rebinding on normal Gecko browsing (high):** the WebExtension DNS guard checks resolved addresses but does not prove that Gecko's eventual socket uses the same checked address. Do not mark fixed until resolver/cache/rebinding behaviour and Tor remote DNS are tested on the target GeckoView build.
2. **GL-SEC-003 / identity lifecycle:** key-cache hardening is implemented and CI-tested; concurrent lock/unlock, process death and persist-then-evict crash recovery still need runtime evidence.
3. **GL-SEC-004 / vault:** fail-closed and atomic replacement protections are implemented; corruption, tamper and crash-injection tests remain.
4. **GL-SEC-005 / GL-SEC-007 / GL-SEC-008 / GL-SEC-009 / GL-SEC-012:** download limits, cancellation, cleanup and direct-download socket pinning have implementation and automated contracts; real device race/cleanup/TLS tests remain.
5. **uBO trust boundary:** verify extension installation, dashboard access, filter-list updates, private/temporary identity behaviour and extension listener ordering with GhostLeaf DNS policy.
6. **GL-SEC-010 — supply chain:** Gradle 9.9.4 distribution checksum is pinned; setup-gradle v6.5.0 is pinned; GeckoView is now fixed at the exact Build #171 resolution `162.0.20261214154921` with a CI assertion. Still open: commit/enforce the captured Pub lockfile, add reviewed Gradle dependency verification metadata for transitive artifacts, and verify Android Gradle/Maven plugin provenance.
7. **Release signing:** confirm production keystore use and certificate pinning. Never treat a DEBUG-signed test APK as a release.

## Current completion-branch change

- Added three Flutter widget tests for the real BookmarksScreen using a mocked native MethodChannel: identity-scoped empty state, returning the selected bookmark URL, and deleting a bookmark then reloading the list.
- The test source is emitted by the single-file generator so future builds retain the tests.
- These tests have **not yet run**. GitHub did not report a workflow run for the API-created commit; do not treat the new tests as passing until the workflow is run manually or an Actions run is observed.

## Execution order

### Gate A — Preserve and document
- Keep Build #162 as the immutable baseline.
- Work on the completion branch created from that exact commit.
- Record every code change, test result, failure and artifact in the development log.
- Do not rewrite already-working YouTube, refresh, webpage long-press, Exit/Back or screenshot code without a reproducible failure.

### Gate B — Close code-review and automated-test gaps
- Inspect each open security item against current generated source and workflow.
- Add targeted tests before changing security-sensitive behaviour.
- Investigate DNS/socket binding support in the exact GeckoView release; do not add a preflight-only DNS lookup and call rebinding solved.
- Add real widget tests for user-visible browser flows.
- Make dependency resolution reproducible without guessing a GeckoView version.
- Preserve uBO and test its runtime integration.

### Gate C — Device acceptance
- Run every item in `GHOSTLEAF_DEVICE_TEST_CHECKLIST.md` on the target Android 13 device.
- Record exact build, test date, steps, expected/actual result and pass/fail.
- CI cannot complete this gate on the user's behalf.

### Gate D — Production release
- Configure a user-controlled release keystore and protect its credentials as GitHub environment secrets.
- Set `RELEASE_CERT_SHA256` to the expected certificate digest.
- Verify every ABI APK with apksigner and verify checksums.
- Produce a tagged release only after device acceptance and security gates pass.

### Gate E — Repository reconciliation
- Review the 355-ahead / 9-behind divergence separately.
- Keep LeafShield/main untouched until a safe, tested integration strategy is agreed.
- Do not force-push, reset, or merge divergent histories blindly.

## What cannot be completed remotely

The assistant can inspect and edit repository source, add tests, run GitHub Actions when permissions allow, and prepare release configuration. It cannot physically operate the user's Android phone, verify real-world device behaviour, or create the user's private production keystore. Those gates require the user's device and credentials.

## Definition of complete

GhostLeaf is complete only when:
- all required browser workflows pass on the target phone;
- security findings are either fixed and evidenced or explicitly accepted with documented residual risk;
- automated tests cover key browser actions and security boundaries;
- dependency versions and provenance are reproducible;
- the production APK is signed with the user's release key and its certificate pin is verified;
- the completion register and development log match the final source commit and artifact.


## 2026-12-20 — Latest hardening checkpoint (pending CI)

- Branch: `ghostleaf/security-hardening-audit`
- Base verified build: #171, run `50570466164`, commit `70923c4cbc39d01298eca37ef8f4741d88bcbc48`.
- Change batch: pinned the three generated GeckoView dependency templates to the exact version resolved by Build #171 (`162.0.20261214154921`); added a workflow guard requiring exactly one matching dependency and rejecting `162.+`; updated the security audit and completion register.
- uBlock Origin 1.77.4, YouTube ChoicePrompt, pull-to-refresh, webpage long-press, Exit/Back and screenshot-protection source were not intentionally changed.
- CI for the pinning batch is pending. Do not mark this checkpoint green until its build and tests pass.


## 2026-12-20 — LeafShield NSFW implementation started

- Audit paused by user instruction; work switched to implementation.
- Added a GhostLeaf-owned `adult_content` category with a curated initial seed of 28 domains. No third-party filter text, list download, mirror or external feed is included.
- Category is identity-scoped, follows the existing default-enabled filter-category policy, and is exposed as `Adult websites` in the Security Centre.
- Native top-level navigation and the built-in WebExtension request filter receive the adult-domain rules. Matching is exact-domain and subdomain-aware, not substring-based.
- Added regression tests for adult-domain matching and navigation blocking; workflow registry validation updated for the fifth category.
- Scope limitation: curated seed only; not a comprehensive or independently verified adult-domain catalogue. CI verification is pending.


## 2026-12-20 — Build #186 verified; LeafShield source split

- Build #186 completed successfully: generated request-filter runtime, Dart analysis, UI integration contracts, Dart tests, native Kotlin tests, split-ABI APK build and artifact uploads all passed.
- APK artifact: `pre-sign-apks` (artifact ID `17370845207`); dependency audit artifact ID `17370560420`; debug-symbols artifact ID `17369968907`.
- Extracted the 28-domain first-party NSFW seed into `leafshield/nsfw-domains.txt` as the single source of truth. `tooling/generate-source.sh` validates domain syntax, uniqueness and minimum size before injecting it into the GhostLeaf filter registry.
- Added per-tab runtime tests for adult-site category enabled/disabled behavior and native unit tests proving download-offer URLs expose only scheme and host (no path, query or fragment).
- Added CI source-contract checks for session-cap eviction, media/PiP teardown, identity lock cleanup and download URL redaction.
- Device acceptance has not yet been performed; APK build success is not a substitute for on-device verification.


## 2026-12-20 — Download cleanup hardening batch

- Native Gecko download jobs now expose a completion latch. `dropAll()` cancels offers and active streams, waits up to five seconds for worker cleanup, and returns failure if any worker does not finish.
- Quick Panic and Erase Everything now cancel Dart-managed downloads before invoking native identity destruction. Native destructive operations fail closed with `DOWNLOAD_CLEANUP_TIMEOUT` if active Gecko download cleanup does not complete.
- App-exit cleanup records a timeout event rather than silently assuming all temporary files were removed.
- Added CI source-contract checks for the cleanup barrier and the required UI call ordering. Build #187 is verifying this batch; device testing remains pending.


## 2026-12-20 — Build #187/#188 verified; Probe hardening started

- Build #187 passed: LeafShield source-of-truth extraction, NSFW category per-tab runtime tests, download URL redaction unit tests, Dart/native tests and split-ABI APK build. Signed test artifact: `GhostLeaf-Test-187`.
- Build #188 passed: native download cleanup latch, five-second completion barrier, fail-closed Quick Panic/Erase Everything timeout handling, and cancellation-before-destruction ordering. Signed test artifact: `GhostLeaf-Test-188` (artifact ID `17370049250`).
- Probe implementation batch now starts from already-collected findings: remove plaintext `ghostleaf_learning` SharedPreferences evidence; use per-origin request-type evidence; require an unlocked, existing, non-temporary identity; clear ephemeral evidence on lock and filter config on identity deletion; make auto-promotion reversible; suppress re-promotion after explicit allow/block and refresh the rules UI.
- Added pure Kotlin confidence tests for mixed evidence, shared CDNs, suspicious tracker signals and distinct-origin beacon evidence. Build #189 will verify this batch; device testing remains pending.


## 2026-12-20 — Probe CI contract correction

- Build #189 stopped at the static source-contract step before Dart/native tests. The check looked for TabManager's Probe implementation in `Browser.kt`; it is generated in `Tabs.kt`. This was a CI path assertion error, not a compiler or runtime test failure.
- Corrected the workflow to inspect `Tabs.kt` for per-origin evidence, identity/unlock gating and deletion cleanup. Build #190 will re-run the full verification.


## 2026-12-20 — Probe request-pattern patch alignment

- Build #190 passed the corrected native source-contract check, then stopped in `tooling/patch-probe-request-evidence.py`: its legacy persistence anchor expected flat `origins`/`types` fields, while the new Probe implementation stores per-origin evidence.
- Updated the patch script to persist bounded `pathPatterns`, `queryKeys` and `requestCount` alongside the new `evidenceByOrigin` structure. Full URLs and query values remain excluded; only sanitized path patterns and query-key names are recorded.
- Build #191 will verify the integrated request-pattern UI and Probe tests. #190 did not reach Dart/native tests or APK build.


## 2026-12-20 — Probe candidate API and dismissal follow-up

- Build #191 reached Dart analysis and stopped on a new `strict_raw_type` warning caused by an untyped `Map` conversion in `settings_store.dart`; corrected it to `List<Map<String, Object?>>`.
- Updated `apply-probe-rules-integration.py` so the Probe candidate API reads the new in-memory `learningEvidence` map, derives origin/type summaries per origin, and returns no candidates for locked or temporary identities. It no longer references removed plaintext `learningPrefs`.
- Updated manual custom-rule removal and upsert paths to add/remove `dismissedLearned`, preventing an explicitly removed Probe rule from being re-promoted and allowing intentional re-enable.
- Build #192 will verify these changes and the bounded path-pattern/query-key evidence UI. #191 did not reach native tests or APK build.


## 2026-12-20 — Probe verification ordering correction

- Build #192 stopped at the early LeafShield/native contract step because it checked for `learningEvidence.entries`, `pathPatterns` and `queryKeys` before the later Probe integration scripts generate those fields.
- Moved the candidate-API/request-pattern assertions to a dedicated step immediately after `patch-probe-request-evidence.py`. The early step continues to check the generator-owned identity gating, memory-only field and dismissal tests.
- Build #193 will rerun the integrated Probe pipeline. #192 did not reach Dart/native tests or APK build.


## 2026-12-20 — Build #194 checkpoint and grouped hardening batch prepared

- Build #194 passed on `ghostleaf/security-hardening-audit`, commit `07059c01e6a4f875a7adba19b0d16622c57bb53c`, run [50678568088](https://github.com/analytiq101/verbose-spoon/actions/runs/50678568088).
- Artifact: `GhostLeaf-Test-194`, ID `17387363202`. Treat as a test APK; a successful signing job does not prove use of the user's production keystore.
- Grouped code-review findings: origin-redacted Fast downloads could fetch the wrong resource and were not identity-bound; the webpage image DownloadManager action bypassed the encrypted vault; identity lock/unlock could race asynchronous key eviction; pull-to-refresh did not explicitly cancel a multi-touch pinch gesture.
- The grouped patch removes the unsafe download paths, serializes identity lock completion, and adds the multi-touch gesture guard. One final CI run is required before this batch is considered verified.


## 2026-12-21 — Final grouped concurrency hardening batch prepared

- Verified Builds #195 and #196: both build/test/sign-release workflows completed successfully, including Dart analysis/tests, UI contracts, native Kotlin tests, split-ABI APK compilation and artifact uploads. #196 was a documentation-only duplicate of #195's application source.
- Both APKs are DEBUG-signed test artifacts because no production keystore was configured; neither is a production release. Optional engine-check was skipped.
- Added confirmed findings GL-SEC-015 (unsynchronized lock configuration) and GL-SEC-016 (concurrent PIN lockout counter race) to the security audit.
- Batch remediation serializes setLock() and verifyPin() on the IdentityManager monitor, rejects PIN verification during pending key eviction, and adds generated-source regression contracts.
- Corrected the physical-device checklist to Build #194 / GhostLeaf-Test-194 and added PIN lockout acceptance.
- No additional confirmed source defects were found in the reviewed DNS/SSRF, vault, download cleanup, WebExtension message and UI action paths. Device/runtime, process-death, DNS-rebinding, supply-chain and production-signing evidence remains outstanding.
- No workflow was run for an individual fix. One final grouped workflow remains pending after this batch is committed.


## 2026-12-21 — Grouped filtering-startup and HTTP bridge correction (pending final CI)

- Latest preceding automated checkpoint: Build #197, run [50682016521](https://github.com/analytiq101/verbose-spoon/actions/runs/50682016521), commit `6a679f6905c15bd189d076d3d980d3a1bc92fe6c`; build and sign-release jobs passed. Artifact `GhostLeaf-Test-197`, ID `17388891848`, is a DEBUG-signed test artifact because no production keystore was configured; it is not a production release. The optional scheduled engine-check job was skipped.
- New source finding GL-SEC-017: asynchronous built-in filter installation was not awaited by native boot. Boot could report ready before the GhostLeaf request-filter listener was active, and installation failure did not stop browsing.
- Grouped remediation: native boot now waits for built-in extension installation, coalesces concurrent boot requests, propagates installation failure, and permits a later retry. The content-script manifest now matches both HTTP and HTTPS pages so optional HTTP mode receives the page bridge and gesture integration.
- Added generated-source regression contracts for the startup barrier and dual-scheme content-script match.
- No individual-fix workflow was started. One grouped final workflow is required after this batch is committed. Device checks for first-request filtering and optional HTTP page tools remain required.


## 2026-12-21 — Build #198 verified; current status correction

- Build #198 completed successfully: run [50705334819](https://github.com/analytiq101/verbose-spoon/actions/runs/50705334819), source commit `a604e5fcbf03403b5931a3c876661d65afa4c47f`.
- Build job passed: generated source, LeafShield/native security contracts, exact GeckoView pin, Probe/Rules integrations, request-filter runtime tests, Flutter analysis, UI contracts, Dart tests, native Kotlin tests and split-ABI APK compilation.
- Sign-release job completed and uploaded `GhostLeaf-Test-198` (artifact ID `17397907993`). The workflow explicitly uses Flutter DEBUG signatures when `KEYSTORE_BASE64` is absent; this artifact is a test APK, not a production release. `engine-check` was skipped as expected for a push event.
- Dependency audit artifact: `GhostLeaf-Dependency-Audit-198` (ID `17397104884`). Pre-sign APK artifact: `pre-sign-apks` (ID `17398391109`). Debug symbols: ID `17398625590`.
- This Build #198 result supersedes the earlier pending-CI wording for the GL-SEC-017 startup barrier and HTTP content-script match batch. Runtime/device acceptance remains open.
- **uBlock Origin correction:** bundled uBO 1.77.4 was intentionally removed from the active build after the reported dashboard failure and crash. Any earlier table or execution-order wording in this register that says uBO is currently integrated or must be preserved is historical and superseded. The active build uses GhostLeaf-owned filtering; do not silently reintroduce uBO.
- Current physical-device checklist target is Build #198 / `GhostLeaf-Test-198`; the prior #197/#194 references are superseded.
- No further workflow was run for this documentation correction. Continue code review and accumulate any confirmed source fixes into one grouped batch before the next workflow.


## 2026-12-21 — Additional source-review findings GL-SEC-018 / GL-SEC-019

- GL-SEC-018 (medium): transient plaintext and derived-key arrays are not consistently zeroized in vault import/decrypt/index parsing, identity DB encryption/decryption and PIN/HMAC helper paths. Remediation and generated Kotlin tests are pending.
- GL-SEC-019 (high): `IdentityDb.dec()` catches every decryption/authentication exception and returns `""`, masking corrupted or unauthenticated identity records as legitimate empty values. Remediation and tamper/AAD regression tests are pending.
- These findings were identified after Build #198 and are not included in that build's verification. Do not start an individual-fix workflow. Continue the audit and include both fixes plus regression tests in the next complete grouped batch.


## 2026-12-21 — Additional clear-data finding GL-SEC-020

- GL-SEC-020 (high): Clear Identity Data discards Gecko storage-clear exceptions and launches history/tab database deletion without awaiting completion or propagating failure. The UI can report success without verified erasure.
- Remediation and failure/race/process-restart tests are pending. This finding is not covered by Build #198.


## 2026-12-23 — Grouped security remediation committed; final CI pending

- Updated tooling/generate-source.sh in commit ddb0051202fe11d8a121f2452b3a6a3eb44bf62b with GL-SEC-018 transient-buffer cleanup, GL-SEC-019 fail-closed identity DB decryption, and the GL-SEC-020 awaited database cleanup / explicit Gecko clear-request result.
- Updated .github/workflows/build.yml in commit 6e5f737f2a822bd081e6e405c5f5d1cef4144f8d to enforce the grouped source contracts in the existing comprehensive build.
- GL-SEC-020 is only partially remediated: GeckoView has no completion callback for session-context storage deletion, so the result says clear_requested; actual erasure and durable process-death retry remain unverified.
- One push-triggered comprehensive workflow is now expected to verify generated source, static contracts, Flutter analysis/tests, native tests and split-ABI APK compilation. No separate diagnostic workflow is intended.
- Production signing is still unavailable until the user configures a production keystore. Physical-device acceptance remains necessary for browser gestures, YouTube filters, identity lifecycle, DNS/Tor and storage clearing.


## 2026-12-23 — Build #206 physical-device confirmation

- Device: Motorola Edge 20 Fusion, Android 13 (user-confirmed).
- Build: #206, workflow run [51237919189](https://github.com/analytiq101/verbose-spoon/actions/runs/51237919189), commit `6c0ebff410e3c0e54e7ab6ec29f93c8cf232922c`.
- Artifact: `GhostLeaf-Test-206` (artifact ID `17622418608`); DEBUG-signed test APK, not a production release.
- Physical-device results reported by user: APK installed and launches; pull-to-refresh works; webpage-content long-press context menu works. These are device-confirmed results, not inferred from CI.
- CI: build and sign-release jobs succeeded; optional `engine-check` job was skipped. UI contracts 87/87, Dart tests 84, request-filter runtime 34 cases, Gradle build, split-ABI APK generation and signing/checksum steps succeeded.
- Remaining acceptance: YouTube “All” / “Any time” filter menu selection, Home/Back/Exit, screenshot protection, identity separation and lifecycle, file/dialog/UPI/HTTP/Web Share/background audio, clear-data persistence/erasure, downloads/vault, and other checklist cases. Do not mark these passed until explicitly tested.
- Security limitation: GL-SEC-020 remains partial; GeckoView storage deletion completion and durable retry/physical erasure are not proven. Production signing is not configured.
- Next task: continue review of remaining security/runtime gaps and finish the grouped device-acceptance checklist. Avoid an Actions run unless a meaningful grouped source change is ready.


## 2026-12-23 — Fullscreen orientation and transition-stutter remediation

- User clarified that the brief lag is a screen/UI transition hitch; video playback itself does not freeze.
- Source finding: GeckoView fullscreen previously hid Android system bars but never requested landscape orientation. The Flutter fullscreen event also notified the entire IdentityController even when duplicate callbacks repeated the current state.
- Grouped source changes: request sensor-based landscape on fullscreen entry; restore the exact prior Activity orientation on exit; keep orientation logic independent of a nullable WindowInsetsController; ignore duplicate fullscreen-state events to avoid unnecessary application-wide rebuilds.
- Added UI contract checks for orientation save/restore, nullable insets handling, duplicate-event suppression and stable keyed GeckoView surface.
- No workflow/build or physical-device validation is claimed yet. The fullscreen transition still requires a new APK test on the Motorola Edge 20 Fusion. If a visible hitch remains, profile Flutter layout/platform-view resize and Android window-insets timing before further changes.


---

## 2026-12-23 — Fullscreen checkpoint and grouped identity/vault/persistence batch

- Repository: `analytiq101/verbose-spoon`; branch: `ghostleaf/security-hardening-audit`.
- Build #210 passed: run [51244345676](https://github.com/analytiq101/verbose-spoon/actions/runs/51244345676), commit `f040a76b8d731b4dad194cd264aa568c8e029e16`. Artifact `GhostLeaf-Test-210`, ID `17626600333`; DEBUG-signed test APK, not a production release.
- User-confirmed on the Motorola Edge 20 Fusion / Android 13: YouTube “All” and “Any time” filters work; pull-to-refresh works; webpage-content long-press works; app opens and browsing works. Fullscreen still lags entering/leaving and does not reliably change orientation. Build #210 contains the fullscreen source change, but device acceptance remains open.
- Grouped source batch committed as `890d28e96bb9c47cb54579e55ed0d0e5366fedb7`: per-identity tab/history persistence serialization and generation epochs; clear-data gate and transactional history/tab deletion; atomic lock/PIN configuration; PIN/HMAC/password-buffer clearing; fail-closed password-vault handling; awaited exit persistence; and UI wording that does not claim verified GeckoView disk erasure.
- Added GL-SEC-021 through GL-SEC-030 and four PasswordStore regression tests; expanded generated-source UI contracts and device checklist.
- Build #211 (run [51247420643](https://github.com/analytiq101/verbose-spoon/actions/runs/51247420643)) failed in the early static contract step only. The assertion expected exact one-line strings `finally { derived.fill(0) }` and `finally { dk.fill(0); input.fill(0) }`, while the generated Kotlin correctly uses multi-line `finally` blocks and also clears the peppered PIN, digest, derived HMAC key and input buffers. No Dart analysis, native compilation/tests, APK build or signing ran in #211. This is a brittle CI assertion mismatch, not evidence that the application code failed to compile.
- Corrective action: make the source contract check formatting-independent while still requiring the `sealPin` cleanup and `hmacHex` cleanup operations. Preserve all prior completion-register history; do not replace the register with a short summary.
- Next gate: one grouped workflow after the correction commit. If CI passes, install/test its APK on the phone, especially fullscreen orientation/transition lag, lock/unlock, password vault, clear-data concurrency and Exit persistence. Keep DNS rebinding, GeckoView wipe completion, process-death and production signing explicitly open until evidenced.


## 2026-12-23 — Follow-up verification

- Build #213 / run 51248010538 used commit 75cfb03b6fabfb6c05248dd1f7862eebbcfacae4.
- Passed: source generation, LeafShield/native source contracts, GeckoView dependency pin, request-filter runtime and pull-to-refresh regression guard. Dart analysis completed with one non-fatal info.
- Failed: expanded UI contract verifier line 446 due to a double-escaped newline in the new Kotlin method lookup. The source checks themselves were validated against the generated-source text; the Python verifier now searches for the actual newline.
- Dart tests, native Kotlin tests and APK build did not run. No Build #213 APK exists. The next corrected workflow must pass before an artifact is offered for phone testing.


## 2026-12-23 — Build #214 result and correction

- Build #214 / run 51248592731 passed source generation, native/UI contracts, Flutter analysis and four PasswordStore Dart regression tests.
- Kotlin compilation failed because Reply.fail was called with an Exception instead of its required error-code and message arguments.
- Corrected the call to use TAB_PERSIST_FAILED and the exception message; updated the verifier contract. No APK was produced by #214. The next workflow is the final verification attempt for this batch.


## 2026-12-23 — Build #215 result and correction

- Build #215 / run 51249377928 passed the earlier source-generation and native checks but failed at tooling/verify-ui-contracts.py because of an unterminated Python string in the TAB_PERSIST_FAILED contract.
- Corrected the missing quote. No Dart tests, Kotlin tests or APK build ran in #215.
- The next workflow is the verification attempt for the corrected verifier and structured Reply.fail call.


## Current checkpoint — Build #216 (2026-12-23)

**Source commit:** 3b3ce2a02a6d25994f6c75faf17c738442585f15  
**Workflow:** [Build #216 / run 51249889949](https://github.com/analytiq101/verbose-spoon/actions/runs/51249889949)  
**Artifact:** GhostLeaf-Test-216 — ID 17627497670 — expires 2027-01-22  
**APK version:** 2.1.0 (216)

### CI results
- UI contracts: 106/106 passed.
- Dart tests: 88 passed.
- Native Kotlin security-policy test step: passed.
- Android split-ABI APK build: passed.
- Sign/checksum and final artifact upload: passed.
- Optional engine-check: skipped.
- Flutter analysis: one non-fatal unawaited-futures info at generated browser_screen.dart:881; analysis did not fail.

### Testing APK details
- Artifact download: https://github.com/analytiq101/verbose-spoon/actions/runs/51249889949/artifacts/17627497670
- ARM64 SHA-256: eb6cd316c55aa4e3c11dbea6459cd577e96a7c083c5d68f9be86c2e37d698f8f
- ARMv7 SHA-256: 9555597525468ffe3dacc1b24ddeaaac40cb43138da836840f0477db680bc645
- x86_64 SHA-256: 4dd9b02700ecf1edd655229927b448afb0a3920a558d048a30a58867ac3603a0
- The APKs are DEBUG-SIGNED testing builds because no production keystore is configured. Do not distribute them as production releases.

### Verification boundary
- Latest phone-confirmed baseline remains Build #206 (pull-to-refresh, webpage long-press, YouTube filters and launch).
- Build #216 has not yet been installed/tested on the phone.
- GL-SEC-021 through GL-SEC-025 and GL-SEC-030 passed CI/source contracts and Kotlin compilation; device acceptance and deeper concurrency/failure-injection remain.
- GL-SEC-020 remains partial because GeckoView storage-clear completion and physical erasure are not observable.
- GL-SEC-026 through GL-SEC-029 remain open/review items.

### Next task
Install the ARM64 Build #216 APK on the Motorola Edge 20 Fusion / Android 13 and complete the new Build #216 section of the device checklist. Do not call GhostLeaf complete until device acceptance and the remaining open audit items are addressed.

## 2026-12-23 — Permission-management UI completion (source batch; CI pending)

- Repository: `analytiq101/verbose-spoon`; branch: `ghostleaf/security-hardening-audit`.
- Updated the generated `PermissionsScreen` so saved per-site decisions can be changed to Allow, Block, or Reset to the secure deny-by-default state. Changes are scoped to the selected identity and the screen reloads the stored decision after each action.
- Added explicit UI disclosure that Android runtime permission requests remain denied by native platform policy; a saved GeckoView site-level allow cannot override Android-level denial. This avoids implying camera/microphone/location access is granted when the OS permission bridge rejects it.
- Added static integration contracts for all three permission actions and the platform-denial disclosure. No workflow has been run for this source change; it is part of the larger four-area GhostLeaf batch.

## 2026-12-23 — Phishing interstitial data-flow fix (source batch; CI pending)

- Confirmed a real integration defect: the native blocked-navigation event intentionally omitted full URLs to prevent query/token leakage, but Flutter still required e['url'] before showing the phishing/Domain Lock warning. The one-time approval dialog was therefore unreachable for these events.
- Fixed the data flow without reintroducing URL leakage: the exact blocked HTTPS destination is retained temporarily in the owning native tab record, with a two-minute expiry. Events continue to expose only source/destination hostnames. The UI now routes the warning using identity/tab IDs and hostnames; approval asks native code to consume the exact pending URL once. Native code validates age, HTTPS scheme and URL length, clears the pending slot, and preserves the existing one-time phishing bypass semantics.
- Added static contracts for privacy-preserving warning routing, expiry, one-time consumption and absence of full URLs in the event payload. CI and device verification are pending; no workflow was started.

## 2026-12-23 — Home recent-sites identity-isolation fix (source batch; CI pending)

- Found a privacy issue in the Home screen: its recent-sites Future was loaded at startup and when Home was tapped, but was not refreshed when the user switched identities from the identity selector. The Home screen could therefore continue displaying the previous identity's recent sites.
- Added active-identity tracking to BrowserScreen. On identity change, the recent-sites Future is replaced with that identity's history (or an empty Future when no identity is active); Home refresh also updates the tracked identity. This prevents stale recent-site data crossing identity boundaries.
- Added a static UI contract for identity-scoped recent-history refresh. CI and device verification remain pending; no workflow was run.


## 2026-12-23 — Final generator-shadowing and warning-flow correction batch (pending CI)

- Confirmed Build #219 failed during Flutter analysis at `lib/ui/browser_screen.dart:191`: phishing approval passed three positional arguments to a two-argument bridge. No UI contracts, Dart tests, native Kotlin tests or APK build ran in #219. Build #217 had passed the earlier permission-only commit and produced an artifact, but it did not contain the complete later batch.
- Found a more important generator defect: several Dart outputs are written more than once by `tooling/generate-source.sh`; the final heredoc overwrites earlier versions. The prior permission manager and recent-sites identity fix existed only in earlier heredocs and were absent from the actual generated final UI. The verifier also inspected the first declaration rather than the final one.
- Consolidated correction: final generated permission manager now has identity-scoped Allow/Block/Reset actions and Android-permission disclosure; final BrowserScreen now refreshes Home history on identity switch; phishing warning uses host-only event data and consumes the exact native pending HTTPS URL through the correct two-argument API; verifier checks the final generated declarations.
- This is one source batch. Do not install Build #217 or #219 as the final four-area APK. Await the consolidated workflow result before offering a device-test artifact.


## 2026-12-23 — Build #220 result and final warning-flow correction

- Build #220 / run 51264878014 used commit 8be564fc5bb9b10f9245c473c2a607b9e3d44b91. Source generation, native security contracts, GeckoView dependency pin, generated request-filter runtime and dependency audit passed.
- Flutter analysis found one remaining undefined `destination` reference in the Domain Lock “Open once” branch of the final generated BrowserScreen. The analysis step failed; UI contracts, Dart tests, native Kotlin tests and APK packaging were skipped. No APK was produced.
- Corrected the warning handler so both phishing and Domain Lock consume the exact native pending HTTPS URL through the same two-argument approval API. No full URL is placed in the event or reconstructed in Flutter. The verifier now scopes this assertion to the final warning method.
- One corrected consolidated workflow is required; no diagnostic or one-feature workflow is intended.


## 2026-12-23 — YouTube fullscreen chrome and More-sheet dismissal fix (pending CI)

- Device report: YouTube video playback entered its own fullscreen presentation, but GhostLeaf's address bar and bottom navigation remained visible. The More sheet also stayed open and accepted scroll gestures over the fullscreen video.
- Source finding: native GeckoView fullscreen handling already hides Android system bars and Flutter already hides its browser chrome when the fullscreen event reaches the controller. The Dart event handler discarded the event unless its tab ID exactly matched Flutter's current selected-tab ID; this can lose a valid entry event during selected-tab state ordering. The More sheet was not observing fullscreen state and had no dismissal path while open.
- Remediation: accept fullscreen entry only for an existing tab in the active identity, synchronize the selected tab to that event, and ignore stale exit events from a different tab. The More sheet now observes the controller and dismisses itself on fullscreen entry; opening More is also blocked while fullscreen is active. Existing fullscreen controls and UI design remain unchanged.
- Verification: added generated-source regression contracts for event ordering and automatic More-sheet dismissal. Awaiting grouped CI. Device verification must confirm the address/bottom bars disappear, the More sheet closes, video controls remain usable, and exiting fullscreen restores normal browser chrome/orientation without lag.


## 2026-12-23 — Final security/stability verification batch

- Repository: `analytiq101/verbose-spoon`
- Branch: `ghostleaf/security-hardening-audit`
- Base checkpoint: `6ad173cd42323e1a8f5462d40fc86ef8cf5ad073` (Build #222 passed)
- Files changed: `tooling/generate-source.sh`, `tooling/verify-ui-contracts.py`, `GHOSTLEAF_SECURITY_AUDIT.md`, `GHOSTLEAF_COMPLETION_REGISTER.md`
- Fix: move bounded native download-cleanup waits out of the Android main thread during panic and Activity teardown. Identity/Gecko operations remain on the main thread.
- Verification: added static generated-source contracts for the thread boundary; awaiting consolidated CI results.
- Remaining unverified items: physical Gecko storage erasure completion, DNS rebinding behaviour, identity/download finishing races, production signing, and device lifecycle/failure-injection tests.
- Next task: inspect consolidated CI results, then perform device checks before marking the release ready.


## 2026-12-23 — Reserved-address filtering follow-up (Build #224 source batch)

- Repository: `analytiq101/verbose-spoon`; branch: `ghostleaf/security-hardening-audit`.
- Base checkpoint: `9fcdd3807b2eb38528fb2595547c2e5c0bde860d` (Build #223 passed).
- Files changed: `tooling/generate-source.sh`, `.github/workflows/build.yml`, `GHOSTLEAF_SECURITY_AUDIT.md`, `GHOSTLEAF_COMPLETION_REGISTER.md`.
- Security fix: expanded reserved-address blocking for 192.0.0.0/24, 192.88.99.0/24 and 2001:db8::/32.
- Regression coverage: added three generated request-filter runtime cases.
- Remaining: DNS rebinding against GeckoView's actual connection, device-level download/identity races, crash recovery, Gecko storage deletion confirmation and production signing.
- Workflow: pending.


## 2026-12-23 — Panic/download admission race fix (Build #225 source batch)

- Repository: `analytiq101/verbose-spoon`; branch: `ghostleaf/security-hardening-audit`.
- Base checkpoint: `e63c3c97336740aeac853b108e10a6152136e1fe` (Build #224 source batch).
- Files changed: `tooling/generate-source.sh`, `.github/workflows/build.yml`, `GHOSTLEAF_SECURITY_AUDIT.md`, `GHOSTLEAF_COMPLETION_REGISTER.md`.
- Fix: native download offers and starts are gated while panic cleanup snapshots and cancels jobs. The gate is reopened only after successful identity cleanup; failure and Activity teardown remain fail-closed.
- Regression contract: verifies the gate is closed, offer/start admission is rejected, and successful panic reopens it.
- Device stress testing with slow streams and concurrent offers remains required. Workflow: pending.


## 2026-12-23 — Build #237 and Security Scan #9 verified; lint-tool CVE remediation queued

- Repository: `analytiq101/verbose-spoon`; branch: `ghostleaf/security-hardening-audit`.
- Build #237 / run [51339653407](https://github.com/analytiq101/verbose-spoon/actions/runs/51339653407) passed source generation, native/LeafShield contracts, GeckoView pin, generated request-filter runtime, Flutter analysis, UI contracts, Dart tests, Kotlin security-policy tests, split-ABI APK build and signing/artifact upload.
- Security Scan #9 / run [51339653400](https://github.com/analytiq101/verbose-spoon/actions/runs/51339653400) passed all workflow steps. Semgrep ran 315 rules on 96 files with zero findings. Trivy and MobSF still reported findings; green workflow status is not a clean-scan claim.
- Trivy's seven CVE records were traced in the committed lockfile exclusively to `androidLintTool`; the app runtime Guava dependency is already 33.7.2-android. A grouped source remediation now constrains the lint-only Guava, BouncyCastle, Commons Lang and Apache HttpClient versions and adds a lockfile assertion. Scanner findings are not suppressed.
- MobSF's high APK findings include DEBUG signing (expected for this test artifact) and GeckoView's debug BuildConfig class. Production signing remains unconfigured. It also reports minSdk 26 and a custom affinity on the explicitly non-exported PiP activity for review.
- Current verified branch head before this remediation: `c9a446f2de9b2f0a751cd38b3e839c63171b2da0`. Build/scan #237/#9 used source commit `6e3f2c32fbb6d41de3da71a4fe46f40b3cb1321f`; the dependency-lock bot then advanced the branch head.
- Remaining material verification: actual Gecko socket DNS rebinding, device-level download/identity concurrency, crash/process-death recovery, GeckoView storage-clear completion limits, fullscreen transition on device, and production signing.
- Next: one consolidated build and security scan for the lint-tool dependency remediation, then update the device acceptance record. No new product features are in scope.


## 2026-12-23 — Build #238 / Security Scan #10 scaffold regression and correction

- Both workflows failed on commit `3028fae10bad004ae13de6f8eebbf742de2d42e1`.
- Root cause: the scaffold step copied the generated Flutter Android directory with `cp -R source android` while an `android/` directory already existed in the checkout. The result nested the generated project at `android/android/`; subsequent configuration expected `android/settings.gradle.kts` and failed with FileNotFoundError.
- The build's SDK installation step completed; the failure was not an API 37.2 availability problem.
- The security scan's MobSF command then failed because its pip-install step was skipped after the scaffold step failed. Missing SARIF files were downstream consequences, not independent scanner defects.
- Correction: both workflows now remove the stale generated Android directory before copying the fresh Flutter scaffold. Security scan scaffold also now uses AGP 9.5.0 to match the build workflow and the previously recorded toolchain decision.
- No application/browser source, UI, GeckoView behaviour or runtime dependency changed in this correction. One new consolidated build and scan are required to verify the dependency lock and scanners.


## 2026-12-23 — Build #239 / Security Scan #11 results and manifest hardening

- Build #239 (`51362150553`) completed successfully: Android scaffold, generated source, GeckoView pin, Dart analysis/tests, Kotlin security-policy tests, split-ABI release APK build, artifact upload and signing job all passed.
- The APK artifact is explicitly **DEBUG-SIGNED** because no production keystore was configured in the release environment. It is suitable only for side-by-side testing, not distribution. The signing job did not produce a production signature.
- Security Scan #11 (`51362138517`) completed successfully. Semgrep reported zero findings; Trivy reported zero dependency/secret findings. The resolved lockfile confirms Guava 33.7.2-android, BouncyCastle 1.85, Commons Lang 3.18.0 and HttpClient 4.5.13 for the audited lint tool configuration.
- MobSF compiled-APK metadata reports target SDK 36 and min SDK 26. Its warning about API 26 support is a real compatibility/security-baseline concern; the supported floor is being raised to API 29 (Android 10). The user's Android 13 device remains supported.
- MobSFScan's two task-hijacking source findings assumed target SDK 26 because its source-only parser does not resolve the Gradle target SDK (the compiled APK is target SDK 36). MainActivity also used singleTask despite having an empty task affinity. MainActivity is being moved to Flutter's conventional singleTop mode, retaining the empty task affinity. The private PiP activity keeps its dedicated task affinity because it is non-exported and that isolation is used by the PiP session flow.
- Reviewed the 27 generic SQLite raw-query alerts in IdentityDb: table/index creation statements are fixed schema strings; reads and writes that accept identity/user data use bound selection arguments or ContentValues. No SQL assembled from untrusted input was found in the reviewed database implementation. The scanner warnings remain recorded as generic static-analysis alerts, not silently suppressed.
- MobSF found no privacy trackers and confirmed cleartext traffic is disallowed. Its debug-certificate / GeckoView BuildConfig findings are test-build findings; production release signing and a non-debuggable production artifact remain unverified until a production keystore and certificate pin are configured.
- Remaining manual/device acceptance: DNS rebinding against actual GeckoView sockets, storage deletion completion, process-death/crash recovery, fullscreen/orientation transitions, and production signing. No claim of complete security is made from static scans alone.


## 2026-12-23 — Security Scan #12 follow-up: enforce SDK values in every generated Gradle block

- Security Scan #12 confirmed the MainActivity singleTop change but exposed that the generator contains two app Gradle defaultConfig blocks; the first patch changed only one, so the effective compiled APK still reported minSdk 26. This is corrected by replacing every generated minSdk declaration with API 29 and adding matching manifest uses-sdk metadata (min 29 / target 36).
- The source-only MobSFScan task-hijacking findings were attached to the remaining private PiP singleTask activity. That activity is explicitly non-exported and uses a dedicated task affinity for PiP session reuse; do not change its launch mode or affinity without device-level PiP regression testing. The manifest now declares the actual Gradle target SDK so source scanners do not incorrectly assume the Flutter default.
- New CI assertions check the generated manifest and Gradle configuration together and fail if any API 26 declaration remains. Build and compiled-APK scan must pass before API 29 hardening is considered verified.


## 2026-12-23 — Build #241 manifest SDK declaration correction

- Build #241 stopped at Android manifest processing because Android Gradle Plugin 9.5 rejects `<uses-sdk>` declarations in the app manifest. This was a build-configuration error introduced by the scanner-metadata experiment, not an app runtime defect.
- Removed the manifest `<uses-sdk>` element. The API 29 minimum remains configured in all three generated Gradle app configuration blocks, and CI now asserts all three are present and that no API 26 value remains. SDK versions stay in Gradle, as required by AGP 9+.
- The source-only MobSFScan parser may continue to report task-hijacking heuristics because it does not resolve Gradle's target SDK. The compiled APK's MobSF report is the authoritative source for the actual target/minimum SDK values. The private PiP activity remains non-exported and retains its dedicated task affinity and singleTask launch behaviour pending device-level PiP validation.
- Build and compiled-APK scan must pass before API 29 hardening is marked verified.


## 2026-12-23 — Build #242 / Security Scan #14 verified checkpoint

- Build #241 (`51369579024`) failed before APK packaging because AGP 9.5 forbids `<uses-sdk>` in the manifest. The manifest-only SDK metadata was removed; SDK levels remain in Gradle. This failed run did not produce an updated APK.
- Build #242 (`51370658009`) passed, including Dart analysis/tests, Kotlin security-policy tests, release APK compilation for split ABIs, artifact upload and signing-job completion. The artifact remains DEBUG-SIGNED because no production keystore is configured; it is a test build only.
- Security Scan #14 (`51370658492`) passed. Semgrep: zero findings. Trivy: zero dependency/secret findings. MobSF compiled-APK analysis confirms minSdk 29 and targetSdk 36, and reports no privacy trackers. Cleartext traffic is disabled.
- MobSF's two high APK findings are debug signing and GeckoView's debug BuildConfig in this test artifact; neither is a production-build assessment. Nine warning findings remain: the PiP activity's custom task affinity (it is explicitly non-exported and needs its separate PiP task), AndroidX ProfileInstaller's DUMP-protected receiver, system CA trust, and heuristic findings on GeckoView temp files/external storage/logging/IP/secret strings plus generic SQLite use. The SQLite raw-query alerts were reviewed in IdentityDb: schema statements are fixed strings and data-dependent reads use bound arguments/ContentValues; no user-controlled SQL concatenation was found. The detected IP references are loopback for the local Frida probe and configured HTTPS DoH provider hostnames, not a hardcoded public user IP. Secret-pattern matches are constants/test vectors and GeckoView binary strings, not credentials or private keys.
- MobSFScan still emits two source-only task-hijacking heuristics for the PiP activity. Its source parser does not resolve Gradle's target SDK; compiled APK metadata confirms targetSdk 36. The PiP activity is non-exported. No scanner findings were suppressed.
- Verified checkpoint: source commit `2072ee7a9c11294029a99d84dcca2f97d3d37f2e`; generated app minSdk 29 in all Gradle app configurations; MainActivity uses singleTop with empty task affinity; PiP task behaviour is unchanged.
- Still not verified on a physical device: DNS rebinding against GeckoView's actual sockets, process-death/crash recovery, storage-clear completion, fullscreen/orientation transitions, and PiP task behaviour. Production keystore/certificate pinning is also not configured. Static scans do not prove that no attacker can exploit the browser.


## 2026-12-24 — Final audit continuation checkpoint

- Repository / branch: `analytiq101/verbose-spoon` / `ghostleaf/security-hardening-audit`.
- Parent checkpoint: `599153675ddf1039539a7b1494a6c6a8d5fb6645` (docs-only Build #242 / Security Scan #14 register update).
- Latest verified baseline: Build #242 (run `51370658009`) and Security Scan #14 (run `51370658492`) both completed successfully.
- MobSFScan classification: all 42 SARIF results reviewed. 27 raw SQL warnings are fixed-query/bound-parameter false positives; 4 log warnings receive privacy hardening in this batch; 1 mutable Sharesheet PendingIntent is intentional and constrained; 2 task-hijacking results are source-only PiP/target-SDK heuristics; root/SafetyNet, browser TLS pinning and tapjacking notes are classified in `GHOSTLEAF_SECURITY_AUDIT.md`.
- Files changed in this batch: `tooling/generate-source.sh`, `.github/workflows/build.yml`, `GHOSTLEAF_SECURITY_AUDIT.md`, `GHOSTLEAF_COMPLETION_REGISTER.md`, `GHOSTLEAF_DEVICE_TEST_CHECKLIST.md`, `GHOSTLEAF_DEVELOPMENT_LOG.md`.
- Design decisions: remove explicit exception stack-trace logging; preserve the mutable but explicit/non-exported Sharesheet callback; retain private PiP task affinity until PiP acceptance; no new browser features.
- Tests/results before this batch: Build #242 passed; Security Scan #14 passed; Semgrep and Trivy SARIF had zero findings; MobSF found no trackers; compiled APK minSdk 29 / targetSdk 36. MobSFScan returned 42 results, now individually classified.
- Current batch test status: pending one consolidated Build + Security Scan after commit. No new workflow result is claimed yet.
- Still open: GeckoView DNS rebinding at the actual socket; crash/memory/rotation/fullscreen/PiP device tests; download and identity race tests; Gecko storage clear completion/durable retry; GL-SEC-026/027/029; production signing.
- Hard boundary: CI cannot physically operate the Android device or create the user's private release keystore. Those are genuine acceptance gates, not items to mark passed remotely.


## 2026-12-24 — Verified Build #243 / Security Scan #15 and final source batch

- Build #243 run `51492547594`: passed (88 Flutter tests, native Kotlin policy tests, release APK build and artifact upload).
- Security Scan #15 run `51492547599`: passed. Semgrep 0 SARIF findings; Trivy 0 SARIF findings; MobSFScan 38 results (four app logging results removed compared with the prior 42); MobSF 0 trackers/432 catalogue entries; cleartext disallowed; minSdk 29 / targetSdk 36.
- MobSF score 55 is heuristic. Two High items: debug signing certificate (real test-only status) and GeckoView library BuildConfig debug marker (library publication variant; app manifest check added to final batch). Remaining warning dispositions are recorded in GHOSTLEAF_SECURITY_AUDIT.md.
- Test APK certificate SHA-256: `ee5bb05a5c80840cee2baf8d4f53c31fb812af15f8dc14ad29249c1a9c00b36b`. This is not a production certificate.
- Final source batch prepared: Gecko crash-session reattachment; verified Dart download staging cleanup and awaited Exit; identity Gecko-context rotation with pending wipe retry and an in-app self-test; explicit non-debuggable release configuration and APK verification; Gecko debug logging disabled.
- Files changed in this batch: `tooling/generate-source.sh`, `.github/workflows/build.yml`, `GHOSTLEAF_SECURITY_AUDIT.md`, `GHOSTLEAF_COMPLETION_REGISTER.md`, `GHOSTLEAF_DEVICE_TEST_CHECKLIST.md`, `GHOSTLEAF_DEVELOPMENT_LOG.md`.
- Current source batch status: staged for one commit; next CI result must be checked before marking fixes verified.
- Still cannot be certified remotely: live Gecko DNS-rebinding/socket pinning; physical crash/memory/rotation/fullscreen/PiP/YouTube/download/identity tests; physical storage erasure; production keystore and signed production APK.


- Build #244 (run `51494304454`) failed before app compilation because a newly added Python source-contract `if` statement in `.github/workflows/build.yml` lacked parentheses for a multiline condition. This was a CI guard syntax error, not an app-source or test failure. Corrected in the follow-up workflow commit; Build #245 is the required verification.


## 2026-12-24 — Verified final source checkpoint

- Repo/branch: `analytiq101/verbose-spoon` / `ghostleaf/security-hardening-audit`.
- Commit: `184fc8ade413cf291eb612a6ba02c9f15ee434bb`.
- Files changed in final source batch: `tooling/generate-source.sh`, `.github/workflows/build.yml`, `GHOSTLEAF_SECURITY_AUDIT.md`, `GHOSTLEAF_COMPLETION_REGISTER.md`, `GHOSTLEAF_DEVICE_TEST_CHECKLIST.md`, `GHOSTLEAF_DEVELOPMENT_LOG.md` (plus CI guard correction in build workflow and register/log).
- Build #245 run `51494750425`: PASS; 88 Flutter tests; Kotlin security-policy tests successful; release APK manifests verified non-debuggable and signatures valid for all three ABIs.
- Security Scan #17 run `51494750506`: PASS; Semgrep 0; Trivy 0; MobSFScan 38 classified; MobSF trackers 0/432; cleartext disallowed.
- Latest test APK remains DEBUG-SIGNED, not for production. Certificate SHA-256 `e3dc55bc01f9b501a54e50f5a1e8f6d91e3eef60d19eaa45c919dd257d7ef41d`.
- Verified source fixes: Gecko crash-session recovery/reattachment; download staging deletion verification and awaited Exit; identity context rotation with persistent pending wipe and in-app self-test; Gecko debug logging disabled; explicit non-debuggable release configuration and APK verification.
- The original 42 MobSFScan findings were individually reviewed and grouped by rule; latest scan count is 38 after four explicit app logging findings disappeared. Remaining results are documented and classified, not suppressed.
- **Remaining manual/device gates:** live DNS rebinding/socket behavior; renderer crash/kill; memory pressure; rotation/fullscreen/More sheet; YouTube filters and navigation regression; identity cross-contamination; download cancel/force-stop cleanup; storage clearing across restart; production keystore and certificate fingerprint.
- Final checkpoint is source/CI verified, not device-acceptance complete. Do not label GhostLeaf fully security-certified or production-ready until those gates pass.
