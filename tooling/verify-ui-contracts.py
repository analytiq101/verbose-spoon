#!/usr/bin/env python3
"""Static integration contract checks for GhostLeaf's generated browser UI."""
from pathlib import Path
import re
import sys

source = Path("tooling/generate-source.sh").read_text(encoding="utf-8")
# Generated source files are created by the preceding workflow step.
tabs_native = Path("android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Tabs.kt").read_text(encoding="utf-8")
core_native = Path("android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Core.kt").read_text(encoding="utf-8")
dart_api = Path("lib/services/gecko_api.dart").read_text(encoding="utf-8")
screens_dart = Path("lib/ui/screens.dart").read_text(encoding="utf-8")
browser_marker = "cat > lib/ui/browser_screen.dart <<'GHOSTLEAF_EOF'"
browser_start = source.rindex(browser_marker)
browser_source = source[browser_start:]
warning_start = browser_source.index("Future<void> _showRedirectWarning")
warning_end = browser_source.index("Future<void> _submit(", warning_start)
warning_source = browser_source[warning_start:warning_end]
checks = []

def check(name, condition):
    checks.append((name, bool(condition)))

# Every action shown in the More sheet must have a matching dispatcher case.
menu_start = source.index("Future<void> _showMoreSheet()")
menu_end = source.index("Future<void> _menu(", menu_start)
menu_source = source[menu_start:menu_end]
menu_actions = re.findall(r"\('([A-Za-z][A-Za-z0-9]*)',\s*Icons\.", menu_source)
dispatch_start = source.index("Future<void> _menu(")
dispatch_end = source.index("Future<void> _quickPanic(", dispatch_start)
dispatch_source = source[dispatch_start:dispatch_end]
dispatch_actions = re.findall(r"case '([^']+)':", dispatch_source)
check("More sheet has no duplicate action IDs", len(menu_actions) == len(set(menu_actions)))
check("every More sheet action has a dispatcher", set(menu_actions).issubset(set(dispatch_actions)))
check("More sheet contains the expected core actions",
      {"newTab", "bookmark", "history", "downloads", "settings", "exit"}.issubset(set(menu_actions)))

# Verify all five visible bottom-navigation items have callbacks.
bar_start = source.index("Widget _bottomBar(")
bar_end = source.index("Widget _navItem(", bar_start)
bar_source = source[bar_start:bar_end]
nav_items = re.findall(r"_navItem\([^,\n]+,\s*'([^']+)',\s*(?:true|false|_[A-Za-z0-9]+),\s*(_[A-Za-z0-9]+)", bar_source)
nav_labels = [label.split(" ")[0] for label, _ in nav_items]
nav_callbacks = dict((label.split(" ")[0], callback) for label, callback in nav_items)
check("bottom navigation has exactly Home/Bookmarks/Search/Tabs/More",
      nav_labels == ["Home", "Bookmarks", "Search", "Tabs", "More"])
check("bottom navigation callbacks are wired",
      nav_callbacks == {"Home": "_home", "Bookmarks": "_openBookmarks",
                        "Search": "_focusSearch", "Tabs": "_showTabs",
                        "More": "_showMoreSheet"})

permissions_start = source.rindex("class PermissionsScreen extends StatefulWidget")
permissions_end = source.index("class SecurityCenterScreen extends StatefulWidget", permissions_start)
permissions_ui = source[permissions_start:permissions_end]
check("site permission manager can allow, block and reset identity-scoped decisions",
      "GeckoApi.setPermission(widget.identity.id, origin, perm, choice == 'allow')" in permissions_ui
      and "GeckoApi.removePermission(widget.identity.id, key, perm)" in permissions_ui
      and "PopupMenuItem(value: 'allow'" in permissions_ui
      and "PopupMenuItem(value: 'block'" in permissions_ui
      and "PopupMenuItem(value: 'reset'" in permissions_ui)
check("permission manager discloses that Android runtime permission denial remains authoritative",
      "Android runtime permissions remain denied by platform policy" in permissions_ui
      and "callback.reject()" in source)

# Phishing interstitial must use a native pending destination, not a URL-bearing event.
check("phishing and Domain Lock warning routes without exposing full URLs",
      '"url" to request.uri' not in source and
      "tab.pendingApprovalUrl = request.uri" in source and
      "pendingApprovalAtMs" in source and
      "There is no blocked destination waiting for approval" in source and
      "The blocked destination expired" in source)
check("warning approval consumes only the exact pending HTTPS destination once",
      "await GeckoApi.approveNavigationOnce(identityId, tabId);" in warning_source and
      "GeckoApi.navigate(identityId, tabId, destination)" not in warning_source and
      "warning['url']" not in browser_source and
      "approvedOnceUrl = u" in source and "t.pendingApprovalUrl = null" in source)
check("blocked-navigation event exposes hostnames only",
      '"from" to sourceHost' in source and '"to" to targetHost' in source and
      '"url" to request.uri' not in source)

check("recent-site history is refreshed and isolated when the active identity changes",
      "String? _homeHistoryIdentityId;" in browser_source and
      "if (identityId != _homeHistoryIdentityId)" in browser_source and
      "_homeHistory = identityId == null" in browser_source and
      "_homeHistoryIdentityId = id;" in browser_source)
# Security and native browser integration contracts.
check("screenshot protection defaults ON",
      'GeckoHost.flag(this, "screenshotProtection", true)' in source)
auth_start = source.find("Future<void> _setScreenshotProtection")
auth_end = source.find("\n  @override", auth_start)
auth_body = source[auth_start:auth_end] if auth_start >= 0 and auth_end > auth_start else ""
check("disabling screenshot protection authenticates first",
      ("GeckoApi.authenticate('Turn off screenshot protection')" in auth_body
       or 'GeckoApi.authenticate("Turn off screenshot protection")' in auth_body)
      and auth_body.find("GeckoApi.authenticate") < auth_body.find("setScreenshotProtection(enabled)"))
check("GeckoView webpage long-press callback is connected",
      "override fun onContextMenu(" in source and "showWebContextMenu(tab.identityId, tab.id, element)" in source)
for action in ("Copy page address", "Share page", "Reload page"):
    check("webpage long-press includes " + action, action in source)
check("YouTube choice prompt supports MENU and MULTIPLE",
      "ChoicePrompt.Type.MENU" in source and "ChoicePrompt.Type.MULTIPLE" in source
      and "override fun onChoicePrompt(" in source)
check("JavaScript alert, confirm and text prompts have native responses",
      "override fun onAlertPrompt(" in source and
      "override fun onButtonPrompt(" in source and
      "override fun onTextPrompt(" in source and
      "prompt.confirm(GeckoSession.PromptDelegate.ButtonPrompt.Type.POSITIVE)" in source)
check("JavaScript dialog cancellation safely dismisses or rejects prompts",
      source.count("setOnCancelListener") >= 3 and
      "prompt.confirm(GeckoSession.PromptDelegate.ButtonPrompt.Type.NEGATIVE)" in source and
      "result.complete(prompt.dismiss())" in source)
check("website file uploads use Gecko FilePrompt and the Android document picker",
      "override fun onFilePrompt(" in source and
      "ACTION_OPEN_DOCUMENT" in source and "ACTION_OPEN_DOCUMENT_TREE" in source and
      "EXTRA_ALLOW_MULTIPLE" in source and "resolveFilePrompt(resultCode, data)" in source and
      "pending.prompt.confirm(ctx, uris.toTypedArray())" in source)
check("file picker cancellation and Activity teardown dismiss pending Gecko prompts",
      "if (resultCode != android.app.Activity.RESULT_OK)" in source and
      "fun cancelPendingFilePrompt()" in source and
      "tabs.cancelPendingFilePrompt()" in source and
      "requestCode == REQ_WEB_FILE" in source)
check("UPI and common external links require a user gesture and strict scheme validation",
      'if (!hasUserGesture || uriString.length > 4096)' in source and
      'scheme in setOf("upi", "tel", "mailto", "sms", "geo")' in source and
      "uri.getQueryParameter(\"pa\")" in source and
      "Intent.ACTION_DIAL" in source and "Intent.ACTION_SENDTO" in source and
      "Intent.parseUri" not in source and "ACTION_CALL" not in source)
check("Gecko fullscreen callback controls Android system bars and reports the active tab",
      "override fun onFullScreen(session: GeckoSession, fullScreen: Boolean)" in source and
      "setBrowserFullscreen(fullScreen)" in source and
      'EventHub.emit("fullScreen"' in source and
      "WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE" in source)
check("Flutter hides browser chrome in fullscreen and Back exits page fullscreen first",
      "bool fullScreen = false;" in source and
      "if (!_c.fullScreen) _topBar(a, t)" in source and
      "if (!_c.fullScreen) _bottomBar(a, t)" in source and
      "GeckoApi.exitFullScreen(a.id, t.id)" in source and
      '"exitFullScreen" -> Reply.ui' in source)
check("fullscreen requests sensor landscape and restores the prior Activity orientation",
      "private var fullscreenRequestedOrientation: Int? = null" in source and
      "ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE" in source and
      "if (previous != null) requestedOrientation = previous" in source)
check("fullscreen orientation changes are not skipped when the insets controller is unavailable",
      "val controller = window.insetsController" in source and
      "window.insetsController ?: return" not in source)
check("duplicate fullscreen callbacks do not trigger redundant app-wide rebuilds",
      "final active = e['active'] == true;" in source and
      "if (fullScreen == active) return;" in source)
check("fullscreen preserves the same keyed GeckoView platform surface",
      "ValueKey<String>('$identityId/$tabId')" in source and
      "PlatformViewsService.initExpensiveAndroidView(" in source)
check("Gecko PiP clones video into a dedicated Android PiP Activity",
      "onEnterPictureInPicture(session: GeckoSession, placementToken: String)" in source and
      "pictureInPictureToken(placementToken)" in source and
      "PictureInPictureActivity" in source and
      "android:supportsPictureInPicture=\"true\"" in source and
      "android:excludeFromRecents=\"true\"" in source)
check("PiP keeps the source session active and releases it on close",
      "setKeepActive(true)" in source and
      "setKeepActive(false)" in source and
      "getSessionPictureInPicture().exit()" in source and
      "PipSessionHolder.closeWindowFor(it)" in source)
check("PiP window preserves screenshot protection and is not externally launchable",
      'GeckoHost.flag(this, "screenshotProtection", true)' in source and
      "FLAG_SECURE" in source and
      "android:exported=\"false\"" in source and
      "android:taskAffinity=\".pip\"" in source)
check("HTTP opt-in defaults off and only enables normal identities",
      "_p.getBool('allowHttpBrowsing') ?? false" in source and
      "GeckoRuntimeSettings.HTTPS_ONLY_PRIVATE" in source and
      "!identity.temporary" in source and
      "dom.security.https_only_mode_pbm: true" in source)
check("HTTP opt-in preserves private-network, Tor and banking-only protections",
      "isPrivateHost(host)" in source and
      '!GeckoHost.flag(ctx, "useTor", false)' in source and
      '!GeckoHost.flag(ctx, "bankingOnlyMode", false)' in source and
      "HTTP cannot be enabled while Tor or Banking-only mode is active" in source)
check("Disabling HTTP blanks active HTTP tabs and restores strict HTTPS-only mode",
      "fun enforceHttpsOnly()" in source and
      'tab.session?.loadUri("about:blank")' in source and
      "else org.mozilla.geckoview.GeckoRuntimeSettings.HTTPS_ONLY" in source)
check("HTTP opt-in requires a warning confirmation and Android cleartext remains disabled",
      "Allow unencrypted HTTP?" in source and
      "Keep HTTPS-only" in source and
      'android:usesCleartextTraffic="false"' in source and
      'cleartextTrafficPermitted="false"' in source)
check("Web Share API uses Gecko SharePrompt and the Android Sharesheet",
      "override fun onSharePrompt(" in source and
      'Intent.createChooser(send, "Share from GhostLeaf", callbackIntent.intentSender)' in source and
      "Intent.ACTION_SEND" in source and
      "Intent.EXTRA_TEXT" in source)
check("Web Share reports success only after a target is selected and aborts on cancellation",
      "SharePrompt.Result.SUCCESS" in source and
      "SharePrompt.Result.FAILURE" in source and
      "SharePrompt.Result.ABORT" in source and
      "SharePromptHolder.abortPending()" in source and
      "android:exported=\"false\"" in source)
check("Enabling Tor or Banking-only mode immediately restores HTTPS-only runtime policy",
      "setUseTor(bool v) async" in source and
      "setBankingOnlyMode(bool v) async" in source and
      "GeckoApi.setHttpMode(allowHttpBrowsing && !v && !bankingOnlyMode)" in source and
      "GeckoApi.setHttpMode(allowHttpBrowsing && !useTor && !v)" in source)
settings_store = Path("lib/services/settings_store.dart").read_text(encoding="utf-8")
check("SettingsStore imports GeckoApi for live HTTP mode updates",
      "import 'gecko_api.dart';" in settings_store and
      "GeckoApi.setHttpMode(v)" in settings_store)
check("pull-to-refresh nested-scroll protection remains present",
      "function nestedScrollerAt(target, event)" in source
      and "event.composedPath()" in source
      and "el.getRootNode().host" in source
      and "isTouchingNestedScroller(identityId, tabId)" in source)
check("pull-to-refresh cancels on multi-touch pinch gestures",
      "MotionEvent.ACTION_POINTER_DOWN" in source and
      "A pinch/zoom gesture must never be interpreted as pull-to-refresh" in source)

# Security hardening contracts: prevent URL-token leakage and preserve strict platform defaults.
check("blocked-navigation events never expose full URLs or query strings",
      '"url" to request.uri' not in source and
      '"from" to sourceHost' in source and '"to" to targetHost' in source)
check("Android cleartext traffic is disabled",
      'android:usesCleartextTraffic="false"' in source and
      'cleartextTrafficPermitted="false"' in source)
check("network trust is limited to system certificates",
      '<certificates src="system" />' in source and
      '<certificates src="user"' not in source)
check("GeckoView disables remote debugging and about:config",
      ".remoteDebuggingEnabled(false)" in source and ".aboutConfigEnabled(false)" in source)
check("GeckoView explicitly requires Fission, per-site isolation and isolated content service",
      "b.fissionEnabled(true)" in source and
      "b.isolatedProcessEnabled(true)" in source and
      "GeckoRuntimeSettings.STRATEGY_ISOLATE_EVERYTHING" in source and
      "settings.getFissionEnabled() == true" in source and
      "settings.getIsolatedProcessEnabled()" in source and
      "GeckoRuntime.create(app, settings)" in source and
      "GeckoRuntime.create(app, b.build())" not in source)
check("GeckoView enforces HTTPS-only by default and strict TLS baseline",
      ".allowInsecureConnections(" in source and
      "GeckoRuntimeSettings.HTTPS_ONLY_PRIVATE" in source and
      "GeckoRuntimeSettings.HTTPS_ONLY" in source and
      "security.tls.version.min: 3" in source and "security.tls.enable_0rtt_data: false" in source)
check("web content permission requests default to deny",
      "else GeckoSession.PermissionDelegate.ContentPermission.VALUE_DENY" in source and
      "callback.reject()" in source)
check("third-party uBlock Origin integration is absent from generated browser source",
      "ublock" not in source.lower() and
      not Path("android/app/src/main/assets/ublock").exists())

# Identity key cache must be explicitly zeroed and gated while an identity is locked.
check("identity data keys are zeroed and inaccessible while locked",
      "private val lockedIds = HashSet<String>()" in source and
      'if (lockedIds.contains(identityId)) throw IOException("identity is locked")' in source and
      "cache.remove(identityId)?.fill(0)" in source and
      "cache.values.forEach { it.fill(0) }" in source)
check("identity lock persists tab state before evicting its key",
      "ids.db.replaceTabs(identity, rows)" in source and
      "ids.keys.lock(identityId)" in source and
      "keys.unlock(id)" in source)
check("identity unlock cannot race pending tab persistence and key eviction",
      "private val locking = HashSet<String>()" in source and
      "locking.contains(id)" in source and
      'NativeError("LOCKING"' in source and
      "fun completeLock(id: String)" in source and
      source.index("ids.keys.lock(identityId)") < source.index("ids.completeLock(identityId)"))

check("identity lock configuration is serialized with lock and unlock operations",
      "@Synchronized\n    fun setLock(" in source and
      "@Synchronized\n    fun lock(" in source and
      "db.updatePin(i)" in source and
      "keys.unlock(id)" in source)
check("PIN verification serializes lockout counters and rejects an in-progress identity lock",
      "@Synchronized\n    fun verifyPin(" in source and
      'if (locking.contains(id)) throw NativeError("LOCKING"' in source and
      "i.pinFails += 1" in source and
      "i.pinNext = now + wait" in source and
      "db.updatePin(i)" in source)


# Vault and download safety contracts.
check("vault index corruption fails closed instead of appearing empty",
      "Vault index is corrupt or cannot be authenticated; refusing to replace it" in source
      and "JSONArray()" in source[source.index("private fun readIndex()"):source.index("private fun writeIndex(")])
check("vault index and blobs preserve originals when replacement fails",
      "original index was preserved" in source and "original blob was preserved" in source
      and "indexFile.delete()" not in source and "f.delete()" not in source[source.index("fun blobPut("):source.index("fun listJson(")])
check("vault delete stages encrypted data before committing index removal",
      "Could not stage vault entry for deletion" in source
      and "Vault index update failed and the encrypted entry could not be restored" in source)
check("downloads enforce configured size caps and preserve the unlimited setting",
      "Download size limit cannot be negative" in source
      and "if (maxBytes > 0L && total > maxBytes)" in source
      and "if (maxBytes > 0L && done > maxBytes - n)" in source)
check("private-network checks resolve DNS names asynchronously before allowing requests",
      '"dns", "<all_urls>"' in source
      and "async function isLocalRequestAsync(rawUrl)" in source
      and "await browser.dns.resolve(host)" in source
      and "async (details) =>" in source
      and "if (!record || !Array.isArray(record.addresses) || record.addresses.length === 0) return true" in source)
check("download cancellation is identity-scoped and closes active streams",
      "fun cancel(identityId: String, token: String)" in source
      and "downloads.cancel(id, c.s(\"token\"))" in source
      and "job.input?.close()" in source and "job.output?.close()" in source
      and "active.remove(token, job)" in source)

# Download, staging-file, and DNS lifecycle hardening contracts.
check("direct download sockets pin the checked DNS address",
      "..connectionFactory = _pinnedConnectionFactory" in source
      and "..findProxy = ((_) => 'DIRECT')" in source
      and "addresses.any((address) => SecurityShield.isPrivateOrLocalHost(address.address))" in source
      and "Socket.startConnect(addresses.first, port)" in source
      and "SecureSocket.secure(raw, host: uri.host)" in source)
check("browser downloads use the original Gecko response, not the redacted origin",
      "Fast (public)" not in source and
      "downloads.enqueue(url: url" not in source and
      "Future<bool> acceptDownload(Map<Object?, Object?> offer)" in source and
      "await GeckoApi.downloadStart(identity, token" in source)
check("failed download starts release token ownership and mark the task failed",
      "_tokenOwner.remove(token)" in source and
      "downloads.sessionFailed(token, e.toString())" in source and
      "await GeckoApi.downloadCancel(identity, token)" in source and
      "if (started) _toast('Added to downloads')" in source)
check("webpage image actions cannot bypass the encrypted download vault",
      "DownloadManager.Request" not in source and
      "Download image" not in source and
      "Copy image address" in source and
      "Share image link" in source)
check("startup recursively removes stale plaintext download staging",
      "purgeStaleTemp" in source and "deleteRecursively()" in source
      and "await NativeBridge.purgeStaleTemp();" in source
      and "Could not remove stale plaintext download data" in source)
check("failed session vault imports remove plaintext staging",
      "finally {\n      try { await File(path).delete(); } catch (_) {}\n    }" in source[source.index("Future<void> sessionDone"):source.index("void sessionFailed")])
check("locked identities can cancel their own active session downloads",
      '"downloadCancel" -> Reply.ui(r) { downloads.cancel(id, c.s("token")); null }' in source
      and "Future<void> Function(String token)? onSessionCancel" in source
      and "await onSessionCancel?.call(t.sessionToken!)" in source
      and "downloads.dropIdentity(lockedId)" in source)
check("DNS guard handles websocket requests and remote SOCKS DNS",
      "['http:', 'https:', 'ws:', 'wss:']" in source
      and "NS_ERROR_UNKNOWN_PROXY_HOST" in source
      and "const blocked = isBlockedRequest(details.url, details.tabId)" in source)

check("download proxy callback is explicitly parenthesized in HttpClient cascade",
      "..findProxy = ((_) => 'DIRECT')" in source)
check("native, Dart and WebExtension reject IPv4-compatible and transition IPv6",
      "deprecated IPv4-compatible ::/96" in source
      and "6to4 transition addresses" in source
      and "Teredo transition addresses" in source
      and "64:ff9b:1::/48" in source
      and "2002:c0a8:101::1" in source)
check("identity teardown cancels active downloads and removes partial plaintext",
      "unawaited(cancel(t))" in source
      and "await t._io.run(() async {" in source
      and "await _discard(t);" in source
      and "if (t._stop)" in source
      and "downloads.dropIdentity(lockedId)" in source)
check("download cancellation stops stream writes and retry attempts",
      source.count("if (t._halt || t._stop) return;") >= 3
      and "unawaited(cancel(t))" in source
      and "await t._io.run(() async {" in source)
check("session cancellation preserves completed state and releases token ownership",
      "if (t.state != DownloadState.finishing && t.state != DownloadState.done)" in source
      and "_tokenOwner.remove(t)" in source)
check("Tor remote DNS marker is detected from message, name and code",
      "error && error.message" in source
      and "error && error.name" in source
      and "error && error.code" in source)
# Catch obvious inert callbacks in generated Dart source.
empty_callbacks = re.findall(
    r"on(?:Pressed|Tap|Changed|LongPress)\s*:\s*(?:\([^)]*\)|[A-Za-z_][A-Za-z0-9_]*)\s*\{\s*\}",
    source,
)
check("no syntactically empty UI callbacks", not empty_callbacks)


# Verify that high-value browser controls reach their real application actions.
bookmark_start = source.index("Future<void> _bookmarkThis()")
bookmark_end = source.index("Future<void> _openBookmarks(", bookmark_start)
bookmark_body = source[bookmark_start:bookmark_end]
check("bookmark action validates the active tab and persists through GeckoView",
      "if (id == null || t == null || t.url.isEmpty) return;" in bookmark_body
      and "GeckoApi.addBookmark(id, t.url, t.title)" in bookmark_body)

bookmarks_start = source.index("Future<void> _openBookmarks()")
bookmarks_end = source.index("Future<void> _saveForLater(", bookmarks_start)
bookmarks_body = source[bookmarks_start:bookmarks_end]
check("bookmark selection navigates in the current or a new tab",
      "BookmarksScreen(identityId: id" in bookmarks_body
      and "if (_c.selectedTabId == null) await _c.newTab(url: url); else await _c.go(url);" in bookmarks_body)

submit_start = source.index("Future<void> _submit(String text)")
submit_end = source.index("Future<void> _home()", submit_start)
submit_body = source[submit_start:submit_end]
check("address/search submission normalizes input and navigates",
      "SecurityShield.normalizeUserInput(text" in submit_body
      and "await _c.navigateFromHome(url);" in submit_body)

tabs_start = source.index("Future<void> _showTabs()")
tabs_end = source.index("Future<void> _menu(", tabs_start)
tabs_body = source[tabs_start:tabs_end]
check("tab sheet wires create, select and close actions",
      "unawaited(_c.newTab())" in tabs_body
      and "unawaited(_c.selectTab(t.id))" in tabs_body
      and "unawaited(_c.closeTab(t.id))" in tabs_body)
check("tab sheet wires close-others and close-all actions",
      "_closeOtherTabs(_c.selectedTabId!)" in tabs_body
      and "unawaited(_closeAllTabs())" in tabs_body)
check("tab long-press menu wires switch, pin, close-others and close",
      "if (choice == 'select')" in source
      and "await GeckoApi.pinTab(id, tab.id, !tab.pinned);" in source
      and "await _closeOtherTabs(tab.id);" in source
      and "await _c.closeTab(tab.id);" in source)

home_start = source.index("Widget _homeDashboard(") if "Widget _homeDashboard(" in source else -1
check("home dashboard exposes the bookmark library action",
      home_start >= 0 and "onTap: _openBookmarks" in source[home_start:])

exit_start = source.index("Future<void> _exitApp()")
exit_end = source.index("Widget build(BuildContext context)", exit_start)
exit_body = source[exit_start:exit_end] if exit_end > exit_start else ""
check("Exit saves app foreground state before closing Android activity",
      "GeckoApi.appState(foreground: false)" in exit_body
      and "SystemNavigator.pop()" in exit_body)

# GhostLeaf is intentionally independent of third-party extension packages.
check("uBlock Origin installer, dashboard patch and package preparer are absent",
      not Path("tooling/install-ublock-origin.py").exists() and
      not Path("tooling/patch-ublock-dashboard.py").exists() and
      not Path("tooling/prepare-ublock-origin.py").exists())
check("uBlock Origin dashboard hooks are absent from generated browser source",
      "ublock" not in tabs_native.lower() and
      "ublock" not in core_native.lower() and
      "ublock" not in dart_api.lower() and
      "ublock" not in screens_dart.lower())
background_tabs_patch = Path("tooling/patch-probe-rules-ui-and-background-tabs.py").read_text(encoding="utf-8")
check("background tab URL opens use the identity-aware HTTP policy",
      "val identity = ids.open(identityId)" in background_tabs_patch and
      "safeUrl(url, identity)" in background_tabs_patch and
      "private fun safeUrl(u: String, identity: Identity)" in tabs_native)
check("Gradle includes a Maven Central mirror before the Mozilla repository",
      "maven-central.storage-download.googleapis.com/maven2/" in source and
      "maven.mozilla.org/maven2/" in source)
media_service = Path("android/app/src/main/kotlin/com/ghostleaf/ghostleaf/MediaPlaybackService.kt").read_text(encoding="utf-8")
check("normal identities keep media active in the background; private identities suspend when inactive",
      ".suspendMediaWhenInactive(i.temporary)" in tabs_native and
      "MediaPlaybackController.start(ctx, session, mediaSession, !i.temporary)" in tabs_native)
check("background audio uses a protected media-playback foreground service",
      'android:foregroundServiceType="mediaPlayback"' in source and
      "android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK" in source and
      'android:exported="false"' in source and
      "startForeground(NOTIFICATION_ID" in media_service)
check("media notification exposes play/pause/stop and routes audio focus to Gecko",
      "ACTION_PLAY" in media_service and "ACTION_PAUSE" in media_service and
      "ACTION_STOP" in media_service and
      "notifySystemAudioFocusChange" in media_service and
      "MediaSession.Delegate" in tabs_native)
main_activity = Path("android/app/src/main/kotlin/com/ghostleaf/ghostleaf/MainActivity.kt").read_text(encoding="utf-8")
check("Android 13+ notification permission is requested once for media controls",
      "requestMediaNotificationPermissionIfNeeded()" in tabs_native and
      "mediaNotificationAsked" in main_activity and
      "REQ_MEDIA_NOTIFICATIONS" in main_activity and
      "android.permission.POST_NOTIFICATIONS" in source)
check("media service imports the Android platform PlaybackState API",
      "import android.media.session.PlaybackState" in media_service and
      "import android.media.PlaybackState" not in media_service)
check("closing or locking a tab identity stops its background media service",
      "MediaPlaybackController.stopFor(ctx, it)" in tabs_native and
      "fun stopFor(context: Context, session: GeckoSession)" in media_service)
media_delegate_start = tabs_native.index("s.setMediaSessionDelegate")
media_delegate_end = tabs_native.index("s.setPictureInPictureDelegate", media_delegate_start)
media_delegate = tabs_native[media_delegate_start:media_delegate_end]
activated_start = media_delegate.index("override fun onActivated(")
activated_end = media_delegate.index("override fun onPlay(", activated_start)
play_end = media_delegate.index("override fun onPause(", activated_end)
check("media-session activation on a tab switch cannot steal or pause another tab playback",
      "MediaPlaybackController.bind" not in media_delegate[activated_start:activated_end] and
      "MediaPlaybackController.start(ctx, session, mediaSession, !i.temporary)" in media_delegate[activated_end:play_end])
check("switching to private or another media identity stops the previous background service",
      "service?.stopPlayback()" in media_service and
      "if (!allowBackground)" in media_service and
      "if (owner != null && owner !== session)" in media_service)

check("built-in filter installation completes before native boot exposes tabs",
      "fun startRuntime(onReady: (String?) -> Unit)" in source and
      "tabs.startRuntime { error ->" in source and
      "runtimeStartInProgress" in source and
      "private var booting = false" in source and
      "bootWaiters.add(r to then)" in source and
      "Browsing startup was stopped" in source)
check("built-in content bridge is injected into both optional HTTP and HTTPS pages",
      '"matches": ["http://*/*", "https://*/*"]' in source)


# Consolidated 2026-12-23 security remediation contracts.
lock_start = source.index("@Synchronized\n    fun setLock(")
lock_end = source.index("@Synchronized\n    fun lock(", lock_start)
lock_body = source[lock_start:lock_end]
check("identity lock and PIN configuration are persisted in one atomic row update",
      "fun updateLockState(i: Identity)" in source and
      "db.updateLockState(i)" in lock_body and
      "db.update(i)" not in lock_body and
      "db.updatePin(i)" not in lock_body)
check("lock-all uses the same atomic lock-state persistence path",
      "db.updateLockState(i)" in source[source.index("fun lockAll()"):source.index("fun verifyPin(")])
check("PIN comparison and pepper buffers are cleared after use",
      "matchesAndClear(sealPin(pin, salt), want)" in source and
      "matchesAndClear(hashPin(pin, salt), want)" in source and
      "peppered?.fill(0)" in source and
      "digest?.fill(0)" in source)
blob_get_start = source.index("fun blobGet(name: String)")
blob_put_start = source.index("fun blobPut(name: String, json: String)", blob_get_start)
blob_put_end = source.index("private class LimitedSink", blob_put_start)
blob_source = source[blob_get_start:blob_put_end]
check("password vault plaintext byte arrays are cleared after blob reads and writes",
      "val plain = unseal(" in blob_source and
      "try { String(plain, Charsets.UTF_8) } finally { plain.fill(0) }" in blob_source and
      "val plain = json.toByteArray(Charsets.UTF_8)" in blob_source and
      "plain.fill(0)" in blob_source)
password_store_start = source.index("class PasswordStore extends ChangeNotifier")
password_store_end = source.index("String generatePassword", password_store_start)
password_store_source = source[password_store_start:password_store_end]
check("password vault rejects malformed data instead of treating it as empty",
      "loadError" in password_store_source and
      "if (decoded is! List)" in password_store_source and
      "Never reinterpret a damaged vault as empty" in password_store_source)
check("password vault commits memory only after encrypted persistence succeeds",
      "await _save(next);" in password_store_source and
      password_store_source.index("await _save(next);") < password_store_source.index("items..clear()..addAll(next);"))
check("password vault add/edit field is obscured by default with an explicit reveal toggle",
      "obscureText: !_showPassword" in source and
      "Hide password" in source and "Show password" in source)
password_tests = Path("test/password_store_test.dart")
check("password vault has regression tests for corruption and failed writes",
      password_tests.exists() and
      "malformed vault data is not treated as an empty password list" in password_tests.read_text(encoding="utf-8") and
      "failed save does not change the in-memory password list" in password_tests.read_text(encoding="utf-8") and
      "failed delete preserves the in-memory entry" in password_tests.read_text(encoding="utf-8"))
check("identity clear-data gate blocks navigation while cleanup is running",
      "private val clearing = HashSet<String>()" in source and
      'NativeError("CLEARING"' in source and
      "fun beginClear(id: String)" in source and
      "fun completeClear(id: String)" in source)
check("tab and history writes serialize against clear-data and reject stale snapshots",
      "fun invalidatePersistence(identityId: String)" in source and
      "fun withPersistenceLock(identityId: String" in source and
      "persistenceEpoch(identityId) == expectedEpoch" in source and
      "persistenceEpoch(tab.identityId) == epoch" in source and
      "ids.isClearing(tab.identityId)" in source)
check("identity clear-data removes tabs and history in one database transaction",
      "fun clearBrowsingData(i: Identity)" in source and
      "db.beginTransaction()" in source[source.index("fun clearBrowsingData(i: Identity)"):source.index("fun getPermission(")] and
      "db.clearBrowsingData(i)" in source)
check("clear-data reports GeckoView request status without claiming verified erasure",
      "geckoStorage" in source and
      "completion cannot be confirmed" in source and
      "Data cleared')" not in source)
check("identity lock-time tab persistence shares the clear-data serialization lock",
      "withPersistenceLock(identityId)" in source and
      "persistenceEpoch(identityId) == epoch" in source[source.index("private fun onIdentityLocked"):source.index("fun releaseAllPermanent")])
check("fullscreen entry is accepted for the active identity tab despite selected-tab event ordering",
      "final eventTabId = (e['tabId'] ?? '').toString();" in source and
      "if (active && selectedTabId != eventTabId) selectedTabId = eventTabId;" in source and
      "if (!active && eventTabId != selectedTabId) return;" in source)
check("More sheet closes automatically when GeckoView enters fullscreen",
      "builder: (ctx) => AnimatedBuilder(" in browser_source and
      "if (_c.fullScreen && !closeScheduled)" in browser_source and
      "if (ctx.mounted) Navigator.of(ctx).pop();" in browser_source and
      "if (_c.fullScreen || !mounted) return;" in browser_source)

check("background and explicit exit await tab persistence before locking/closing",
      "fun persistAllAwaited(done: (Exception?) -> Unit)" in source and
      "tabs.persistAllAwaited { error ->" in source and
      'Reply.fail(r, "TAB_PERSIST_FAILED", error.message' in source and
      "_toast('Could not save tabs before exit:" in source)


check("delayed background persistence cannot lock identities after a newer resume event",
      "private var appStateGeneration = 0L" in source and
      "appStateGeneration += 1L" in source and
      "val generation = ++appStateGeneration" in source and
      "generation != appStateGeneration" in source)

check("panic download cancellation waits on the background executor, then performs identity and Gecko cleanup on the main thread",
      '"panic" -> panicAsync(' in source and
      'private fun panicAsync(' in source and
      'Io.run {' in source[source.index('private fun panicAsync('):source.index('private fun security(')] and
      'Io.ui {' in source[source.index('private fun panicAsync('):source.index('private fun security(')] and
      'downloads.dropAll()' in source[source.index('private fun panicAsync('):source.index('private fun security(')] and
      'private fun panic(mode:' not in source)
check("Activity teardown never waits synchronously for download cleanup on the UI thread",
      'if (finishing) {\n            ids.destroyTemporary(null, "app exit")\n            // Signal/cancel downloads without blocking Activity teardown on the main thread.\n            Io.run {\n                if (!downloads.dropAll()) db.logEvent("download_cleanup_timeout", null, "app exit")\n            }' in source)

failed = [name for name, passed in checks if not passed]
for name, passed in checks:
    print(("PASS" if passed else "FAIL") + ": " + name)
print(f"GhostLeaf UI contract checks: {len(checks) - len(failed)}/{len(checks)} passed")
if failed:
    sys.exit("UI contract regression: " + "; ".join(failed))
