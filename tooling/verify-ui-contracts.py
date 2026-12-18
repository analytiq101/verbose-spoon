#!/usr/bin/env python3
"""Static integration contract checks for GhostLeaf's generated browser UI."""
from pathlib import Path
import re
import sys

source = Path("tooling/generate-source.sh").read_text(encoding="utf-8")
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
check("pull-to-refresh nested-scroll protection remains present",
      "function nestedScrollerAt(target, event)" in source
      and "event.composedPath()" in source
      and "el.getRootNode().host" in source
      and "isTouchingNestedScroller(identityId, tabId)" in source)

# Catch obvious inert callbacks in generated Dart source.
empty_callbacks = re.findall(
    r"on(?:Pressed|Tap|Changed|LongPress)\s*:\s*(?:\([^)]*\)|[A-Za-z_][A-Za-z0-9_]*)\s*\{\s*\}",
    source,
)
check("no syntactically empty UI callbacks", not empty_callbacks)

failed = [name for name, passed in checks if not passed]
for name, passed in checks:
    print(("PASS" if passed else "FAIL") + ": " + name)
print(f"GhostLeaf UI contract checks: {len(checks) - len(failed)}/{len(checks)} passed")
if failed:
    sys.exit("UI contract regression: " + "; ".join(failed))
