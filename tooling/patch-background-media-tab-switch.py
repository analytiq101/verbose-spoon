#!/usr/bin/env python3
"""Verify that selecting a tab does not deactivate other Gecko media sessions."""
from pathlib import Path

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

if "setActive(false)" in body:
    old_loop = """        for (o in tabs.values) {
            val s = o.session ?: continue
            if (o !== t) { try { s.setActive(false) } catch (e: Exception) { } }
        }
"""
    if body.count(old_loop) != 1:
        raise SystemExit("Found session deactivation in select(), but not the known loop; refusing to guess")
    body = body.replace(old_loop, "", 1)
    source = source[:start] + body + source[end:]
    path.write_text(source, encoding="utf-8")
    print("PASS: Removed the old background-session deactivation loop from TabManager.select.")
else:
    if "selected[identityId] = tabId" not in body or "persistSoon(identityId)" not in body:
        raise SystemExit("TabManager.select has an unexpected structure; refusing to modify it")
    print("PASS: TabManager.select already preserves background Gecko sessions.")

if "setActive(false)" in body:
    raise SystemExit("Background media guard failed: select() still deactivates sessions")
