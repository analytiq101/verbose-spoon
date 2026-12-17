# LeafShield Project Log

## Project direction

LeafShield is the sole active development focus. GhostLeaf browser UI and browser-specific feature work are paused. The objective is a reusable, browser-independent filtering engine that can later be integrated into GhostLeaf or another GeckoView Android browser.

## Non-negotiable constraints

- Preserve the working MiniBrowser `MainActivity.kt` byte-for-byte; do not modify it.
- Keep LeafShield core independent of GhostLeaf activities, UI, navigation, tab state, and browser-specific classes.
- Use original, owned rule formats and rule-processing logic.
- Do not add EasyList-style third-party filter-list dependencies or adblock-rust.
- Do not report protection as active unless startup and filtering are verified at runtime.
- Prefer complete files and batched, meaningful CI runs.

## 2026-12-16 — Initial source audit

### Repository checkpoint

- Repository: `analytiq101/verbose-spoon`
- Branch inspected: `minibrowser-standalone`
- Source inspected: `.github/workflows/MiniBrowser.yml`
- Workflow blob SHA at audit: `79339e15b291037ca523faa5174edb7a6238d0b5`
- The workflow generates a temporary Android project and embeds the current GhostLeaf extension source as compressed Base64 payloads. The engine source is therefore not yet maintained as independently reviewable source files in the repository.

### Existing engine modules identified

- `ghostleaf-filter-engine.js`
- `ghostleaf-list-storage.js`
- `ghostleaf-webrequest-adapter.js`
- `ghostleaf-cosmetic-runtime.js`
- `ghostleaf-youtube-policy.js`
- `ghostleaf-filter-runtime.js`
- `ghostleaf-rule-registry.js`
- `legacy-core-rules.js`
- Extension entry points: `background.js`, `content.js`, and `manifest.json`

### Findings

1. Current build script extracts engine modules into a generated extension-assets directory during CI. They are not currently first-class, independently versioned LeafShield source files.
2. The current integration has a browser-specific native-message handshake (`ghostleaf.filter.runtime`) and a GhostLeafActivity startup gate. This belongs in a GeckoView adapter/host layer, not in the reusable core.
3. The current build script applies inline source transformations to the YouTube policy and filter engine during generation. These transformations need to be moved into reviewed source files so the canonical engine is not silently modified at build time.
4. Existing legacy domain entries are derived from `lib/security/security_shield.dart:kTrackerDomains`. The workflow labels these as legacy data not individually re-reviewed. They must not be represented as a fully audited production rule corpus.
5. Current CI checks JavaScript syntax and manifest script presence, but a successful APK build does not establish runtime filtering correctness.

### Changes made

- Added this project log only.
- No LeafShield engine code changed in this audit step.
- No MiniBrowser source or `MainActivity.kt` changed.
- No APK build was triggered by this documentation-only commit.

### Test status

- Repository workflow source fetched and inspected: PASS.
- Existing modules and integration handshake identified: PASS.
- Standalone engine tests: NOT YET CREATED.
- Runtime engine startup/filtering: NOT VERIFIED.
- YouTube filtering: NOT VERIFIED as a LeafShield standalone capability.
- Cross-browser adapter portability: NOT VERIFIED.

## Next planned work

1. Extract the compressed JavaScript modules from the workflow into canonical, reviewable `LEAFSHIELD/src/` files without changing their behavior.
2. Add a standalone JavaScript test harness for rule parsing, matching, exceptions, request types, and failure handling.
3. Separate browser-neutral filtering decisions from GeckoView/WebExtension APIs.
4. Define a small adapter contract and a GeckoView adapter implementation.
5. Run unit and integration tests before any browser integration is resumed.

Every meaningful code change, test, failure, and verified checkpoint must be appended to this log.


## 2026-12-16 — Canonical source extraction tooling added

### Changes made

- Added `.github/scripts/extract_leafshield.py` to decode the compressed JavaScript module payloads from the existing MiniBrowser workflow into `LEAFSHIELD/src/`.
- Added `.github/workflows/LeafShield-Source-Extraction.yml`, a manually triggered workflow that extracts the modules, runs `node --check` on every extracted JavaScript file, and commits the canonical source files to `minibrowser-standalone`.
- Corrected the extraction pattern during review so it recognizes each module entry, not only the final entry in the embedded dictionary.
- The workflow is deliberately manual to avoid an automatic build loop or unnecessary Actions usage.

### Verification

- Extractor and workflow files were fetched back from GitHub and inspected: PASS.
- Extraction script execution: NOT YET RUN.
- JavaScript syntax checks on extracted canonical files: NOT YET RUN.
- Canonical module commit: PENDING workflow execution.
- No MiniBrowser `MainActivity.kt` changes.
- No browser APK build triggered.

### Next action

Manually run **Actions → LeafShield Source Extraction → Run workflow** on branch `minibrowser-standalone`. After the run, inspect the logs and verify the generated `LEAFSHIELD/src/` files and commit before beginning refactoring or behavior changes.


## 2026-12-16 — Workflow visibility correction

### Issue reported
- The user could not find **LeafShield Source Extraction** in the GitHub Actions workflow list.

### Root cause
- Repository default branch is `main`.
- The workflow definition had initially been committed only to `minibrowser-standalone`.
- GitHub Actions did not expose it in the repository workflow list because the workflow file was absent from the default branch.

### Correction made
- Added the same `.github/workflows/LeafShield-Source-Extraction.yml` definition to the default branch `main`.
- The workflow still checks out `minibrowser-standalone` for extraction, so the canonical source is extracted from the intended engine/build branch.
- Default-branch workflow commit: `a7ca148e34a712e1f359c2138bb0edc1954ba02e`.

### Verification
- Workflow file exists on `minibrowser-standalone`: PASS.
- Workflow file committed to default branch `main`: PASS.
- Workflow visible in GitHub Actions UI / dispatchable: PENDING user confirmation.
- Extraction and JavaScript syntax tests: NOT YET RUN.
- No engine source modified.
- No MiniBrowser `MainActivity.kt` modified.


## 2026-12-16 — Canonical source extraction completed

### Workflow result
- Workflow: **LeafShield Source Extraction**
- Run ID: `49807958927`
- Run URL: https://github.com/analytiq101/verbose-spoon/actions/runs/49807958927
- Trigger: `workflow_dispatch` from `main`
- Result: SUCCESS (all six workflow steps completed successfully).

### Canonical source files created
All seven modules were extracted into `LEAFSHIELD/src/`:
- `ghostleaf-filter-engine.js` — 15,037 bytes
- `ghostleaf-list-storage.js` — 6,310 bytes
- `ghostleaf-webrequest-adapter.js` — 3,962 bytes
- `ghostleaf-cosmetic-runtime.js` — 4,427 bytes
- `ghostleaf-youtube-policy.js` — 3,564 bytes
- `ghostleaf-filter-runtime.js` — 3,328 bytes
- `ghostleaf-rule-registry.js` — 7,121 bytes

### Verification
- Extraction script completed and found all seven expected modules: PASS.
- `node --check` on every extracted JavaScript module: PASS.
- Canonical files committed and pushed to `minibrowser-standalone`: PASS.
- Extraction commit: `9a28193`.
- GitHub tree independently checked; all seven files are present: PASS.
- No MiniBrowser `MainActivity.kt` changes.
- No browser APK was built by this extraction workflow.
- Runtime behavior and filtering effectiveness remain UNVERIFIED.

### Next engineering milestone
Create a browser-independent test harness and inspect each extracted module's imports, globals, side effects, browser API assumptions, and rule-matching behavior. Do not refactor behavior until baseline tests characterize the existing implementation.


## 2026-12-16 — Module boundary audit and baseline tests added

### Module audit findings

- `ghostleaf-filter-engine.js`: browser-independent rule parser, host/path/type matcher, indexed rule manager. Uses the standard `URL` global; no browser extension APIs, network calls, eval, or DOM access.
- `ghostleaf-list-storage.js`: adapter around a `browser.storage.local`-compatible `get/set` interface. Its build/commit path compiles a candidate manager and persists before swapping active in-memory state.
- `ghostleaf-webrequest-adapter.js`: browser-specific request interception adapter. It requires `webRequest.onBeforeRequest`, blocking listener support, and currently applies a conservative policy: only GET requests outside protected request types can be cancelled.
- `ghostleaf-cosmetic-runtime.js`: browser-specific tabs/CSS adapter; optional and requires `tabs.insertCSS` and `tabs.onUpdated`.
- `ghostleaf-youtube-policy.js`: browser-neutral compatibility guard. It preserves YouTube navigation, YouTube player API calls, and Google video media streams. It explicitly does not detect or remove in-stream YouTube ads.
- `ghostleaf-filter-runtime.js`: WebExtension bootstrap, not a portable core. It requires browser storage and webRequest modules; cosmetic filtering is optional.
- `ghostleaf-rule-registry.js`: browser-independent provenance and positive/negative test validator for authored rules.

### Risks / limitations found before refactoring

1. Request adapter catches all evaluation errors and returns an empty result (fail-open). This avoids breaking page loads but means filtering can silently stop for a request if a runtime error occurs. Future health reporting must count and expose such errors.
2. Request adapter requires `details.thirdParty` for party-scoped rules to match. GeckoView/WebExtension adapters must supply a reliable first/third-party value; absent context intentionally does not match party-scoped rules.
3. The current request adapter does not cancel main-frame/subframe navigations, media, WebSockets, objects, pings, CSP reports, or non-GET requests. This is a conservative compatibility policy, not comprehensive blocking.
4. YouTube policy is a compatibility guard, not an ad detector. In-stream ads sharing the media pipeline are intentionally preserved.
5. Runtime startup success currently means required storage load and request-listener installation completed. It does not prove that the host browser actually invokes the listener for live requests.
6. Runtime's optional cosmetic adapter swallows installation errors and continues network filtering. The snapshot exposes whether it exists, but there is no explicit cosmetic failure reason yet.
7. Names and storage keys remain GhostLeaf-branded. Neutral LeafShield naming/migration should be done after compatibility tests, with a storage migration plan rather than a blind rename.

### Changes made

- Added `LEAFSHIELD/tests/core-baseline.test.js` using only Node.js built-in `node:test` and `node:assert`.
- Added `.github/workflows/LeafShield-Core-Tests.yml` to run syntax checks and the baseline suite on LeafShield changes and manual dispatch.
- No runtime module behaviour changed.
- No APK build triggered.
- `MainActivity.kt` not modified.

### Baseline test coverage

- Rule parsing, exact/subdomain matching, path/type constraints and exception precedence.
- Third-party context requirement.
- Invalid directive/host/selector rejection.
- Unsupported URL fail-open behavior.
- Storage initialization and persistence-failure atomicity.
- Request adapter install/dispose, protected request classes and evaluation-error fail-open.
- Cosmetic host scoping and CSS insertion.
- YouTube compatibility guard preservation behaviour.
- Runtime startup and required-storage validation.

### Verification

- Static review of all seven canonical modules: PASS.
- Automated test suite: PENDING GitHub Actions run.
- GeckoView runtime interception and real-world ad filtering: NOT VERIFIED.


## 2026-12-16 — First LeafShield baseline CI run passed

### Workflow result

- Workflow: **LeafShield Core Tests**
- Run ID: `49808383665`
- Run URL: https://github.com/analytiq101/verbose-spoon/actions/runs/49808383665
- Commit tested: `c4077dc88602e74a583fa7dc8262893a19119489`
- Result: SUCCESS.
- Node.js: `v22.23.5`.
- All seven source modules passed `node --check`.
- Baseline test suite: 12 tests passed, 0 failed, 0 skipped.
- Test duration: approximately 69 ms.

### Workflow visibility

- Added `.github/workflows/LeafShield-Core-Tests.yml` to default branch `main` as well, so the workflow can be manually dispatched from the Actions page.
- Default-branch workflow commit: `4778ac7b34b3e24f79cb18cedca467449644ebcb`.

### Verified boundary

This is a passing Node.js unit/baseline test suite using mocked browser APIs. It does not yet verify GeckoView's actual WebExtension API support, real request interception, page rendering, or real ad removal. No APK was built and no Android app source was changed.


## 2026-12-16 — Request and runtime health diagnostics

### Changes made

- Updated `LEAFSHIELD/src/ghostleaf-webrequest-adapter.js` to track:
  - total callback invocations;
  - rule-engine evaluations;
  - blocked and allowed requests;
  - skipped requests;
  - fail-open evaluation errors;
  - requests explicitly preserved by the YouTube/compatibility guard;
  - coarse last-error and last-skip categories.
- Diagnostics never retain request URLs, query strings, exception messages, or page identifiers.
- Kept existing fail-open behavior: an evaluation or guard error returns an empty browser decision and is counted.
- Updated `LEAFSHIELD/src/ghostleaf-filter-runtime.js` to distinguish storage loaded, request listener installed, callback observed, and interception verified.
- Added explicit optional cosmetic states: not started, active, unavailable, failed, and stopped. Cosmetic installation failure no longer disappears silently.
- The runtime deliberately reports `interceptionVerified: false`; a callback observation is not a substitute for a host-browser live-network verification.
- Updated `LEAFSHIELD/tests/core-baseline.test.js` with four diagnostics/runtime-state tests.

### Verification status

- Source and tests committed to `minibrowser-standalone`.
- Commit sequence:
  - adapter: `61717e2250ebb99b49623fd1c8c796e33fee5f17`
  - runtime: `081333548195ad6d4447023ebb9baec8dd609f1e`
  - tests: `31330c04f99d8606698a9cbf5beb30b45397ceaf`
- Automated CI for this revision: PENDING.
- GeckoView/Android live interception: NOT VERIFIED.
- Real-world ad removal: NOT VERIFIED.
- No APK build triggered.
- MiniBrowser `MainActivity.kt` not modified.


### CI verification completed

- Workflow: **LeafShield Core Tests**
- Run number: 7
- Run ID: `49811801993`
- Run URL: https://github.com/analytiq101/verbose-spoon/actions/runs/49811801993
- Tested commit: `29a2731d00e0d56bd13cd903d6cb33aec30f657a`
- Conclusion: SUCCESS.
- All seven JavaScript modules passed `node --check`.
- All 16 Node.js tests passed; 0 failed, 0 skipped.
- New tests specifically verified request counter accounting, URL-free error reporting, callback-observed vs interception-verified status, and cosmetic adapter failure isolation.
- No Android build or APK was produced.
- GeckoView/Android live interception and real-world ad removal remain NOT VERIFIED.


## 2026-12-16 — Portable rule repository boundary

### Changes made

- Added `LEAFSHIELD/src/leafshield-rule-repository.js`, a browser-independent repository module.
- The repository accepts only a generic asynchronous persistence provider with `read()` and `write(payload)`; it does not know about WebExtensions, Android, files, or UI.
- Moved schema validation, default-list loading, list limits, rule compilation, list mutations, and persist-before-activate behavior into the generic repository.
- Refactored `ghostleaf-list-storage.js` into a compatibility bridge translating `browser.storage.local.get/set` into generic `read/write` operations.
- The bridge accepts explicit `options.repositoryApi` injection or the bundled `LeafShieldRuleRepository` global. The repository script must be loaded before the compatibility bridge in a browser bundle.
- Added `LEAFSHIELD/CORE_CONTRACT.md` defining core, repository, persistence, request, cosmetic, policy, health and versioning boundaries.
- Added a test proving the repository works with a plain in-memory read/write provider and retains the previous active manager after a rejected mutation.
- Existing runtime call shape remains compatible when the repository module is loaded in the bundle; no browser UI or Android Activity was changed.

### CI history and verification

- First test attempt: workflow run #11 (`49812003135`) FAILED because the initial storage bridge required explicit repository injection, while existing runtime call sites did not pass it. This was an integration-contract oversight, not a rule-engine test failure.
- Corrected the bridge to resolve the bundled `LeafShieldRuleRepository` global when explicit injection is absent.
- Intermediate runs #9, #10 and #12 were cancelled by the workflow's existing concurrency policy as later commits superseded them.
- Final workflow: **LeafShield Core Tests**, run #13.
- Run ID: `49812089738`.
- Run URL: https://github.com/analytiq101/verbose-spoon/actions/runs/49812089738
- Tested commit: `c419896aa5c179c4ae8ece55dd1001c3688aa800`.
- Conclusion: SUCCESS.
- All seven source modules plus the new repository module passed syntax checking.
- All 17 tests passed; 0 failed, 0 skipped.

### Remaining verification boundary

- This proves the repository's generic read/write contract under Node.js tests.
- The generated WebExtension bundle has not yet been updated to include `leafshield-rule-repository.js`; it must be included before the compatibility storage bridge when that bundle is next rebuilt.
- GeckoView/Android live interception and real-world ad removal remain NOT VERIFIED.
- No APK was built and MiniBrowser `MainActivity.kt` was not modified.


## 2026-12-16 — GeckoView host adapter scaffold

### Architecture decision

- Use a bundled GeckoView WebExtension as the request-interception host. Keep the rule parser, matcher, and generic repository in browser-independent source modules.
- Mozilla's GeckoView consumer documentation describes bundling extensions under APK assets and installing them with `WebExtensionController.installBuiltIn` / `ensureBuiltIn`. See:
  - https://mozilla.github.io/geckoview/consumer/docs/web-extensions
  - https://mozilla.github.io/geckoview/javadoc/mozilla-central/org/mozilla/geckoview/WebExtensionController.html
- The Android host must reuse the existing process-wide GeckoRuntime. No second GeckoRuntime should be created for LeafShield.
- This is a source package scaffold only. It has not been copied into MiniBrowser's APK, and no Activity code has been changed.

### Host package added

- Added `LEAFSHIELD/geckoview-extension/manifest.json` with Manifest V2, Gecko extension ID/version, persistent background script order, storage, webRequest, webRequestBlocking, and all-host permissions.
- Added `background.js` to compose the existing LeafShield modules, use a LeafShield-specific storage key, start the host runtime, and expose an internal health message.
- Added a self-contained `src/` copy of the seven required canonical modules. CI checks that every packaged copy is byte-for-byte identical to `LEAFSHIELD/src/`.
- Added host packaging and verification notes in `LEAFSHIELD/geckoview-extension/README.md`.

### Third-party context safety correction

- Gecko WebRequest event details do not expose the adapter's previous assumed `details.thirdParty` contract as a dependable cross-host field.
- Added an injected `thirdPartyResolver(details)` hook to the request adapter and runtime.
- If no reliable boolean is supplied, the adapter records unknown context and passes it to the engine as unknown. Party-scoped rules do not match; the host does not guess registrable domains from the final two labels.
- Added tests for unresolved context, trusted resolver output, and resolver exceptions. The GeckoView scaffold deliberately leaves the resolver unresolved until a reviewed public-suffix-aware implementation is supplied.

### Verification and limits

- Added tests for manifest permissions, in-package script paths, and exact canonical/package source synchronization.
- The CI workflow now syntax-checks both canonical source files and GeckoView background/package scripts, and parses the manifest as JSON.
- GeckoView's public docs confirm built-in extension installation and native messaging architecture, but do not by themselves prove that the pinned GeckoView 161 build accepts and enforces `webRequestBlocking` for this package.
- Required next device test: install the built-in extension on the existing GeckoRuntime, confirm startup and listener registration, then load a controlled test resource and verify that the callback fires and the test rule cancels it.
- GeckoView 161 permission acceptance, real request interception, first-navigation timing, cosmetic injection, and real-world ad removal: NOT VERIFIED.
- No APK build triggered. MiniBrowser `MainActivity.kt` not modified.


### GeckoView scaffold CI verification

- Workflow: **LeafShield Core Tests**, run #31.
- Run ID: `49813338167`.
- Run URL: https://github.com/analytiq101/verbose-spoon/actions/runs/49813338167
- Tested commit: `23179b87632f999e6369dc58ca98ba912f52a3d4`.
- Conclusion: SUCCESS.
- All 21 tests passed; 0 failed, 0 skipped.
- Syntax checks passed for canonical source modules and the GeckoView package JavaScript files.
- Manifest JSON parsed successfully; tests verified required permission declarations, self-contained manifest script paths, and byte-for-byte source synchronization.
- Third-party context tests verified conservative unknown handling, resolver-based decisions, and fail-open resolver error accounting.
- This is still Node.js/mock verification. GeckoView 161 runtime permission acceptance and live network interception remain NOT VERIFIED.


## 2026-12-16 — Simulated GeckoView blocking contract probe

### Changes made

- Added `LEAFSHIELD/tests/geckoview-host-contract.test.js`.
- The deterministic WebRequest event double verifies that the adapter registers with `urls: ['<all_urls>']` and `['blocking']`, receives a dispatched request, returns `{ cancel: true }` for a matching authored test rule, and returns an empty decision for a nonmatching control request.
- Added a negative case in which the simulated host rejects blocking-listener registration; the adapter must surface the exception and remain uninstalled.
- Updated the GeckoView host README to explain exactly what this simulated test does and, importantly, what it cannot prove.

### Verification boundary

- This is a Node.js contract simulation, not GeckoView runtime evidence.
- It does not establish GeckoView 161 permission acceptance, real network callback delivery, or browser-enforced cancellation.
- Runtime diagnostics must continue to report `interceptionVerified: false` until the Android/GeckoView device probe passes.
- No APK build or MiniBrowser source change was made. `MainActivity.kt` remains untouched.


### Simulated contract probe CI result

- Workflow: **LeafShield Core Tests**, run #35.
- Run ID: `49814348189`.
- Run URL: https://github.com/analytiq101/verbose-spoon/actions/runs/49814348189
- Tested commit: `e955723f107c4abffd7a7f255e284948f9993853`.
- Conclusion: SUCCESS.
- All 23 Node.js tests passed; 0 failed, 0 cancelled.
- JavaScript syntax checks and manifest JSON validation passed.
- The two new simulated host-contract tests passed.
- This remains mocked contract evidence only; GeckoView 161 live interception is still NOT VERIFIED.


## 2026-12-16 — Isolated Android GeckoView installer source

### Repository finding

- `minibrowser-standalone` does not contain a checked-in Android project; the existing MiniBrowser workflow generates a temporary project during CI.
- That workflow currently pins GeckoView `162.0.20261204170453`, not 161.
- The generated Android namespace is `com.minibrowser.app`.
- No change was made to the generated `MainActivity.kt` template or the existing MiniBrowser workflow.

### Changes made

- Added `LEAFSHIELD/android-host/src/main/java/com/minibrowser/app/LeafShieldExtensionInstaller.kt`.
- The helper accepts the already-created `GeckoRuntime`, then calls `getWebExtensionController().ensureBuiltIn(EXTENSION_ASSET_URI, EXTENSION_ID)`.
- It reports installation success or failure through callbacks. It does not create/shutdown a runtime, modify an Activity, open a session, or change navigation.
- Added `.github/workflows/LeafShield-GeckoView-Host-Compile.yml`.
- The new workflow stages the extension under an isolated APK asset fixture, validates manifest/script paths, and compiles the Kotlin helper against GeckoView 162. It runs `:app:compileDebugKotlin` only; it does not build an APK.
- Updated the GeckoView host README with the helper and its limitations.

### Verification boundary

- Mozilla's current GeckoView docs confirm `ensureBuiltIn(uri, id)` and APK-bundled extension installation. The GeckoResult `accept(valueConsumer, exceptionConsumer)` callback API is documented for GeckoView 162.
- The helper is source-only until the new compile workflow succeeds.
- Even a successful compile will not prove GeckoView accepts `webRequestBlocking`, invokes the listener for real network requests, or cancels a page resource.
- The helper is not wired into MiniBrowser. The working `MainActivity.kt` remains unchanged.
- No APK was built.


### Follow-up compile correction and core CI

- First host compile run #2 (ID `49815383188`) correctly caught Kotlin nullability: GeckoResult's Java callback parameters are nullable from Kotlin.
- Updated `LeafShieldExtensionInstaller.kt` to explicitly handle a null extension and null error rather than passing nullable values to non-null callbacks.
- Core tests after the correction: **LeafShield Core Tests run #40**, ID `49815673432`, SUCCESS; 23 passed, 0 failed.
- The corrected GeckoView host compile is running as **LeafShield GeckoView Host Compile run #3**, ID `49815673686`. Result pending at the time of this log entry.


### GeckoView 162 host compile verified

- Rechecked **LeafShield GeckoView Host Compile** run #3, ID `49815673686`.
- Result: SUCCESS. All 19 job steps completed; extension asset validation and `:app:compileDebugKotlin` passed.
- Tested commit: `03a333ece744846afffa3c0d11361145705dcbe8`.
- The earlier nullable GeckoResult callback compile failure is resolved.
- Corrected stale GeckoView 161 references in the host README to GeckoView 162.
- This is a compile-only fixture. No APK was assembled or installed, no Activity/MainActivity source was changed, and live request interception remains NOT VERIFIED.
- Next: build a separate, isolated real-runtime probe source/compile fixture. Its purpose is to verify extension startup, blocking-listener acceptance, callback delivery, and cancellation against a controlled local resource without touching MiniBrowser's MainActivity. A device run will still be required for the final runtime claim.


## 2026-12-17 — Isolated GeckoView live-request probe source

### Changes made

- Added a separate probe extension under `LEAFSHIELD/geckoview-probe-extension/` with its own extension ID and a single temporary rule targeting only `127.0.0.1/blocked.js` script requests.
- Added `LEAFSHIELD/android-host-probe/` with a standalone diagnostic Activity and local HTTP server. It serves a controlled page, one matching script and one nonmatching control script, then records whether each request reached the server and whether the page observed load/error events.
- The probe app is separate from MiniBrowser. It does not alter the production extension, MiniBrowser's Activity, or `MainActivity.kt`.
- Extended the isolated host compile workflow to package and validate both extension asset trees and compile the probe Activity against the pinned GeckoView 162 dependency.
- The workflow remains compile-only: no APK is assembled or installed.

### Current verification

- Commit: `cf5a3179d2614231af2b57b754c9cc1faabc5af7`.
- Host compile workflow run #5, ID `49921616185`: IN PROGRESS at log update.
- Core test workflow on the preceding documentation checkpoint completed successfully (run ID `49921498036`).
- Probe source has not yet been compiled or run on a physical Android device.
- Real GeckoView listener acceptance, live callback delivery, and browser-enforced cancellation remain NOT VERIFIED.

### Probe pass criteria

- The matching `/blocked.js` request does not reach the local server and its page error event is reported.
- The nonmatching `/allowed.js` request reaches the local server and its page load event is reported.
- Only after a device run satisfies both conditions may this narrow GeckoView 162 request-cancellation probe be marked PASS. This does not establish comprehensive filtering or ad removal.

### Safety boundary

- The test rule exists only in the dedicated probe extension; production defaults remain empty.
- No MiniBrowser source, browser UI, or APK output was changed or produced.

## 2026-12-17 — APK artifact deletion root cause found and contained

### Incident

- LeafShield Runtime Probe APK workflow run #1, ID `49927008248`, built the isolated debug APK successfully.
- The upload log confirms artifact ID `17059051129`, final ZIP size 102,802,094 bytes, and successful finalization at 2026-12-16 23:04:08 UTC.
- The artifact was then deleted by the separate GhostLeaf Single-File Builder run #178, ID `49926321359`.
- Its step named **Remove artifacts from previous runs before uploading this build** queried every repository artifact and deleted every artifact whose workflow-run ID differed from the GhostLeaf run ID. The GhostLeaf log explicitly reports: `Deleted previous-run artifact 17059051129.` at 23:04:44 UTC.
- GitHub's run-specific artifact API therefore correctly returned zero artifacts for the LeafShield run. The 404 was caused by cross-workflow deletion, not by a failed APK build or a bad download URL.

### Containment change

- Updated `.github/workflows/Verbosespoon.yml` on both `main` and `minibrowser-standalone`.
- Removed automatic `push` and scheduled triggers. GhostLeaf builder is now manual-dispatch only, consistent with the decision to pause GhostLeaf work.
- Removed the repository-wide artifact deletion step. This workflow must not delete artifacts belonging to LeafShield or any other workflow.
- Commits:
  - `main`: `7d945bb12aaef322a4fc0476a84b8edb54f8fe6c`
  - `minibrowser-standalone`: `b3c104f3a34d86b8df1fe1cab7725ae08bb4708a`
- No GhostLeaf application source, MiniBrowser source, or `MainActivity.kt` was changed.

### Current APK status

- The previously built APK artifact was deleted and cannot be recovered from that run.
- A fresh run of **LeafShield Runtime Probe APK** is required. Its upload should now remain available because the competing GhostLeaf cleanup has been removed.
- The next run must be verified against GitHub's artifact API before any download link is supplied.
- APK build success is not runtime probe success. The probe still requires installation and execution on the Android device.

### Verified checkpoint

- Root cause: CONFIRMED from the deleting workflow's own log.
- GhostLeaf automation containment: COMMITTED to both branches; fetch-back verification pending.
- Fresh APK build: PENDING.
- Artifact retention/download: PENDING fresh run.
- GeckoView live request cancellation on device: NOT VERIFIED.
- MiniBrowser `MainActivity.kt`: unchanged.

### APK artifact publication guard added

- Updated `.github/workflows/LeafShield-Runtime-Probe-APK.yml` on both branches.
- The upload step now exposes its artifact ID, followed by a GitHub API verification step that checks the artifact is visible, unexpired, non-empty, has the expected name, and belongs to the current workflow run.
- The workflow now has read-only Actions permission for that verification.
- A run can no longer finish green merely because the upload action reported finalization while GitHub's artifact API cannot find the file.
- Commits:
  - `main`: `74e029f886217a240021e9a78efa5eee37065775`
  - `minibrowser-standalone`: `95f0fa2d58c21345980101264e35e5e42f50a3a2`
- Fetch-back/source verification: PENDING.
- Fresh APK build and artifact API verification: PENDING manual workflow dispatch.



## 2026-12-17 — Concurrent rule-repository mutation safety

### Issue addressed
- The generic rule repository previously allowed overlapping list mutations to read the same prior definitions map, build independent candidates, and persist out of order. Concurrent calls could therefore overwrite one another and silently lose a list update.

### Changes made
- Added a serialized operation queue around repository load, replace, enable/disable, and remove operations.
- The queue covers the complete read/modify/validate/compile/persist/activate sequence. A failed operation does not poison the queue; later operations can still proceed.
- Updated the GeckoView packaged repository module to remain byte-for-byte synchronized with canonical source.
- Added a deterministic concurrency regression test that pauses the first persistence write, starts a second mutation, then verifies both lists survive in memory and persisted storage.

### Files changed
- `LEAFSHIELD/src/leafshield-rule-repository.js`
- `LEAFSHIELD/geckoview-extension/src/leafshield-rule-repository.js`
- `LEAFSHIELD/tests/core-baseline.test.js`
- `LEAFSHIELD/PROJECT_LOG.md`

### Commits
- Core repository: `ffec9c058474a94dbcc45364b636db2c4a2de525`
- GeckoView package sync: `3b831ec38a791b25c623a34b242da70e6f64be0a`
- Regression test: `d2400b109e8a9f8127a47700a8644e37f9cadba4`

### Verification
- Source edits committed: PASS.
- GeckoView package copy updated: PASS.
- Automated core CI after these commits: PENDING.
- Device runtime / GeckoView request cancellation: NOT VERIFIED.
- MiniBrowser `MainActivity.kt`: not changed.
- GhostLeaf remains paused; no browser integration or production APK changes.

### Next task
- Confirm the core CI run passes. Then continue the portability audit by defining and testing a normalized host-request contract (URL, method, resource type, initiator/document URL, and explicit third-party context) without guessing unavailable context.


### Concurrency hardening verification update
- **LeafShield Core Tests** run #55, ID `49936257475`, tested commit `d2400b109e8a9f8127a47700a8644e37f9cadba4`: SUCCESS.
- All 24 tests passed; 0 failed. JavaScript syntax checks and GeckoView manifest validation also passed.
- The new deterministic overlapping-mutation regression test passed, confirming that two concurrent list additions both survive in persisted data and the active manager.
- GeckoView Host Compile run #7, ID `49936226073`, is still in progress; Kotlin/asset-package verification is pending.

- Follow-up documentation-triggered **LeafShield Core Tests** run #56, ID `49936332082`: SUCCESS.
- **LeafShield GeckoView Host Compile** run #7, ID `49936226073`: SUCCESS. All 13 job steps completed, including isolated fixture assembly, extension asset verification, and Kotlin compilation against the pinned GeckoView 162 dependency.
- Compile success confirms the host helper and extension package compile together; it does not prove runtime request cancellation on the phone.


## 2026-12-17 — Normalized browser-independent request contract

### Design
- Added a dedicated contract module so browser adapters pass one normalized record to the LeafShield engine.
- Request URL accepts HTTP, HTTPS, WS and WSS; URL credentials are rejected.
- Method and resource type are normalized only when explicitly supplied and valid. Missing values remain null; the adapter skips evaluation rather than assuming GET or `other`.
- Initiator URL and document URL are retained independently and never substituted for one another.
- Third-party state is tri-state: true, false, or unknown. The module does not infer registrable domains or guess site relationships.
- Invalid input returns a frozen invalid record with a non-sensitive reason category.

### Files changed
- `LEAFSHIELD/src/leafshield-request-contract.js` (new)
- `LEAFSHIELD/src/ghostleaf-webrequest-adapter.js`
- `LEAFSHIELD/src/ghostleaf-filter-runtime.js`
- `LEAFSHIELD/geckoview-extension/src/leafshield-request-contract.js` (new package copy)
- `LEAFSHIELD/geckoview-extension/src/ghostleaf-webrequest-adapter.js`
- `LEAFSHIELD/geckoview-extension/src/ghostleaf-filter-runtime.js`
- `LEAFSHIELD/geckoview-extension/manifest.json`
- `LEAFSHIELD/geckoview-extension/background.js`
- `LEAFSHIELD/tests/core-baseline.test.js`
- `LEAFSHIELD/CORE_CONTRACT.md`
- `LEAFSHIELD/PROJECT_LOG.md`

### Commits
- Contract module: `9d22b9069df28ab5f9e12b660fee8fd182f27436`
- Contract tests: `55990b1ab83a5229b0fb026c0515b22517e680d2`
- GeckoView package + manifest: `b32a5d6fe0a72d4f4a1807599d8152c9d10f2e15`, `9d671613287aa56234c12bd24f7a0f222985b1cb`
- Adapter normalization: `c074fbc684e519f365b56df2fa7b63364c9d4ff3`
- Runtime injection: `e34d43b1096103f6ed94e5aeff745a8084b61833`
- GeckoView host wiring: `b6645678eab1dbde8718b90c41bcf59829542e9c`
- Adapter tests and package sync: `91ebd97e842f677cf38061cc2928962654091366`, `4acd2adad378d495a41b58cf85c93dd1240a75ae`, `7b4196cf0819fc9cbb2c0f9fa69f6a4757ed0d08`
- Contract documentation: `995d2ddf634704ab61eaf80957dcc24f0f598a3e`

### Verification
- Source and package changes committed.
- Core tests and GeckoView host compile after this milestone: PENDING.
- Device request interception: NOT VERIFIED.
- MiniBrowser `MainActivity.kt`: not changed.
- GhostLeaf remains paused; no production APK changes.

### Next task
- Run the core test suite and GeckoView host compile. Resolve any failures before moving to request-context provenance and host-specific capability checks.

### Normalized request contract verification update
- **LeafShield Core Tests** run #72, ID `49936921641`, commit `ee40bd070560d063d0da7b48def71f514d4eb749`: SUCCESS — 28 tests passed, 0 failed. Module syntax checks passed.
- **LeafShield GeckoView Host Compile** run #12, ID `49936858898`, commit `f643ef6529cdeb533ae74ee2f554be21800f11ad`: SUCCESS — extension assets validated and Kotlin host compiled against the pinned GeckoView dependency.
- The compile run includes the normalized request contract package, manifest load order, adapter and runtime integration. Core run #72 includes the final tests and documentation commit.
- These are static/automated checks only. Real GeckoView request cancellation and third-party-context correctness remain unverified on device.

### Explicit party-context fallback hardening
- Fixed a subtle adapter edge case: when an injected third-party resolver returns unknown, a valid explicit boolean already present in the normalized host request is now retained. Resolver exceptions still fail open and are counted; unknown remains unknown if neither source provides a boolean.
- Added regression coverage for this fallback and synchronized the GeckoView package copy.
- **LeafShield Core Tests** run #76, ID `49937187608`, commit `52df25780d3c5835ecdfc622077875a3b86d057d`: SUCCESS — 29 passed, 0 failed.
- **LeafShield GeckoView Host Compile** run #13, ID `49937177546`, commit `3cf21345f0c7bb1dc773f769e861ba97ff58cf57`: SUCCESS.


## 2026-12-17 — Host capability provenance and runtime probe correction

### Audit finding
- The isolated probe extension was missing the normalized request-contract script and did not inject `modules.requestContract`, although the shared runtime now requires it. The probe could therefore fail before reaching its network test.
- The generic Mozilla WebExtensions documentation describes the `blocking` listener contract and `webRequestBlocking` permission, but it does not certify that the pinned GeckoView 162 build honors cancellation. API/manifest inspection must not be presented as live interception evidence.

### Changes
- Fixed the probe manifest load order and injected the normalized request contract into its runtime modules.
- Added privacy-safe request-field provenance counters to the canonical adapter and synchronized GeckoView's packaged adapter. Counters record only whether selected fields exist, never their values.
- Added runtime host-capability diagnostics for WebRequest API presence, listener-method presence, and manifest permission declarations. Permission enforcement remains explicitly unknown; cancellation verification remains false.
- Expanded the isolated probe page with visible blocked/control resource statuses and an overall PASS/FAIL/INCOMPLETE result. PASS requires the blocked request to be absent from the local server and the allowed control request to reach it.
- Updated the architecture contract and host README to document evidence levels and unknown-field policy.

### Files changed
- `LEAFSHIELD/src/ghostleaf-webrequest-adapter.js`
- `LEAFSHIELD/geckoview-extension/src/ghostleaf-webrequest-adapter.js`
- `LEAFSHIELD/geckoview-extension/background.js`
- `LEAFSHIELD/geckoview-probe-extension/background.js`
- `LEAFSHIELD/geckoview-probe-extension/manifest.json`
- `LEAFSHIELD/android-host-probe/src/main/java/com/minibrowser/app/LeafShieldRuntimeProbeActivity.kt`
- `LEAFSHIELD/tests/core-baseline.test.js`
- `LEAFSHIELD/CORE_CONTRACT.md`
- `LEAFSHIELD/geckoview-extension/README.md`

### Verification
- Source edits committed to `minibrowser-standalone`.
- Core CI and isolated GeckoView host compile: pending.
- Physical-device probe: not yet run; no ADB/Logcat access is assumed.
- MiniBrowser `MainActivity.kt` and existing MiniBrowser workflow: not changed.
- GhostLeaf browser/UI remains paused; no production APK integration performed.

### Next checkpoint
- Confirm both CI workflows pass, inspect the probe APK artifact, then have the user run the isolated probe and read the on-screen result. Only a device PASS can establish the narrow GeckoView cancellation capability.


### Host compile failure and correction
- GeckoView Host Compile run #19, ID `49939026038`, failed at Kotlin compilation in the new `/status` JSON response.
- Root cause: a JavaScript-style ternary operator was accidentally used in Kotlin. Extension asset validation passed; the error was isolated to the probe Activity's status response.
- Corrected the expression to Kotlin null-safe `let/?:` handling and added a visible on-screen setup-failure report so an extension-install/setup failure is distinguishable from a runtime PASS.
- Research note: GeckoView's consumer documentation confirms bundled WebExtensions but does not publish a per-version API support matrix. Historical GeckoView issue #143 reported `browser.webRequest` undefined and remains open without a documented resolution. This is a warning, not proof of current GeckoView 162 behavior; the runtime probe remains mandatory.
- Corrected host compile: pending.


## 2026-12-17 — GeckoView probe APK 0.2.0 built and CI verified

### Probe release
- Bumped the isolated probe extension to version `0.2.0`. The APK template now uses Android versionCode `2` and versionName `0.2.0`.
- Added APK-workflow validation that the normalized request-contract script is present, loads before the filter runtime, and is injected into the probe runtime.
- Temporarily enabled push triggering only for probe Activity/extension source changes to run the APK build automatically; restored the workflow to manual-dispatch-only on both `main` and `minibrowser-standalone` after the build. The workflow remains available under Actions → LeafShield Runtime Probe APK.
- GeckoView `ensureBuiltIn` re-installs a bundled extension when its version differs; the 0.2.0 version bump ensures an older 0.1.0 probe extension is refreshed on the next run.

### Verification
- **LeafShield Core Tests** run #87, ID `49939031961`: SUCCESS — 30 passed, 0 failed.
- **LeafShield GeckoView Host Compile** run #21, ID `49939342794`: SUCCESS — Kotlin host/probe Activity compiled against GeckoView 162; extension asset checks passed.
- **LeafShield GeckoView Host Compile** run #22, ID `49939589568`: SUCCESS — same checks after the probe extension version bump.
- **LeafShield Runtime Probe APK** run ID `49939589669`: SUCCESS — APK assembled, uploaded, and verified through GitHub's artifact API.
  - Artifact: `LeafShield-Runtime-Probe-APK`
  - Artifact ID: `17063667885`
  - Size: `102,808,911` bytes
  - SHA-256: `6b3dca548812ca554cfb2d6e9919062bc14486d60069e255bd1c4d445632ea2b`
  - Artifact expires: 2026-12-31.
- Added a regression test for the exact local probe rule and its script load order/injection. Its first run caught an over-escaped test regex (the implementation was correct); the assertion was corrected.
- **Final LeafShield Core Tests** run ID `49939871493`: SUCCESS — 31 passed, 0 failed.
- Temporary APK auto-build trigger was removed from both workflow copies after successful build.

### User runtime check
- APK is a standalone diagnostic app, not a production browser and not integrated into MiniBrowser.
- Install `LeafShield-Runtime-Probe-debug.apk` on the Android device and open **LeafShield Runtime Probe**.
- Wait for the visible result:
  - **PASS:** the matching `/blocked.js` request did not reach the local server, and `/allowed.js` did.
  - **FAIL:** the matching request was not cancelled or the control request failed.
  - **INCOMPLETE:** no final report arrived before timeout.
  - Setup errors display separately and are not treated as a pass.
- A PASS proves only this narrow GeckoView 162 request-cancellation test. It does not prove comprehensive filtering, third-party classification, or real-world ad removal.
- Physical-device runtime result: NOT YET RUN.
- MiniBrowser `MainActivity.kt` and its existing workflow: unchanged.
- GhostLeaf browser/UI remains paused; no production integration or production APK was made.

### Verified checkpoint and next task
- Source provenance diagnostics, normalized request contract, probe package wiring, host compile, APK assembly, and automated unit tests are complete.
- Remaining blocker to a full runtime claim is the on-device visible probe result. Do not mark GeckoView interception verified until the user reports PASS from the installed 0.3.0 probe APK.


## 2026-12-17 — Preserve Firefox originUrl provenance

### Audit finding
- Mozilla's WebExtensions request details document `originUrl` separately from `documentUrl`; Chromium-style hosts may expose `initiator`. These are related provenance signals but are not interchangeable.
- The normalized request contract previously retained `initiator` and `documentUrl` but discarded `originUrl`, losing a potentially useful Gecko/Firefox host signal.

### Changes
- Added independently validated `originUrl` to the browser-independent normalized request record.
- Kept `initiatorUrl`, `originUrl`, and `documentUrl` distinct; no automatic substitution or site-party inference was added.
- Added regression coverage for Firefox-style `originUrl` input and for the unknown/default case.
- Synchronized the GeckoView packaged contract and updated architecture/host documentation.

### Verification
- **LeafShield Core Tests** run #101, ID `49941062165`: SUCCESS — 32 passed, 0 failed; JavaScript syntax checks and package-copy equality checks passed.
- GeckoView host compile and extension asset validation after this JavaScript-only update: pending; Kotlin sources and build fixture are unchanged.
- Live GeckoView runtime cancellation: still requires the isolated on-device probe.
- MiniBrowser `MainActivity.kt` and existing MiniBrowser workflow: unchanged.

### Next checkpoint
- Run core tests and host compile; then continue reviewing core rule semantics, storage, and runtime safety before considering production integration.


## 2026-12-17 — Normalized request contract version 1.1

- Bumped the normalized request-contract module from 1.0.0 to 1.1.0 because the independently preserved `originUrl` field is an additive public record field.
- Updated canonical and GeckoView-packaged copies, architecture contract version, and a version regression test.
- The preceding core run #101 verified 32 tests before this version-only change; the new run is pending.
- No host API behavior, filtering policy, MiniBrowser Activity, or existing MiniBrowser workflow changed.


## 2026-12-17 — Validate configured engine and repository limits

### Audit finding
- Engine and repository limit options previously used JavaScript `||` defaults. This silently converted an explicit zero to a default and accepted negative, fractional, infinite, or excessively large values.
- Resource ceilings are part of the parser and persistence safety boundary; configuration must be validated rather than coerced.

### Changes
- Added positive-safe-integer validation for engine source-character, rule-count, and list-count limits.
- Added matching validation for repository list-count, combined source-character, and rule-count limits.
- Added hard ceilings (32 MiB source, 1,000,000 rules, 1,024 lists) to prevent nonsensical or unbounded configurations.
- Bumped the repository API version to 0.2.0 and synchronized GeckoView packaged modules.
- Added regression tests for zero, negative, fractional, infinite, over-ceiling, and valid minimum configurations.

### Verification
- Core CI run for this change: pending.
- GeckoView extension package parity and Kotlin host compile: pending.
- Runtime request cancellation remains unverified until the isolated on-device probe reports PASS.
- MiniBrowser `MainActivity.kt` and its existing workflow remain unchanged.


## 2026-12-17 — Close public parsed-rule injection path

### Audit finding
- The engine's public `createEngine` accepted either source text or a caller-supplied array of pre-parsed objects. The array path bypassed the strict parser and could admit malformed or forged internal rule records.

### Changes
- Restricted the public compiler entry point to rule-source text, which always passes through the validated parser.
- Introduced a private internal `compileRules` path used only by the rule manager after parsing and validation.
- Added regression tests that reject forged parsed-object arrays while retaining valid text compilation.
- Bumped the engine module version to 0.8.0 and synchronized the GeckoView package.

### Verification
- Core suite after this change: pending.
- GeckoView package parity and host compile: pending.
- No live request-cancellation claim until the isolated on-device probe passes.
- MiniBrowser `MainActivity.kt` and its existing workflow remain unchanged.


## 2026-12-17 — Expand request provenance field-presence diagnostics

- Extended adapter field-presence counters to include `frameType`, `frameAncestors`, `documentId`, `parentDocumentId`, `cookieStoreId`, and `incognito`, alongside URL and frame fields already tracked.
- Diagnostics retain only field-presence counts, not URLs, IDs, cookie-store values, or private-context values.
- Added a regression test proving field presence is observed without making those fields part of a third-party inference.
- Updated architecture and host documentation to clarify that observed fields are not automatically trusted or guaranteed by GeckoView.
- Core tests and host package verification for this update: pending.


## 2026-12-17 — Correct compiler hardening integration regression

- Core Tests run #119, ID `49945426629`, initially failed after the public compiler was restricted to source text.
- The failure was caused by one internal initialization call in `createRuleManager` still calling the public text-only `createEngine([])` with an empty parsed array. The private `compileRules([])` path is the correct internal initializer.
- Corrected the initializer in canonical and GeckoView-packaged engine modules. The test failures were integration regressions from this refactor, not rule matching failures; a fresh core run is required before declaring the fix verified.
- Expanded field-presence diagnostics and their regression test are included in the pending rerun.
- MiniBrowser Activity and existing build workflow remain unchanged.


### CI scheduling note — 2026-12-17
- GeckoView Host Compile run #33, ID `49945554732`, started after the packaged compiler initialization fix and is compiling the current branch.
- Core Tests run #127, ID `49945554822`, was cancelled by the rapid sequence of subsequent source commits under the workflow's cancel-in-progress concurrency policy. A fresh isolated core run is needed after the branch settles.


### Verified test-step result — 2026-12-17
- Core Tests run #127, ID `49945554822`, reached the test step successfully: **37 tests passed, 0 failed** (including resource-limit validation, public compiler rejection, request-field presence counters, simulated host cancellation, and package-copy equality).
- GitHub marked the overall run cancelled under rapid-push concurrency after the test step completed, so the test-step result is positive but a clean completed workflow run is still desirable.
- GeckoView Host Compile run #33, ID `49945554732`, is still in progress; wait for the final result before calling the Android host compile verified.


## 2026-12-17 — Compiler, limits, provenance, and host build verified

### Final automated verification checkpoint
- **LeafShield Core Tests** run #127, ID `49945554822`: SUCCESS — **37 passed, 0 failed**. JavaScript syntax checks passed; GeckoView package copies matched canonical source.
- **LeafShield GeckoView Host Compile** run #33, ID `49945554732`: SUCCESS — extension asset package validation passed and Kotlin host/probe Activity compiled against the pinned GeckoView 162 dependency.
- Core workflow concurrency was changed to avoid cancelling an active test run during rapid commits. This run completed successfully.

### Verified changes included in the run
- Request contract 1.1.0 preserves `initiatorUrl`, `originUrl`, and `documentUrl` independently.
- Engine 0.8.0 accepts rule-source text only at the public compiler boundary; parsed rule arrays are now internal-only.
- Engine and repository configured limits reject zero, negative, fractional, infinite, and over-ceiling values.
- Repository 0.2.0 applies validated list/source/rule limits.
- Request diagnostics count presence of frame/document/provenance fields without storing their values.
- GeckoView packaged JS copies match canonical modules.

### Still not verified
- Live GeckoView 162 request cancellation on a physical Android device.
- Broad ad removal, third-party classification, and production readiness.
- The isolated runtime probe remains the required device-level proof. A probe PASS will prove only the narrow controlled request-cancellation scenario.

### Protected files and workflow
- MiniBrowser `MainActivity.kt`: unchanged.
- Existing MiniBrowser build workflow: unchanged.
- GhostLeaf browser/UI: remains paused.


## 2026-12-17 — Fix isolated probe result-token mismatch

### Audit finding
- The probe page previously sent descriptive human-readable status strings, while the overall PASS predicate compared against exact lowercase tokens `cancelled` and `loaded`. A genuine blocked-script error could therefore never satisfy the PASS predicate.

### Changes
- Changed the probe page to report stable tokens: blocked script `cancelled` on error and `loaded` on load; control script `loaded` on load and `error` on error.
- Kept server-side confirmation as a separate requirement: blocked resource must not reach the local server, and the allowed control resource must reach it.
- Bumped probe extension/app version to 0.3.0 (Android versionCode 3).
- Added a regression test that checks the Kotlin probe result tokens agree with the PASS predicate.

### Verification
- Core test and Android host compile reruns are triggered by this source update.
- Fresh isolated probe APK build is expected from the path-filtered workflow.
- Physical-device runtime result remains pending.


## 2026-12-17 — LeafShield 0.3.0 probe artifact and final CI checkpoint

### Probe 0.3.0
- Corrected the blocked-script result-token mismatch in the on-screen probe; the page now sends exact machine-readable outcomes (`cancelled`, `loaded`, `error`).
- PASS still requires both independent server-side checks: `/blocked.js` never reaches the local server and `/allowed.js` does.
- Added regression assertions tying the Kotlin Activity's report tokens to the PASS predicate.
- Bumped the probe extension to 0.3.0 and Android APK versionCode 3/versionName 0.3.0.

### Automated verification
- **LeafShield Core Tests** run #140, ID `49946173444`: SUCCESS — 37 passed, 0 failed; includes the probe-token consistency assertions, syntax checks, and GeckoView package parity.
- **LeafShield Core Tests** run #141, ID `49946256097`: SUCCESS — 37 passed, 0 failed.
- **LeafShield GeckoView Host Compile** run #38, ID `49946256163`: SUCCESS — extension asset checks passed and Kotlin probe Activity/host helper compiled against GeckoView 162.
- **LeafShield Runtime Probe APK** run #8, ID `49946031860`: SUCCESS — APK built, uploaded, and artifact availability verified.
  - Artifact: `LeafShield-Runtime-Probe-APK`
  - Artifact ID: `17065229721`
  - Size: `102,809,770` bytes
  - SHA-256: `7896f323c6305fea8fa597194e70005ec62850a22ec6556729561a7df7f2c43c`
  - Expires: 2026-12-31.

### Honest completion boundary
- Source-level engine hardening, deterministic core tests, package parity, Kotlin host compilation, and isolated probe APK build are verified.
- Physical-device GeckoView 162 cancellation is still NOT VERIFIED until the user installs/runs probe 0.3.0 and sees PASS.
- Production host has no default rule pack; without independently authored and installed rules, it blocks no requests. No third-party filter lists were added.
- Third-party classification, cosmetic filtering on-device, comprehensive ad removal, and production readiness remain unverified.
- MiniBrowser `MainActivity.kt` and its existing build workflow remain unchanged. GhostLeaf browser/UI remains paused.


## 2026-12-17 — First owned default rule pack activated

### Changes
- Added `LEAFSHIELD/src/leafshield-default-rules.js` and a byte-identical GeckoView package copy.
- Authored five narrow rules in LeafShield's own syntax for documented Google Publisher Tag / AdSense script endpoints and Google Ad Manager ad-server paths.
- Rule evidence links point to Google's own publisher documentation; no third-party filter list, external subscription, or adblock-rust dependency was added.
- Updated the GeckoView manifest to load the default-rules module before the background entry point.
- Updated the background entry point to pass the owned starter pack to the runtime instead of an empty default list. First startup persists the defaults through the generic rule repository.
- Added `LEAFSHIELD/tests/default-rules.test.js` for positive matching, negative/control cases, evidence metadata, and repository persistence.
- Documented that this is limited starter coverage, not comprehensive ad/tracker blocking or YouTube in-stream ad removal.

### Verification status
- Files committed to `minibrowser-standalone`: PASS.
- Fresh core CI for the new rules: PENDING.
- Fresh GeckoView package/host compile: PENDING.
- Fresh production APK integration: NOT DONE.
- Physical-device runtime cancellation: NOT VERIFIED; the separate 0.3.0 probe remains required.
- MiniBrowser `MainActivity.kt` and existing MiniBrowser workflow: unchanged.
- GhostLeaf browser/UI remains paused.

### Next tasks
1. Confirm core tests and GeckoView host compile pass with the default pack.
2. Inspect the actual 0.3.0 probe APK on the user's Android phone and obtain its visible PASS/FAIL result.
3. Audit the production host's extension-install/startup integration separately; do not edit MiniBrowser `MainActivity.kt` without an explicit integration decision.
4. Expand the owned rule corpus only with documented, tested, narrowly scoped rules and preserve compatibility exceptions.


## 2026-12-17 — Startup wiring test and reusable integration guide

### Changes
- Added a static integration test proving the production GeckoView manifest loads `src/leafshield-default-rules.js` before `background.js`, and that the background bootstrap passes `LeafShieldDefaultRules.getLists()` to the runtime.
- Added `LEAFSHIELD/INTEGRATION_GUIDE.md` with asset packaging, built-in extension installation, shared-runtime lifecycle, error handling, and verification boundaries.
- Preserved the integration boundary: no MiniBrowser Activity, navigation, tabs, or UI code changed.

### Verified results
- Core Tests workflow #151: SUCCESS — 42 tests passed, 0 failed.
- GeckoView Host Compile workflow #42: SUCCESS — production extension assets validated and Kotlin installer/probe Activity compiled against pinned GeckoView 162.
- Runtime Probe APK workflow #9: SUCCESS — isolated diagnostic APK uploaded as artifact `LeafShield-Runtime-Probe-APK` (artifact ID `17067667970`).
- These are CI and build validations. Physical-device request cancellation remains UNVERIFIED until the probe screen displays PASS.

### Next
1. User installs the diagnostic APK and runs the local request-cancellation test on Android.
2. Review any FAIL/INCOMPLETE result and correct the GeckoView host integration.
3. Expand the first-party rule corpus with documented sources, regression tests, and compatibility exceptions.
4. Perform broader real-site validation before declaring a production release.


## 2026-12-17 — Full production-runtime rule dispatch regression

### Change
- Extended `LEAFSHIELD/tests/default-rules.test.js` to instantiate the actual production runtime with its real engine, storage adapter, GeckoView WebRequest adapter, YouTube guard, cosmetic adapter, and request contract.
- The test starts the runtime with the owned starter pack, verifies persistence and listener installation, dispatches a matching script request and expects `{ cancel: true }`, dispatches a nonmatching control request and expects allow, then verifies clean listener disposal.

### Verification
- Core Tests workflow #152: SUCCESS — 43 tests passed, 0 failed.
- This verifies the composed runtime in a simulated WebExtension host. It does not replace the physical GeckoView device probe.


## 2026-12-17 — Verified integration package produced

### Deliverable
- Added `.github/workflows/LeafShield-Integration-Package.yml`.
- Workflow reruns the full 43-test core suite, validates the production extension manifest and asset paths, verifies the owned-default-rules load order, and packages the GeckoView extension, Android installer, integration guide, release notes, and checksums.
- Package workflow #2: SUCCESS on commit `80dba44f9eca66c5b5c19b508847ce75151ecaf5`.
- Downloadable artifact: `LeafShield-GeckoView-Integration-Package`, artifact ID `17070272439`, retained through 16 January 2027.

### Current verified engineering checkpoint
- Core test suite: 43 passed, 0 failed.
- GeckoView 162 host compile: passed.
- Runtime diagnostic APK: built and uploaded.
- Reusable GeckoView integration package: built and uploaded.
- Real device request-cancellation result: still pending.
- Comprehensive real-world ad/tracker coverage: still pending; starter rules are deliberately limited.
