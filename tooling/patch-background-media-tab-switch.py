#!/usr/bin/env python3
"""Verify that selecting a tab does not deactivate other Gecko media sessions."""
from pathlib import Path
import re

path = Path("android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Tabs.kt")
source = path.read_text(encoding="utf-8")

# Match the complete select() body without depending on unrelated surrounding code.
pattern = re.compile(
    r"(    fun select\\(identityId: String, tabId: String\\) \\{)(.*?)(^    \\})",
    re.S | re.M,
)
matches = list(pattern.finditer(source))
if len(matches) != 1:
    raise SystemExit(f"Expected one TabManager.select implementation; found {len(matches)}")

match = matches[0]
body = match.group(2)

# The earlier Probe/Rules integration patch may already have applied this fix.
if "setActive(false)" not in body:
    if "selected[identityId] = tabId" not in body or "persistSoon(identityId)" not in body:
        raise SystemExit("TabManager.select has an unexpected structure; refusing to modify it")
    print("PASS: TabManager.select already preserves background Gecko sessions.")
else:
    # Remove only the old loop that deactivated every other session.
    old_loop = re.compile(
        r"\\n        for \\(o in tabs\\.values\\) \\{\\n"
        r"            val s = o\\.session \\?: continue\\n"
        r"            if \\(o !== t\\) \\{ try \\{ s\\.setActive\\(false\\) \\} catch \\(e: Exception\\) \\{ \\} \\}\\n"
        r"        \\}",
    )
    updated, count = old_loop.subn("", body, count=1)
    if count != 1:
        raise SystemExit("Found setActive(false) in select(), but not the known deactivation loop; refusing to guess")
    source = source[:match.start(2)] + updated + source[match.end(2):]
    path.write_text(source, encoding="utf-8")
    print("PASS: Removed the old background-session deactivation loop from TabManager.select.")

# Guard against accidentally reintroducing the known playback-stopping call.
check = pattern.search(path.read_text(encoding="utf-8"))
if not check or "setActive(false)" in check.group(2):
    raise SystemExit("Background media guard failed: select() still deactivates sessions")
