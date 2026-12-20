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
        val identity = runCatching { ids.get(identityId) }.getOrNull() ?: return "[]"
        if (identity.temporary || ids.isLocked(identityId)) return "[]"
        val prefix = identityId + ":"
        val out = JSONArray()
        synchronized(learningLock) {
            learningEvidence.entries
                .filter { it.key.startsWith(prefix) }
                .mapNotNull { (key, entry) ->
                    val host = key.removePrefix(prefix)
                    val evidenceByOrigin = entry.optJSONObject("evidenceByOrigin") ?: JSONObject()
                    if (evidenceByOrigin.length() == 0) return@mapNotNull null
                    val types = JSONArray()
                    val typeSet = linkedSetOf<String>()
                    val origins = evidenceByOrigin.keys()
                    while (origins.hasNext()) {
                        val origin = origins.next()
                        val originTypes = evidenceByOrigin.optJSONObject(origin)?.optJSONArray("types") ?: JSONArray()
                        for (i in 0 until originTypes.length()) typeSet.add(originTypes.optString(i))
                    }
                    typeSet.forEach { types.put(it) }
                    JSONObject().put("host", host)
                        .put("originCount", evidenceByOrigin.length())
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
  const ProbeStagePanel({super.key, required this.identityId, required this.settings});
  final String identityId;
  final AppSettings settings;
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
  Future<void> _refresh() async {
    await widget.settings.reloadFromNative();
    if (!mounted) return;
    setState(() { _future = NativeBridge.probeCandidates(widget.identityId); });
  }
  Future<void> _saveRule(String host, {String? replaceHost, bool? enabled}) async {
    try {
      await widget.settings.upsertCustomFilterRule(widget.identityId, host, replaceHost: replaceHost, enabled: enabled);
      await GeckoApi.refreshFilterConfig(widget.identityId);
      await _refresh();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
  Future<void> _editRule({String? oldHost}) async {
    final controller = TextEditingController(text: oldHost ?? '');
    final host = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(oldHost == null ? 'Add custom blocking rule' : 'Edit blocking rule'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(labelText: 'Domain', hintText: 'tracker.example.com'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (host != null && mounted) await _saveRule(host, replaceHost: oldHost);
  }
  Future<void> _toggleRule(String host, bool enabled) async {
    await widget.settings.setCustomFilterRuleEnabled(widget.identityId, host, enabled);
    await GeckoApi.refreshFilterConfig(widget.identityId);
    if (mounted) setState(() {});
  }
  Future<void> _removeRule(String host) async {
    await widget.settings.removeCustomFilterRule(widget.identityId, host);
    await GeckoApi.refreshFilterConfig(widget.identityId);
    if (mounted) setState(() {});
  }
  @override
  Widget build(BuildContext context) {
    final rules = widget.settings.customFilterRules(widget.identityId);
    final known = rules.map((r) => (r['host'] ?? '').toString()).toSet();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ListTile(
        title: const Text('Probe · discovered domains'),
        subtitle: const Text('Evidence is collected automatically from eligible third-party requests.'),
        trailing: IconButton(tooltip: 'Refresh Probe', onPressed: _refresh, icon: const Icon(Icons.refresh)),
      ),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const ListTile(dense: true, title: Text('Loading Probe evidence…'));
          }
          if (snapshot.hasError) {
            return const ListTile(dense: true, title: Text('Probe evidence is temporarily unavailable'));
          }
          final rows = snapshot.data ?? const <Map<String, dynamic>>[];
          if (rows.isEmpty) {
            return const ListTile(dense: true, leading: Icon(Icons.radar), title: Text('No domains discovered yet'), subtitle: Text('Browse websites to collect eligible request evidence.'));
          }
          return Column(children: [
            for (final row in rows)
              ListTile(
                dense: true,
                leading: Icon(row['active'] == true ? Icons.verified : Icons.radar, color: row['active'] == true ? kGreen : Colors.white54),
                title: Text((row['host'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${row['originCount'] ?? 0} distinct site(s) · ${row['types'] is List ? (row['types'] as List).join(', ') : ''}'),
                trailing: known.contains((row['host'] ?? '').toString())
                    ? const Text('In list')
                    : IconButton(
                        tooltip: 'Add to Custom Filter List',
                        icon: const Icon(Icons.playlist_add),
                        onPressed: () => _saveRule((row['host'] ?? '').toString()),
                      ),
              ),
          ]);
        },
      ),
      const Divider(height: 1),
      ListTile(
        title: const Text('Rules · Custom Filter List'),
        subtitle: Text('${rules.length} rule(s) · changes apply to this identity’s open tabs'),
        trailing: IconButton(tooltip: 'Add rule', icon: const Icon(Icons.add_circle_outline), onPressed: () => _editRule()),
      ),
      if (rules.isEmpty)
        const ListTile(dense: true, title: Text('Your custom list is empty'), subtitle: Text('Eligible Probe discoveries will be added automatically when they meet GhostLeaf’s confidence threshold. You can also add a domain manually.')),
      for (final rule in rules)
        Builder(builder: (context) {
          final host = (rule['host'] ?? '').toString();
          final enabled = rule['enabled'] != false;
          return ListTile(
            dense: true,
            title: Text(host, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${rule['source'] == 'probe' ? 'Added automatically by Probe' : 'Manually added'} · ${enabled ? 'active' : 'disabled'}'),
            leading: Icon(Icons.rule, color: enabled ? kGreen : Colors.white38),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Switch(value: enabled, onChanged: (v) => _toggleRule(host, v)),
              IconButton(tooltip: 'Edit rule', icon: const Icon(Icons.edit_outlined), onPressed: () => _editRule(oldHost: host)),
              IconButton(tooltip: 'Remove rule', icon: const Icon(Icons.delete_outline), onPressed: () => _removeRule(host)),
            ]),
          );
        }),
    ]);
  }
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
          ProbeStagePanel(identityId: widget.identityId, settings: widget.settings),
          ListTile(
            title: const Text('Rules · active blocking rules'),''',
"Connect Rules stage UI")
print("PASS: Probe evidence API, identity-scoped display and Rules section integrated.")
