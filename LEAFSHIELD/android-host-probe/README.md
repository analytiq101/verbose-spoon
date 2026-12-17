# LeafShield GeckoView runtime probe

This is a separate diagnostic app source. It is not part of MiniBrowser and must never modify or replace MiniBrowser's MainActivity.

## What it tests

The app packages a dedicated probe WebExtension with one temporary owned rule:

`BLOCK_REQUEST host=127.0.0.1 path-prefix=/blocked.js types=script`

A tiny HTTP server runs on the Android loopback interface and serves:
- a controlled HTML test page;
- `/blocked.js`, which should be cancelled before reaching the server;
- `/allowed.js`, which must reach the server;
- report endpoints proving the page received script load/error events.

A successful runtime probe must log:
- `LEAFSHIELD_RUNTIME_PROBE_PASS`

The pass condition requires the blocked script request not to reach the local server, its script error event to be reported, and the nonmatching allowed script to load and reach the server. If the blocking permission is rejected, the blocked script will reach the server and the probe fails.

## Important limits

- This tests only one controlled GET script request on the actual GeckoView runtime.
- It does not prove broad request-type coverage, third-party classification, cosmetic filtering, YouTube ad removal, or production rule quality.
- A compile-only workflow cannot produce a runtime result. The app must eventually be installed and run on an Android device.
- The test rule is isolated from the production extension package and must never be copied into a production build.
- Do not claim LeafShield protection is active until the device probe passes.


### Probe 0.3.0 result protocol

The page reports only stable tokens to the local server: `cancelled`, `loaded`, or `error`. The visible PASS requires the blocked script's error event, the server never receiving `/blocked.js`, the allowed script's load event, and the server receiving `/allowed.js`. This avoids treating an arbitrary script error as proof of cancellation.
