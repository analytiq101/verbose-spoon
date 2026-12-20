#!/usr/bin/env python3
"""Prepare the pinned official Firefox uBlock Origin package for GeckoView.

Only manifest capabilities unsupported by GeckoView are removed. uBO's
network filtering engine, filters, scriptlets, and storage are not rewritten.
"""
from pathlib import Path
import json
import sys
import zipfile

XPI = Path(sys.argv[1])
DEST = Path("android/app/src/main/assets/ublock")
EXPECTED_ID = "uBlock0@raymondhill.net"
EXPECTED_VERSION = "1.77.4"
UNSUPPORTED_PERMISSIONS = {"menus", "privacy", "publicSuffix"}

if not XPI.is_file():
    raise SystemExit(f"uBO XPI not found: {XPI}")
if DEST.exists():
    import shutil
    shutil.rmtree(DEST)
DEST.mkdir(parents=True)

with zipfile.ZipFile(XPI) as archive:
    names = set(archive.namelist())
    if "manifest.json" not in names:
        raise SystemExit("Official uBO XPI has no root manifest.json")
    manifest = json.loads(archive.read("manifest.json"))
    gecko = manifest.get("browser_specific_settings", {}).get("gecko", {})
    if gecko.get("id") != EXPECTED_ID:
        raise SystemExit(f"Unexpected uBO extension ID: {gecko.get('id')!r}")
    if manifest.get("version") != EXPECTED_VERSION:
        raise SystemExit(f"Unexpected uBO version: {manifest.get('version')!r}")

    options_ui = manifest.get("options_ui")
    if not isinstance(options_ui, dict) or options_ui.get("page") != "dashboard.html" or options_ui.get("open_in_tab") is not True:
        raise SystemExit("Pinned uBO package must expose dashboard.html as an in-tab options page")

    # GeckoView does not provide desktop extension UI hooks or these optional APIs.
    manifest.pop("commands", None)
    manifest.pop("sidebar_action", None)
    manifest["permissions"] = [
        permission for permission in manifest.get("permissions", [])
        if permission not in UNSUPPORTED_PERMISSIONS
    ]
    required = {"storage", "tabs", "webRequest", "webRequestBlocking", "<all_urls>"}
    missing = required.difference(manifest["permissions"])
    if missing:
        raise SystemExit(f"uBO package missing required permissions: {sorted(missing)}")

    for name in sorted(names):
        if name.endswith("/") or name == "manifest.json":
            continue
        target = (DEST / name).resolve()
        if DEST.resolve() not in target.parents:
            raise SystemExit(f"Unsafe path in uBO archive: {name}")
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(archive.read(name))
    (DEST / "manifest.json").write_text(
        json.dumps(manifest, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )

    # GeckoView requires the localization files; AAPT otherwise drops _locales by default.
    for required_file in (
        "background.html",
        "js/vapi.js",
        "js/contentscript.js",
        "dashboard.html",
        "_locales/en/messages.json",
    ):
        if not (DEST / required_file).is_file():
            raise SystemExit(f"uBO package is incomplete; missing {required_file}")

print(f"Prepared uBlock Origin {EXPECTED_VERSION} ({EXPECTED_ID}) for GeckoView.")
print("Removed unsupported optional manifest UI hooks and permissions: commands, sidebar_action, menus, privacy, publicSuffix.")
print("PASS: _locales/en/messages.json is present for GeckoView runtime localization.")
print("PASS: network filtering permissions and core files are present.")
