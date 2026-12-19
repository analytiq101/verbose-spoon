#!/usr/bin/env python3
"""Register the bundled, GeckoView-adapted uBlock Origin extension at runtime."""
from pathlib import Path

path = Path("android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Tabs.kt")
source = path.read_text(encoding="utf-8")

def replace_once(old: str, new: str, label: str) -> None:
    global source
    count = source.count(old)
    if count != 1:
        raise SystemExit(f"{label}: expected one Kotlin anchor, found {count}")
    source = source.replace(old, new, 1)

replace_once(
    "    private var extension: WebExtension? = null\n",
    "    private var extension: WebExtension? = null\n"
    "    private var ublockExtension: WebExtension? = null\n"
    "    private var ublockInstallStarted = false\n",
    "Add uBO runtime state",
)

replace_once(
    """    fun startRuntime() {
        val rt = GeckoHost.get(ctx)
        if (extension != null) return
""",
    """    fun startRuntime() {
        val rt = GeckoHost.get(ctx)
        if (!ublockInstallStarted && ublockExtension == null) {
            ublockInstallStarted = true
            rt.webExtensionController.ensureBuiltIn(
                "resource://android/assets/ublock/",
                "uBlock0@raymondhill.net"
            ).accept(
                { e ->
                    if (e != null) {
                        ublockExtension = e
                        rt.webExtensionController.setAllowedInPrivateBrowsing(e, true)
                        EventHub.emit("uBlockStatus", mapOf(
                            "installed" to true,
                            "version" to "1.77.4",
                            "message" to "uBlock Origin installed"
                        ))
                    } else {
                        ublockInstallStarted = false
                        EventHub.emit("securityDegraded", mapOf(
                            "message" to "uBlock Origin installation returned no extension. GhostLeaf's built-in protection remains available."
                        ))
                    }
                },
                { error ->
                    ublockInstallStarted = false
                    EventHub.emit("securityDegraded", mapOf(
                        "message" to "uBlock Origin could not be installed. GhostLeaf's built-in protection remains available. Details: ${error?.message ?: error?.javaClass?.simpleName ?: "unknown error"}"
                    ))
                }
            )
        }
        if (extension != null) return
""",
    "Install uBO alongside GhostLeaf extension",
)

path.write_text(source, encoding="utf-8")
print("PASS: uBlock Origin runtime installation registered separately from GhostLeaf page-tools extension.")
