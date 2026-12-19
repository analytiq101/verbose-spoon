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

## Open review items

These are not declared vulnerabilities or fixes yet; they require deeper code review and test evidence:

1. DNS rebinding and hostnames resolving to private/local IP addresses after navigation checks.
2. Download response size enforcement, cancellation races, cache cleanup and identity ownership.
3. Vault corruption/tamper behavior, atomic metadata updates, key invalidation and recovery.
4. Identity lock/unlock lifecycle across app backgrounding, process death and concurrent operations.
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
