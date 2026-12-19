#!/usr/bin/env python3
"""Add a persistent master switch for Probe collection and GhostLeaf custom Rules."""
from pathlib import Path

def once(path, old, new, label):
    p = Path(path)
    s = p.read_text(encoding="utf-8")
    n = s.count(old)
    if n != 1:
        raise SystemExit(f"{label}: expected one anchor in {path}, found {n}")
    p.write_text(s.replace(old, new, 1), encoding="utf-8")

# Flutter preference: default ON to preserve existing behaviour.
once("lib/services/settings_store.dart",
"""  bool get autoLearnTrackers => _p.getBool('autoLearnTrackers') ?? true;
  Future<void> setAutoLearnTrackers(bool v) => _set('autoLearnTrackers', v);""",
"""  bool get probeRulesEnabled => _p.getBool('probeRulesEnabled') ?? true;
  Future<void> setProbeRulesEnabled(bool v) => _set('probeRulesEnabled', v);
  bool get autoLearnTrackers => _p.getBool('autoLearnTrackers') ?? true;
  Future<void> setAutoLearnTrackers(bool v) => _set('autoLearnTrackers', v);""",
"Add Probe/Rules master preference")

# Native request collection and configuration share the same persisted preference.
once("android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Tabs.kt",
"""        if (!appPrefs.getBoolean("flutter.autoLearnTrackers", true)) return""",
"""        if (!appPrefs.getBoolean("flutter.probeRulesEnabled", true)) return
        if (!appPrefs.getBoolean("flutter.autoLearnTrackers", true)) return""",
"Pause Probe collection when master switch is off")
once("android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Tabs.kt",
"""        val config = try { JSONObject(raw ?: "{}") } catch (_: Exception) { JSONObject() }
        if (!config.has("customRules")) {""",
"""        val config = try { JSONObject(raw ?: "{}") } catch (_: Exception) { JSONObject() }
        config.put("probeRulesEnabled", prefs.getBoolean("flutter.probeRulesEnabled", true))
        if (!config.has("customRules")) {""",
"Send master state to extension")

# Extension: preserve stored rules, but don't apply them while disabled.
once("android/app/src/main/assets/ghostleaf/background.js",
"""    customRules: Array.isArray(cfg.customRules) ? cfg.customRules""",
"""    probeRulesEnabled: cfg.probeRulesEnabled !== false,
    customRules: Array.isArray(cfg.customRules) ? cfg.customRules""",
"Parse master state in extension")
once("android/app/src/main/assets/ghostleaf/background.js",
"""    if (cfg.customRules.some((rule) => rule.enabled && hostMatches(host, rule.host))) return true;""",
"""    if (cfg.probeRulesEnabled && cfg.customRules.some((rule) => rule.enabled && hostMatches(host, rule.host))) return true;""",
"Disable custom-rule application when master switch is off")

# Visible switch in the Probe/Rules panel. Stored evidence and rules remain untouched.
once("lib/ui/screens.dart",
"""    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            initiallyExpanded: false,
            leading: const Icon(Icons.radar),""",
"""    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: SwitchListTile(
            secondary: const Icon(Icons.shield_outlined),
            title: const Text('Probe & Rules'),
            subtitle: Text(widget.settings.probeRulesEnabled
                ? 'ON · collecting evidence and applying saved custom rules'
                : 'OFF · collection and custom-rule blocking paused; saved data kept'),
            value: widget.settings.probeRulesEnabled,
            onChanged: (enabled) async {
              await widget.settings.setProbeRulesEnabled(enabled);
              await GeckoApi.refreshFilterConfig(widget.identityId);
              if (mounted) setState(() {});
            },
          ),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            initiallyExpanded: false,
            leading: const Icon(Icons.radar),""",
"Add visible master switch")

print("PASS: Probe/Rules master switch patch applied.")
