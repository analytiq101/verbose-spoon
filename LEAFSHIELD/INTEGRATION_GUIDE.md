# LeafShield GeckoView integration guide

## Package contents

The reusable production extension is in `LEAFSHIELD/geckoview-extension/`. It contains:
- the browser-independent LeafShield engine and request contract;
- the persistent rule repository and storage adapter;
- the GeckoView WebExtension request adapter;
- the optional cosmetic adapter;
- the YouTube compatibility guard;
- LeafShield's first-party-owned starter rules.

No MiniBrowser Activity, tab, navigation, or UI source is required by the engine package.

## Add the extension assets to a GeckoView Android app

Copy the **contents** of `LEAFSHIELD/geckoview-extension/` into the host app's:

```
app/src/main/assets/leafshield/
```

Preserve the relative paths, especially `manifest.json`, `background.js`, and `src/*.js`. The installer expects the asset URI `resource://android/assets/leafshield/`.

Add `LEAFSHIELD/android-host/src/main/java/com/minibrowser/app/LeafShieldExtensionInstaller.kt` to the app source set, adjusting the package declaration only if the host app uses a different package. Compile against the GeckoView version selected by the host app.

## Install on the app's existing GeckoRuntime

Create exactly one shared `GeckoRuntime` as the host app normally does. Before the first page navigation, call:

```kotlin
LeafShieldExtensionInstaller.ensureInstalled(
    runtime = sharedRuntime,
    onInstalled = { extension ->
        // GeckoView completed built-in extension installation.
        // The host may now continue its normal startup/navigation sequence.
    },
    onError = { error ->
        // Report installation failure. Do not claim LeafShield is active.
    }
)
```

Do not create a second runtime just for LeafShield. Do not shut down the shared runtime from the installer. The installer intentionally does not own the runtime lifecycle and does not edit any Activity.

## What installation success means

The install callback confirms that GeckoView completed built-in extension installation. It does **not** prove that the blocking permission is enforced or that a live network request was cancelled.

The production extension reports health with the WebExtension message type `leafshield.health`; the background host's health snapshot deliberately leaves `blockingCancellationVerified` false. The separate Android runtime probe is the required live-host check. Never convert listener registration or extension installation into a PASS claim.

## Current first-party rule coverage

The bundled 0.1.0 starter pack contains five narrow rules for documented Google Publisher Tag / AdSense script endpoints and Google Ad Manager ad-server paths. It is not a broad advertising/tracker database, does not claim YouTube in-stream ad removal, and does not block entire Google domains. Additional rules require evidence, compatibility tests, and explicit exception coverage.

## Verification

1. Run `.github/workflows/LeafShield-Core-Tests.yml`.
2. Run `.github/workflows/LeafShield-GeckoView-Host-Compile.yml`.
3. Build and install the isolated diagnostic app from `.github/workflows/LeafShield-Runtime-Probe-APK.yml`.
4. On a physical Android device, require the visible `PASS` proving the matching request was cancelled before reaching the local server while the control request loaded.
5. Separately validate real sites and expand the owned rule corpus. The probe does not prove general ad coverage, cosmetic filtering, third-party classification, or YouTube ad removal.

## Integration boundary

The engine is browser-independent; this Android package is a GeckoView WebExtension adapter. A host browser chooses when and where to install it. Keep host UI and navigation code independent, and do not edit MiniBrowser's `MainActivity.kt` merely to build or test LeafShield.
