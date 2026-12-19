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
