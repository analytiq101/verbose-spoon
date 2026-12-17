# LeafShield Core and Host-Adapter Contract

Status: architecture contract, version 1.2 (2026-12-17).

## Purpose

LeafShield is a reusable filtering component. Its rule parser, matcher, rule registry, and rule repository must remain independent of a particular browser, Android Activity, UI, tab model, or networking API.

The current source was extracted from GhostLeaf. Some filenames, exported global names, storage keys, and error names still carry GhostLeaf compatibility branding. Do not rename persisted keys or public exports without an explicit migration plan.

## Layer boundaries

### 1. Browser-independent filtering core

Canonical module: `src/ghostleaf-filter-engine.js`.

Public API:
- `parseRules(source, limits?)` parses the owned rule language.
- `createEngine(source)` accepts rule-source text only, validates it through `parseRules()`, and returns immutable `decide()` and `cosmeticSelectors()` operations. Parsed-rule arrays are an internal-only compilation detail.
- `createRuleManager(options?)` manages named lists and atomically compiles list replacements.
- `hostMatches(host, ruleHost)` performs exact/subdomain matching.

Core input contract:
- `decide(url, requestType, context?)` accepts a URL string, a normalized resource-type string, and optional `{ thirdParty: boolean }`.
- Missing third-party context does not match party-scoped rules.
- Unsupported or invalid URL schemes fail open with an explicit reason.
- The core does not read or write storage, register listeners, access tabs, inject CSS, make network calls, inspect page DOM, or display UI.

The only browser-adjacent primitive currently used by the core is the standard JavaScript `URL` constructor. A host must provide a conforming URL implementation.

### 2. Browser-independent rule repository

Canonical module: `src/leafshield-rule-repository.js`.

Public API: `createRuleRepository(persistence, engineApi, options?)`.

The persistence provider contract is:
- `read()`: async; returns the stored schema payload or `undefined` when no data exists.
- `write(payload)`: async; persists the complete schema payload or rejects on failure.

The repository owns schema validation, list limits, rule compilation, defaults, list mutations, and atomic in-memory replacement. Configured limits must be positive safe integers within hard ceilings (32 MiB source, 1,000,000 rules, 1,024 lists); zero, negative, fractional, infinite, and excessive values are rejected. It persists a compiled candidate before making that candidate active. A rejected write must leave the previous active manager unchanged.

The repository does not know what `browser.storage.local`, Android preferences, a file, or another storage backend is.

### 3. Host persistence adapters

Compatibility module: `src/ghostleaf-list-storage.js`.

This module translates WebExtensions `storageArea.get(key)` and `storageArea.set({[key]: payload})` into the generic `read()/write(payload)` contract. It requires `LeafShieldRuleRepository` to be loaded first in a browser bundle, or accepts `options.repositoryApi` for explicit dependency injection.

Future GeckoView, Android, desktop, or other browser integrations should supply their own persistence adapter rather than adding browser APIs to the repository or engine.

### 4. Normalized host-request contract

Canonical module: `src/leafshield-request-contract.js`.

Public API: `normalize(hostDetails)` returns a frozen, browser-independent request record:
- `url`: validated HTTP(S)/WS(S) URL, canonicalized by the standard URL parser.
- `method`: uppercase method token, or `null` when missing/invalid.
- `resourceType`: lowercase host resource type, or `null` when missing/invalid.
- `initiatorUrl`, `originUrl`, and `documentUrl`: independently validated HTTP(S) URLs. Firefox WebRequest's `originUrl` is preserved as its own signal; it is never silently aliased to the Chromium-style `initiatorUrl` or to `documentUrl`.
- `thirdParty`: explicit boolean or `null`; `contextStatus` identifies known first-party, known third-party, or unknown.

Invalid/unsupported request URLs return a frozen invalid record with a reason category. Credentials in URLs are rejected. The contract does not infer a method, resource type, initiator, document URL, or site relationship. Host adapters must skip evaluation when method or resource type is unavailable, and party-scoped rules must not match when third-party context is unknown.

### 5. Request interception adapter

Compatibility module: `src/ghostleaf-webrequest-adapter.js`.

This adapter translates host request events into core calls. It is not part of the browser-independent core. It currently:
- registers `webRequest.onBeforeRequest` with blocking permission;
- evaluates only GET requests outside protected request classes;
- preserves main-frame/subframe navigation, media, objects, WebSockets, pings, CSP reports, and non-GET methods;
- fails open on guard/engine errors and exposes URL-free counters/categories.

The host must provide a reliable `thirdParty` boolean for party-scoped rules. Unknown context must not be guessed. Field-presence counters include URL/method/type, origin/document URLs, frame and document identifiers, cookie-store identifier, and private-context flag; only counts are retained, not field values.

### 6. Optional cosmetic adapter

Compatibility module: `src/ghostleaf-cosmetic-runtime.js`.

This adapter translates core selectors into host user-origin CSS. It is optional. Missing or failed cosmetic support must not disable request filtering. It must not execute rule text as JavaScript or inject it into page-owned script contexts.

### 7. Compatibility policy and provenance

- `src/ghostleaf-youtube-policy.js` is a compatibility guard, not an in-stream ad detector. It preserves selected navigation, player API, and media requests.
- `src/ghostleaf-rule-registry.js` validates rule provenance and positive/negative tests. It does not install rules or access browser APIs.
- `src/ghostleaf-filter-runtime.js` is a host bootstrap/health aggregator, not the reusable core.

## Health semantics

These states must not be conflated:
- Storage loaded: persisted/default rule definitions were read and compiled.
- Listener installed: the host accepted listener registration.
- Callback observed: the registered callback has been invoked.
- Interception verified: a host-level live request probe demonstrated that real browser traffic reaches the adapter and receives the expected result.

A Node mock test can prove callback behavior, not live GeckoView interception. LeafShield must never display or report "protected" solely because storage loaded or a listener was registered.

## Versioning and compatibility

- Rule syntax and schema versions are compatibility surfaces.
- Persisted keys and schema payloads require migration tests before renaming.
- Host adapters may vary by browser capability; the core API should not.
- Preserve fail-open behavior unless a separately reviewed policy decision changes it.
- Keep original rule authorship/provenance records. Do not import third-party filter-list syntax or data as a shortcut.

## Current limitations (not production claims)

- The existing request adapter has a conservative request-class/method policy and is not comprehensive.
- The YouTube policy does not remove in-stream ads.
- The production GeckoView host currently loads an empty default rule set; without installed rule packs it blocks no requests.
- GeckoView live request interception, Android runtime behavior, and real-world ad removal have not yet been verified.
- The repository abstraction is now separate in source, but any generated browser bundle must include `leafshield-rule-repository.js` before `ghostleaf-list-storage.js`.


## Host capability and request-field provenance

The GeckoView WebExtension host reports capability evidence in separate layers:
- **Manifest declaration:** whether the packaged manifest requests `webRequest`, `webRequestBlocking`, and `<all_urls>`. This is not proof of permission enforcement.
- **API presence:** whether `browser.webRequest.onBeforeRequest.addListener` exists in the running extension environment.
- **Registration accepted:** whether the adapter's `addListener(..., ['blocking'])` call returned without throwing.
- **Callback observed:** whether the registered listener received at least one request.
- **Field observed:** per-field presence counters for selected request-detail properties. These counters record names/counts only, never URLs, IDs, or values.
- **Cancellation verified:** remains false until the isolated Android probe demonstrates both that the matching request never reaches its controlled server and that a nonmatching control request does.

The adapter does not assume that Firefox desktop, Chrome, or current Mozilla documentation guarantees every request-detail property on the pinned GeckoView build. In particular, `initiator`, `documentUrl`, frame identifiers, and third-party classification are treated as optional host observations. Missing context remains unknown. Runtime API introspection and manifest declarations are diagnostic evidence only, not a substitute for the live probe.


### Host request-field diagnostics

The GeckoView adapter records only the presence/count of selected host request-detail fields (including origin/document URLs, frame identifiers, document identifiers, cookie-store identifier, and private-context flag). It does not retain their values in diagnostics, infer third-party status from them, or treat presence as proof that a field is semantically correct. Actual availability is reported from callbacks observed on the pinned runtime.
