from pathlib import Path
p = Path("lib/ui/screens.dart")
s = p.read_text(encoding="utf-8")
old = """  Future<void> _allowLearnedHost(String host) async {
    await widget.settings.addFilterException(widget.identityId, 'allow', host);
    await GeckoApi.refreshFilterConfig(widget.identityId);
  }
"""
if s.count(old) != 1:
    raise SystemExit(f"Expected one obsolete _allowLearnedHost helper, found {s.count(old)}")
p.write_text(s.replace(old, "", 1), encoding="utf-8")
print("Removed obsolete _allowLearnedHost helper.")
