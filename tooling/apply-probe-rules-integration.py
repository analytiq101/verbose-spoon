#!/usr/bin/env python3
"""Apply the GhostLeaf Probe/Rules integration to generated source files."""
from pathlib import Path

def replace(path, old, new, label):
    p = Path(path)
    s = p.read_text(encoding="utf-8")
    if s.count(old) != 1:
        raise SystemExit(f"{label}: expected one anchor in {path}, found {s.count(old)}")
    p.write_text(s.replace(old, new, 1), encoding="utf-8")

tabs = "android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Tabs.kt"
replace(tabs,
'''    private fun recordLearnedRequest(tab: TabRecord, targetRaw: String, originRaw: String, typeRaw: String) {''',
'''    /** Identity-scoped Probe evidence. Only hostnames and aggregate evidence are returned. */
    fun probeCandidates(identityId: String): String {
        if (identityId.isBlank()) return "[]"
        val prefix = identityId + ":"
        val out = JSONArray()
        synchronized(learningLock) {
            learningPrefs.all.entries
                .filter { it.key.startsWith(prefix) }
                .mapNotNull { (key, raw) ->
                    val host = key.removePrefix(prefix)
                    val entry = try { JSONObject(raw as? String ?: "{}") } catch (_: Exception) { null } ?: return@mapNotNull null
                    val origins = entry.optJSONArray("origins") ?: JSONArray()
                    val types = entry.optJSONArray("types") ?: JSONArray()
                    if (origins.length() == 0) return@mapNotNull null
                    JSONObject().put("host", host)
                        .put("originCount", origins.length())
                        .put("types", types)
                        .put("active", entry.optBoolean("active", false))
                        .put("lastSeen", entry.optLong("lastSeen", 0L))
                }
                .sortedByDescending { it.optLong("lastSeen", 0L) }
                .take(250)
                .forEach { out.put(it) }
        }
        return out.toString()
    }
    private fun recordLearnedRequest(tab: TabRecord, targetRaw: String, originRaw: String, typeRaw: String) {''',
"Add Probe evidence API")

main = "android/app/src/main/kotlin/com/ghostleaf/ghostleaf/MainActivity.kt"
replace(main,
'''            "purgeTemp" -> async(result) {''',
'''            "probeCandidates" -> async(result) {
                core?.tabs?.probeCandidates(call.argument<String>("identityId") ?: "") ?: "[]"
            }
            "purgeTemp" -> async(result) {''',
"Expose Probe API over MethodChannel")

bridge = "lib/services/native_bridge.dart"
replace(bridge,
'''  static Future<void> purgeTemp() async {''',
'''  static Future<List<Map<String, dynamic>>> probeCandidates(String identityId) async {
    final raw = await _ch.invokeMethod<String>('probeCandidates', <String, Object>{'identityId': identityId}) ?? '[]';
    final decoded = jsonDecode(raw);
    if (decoded is! List) return <Map<String, dynamic>>[];
    return decoded.whereType<Map<String, dynamic>>().map((e) => Map<String, dynamic>.from(e)).toList();
  }
  static Future<void> purgeTemp() async {''',
"Add Dart Probe client")

screen = "lib/ui/screens.dart"
panel = '''class ProbeStagePanel extends StatefulWidget {
  const ProbeStagePanel({super.key, required this.identityId});
  final String identityId;
  @override
  State<ProbeStagePanel> createState() => _ProbeStagePanelState();
}
class _ProbeStagePanelState extends State<ProbeStagePanel> {
  late Future<List<Map<String, dynamic>>> _future;
  @override
  void initState() {
    super.initState();
    _future = NativeBridge.probeCandidates(widget.identityId);
  }
  void _refresh() => setState(() { _future = NativeBridge.probeCandidates(widget.identityId); });
  @override
  Widget build(BuildContext context) => Column(children: [
    ListTile(
      title: const Text('Probe · discovered domains'),
      subtitle: const Text('Third-party script, XHR, beacon and ping evidence. Only domain names and aggregate counts are shown.'),
      trailing: IconButton(tooltip: 'Refresh probe results', onPressed: _refresh, icon: const Icon(Icons.refresh)),
    ),
    FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const ListTile(dense: true, title: Text('Loading probe evidence…'));
        }
        if (snapshot.hasError) {
          return const ListTile(dense: true, title: Text('Probe evidence is temporarily unavailable'));
        }
        final rows = snapshot.data ?? const <Map<String, dynamic>>[];
        if (rows.isEmpty) {
          return const ListTile(dense: true, leading: Icon(Icons.radar), title: Text('No domains discovered yet'), subtitle: Text('Browse websites to collect eligible third-party request evidence.'));
        }
        return Column(children: [
          for (final row in rows)
            ListTile(
              dense: true,
              leading: Icon(row['active'] == true ? Icons.verified : Icons.radar, color: row['active'] == true ? kGreen : Colors.white54),
              title: Text((row['host'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('${row['originCount'] ?? 0} distinct site(s) · ${row['types'] is List ? (row['types'] as List).join(', ') : ''}'),
              trailing: row['active'] == true ? Icon(Icons.check_circle, color: kGreen) : const Text('Collecting'),
            ),
        ]);
      },
    ),
  ]);
}
'''
replace(screen,
'''class _SettingsScreenState extends State<SettingsScreen> {''',
panel + '''class _SettingsScreenState extends State<SettingsScreen> {''',
"Add Probe stage UI")
replace(screen,
'''          ListTile(
            title: const Text('Automatically learned rules'),''',
'''          const Divider(height: 1),
          ProbeStagePanel(identityId: widget.identityId),
          ListTile(
            title: const Text('Rules · active blocking rules'),''',
"Connect Rules stage UI")
print("PASS: Probe evidence API, identity-scoped display and Rules section integrated.")
