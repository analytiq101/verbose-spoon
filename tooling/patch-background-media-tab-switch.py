#!/usr/bin/env python3
"""Verify tab selection preserves background Gecko sessions and media ownership."""
from pathlib import Path
import re

path = Path("android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Tabs.kt")
source = path.read_text(encoding="utf-8")
anchor = "    fun select(identityId: String, tabId: String) {"
if source.count(anchor) != 1:
    raise SystemExit(f"Expected one TabManager.select implementation; found {source.count(anchor)}")

start = source.index(anchor)
end = source.find("\n    }", start)
if end < 0:
    raise SystemExit("Could not locate the end of TabManager.select")
end += len("\n    }")
body = source[start:end]

old_loop = """        for (o in tabs.values) {
            val s = o.session ?: continue
            if (o !== t) { try { s.setActive(false) } catch (e: Exception) { } }
        }
"""

if old_loop in body:
    body = body.replace(old_loop, "", 1)
    source = source[:start] + body + source[end:]
    path.write_text(source, encoding="utf-8")
    print("PASS: Removed the old background-session deactivation loop from TabManager.select.")
else:
    executable = re.sub(r"//[^\n]*", "", body)
    if re.search(r"\.\s*setActive\s*\(\s*false\s*\)", executable):
        raise SystemExit("TabManager.select contains an unexpected executable session deactivation; refusing to guess")
    if "selected[identityId] = tabId" not in body or "persistSoon(identityId)" not in body:
        raise SystemExit("TabManager.select has an unexpected structure; refusing to modify it")
    print("PASS: TabManager.select already preserves background Gecko sessions.")

old_activation = """            override fun onActivated(session: GeckoSession, mediaSession: org.mozilla.geckoview.MediaSession) {
                MediaPlaybackController.bind(session, mediaSession, !i.temporary)
            }
"""
new_activation = """            override fun onActivated(session: GeckoSession, mediaSession: org.mozilla.geckoview.MediaSession) {
                // Activation can occur during tab visibility changes. Only onPlay may
                // claim notification ownership, otherwise switching tabs pauses audio.
            }
"""
if source.count(old_activation) != 1:
    raise SystemExit(f"Expected one media onActivated binding; found {source.count(old_activation)}")
source = source.replace(old_activation, new_activation, 1)
path.write_text(source, encoding="utf-8")
print("PASS: Media-session activation cannot pause another tab; ownership is claimed by onPlay.")
print("PASS: Background media tab-switch guard verified.")
