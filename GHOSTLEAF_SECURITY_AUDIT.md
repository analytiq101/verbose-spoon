# GhostLeaf Security Audit

Date started: 2026-12-19 (IST)  
Repository: `analytiq101/verbose-spoon`  
Audit branch: `ghostleaf/security-hardening-audit`  
Base commit: `1ae01c7b4d9f1f721d3ca4e9ff39569aaffa8431`  
Build baseline: Build #124, run `50498534534` (successful).

## Scope

Review the complete generated-source pipeline and the source it emits: Android manifest and resources, GeckoRuntime/GeckoSession setup, navigation and permission delegates, WebExtension message paths, uBlock Origin package preparation and registration, identity/database/key handling, vault, downloads, Flutter MethodChannels, and CI checks.

## Confirmed baseline controls

- Android backup disabled; cloud backup and device transfer exclude app data.
- Cleartext traffic disabled and system CA trust anchors selected.
- GeckoView HTTPS-only mode, TLS 1.2 minimum, 0-RTT disabled, mixed-content display blocking, certificate pinning enforcement, Fission, and Safe Browsing defaults configured.
- GeckoView remote debugging and about:config disabled.
- Web content permissions default to deny; Android runtime permission requests are rejected.
- Identity-scoped Gecko storage contexts; encrypted identity-sensitive database fields and Android Keystore-wrapped identity keys.
- Temporary identities are not persisted.
- Private/local address checks exist in both native navigation policy and the GhostLeaf WebExtension request handler.

## Findings and remediation

| ID | Severity | Finding | Action |
|---|---|---|---|
| GL-SEC-001 | Medium | Blocked-navigation event included the complete URL, potentially exposing authentication or tracking query values to event consumers. | Removed full URL from the event payload; retain scheme, source/destination host and reason only. |
| GL-SEC-002 | Medium | uBlock Origin's install-success callback did not handle a null extension result. | Reset install state and emit a degraded-security event so the condition is visible and retryable. |
| GL-SEC-003 | High | Identity lock closed/deactivated sessions but left the decrypted per-identity key in a reusable in-memory cache; cached bytes were not zeroed and key retrieval had no lock gate. | Cache now stores zeroable byte arrays, clears them on lock/forget, and refuses retrieval while locked. Lock persistence is ordered before key eviction; deferred tab persistence skips locked identities. Automated source contracts added. Runtime and crash-recovery tests remain required. |
| GL-SEC-013 | Medium | The identity-lock callback persisted tabs and evicted the key asynchronously after the identity was already reported locked; a fast unlock could race the pending key eviction. | Added a per-identity lock-in-progress gate. Unlock is rejected until tab persistence and key eviction complete; lock-all also enters the same transaction. Stress testing remains required. |
| GL-SEC-014 | High | The Fast (public) download path fetched an origin-redacted URL rather than the original file URL and did not bind the direct task to its identity. The webpage image menu also used Android DownloadManager, bypassing GhostLeaf's encrypted vault, size/risk checks and cancellation controls. | Removed the Fast (public) path and direct system image downloader. Accepted downloads now stream the original Gecko response into the encrypted vault; start failures mark the task failed and release/cancel the token. Image menu now copies/shares the address instead of bypassing browser download controls. Device verification remains required. |
| GL-SEC-015 | Medium | setLock() changed PIN material and lock configuration outside the same synchronization boundary used by lock() and markUnlocked(). Concurrent configuration and lock/unlock operations could observe or persist a mixed lock state. | Serialized the complete setLock() transaction on the IdentityManager monitor shared with lock/unlock operations, including PIN material, flags, key state and database writes. Runtime concurrency testing remains required. |
| GL-SEC-016 | Medium | verifyPin() was callable concurrently on the IO executor while mutating pinFails, pinNext and legacy PIN-hash migration state without synchronization. Concurrent guesses could lose counter increments and weaken the five-failure exponential lockout. | Serialized PIN verification and its persistence; reject verification while an identity's lock transaction is still evicting its key. Add concurrency regression coverage and retain device/runtime stress testing. |

## Open review items

These are not declared vulnerabilities or fixes yet; they require deeper code review and test evidence:

1. DNS rebinding and hostnames resolving to private/local IP addresses after navigation checks.
2. Download response size enforcement, cancellation races, cache cleanup and identity ownership.
3. Vault corruption/tamper behavior, atomic metadata updates, key invalidation and recovery.
4. Identity lock/unlock lifecycle across app backgrounding, process death and concurrent operations (the lock-in-progress gate, serialized lock configuration and serialized PIN lockout are implemented; stress and crash-recovery tests remain open).
5. WebExtension message validation, native-port lifetime and trust boundaries between content scripts and native code.
6. uBlock Origin runtime installation, private-session behaviour, filter-list updates and user-facing dashboard access.
7. Android release signing, dependency provenance, generated-source reproducibility and supply-chain checks.
8. Real-device tests for certificate errors, malicious redirects, local-network access, file downloads, identity isolation and YouTube compatibility.
9. Stress tests for simultaneous tab persistence and identity lock, plus process death during the persist-then-key-evict sequence.

## Verification policy

A static source check or successful APK build is not proof of runtime security. Each finding will be recorded with severity, affected source, remediation commit, automated test result and (where necessary) on-device confirmation. Do not describe GhostLeaf as fully secure while any material item remains unverified.


## 2026-12-19 — Vault and download lifecycle hardening

- Finding GL-SEC-004 (high, vault integrity): an existing encrypted vault index that failed authentication or JSON parsing was silently treated as an empty vault. Index replacement also deleted the previous index before confirming the replacement succeeded. Blob reads similarly hid authentication failures, and blob replacement could delete the old blob on a failed rename.
- Remediation: an existing unreadable/invalid index now fails closed with an explicit error; index and blob writes use unique temporary files, flush file data, and preserve the old file if replacement fails. Blob authentication failures are no longer reported as an empty/missing value. Vault deletion stages the encrypted file and attempts rollback if index replacement fails.
- Finding GL-SEC-005 (medium, download lifecycle): cancellation only removed pending offers; it did not retain or close the stream for an active download. The native cancel route also did not enforce identity ownership.
- Remediation: active download jobs now retain their input/output streams, cancellation checks identity ownership and closes active streams, and the worker removes active state in a finally block. Downloads reject non-positive limits and Content-Length values above the configured cap before streaming, and enforce the byte cap before writing each chunk.
- Automated source-contract checks added for the fail-closed vault/index behavior and identity-scoped download cancellation.
- Verification: pending CI build and Kotlin/Flutter source checks. No device-level corruption, crash-injection, or slow-stream cancellation test has yet been run.

## 2026-12-19 — DNS/private-network review

- Finding GL-SEC-006 (high, open): native isPrivateHost and the WebExtension isLocalRequest reject local suffixes and literal private IP representations, but ordinary DNS hostnames return as non-local without resolving their A/AAAA records. A hostname that resolves to a private/local address can therefore pass these checks. DNS rebinding also creates a time-of-check/time-of-use gap if a separate preflight lookup is added.
- Mitigation now implemented in the audit branch: the built-in GeckoView WebExtension requests the Firefox dns permission and asynchronously resolves each HTTP(S) hostname through browser.dns.resolve before allowing the request. Any private/local address in the A/AAAA answer, empty answer, lookup failure, or unavailable DNS API is blocked. The listener returns a Promise through webRequestBlocking, covering top-level and subresource HTTP requests. This must pass the generated runtime tests and be verified on the target GeckoView build. Residual limitation: a DNS lookup check is not a formal connection pin; verify resolver cache reuse and rebinding behavior on-device before closing the finding.


## GL-SEC-006 mitigation test status

The branch now uses the Gecko WebExtensions DNS API with asynchronous blocking request handling. It checks all returned addresses and fails closed for DNS failures or missing API support. The generated runtime test mocks a mixed public/private answer and a DNS failure to verify blocking. This is a mitigation, not yet a proof against DNS rebinding; the Gecko resolver's answer must be confirmed to be the one used by the ensuing connection.


## 2026-12-19 — Download staging, socket pinning, and identity cancellation

- Finding GL-SEC-007 (medium, plaintext staging): Gecko-session downloads are first written as plaintext under the app cache before being encrypted into the vault. A failed vault import could leave the plaintext file until a later cleanup, and the startup cleanup previously ignored nested directories and deletion failures.
- Remediation: failed session imports now delete their staging file in finally; startup uses a separate recursive stale-temp purge that verifies each deletion and fails closed if plaintext cannot be removed. The ordinary cancel-all purge path remains separate.
- Finding GL-SEC-008 (high, download DNS time-of-check/time-of-use): the normal Dart download path checked DNS in a preflight guard, then allowed HttpClient to resolve the hostname again when opening the socket. A changed DNS answer could therefore differ from the address that was checked.
- Remediation: the download HttpClient now uses a custom connection factory that resolves the host, rejects the request if any returned address is private/local, and connects the socket directly to the selected checked IP. HTTPS uses SecureSocket with the original hostname for SNI and certificate validation. The download client is explicitly direct; Tor mode already disallows this direct-download path.
- Finding GL-SEC-009 (medium, locked-identity cancellation): the native download-cancel route required the identity to be unlocked, so cancellation could fail after the identity had been locked. The identity-locked event also did not cancel its active session downloads.
- Remediation: cancellation now relies on the download registry's token/identity ownership check rather than decrypting/opening the identity; the Dart callback is awaitable, and identity lock cancels that identity's active session downloads.
- Verification: pending grouped CI build. Socket pinning, TLS behavior, cancellation races, and plaintext cleanup still require target-device tests.

## GL-SEC-006 follow-up — Tor and WebSocket handling

- The DNS guard now covers HTTP, HTTPS, WS, and WSS requests. GhostLeaf's own blocking rules are evaluated before any DNS lookup, avoiding extra DNS queries for hosts already blocked by GhostLeaf rules.
- Mozilla documents NS_ERROR_UNKNOWN_PROXY_HOST when browser.dns.resolve is used while DNS is delegated through a SOCKS proxy. The guard treats only that specific error as remote SOCKS DNS mode; other DNS errors still fail closed. GhostLeaf Tor mode configures SOCKS remote DNS and disables direct fallback, so the browser does not fall back to local DNS.
- Residual privacy limitation: uBlock Origin is a separate extension. The order in which independent extensions' blocking listeners run must be verified on-device; a DNS lookup could still occur for a request that uBlock Origin independently blocks. Do not claim this is fully resolved until tested.
- Residual rebinding limitation: the Gecko DNS guard does not pin Gecko's actual browser socket to the checked address. The normal Dart download path is pinned separately; the main Gecko browsing path still requires real-device rebinding and proxy tests.


## GL-SEC-010 — Build supply-chain reproducibility (open, partially remediated)

- Finding: the generated Android scaffold used Gradle 9.6.0 without distributionSha256Sum, and the Gradle wrapper JAR was inherited from the Flutter scaffold without a separate integrity check. Pub dependencies were resolved from semver ranges without a committed pubspec.lock, and GeckoView uses the dynamic 162.+ selector.
- Remediation in this branch: the generated wrapper now pins the Gradle 9.9.4 binary distribution SHA-256; Gradle 9.6.0 is no longer used. The wrapper JAR remains supplied by the pinned Flutter 3.50.0 scaffold; its checksum is not independently verified. Direct Dart dependencies shared_preferences 2.5.6 and flutter_lints 4.0.0 are exact-version pins. Build #171 captured a generated pubspec.lock and resolved GeckoView version as CI evidence; the lockfile is not yet committed. The GeckoView dependency is now pinned to the exact Build #171 resolution, 162.0.20261214154921, and the workflow asserts that exactly one such dependency is generated.
- Remaining open: commit and enforce the captured pubspec.lock; add reviewed Gradle dependency verification metadata for transitive artifacts; verify Android Gradle Plugin and Maven plugin artifacts. Until those steps are complete, dependency resolution is not fully reproducible.


## Build #130 workflow-script correction

The first Gradle-checksum workflow edit had over-escaped newline and shell line-continuation characters. The build was superseded before any artifact was produced. The next commit corrects the workflow literals; checksum values remain the official Gradle 9.6.0 values.


The wrapper-properties line separator is now written using chr(10) in the workflow's Python step, avoiding shell/YAML/Python escape ambiguity.


Workflow correction: wrapper.properties line endings are now emitted with chr(10), avoiding escape ambiguity.


## Gradle wrapper JAR verification limitation

The official Gradle release-checksums page publishes a wrapper JAR checksum, but the attempted direct wrapper JAR download URL returned 404. The build therefore retains the wrapper JAR from the pinned Flutter 3.50.0 scaffold and verifies the Gradle distribution ZIP with distributionSha256Sum. Wrapper JAR checksum verification remains open; do not claim it is independently verified.


## Build #134 workflow regression

The Gradle-wrapper cleanup accidentally removed the leading curl command from the uBlock Origin download step while filtering the obsolete wrapper-JAR download lines. The checksum and Gradle distribution pin were intact. Restored the uBlock download command; no application source changes are needed for this workflow-only failure.


## Build #135 source-contract correction

Build #135 passed source generation, DNS runtime tests and Dart analysis, but the added socket-pinning source contract searched for assignment syntax that did not match the actual Dart cascade syntax. The implementation uses cascade sections (..connectionFactory and ..findProxy); the contract now checks those exact expressions. This is a test expectation correction, not an application-code change.


## GL-SEC-011 — IPv6 transition and special-use address classification (medium, remediation added)

- Finding: the native, Dart download and WebExtension policies were not fully aligned for deprecated IPv4-compatible IPv6 addresses (::/96), 6to4 (2002::/16), Teredo (2001:0000::/32), local-use NAT64 (64:ff9b:1::/48), and deprecated IPv6 site-local ranges. The Dart IPv4 helper also omitted the three documentation-only IPv4 ranges already rejected by native/WebExtension checks.
- Remediation: all three policy layers now reject IPv4-compatible ::/96, 6to4, Teredo, local-use NAT64 and site-local IPv6; native policy rejects scoped IPv6 literals; Dart IPv4 classification now matches the reserved documentation ranges. Added Kotlin, Dart and WebExtension runtime cases.
- Verification: pending Build #137. This is address classification hardening, not a replacement for DNS rebinding tests.

## GL-SEC-012 — Identity teardown did not stop standard downloads (medium, remediation added)

- Finding: identity teardown only canceled Gecko-session downloads. Standard Dart HttpClient downloads could continue after identity lock/removal, and their partial plaintext staging file could remain in the cache because the cancellation path closed the client but did not wait for the write lock and delete the partial file.
- Remediation: identity teardown now routes all non-finished tasks through the common cancellation method. The method sets the stop flag, closes the client, serializes partial-file cleanup through the task I/O lock, and marks the task canceled. The run method checks the stop flag before starting work and after staging-file setup, preventing queued work from starting after cancellation.
- Verification: pending Build #137. Device tests must confirm active downloads stop immediately on identity lock and no partial plaintext file remains.


## GL-SEC-012 implementation correction

The task I/O guard is the project's custom _Mutex with a run() method, not a synchronized() method. The cancellation implementation and source contract now use the existing run() API; the previous Build #137 analyzer failure was a compile-time API mismatch, not a change to the cancellation design.


## GL-SEC-012 follow-up — cancellation retry race

- Review found that the standard download retry loop and stream pump checked the pause/halt flag but not the separate cancellation stop flag. A closed connection could therefore enter a retry delay and attempt another range request after identity cancellation.
- Remediation: both retry-loop checks and the stream write loop now stop on either pause/halt or cancellation. Session cancellation also preserves a concurrently completed/finishing download state, and the session-token ownership map is cleared after cancellation.
- Verification: pending Build #139; device cancellation tests remain required.

## GL-SEC-006 follow-up — Tor DNS error classification

- The remote-SOCKS-DNS exception check now examines the error message, name, and code instead of selecting only the first available field. Added a runtime test where NS_ERROR_UNKNOWN_PROXY_HOST appears only in the error name.
- Verification: pending Build #139. Real GeckoView Tor-mode behavior remains a device-test requirement.

## Verified Build #138

- Build #138 passed the Gradle distribution checksum path, source generation, uBO packaging/registration, request-filter runtime tests, Flutter analysis, UI contracts, Dart tests, native Kotlin security-policy tests, split-ABI release APK build, signing, checksum generation and artifact upload.
- Signed artifact GhostLeaf-Test-138: archive SHA-256 b72059649d69e3c0a4c0fa8d510fcf52498fc524dfe96e42fa4c8297ece47450; artifact ID 17319973270; expires 2027-01-18.
- The pre-sign APK artifact is not the install candidate; use GhostLeaf-Test-138 from the sign-release job.
- Automated verification is green, but DNS rebinding, Tor, download cancellation and identity isolation still require device testing.


## Verified Build #139 — cancellation and Tor DNS follow-up

- Branch: `ghostleaf/security-hardening-audit`
- Commit: `0b6620c115b70bcd29da433b8872ce6b5ed0c790`
- Run: `50514186694` — completed successfully. Build and sign-release jobs passed; engine-check was skipped by the workflow condition.
- Verified workflow stages: source generation; pinned uBlock Origin 1.77.4 package checksum and manifest preparation; Probe/Rules integration; background-tab media handling; generated request-filter runtime tests; Flutter analysis; UI contracts; Dart tests; Kotlin security-policy tests; split-ABI release APK build; signing and checksums.
- Artifact: `GhostLeaf-Test-139`, artifact ID `17319949982`; signed test artifact, expires 2026-12-26.
- GL-SEC-012 follow-up: retry and stream-write paths now check cancellation state; session cancellation preserves completed/finishing state and releases token ownership. Automated source contract passed.
- GL-SEC-006 follow-up: Tor remote-DNS marker detection now checks error message, name and code; automated runtime cases cover message and name. Actual GeckoView/Tor resolver behaviour remains unverified on-device.
- Important limitation: Build #139 is an automated build/test checkpoint, not a device security certification. It does not close DNS rebinding, identity-lock race, vault crash-recovery, download cancellation, or uBlock private-session/dashboard runtime checks.

## Next security work after Build #139

1. Complete a version/provenance review before pinning GeckoView: current generated Gradle source still declares `org.mozilla.geckoview:geckoview-omni:162.+`. Do not replace this with an assumed version; first establish the exact artifact resolved by a successful build and verify its published checksum/release provenance.
2. Add a reproducible dependency lock/verification path for Flutter and Gradle transitive dependencies. Current workflow pins Gradle distribution checksum and two direct Dart dependencies, but does not yet establish full dependency reproducibility.
3. Perform on-device checks for DNS rebinding and Tor remote DNS, identity isolation/lock recovery, vault corruption and interrupted writes, download cancellation and plaintext cleanup, uBlock filter updates/private browsing/dashboard access, and YouTube filter-menu interaction.
4. Keep the security status as partially verified until these checks have evidence. Do not label GhostLeaf fully secure based only on CI.


## 2026-12-20 — GL-SEC-010 supply-chain follow-up: GeckoView pin

- Build #171 (run 50570466164, commit 70923c4cbc39d01298eca37ef8f4741d88bcbc48) completed successfully and its dependency-audit artifact recorded the resolved GeckoView version as 162.0.20261214154921.
- The artifact identity and version were cross-checked against the Mozilla Maven repository's published coordinates. The generated Android dependency is now pinned to org.mozilla.geckoview:geckoview-omni:162.0.20261214154921 in all three generated Gradle templates; the floating 162.+ selector is removed.
- Added a CI guard requiring exactly one generated dependency with that exact coordinate and rejecting the floating 162.+ selector.
- The Gradle wrapper is now pinned to 9.9.4 with its distribution SHA-256; Build #171 confirmed the wrapper and build succeed. The Gradle setup action is pinned to v6.5.0, and Build #171 logs contained neither the Node.js 20 deprecation warning nor the old Gradle 9.6.0 warning.
- Still open: independently reviewed checksum/verification metadata for GeckoView and all transitive Maven artifacts; commit and enforce the captured pubspec.lock; verify Android Gradle Plugin and Maven plugin provenance. The GeckoView exact-version pin is a reproducibility improvement, not a claim that the artifact is independently signed or fully verified.
- Verification of this pinning change is pending the next CI run. uBlock Origin 1.77.4 and browser runtime code are unchanged.


## 2026-12-20 — uBlock Origin removal decision

The Build #180 device test showed a startup banner stating that uBlock Origin started,
but its dashboard URL failed strict origin validation and was disabled. The user also
reported that this build crashed during use and explicitly requested removal of uBO.
The bundled XPI download/preparation, runtime registration, dashboard-origin exception,
Settings entry point and APK localization check have therefore been removed from the
active build pipeline. GhostLeaf-owned request filtering remains separate and is not
replaced by a third-party extension.

GeckoView's documented `WebExtensionController.install(String)` API can download a
Mozilla-signed remote XPI, verify its signature and manifest, and request an embedder
permission prompt. This establishes technical feasibility for a future optional,
user-initiated add-on flow; it does not mean that flow is implemented or that the
current uBO integration is safe. Do not silently reintroduce automatic installation.
Any future add-on manager must be separately designed, permission-reviewed and tested.

Verification: pending the next grouped CI run. Device acceptance of the no-uBO build
is still required. The GhostLeaf-owned ad/tracker blocker remains planned work.


## 2026-12-20 — Audit paused; implementation handoff

The user instructed that the ongoing audit stop and implementation begin from collected findings. Do not continue adding speculative audit findings unless implementation exposes a concrete defect. The initial LeafShield NSFW work is recorded in the completion register; it is an original curated seed and is not copied from third-party filter feeds.


## GL-SEC-013 — Identity lock/unlock transaction race (medium; source remediation added)

- Finding: the native lock path removed the identity from the unlocked set and emitted `identityLocked` immediately, while tab persistence and `keys.lock(identityId)` ran asynchronously. An immediate unlock could call `keys.unlock(id)` before the queued lock task zeroed the cache, leaving the UI and key-cache state out of sync.
- Remediation: added a per-identity `locking` gate. A lock transaction enters the gate before session teardown; `markUnlocked` refuses unlock while the transaction is pending; the tab manager clears the gate only after persistence and key eviction. `lockAll` explicitly enters the same path for identities that previously had no lock method.
- Verification: source-contract check added. Concurrent lock/unlock, app-background, process-death and crash-recovery tests still require device/runtime evidence.

## GL-SEC-014 — Download path integrity and policy bypass (high; source remediation added)

- Finding: the “Fast (public)” path used `safeDownloadDisplayOrigin`, which intentionally strips the resource path, query, fragment and non-default port. The direct Dart downloader therefore fetched an origin URL rather than the original resource. That direct task also did not carry its originating identity ID, so identity teardown could not reliably cancel it. Separately, the webpage long-press image downloader called Android's system DownloadManager directly, writing outside GhostLeaf's encrypted vault and bypassing the browser's size/risk/cancellation lifecycle.
- Remediation: removed the origin-only Fast path; accepted downloads now use the original Gecko `WebResponse` token, preserving the exact response and identity ownership. A failed native start now marks the Dart task failed, clears token ownership and attempts native cancellation. Removed the system DownloadManager image action and replaced it with Copy image address and Share image link (text/plain).
- Verification: source-contract checks added. Test successful/cancelled downloads, lock an identity during transfer, and verify no public Downloads file or plaintext staging remains on the target phone.


## GL-SEC-015 — Identity lock configuration race (medium; source remediation added)

- Finding: setLock() changed PIN salt/hash, failed-attempt state, lock method, locked/auto-lock flags and key availability while only a smaller inner block was synchronized. lock() and markUnlocked() use the same IdentityManager monitor, so concurrent configuration could race a lock/unlock transition and persist a mixed configuration.
- Remediation: synchronized the complete setLock() transaction on the IdentityManager monitor. PIN material, lock flags, key state and permanent-identity persistence now execute under the same monitor as lock/unlock operations.
- Verification: added a generated-source regression contract. Runtime concurrent configuration/lock/unlock and process-death tests remain required.

## GL-SEC-016 — Concurrent PIN lockout counter race (medium; source remediation added)

- Finding: verifyPin() runs on the IO executor and was not synchronized. Parallel attempts could race updates to pinFails, pinNext and PIN-hash migration state, losing failed-attempt increments before the five-attempt lockout threshold.
- Remediation: synchronized the complete verification and persistence transaction; reject attempts while the identity lock transaction is still completing key eviction. A correct PIN cannot clear lockout state during an in-progress lock.
- Verification: added a generated-source regression contract. Parallel wrong-PIN attempts, lockout escalation and process-restart persistence still require runtime stress testing.


## GL-SEC-017 — Built-in filtering startup race (medium; source remediation added)

- Finding: TabManager.startRuntime() initiated asynchronous GeckoView built-in extension installation and returned immediately. Native boot then marked the browser started and exposed tabs before the extension installation callback completed. An early navigation could therefore run without GhostLeaf's own request-filter listener. Installation failure only emitted a warning and left browsing available with Gecko Enhanced Tracking Protection as a weaker fallback.
- Remediation: startRuntime() now completes through a callback only after extension installation and private-browsing configuration succeed. Concurrent boot callers are coalesced and all wait for the same result. A failed or incomplete installation fails native boot instead of exposing an unfiltered browser; a later boot attempt can retry.
- Verification: generated-source UI contract added. GeckoView installation timing, failure/retry and first-request ordering still require runtime/device confirmation.


## 2026-12-21 — Build #198 verification and current architecture correction

- Build #198 / run [50705334819](https://github.com/analytiq101/verbose-spoon/actions/runs/50705334819) passed the generated-source, request-filter runtime, Flutter analysis, UI contract, Dart, native Kotlin and split-ABI APK build stages. The sign-release job uploaded `GhostLeaf-Test-198` (artifact ID `17397907993`).
- The artifact is DEBUG-signed because the workflow falls back to Flutter's debug signature when `KEYSTORE_BASE64` is absent. It is not a production release. The optional scheduled engine check was skipped.
- GL-SEC-017 source-contract batch is now CI-verified; first-request ordering and failure/retry behaviour remain device/runtime checks.
- **Architecture correction:** bundled uBlock Origin was intentionally removed from the active build after the user-reported dashboard failure and crash. Older uBO packaging/runtime references in this audit are historical. Current filtering is GhostLeaf-owned; no automatic third-party extension installation is part of this branch.
- The physical-device checklist is updated to target Build #198. CI success does not close DNS rebinding, Tor remote-DNS, vault corruption/recovery, identity concurrency/process-death, download cleanup/TLS, UI acceptance or production signing.


## GL-SEC-018 — Sensitive transient plaintext and key buffers are not consistently zeroized (medium; confirmed source finding)

- Affected source: generated `VaultManager.importFile()`, `VaultManager.decryptTo()`, `VaultManager.readIndex()`, `KeyVault.hmacHex()`, `KeyVault.open()`, `IdentityDb.enc()/dec()` and `IdentityManager.sealPin()/hashPin()`.
- Evidence: vault import allocates two 1 MiB plaintext buffers and does not clear them after encryption; vault decryption writes each plaintext chunk to the sink without clearing the returned byte array; the vault index plaintext buffer is cleared only on successful parsing; identity database decryption returns a plaintext byte array directly into an immutable String without clearing the byte array; PIN derivation and HMAC helpers leave intermediate derived-key arrays to garbage collection.
- Impact: sensitive plaintext and derived key material can remain in process memory longer than necessary. This is a memory-hardening issue, not evidence that encrypted-at-rest data is exposed.
- Planned remediation: keep references to vault import buffers and zero them in `finally`; zero each decrypted chunk after writing; clear index plaintext in a `finally` block; use scoped temporary arrays for DB encryption/decryption and PIN derivation, clearing them after use; clear HMAC derived key and input arrays where practical.
- Required tests: generated Kotlin tests for import success/failure cleanup, decrypt sink success/failure cleanup and PIN derivation cleanup. Do not claim that Java immutable Strings or provider-internal key copies can be reliably zeroized.

## GL-SEC-019 — Identity database authentication/decryption failures are silently converted to empty values (high; confirmed source finding)

- Affected source: generated `IdentityDb.dec(i, col, b)`.
- Evidence: the function catches every exception from `KeyVault.open()` and returns an empty string. Authentication-tag failure, ciphertext corruption, wrong key, locked identity or provider error can therefore appear as a legitimate empty URL/title/bookmark/history field.
- Impact: tampering or data corruption is hidden from the caller and can silently produce incomplete or misleading identity data. This differs from the vault manager, which fails closed on unreadable authenticated data.
- Planned remediation: preserve the decryption exception and surface a stable integrity/decryption error; do not replace authenticated-data failures with empty strings. Review call sites so an affected record is reported as unavailable without overwriting the encrypted source row.
- Required tests: generated Kotlin tests for successful round-trip, modified ciphertext/tag rejection, wrong identity/AAD rejection and proof that failed reads do not rewrite or delete the original database row.


## GL-SEC-020 — Clear Identity Data reports completion before cleanup is verified (high; confirmed source finding)

- Affected source: generated `Core.clearIdentityData()` in `tooling/generate-source.sh`.
- Evidence: `clearDataForSessionContext()` is called inside a try/catch that discards exceptions; the database history/tab deletion is dispatched with fire-and-forget `Io.run`; the MethodChannel call returns and emits the cleared event without awaiting the database work or receiving confirmation that Gecko storage cleanup completed. The shared `Io.run` executor also suppresses uncaught task exceptions.
- Impact: the UI can report “Data cleared” even if Gecko storage deletion throws or the history/tab database cleanup fails. An immediate subsequent operation can race the asynchronous cleanup. The source itself documents that GeckoView's context-clear call has no completion result; identity deletion retains durable pending-wipe markers, but this clear-data path does not.
- Planned remediation: make the DB cleanup an awaited result with explicit failure propagation; surface Gecko storage submission failures; retain a durable pending-clear marker and prevent reuse/navigation of the context until the cleanup policy is satisfied (or clearly report that full disk cleanup is pending). Avoid claiming successful erasure on a fire-and-forget request.
- Required tests: force DB deletion failure and Gecko storage-clear submission failure; verify the UI receives failure rather than success; verify tab/history rows are not restored by a racing persistence task; verify pending cleanup survives process restart.


## 2026-12-23 — Grouped remediation prepared for GL-SEC-018 / 019 / 020

- GL-SEC-018 source remediation: vault import plaintext buffers are cleared in a finally block; each decrypted vault chunk and its ciphertext/nonce buffers are cleared after sink write; vault-index plaintext is cleared even when parsing fails; identity DB encryption/decryption byte arrays are scoped and cleared; PIN PBKDF2 character/derived arrays and HMAC input/derived-key arrays are cleared where controllable.
- GL-SEC-019 source remediation: identity DB field decryption no longer converts every exception into an empty string. It throws a stable IOException with the original cause; successfully decrypted byte arrays are cleared after conversion. This deliberately does not claim Java immutable Strings or provider-internal copies can be zeroized.
- GL-SEC-020 partial remediation: Gecko storage-clear submission exceptions now propagate; missing runtime fails closed; history/tab database deletion runs through the awaited Reply.io result instead of fire-and-forget; the result explicitly reports Gecko storage as clear_requested, not verified erased.
- GL-SEC-020 remains partially open: GeckoView exposes no completion callback for clearDataForSessionContext; this change does not prove on-disk storage erasure or persist a pending-clear marker across process death. Device/runtime acceptance and a durable retry policy remain outstanding.
- Updated the single comprehensive build workflow's generated-source contract checks for all three findings. No one-fix workflow was started; the next push-triggered workflow is the single grouped verification run.


## 2026-12-23 — Consolidated source audit: additional findings

### GL-SEC-021 — Clear-data can race queued tab/history writes (medium; source remediation CI-verified in Build #216; device acceptance pending)

- Evidence: tab snapshots, page-stop history inserts and title updates were dispatched asynchronously. Closing tabs and clearing the database did not invalidate or serialize already queued writes, so a stale write could run after the clear and restore rows.
- Remediation in the pending grouped source batch: per-identity persistence locks and generation epochs; clear-data gates new identity access, invalidates scheduled snapshots, closes sessions, serializes tab/history writes with the clear, and deletes history/tabs in one SQLite transaction. Lock-time tab persistence uses the same serialization lock.
- Build #216 passed source/UI contracts and Kotlin compilation; forced concurrency/process-death and phone acceptance remain required.

### GL-SEC-022 — Lock/PIN configuration used two independent database updates (medium; source remediation CI-verified in Build #216; device acceptance pending)

- Evidence: setLock() and lockAll() wrote identity settings and PIN fields separately. A database failure between those writes could persist a new lock method with stale or missing PIN material; the in-memory identity could also remain partially mutated.
- Remediation in the pending grouped source batch: updateLockState() writes all lock/PIN fields in one SQL row update; setLock() and lockAll() restore their prior in-memory state if persistence fails.
- Build #216 passed. Failure injection against SQLite is not yet available, so rollback remains source/compile-verified, not runtime-proven.

### GL-SEC-023 — Additional PIN/HMAC and password-blob buffers were not zeroized (medium; source remediation CI-verified in Build #216; device acceptance pending)

- Evidence: PIN verification left comparison arrays to garbage collection; sealPin() left the peppered candidate array; hmacHex() left its final digest array; password-vault blobGet/blobPut left decrypted/encryption-input byte arrays uncleared.
- Remediation in the pending grouped source batch: comparison candidates, pepper output, HMAC digest, and password blob plaintext byte arrays are cleared in finally blocks.
- This does not claim immutable Dart/Kotlin Strings or provider-internal copies can be zeroized. Build #216 source contracts passed; device/provider-internal verification remains limited.

### GL-SEC-024 — Password vault exposed passwords during editing and could overwrite damaged data (high; source remediation CI-verified in Build #216; device acceptance pending)

- Evidence: the password TextField used the default visible-text mode. PasswordStore.ensureLoaded() swallowed malformed JSON and treated it as an empty list; upsert/remove mutated the in-memory list before encrypted persistence succeeded.
- Remediation in the pending grouped source batch: password input is obscured by default with an explicit reveal control; malformed vault data is surfaced and mutations are disabled; saves/deletes persist a candidate list before committing it in memory; UI reports write failures.
- Added four Dart regression tests for malformed data, failed save, failed delete and successful save; all four passed in Build #216. Phone UX acceptance remains pending.

### GL-SEC-025 — App background/Exit did not await tab persistence (medium; source remediation CI-verified in Build #216; device acceptance pending)

- Evidence: appState(false) and _exitApp() could return/close the Activity after persistAll() had merely queued asynchronous database writes.
- Remediation in the pending grouped source batch: persistAllAwaited() serializes current tab snapshots and calls back only after writes finish; the native appState(false) response is delayed until persistence completes; explicit Exit remains open and reports an error if tab persistence fails.
- A follow-up lifecycle generation guard now prevents a delayed background callback from locking identities after the app has resumed. Build #216 passed; process-kill/device acceptance remains pending.

### GL-SEC-026 — A session download already in final vault-import stage may finish after identity lock (review item; not yet classified as a defect)

- Evidence: DownloadManager.dropIdentity() deliberately skips tasks already in the finishing state; sessionDone() imports the completed plaintext staging file into the app-wide encrypted vault. The transfer may have completed before the lock event, but the final import is not cancelled or awaited by identity lock.
- Required decision/test: confirm whether a completed download is allowed to finish after identity lock, and whether the app-wide vault is intentionally shared across identities. Do not call this a confirmed data leak without deciding the intended ownership model.

### GL-SEC-027 — Pending Gecko storage-wipe markers accumulate (low; open operational issue)

- Evidence: pending_wipe markers are intentionally retained because GeckoView has no completion callback; removePendingWipe() has no active call site. Every runtime start retries all recorded contexts.
- Impact: the table and startup cleanup work can grow with the lifetime number of deleted/temporary contexts.
- Required remediation: define a safe retention/retry policy that does not discard an unverified wipe request or repeatedly clear a context that has been reused. Do not remove markers on a timer without proving the context is no longer reused.

### GL-SEC-028 — Panic and Activity teardown can wait on download cleanup on the UI thread (medium; open)

- Evidence: panic() is called through Reply.ui and invokes downloads.dropAll(), which can wait for active jobs; onDestroy(finishing) also calls dropAll(). This can block the main thread for the cleanup timeout.
- Required remediation: move the wait off the UI thread while preserving the rule that destructive panic does not report success until plaintext staging cleanup has completed.

### GL-SEC-029 — Security-critical identity/vault concurrency paths lack runtime regression tests (coverage gap; open)

- Current generated Kotlin tests do not exercise IdentityDb lock-state transactions, authenticated database corruption, vault plaintext cleanup, clear-data/persistence concurrency or process-death recovery. Source-text contracts are not substitutes for those runtime tests.
- Added Dart PasswordStore tests cover its data-integrity behaviour, but native identity/vault tests and phone acceptance remain outstanding.

## 2026-12-23 — Status after source remediation preparation

- GL-SEC-021 through GL-SEC-025 are included in the grouped source commit. No CI result is claimed for them yet.
- GL-SEC-020 is improved but remains partial: history/tab deletion is serialized and awaited, the UI reports clear_requested, and storage completion is still not observable or durably retried after process death.
- The last completed workflow before this batch is Build #210; its success does not verify these pending changes.
- The grouped commit is intended to trigger exactly one consolidated verification workflow. Do not launch additional workflows.


### GL-SEC-030 — Delayed background persistence could lock identities after the app resumed (medium; source remediation prepared)

- Review found a lifecycle race in the new awaited appState(false) path: if persistence finished after a newer foreground event, its callback could still call appBackgrounded() and lock identities while the app was already visible.
- Remediation in the follow-up grouped source change: appStateGeneration increments on each foreground/background event; a persistence callback is ignored when a newer lifecycle event supersedes it.
- This guard is included before the final grouped verification run. No CI or device result is claimed yet.


## 2026-12-23 — Follow-up CI verification notes

- Build #213 (run 51248010538, commit 75cfb03) passed source generation, LeafShield/native source contracts, GeckoView pin validation, request-filter runtime and pull-to-refresh regression checks. Dart analysis completed with one non-fatal info diagnostic.
- The expanded UI contract verifier then stopped at line 446 because the Kotlin method search used a double-escaped newline and searched for the literal characters backslash+n. This is a verifier defect, not an application source or compilation failure.
- Corrected the verifier to search for the actual newline between the annotation and method declaration. The new source checks were independently checked against the generated-source text; Dart tests, native Kotlin tests and APK compilation still require the next workflow.
- No APK was produced by Build #213. Do not treat it as a device-test artifact.


## 2026-12-23 — Kotlin compile correction

- Build #214 passed the expanded UI verifier, Flutter analysis and all four new PasswordStore Dart tests.
- Kotlin compilation then found one method-signature mismatch in the new appState(false) persistence callback: Reply.fail requires an error code and message, not an Exception object.
- Corrected the callback to return TAB_PERSIST_FAILED with the exception message and updated the source contract accordingly. No APK was produced by Build #214; the corrected commit requires a new full verification run.


## 2026-12-23 — Verifier syntax correction

- Build #215 stopped before Dart/Kotlin tests because the updated UI verifier contained one unterminated Python string in the new TAB_PERSIST_FAILED contract.
- Corrected the quoted string. The native callback now uses Reply.fail(result, errorCode, message) as required by the existing Reply helper.
- No application source failure was reported by #215; the verifier syntax error prevented later build steps. The next workflow must pass the verifier and compile the Android sources.


## 2026-12-23 — Build #216 verification checkpoint

- Run: 51249889949; commit: 3b3ce2a02a6d25994f6c75faf17c738442585f15.
- Passed: 106/106 UI contract checks, 88 Dart tests, native Kotlin security-policy test step, split-ABI APK build, signing/checksum and artifact upload.
- Optional engine-check was skipped. Flutter analysis reported one non-fatal unawaited-futures info at generated browser_screen.dart:881; it did not fail analysis or the build.
- Artifact GhostLeaf-Test-216 (ID 17627497670) contains three DEBUG-SIGNED testing APKs. ARM64 APK SHA-256: eb6cd316c55aa4e3c11dbea6459cd577e96a7c083c5d68f9be86c2e37d698f8f.
- GL-SEC-021 through GL-SEC-025 and GL-SEC-030 are CI/source-contract verified, but device acceptance and deeper failure-injection/concurrency tests remain outstanding.
- GL-SEC-020 remains partial: GeckoView storage cleanup completion and physical erasure cannot be verified through the available API.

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


## GL-SEC-031 — Generator last-write-wins shadowing invalidated UI source checks (high; remediation included in consolidated source batch)

- Evidence: `tooling/generate-source.sh` writes `browser_screen.dart` three times and `identity_screens.dart` three times. The final heredoc wins at build time. The recent permission-manager and recent-sites identity-isolation changes had been inserted into earlier heredocs, then overwritten by later stale copies. The verifier used `source.index()` and inspected the first permission-screen declaration rather than the final generated declaration. It could therefore pass while the APK still contained the older UI.
- The final generated BrowserScreen also contained a Dart compile error in the phishing approval call (three arguments supplied to a two-argument bridge) and still attempted to read a full URL from a hostname-only warning event.
- Remediation in the consolidated batch: carry the full identity-scoped Allow/Block/Reset permission screen into the final identity-screens heredoc; apply recent-site identity refresh to the final BrowserScreen heredoc; route phishing approval using the native pending URL without reading or exposing a full URL in the event; correct the bridge call; make the verifier inspect the final generated UI blocks.
- Verification gate: final generated-source contracts, Flutter analysis, Dart tests, native Kotlin tests and split-ABI APK build must all pass. Device acceptance remains separate.


## GL-SEC-031 follow-up — Domain Lock approval also consumes native pending URL

- Build #220 reached Flutter analysis but stopped at `lib/ui/browser_screen.dart:205` because the Domain Lock branch still referenced the removed `destination` variable. The phishing branch already used the native pending-navigation bridge.
- Corrected both warning types to call the same native `approveNavigationOnce(identityId, tabId)` operation. The native tab owns the exact blocked HTTPS URL, validates its age/scheme/length, consumes it once, and applies the one-time bypass. The warning event and Flutter UI continue to receive only hostnames and reason text.
- Strengthened the UI contract to inspect the final warning method and reject any fallback navigation reconstructed from a URL-bearing event. No APK was produced by #220.


## 2026-12-23 — UI-thread download-cleanup remediation

- Finding: panic cleanup and Activity teardown could call the native download manager's bounded five-second latch wait from the main thread.
- Change: panic now performs download cancellation/wait on the existing background executor, then returns to the main thread for identity deletion/locking and Gecko session operations. Activity teardown also schedules the download wait on the background executor after temporary identities are closed.
- Failure behaviour: panic still refuses to complete identity destruction if download cleanup does not finish; it returns the existing cleanup-timeout error. App-exit cleanup still records a timeout if cancellation does not complete.
- Validation: the generated-source contract verifier now checks both thread boundaries. Android compilation, unit tests and runtime device checks remain pending for this commit.


## 2026-12-23 — Reserved-address filter coverage follow-up

- Expanded blocking to the complete 192.0.0.0/24 IETF protocol-assignment range, deprecated 192.88.99.0/24 6to4 relay range and IPv6 documentation range 2001:db8::/32.
- Added generated WebExtension runtime cases for 192.0.0.8, 192.88.99.1 and 2001:db8::1.
- These checks validate address classification only. DNS rebinding against GeckoView's actual socket and resolver/proxy behavior remain open for device-level testing.


## 2026-12-23 — Panic/download admission race

- Review found a race in native panic cleanup: dropAll() took a snapshot of pending offers and active jobs, but a new Gecko download offer or start could arrive after that snapshot and before identity destruction completed.
- Remediation: native download admission is now gated atomically with the cleanup snapshot. New offers are closed immediately and new starts are rejected while cleanup is active. The gate is reopened only after a successful panic identity operation; on cleanup failure or Activity teardown it remains closed.
- A generated native source contract checks that the gate, offer/start rejection and successful-panic reopening are all present.
- Verification boundary: CI/source tests can verify the gate and compile it, but an on-device slow-stream and concurrent-offer stress test remains required.


## 2026-12-23 — GeckoView process-isolation hardening (source change; CI/device verification pending)

- Verified the pinned GeckoView dependency is 162.0.20261214154921. Mozilla's GeckoView API documents Fission as available since v75, the site-isolation strategy API since v132, and Android isolated content-service process support since v144. These APIs therefore predate the pinned v162 dependency.
- Runtime creation now explicitly enables Fission and the isolated content service, selects STRATEGY_ISOLATE_EVERYTHING, and checks all three settings before creating the process-wide runtime. Startup fails closed if any required setting is not retained by the settings object.
- Added a generated-source contract requiring the explicit settings and rejecting the old runtime creation path.
- Expected trade-off: more renderer processes and potentially higher memory use. GeckoView crash/kill recovery already suspends affected tabs, but device testing must verify process spawn, browsing, memory pressure, renderer crashes, and recovery on the target Android device.
- No claim of successful compilation, runtime activation, or device acceptance until the next full workflow and on-device tests pass.
- DNS rebinding remains unresolved: webRequest DNS preflight does not pin the address used by Gecko's actual socket. Do not represent this change as a DNS rebinding fix.


## 2026-12-23 — Runtime dependency CVE remediation batch (pending CI verification)

- Trivy's releaseRuntimeClasspath report traced Guava 33.3.1-android to androidx.media3:media3-common:1.11.1, transitively included by the pinned GeckoView runtime. Guava classes were also confirmed present in the test APK DEX.
- Added a strict app dependency constraint for com.google.guava:guava:33.7.2-android, the patched Android variant for CVE-2026-102554. This changes only the vulnerable transitive Guava version; GeckoView and Media3 remain pinned.
- Enabled Gradle dependency locking in the generated app build. The security workflow now resolves and commits android/app/gradle.lockfile on the hardening branch so subsequent builds use the recorded versions.
- Updated the Android Gradle Plugin scaffold pin from 9.4.0 to stable 9.5.0 in both build and security workflows. Official AGP 9.5 notes support API 37 and require Gradle 9.6 minimum; this project uses API 37.2 and Gradle 9.9.4. The full build is the compatibility gate; revert the plugin-only change if generated Flutter/Android source fails to compile.
- Earlier Trivy findings for BouncyCastle, Commons Lang and HttpClient were in androidLintTool, not the APK runtime. The AGP upgrade is intended to refresh lint tooling; re-check the regenerated lockfile and scanner output rather than suppressing these findings.
- No browser UI, browsing behavior, or GeckoView version was changed. No CVE is marked resolved until the new APK and scan confirm the resolved versions and clean runtime CVE result.


## 2026-12-23 — Build-tool dependency scan findings and remediation

- Security workflow #9 completed successfully, but a successful workflow exit does not mean the scanners found zero issues.
- Semgrep: 315 rules across 96 files, zero findings.
- Trivy: seven dependency findings in the Gradle lockfile. Review of the lockfile shows all seven map only to the `androidLintTool` configuration, not `releaseRuntimeClasspath` or the shipped APK: Guava 33.4.0-jre (HIGH), BouncyCastle bcprov 1.80.2 (CRITICAL and two HIGH), BouncyCastle bcpkix 1.80.2 (MEDIUM), Commons Lang 3.16.0 (MEDIUM), and Apache HttpClient 4.5.6 (MEDIUM). The app runtime Guava entry is already pinned to 33.7.2-android.
- Remediation batch: constrain only the build-time `androidLintTool` configuration to Guava 33.7.2-android, BouncyCastle 1.85, Commons Lang 3.18.0 and HttpClient 4.5.13. Do not change GeckoView or app runtime dependencies for these build-only findings.
- Added a security-workflow lockfile assertion so the scan fails if the patched versions are not actually resolved and locked. Trivy remains enabled; findings are not suppressed.
- MobSF analysed the DEBUG-SIGNED test APK. Its high findings include the expected debug certificate and a debug BuildConfig class inside GeckoView; this is not a production release assessment. It also reports minSdk 26 and the non-exported PiP activity's custom task affinity as warnings for review. The manifest's PiP activity is explicitly non-exported; do not remove its task affinity without checking PiP task behaviour on-device.
- Semgrep reported zero findings; MobSF source heuristics include log/SQL pattern warnings that require source-level triage rather than treating every match as a confirmed vulnerability.
- Still open: GeckoView's actual socket/DNS rebinding guarantee, real-device identity/download race stress, crash/process-death recovery, Gecko storage deletion completion (GeckoView exposes no completion callback), device regression acceptance, and production signing.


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


## 2026-12-24 — MobSFScan 42-finding disposition and final source review

### Exact 42-result classification from Security Scan #14

The artifact `GhostLeaf-Full-Security-Audit` for run `51370658492` contains 42 MobSFScan SARIF results. Every result has been reviewed against generated source and compiled APK metadata:

| Results | Rule / issue | Disposition | Reason / action |
|---:|---|---|---|
| 1–4 | `android_kotlin_logging` | Privacy hardening applied in this batch | Generic Log API notes, not proof that URLs or credentials were logged. Explicit app `Log.e` calls and throwable stack-trace logging are removed; bounded private diagnostics retain fixed event names and exception class only. |
| 5–31 | `android_kotlin_sql_raw_query` | False positives after source review | Fixed schema SQL and fixed SELECT statements. User/identity values use SQLite bind arguments or ContentValues; no untrusted SQL concatenation was found in IdentityDb. |
| 32 | PendingIntent missing immutable flag | Intentional mutability; constrained | Android Sharesheet chosen-target callback must be mutable on Android 12+. It targets an explicit ShareChooserReceiver declared `exported=false` and uses a one-time random token. Do not force immutable or break the callback. |
| 33–34 | Task hijacking / StrandHogg heuristics | Source-only false positives / review notes | Compiled APK metadata is minSdk 29 / targetSdk 36. MainActivity is `singleTop` with empty task affinity. The only `singleTask` activity is the non-exported PiP activity with dedicated PiP task affinity; preserve it until PiP device tests pass. |
| 35 | Root detection suggestion | Informational, not a confirmed vulnerability | Local integrity checks exist; root detection is bypassable and is not a security guarantee for a standalone browser without a trusted server policy. |
| 36–37 | SafetyNet attestation suggestions | Not applicable to current architecture | SafetyNet is deprecated; GhostLeaf has no server consuming attestation. Do not add obsolete dependencies or claim device attestation. |
| 38–40 | TLS/SSL pinning suggestions | General-browser heuristic; residual boundary documented | A browser must trust system CAs for arbitrary websites. GeckoView pinning enforcement is configured; app-wide pinning of every visited domain would break normal browsing. No GhostLeaf-owned backend endpoint is being represented as pinned. |
| 41–42 | Tapjacking suggestions | False positives against current source controls | MainActivity sets `filterTouchesWhenObscured=true` and the app requests `HIDE_OVERLAY_WINDOWS`. Overlay/tap acceptance still needs a device test. |

**Count check:** 4 + 27 + 1 + 2 + 1 + 2 + 3 + 2 = 42. No scanner result was suppressed. The two source-only task-hijacking errors are not two confirmed APK vulnerabilities. The compiled APK has no exported app Activity other than the expected launcher entry point.

### Deeper source review — result

- **Network:** native navigation policy rejects private/special-use literals; the WebExtension DNS preflight checks HTTP(S)/WS(S) host answers and fails closed on private/mixed/empty/error results except the narrowly recognized remote-SOCKS-DNS error. Direct Dart downloads resolve, reject private answers, and connect to the checked IP while retaining the hostname for TLS SNI/verification. **High residual risk GL-SEC-006 remains open:** Gecko browsing's preflight lookup is not proven to pin Gecko's eventual socket; DNS-rebinding TOCTOU remains until the exact GeckoView resolver/socket behaviour is proven on-device.
- **Identity isolation:** permanent identities have distinct Gecko storage contexts and identity-scoped encrypted database fields/permissions; key cache is zeroable and lock-gated; lock/PIN updates are serialized; recent-site data is refreshed on identity switch. Runtime lock/unlock, cross-identity cookie/storage and process-death races remain tests.
- **Permissions:** native content permissions default deny; Android camera/microphone/location requests are rejected; site-level Allow does not override Android denial. Compiled APK permissions are limited to internet, biometric, overlay defense, media foreground service, notifications, network state, wake lock and audio settings (plus generated support permissions). POST_NOTIFICATIONS is the only dangerous runtime permission reported by MobSF.
- **Data deletion:** DB history/tab cleanup is awaited and the result says Gecko storage is `clear_requested`, not erased. GeckoView exposes no completion signal for context clear. **GL-SEC-020 remains partial**: physical erasure and durable retry after process death cannot be claimed. Pending wipe markers are retried but can accumulate (GL-SEC-027).
- **Crash/memory:** Gecko content-process crash/kill suspends the affected tab; sessions are capped with LRU eviction and Gecko Fission/isolated content services are enabled. Automatic reload/recovery, Android low-memory behaviour and memory pressure are not proven on the target phone.
- **Fullscreen:** native code hides system bars and requests sensor-landscape; Flutter hides browser chrome and refuses to open More while fullscreen, and closes an already-open More sheet on entry. Rotation, stale callbacks, PiP and enter/exit transitions still require physical-device acceptance.
- **Downloads:** native stream cancellation, byte caps, identity ownership, stale plaintext staging purge and panic admission gates are implemented; cleanup waits occur off the UI thread. GL-SEC-026 (final vault import crossing identity lock) still needs an explicit ownership decision/test; cancellation and crash/restart cleanup need device stress.
- **Release:** Security Scan #14 inspected a DEBUG-SIGNED test APK (Android Debug certificate SHA-256 `5fac93a307e571086791e534bb1865fe655a894b2b944c2ae689f99483dace4e`). Production signing is not configured and must not be claimed complete.

### Source-only change in this checkpoint

- Removed explicit app `Log.e` calls that could duplicate exception stack traces into logcat. Bounded private diagnostics continue to store only fixed event labels and exception class names.
- Documented why the Android Sharesheet callback is mutable and why its receiver must remain explicit/non-exported.
- Added build-time source contracts to prevent privacy, PendingIntent and Activity task-boundary protections from regressing.
- This change is awaiting the consolidated CI run; it is not yet marked build-verified.

### Remaining completion gates

1. Real GeckoView DNS-rebinding/socket and Tor remote-DNS tests.
2. Device crash/process-death recovery, memory pressure, rotation/fullscreen/PiP tests.
3. Cross-identity cookies/history/permissions and lock/unlock stress tests.
4. Download cancellation, identity-lock, crash/restart and plaintext staging cleanup tests.
5. Clear-data restart/retry semantics; do not promise physical storage erasure without observable completion.
6. Production release keystore, protected secrets, certificate fingerprint and signed APK verification.
7. Resolve GL-SEC-026 vault ownership, GL-SEC-027 marker retention, and GL-SEC-029 missing runtime concurrency/failure-injection tests.


## 2026-12-24 — Security Scan #15 results and additional MobSF dispositions

- Build #243 (run `51492547594`) passed; Security Scan #15 (run `51492547599`) passed.
- Semgrep SARIF: 0 results. Trivy SARIF: 0 results. MobSFScan: **38 results**, down from 42 after the four explicit app Log.e/throwable-stacktrace alerts were removed.
- MobSF: 0 trackers detected out of 432 catalogued; cleartext traffic disallowed; minSdk 29 / targetSdk 36; package `com.ghostleaf.ghostleaf.test`, version 2.1.0 (1243). MobSF score 55 is a heuristic score, not a percentage safety rating.
- The 38 MobSFScan results are: 27 fixed-query/bound-parameter SQLite alerts; 1 intentional mutable Sharesheet PendingIntent; 2 private PiP task-hijacking heuristics; 1 root-detection suggestion; 2 deprecated SafetyNet suggestions; 3 TLS/certificate-transparency/pinning heuristics; 2 tapjacking heuristics. The original 42 findings remain fully classified above; the four logging alerts disappeared in this scan.
- MobSF AppSec reported two High items: (a) debug certificate — real and expected for a test artifact; production signing remains outstanding; (b) “debug configuration enabled” in `org.mozilla.geckoview.BuildConfig.java`. Mozilla's GeckoView Gradle project publishes the `debug` variant and separately defines `DEBUG_BUILD` from `MOZ_DEBUG`; this library-level marker is not proof that GhostLeaf's application manifest is debuggable. Reference: [Mozilla GeckoView build.gradle](https://github.com/mozilla/gecko-dev/blob/master/mobile/android/geckoview/build.gradle).
- GhostLeaf's GeckoRuntime already disables remote debugging, about:config and console output; this batch also disables Gecko debug logging. The compiled app manifest is separately checked for the `application-debuggable` flag. This does not remove the test signing certificate.
- MobSF's remaining generic warnings were reviewed: system CA trust is required for arbitrary browser sites; PiP task affinity belongs to a non-exported internal Activity; ProfileInstaller's receiver is platform-protected by DUMP; external-storage/temp-file and IP-address matches are in GeckoView library code, app-private/scoped paths or localhost/reserved-IP security probes; VaultManager has no hardcoded encryption key (AES-256-GCM key is generated in Android Keystore); clipboard writes are explicit user copy actions and reads are GeckoView paste integration.
- The MobSF “hardcoded secrets” list contains standard cryptographic/test constants and library data; the VaultManager master key is not a literal and is stored in Android Keystore. No user password, API token or fixed vault key was found in the reviewed app source.
- The build artifact remains DEBUG-SIGNED for testing. The certificate SHA-256 from this run is `ee5bb05a5c80840cee2baf8d4f53c31fb812af15f8dc14ad29249c1a9c00b36b`; it is not the production certificate.

### Source batch now prepared for final CI

- Gecko content-process crash/kill recovery now opens/restores a replacement session and reattaches the active GeckoView through weak per-tab view bindings.
- Download cancellation verifies plaintext staging-file deletion, preserves the path on failure, aggregates cleanup failures and blocks explicit Exit until cleanup succeeds.
- Clear Identity Data closes sessions, rotates the identity to a never-used context ID, transactionally persists the old context in pending_wipe, submits the Gecko clear and retries retired contexts on startup. An in-app SelfTest verifies the rotation and marker. Physical erasure remains unverified because GeckoView returns no completion result; private-mode clearing has a version-specific unconfirmed issue requiring device testing.
- Release Gradle blocks explicitly set `isDebuggable=false`; the build workflow checks each release APK manifest and verifies its signature. GeckoView debug logging is explicitly disabled.
- These source changes are not yet build-verified; the next consolidated Build + Security Scan is the final CI gate.


## 2026-12-24 — Final remote verification checkpoint (Build #245 / Security Scan #17)

### CI results

- Source commit: `184fc8ade413cf291eb612a6ba02c9f15ee434bb` on `ghostleaf/security-hardening-audit`.
- Build #245: run `51494750425`, completed successfully. Flutter tests: **88 passed**. Gradle/Kotlin security-policy unit tests: **BUILD SUCCESSFUL**. Generated-source security contracts and Dart analysis passed.
- Release variant verification: all three ABI APKs passed `aapt dump badging` non-debuggable check and `apksigner verify`: arm64-v8a, armeabi-v7a and x86_64. This confirms the app manifest is not debuggable; it does not prove production signing.
- Security Scan #17: run `51494750506`, completed successfully. Semgrep SARIF: **0**. Trivy SARIF: **0**. MobSFScan SARIF: **38**. MobSF detected trackers: **0/432**. APK metadata: package `com.ghostleaf.ghostleaf.test`, version 2.1.0 (version code 1245), minSdk 29, targetSdk 36. Cleartext traffic is disallowed.
- MobSF still reports two High items: debug certificate (real; test artifact only) and GeckoView library `BuildConfig` debug marker (library-level publication/build marker, not proof of app manifest debuggable state). The app's manifest is independently verified non-debuggable; GeckoRuntime remote debugging, about:config, console output and debug logging are explicitly disabled.
- The test APK is still signed with Android Debug certificate because no production keystore is configured. Certificate SHA-256 for this build: `e3dc55bc01f9b501a54e50f5a1e8f6d91e3eef60d19eaa45c919dd257d7ef41d`. This is not a release certificate.
- APK SHA-256: arm64-v8a `a515af8da4bf4f81d7657066ac81c40825fa65925eaddf6a5d59dbb8ae005068`; armeabi-v7a `456e11195b0050dc68895a86aa2b23d7fb3c054bdb96b37745e2acea979e6ab7`; x86_64 `078bf8715eb83b27a2649c5988dbb53fb0099877bfe95f61eb7a619cf92e6414`.
- Build #244 failed before compilation due a malformed multiline Python CI guard; corrected in the following commit. Build #245 is the authoritative successful verification. Security Scan #17 is the authoritative scan for the final source commit.

### Final source changes verified by Build #245

1. Gecko content-process crash/kill: a replacement GeckoSession is opened/restored and reattached to the active GeckoView; weak view bindings are removed on PlatformView disposal.
2. Download cleanup: plaintext staging path is retained until file absence is verified; cleanup errors propagate; cancelAll attempts all cleanup and fails closed; explicit Exit awaits cancellation before closing.
3. Identity data clearing: all sessions close first; the identity is atomically moved to a never-used context ID; the old context is persisted in pending_wipe before the Gecko clear request; startup retries retired contexts; an in-app SelfTest checks context rotation and marker persistence.
4. Gecko logging: remote debugging, about:config, console output and debug logging are explicitly disabled.
5. Release configuration: all generated release Gradle blocks explicitly set `isDebuggable=false`; every produced ABI APK is checked as non-debuggable and signature-valid.
6. App logging: the four explicit logging findings seen in the earlier 42-result scan remain absent; latest MobSFScan count remains 38.

### What is not remotely certifiable — audit remains open for device acceptance

- **DNS rebinding at the actual Gecko socket:** source preflight/public-address checks exist, but there is no proven final-connect IP pinning guarantee. DNS answer changes between preflight and socket resolution remain a high-priority live test/risk.
- **Physical Gecko storage erasure:** `clearDataForSessionContext` has no completion result. Context rotation prevents a new identity from reusing the old context, but it cannot prove that all old on-disk/private-mode data has been physically erased. Pending wipe markers are deliberately retained/retried and can accumulate.
- **Device lifecycle acceptance:** real renderer crash/kill recovery, memory pressure with multiple heavy tabs/video, Activity recreation/rotation, YouTube fullscreen/orientation/More-sheet behavior, YouTube All/Any time filters, identity isolation, download cancellation/force-stop and storage wipe after restart have not been executed on the physical phone in this session.
- **Production signing:** no user-owned release keystore or expected certificate SHA-256 is configured. The verified APK is release-variant and non-debuggable, but DEBUG-SIGNED and test-only.
- **MobSFScan's 38 results remain visible and classified:** 27 bound-parameter/raw-query heuristics, 1 intentional mutable Sharesheet PendingIntent, 2 PiP/task-affinity heuristics, 1 root-detection suggestion, 2 deprecated SafetyNet suggestions, 3 TLS/certificate/pinning heuristics, and 2 tapjacking heuristics. No finding was suppressed to make the count lower.

**Conclusion:** source-level remediation and automated CI verification are complete for this batch. The overall security/stability audit is **not fully closed** until the listed live-device tests, DNS rebinding verification and production-signing gate are completed.
