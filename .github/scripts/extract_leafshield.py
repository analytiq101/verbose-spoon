#!/usr/bin/env python3
"""Extract the current embedded LeafShield JavaScript modules into canonical source files."""
from __future__ import annotations
import base64
import pathlib
import re
import zlib

WORKFLOW = pathlib.Path(".github/workflows/MiniBrowser.yml")
DEST = pathlib.Path("LEAFSHIELD/src")
EXPECTED = {
    "ghostleaf-filter-engine.js",
    "ghostleaf-list-storage.js",
    "ghostleaf-webrequest-adapter.js",
    "ghostleaf-cosmetic-runtime.js",
    "ghostleaf-youtube-policy.js",
    "ghostleaf-filter-runtime.js",
    "ghostleaf-rule-registry.js",
}

source = WORKFLOW.read_text(encoding="utf-8")
start = source.find("          modules = {")
end = source.find("          for name, encoded in modules.items():", start)
if start < 0 or end < 0 or end <= start:
    raise SystemExit("Could not locate the embedded engine module dictionary.")
block = source[start:end]
pattern = re.compile(r"'([^']+\.js)'\s*:\s*\((.*?)\),\s*(?='[^']+\.js'\s*:|\})", re.S)
DEST.mkdir(parents=True, exist_ok=True)
written = set()
for match in pattern.finditer(block):
    name, payload_block = match.groups()
    chunks = re.findall(r"'([A-Za-z0-9+/=]+)'", payload_block)
    if not chunks:
        raise SystemExit(f"No Base64 payload found for {name}.")
    compressed = base64.b64decode("".join(chunks), validate=True)
    try:
        decoded = zlib.decompress(compressed)
    except zlib.error as exc:
        raise SystemExit(f"Decompression failed for {name}: {exc}") from exc
    text = decoded.decode("utf-8")
    if not text.strip():
        raise SystemExit(f"Decoded source is empty: {name}")
    (DEST / name).write_text(text, encoding="utf-8", newline="\n")
    written.add(name)
    print(f"Extracted {name}: {len(decoded)} bytes")

missing = EXPECTED - written
if missing:
    raise SystemExit("Missing expected modules: " + ", ".join(sorted(missing)))
print(f"PASS: extracted {len(written)} JavaScript modules to {DEST}.")
