#!/usr/bin/env python3
"""Polish Probe/Rules managers and preserve playback when opening background tabs."""
from pathlib import Path

def replace_once(path, old, new, label):
    p = Path(path)
    source = p.read_text(encoding="utf-8")
    count = source.count(old)
    if count != 1:
        raise SystemExit(f"{label}: expected one anchor in {path}, found {count}")
    p.write_text(source.replace(old, new, 1), encoding="utf-8")

screen = Path("lib/ui/screens.dart")
source = screen.read_text(encoding="utf-8")
start = source.find("class ProbeStagePanel extends StatefulWidget {")
end = source.find("class _SettingsScreenState extends State<SettingsScreen> {", start)
if start < 0 or end < 0:
    raise SystemExit("Could not locate the generated ProbeStagePanel boundaries")

panel = r'''
class ProbeStagePanel extends StatefulWidget {
  const ProbeStagePanel({super.key, required this.identityId, required this.settings});
  final String identityId;
  final AppSettings settings;
  @override
  State<ProbeStagePanel> createState() => _ProbeStagePanelState();
}

class _ProbeStagePanelState extends State<ProbeStagePanel> {
  late Future<List<Map<String, dynamic>>> _future;
  final TextEditingController _probeSearch = TextEditingController();
  final TextEditingController _rulesSearch = TextEditingController();

  @override
  void initState() {
    super.initState();
    _future = NativeBridge.probeCandidates(widget.identityId);
  }

  @override
  void dispose() {
    _probeSearch.dispose();
    _rulesSearch.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await widget.settings.reloadFromNative();
    if (!mounted) return;
    setState(() { _future = NativeBridge.probeCandidates(widget.identityId); });
  }

  Future<void> _saveRule(String host, {String? replaceHost}) async {
    try {
      await widget.settings.upsertCustomFilterRule(widget.identityId, host, replaceHost: replaceHost);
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
        title: Text(oldHost == null ? 'Add blocking rule' : 'Edit blocking rule'),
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
    await _refresh();
  }

  Future<void> _removeRule(String host) async {
    await widget.settings.removeCustomFilterRule(widget.identityId, host);
    await GeckoApi.refreshFilterConfig(widget.identityId);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final rules = widget.settings.customFilterRules(widget.identityId);
    final active = rules.where((r) => r['enabled'] != false).length;
    final known = rules.map((r) => (r['host'] ?? '').toString()).toSet();
    final query = _rulesSearch.text.trim().toLowerCase();
    final filteredRules = rules.where((r) => (r['host'] ?? '').toString().toLowerCase().contains(query)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            initiallyExpanded: false,
            leading: const Icon(Icons.radar),
            title: const Text('Probe · discovered domains'),
            subtitle: const Text('Evidence collected automatically while browsing'),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(children: [
                  Expanded(child: TextField(
                    controller: _probeSearch,
                    decoration: const InputDecoration(
                      isDense: true, prefixIcon: Icon(Icons.search),
                      hintText: 'Search discovered domains',
                    ),
                    onChanged: (_) => setState(() {}),
                  )),
                  IconButton(tooltip: 'Refresh Probe', onPressed: _refresh, icon: const Icon(Icons.refresh)),
                ]),
              ),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox(height: 110, child: Center(child: CircularProgressIndicator()));
                  }
                  if (snapshot.hasError) {
                    return const ListTile(dense: true, title: Text('Probe evidence is temporarily unavailable'));
                  }
                  final needle = _probeSearch.text.trim().toLowerCase();
                  final rows = (snapshot.data ?? const <Map<String, dynamic>>[])
                      .where((r) => (r['host'] ?? '').toString().toLowerCase().contains(needle)).toList();
                  if (rows.isEmpty) {
                    return const ListTile(dense: true, title: Text('No matching domains discovered'));
                  }
                  return SizedBox(
                    height: 300,
                    child: ListView.builder(
                      itemCount: rows.length,
                      itemBuilder: (context, index) {
                        final row = rows[index];
                        final host = (row['host'] ?? '').toString();
                        final typeText = row['types'] is List ? (row['types'] as List).join(', ') : '';
                        final qualified = row['active'] == true;
                        final evidence = (row['originCount'] ?? 0).toString() + ' distinct site(s) · ' + typeText;
                        return ListTile(
                          dense: true,
                          leading: Icon(qualified ? Icons.verified : Icons.radar, color: qualified ? kGreen : Colors.white54),
                          title: Text(host, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(evidence + (qualified ? ' · High-confidence candidate' : ' · Observed only — review before blocking')),
                          trailing: known.contains(host)
                              ? const Text('In Rules')
                              : IconButton(
                                  tooltip: 'Add to Rules',
                                  icon: const Icon(Icons.playlist_add),
                                  onPressed: () => _saveRule(host),
                                ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            initiallyExpanded: false,
            leading: const Icon(Icons.rule),
            title: const Text('Rules · Custom Filter List'),
            subtitle: Text(rules.length.toString() + ' saved · ' + active.toString() + ' active · stored for this identity'),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
                child: Row(children: [
                  Expanded(child: TextField(
                    controller: _rulesSearch,
                    decoration: const InputDecoration(
                      isDense: true, prefixIcon: Icon(Icons.search), hintText: 'Search saved rules',
                    ),
                    onChanged: (_) => setState(() {}),
                  )),
                  IconButton(tooltip: 'Add rule', icon: const Icon(Icons.add_circle_outline), onPressed: () => _editRule()),
                ]),
              ),
              if (filteredRules.isEmpty)
                const ListTile(dense: true, title: Text('No matching rules')),
              if (filteredRules.isNotEmpty)
                SizedBox(
                  height: 360,
                  child: ListView.builder(
                    itemCount: filteredRules.length,
                    itemBuilder: (context, index) {
                      final rule = filteredRules[index];
                      final host = (rule['host'] ?? '').toString();
                      final enabled = rule['enabled'] != false;
                      final source = rule['source'] == 'probe' ? 'Added automatically by Probe' : 'Manually added';
                      return ListTile(
                        dense: true,
                        leading: Icon(Icons.rule, color: enabled ? kGreen : Colors.white38),
                        title: Text(host, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(source + ' · ' + (enabled ? 'active' : 'disabled')),
                        trailing: Wrap(
                          spacing: 0,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Switch(value: enabled, onChanged: (v) => _toggleRule(host, v)),
                            IconButton(tooltip: 'Edit rule', icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _editRule(oldHost: host)),
                            IconButton(tooltip: 'Remove rule', icon: const Icon(Icons.delete_outline),
                              onPressed: () => _removeRule(host)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

'''
source = source[:start] + panel + source[end:]

# Probe-qualified domains are already promoted into customRules by the native learning pipeline.
old_start = source.find("          ListTile(\n            title: const Text('Rules · active blocking rules'),")
old_end = source.find("          for (final entry in const <(String, String)>[", old_start)
if old_start < 0 or old_end < 0:
    raise SystemExit("Could not locate duplicate inactive learned-rules block")
source = source[:old_start] + source[old_end:]
screen.write_text(source, encoding="utf-8")

tabs = "android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Tabs.kt"
replace_once(tabs,
'''    var lastUsed = System.currentTimeMillis()
    var port: WebExtension.Port? = null''',
'''    var lastUsed = System.currentTimeMillis()
    /** True while a hidden tab opened from the webpage context menu is preloading. */
    var backgroundPreload = false
    var port: WebExtension.Port? = null''',
"Add background preload state")

replace_once(tabs,
'''    fun select(identityId: String, tabId: String) {
        val t = owned(identityId, tabId)''',
'''    /** Open a webpage-menu destination without changing the currently selected tab. */
    fun openBackground(identityId: String, url: String?): TabRecord {
        val identity = ids.open(identityId)
        if (count(identityId) >= maxTabsPerIdentity) throw NativeError("LIMIT", "Too many tabs in this identity")
        val u = if (url.isNullOrBlank()) "" else safeUrl(url, identity)
        val t = TabRecord(UUID.randomUUID().toString(), identityId)
        t.url = u
        t.backgroundPreload = true
        tabs[t.id] = t
        loaded.add(identityId)
        persistSoon(identityId)
        changedList(identityId)
        val session = ensureSession(t)
        // Temporarily activate the hidden session so GeckoView can complete its load.
        // It is deactivated after onPageStop; the foreground tab is never deactivated.
        session.setActive(true)
        return t
    }
    fun select(identityId: String, tabId: String) {
        val t = owned(identityId, tabId)''',
"Add background tab opener")

replace_once(tabs,
'''    fun select(identityId: String, tabId: String) {
        val t = owned(identityId, tabId)
        selected[identityId] = tabId
        t.lastUsed = System.currentTimeMillis()
        for (o in tabs.values) {
            val s = o.session ?: continue
            if (o !== t) { try { s.setActive(false) } catch (e: Exception) { } }
        }
        persistSoon(identityId)
    }''',
'''    fun select(identityId: String, tabId: String) {
        val t = owned(identityId, tabId)
        selected[identityId] = tabId
        t.lastUsed = System.currentTimeMillis()
        // Keep other sessions active while switching tabs. GeckoView suspends media
        // playback when setActive(false) is called, so tab selection must not do that.
        // The app/identity lifecycle still deactivates sessions when the browser leaves
        // the foreground; inactive tabs remain bounded by the per-identity tab limit.
        persistSoon(identityId)
    }''',
"Preserve active media sessions while switching tabs")

replace_once(tabs,
'''            override fun onPageStop(session: GeckoSession, success: Boolean) {
                tab.loading = false
                tab.progress = 100
                changed(tab)''',
'''            override fun onPageStop(session: GeckoSession, success: Boolean) {
                tab.loading = false
                tab.progress = 100
                if (tab.backgroundPreload && selected[tab.identityId] != tab.id) {
                    tab.backgroundPreload = false
                    try { session.setActive(false) } catch (_: Exception) { }
                }
                changed(tab)''',
"Release background preload after page load")

replace_once(tabs,
'''actions.add("Open link in new tab" to { open(identityId, link) })''',
'''actions.add("Open link in new tab" to { openBackground(identityId, link) })''',
"Open context-menu links in background")
replace_once(tabs,
'''actions.add("Open $label in new tab" to { open(identityId, media) })''',
'''actions.add("Open $label in new tab" to { openBackground(identityId, media) })''',
"Open context-menu media in background")

print("Patched Probe/Rules containers, removed duplicate inactive Rules row, and added background-tab preload behavior.")
