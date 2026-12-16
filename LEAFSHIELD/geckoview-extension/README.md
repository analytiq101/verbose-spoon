# LeafShield GeckoView WebExtension host

Status: host package scaffold only. It is not yet copied into an APK or installed in a running GeckoRuntime.

## Design

The GeckoView host is a bundled WebExtension. The filtering engine, generic rule repository, YouTube compatibility guard, request adapter, and optional cosmetic adapter are loaded in dependency order by `manifest.json`. The Android app should install this package through the existing process-wide GeckoRuntime's WebExtensionController; do not create a second GeckoRuntime.

Mozilla's GeckoView documentation describes APK-bundled extensions under `assets/` and installation with `WebExtensionController.ensureBuiltIn` / `installBuiltIn`. The extension lifetime persists across app restarts. The app should set its native-message delegate after the extension is installed if/when a native health bridge is added.

## Required host permissions

The manifest requests:
- `webRequest`
- `webRequestBlocking`
- `storage`
- `<all_urls>`

These permissions are required for this implementation's blocking request listener and broad request coverage. **Do not assume they are effective merely because the manifest parses.** A GeckoView 161 runtime test must verify listener registration and actual page-resource interception. If blocking listener registration fails, startup is marked failed and no protection claim is valid.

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
- actual interception verification (still false until a real GeckoView probe is implemented).

A message response is diagnostic only. It does not prove that live traffic was intercepted.

## Simulated host contract test

Run `node --test LEAFSHIELD/tests/*.test.js` from the repository root. The test `geckoview-host-contract.test.js` uses a deterministic WebRequest event double to check that LeafShield:
1. registers the listener with the `<all_urls>` filter and `blocking` extra-info flag;
2. returns `{ cancel: true }` for a controlled matching script request;
3. leaves a nonmatching control request allowed; and
4. surfaces a host that rejects blocking-listener registration.

**This is a mocked contract test, not a GeckoView test.** It proves the adapter's behavior against the expected API shape only. It cannot prove GeckoView 161 accepts the permission, dispatches real network requests, or honors cancellation.

## Packaging into an Android APK

When a GeckoView host integration is approved, copy this directory's contents and the referenced `LEAFSHIELD/src/*.js` modules into one APK asset directory, preserving the relative paths expected by the manifest. The intended asset root is:

`app/src/main/assets/leafshield/`

Then use the already-created GeckoRuntime:

```kotlin
runtime.webExtensionController
    .ensureBuiltIn("resource://android/assets/leafshield/", "leafshield-host@analytiq.local")
```

The exact property/method spelling must be compiled against the project's pinned GeckoView artifact. This document is not authorization to edit MiniBrowser's `MainActivity.kt`; that file remains untouched. The integration should be a separate Kotlin host class wired by a later, explicitly reviewed change.

## Not yet verified

- GeckoView 161 acceptance of `webRequestBlocking` for this built-in extension.
- GeckoView 161 request callback delivery for real page resources.
- Blocking effect on a controlled test resource.
- Extension startup timing relative to first navigation.
- Android persistence and restart behavior.
- Cosmetic CSS behavior in GeckoView.
- Real-world ad removal.
