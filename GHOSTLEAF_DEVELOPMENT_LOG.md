# GhostLeaf Development Log

Last audited: 2026-12-18 (IST)
Repository: `analytiq101/verbose-spoon`
Active GhostLeaf source branch: `ghostleaf-build52-side-by-side-test`
Audited source commit: `58baca61d288b46c26c5bea23711890b0dba554d`
Latest build: **Build #70**, run `50262606862`
Build URL: https://github.com/analytiq101/verbose-spoon/actions/runs/50256214437

> This log separates source implementation, automated build verification, and on-device confirmation. A green workflow does not prove that a feature has been tested on a phone.

## 1. Current checkpoint

Latest source commit verified by Build #70: `8d6cb57ad1ca584a2e8adb1df1a168c999e9f551`. Build #70 completed successfully on 2026-12-18. Its `GhostLeaf-Test-70` artifact contains three debug-signed test APKs (ARM64, ARMv7, x86_64) and SHA-256 checksums. The release-signing job succeeded in producing the test artifact but explicitly reported that no production keystore was configured; these APKs are DEBUG-SIGNED and testing-only.

| Area | Current evidence | Status |
|---|---|---|
| YouTube filter choice prompts | Native GeckoView `ChoicePrompt` handler handles MULTIPLE, MENU and single-choice prompts. User confirmed the original YouTube filter issue is fixed in the Build #48 line. | User-confirmed baseline |
| Pull-to-refresh | Nested-scroll detection uses composed event paths and Shadow DOM host traversal; native gesture guard is cleared on touch end/cancel, page hide, visibility change and blur. Build #57 was confirmed working by the user. | User-confirmed in #57 |
| Webpage long-press | GeckoView `onContextMenu` routes to a native menu. Build #58 adds plain-page Copy page address, Share page and Reload page actions in addition to link/image/media actions. | Build-verified; latest on-device confirmation not recorded |
| Exit / Back / Home | More menu already contained Exit; Home/Back exit handling and return-to-Home-on-resume are present. Build #59 adds a top-bar Exit shortcut. User has clarified these lifecycle/Exit issues were fixed earlier. | Existing feature; do not reopen without a new defect |
| Screenshot protection | Preference defaults to true; Android applies `FLAG_SECURE`; Settings switch is present; disabling calls native biometric/device authentication first. | Implemented and build-verified; user says this was fixed earlier |
| Home / navigation | Custom five-item bottom bar: Home, Bookmarks, Search, Tabs and More. Home-first startup is default; session restore is opt-in. | Implemented; no widget-level UI test suite |
| Tabs / bookmarks | Tab list, new/select/close/pin/close-other/close-all actions and identity-scoped bookmark storage/UI handlers exist. | Implemented in source; no widget-level UI test suite |
| Other browser tools | Reading list, history, downloads, password vault, reader mode, translate, find-in-page, desktop-site toggle, privacy/security/settings screens exist in source. | Implemented in source; not every action independently device-tested |
| Tracker protection | GhostLeaf-owned categorized host rules, per-tab configuration, allow/block exceptions, local/private-address blocking and JS runtime regression cases are present. | Automated tests pass |
| Threat checks | Static local heuristic checks and optional Google Safe Browsing setting exist. No locally maintained threat-feed update-at-startup pipeline was found in this source audit. | Remaining security enhancement if still required |
| UI test coverage | Four generated Dart unit-test files; no `testWidgets` tests. 124 callback declarations were found and no empty callback bodies were found by the simple static scan. | Coverage gap; static scan is not proof every control works |

## 2. Build #59 verification

Run `50256214437`, commit `58baca61d288b46c26c5bea23711890b0dba554d`.

- Build job: success.
- Flutter analysis: success.
- Dart tests: success.
- Native Kotlin security-policy tests: success.
- Pull-to-refresh source regression guard: success.
- Generated request-filter runtime test: success.
- Split-ABI release APK build: success.
- APK signing and checksum step: success.
- Artifact upload: success.
- Scheduled GeckoView engine check: skipped as expected for a push build.

Artifacts present and not expired:
- `GhostLeaf-Test-59`
- `pre-sign-apks`
- `debug-symbols`

The APK is a side-by-side test package (`com.ghostleaf.ghostleaf.test`), not a replacement for the installed production package.

## 3. Recent build history

| Build | Result | Change / checkpoint |
|---:|---|---|
| #48 | Success; user-confirmed baseline | Refresh indicator/tuning; this line includes the original YouTube prompt fix that the user confirmed working. |
| #49 | Success | Isolated two-file rebuild proof. |
| #50 | Success | Guarded pull-to-refresh build. |
| #51 | Success | Fixed pull-to-refresh start area and release behaviour. |
| #52 | Success | Prevented nested page scrolling from triggering pull-to-refresh. |
| #53 | Success | Side-by-side test APK so the existing GhostLeaf install is not replaced. |
| #54 | Success | Restored APK signing and artifact upload. |
| #55 | Success | Improved nested-scroll detection across Shadow DOM. |
| #56 | Cancelled | Duplicate regression-guard workflow; not a source failure. |
| #57 | Success; user-confirmed | Reset stale nested-touch state after interrupted gestures. User reported pull-to-refresh working. |
| #58 | Success | Added generic webpage actions to native long-press menu. |
| #59 | Success | Added visible top-bar Exit shortcut; the More-menu Exit already existed. |

## 4. Recorded errors and fixes

| Date / run | Error found | Fix / outcome |
|---|---|---|
| 2026-12-17, early YouTube test (run `49958550671`) | Kotlin compile errors in `Tabs.kt`: wrong scope for Activity, unresolved `activity`, and a Context type mismatch in the choice-prompt handler. | Choice prompt handling was moved to use the TabManager Activity; subsequent Build #3 passed. The handler now handles menu, multiple and single-choice prompt types. |
| Build #8 | Flutter compile errors: dynamic appearance/accent values were used in const widget constructions. | Removed invalid const usage / corrected dynamic palette typing; Build #9 passed. |
| Build #14 | Kotlin compile error: child tab parameter was missing when creating the Gecko session. | Passed the child tab through session creation; Build #15 passed. |
| Build #24 | Rule-host validator incorrectly accepted `256.256.256.256` as a DNS host. | Tightened dotted-numeric IPv4 rejection/validation; Build #26 passed. |
| Build #27 | Generated JavaScript runtime test failed with `SyntaxError: Invalid or unexpected token`. | Corrected the generated source separator; Build #28 passed. |
| Builds #38–39 | Workflow runs failed during the accessibility changes. The historical job logs are no longer available from the current GitHub job listing, so the precise failure causes cannot be safely reconstructed here. | Later source-generation/build work continued; do not invent a root cause for these two runs. |
| Builds #42–43 | Flutter analysis reported undefined `Clipboard` and `ClipboardData` in Settings. | Added the Flutter services clipboard import; Build #44 passed. |
| Build #56 | Workflow was cancelled while a duplicate pull-to-refresh regression-guard commit was pushed. | Follow-up Build #57 passed. This was cancellation, not a product-code failure. |

Earlier successful feature commits also include identity-scoped tracker categories and exceptions, the GhostLeaf-owned rule registry, reading list, desktop-site mode, find-in-page, Home dashboard and five-item navigation, opt-in session restore, authenticated screenshot control, app exit handling, accessibility controls, and diagnostic support. Full commit history is available in GitHub on the active source branch.

## 5. Repository / branch layout

Branches visible during this audit:
- `ghostleaf-build52-side-by-side-test` — current GhostLeaf source and Build #59 workflow.
- `ghostleaf-pull-refresh-guard-20261218` — earlier pull-to-refresh checkpoint.
- `main` — LeafShield / repository automation workflows.

The audited GhostLeaf branch is 250 commits ahead and 9 behind `main` by GitHub's compare endpoint. The branch trees are intentionally different: the GhostLeaf branch contains the single-file source generator and its build workflow; `main` currently contains repository/LeafShield workflows and does not contain the GhostLeaf source generator. **Do not merge, reset, or delete either branch as a routine cleanup.** Reconcile the repository layout deliberately first.

The build workflow's push filter still mentions several historical branch names that were not present in the branch list at audit time. This is a low-risk workflow-maintenance item, not a user-facing browser defect.

## 6. Outstanding work — based on this audit

The build now runs `tooling/verify-ui-contracts.py` before unit tests. During preflight, the first draft of its bottom-bar matcher omitted Home because Home uses a state getter rather than a boolean literal for its selected state; the matcher was corrected to accept both forms before accepting the guard. It checks that all 17 More-sheet action IDs have dispatcher cases, all five bottom-navigation items have callbacks, screenshot protection defaults ON and authenticates before disabling, webpage long-press actions are connected, YouTube MENU/MULTIPLE prompt handling remains present, and the nested-scroll refresh guard remains present. These are source integration checks, not substitutes for widget or phone tests.

1. **On-device acceptance of the latest side-by-side APK:** Build #57 is the latest pull-to-refresh build confirmed by the user. Builds #58 and #59 passed CI, but no later phone-test result is recorded here. Confirm the webpage long-press menu on plain page text, links and images, and confirm the additional top-bar Exit shortcut does not obstruct normal use.
2. **Core UI regression coverage:** add focused Flutter widget/integration tests for Home/Search/Bookmarks/Tabs/More, tab operations and bookmark flows. The new static contract guard checks source wiring but does not simulate taps or replace widget tests.
3. **Security update pipeline:** if the original requirement for local threat-check updates at startup remains in scope, implement and test a GhostLeaf-owned update source with signature/rollback/expiry protections. Current code has static heuristics and optional Google Safe Browsing, not a local update pipeline.
4. **Full real-world browser acceptance:** test common websites and workflows on the target Android phone, including YouTube filters, nested scrolling, navigation/back, tab switching, bookmarks, downloads, authentication and screenshot protection. Automated CI cannot replace this device test.

Do not reopen already-resolved Exit/Back/Home, screenshot-switch, pull-to-refresh or YouTube issues unless a new reproducible failure is reported.

## 7. Next development checkpoint

- Static UI contract guard added to CI in the next grouped workflow update; check its first run result before relying on it.
- Keep the Build #57 user-confirmed behaviour intact.
- Keep the YouTube choice-prompt implementation intact.
- Do not add another duplicate Exit/lifecycle/screenshot implementation.
- Work from the current GhostLeaf source branch and batch meaningful changes.
- Record each new error, its exact log evidence, the fix, the resulting commit, build run, test result and user/device confirmation in this file.
- Do not mark GhostLeaf “complete” solely because CI is green; final acceptance requires the latest APK to be exercised on the user's phone.


## 8. Follow-up UI wiring audit — 2026-12-18

A grouped source-contract update extends the CI guard beyond the bottom bar and More sheet. It now checks that address/search submission normalizes and navigates, bookmark creation reaches the GeckoView persistence API, bookmark selection opens the saved URL in the current or a new tab, tab creation/selection/closing and bulk-close actions are connected, tab long-press actions route to their handlers, the Home library exposes Bookmarks, and Exit updates foreground state before closing the Android activity.

These are static source integration checks. They improve regression detection but do not claim real taps or phone behavior have been simulated. The latest long-press implementation (Build #58) still requires phone acceptance for plain-page text, links and images. No Exit/lifecycle or screenshot-protection rewrite is included because those features were already implemented and the user reported them fixed.

Next grouped development work: add behavioral UI tests where the production widgets can be exercised without mocking the GeckoView platform surface; then address the locally maintained, signed threat-update pipeline without importing third-party filter lists. Keep the current YouTube choice-prompt handler and Build #57 pull-to-refresh behavior unchanged.


## 9. Native phishing-host heuristic hardening — 2026-12-18

The Android-side phishing heuristic now flags a known brand embedded in a deceptive left-hand subdomain (for example, a brand-looking label placed before an unrelated registrable-looking host) and brand tokens combined with extra words in the base label. The rule deliberately does not flag ordinary legitimate subdomains such as `login.paypal.com` or `secure.hdfcbank.com`.

Added native unit coverage for deceptive subdomains, brand-plus-extra-word base labels, and those legitimate-subdomain controls. This remains a heuristic signal, not a definitive phishing verdict; it supplements rather than replaces Safe Browsing and user caution. CI must compile and run the Android unit tests before this change is considered verified.


## 10. Build #70 verification and checkpoint — 2026-12-18

- Branch: `ghostleaf-build52-side-by-side-test`
- Source commit: `8d6cb57ad1ca584a2e8adb1df1a168c999e9f551`
- Workflow run: `50262606862`
- Build job: `155024766548` — success.
- Signing/artifact job: `155028116709` — success.
- Engine-check job: skipped as expected for a push build.
- Source generation and Android configuration: passed.
- GhostLeaf-owned tracker-rule validation: passed.
- Pull-to-refresh regression guard: passed.
- Generated request-filter runtime tests: passed.
- Invisible bidi-control scan: passed.
- Flutter/Dart static analysis: passed.
- Expanded GhostLeaf UI integration contracts: passed.
- Dart tests: passed.
- Native Kotlin security-policy tests, including deceptive-brand-domain cases: passed.
- Android release-mode split-ABI APK compilation: passed.
- Artifact upload and SHA-256 checksum generation: passed.

Artifacts:
- `GhostLeaf-Test-70` — artifact ID `17211752484`, retained through 2027-01-17.
- `pre-sign-apks` — artifact ID `17211845890`.
- `debug-symbols` — artifact ID `17211806003`.

APK variants inside `GhostLeaf-Test-70`:
- `GhostLeaf-Test-2.1.0-arm64-v8a-DEBUG-SIGNED.apk` — 104 MB.
- `GhostLeaf-Test-2.1.0-armeabi-v7a-DEBUG-SIGNED.apk` — 101 MB.
- `GhostLeaf-Test-2.1.0-x86_64-DEBUG-SIGNED.apk` — 109 MB.

Signing limitation: the signing job logged that no keystore was configured and retained Flutter's DEBUG signature. This is acceptable for side-by-side testing only. Do not publish these APKs as production releases. Production signing requires a user-controlled release keystore and protected repository secrets, plus certificate pinning before tagged releases.

Device acceptance remains outstanding for the Build #58 webpage long-press menu and Build #59 top-bar Exit shortcut. Do not rewrite previously user-confirmed pull-to-refresh, YouTube choice prompts, Exit/Back/Home lifecycle, or screenshot protection unless a new reproducible defect is reported.

Next work:
1. Add focused Flutter widget tests for browser UI flows that can be tested without mocking the GeckoView platform surface.
2. Review a secure GhostLeaf-owned threat-update design (signature verification, rollback protection, expiry, atomic install and fail-closed behavior) before implementation; do not use third-party filter lists.
3. Keep the branch and working source isolated from LeafShield/main until an explicit, tested reconciliation plan exists.

## 2026-12-19 — Automatic Probe → Rules integration (first implementation)

- Repository: `analytiq101/verbose-spoon`
- Branch: `ghostleaf/automatic-probe-rules-integration`
- Base: known-good `ghostleaf-build52-side-by-side-test` at `e0376e2e2cfd486b98ebe23b3002396a62360a1b`
- Commits:
  - `3bf5e7f` — automatic third-party request observation, native learning bridge, confidence-based rule storage/enforcement, and Settings controls.
  - `836bd26` — include the isolated integration branch in the GhostLeaf build workflow.
- Files changed:
  - `tooling/generate-source.sh`
  - `.github/workflows/build.yml`
- Design:
  - Observe only third-party script, XHR, beacon and ping requests from normal tabs; never store page paths, query strings, cookies or headers.
  - Ignore same-site requests, private/local/IP hosts, protected government/education/banking domains, and common CDN/platform infrastructure.
  - Candidate evidence is separated by identity. Temporary identities are not persisted.
  - Automatic activation requires repeated cross-site evidence: at least five distinct sites including beacon/ping, or at least eight sites plus a tracking-like hostname and script/XHR evidence.
  - Learned rules are added to the existing identity-specific filter configuration. Existing allow exceptions take precedence, providing a one-tap false-positive escape.
  - Learning is enabled by default and can be paused in Settings.
- Verification:
  - Branch created from the known-good Build 70 commit; baseline branch was not changed.
  - GhostLeaf CI run `50439945083` was automatically queued after the integration commit. Build result and APK testing are pending.
  - No claim of runtime verification yet. The classifier thresholds and false-positive behavior require device testing.
- Known limitations / next checks:
  - Verify WebExtension background-to-content messaging on GeckoView Android.
  - Verify native port delivery, identity isolation, persistence after app restart, allow-exception precedence and live-tab refresh.
  - Exercise a synthetic multi-origin test fixture before relying on automatically learned rules.
  - Public-suffix handling is deliberately conservative but uses a small built-in compound-suffix set rather than a complete PSL; review before expanding deployment.
  - Settings shows learned rules and an Allow action; an allow exception overrides the learned rule.
- Verified checkpoint: source changes committed to isolated branch; build queued, not yet passed.
- Next task: inspect CI logs, fix compile/static issues, then test runtime discovery and blocking without touching the known-good branch.


## 2026-12-19 — Full security audit started

- Branch: `ghostleaf/security-hardening-audit`
- Audit base: `1ae01c7b4d9f1f721d3ca4e9ff39569aaffa8431` (successful Build #124 / run `50498534534`).
- Scope: generated Android manifest and network-security configuration; GeckoRuntime and GeckoSession policy; native navigation and permission delegates; WebExtension boundaries; uBlock Origin packaging/registration; identity storage and vault; downloads; MethodChannel entry points; workflow/build configuration and regression checks.
- Confirmed baseline protections: backup and device-transfer exclusions; cleartext disabled; system trust anchors only; strict TLS and HTTPS-only settings; GeckoView remote debugging/about:config disabled; default-deny web permissions; identity-scoped Gecko storage contexts and encrypted identity records; temporary identity data is not persisted.
- Finding GL-SEC-001 (privacy, medium): blocked-navigation events included the complete request URL, which could expose sensitive query parameters to UI/event consumers. **Fixed in this audit branch:** events now carry scheme, source host, destination host and reason, but not the full URL.
- Finding GL-SEC-002 (resilience, medium): the uBlock Origin install success callback did not handle a null extension result. **Fixed in this audit branch:** null now clears the in-progress flag and emits a degraded-security event rather than silently leaving installation marked as started.
- Automated source-contract checks added for the above fixes and the existing Android/Gecko security baseline.
- Not yet verified: this audit branch has not completed CI or device testing. Further review is still required for DNS rebinding / hostname-to-private-IP resolution, download resource limits and cancellation, encrypted-vault crash consistency and tamper handling, identity lock lifecycle, and WebExtension native-message input validation. Do not claim these areas are closed until code-level review and tests are complete.


## 2026-12-19 — Identity key cache hardening

- Finding GL-SEC-003 (high): identity lock deactivated sessions but left the decrypted identity data key in a reusable cache. The cache stored immutable `SecretKeySpec` objects and had no lock gate.
- Remediation in progress on `ghostleaf/security-hardening-audit`:
  - Cache now stores mutable key-byte arrays and returns independent `SecretKeySpec` instances.
  - `forget` and `forgetAll` overwrite cached bytes before removing them.
  - Added locked-identity gating so database key retrieval is rejected while locked.
  - On lock, tab state is captured and persisted before the key is locked/evicted; delayed persistence is skipped for locked identities.
  - Startup marks previously locked identities as key-locked; successful unlock clears the gate.
- Verification pending: CI, Kotlin compilation, regression tests, and device-level lock/unlock and crash-recovery testing.


## 2026-12-19 — Build #126 and follow-up security findings

- Branch: ghostleaf/security-hardening-audit
- Commit: db673a341f7a23d4850b9672b617978cf2955d1e
- Build #126 run: 50507761608 — success.
- Build job 155845007297: source generation, Android configuration, uBlock Origin packaging/registration, Probe/Rules integration, pull-to-refresh regression guard, generated request-filter runtime test, Flutter analysis, UI integration contracts, Dart tests, native Kotlin security-policy tests, split-ABI APK build and artifact upload all passed.
- Signing job 155847355975: success; signed APK artifact and checksums uploaded.
- Artifact: GhostLeaf-Test-126, ID 17318171418, SHA-256 archive digest 3823ef8072bc92681ce38d7fa008a8fe8abf0c36fb189c9ae2c06f54d242e5ea, expires 2027-01-18.
- Finding GL-SEC-004: vault index corruption/authentication failure was silently treated as an empty vault; replacement failure could remove the previous index. Fix prepared in the next grouped update: fail closed, flush unique temporary files, preserve previous index/blob on rename failure, and stage deletes for rollback.
- Finding GL-SEC-005: active download cancellation did not close active streams and native cancellation did not verify identity ownership. Fix prepared in the next grouped update: identity-bound active job registry, stream closure, byte-limit checks before write, and cleanup in finally.
- Finding GL-SEC-006: ordinary DNS hostnames are not resolved by current private-address checks; only local suffixes and literal IP forms are blocked. This is an open high-severity issue; simple preflight DNS lookup is not sufficient against rebinding or subresource races.
- Verified checkpoint: Build #126 green. The identity key cache hardening compiles and passes automated tests; real-device lock/unlock and crash recovery remain unverified.
- Next task: commit the vault/download remediation and source contracts as one change, run one grouped CI build, then investigate GeckoView-supported DNS/private-network enforcement. Do not merge this audit branch into the working baseline yet.


## 2026-12-19 — DNS resolution guard and download compatibility correction

- Added the Gecko WebExtensions dns permission and an asynchronous webRequest blocking guard. It resolves each HTTP(S) hostname using Gecko's own browser.dns.resolve API and rejects empty/error results or any returned local/private address. This covers main-frame and subresource HTTP requests at the extension layer.
- Expanded the generated request-filter runtime test with a mixed public/private DNS answer and DNS failure case. The test now awaits the Promise returned by the blocking listener.
- Preserved the existing download setting semantics: maxDownloadMiB = 0 means no fixed per-file cap. A positive configured value is enforced against Content-Length and before writing each stream chunk; negative values are rejected.
- Corrected the download filename regular expressions using Kotlin raw-string regexes to avoid over-escaping.
- Verification pending the grouped CI build and target-device confirmation. DNS cache/rebinding behavior remains open until device validation.


## 2026-12-19 — Build #128 and grouped follow-up

- Branch: ghostleaf/security-hardening-audit
- Commit: 0f5fb06dfdec75434020615fba700653424404ca
- Build #128 run: 50509993766 — full success, including sign-release.
- Automated results: source generation, uBlock packaging/registration, Probe/Rules integration, generated request-filter runtime tests (including mixed public/private DNS and DNS failure), Flutter analysis, UI contracts, Dart tests, native Kotlin security-policy tests, split-ABI release APK build, signing, checksums and artifact upload all passed.
- Artifact: GhostLeaf-Test-128, ID 17318761939, expires 2027-01-18; SHA-256 archive digest 0c3019ad31160a2b39995c9d5490c4c2c4984aba56a634ce763e871076dd1c95.
- Follow-up findings GL-SEC-007 to GL-SEC-009 are remediated in the next grouped change: plaintext staging cleanup, download socket IP pinning, and locked-identity cancellation.
- DNS follow-up: handle Tor's documented remote-SOCKS-DNS error, cover WS/WSS, and evaluate GhostLeaf's own block rules before DNS resolution. Cross-extension uBO ordering and main Gecko socket rebinding remain open device-test items.
- Verified checkpoint: Build #128 green. Build #127 was automatically cancelled when Build #128 superseded it; no artifact from #127 is a candidate.
- Next task: run one grouped CI build for the follow-up fixes, then device-test Tor browsing, public websites, YouTube filters, session downloads/cancellation, identity lock, vault import failure and DNS rebinding.


## 2026-12-19 — Build #129 failure and correction

- Commit: 6c91737706bb467b70d8fa941febd6b85b537ec5
- Build #129 run: 50510818279 — failed at Analyze Dart source; no APK was produced.
- Exact failure: the Dart cascade expression using an unparenthesized arrow callback for HttpClient.findProxy caused subsequent cascade setters to be parsed against the callback's String return value (connectionTimeout, idleTimeout and autoUncompress undefined for String).
- Correction: parenthesized the direct-proxy callback before continuing the HttpClient cascade. No unrelated source changes were made for this failure.
- Supply-chain review: Gradle 9.6.0 distribution and wrapper JAR were not checksum-pinned; Pub direct dependencies used ranges and no lockfile was committed; GeckoView uses 162.+. This change pins Gradle distribution and wrapper JAR checksums from the official Gradle release-checksums page and pins direct Pub dependency versions. The full Pub lockfile, exact GeckoView patch version and Gradle transitive dependency verification remain open.
- Next verification: Build #130 must pass Dart analysis, source contracts, tests, Kotlin security tests, APK build and signing.


## 2026-12-19 — Gradle checksum workflow quoting correction

- Commit 89d6386259fe5bddb0b0c9f024cc7b579278c9a4 added Gradle checksum pins and exact direct Pub dependency versions, but review found the generated workflow contained over-escaped newline and shell continuation characters.
- Corrected those workflow literals in the next commit before treating the checksum step as verified. Build #130 was superseded; it is not a valid test checkpoint.


## 2026-12-19 — Wrapper newline literal correction

- The previous workflow correction still represented the Python newline separator with two literal backslashes. Replaced it with chr(10) to make the properties file formatting unambiguous.
- The workflow run for the superseded commit is not a verification checkpoint; wait for the new run.


Workflow correction: wrapper.properties line endings now use chr(10); previous superseded workflow commits are not verification checkpoints.


## 2026-12-19 — Gradle wrapper JAR endpoint correction

- Build #133 run 50511397347 failed in Generate Android scaffold because services.gradle.org returned HTTP 404 for the assumed gradle-9.6.0-wrapper.jar URL.
- Removed the unsupported wrapper JAR download/checksum command. Kept the official Gradle 9.6.0 binary distribution SHA-256 in distributionSha256Sum, which the Gradle Wrapper itself verifies.
- The wrapper JAR remains inherited from the Flutter 3.50.0 scaffold. Its independent checksum is explicitly open rather than falsely reported as verified.
- Next build must verify the corrected scaffold step, Dart analysis, tests and APK signing.


## 2026-12-19 — Build #134 workflow regression

- Build #134 run 50511612209 — failed in Prepare pinned uBlock Origin before source analysis. The previous workflow cleanup removed the leading curl command from the uBO XPI download line; the following URL was interpreted as a shell command (exit 127).
- Restored the explicit curl invocation. Gradle distribution checksum insertion and verification had already passed in this run.
- No APK was produced; Build #135 is the next valid verification attempt.


## 2026-12-19 — Build #135 source-contract mismatch

- Build #135 run 50511803170 — failed at Verify GhostLeaf UI integration contracts after generated request-filter runtime tests and Dart analysis passed.
- Only failing check: direct download sockets pin the checked DNS address. The source contract expected client.connectionFactory/client.findProxy assignments, while the implementation correctly uses HttpClient cascade sections.
- Corrected the contract to inspect the actual cascade expressions. No application code change required; Build #136 is the next verification attempt.


## 2026-12-19 — Build #136 failure and follow-up hardening

- Build #136 run: 50512070740 — passed Gradle distribution checksum download, source generation, DNS runtime tests, Flutter analysis, UI contracts and Dart tests, then failed compiling generated MainActivity.kt.
- Exact failure: unresolved reference IOException in the new purgeStaleTemp method-channel handler. The generated MainActivity import block had java.io.File but not java.io.IOException.
- Correction: add the missing java.io.IOException import.
- Additional audit findings: IPv6 transition/special-use address policy mismatch across native, Dart and WebExtension layers; identity teardown only canceled Gecko-session downloads and did not reliably delete partial plaintext files for standard HttpClient downloads.
- Remediation: align IPv4/IPv6 classifications and tests; make identity teardown cancel all unfinished downloads and delete partial staging under the I/O lock.
- Next verification: Build #137 must pass Kotlin compilation/tests, all Dart checks, APK build and signing.


## 2026-12-19 — Build #137 analyzer failure and correction

- Build #137 run 50513136239 — passed scaffold/checksum, uBO packaging, source generation and expanded WebExtension address runtime tests, then failed Analyze Dart source.
- Exact errors: _Mutex has no synchronized() method at the new cancellation/cleanup call sites.
- Correction: use the existing _Mutex.run() API consistently in the download cancellation path and source contract.
- No APK was produced; Build #138 is the next verification attempt.


## 2026-12-19 — Build #138 green checkpoint

- Branch: ghostleaf/security-hardening-audit
- Commit: 672c515993bc2f941794fadfbf8cce3b792809ee
- Run: 50513367042 — completed success, including build and sign-release jobs.
- Tests: generated DNS runtime tests; Flutter analyze; UI/source contracts; Dart tests; native Kotlin security-policy tests all passed.
- Build: split-ABI release APKs compiled; apksigner signing and checksum generation passed.
- Artifact: GhostLeaf-Test-138, ID 17319973270, archive SHA-256 b72059649d69e3c0a4c0fa8d510fcf52498fc524dfe96e42fa4c8297ece47450, expires 2027-01-18.
- Artifact location: https://github.com/analytiq101/verbose-spoon/actions/runs/50513367042
- Verified checkpoint: Build #138 green.
- Next task: Build #139 verifies cancellation retry-stop and Tor DNS error-name handling, then perform target-device testing.


## 2026-12-20 — uBlock Origin dashboard integration

- Branch: ghostleaf/security-hardening-audit
- Starting verified checkpoint: Build #141, commit 4716e68ba4b6bd90c52f086539c101c5b3a9d39c, workflow run 50538424980 (success).
- Planned files: tooling/patch-ublock-dashboard.py; tooling/prepare-ublock-origin.py; tooling/verify-ui-contracts.py; .github/workflows/build.yml; generated Kotlin/Dart outputs are patched during the workflow.
- Design: register GeckoView AddonManagerDelegate before bundled extension installation; accept dashboard metadata only from the exact uBlock Origin extension ID after onReady; require moz-extension scheme, identical authority, no credentials/port, and /dashboard.html; allow same-origin extension navigation only; keep ordinary website navigation checks intact; expose dashboard through an identity-scoped native tab method.
- Settings: replace the misleading unsupported third-party-extension tile with a uBlock Origin dashboard action for managing filter lists and custom rules.
- Verification: workflow static contracts will check manifest options_ui, extension ID, readiness callback, trusted origin, native bridge, Flutter API and Settings action. Full CI/APK build is intentionally deferred until the grouped patch is committed.
- Current status: implementation batch prepared; not yet committed or device-tested.
- Next task: run grouped static validation, commit atomically, then execute one full workflow.


## 2026-12-20 — uBlock Origin dashboard contract-check correction

- Build #142 (run 50541387481) executed the dashboard patch step, then failed 54/56 UI contracts.
- Root cause: two verifier assertions searched the Python patcher's escaped Kotlin string literals as though they were unescaped generated Kotlin. The dashboard patch itself contained the expected onReady callback, exact extension ID, scheme, authority and dashboard path.
- Correction: normalize escaped quote characters in the patch source before evaluating those two static contracts. No runtime navigation policy is weakened.
- Next: run the grouped build and proceed with everyday-use browser feature work only after this baseline is green.


## 2026-12-20 — Build #143 green; native webpage dialogs implementation

- Build #143 run `50550899676` — build job and release-signing job both completed successfully. Source generation, uBlock Origin packaging/registration/dashboard integration, Probe/Rules integration, request-filter runtime checks, Flutter analysis, UI contracts, Dart tests, Kotlin security-policy tests, split-ABI APK compilation, signing and checksums passed. The optional `engine-check` job was skipped.
- Verified starting commit: `17e1f61e41fc021523999a2ee733da3c05bd64a3`.
- Source audit confirmed that the native GeckoSession PromptDelegate previously handled only ChoicePrompt. JavaScript `alert()`, `confirm()` and `prompt()` did not have app-provided UI.
- Implemented native Android dialogs for alert, confirm and text prompts in the generated GeckoSession PromptDelegate. Dialog text/default input is length-limited; cancellation dismisses or returns the negative response; if the Activity is unavailable, prompts fail closed safely.
- Preserved the existing ChoicePrompt implementation unchanged to protect the working YouTube MENU/MULTIPLE filter-menu behaviour.
- Added static UI contracts for prompt response and cancellation handling.
- Not yet verified on a physical device. Website dialog behaviour and keyboard/input handling still require device testing.
- Remaining everyday-use gaps confirmed by source audit: native file upload picker, full-screen video chrome handling, safe UPI/external-app handoff, optional HTTP mode, and PiP/background-audio integration. Existing native share actions are present, but Web Share API support is not yet verified.
- Next: commit this grouped prompt implementation, run one full CI workflow, then continue with file upload and media lifecycle integration.

## 2026-12-20 — Build #144 green; file upload and external-app handoff implementation

- Build #144 run `50552217591` — build job and release-signing job both completed successfully. Source generation, uBlock Origin packaging/registration/dashboard integration, Probe/Rules integration, generated request-filter runtime checks, Flutter analysis, UI contracts, Dart tests, native Kotlin security-policy tests, split-ABI APK compilation, signing and checksums passed. The optional `engine-check` job was skipped.
- Verified starting commit: `9e632fd788b2f595317ffae4d5785e7f10a3cbbc`.
- Implemented GeckoView `FilePrompt` handling using Android's system document picker. Single and multiple file selection use `ACTION_OPEN_DOCUMENT`; directory selection uses `ACTION_OPEN_DOCUMENT_TREE`; MIME filters are respected where provided. Picker cancellation, duplicate pending requests, launch errors and app teardown dismiss the prompt rather than leaving the page waiting.
- Implemented restricted external handoffs for UPI payment links, telephone dialler, SMS, email and geo links. All require a user gesture; UPI links require the `upi://pay` host and a syntactically valid VPA. Only explicit Android actions are created; arbitrary `intent:` URIs and untrusted intent extras remain blocked.
- Added static contracts for file picker completion/cancellation and external URI restrictions.
- The working YouTube ChoicePrompt logic and webpage JavaScript dialog handling were not changed.
- Verification pending Build #145 and physical-device tests. File-provider URI access, multiple-file selection, UPI app resolution and cancellation behaviour must be exercised on the Android 13 device.
- Remaining gaps: full-screen video chrome handling, optional HTTP mode, PiP/background audio, and Web Share API confirmation (native page/link share actions already exist).
- Next: run one grouped CI build, then implement full-screen and PiP/media lifecycle support.

## 2026-12-20 — Build #145 Kotlin escape correction

- Build #145 run `50553109656` — generated source, uBlock Origin steps, Probe/Rules integration, request-filter runtime, Flutter analysis, UI contracts and Dart tests passed; native Kotlin compilation failed before APK creation.
- Exact compiler error: unsupported escape sequences in the generated `Tabs.kt` email-address control-character check (`'\\r'` and `'\\n'` were emitted with an extra backslash).
- Corrected the validation to reject CR/LF and other control characters using numeric character codes, avoiding nested shell/Kotlin escape ambiguity. No external-scheme allowlist or URI validation was weakened.
- Next: run the grouped build again; verify native Kotlin tests and release APK compilation before continuing.

## 2026-12-20 — Build #146 green; webpage fullscreen integration

- Build #146 run `50553609112` — build job and release-signing job both completed successfully after the Build #145 Kotlin escape correction. File picker and external handoff source contracts, Flutter analysis, Dart tests, native Kotlin tests, APK compilation, signing and checksums passed. The optional `engine-check` job was skipped.
- Verified starting commit: `f08917ed2c72ec3d2f588fd13b571053a3e04074`.
- Added GeckoSession ContentDelegate fullscreen handling. Android status/navigation bars enter immersive mode with transient swipe reveal; Flutter hides its browser top bar, warning banners, progress bar and bottom navigation while page fullscreen is active.
- Added a Back action that asks Gecko to exit page fullscreen before normal browser Back/Exit behaviour. Fullscreen state is scoped to the active identity and selected tab.
- Added static contracts for the native callback, system bars, Flutter chrome visibility and Back exit route.
- Not yet verified on a physical device. Test YouTube/video fullscreen entry/exit, orientation, swipe-to-reveal system bars, Back handling and returning to browser controls.
- Remaining everyday-use gaps: PiP, robust background audio when the app itself is backgrounded, optional HTTP mode, and Web Share API confirmation. Native page/link share actions already exist.
- Next: run one grouped build, then implement GeckoView PiP with a separate protected Activity and keep-active lifecycle; follow with device tests.

## 2026-12-20 — Build #147 green; GeckoView picture-in-picture implementation

- Build #147 run `50554518654` — build job and release-signing job both completed successfully. Fullscreen callback wiring, immersive system-bar handling, Flutter chrome visibility and Back exit contracts passed, along with Flutter analysis/tests, Kotlin security-policy tests, release APK compilation, signing and checksums. The optional `engine-check` job was skipped.
- Verified starting commit: `94f2550d772314036dff74a7a2210993c814833f`.
- Implemented GeckoView's session PiP delegate using the Gecko-generated placement token and a dedicated Android PiP Activity in its own task. The Activity hosts the cloned GeckoSession, enters native Android PiP mode, and returns to the browser when expanded or dismissed.
- The source session is kept active while its video is shown in PiP and released/deactivated correctly when the PiP window closes. Closing a tab or hiding/locking an identity closes its PiP window.
- PiP Activity is non-exported, excluded from Recents, declared PiP-capable, and inherits screenshot protection by setting FLAG_SECURE when the browser setting is enabled.
- Added static contracts for token-based session cloning, keep-active cleanup, manifest isolation and screenshot protection.
- Verification pending Build #148 and physical-device tests. Test video PiP entry, expansion, dismissal, tab switching, identity switching/locking, source-tab closure and screenshot protection.
- Remaining everyday-use gaps: optional HTTP mode, robust background audio when the app itself is backgrounded, and Web Share API confirmation. Native page/link share actions already exist.
- Next: run the grouped build and then implement a properly scoped HTTP opt-in; do not weaken HTTPS defaults or private-network protections.

## 2026-12-20 — Build #148 PiP contract false negative corrected

- Build #148 run `50555387978` — source generation, uBlock Origin, Probe/Rules, request-filter runtime, nested-scroll guard, Flutter analysis and Dart analysis passed. UI contracts reported 65/66 because the PiP keep-active assertion expected a literal method chain without Kotlin safe-call syntax; the implementation uses `sourceSession?.getSessionPictureInPicture()?.setKeepActive(true)`.
- This was a verifier false negative, not a Kotlin compile failure; native compilation and APK build were skipped after the contract gate.
- Corrected the assertion to check the actual `setKeepActive(true)` and `setKeepActive(false)` calls while retaining checks for the Gecko PiP exit and tab/identity teardown paths.
- Next: rerun the full grouped build and verify Kotlin compilation, PiP Activity manifest, release APK, signing and checksums.

## 2026-12-20 — Build #149 green; optional HTTP browsing implementation

- Build #149 run `50555550805` — build job and release-signing job both completed successfully after correcting the PiP keep-active source-contract assertion. PiP manifest/source contracts, Flutter analysis/tests, native Kotlin tests, release APK compilation, signing and checksums passed. The optional `engine-check` job was skipped.
- Verified starting commit: `9d11385406701cd7aa2c4f9ff1d5b124a9c583df`.
- Added an opt-in `Allow HTTP sites in normal identities` setting, default OFF, with a warning confirmation explaining that HTTP traffic is unencrypted.
- When enabled, GeckoView uses `HTTPS_ONLY_PRIVATE`: regular identities may visit HTTP sites, while temporary/private identities remain HTTPS-only. Tor and Banking-only modes prevent enabling HTTP.
- Existing private/local-network address protections, DNS/private-network request checks, phishing checks, domain lock and mixed-content blocking remain in place. Android cleartext traffic and Network Security Config remain explicitly disabled; GeckoView's runtime HTTPS-only mode is the control being changed.
- Turning HTTP off restores `HTTPS_ONLY` and stops/blanks currently open HTTP tabs so they cannot continue browsing unencrypted pages.
- Added source contracts for default-off behaviour, private-only HTTPS, restrictions and UI confirmation.
- Verification pending Build #150 and physical-device tests. Specifically verify a public HTTP site loads only in a normal identity after opt-in; it remains blocked in private identities, Tor and Banking-only modes; local/private IPs and DNS-rebinding targets remain blocked; disabling HTTP blanks open HTTP tabs.
- Remaining everyday-use gaps: robust background audio when the app itself is backgrounded and Web Share API confirmation. Native page/link share actions already exist.
- Next: run one grouped CI build; then audit Android background media lifecycle and Web Share API support.

## 2026-12-20 — HTTP mode follow-up hardening

- Follow-up source audit found that turning Tor or Banking-only mode on after enabling HTTP needed to update the already-running GeckoRuntime, not merely block new top-level HTTP navigations.
- Updated both settings setters to switch the live runtime back to HTTPS-only immediately when either stricter mode is enabled, and restore the saved HTTP preference only when both modes are off.
- Added an explicit UI guard and message when HTTP is unavailable under Tor or Banking-only mode.
- Fully qualified GeckoRuntimeSettings in Core to avoid a cross-file import/compile error.
- This is part of the same HTTP opt-in feature batch; the next CI run will validate the combined implementation.

## 2026-12-20 — Build #151 dashboard patch compatibility fix

- Build #151 run `50556638800` — Android scaffold and source generation passed; uBlock Origin download checksum, package preparation and runtime registration passed. The existing dashboard patch then failed because its navigation-policy anchor expected the old HTTPS-only expression and did not recognize the newly added HTTP opt-in condition.
- The failure occurred before Flutter analysis, Kotlin compilation or APK generation. It was a patch-script compatibility issue, not a test result for HTTP functionality.
- Updated `patch-ublock-dashboard.py` to insert the trusted uBlock extension origin into the new HTTPS/optional-HTTP expression without weakening the scheme gate or exact extension-origin validation.
- Added a regression contract to ensure the uBO allowlist composes with the optional HTTP condition.
- Next: rerun the full workflow and verify the dashboard patch, HTTP policy, Kotlin compilation and signed APK.

## 2026-12-20 — Build #152 Dart dependency correction

- Build #152 run `50556796264` — dashboard patch compatibility, settings-store generation patch, Probe/Rules integration, request-filter runtime tests, Flutter package resolution and workflow bidi scan all passed. Dart analysis then failed with three `Undefined name 'GeckoApi'` errors in generated `lib/services/settings_store.dart`.
- Root cause: the new live HTTP-mode setters in AppSettings referenced GeckoApi without importing its service file.
- Added the same-directory `gecko_api.dart` import to the generated SettingsStore source and added a CI contract for it. GeckoApi does not import SettingsStore, so this introduces no circular dependency.
- Next: rerun the complete workflow; verify Dart analysis, HTTP settings contracts, Kotlin compilation, APK build and signing.

## 2026-12-20 — Build #153 UI contract updates for optional HTTP

- Build #153 run `50557009970` — Dart analysis passed after the SettingsStore import fix. UI contracts then failed 3/73: the old HTTPS-only assertion expected a fixed HTTPS_ONLY builder value, the new HTTP-disable assertion expected an outdated expression form, and the uBO/HTTP composition assertion retained escaped quotes after the dashboard patch normalizer had already removed them.
- Updated the checks to validate the actual policy: HTTPS_ONLY remains the default fallback, HTTPS_ONLY_PRIVATE is selected only for the explicit normal-identity HTTP opt-in, strict TLS remains enabled, disabling HTTP blanks active HTTP tabs, and the uBO allowlist composes with the HTTP condition.
- No production source was weakened or changed in this correction.
- Next: rerun full CI and confirm all UI contracts, Dart/Kotlin tests, release APK and signing pass.

## 2026-12-20 — Build #154 rate limit; Web Share API implementation

- Build #154 run `50557164320` — uBlock dashboard patch, source generation, UI contracts, Flutter analysis and all Dart tests passed. Native Kotlin security-policy tests were blocked while resolving a Gradle dependency from Maven Central with HTTP 429 (rate limited); APK compilation and signing were not reached.
- Added GeckoView `SharePrompt` handling for the Web Share API. GhostLeaf builds a text-only Android Sharesheet request from the page's share text and HTTP(S) URL, with length limits and no arbitrary intent extras.
- The Web Share promise reports SUCCESS only after Android's chosen-target callback, ABORT when the chooser is cancelled, and FAILURE when launch/selection fails. The chooser receiver is explicit and non-exported.
- Outstanding share prompts are aborted on Activity-result cancellation and Core teardown. Existing native page/link share actions remain available.
- Added CI contracts for the Gecko SharePrompt, Android chooser callback and success/abort/failure outcomes.
- Background audio remains unverified: source inspection confirms tab switching does not deactivate other Gecko sessions and app backgrounding does not explicitly deactivate normal identities, but GeckoView may deactivate the view-backed session when Android detaches its surface. Device playback testing is still required; do not claim full background audio support yet.
- Next: wait for Maven rate limiting to clear, then run a grouped CI build including Web Share and HTTP opt-in. After that, investigate whether a media playback foreground service is required for reliable background audio.

## 2026-12-20 — Build #156 HTTP compile fix

- Build #156 run `50557668287` — Gradle dependency caching prevented the earlier Maven 429; source generation, uBlock dashboard integration, all UI contracts, Flutter analysis and all Dart tests passed. Native Kotlin compilation then failed in generated `Tabs.kt`: the Probe/background-tab patch still called the old `safeUrl(url)` signature after HTTP validation became identity-aware.
- Updated `patch-probe-rules-ui-and-background-tabs.py` to retain the identity returned by `ids.open(identityId)` and pass it to `safeUrl(url, identity)`. This ensures background tabs obey the same normal/private identity HTTP policy as foreground tabs.
- Added a source contract for the background-tab URL validation path.
- Next: rerun the grouped build; confirm Kotlin compilation, native tests, release APK, signing and checksums.

## 2026-12-20 — Build #157 Maven mirror fallback

- Build #157 run `50558234790` — Gradle caching, source generation, uBlock/Probe/Rules integrations, all UI contracts, Flutter analysis and Dart tests passed. Native Kotlin security-policy tests again failed while Robolectric attempted to download `org.robolectric:android-all-instrumented:16-robolectric-13921718-i7` from repo1.maven.org, which returned HTTP 429.
- Added Google's hosted Maven Central mirror `https://maven-central.storage-download.googleapis.com/maven2/` ahead of the existing Mozilla Maven repository in the generated Android project repositories. The normal Maven Central repository remains available as the fallback from the Flutter/Gradle scaffold.
- Added a contract ensuring the mirror is present in generated Gradle configuration.
- No production browser behaviour changed in this infrastructure fix.
- Next: run the grouped build and confirm the Robolectric dependency resolves from the mirror, then complete Kotlin tests and release APK signing.

## 2026-12-20 — Build #158 green; background audio service implementation

- Build #158 run `50558609812` — Gradle caching and Maven Central mirror worked. Source generation, uBlock Origin preparation/registration/dashboard integration, Probe/Rules integration, request-filter runtime checks, Flutter analysis, all UI contracts, Dart tests, native Kotlin security-policy tests, split-ABI release APK build, signing, checksums and artifact uploads all passed. The optional `engine-check` job was skipped.
- Verified build commit: `e3c50e4a781f54de3f0190adfc3b10ba0079559f`.
- Added Gecko `MediaSession.Delegate` integration and an Android media-playback foreground service with a media notification, play/pause/stop controls, lock-screen media session, metadata/position updates and system audio-focus routing.
- Normal identities now use `suspendMediaWhenInactive(false)`, allowing media to continue when GeckoSession is inactive; private/temporary identities keep `suspendMediaWhenInactive(true)` and do not start the background service.
- Closing a tab or deactivating/locking its identity stops its background media service. Switching tabs within the same identity continues to preserve the active media session.
- Added the Android mediaPlayback foreground-service permissions and non-exported service declaration. Notification visibility depends on Android's notification permission; foreground playback itself can continue if notification display is denied.
- Added static contracts for normal/private session media policy, service type, notification controls, audio focus and identity teardown.
- Verification pending Build #159 and physical-device tests. Test audio continuing after Home/app switch and screen-off, notification transport controls, headset/system audio focus, tab switching, identity switching/locking, private identity suspension and process/service teardown.
- Remaining device-verification items: file picker URI permissions, UPI handler selection, fullscreen/orientation, PiP entry/exit, optional HTTP behaviour, Web Share chooser results and background audio.
- Next: run the grouped build and inspect all everyday features for final device test checklist.

## 2026-12-20 — Background audio identity isolation follow-up

- Before triggering Build #159, reviewed the new media controller's identity-switch lifecycle.
- Corrected `MediaPlaybackController.bind`: switching to a different media session now pauses the previous session and stops its old foreground service before binding the new one. Binding a private/temporary identity always stops any existing background service; private playback remains foreground-only and suspends when inactive.
- This prevents a notification/service from continuing to control a previous normal identity after the active media owner changes to a private identity.
- Added a static contract for the identity-switch cleanup path. The first CI run for the background-audio batch will include this correction.

## 2026-12-20 — Build #160 Android media service import fix

- Build #160 run `50559643807` — source generation, all uBlock/Probe/Rules steps, Flutter analysis, UI contracts and Dart tests passed. Kotlin compilation failed only because the new media service imported `PlaybackState` from `android.media`; the correct Android class is `android.media.session.PlaybackState`.
- Corrected the import and added a CI contract preventing the wrong package from returning.
- No media-service behaviour changed in this correction.
- Next: rerun grouped CI and verify Kotlin tests, release APK build, signing and checksums.

## 2026-12-20 — Build #161 green; device acceptance and media permission

- Build #161 run `50559983036` — corrected Android PlaybackState import compiled successfully. All 73 UI contracts, Flutter analysis, 80 Dart tests, native Kotlin security-policy tests, split-ABI release APKs, signing, checksums and artifact uploads passed. `engine-check` was skipped.
- Added a one-time Android 13+ notification permission request when ordinary-identity background audio first starts, so users can see media controls. If denied, playback may still continue but notification visibility is limited by Android.
- Added `GHOSTLEAF_DEVICE_TEST_CHECKLIST.md` covering file upload, page dialogs, YouTube filters, fullscreen, PiP, UPI handoff, optional HTTP, Web Share, background audio, identity teardown, navigation gestures and protection controls.
- Build success confirms compilation and automated tests, not physical-device playback or external-app behaviour.
- Next: user/device acceptance testing against the checklist; fix any reproducible failures in grouped changes.

## 2026-12-20 — Build #162 green; completion phase opened

- Branch: `ghostleaf/security-hardening-audit`
- Commit: `a1a420521bf479b80e62509a799f2999a081125e`
- Workflow run: `50560720919` — build and sign-release jobs completed successfully; optional engine-check was skipped.
- Build job passed source generation, uBlock Origin packaging/registration/dashboard integration, Probe/Rules integration, nested-scroll pull-to-refresh regression guard, generated request-filter runtime tests, Flutter analysis, 73 UI integration contracts, Dart tests, native Kotlin security-policy tests and split-ABI release APK compilation.
- Artifact: `GhostLeaf-Test-162`, ID `17339665134`, expires 2027-01-19; archive SHA-256 `0dda04f16fe4c7686008a4fc5e2f0d6091f4b5de4b41bda06ecee979e6d74478`.
- Signing qualification: the workflow's sign-release step explicitly copies DEBUG-signed APKs when `KEYSTORE_BASE64` is absent. A successful job is not evidence of production signing; inspect certificate output and configure the user's release keystore plus `RELEASE_CERT_SHA256` before production release.
- User decision: retain uBlock Origin. No removal or replacement of uBO is authorized or planned.
- Completion review: DNS rebinding for main Gecko sockets, identity/vault/download runtime stress tests, uBO runtime acceptance, complete dependency reproducibility, actual widget behaviour coverage, target-phone acceptance and production signing remain open or partially verified.
- Created isolated branch `ghostleaf/completion-hardening-20261220` from the Build #162 commit. No application source or working browser behaviour was changed in this documentation checkpoint.
- Next: add focused automated tests and resolve code-level security gaps in grouped, test-backed changes; then complete the physical-device checklist and production signing. Preserve YouTube ChoicePrompt MENU/MULTIPLE, pull-to-refresh, webpage long-press, Exit/Back and screenshot protection.


## 2026-12-20 — Completion register and first behavioural UI tests

- Added `GHOSTLEAF_COMPLETION_REGISTER.md` with the Build #162 verified baseline, task-by-task completion evidence, open security findings, release gates and definition of complete.
- Updated `GHOSTLEAF_DEVICE_TEST_CHECKLIST.md` to target Build #162 / run `50560720919`; retained all device-only checks and added the test-artifact signing warning.
- Added three Flutter widget tests to the final generated-source section in `tooling/generate-source.sh` for BookmarksScreen: empty state and identity scoping; selected bookmark URL return; and delete followed by list refresh.
- Commit `e4e8aacfa1e3c92496e8228643b350888f43aa23` contains the grouped register/checklist/development-log and widget-test changes on `ghostleaf/security-hardening-audit`.
- CI status: no workflow run was returned for this API-created push commit. The tests are added but **not yet executed**; do not mark them green. The branch workflow has a manual-dispatch option, but this connector does not expose a workflow-dispatch action.
- No browser runtime code, uBO integration, YouTube ChoicePrompt, refresh behaviour, webpage long-press implementation, Exit/Back lifecycle or screenshot protection was changed.
- Next: run the existing GhostLeaf workflow once against this commit, fix any widget-test/build issues, then continue security/dependency hardening in a single grouped batch.


## 2026-12-20 — Dependency-resolution evidence capture added

- Updated `.github/workflows/build.yml` to capture the generated `pubspec.lock`, `flutter pub deps --json`, Android `releaseRuntimeClasspath` dependency report and the resolved GeckoView artifact line.
- The workflow uploads these files as `GhostLeaf-Dependency-Audit-<run>` so the exact GeckoView 162.x patch can be verified before replacing the dynamic `162.+` selector. This does not guess or prematurely pin a version.
- This workflow change has not yet been exercised; the dependency artifact and lockfile are not yet verified or committed as release inputs.
- Keep uBO 1.77.4 and its packaging/dashboard integration unchanged.


## 2026-12-20 — GeckoView dependency pin and CI guard

- Inspected Build #171's `GhostLeaf-Dependency-Audit-171` artifact (run `50570466164`, artifact `17342604996`). Its resolved-version record reports GeckoView `162.0.20261214154921`; the dependency coordinate is published in the Mozilla Maven repository.
- Replaced the floating `162.+` GeckoView selector in all three generated Gradle dependency templates with the exact tested version `162.0.20261214154921`.
- Added a workflow assertion that the generated Android Gradle file contains exactly one dependency at that exact version and rejects a return to `162.+`.
- Updated `GHOSTLEAF_SECURITY_AUDIT.md` and `GHOSTLEAF_COMPLETION_REGISTER.md` to record the exact pin and remaining supply-chain work.
- Commits in this batch: `9d8eafd314dc8b63bab0f9e07e96d51226e89379` (generator pin), `007a454ba926cb2fd142ba3f3ac2b2f2f4c06492` (CI guard), `c40e82904c4cd1c17dc4bc5ce788428e80c3bfb5` (audit), `d35d7570e259569f2d76b431958d367fa412c90b` (register).
- Verification: pending a grouped CI run against the final batch commit. Do not mark green until the workflow finishes successfully. uBlock Origin 1.77.4 and browser runtime behaviour were not intentionally changed.
- Remaining supply-chain tasks: commit/enforce the captured `pubspec.lock`, add reviewed Gradle dependency verification metadata, and verify Android Gradle Plugin/Maven plugin provenance. Device acceptance remains outstanding.


- Guard review correction: changed the workflow's floating-selector rejection to a fixed-string match (`grep -Fq 'geckoview-omni:162.+'`) so it cannot be defeated by shell/regex escaping. The exact-version count check remains the primary assertion. This correction is included before the next CI validation.

 
## uBlock Origin 1.77.4 packaging repair — 2026-12-20
- Root cause found from Mozilla Bugzilla 1898002: GeckoView reports the same generic `Extension is invalid` error when required uBO localization assets are absent. The issue's follow-up identified Android AAPT's default `<dir>_*` ignore rule silently excluding `_locales`.
- Keep uBlock Origin 1.77.4, its engine, and the existing manifest compatibility edits. Do not remove `webNavigation` based on speculation.
- Generated Android Gradle config now overrides the AAPT ignore pattern while retaining the other default exclusions, so underscore asset directories (including `_locales`) are packaged.
- Preparation step now requires `_locales/en/messages.json`; build workflow checks the file is present inside every split APK.
- Fixed GeckoView exact-version guard to allow indentation while still requiring exactly one exact pinned dependency and rejecting floating selectors.
- Verification status: patch prepared for one grouped CI run. Device installation test remains required; CI packaging checks alone do not prove runtime install success.

 
## GeckoView dependency guard correction — 2026-12-20
- Build #179 exposed that the source generator emits three Android build-variant Gradle blocks, each containing the same exact GeckoView pin.
- The security guard incorrectly expected one declaration and stopped CI before uBO packaging.
- Corrected the guard to require exactly three exact pinned declarations and continue rejecting the floating `162.+` selector.
- No dependency version or browser runtime code changed in this correction.


## 2026-12-20 — uBlock Origin removed from the active build

- User-reported device issue: startup banner said uBlock Origin started but its dashboard URL failed strict origin validation and was disabled; user also reported an app crash.
- Decision: remove bundled uBO 1.77.4 rather than continue patching the failing dashboard integration.
- Removed from workflow: signed XPI download/checksum, package preparation, built-in extension registration, dashboard integration patch, and APK localization assertion.
- Removed uBO-specific UI/native contracts and obsolete preparation scripts; updated third-party notices and security audit.
- Preserved: GeckoView version pin, GhostLeaf-owned filtering/request runtime, Probe/Rules features, YouTube ChoicePrompt handler and browser UI architecture.
- GeckoView does support downloading a Mozilla-signed remote XPI through WebExtensionController.install(String), with an embedder permission prompt. This is a possible future optional add-on manager, not part of this removal commit.
- Verification: pending grouped CI run. Do not mark device acceptance complete until the new APK is installed and exercised on the target phone.


## 2026-12-20 — YouTube playback across tab switches

- User reports YouTube pauses when switching to another tab and requires pressing Play again.
- Investigation found a single-owner Android media controller and a Gecko media-session onActivated callback that called MediaPlaybackController.bind. That bind pauses the previous session when a different session activates. Activation alone is not proof that a new tab started playback.
- Correction: only the Gecko onPlay callback may claim the media-notification owner. onActivated no longer replaces the currently playing session. The tab-switch guard also continues to remove setActive(false) from ordinary tab selection.
- Added a UI contract asserting activation cannot steal media ownership and actual playback start still binds the session.
- YouTube ads: current request filtering is primarily hostname-based. Known third-party ad hosts are covered, but YouTube can deliver in-stream ads through shared first-party media infrastructure. Blocking the entire shared media host would also break ordinary video. A targeted URL-pattern/request-type policy needs real observed request evidence before it can safely be enabled.
- Verification: pending one grouped CI run and user device playback test. No claim of YouTube ad blocking is made yet.

## 2026-12-20 — Build #186 success and LeafShield source-of-truth extraction

Build #186 completed successfully. The generated request-filter runtime, Dart analysis, UI integration contracts, Dart tests, native Kotlin security-policy tests, split-ABI APK build and artifact upload passed. The `pre-sign-apks` artifact was published (ID 17370845207). The first-party NSFW domain seed is being separated into `leafshield/nsfw-domains.txt` and injected by the generator after strict syntax/uniqueness checks, making that file the source of truth rather than duplicated inline rules. Follow-up CI adds explicit adult-category toggle tests, download-offer URL redaction tests and static source-contract checks for session cap and identity lock teardown. Device testing remains pending.


## 2026-12-20 — Download cancellation and destructive-wipe ordering

Hardened download teardown after identifying a race between active downloads and identity/vault destruction. Native Gecko download jobs now signal completion through a latch; `dropAll()` closes active streams and waits up to five seconds. Quick Panic and Erase Everything await Dart `DownloadManager.cancelAll()` before calling native panic, and native panic aborts rather than proceeding if Gecko cleanup times out. App exit records timeout. CI includes source-contract checks for the wait barrier and UI ordering. Build #187 is running; device acceptance remains pending.


## 2026-12-20 — Build #188 success and Probe privacy hardening started

Build #188 passed native source-contract checks, Dart analysis/tests, native Kotlin tests, split-ABI APK build and signed test artifact publication (`GhostLeaf-Test-188`). Native Gecko download cleanup now waits up to five seconds for active workers and aborts destructive identity operations if cleanup times out. Dart-managed downloads are cancelled before native Quick Panic/Erase Everything. Next implementation batch addresses previously identified Probe weaknesses: mixed-origin evidence aggregation, plaintext SharedPreferences evidence, identity lock/deletion lifecycle, explicit learned-rule dismissal and stale rules UI. Evidence is being made memory-only, confidence is evaluated per origin, and explicit allow/block actions suppress re-promotion. Build #189 pending.


## 2026-12-20 — Probe CI contract path correction

Build #189 stopped at the new static contract step because the workflow inspected `Browser.kt` for Probe logic that is generated into `Tabs.kt`. Corrected the CI check to use the actual generated file. No Dart or native compilation/tests ran in #189; the Probe implementation remains unverified until Build #190.


## 2026-12-20 — Probe request-pattern patch alignment

Build #190 passed the corrected source-contract step but failed in `patch-probe-request-evidence.py` because its legacy `origins`/`types` persistence anchor no longer matched the per-origin evidence model. Updated the patch script to persist bounded path patterns, query-key names and request counts alongside per-origin evidence. No full Dart/native test or APK build ran in #190; #191 will verify.


## 2026-12-20 — Probe candidate API and dismissal follow-up

Build #191 stopped at Dart analysis due a strict raw-type warning from the newly added custom-rule filter; changed the collection to a typed `List<Map<String, Object?>>`. The Probe integration script still read the removed plaintext learning preferences, so it is now aligned to the in-memory per-origin evidence map and enforces identity existence/unlock/temporary checks. Manual removal and upsert now maintain the `dismissedLearned` set so Probe promotion respects user choices. Build #192 pending.


## 2026-12-20 — Probe CI verification ordering correction

Build #192 stopped because the static check expected candidate API and request-pattern fields before the later Probe integration scripts had generated them. Moved those checks to immediately after the request-pattern patch step. The code generation and patch ordering remain unchanged; #193 will verify the completed pipeline.


## 2026-12-20 — Grouped GhostLeaf bug-fix batch (final CI pending)

- Branch: `ghostleaf/security-hardening-audit`.
- Build #194 checkpoint: run `50678568088` passed for commit `07059c01e6a4f875a7adba19b0d16622c57bb53c`; artifact `GhostLeaf-Test-194` (ID `17387363202`).
- GL-SEC-013: found that identity lock emitted its locked event before asynchronous tab persistence and key eviction completed. Added a lock-in-progress gate, blocked unlock while pending, and clear the gate only after the key cache is evicted. Lock-all now uses the same transaction for identities without a previous lock method.
- GL-SEC-014: found that Fast (public) downloads used the deliberately redacted origin instead of the original resource URL and did not attach the direct task to its identity. Removed that path; all accepted downloads use the original Gecko response token. Native start failures now mark the task failed, clear token ownership and attempt cancellation.
- Webpage context-menu security: removed the direct Android DownloadManager image action because it bypassed GhostLeaf's encrypted vault and policy checks. Added Copy image address and corrected image/media sharing to send text/plain URLs.
- Gesture regression: a second touch now cancels pull-to-refresh so pinch/zoom cannot trigger a reload.
- Added static regression contracts for all changes and expanded the device acceptance checklist.
- No workflow was started for an individual fix. One grouped final workflow is required after this commit.


## Final grouped verification trigger

- The complete source, regression-contract, audit-register and device-checklist batch is committed as `9cc857f4fbde42fa8bbde29c03a0ad75a158775b`.
- This documentation checkpoint requests the single final CI run for that complete batch; no individual-fix workflows are being started.


## 2026-12-21 — Builds #195/#196 verified; final concurrency audit batch

- Build #195: run [50679724514](https://github.com/analytiq101/verbose-spoon/actions/runs/50679724514), source commit 9cc857f4fbde42fa8bbde29c03a0ad75a158775b; build and sign-release jobs succeeded. Flutter analysis, UI contracts, Dart tests, native Kotlin tests, split-ABI APK compilation and artifact uploads passed. Artifact GhostLeaf-Test-195 (ID 17387393117).
- Build #196: run [50679751009](https://github.com/analytiq101/verbose-spoon/actions/runs/50679751009), documentation-only commit 76d6b4260ea7f9a31814a3e201a21b992fcb48e7; the same build/test/signing stages succeeded and GhostLeaf-Test-196 (ID 17388172749) was uploaded. This duplicated the #195 application source verification; no application source changed between those builds.
- Both signing jobs explicitly reported that no production keystore was configured and retained Flutter DEBUG signatures. These are test APKs, not production-signed releases. The optional engine-check job was skipped in both runs.
- Deeper review confirmed GL-SEC-015: setLock() mutated PIN and lock configuration outside the shared IdentityManager synchronization boundary. GL-SEC-016: concurrent verifyPin() calls could race failed-attempt and lockout state.
- Grouped remediation: serialize the full setLock() transaction; serialize verifyPin() and reject it while key eviction is pending; add generated-source regression contracts for both findings. Corrected the device checklist's stale Build #162 label to Build #194 and added PIN-lockout acceptance coverage.
- Review of the existing DNS/SSRF, vault, download cleanup, WebExtension message and UI action paths found no additional confirmed source defect in this pass. Existing runtime/device limitations remain open in the security audit.
- No workflow was started during this audit or fix preparation. The grouped changes are prepared in one commit; run exactly one final workflow after the full batch is committed.


## 2026-12-21 — Grouped filter startup and HTTP bridge hardening

- Repository: `analytiq101/verbose-spoon`
- Branch: `ghostleaf/security-hardening-audit`
- Previous verified checkpoint: Build #197, run `50682016521`, commit `6a679f6905c15bd189d076d3d980d3a1bc92fe6c`.
- Build #197 artifact: `GhostLeaf-Test-197`, artifact ID `17388891848`; the signing log confirms Flutter DEBUG signatures because no production keystore was configured. Not a production-signed APK.
- Files changed in this batch:
  - `tooling/generate-source.sh`: await GeckoView built-in extension installation before native boot completes; coalesce concurrent boot requests; propagate install/activation failure instead of allowing an unfiltered startup; allow retry on a later boot; inject the built-in content script into optional HTTP pages as well as HTTPS.
  - `tooling/verify-ui-contracts.py`: add regression contracts for the startup barrier and HTTP/HTTPS manifest coverage.
  - `GHOSTLEAF_SECURITY_AUDIT.md`: record GL-SEC-017 and remaining runtime verification.
  - `GHOSTLEAF_COMPLETION_REGISTER.md` and this log: record Build #197 and the grouped batch.
  - `GHOSTLEAF_DEVICE_TEST_CHECKLIST.md`: point physical acceptance at the latest test artifact.
- Design decision: do not expose a ready browser until the first-party request-filter extension is installed and private-browsing access is configured. A missing extension is a startup error, not a silent downgrade.
- Tests/results: source-anchor validation passed during batch preparation. Full generated-source contracts, Dart/native tests, APK build and signing are pending the single grouped CI workflow.
- Failure status: no workflow has been triggered for this batch; no build result is claimed.
- Next task: commit the complete grouped batch once source and documentation consistency checks are complete, then inspect the single final workflow result and artifact.


## 2026-12-21 — Build #198 verified; audit continuation checkpoint

- Repository: `analytiq101/verbose-spoon`
- Branch: `ghostleaf/security-hardening-audit`
- Source commit: `a604e5fcbf03403b5931a3c876661d65afa4c47f`
- Workflow: [Build #198 / run 50705334819](https://github.com/analytiq101/verbose-spoon/actions/runs/50705334819).
- Build and sign-release jobs completed successfully. Generated source, native/LeafShield contracts, exact GeckoView pin, Probe/Rules stages, request-filter runtime, Flutter analysis, UI contracts, Dart tests, native Kotlin tests, split-ABI APK compilation and artifact upload passed.
- Artifact: `GhostLeaf-Test-198`, ID `17397907993`. The signing workflow reported DEBUG signature fallback when no `KEYSTORE_BASE64` is configured; this is a test APK, not a production-signed release. Optional `engine-check` was skipped.
- Dependency audit artifact: `GhostLeaf-Dependency-Audit-198`, ID `17397104884`.
- The #198 result verifies the GL-SEC-017 startup barrier and HTTP/HTTPS content-script manifest source contracts in CI. GeckoView first-request installation ordering and HTTP page bridge behaviour still need phone verification.
- Documentation audit found stale device-checklist references to Build #197 and Build #194, and stale completion-register wording implying uBO remains integrated. Corrected the checklist to #198 and recorded that uBO was intentionally removed; GhostLeaf-owned filtering is the active implementation.
- No new application-source defect is declared by this documentation correction. No workflow was run for it.
- Next: continue reviewing generated security-sensitive source and the remaining dependency, DNS/rebinding, vault, identity lifecycle and download edge cases; batch confirmed source fixes and regression tests before the next single CI run.


## 2026-12-21 — Deeper vault and identity-database audit: GL-SEC-018 / GL-SEC-019

- Source reviewed: `tooling/generate-source.sh`, including generated `KeyVault`, `IdentityDb`, `IdentityManager` and `VaultManager` implementations.
- GL-SEC-018 confirmed: vault import's 1 MiB plaintext buffers and per-chunk decrypted arrays are not explicitly cleared; vault index plaintext is cleared only on the success path; identity DB plaintext arrays and PIN/HMAC derived arrays are also not consistently zeroized. Plan a scoped-buffer cleanup batch and tests for both normal and exceptional paths.
- GL-SEC-019 confirmed: `IdentityDb.dec()` catches all exceptions and returns an empty string. This hides AES-GCM authentication failure or corrupted ciphertext as ordinary empty data. Plan fail-closed error propagation and tests proving a failed read does not mutate the stored row.
- Both findings are source-review findings, not yet remediated or CI-verified. Build #198 does not cover them.
- No workflow was started. Continue reviewing before preparing the next grouped application-source batch.


## 2026-12-21 — Clear Identity Data cleanup audit: GL-SEC-020

- Reviewed the native `clearIdentityData()` path and its Flutter caller.
- Confirmed that Gecko session-context cleanup exceptions are swallowed, history/tab deletion runs asynchronously through `Io.run`, and the native method returns before that DB task completes. The Flutter caller then immediately reloads tabs and displays “Data cleared” on a successful MethodChannel return.
- This can misreport an unsuccessful cleanup and permits races with pending tab persistence. Recorded as GL-SEC-020 (high) with remediation and regression-test requirements in the security audit.
- No application source was changed and no workflow was run. Include this finding with GL-SEC-018 and GL-SEC-019 in the next grouped source/test batch.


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


## 2026-12-23 — Consolidated audit and grouped remediation batch prepared

- Repository: analytiq101/verbose-spoon
- Branch: ghostleaf/security-hardening-audit
- Latest completed workflow before this batch: Build #210 / run 51244345676, commit f040a76b8d731b4dad194cd264aa568c8e029e16. Build and sign-release jobs succeeded; optional engine-check was skipped. This run predates the changes below and does not verify them.
- Latest physical-device confirmations remain Build #206: install/launch, pull-to-refresh, webpage-content long-press context menu and YouTube All/Any time filter menus. User confirmed those results on Motorola Edge 20 Fusion / Android 13.
- Source changes committed in tooling/generate-source.sh:
  - GL-SEC-021: per-identity persistence locks and epochs; clear-data gates new identity access, invalidates delayed/queued tab writes, serializes history/title/tab writes with clear, and deletes history/tabs transactionally.
  - GL-SEC-022: one atomic SQLite row update for lock/PIN settings; rollback in-memory lock state on persistence failure; lockAll uses the same method.
  - GL-SEC-023: clear PIN comparison/pepper/HMAC output buffers and password vault blob plaintext byte arrays.
  - GL-SEC-024: obscure password input by default; fail closed on malformed vault data; persist candidate password list before committing in-memory state; surface save/delete errors.
  - GL-SEC-025: await tab persistence before acknowledging app background/explicit Exit; keep app open and report failure if tab persistence fails.
  - GL-SEC-020 improvement: database clear is awaited and serialized; UI explicitly says GeckoView cleanup was requested and completion cannot be confirmed. No claim of verified disk erasure.
- Added four Dart PasswordStore regression tests: malformed JSON does not become an empty vault; failed save does not mutate memory; failed delete preserves the entry; successful save commits after the write returns.
- Updated tooling/verify-ui-contracts.py with source contracts for lock-state atomicity, PIN/HMAC/blob cleanup, password-vault behaviour, clear-data serialization and awaited Exit persistence.
- Development record and security audit updated with GL-SEC-021 through GL-SEC-029. GL-SEC-026 download-finalization behaviour, GL-SEC-027 pending-wipe marker growth, GL-SEC-028 UI-thread download cleanup wait and GL-SEC-029 native regression-test gaps remain open/review items.
- This log is included in the grouped commit; its resulting workflow is the single comprehensive verification run.
- Next checkpoint: verify the single grouped workflow, inspect build/sign jobs and artifact, then device-test the new password, clear-data, lock/PIN, Exit persistence and fullscreen changes. Do not mark device tests passed from CI alone.


## 2026-12-23 — Lifecycle race caught during final review

- After the first grouped push, review of persistAllAwaited() identified a race: a delayed background-persistence callback could call appBackgrounded() after a newer resume event.
- Added appStateGeneration to Core. A newer foreground event invalidates the old callback; only the latest lifecycle generation may lock identities after persistence.
- This follow-up is part of the same remediation batch. Build #211 predates this guard and is not the final acceptance build; the next workflow will verify the corrected source.


## 2026-12-23 — UI verifier newline fix

- Build #213 reached the expanded UI contract step after source generation, native contracts, GeckoView pin and runtime checks passed. Dart analysis passed with one non-fatal info.
- The verifier failed at line 446 because the new Kotlin method search used a double-escaped newline. Corrected the Python string to search for the actual newline.
- Dart tests, native Kotlin tests and APK build did not run in #213. The next workflow is required to verify them; no APK was produced.


## 2026-12-23 — Kotlin compile correction

- Build #214 passed source generation, native/UI contracts, Flutter analysis and the four new PasswordStore Dart regression tests.
- Kotlin compilation found that Reply.fail takes an error code and message, not an Exception. Updated the app-state persistence failure callback to return TAB_PERSIST_FAILED and the exception message.
- Updated the verifier contract to check the actual method signature. No APK was produced by #214; the corrected source needs one more comprehensive run.


## 2026-12-23 — Verifier syntax correction

- Build #215 reached the expanded UI verifier and stopped on an unterminated Python string in the new TAB_PERSIST_FAILED source contract.
- Corrected the missing quote. The app source callback uses the required Reply.fail(result, code, message) signature.
- Dart tests and Kotlin compilation did not run in #215. No APK was produced; the next full workflow is required.


## 2026-12-23 — Build #216 passed

- Repository: analytiq101/verbose-spoon
- Branch: ghostleaf/security-hardening-audit
- Commit: 3b3ce2a02a6d25994f6c75faf17c738442585f15
- Workflow: Build #216 / run 51249889949
- Results: 106/106 UI contract checks; 88 Dart tests; native Kotlin security-policy test step passed; split-ABI APK build, sign/checksum and artifact upload succeeded.
- Optional engine-check was skipped. Flutter analysis emitted one non-fatal unawaited-futures info at generated browser_screen.dart:881.
- Artifact: GhostLeaf-Test-216, ID 17627497670, expires 2027-01-22. The artifact is DEBUG-SIGNED because no production keystore is configured.
- ARM64 SHA-256: eb6cd316c55aa4e3c11dbea6459cd577e96a7c083c5d68f9be86c2e37d698f8f.
- CI now verifies the grouped identity-lock, password-vault, clear-data serialization, buffer cleanup, lifecycle-generation and awaited-exit changes. Physical-device tests have not yet been completed.
- Latest device-confirmed APK remains Build #206. Next checkpoint is install/test Build #216 on Android 13 and record the results in the device checklist.


## 2026-12-23 — Trivy/MobSF report triage and build-tool dependency hardening

- Latest verified runs inspected: Build #237 / 51339653407 and Security Scan #9 / 51339653400. Both workflows completed successfully; Build #237 produced the test APK and Scan #9 uploaded Semgrep, MobSF and Trivy reports.
- Report review: Semgrep 315 rules / 96 files / 0 findings. Trivy produced seven CVE entries; all affected versions in the Gradle lockfile belonged to `androidLintTool`, not the APK runtime. Runtime Guava is 33.7.2-android. MobSF's high findings were debug signing (expected test certificate) and GeckoView's debug BuildConfig class; minSdk 26 and the non-exported PiP activity task affinity remain review notes.
- Changed the generated Gradle configuration to constrain only `androidLintTool` to patched Guava 33.7.2-android, BouncyCastle 1.85, Commons Lang 3.18.0 and Apache HttpClient 4.5.13. Added lockfile assertions to the security workflow; no scanner rules or severities are suppressed.
- No browser feature or browsing behaviour changed. The GeckoView version remains pinned at 162.0.20261214154921.
- Verification pending: one consolidated build/security run must prove Gradle resolves and locks the patched lint-tool dependencies. Do not claim CVEs resolved before the lockfile and Trivy report confirm it.
- Outstanding device/runtime work: DNS rebinding at Gecko's actual socket, download/identity race stress, crash/process-death recovery, GeckoView storage deletion completion, fullscreen transition acceptance, and production signing.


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


## 2026-12-24 — MobSFScan 42-result triage and privacy hardening batch

- Retrieved the exact Security Scan #14 artifact (run 51370658492) and parsed all 42 MobSFScan SARIF results, rather than relying on the workflow's success status.
- Classified 27 SQLite raw-query alerts as false positives after inspecting IdentityDb: fixed SQL statements, bound arguments and ContentValues; no untrusted SQL concatenation identified.
- Classified the mutable PendingIntent as required by Android Sharesheet chosen-target delivery; it targets an explicit, non-exported receiver and carries a random one-time token.
- Classified the two task-hijacking source alerts as heuristics on the non-exported PiP activity; compiled APK metadata is minSdk 29 / targetSdk 36 and MainActivity is singleTop with empty task affinity. PiP task behaviour is intentionally preserved pending device test.
- Classified root/SafetyNet, arbitrary-web TLS pinning and tapjacking notes as informational or source-heuristic items; exact rationale is in GHOSTLEAF_SECURITY_AUDIT.md.
- Hardened generated source by removing explicit Log.e calls that duplicated exception stack traces into logcat. Bounded private diagnostics continue to store fixed event labels and exception class names only.
- Added build source contracts for no Log.e, explicit/non-exported Sharesheet callback, MainActivity singleTop/empty task affinity and PiP source presence.
- No new browser features or browsing behaviour were added. Current source batch is pending one consolidated Build + Security Scan; no result is claimed until GitHub reports it.
- Unresolved external acceptance: real GeckoView DNS rebinding/socket test, physical crash/memory/rotation/fullscreen/PiP and download/identity stress tests, Gecko storage deletion completion/retry, and production release signing.


## 2026-12-24 — Build #243 / Security Scan #15 results and final batch

- Build #243 (run 51492547594) passed: 88 Flutter tests, native Kotlin security-policy tests, release APK build and artifact upload.
- Security Scan #15 (run 51492547599) passed: Semgrep 0, Trivy 0, MobSFScan 38 (four explicit app logging alerts gone), MobSF trackers 0/432; minSdk 29 / targetSdk 36; cleartext disallowed.
- MobSF score 55 is not a percentage safety rating. High findings are a real debug signing certificate (test-only) and a GeckoView library BuildConfig marker. Mozilla publishes GeckoView's debug variant and separately defines DEBUG_BUILD from MOZ_DEBUG; GhostLeaf also disables remote debugging/about:config/console output. This batch disables Gecko debug logging and verifies app manifest debuggable=false.
- Final source batch prepared: replacement GeckoSession recovery/reattachment, verified plaintext download deletion and awaited Exit, transactional storage-context rotation with pending wipe and in-app self-test, explicit release non-debuggable flag and APK verification. Not build-verified until next CI completes.
- The debug certificate SHA-256 for Build #243 is ee5bb05a5c80840cee2baf8d4f53c31fb812af15f8dc14ad29249c1a9c00b36b; production signing remains outstanding.


## 2026-12-24 — Build #244 CI guard syntax correction

- Build #244 (run 51494304454) stopped before app compilation at the generated-source contract step. The new multi-line Python condition checking Gecko remote-debugging/about:config/debug-logging settings lacked enclosing parentheses.
- No Android/Dart/Kotlin source compilation or app tests ran in that attempt. Corrected the workflow guard condition; next Build #245 must compile and run all tests.
- Security Scan #16 for the same commit is still in progress; it must be checked separately.


## 2026-12-24 — Final source/CI checkpoint

- Build #245 run 51494750425 completed successfully: 88 Flutter tests, Gradle/Kotlin security-policy tests, generated-source contracts, Dart analysis, release APK compilation, `aapt` non-debuggable manifest checks and `apksigner verify` for arm64-v8a, armeabi-v7a and x86_64.
- Security Scan #17 run 51494750506 completed successfully: Semgrep 0 SARIF, Trivy 0 SARIF, MobSFScan 38 (same classified categories), MobSF 0 trackers/432 catalogue entries, cleartext disallowed.
- Build #245 release variant is non-debuggable but DEBUG-SIGNED because no production keystore is configured. Certificate SHA-256 e3dc55bc01f9b501a54e50f5a1e8f6d91e3eef60d19eaa45c919dd257d7ef41d. Test-only.
- Final source changes compile and pass automated checks: Gecko content-process crash recovery/reattachment; verified download staging deletion and awaited Exit; identity context rotation with durable pending-wipe marker and in-app SelfTest; Gecko debug logging disabled; release debug flag explicit and APK manifest verified.
- Original 42 MobSFScan findings fully classified; four app logging findings no longer appear. Latest 38 remain visible and classified, not suppressed.
- Remaining: live DNS rebinding/socket test; physical renderer crash/kill, memory, rotation/fullscreen, YouTube filters, identity isolation, download interruption and storage wipe acceptance; production signing. These cannot be truthfully marked complete without device execution and the owner's keystore.
- Final conclusion: remote source-level and CI work complete; project audit remains open for physical-device and production-signing gates.
