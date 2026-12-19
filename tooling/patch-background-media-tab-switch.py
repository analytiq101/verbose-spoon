#!/usr/bin/env python3
"""Keep recently used Gecko sessions active across tab switches for background media."""
from pathlib import Path

path = Path("android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Tabs.kt")
source = path.read_text(encoding="utf-8")
old = """    fun select(identityId: String, tabId: String) {
        val t = owned(identityId, tabId)
        selected[identityId] = tabId
        t.lastUsed = System.currentTimeMillis()
        for (o in tabs.values) {
            val s = o.session ?: continue
            if (o !== t) { try { s.setActive(false) } catch (e: Exception) { } }
        }
        persistSoon(identityId)
    }"""
new = """    fun select(identityId: String, tabId: String) {
        val t = owned(identityId, tabId)
        selected[identityId] = tabId
        t.lastUsed = System.currentTimeMillis()
        // Do not deactivate the previous tab here. GeckoSessionSettings uses
        // suspendMediaWhenInactive(true), so setActive(false) stops its video/audio.
        // Keep recently used sessions active; enforceCap() still suspends old,
        // unselected permanent-identity sessions when the live-session limit is reached.
        try { t.session?.setActive(true) } catch (_: Exception) { }
        persistSoon(identityId)
    }"""
if source.count(old) != 1:
    raise SystemExit(f"Expected one TabManager.select implementation; found {source.count(old)}")
source = source.replace(old, new, 1)
path.write_text(source, encoding="utf-8")
print("Patched TabManager.select: tab switching no longer deactivates background Gecko sessions.")
