# GhostLeaf — Physical Device Acceptance Checklist

**Build to test:** next consolidated batch (CI pending)  
**Workflow:** https://github.com/analytiq101/verbose-spoon/actions/runs/51237919189
**Artifact:** GhostLeaf-Test-206 (ID 17622418608; expires 2027-01-22)
**Source commit:** `6c0ebff410e3c0e54e7ab6ec29f93c8cf232922c`

**Signing warning:** the sign-release workflow can produce DEBUG-signed test APKs when no production keystore is configured. Verify the APK certificate before treating it as a production-signed build.  
**Target device:** Android 13 (Motorola Edge 20 Fusion)

This checklist is for behaviour that CI cannot prove. Mark each item only after testing it on the phone. A successful APK build is not a substitute for these checks.

## Install and baseline
- [x] Download/install the `GhostLeaf-Test-206` test APK artifact; it is DEBUG-signed, not a production build.
- [x] Launch GhostLeaf; user confirms the app opens. Home-screen default and restore behaviour still need separate confirmation.
- [ ] Verify Home, Bookmarks, Search, Tabs and More all respond.
- [ ] Verify Exit closes the app and Home followed by Back behaves correctly.
- [ ] Verify screenshot protection is ON by default and the protected screen cannot be captured.

## File picker and page dialogs
- [ ] On a test upload page, choose a local file and confirm the page receives the selected file.
- [ ] Cancel the file picker and confirm the page remains usable.
- [ ] Test JavaScript alert, confirm and text prompt; verify each button and result.
- [ ] On YouTube, open its own “All” and “Any time” filter menus and verify choices respond.

## Fullscreen and picture-in-picture
- [ ] Start a video and enter fullscreen; verify orientation/immersive UI and exit behaviour.
- [ ] Enter PiP; verify the video continues, controls work and closing PiP returns to the source tab.
- [ ] Switch tabs and identities while PiP is open; verify the PiP window cannot retain a closed/locked identity.

## UPI and external application links
- [ ] Tap a trusted test `upi://pay` link; verify Android offers installed UPI apps.
- [ ] Cancel the chooser and verify GhostLeaf stays open and no unexpected app launches.
- [ ] Try an unsupported/custom scheme and confirm it is blocked rather than launched.

## Optional HTTP mode
- [ ] Confirm HTTP is blocked by default.
- [ ] Enable “Allow HTTP sites in normal identities” and accept the warning; test a public HTTP-only site in a normal identity.
- [ ] Confirm the same HTTP site remains blocked in a private/temporary identity.
- [ ] Confirm HTTP cannot be enabled while Tor or Banking-only mode is active.
- [ ] Turn HTTP off and confirm existing HTTP tabs are blanked.
- [ ] Confirm loopback, private-network and local-device addresses remain blocked.

## Web Share API
- [ ] On a secure page with a Web Share button, open the Android Sharesheet and choose an app.
- [ ] Confirm the page's share promise resolves after choosing a target.
- [ ] Repeat and cancel the Sharesheet; confirm the page receives an abort/rejection.
- [ ] If prompted, allow notifications so background-media controls can appear.

## Background audio
- [ ] In a normal identity, play audio and press Home; confirm audio continues.
- [ ] Turn the screen off; confirm audio continues.
- [ ] Use notification/lock-screen Play, Pause and Stop controls.
- [ ] Switch tabs within the same identity; confirm playback continues.
- [ ] Switch identity or lock the source identity; confirm its playback stops.
- [ ] In a private identity, confirm playback suspends when the session becomes inactive.
- [ ] Play audio in another app and verify GhostLeaf responds correctly to audio-focus changes.

## Filtering startup and optional HTTP
- [ ] Confirm the browser does not expose tabs until the built-in GhostLeaf request-filter extension is installed.
- [ ] On a test build with extension installation unavailable, confirm startup fails closed and does not permit unfiltered browsing.
- [ ] Enable optional HTTP mode for a normal identity; verify the page bridge, page tools and nested-scroll pull-to-refresh guard work on a public HTTP page.
- [ ] Confirm temporary identities still reject HTTP navigation.

## Navigation, gestures and protection
- [x] Pull-to-refresh works on the tested page (user-confirmed). Nested-scroll behaviour remains to be checked.
- [x] Long-press webpage content opens the webpage context menu (user-confirmed; not the tab menu).
- [ ] Save the current webpage to Bookmarks and reopen it.
- [ ] Verify downloads, history, identity switching and the Probe/Rules master switch.
- [ ] Clear one identity's browsing data; verify cookies/site storage, history and tabs are gone, bookmarks remain, and no old tab or session data reappears after restart.
- [ ] Accept a file download and confirm it is stored in the encrypted vault; cancel another and verify it stops.
- [ ] Lock an identity during a download and confirm its stream stops and partial plaintext staging is removed.
- [ ] Long-press an image; verify Copy image address and Share image link work, and no file is written directly to public Downloads.
- [ ] Start a pinch/zoom gesture at the top of a page and confirm it does not trigger pull-to-refresh.
- [ ] Rapidly lock then unlock an identity; confirm it does not become stuck or report unlocked while its key is still being evicted.
- [ ] For a PIN-locked identity, submit five incorrect PIN attempts and confirm lockout starts; verify repeated attempts do not bypass the wait and the remaining wait survives an app restart.
- [ ] Verify all settings and buttons perform their advertised action.

## Record results
For any failure, record the page/site, identity type, exact steps, expected result, actual result and whether it is repeatable. Do not include passwords, payment details or private account information.


## 2026-12-23 device result note
- Build #206 installed and opened on Motorola Edge 20 Fusion / Android 13.
- User-confirmed: pull-to-refresh and webpage-content long-press context menu both work.
- These results do not imply that the remaining unchecked cases passed.


## 2026-12-23 fullscreen follow-up
- [x] YouTube “All” / “Any time” filter menus open and options respond correctly (user-confirmed on Build #206).
- [ ] Verify fullscreen video enters landscape and restores the previous orientation on exit.
- [ ] Confirm fullscreen entry/exit no longer causes a noticeable screen-transition hitch.
- User clarified that the brief lag is in the screen transition, not a video playback freeze.


## 2026-12-23 — Next grouped-build acceptance (not yet built)

The following source changes are pending one consolidated CI run. Do not install an intermediate artifact from Build #210 as if it contains them.

- [ ] Password vault: add/edit password is obscured by default; reveal/hide control works.
- [ ] Password vault: add, edit and delete survive app restart; no success toast appears if storage write fails.
- [ ] Clear one identity: tabs/history disappear; bookmarks and identity settings remain.
- [ ] Clear one identity: quickly navigate/close tabs around the clear operation; no stale tab/history rows return.
- [ ] Confirm the UI states that GeckoView storage cleanup was requested, not that physical erasure was verified.
- [ ] Configure a PIN lock, restart, unlock successfully; verify lock method and PIN survive restart.
- [ ] Change PIN lock settings repeatedly; verify no identity becomes stuck or incorrectly unlocked.
- [ ] Exit from Home after tabs are open; reopen and verify the tabs were persisted according to restore settings.
- [ ] Background the app with tabs open, then resume; verify identity lock and tab state are consistent.
- [ ] Enter fullscreen; verify sensor landscape and restore the previous orientation on exit.
- [ ] Confirm fullscreen entry/exit no longer causes a noticeable screen-transition hitch.
- [ ] Test lock/identity removal while a download is active and while it is in final vault import; record the intended policy for completed downloads.

Important limitations: GeckoView exposes no completion callback for clearDataForSessionContext, so a successful request is not proof of physical on-disk erasure. Native identity/vault concurrency and process-death tests remain incomplete. Build #210 predates the grouped changes. Build #206 remains the latest device-confirmed APK.

- [ ] Rapidly background and resume while tab persistence is still running; verify a stale background callback does not lock identities after the app is visible again.


## Build #216 — CI passed; phone acceptance pending

- Workflow: https://github.com/analytiq101/verbose-spoon/actions/runs/51249889949
- Artifact: GhostLeaf-Test-216, ID 17627497670
- Source commit: 3b3ce2a02a6d25994f6c75faf17c738442585f15
- ARM64 SHA-256: eb6cd316c55aa4e3c11dbea6459cd577e96a7c083c5d68f9be86c2e37d698f8f
- Signing: DEBUG-SIGNED testing APK; not a production release.

- [ ] Install Build #216 ARM64 APK and confirm launch.
- [ ] Re-test YouTube All and Any time filters; verify the choices open and apply.
- [ ] Re-test pull-to-refresh and webpage-content long-press menu.
- [ ] Verify password add/edit field is hidden by default and reveal/hide works.
- [ ] Add, edit, delete a password and restart; verify the stored entries remain correct.
- [ ] Clear one identity; verify tabs/history disappear while bookmarks and identity settings remain.
- [ ] Repeat clear-data while tabs are closing/navigation is pending; confirm stale tabs/history do not reappear.
- [ ] Set a PIN lock, restart, unlock; verify lock method and PIN persistence.
- [ ] Exit from Home with tabs open; relaunch and verify tab persistence follows the configured restore behaviour.
- [ ] Background and immediately resume; verify no delayed identity lock occurs after the app is visible again.
- [ ] Enter fullscreen; verify sensor landscape and previous orientation restoration.
- [ ] Confirm fullscreen entry/exit transition lag is resolved.
- [ ] Verify screenshot protection remains ON by default and app-lock behaviour is correct.

CI cannot verify physical storage erasure: GeckoView exposes no completion callback for clearDataForSessionContext. Build #216 has not yet been device-tested.

## Four-area completion batch — next consolidated APK

### Permission management
- [ ] Open Permissions for a permanent identity; allow a supported site permission and verify the saved decision survives reopening.
- [ ] Change the same site permission to Block; verify the stored state changes.
- [ ] Reset a decision and verify the secure deny-by-default state is restored.
- [ ] Confirm Android runtime permissions (including camera/microphone) remain denied unless an explicit native permission flow is implemented; site-level settings must not claim to override Android denial.
- [ ] Repeat in a second identity and verify decisions do not leak between identities.

### Phishing and malicious-site protection
- [ ] Verify GeckoView Safe Browsing is enabled by default and displays a warning for a known test threat.
- [ ] Verify deceptive-brand, punycode and suspicious-login host heuristics block navigation and show the reason.
- [ ] Verify a one-time user approval applies only to the exact blocked URL and does not disable protection globally.
- [ ] Verify ordinary legitimate sites, including banking and YouTube, do not trigger false-positive blocks.

### Home screen and interface
- [ ] Verify GhostLeaf branding, identity selector, address/search, security shield, shortcuts, bookmarks and privacy-controlled recent sites.
- [ ] Verify Home, Bookmarks, Search, Tabs and More each execute their intended action.
- [ ] Exercise every More-sheet action and confirm no dead buttons or unhandled dispatch IDs.

### Final lifecycle and regression checks
- [ ] Rotate the device during browsing, dialogs, fullscreen and identity switching; verify no lost/crashed session.
- [ ] Background/resume and repeatedly create/close tabs; monitor stability and memory.
- [ ] Switch identities while pages and downloads are active; verify cookies, permissions, history and tabs remain isolated.
- [ ] Cancel downloads, lock identities, exit and restart; verify streams close and partial plaintext staging is removed.
- [ ] Re-test YouTube All/Any-time filters, pull-to-refresh, webpage long-press, fullscreen/orientation, Home/Back/Exit and every navigation control.



## Consolidated final UI/security batch — next APK

- [ ] Open Permissions for an identity; change a saved site permission to Allow, Block and Reset; verify each change persists after reopening.
- [ ] Verify the Android runtime permission disclosure is visible and site-level Allow does not override OS denial.
- [ ] Switch identities on Home; verify recent sites refresh immediately and never show the previous identity's history.
- [ ] Trigger a safe test phishing/Domain Lock warning; verify the dialog appears using hostnames only, Stay keeps the page blocked, and Proceed once opens only the exact native-pending HTTPS URL.
- [ ] Verify no URL path, query string or token is exposed in warning event data.
- [ ] Re-test all previously confirmed controls: YouTube All/Any time filters, pull-to-refresh, webpage long-press, fullscreen/orientation, Home/Back/Exit and all bottom navigation actions.


## 2026-12-24 — Final physical-device acceptance (not executed by CI)

Install the newest successful Build artifact on the Android 13 target phone. Record the exact build number and date before checking any item.

### Network and identity isolation
- [ ] Use a controlled test hostname whose DNS answer changes from a public test address to a private/LAN address; verify GhostLeaf blocks the private answer and does not load the LAN service.
- [ ] Repeat with IPv4 and IPv6, redirects, subresources, WebSockets and DNS failure.
- [ ] Repeat in Tor mode; verify DNS is remote and there is no direct fallback.
- [ ] Sign into a test site in Identity A; switch to Identity B and verify cookies, history, permissions and recent sites do not cross.
- [ ] Lock Identity A during active navigation and active download; verify no later persistence or transfer exposes its data.

### Storage deletion and downloads
- [ ] Set a test cookie and localStorage value, then use Clear Identity Data; close/reopen GhostLeaf and verify the values are absent.
- [ ] Repeat while backgrounding/force-stopping during cleanup; verify the UI never claims verified erasure and startup retries any pending cleanup request.
- [ ] Start a large download, cancel it mid-stream, then lock/remove its identity; verify the transfer stops and no plaintext partial file remains.
- [ ] Repeat by force-stopping during transfer and restarting; verify stale staging cleanup runs before normal browsing.
- [ ] Corrupt a test vault copy/index and verify GhostLeaf reports an integrity failure instead of silently showing an empty vault.

### Crash, memory and lifecycle
- [ ] Force a Gecko content-process crash on a disposable test tab; verify the app remains responsive and the tab can be recovered/reloaded without losing other identities.
- [ ] Open many heavy pages/video tabs, background/resume repeatedly, and observe memory pressure; verify LRU session eviction does not close the selected tab or leak identity state.
- [ ] Rotate during page load, fullscreen, More-sheet display, PiP and identity switching; verify no crash, stale orientation or stuck system bars.
- [ ] Enter/exit YouTube fullscreen repeatedly; verify address bar, bottom navigation and More sheet are absent while fullscreen and restored afterward.

### Existing-feature regression
- [ ] YouTube “All” and “Any time” filters open and apply correctly.
- [ ] Pull-to-refresh works on normal and nested-scroll pages.
- [ ] Webpage long-press works for text, links, images and media.
- [ ] Home, Bookmarks, Search, Tabs, More, Back, Forward, Reload, Exit and screenshot protection behave correctly.

### Release-only gate
- [ ] Verify a separately built release APK with the user's production keystore, apksigner and the expected certificate SHA-256. A DEBUG-SIGNED artifact is test-only and cannot pass this item.


### Additional crash-recovery, storage-context and cleanup acceptance
- [ ] Trigger a Gecko renderer crash and confirm the visible GeckoView is rebound to a new session and restores the previous page.
- [ ] Trigger a renderer kill (separate from crash) and confirm the same recovery path.
- [ ] Clear a temporary/private identity; verify cookies/localStorage do not appear in a fresh context after restart, including while another temporary identity remains open.
- [ ] Clear a permanent identity; verify its cookies/localStorage are absent in the fresh context after restart.
- [ ] Start a Dart-managed download, cancel it, and verify no temporary plaintext file remains; repeat while storage is nearly full.
- [ ] Use explicit Exit during active downloads; verify the app does not close until cancellation and staging cleanup complete, and a cleanup error keeps the app open.
- [ ] Confirm the installed APK reports a non-debuggable release manifest. Its signature remains test-only until a production keystore is configured.


## Final device acceptance — required before closing audit

### DNS rebinding (basic direct-navigation check; does not prove every XHR/WebSocket path)
1. On Android, use a local HTTP server bound only to loopback (for example Termux with Python: `python -m http.server 8000 --bind 127.0.0.1`). Keep the server log visible.
2. Temporarily enable GhostLeaf's HTTP browsing option for this test only, then open a rebinding hostname that alternates `127.0.0.1` and a public address, such as `7f000001.01010101.rbndr.us`, on port 8000. Repeat several times to exercise DNS answer changes.
3. **Fail** if the local server logs a request from GhostLeaf for that rebinding hostname. A block/error with no local-server request is a pass for this direct-navigation case only, not a full socket/XHR/WebSocket proof.
4. Immediately disable HTTP browsing after the test. Do not test against other devices' private addresses.

### Device tests still outstanding
- [ ] Renderer crash: force a Gecko content-process crash using a dedicated test harness; verify the active page is restored in the existing view.
- [ ] Renderer kill: separately kill the content process and verify the recovery path.
- [ ] Memory pressure: several heavy tabs plus video, tab switching, background/foreground and return; verify no app crash or corrupted tab state.
- [ ] Rotation: rotate during normal browsing and while YouTube is fullscreen; verify orientation and system/browser bars restore correctly.
- [ ] Fullscreen: address bar and bottom navigation disappear; More sheet closes and cannot scroll while fullscreen; controls return on exit.
- [ ] YouTube regression: All and Any time filters open and apply; video playback, tab switching, pull-to-refresh and webpage long-press remain responsive.
- [ ] Identity isolation: sign into a test account in one identity; verify another identity has no cookies, localStorage or authenticated state.
- [ ] Clear permanent and temporary identity data; force-stop/restart; verify the fresh context does not expose old cookies/storage.
- [ ] Download: cancel an active download, exit during download, force-stop during download, relaunch; verify no partial plaintext staging file remains and cleanup errors prevent false success.
- [ ] Navigation regression: back/forward/reload, bookmarks, tabs, search, More, file picker and downloads.
- [ ] Production signing: configure the owner's release keystore and expected SHA-256, then build/sign/verify a production APK. Never ship the DEBUG-SIGNED test APK.
