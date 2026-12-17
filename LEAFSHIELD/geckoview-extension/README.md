# LeafShield GeckoView WebExtension host

Status: extension package plus a separate Kotlin installer source are present. The installer has not yet been wired into MiniBrowser or installed in a running GeckoRuntime.

## Design

The GeckoView host is a bundled WebExtension. The filtering engine, generic rule repository, YouTube compatibility guard, request adapter, and optional cosmetic adapter are loaded in dependency order by `manifest.json`. The Android app should install this package through the existing process-wide GeckoRuntime's WebExtensionController; do not create a second GeckoRuntime.

Mozilla's GeckoView documentation describes APK-bundled extensions under `assets/` and installation with `WebExtensionController.ensureBuiltIn` / `installBuiltIn`. The extension lifetime persists across app restarts. The app should set its native-message delegate after the extension is installed if/when a native health bridge is added.

## Required host permissions

The manifest requests:
- `webRequest`
- `webRequestBlocking`
- `storage`
- `<all_urls>`

These permissions are required for this implementation's blocking request listener and broad request coverage. **Do not assume they are effective merely because the manifest parses.** The current MiniBrowser build workflow pins GeckoView 162. A GeckoView 162 runtime test must verify listener registration and actual page-resource interception. If blocking listener registration fails, startup is marked failed and no protection claim is valid.

## Third-party context

The GeckoView host deliberately supplies an unresolved third-party context. It does not guess based on the last two hostname labels, because that misclassifies public suffixes and multi-tenant domains. Rules using `party=first` or `party=third` will not match until a reviewed Public Suffix List-backed resolver or equivalent trusted host context is supplied and tested. Ordinary host/path/type rules remain usable.

## Health query

The extension accepts an internal message:
```js
browser.runtime.sendMessage({ type: 'leafshield.health' }).then(console.log);
```

Health distinguishes:
- extension startup state;
- storage loaded;
- request listener installed;
- request callback observed;
- request decisions and errors;
- actual interception verification (still false until the isolated probe passes on a physical GeckoView runtime).

A message response is diagnostic only. It does not prove that live traffic was intercepted.

## Simulated host contract test

Run `node --test LEAFSHIELD/tests/*.test.js` from the repository root. The test `geckoview-host-contract.test.js` uses a deterministic WebRequest event double to check that LeafShield:
1. registers the listener with the `<all_urls>` filter and `blocking` extra-info flag;
2. returns `{ cancel: true }` for a controlled matching script request;
3. leaves a nonmatching control request allowed; and
4. surfaces a host that rejects blocking-listener registration.

**This is a mocked contract test, not a GeckoView test.** It proves the adapter's behavior against the expected API shape only. It cannot prove GeckoView 162 accepts the permission, dispatches real network requests, or honors cancellation.

## Separate Android installer source

`LEAFSHIELD/android-host/src/main/java/com/minibrowser/app/LeafShieldExtensionInstaller.kt` contains a standalone helper that accepts the app's existing `GeckoRuntime` and calls `getWebExtensionController().ensureBuiltIn(...)`. It does not create or shut down a runtime, modify an Activity, open a session, or change navigation. The caller must invoke it after creating the shared runtime and before the first navigation.

A dedicated workflow, **LeafShield GeckoView Host Compile**, stages the extension under `app/src/main/assets/leafshield/` in an isolated temporary Android project and compiles the helper against the current MiniBrowser workflow's GeckoView 162 artifact. It does not build an APK and does not modify `MainActivity.kt`.

The future app integration should copy the extension package to `app/src/main/assets/leafshield/` and call the helper with the already-created GeckoRuntime. The success callback means installation completed; it is not proof that blocking permissions work or that live requests are intercepted. Do not wire it into the browser until the separate compile and device probes are successful.

## Not yet verified

- GeckoView 162 acceptance of `webRequestBlocking` for this built-in extension.
- GeckoView 162 request callback delivery for real page resources.
- Blocking effect on a controlled test resource.
- Extension startup timing relative to first navigation.
- Android persistence and restart behavior.
- Cosmetic CSS behavior in GeckoView.
- Real-world ad removal.


## Isolated GeckoView runtime probe (diagnostic only)

A separate source-only diagnostic app is maintained in `LEAFSHIELD/android-host-probe/`, with its own test extension in `LEAFSHIELD/geckoview-probe-extension/`. It uses a local server to test one matching script cancellation and one nonmatching control request. The probe's temporary rule is not part of the production extension. The compile workflow does not assemble an APK; a physical-device run is required before any live-interception claim.


## Runtime capability and request-field provenance

The background health message now reports:
- whether `browser.webRequest` and `onBeforeRequest.addListener` exist;
- whether the manifest requests the relevant permissions (declaration only, not proof they are granted or enforced);
- whether listener registration succeeded and callbacks have been observed;
- per-field request-detail presence counts for `url`, `method`, `type`, `initiator`, `documentUrl`, `originUrl`, frame/tab/request identifiers, and an explicit `thirdParty` property.

Only field names and counts are retained; request values, URLs, identifiers, and page data are not stored in diagnostics. No GeckoView field is considered reliable merely because it exists in generic Firefox documentation. Fields are optional until observed on the pinned runtime. Firefox's documented `originUrl`, Chromium-style `initiator`, and `documentUrl` remain distinct in the normalized contract; none is promoted to a third-party boolean without a separately reviewed resolver. Party context therefore remains unknown by default.

The isolated probe now includes the normalized request-contract script required by the runtime. Its page displays a visible PASS, FAIL, or INCOMPLETE result. PASS requires both server-side conditions: the matching script never reached the server, while the allowed control script did. A page error alone is not sufficient.


## GeckoView API support caution

GeckoView supports bundled WebExtensions, but its consumer documentation does not provide a per-version guarantee for every WebExtensions API. A historical GeckoView issue reported `browser.webRequest` as undefined in an extension (issue #143, opened 2020; the issue has no documented resolution). That report is not proof of current GeckoView 162 behavior, but it reinforces why API presence and actual cancellation must be tested on the pinned runtime. The isolated probe treats a missing API or rejected listener as a failure, not as partial protection.


### Request-field semantics note

Mozilla's generic WebExtensions reference describes `originUrl` as the URL of the resource that triggered a request and distinguishes it from `documentUrl`; Chromium-style request details may instead expose `initiator`. LeafShield retains these fields independently. This documentation describes the generic WebExtensions contract, not a GeckoView 162 support guarantee. The pinned GeckoView runtime must still be checked by the isolated probe, and actual field presence is measured only from runtime callbacks.


### Runtime field diagnostics

The adapter counts which documented-style request-detail keys are present on callbacks, without storing their values. This is an observation report, not a guarantee that every field exists in GeckoView or that a present value is authoritative for every request type. In particular, third-party status remains unknown unless an explicit boolean or reviewed resolver supplies it.


## Default rule-pack status

The production GeckoView host currently starts the repository with an empty default rule array (`[]`). This is deliberate: no third-party ad/filter lists are bundled, and no unverified domain inventory is presented as an original LeafShield rule pack. **With no rule lists installed, the production host has no rules to block requests.** The isolated runtime probe supplies one temporary loopback-only test rule; it is diagnostic-only and must never be copied into production. Before production use, LeafShield needs independently authored, evidence-backed rule packs with positive and negative tests, plus a supported way for the host to install and update them.


## Owned starter rules (0.1.0)

The package now loads a small first-party-authored LeafShield rule pack by default. It contains five narrow request rules for documented Google Publisher Tag / AdSense script paths and Google Ad Manager ad-server paths. The directives use LeafShield's own syntax; no third-party filter-list format or list subscription is included.

The evidence links in `src/leafshield-default-rules.js` point to Google's own publisher documentation identifying these ad-tag and ad-server endpoints. The rules are deliberately path- and resource-type-scoped rather than blocking entire Google domains.

Coverage is intentionally limited. This starter pack is not a comprehensive ad/tracker corpus, does not establish YouTube in-stream ad removal, and does not imply that request cancellation works in GeckoView until the separate Android runtime probe displays PASS. It also does not enable party-scoped rules because reliable third-party context is not yet available from this host.
