#!/usr/bin/env python3
"""Add privacy-safe request-pattern evidence to Probe without storing full URLs or query values."""
from pathlib import Path

def replace_once(path, old, new, label):
    p = Path(path)
    s = p.read_text(encoding="utf-8")
    count = s.count(old)
    if count != 1:
        raise SystemExit(f"{label}: expected one anchor in {path}, found {count}")
    p.write_text(s.replace(old, new, 1), encoding="utf-8")

background = "android/app/src/main/assets/ghostleaf/background.js"
replace_once(background,
'''function observeThirdParty(details) {
  if (!Number.isInteger(details.tabId) || details.tabId < 0 || !discoveryResourceTypes.has(details.type)) return;
  const targetHost = discoveryHost(details.url);
  const originHost = discoveryHost(details.documentUrl || details.originUrl || '');
  if (!targetHost || !originHost || discoverySiteKey(targetHost) === discoverySiteKey(originHost)) return;
  const key = details.tabId + '|' + originHost + '|' + targetHost;
  const now = Date.now();
  if (discoveryLastSent.has(key) && now - discoveryLastSent.get(key) < 600000) return;
  discoveryLastSent.set(key, now);
  if (discoveryLastSent.size > 4000) {
    for (const [k, t] of discoveryLastSent) if (now - t > 600000) discoveryLastSent.delete(k);
    if (discoveryLastSent.size > 4000) discoveryLastSent.clear();
  }
  try {
    const sent = browser.tabs.sendMessage(details.tabId, { cmd: 'ghostleaf-discovery', targetHost, originHost, type: details.type });
    if (sent && typeof sent.catch === 'function') sent.catch(() => {});
  } catch (_) { /* the page bridge may not be ready yet */ }
}''',
'''function discoveryEvidence(details) {
  let pathPattern = '/';
  let queryKeys = [];
  try {
    const url = new URL(details.url);
    const segments = url.pathname.split('/').filter(Boolean).slice(0, 6);
    pathPattern = '/' + segments.map((segment) => {
      if (/^[0-9]+$/.test(segment) || /^[a-f0-9]{16,}$/i.test(segment) ||
          /^[0-9a-f]{8}-[0-9a-f-]{27,}$/i.test(segment) || segment.length > 32) return ':value';
      return segment.replace(/[^a-zA-Z0-9_-]/g, '_').slice(0, 24);
    }).join('/');
    if (pathPattern.length > 120) pathPattern = pathPattern.slice(0, 120);
    queryKeys = Array.from(new Set(Array.from(url.searchParams.keys())
      .map((key) => key.toLowerCase().replace(/[^a-z0-9_-]/g, '').slice(0, 32))
      .filter(Boolean))).sort().slice(0, 24);
  } catch (_) { /* retain the safe empty pattern */ }
  return { pathPattern, queryKeys };
}
function observeThirdParty(details) {
  if (!Number.isInteger(details.tabId) || details.tabId < 0 || !discoveryResourceTypes.has(details.type)) return;
  const targetHost = discoveryHost(details.url);
  const originHost = discoveryHost(details.documentUrl || details.originUrl || '');
  if (!targetHost || !originHost || discoverySiteKey(targetHost) === discoverySiteKey(originHost)) return;
  const evidence = discoveryEvidence(details);
  const key = details.tabId + '|' + originHost + '|' + targetHost + '|' + details.type + '|' + evidence.pathPattern + '|' + evidence.queryKeys.join(',');
  const now = Date.now();
  if (discoveryLastSent.has(key) && now - discoveryLastSent.get(key) < 600000) return;
  discoveryLastSent.set(key, now);
  if (discoveryLastSent.size > 4000) {
    for (const [k, t] of discoveryLastSent) if (now - t > 600000) discoveryLastSent.delete(k);
    if (discoveryLastSent.size > 4000) discoveryLastSent.clear();
  }
  try {
    const sent = browser.tabs.sendMessage(details.tabId, {
      cmd: 'ghostleaf-discovery', targetHost, originHost, type: details.type,
      pathPattern: evidence.pathPattern, queryKeys: evidence.queryKeys
    });
    if (sent && typeof sent.catch === 'function') sent.catch(() => {});
  } catch (_) { /* the page bridge may not be ready yet */ }
}''',
"Capture safe request path and query-key evidence")

content = "android/app/src/main/assets/ghostleaf/content.js"
replace_once(content,
'''try { port.postMessage({ cmd: 'learnedRequest', targetHost: String(m.targetHost || ''), originHost: String(m.originHost || ''), type: String(m.type || 'other') }); }''',
'''try { port.postMessage({
        cmd: 'learnedRequest',
        targetHost: String(m.targetHost || ''),
        originHost: String(m.originHost || ''),
        type: String(m.type || 'other'),
        pathPattern: String(m.pathPattern || '/').slice(0, 120),
        queryKeys: Array.isArray(m.queryKeys) ? m.queryKeys.slice(0, 24) : []
      }); }''',
"Forward request evidence to native storage")

tabs = "android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Tabs.kt"
replace_once(tabs,
'''recordLearnedRequest(tab, m.optString("targetHost"), m.optString("originHost"), m.optString("type"))''',
'''recordLearnedRequest(
                tab, m.optString("targetHost"), m.optString("originHost"), m.optString("type"),
                m.optString("pathPattern", "/"), m.optJSONArray("queryKeys") ?: JSONArray()
            )''',
"Pass request evidence into Probe storage")

replace_once(tabs,
'''            "googleapis.com", "gstatic.com", "googleusercontent.com", "cloudflare.com", "cloudfront.net",''',
'''            "googleapis.com", "gstatic.com", "googleusercontent.com", "googlevideo.com", "ytimg.com",
            "cloudflare.com", "cloudfront.net",''',
"Protect shared YouTube media infrastructure from automatic learning")

replace_once(tabs,
'''private fun recordLearnedRequest(tab: TabRecord, targetRaw: String, originRaw: String, typeRaw: String) {''',
'''private fun recordLearnedRequest(
        tab: TabRecord, targetRaw: String, originRaw: String, typeRaw: String,
        pathPatternRaw: String, queryKeysRaw: JSONArray
    ) {''',
"Extend Probe evidence recorder signature")

replace_once(tabs,
'''            val signal = Regex("""(^|[.-])(track|tracking|pixel|analytics|metric|metrics|ads|adserver|adservice|beacon|collect|telemetry|conversion|remarket|retarget)([.-]|$)""").containsMatchIn(target)''',
'''            val pathPatterns = entry.optJSONArray("pathPatterns") ?: JSONArray()
            val pathPattern = pathPatternRaw.trim().take(120).ifBlank { "/" }
            if ((0 until pathPatterns.length()).none { pathPatterns.optString(it) == pathPattern } && pathPatterns.length() < 12) {
                pathPatterns.put(pathPattern)
            }
            val queryKeys = entry.optJSONArray("queryKeys") ?: JSONArray()
            for (i in 0 until queryKeysRaw.length()) {
                val key = queryKeysRaw.optString(i).lowercase().filter { it.isLetterOrDigit() || it == '_' || it == '-' }.take(32)
                if (key.isNotBlank() && (0 until queryKeys.length()).none { queryKeys.optString(it) == key } && queryKeys.length() < 24) {
                    queryKeys.put(key)
                }
            }
            val requestCount = (entry.optInt("requestCount", 0) + 1).coerceAtMost(100000)
            val signal = Regex("""(^|[.-])(track|tracking|pixel|analytics|metric|metrics|ads|adserver|adservice|beacon|collect|telemetry|conversion|remarket|retarget)([.-]|$)""").containsMatchIn(target)''',
"Store bounded path and query-key evidence")

replace_once(tabs,
'''            entry.put("origins", origins).put("types", types).put("lastSeen", System.currentTimeMillis())
                .put("active", wasActive || qualifies)''',
'''            entry.put("origins", origins).put("types", types)
                .put("pathPatterns", pathPatterns).put("queryKeys", queryKeys)
                .put("requestCount", requestCount).put("lastSeen", System.currentTimeMillis())
                .put("active", wasActive || qualifies)''',
"Persist request evidence aggregates")

replace_once(tabs,
'''                        .put("types", types)
                        .put("active", entry.optBoolean("active", false))''',
'''                        .put("types", types)
                        .put("pathPatterns", entry.optJSONArray("pathPatterns") ?: JSONArray())
                        .put("queryKeys", entry.optJSONArray("queryKeys") ?: JSONArray())
                        .put("requestCount", entry.optInt("requestCount", 0))
                        .put("active", entry.optBoolean("active", false))''',
"Expose request evidence to Probe UI")

screen = "lib/ui/screens.dart"
replace_once(screen,
'''                        final evidence = (row['originCount'] ?? 0).toString() + ' distinct site(s) · ' + typeText;''',
'''                        final paths = row['pathPatterns'] is List ? (row['pathPatterns'] as List).take(3).join(', ') : '';
                        final keys = row['queryKeys'] is List ? (row['queryKeys'] as List).take(12).join(', ') : '';
                        final requests = row['requestCount'] ?? 0;
                        final evidence = (row['originCount'] ?? 0).toString() + ' distinct site(s) · ' +
                            typeText + ' · ' + requests.toString() + ' request(s)' +
                            (paths.isEmpty ? '' : '\\nPaths: ' + paths) +
                            (keys.isEmpty ? '' : '\\nQuery keys (values never stored): ' + keys);''',
"Show request-pattern evidence in Probe")

print("PASS: Probe now records bounded request patterns, query-key names and counts without storing full URLs or query values.")
print("PASS: googlevideo.com and ytimg.com are excluded from automatic Probe promotion.")
