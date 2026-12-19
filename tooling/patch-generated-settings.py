from pathlib import Path

path = Path("lib/services/settings_store.dart")
source = path.read_text(encoding="utf-8")

bad_regex = "RegExp('^[a-z0-9-]+$').hasMatch(label)"
good_regex = "RegExp(r'^[a-z0-9-]+$').hasMatch(label)"
if source.count(bad_regex) != 1:
    raise SystemExit(f"Expected one settings-store domain regex; found {source.count(bad_regex)}")
source = source.replace(bad_regex, good_regex)

anchor = """  List<Map<String, Object?>> customFilterRules(String identityId) =>
      List<Map<String, Object?>>.from(_filterConfig(identityId)['customRules'] as List);
"""
accessor = anchor + """  Map<String, bool> filterCategories(String identityId) =>
      Map<String, bool>.from(_filterConfig(identityId)['categories'] as Map);
"""
if source.count(anchor) != 1:
    raise SystemExit(f"Expected one customFilterRules accessor; found {source.count(anchor)}")
source = source.replace(anchor, accessor)
path.write_text(source, encoding="utf-8")
print("Patched generated settings store: raw domain regex and filterCategories accessor.")
