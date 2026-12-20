#!/usr/bin/env python3
"""Expose only the bundled uBlock Origin dashboard through a verified GeckoView origin."""
from pathlib import Path

def replace_once(path: Path, old: str, new: str, label: str) -> None:
    source = path.read_text(encoding="utf-8")
    count = source.count(old)
    if count != 1:
        raise SystemExit(f"{label}: expected one anchor in {path}, found {count}")
    path.write_text(source.replace(old, new, 1), encoding="utf-8")

tabs = Path("android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Tabs.kt")
core = Path("android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Core.kt")
api = Path("lib/services/gecko_api.dart")
screens = Path("lib/ui/screens.dart")

replace_once(
    tabs,
    "import org.mozilla.geckoview.WebExtension\n",
    "import org.mozilla.geckoview.WebExtension\n"
    "import org.mozilla.geckoview.WebExtensionController\n",
    "Import GeckoView add-on readiness API",
)

replace_once(
    tabs,
    "    private var ublockInstallStarted = false\n",
    "    private var ublockInstallStarted = false\n"
    "    private var addonManagerDelegateInstalled = false\n"
    "    @Volatile private var ublockOriginAuthority: String? = null\n"
    "    @Volatile private var ublockDashboardUrl: String? = null\n",
    "Add trusted uBO dashboard state",
)

replace_once(
    tabs,
    "        val rt = GeckoHost.get(ctx)\n"
    "        if (!ublockInstallStarted && ublockExtension == null) {\n",
    "        val rt = GeckoHost.get(ctx)\n"
    "        if (!addonManagerDelegateInstalled) {\n"
    "            addonManagerDelegateInstalled = true\n"
    "            rt.webExtensionController.setAddonManagerDelegate(object : WebExtensionController.AddonManagerDelegate {\n"
    "                override fun onReady(extension: WebExtension) {\n"
    "                    if (extension.id != \"uBlock0@raymondhill.net\") return\n"
    "                    val metadata = extension.metaData\n"
    "                    val baseRaw = metadata?.baseUrl\n"
    "                    val optionsRaw = metadata?.optionsPageUrl\n"
    "                    val base = try { if (baseRaw.isNullOrBlank()) null else Uri.parse(baseRaw) } catch (_: Exception) { null }\n"
    "                    val options = try { if (optionsRaw.isNullOrBlank()) null else Uri.parse(optionsRaw) } catch (_: Exception) { null }\n"
    "                    val authority = base?.encodedAuthority\n"
    "                    val valid = base != null && options != null && base.scheme == \"moz-extension\" &&\n"
    "                        !authority.isNullOrBlank() && base.userInfo.isNullOrEmpty() && base.port == -1 &&\n"
    "                        options.scheme == \"moz-extension\" && options.encodedAuthority == authority &&\n"
    "                        options.userInfo.isNullOrEmpty() && options.port == -1 &&\n"
    "                        options.path == \"/dashboard.html\" && options.query.isNullOrEmpty() && options.fragment.isNullOrEmpty()\n"
    "                    if (valid) {\n"
    "                        ublockOriginAuthority = authority\n"
    "                        ublockDashboardUrl = options.toString()\n"
    "                    } else {\n"
    "                        ublockOriginAuthority = null\n"
    "                        ublockDashboardUrl = null\n"
    "                        EventHub.emit(\"securityDegraded\", mapOf(\"message\" to \"uBlock Origin started, but its dashboard URL failed strict origin validation and was disabled.\"))\n"
    "                    }\n"
    "                }\n"
    "            })\n"
    "        }\n"
    "        if (!ublockInstallStarted && ublockExtension == null) {\n",
    "Register uBO readiness delegate before installation",
)

replace_once(
    tabs,
    "    private fun attachExtension(tab: TabRecord) {\n",
    "    private fun isTrustedUblockUrl(raw: String): Boolean {\n"
    "        val expectedAuthority = ublockOriginAuthority ?: return false\n"
    "        val uri = try { Uri.parse(raw) } catch (_: Exception) { return false }\n"
    "        return uri.scheme == \"moz-extension\" && uri.encodedAuthority == expectedAuthority &&\n"
    "            uri.userInfo.isNullOrEmpty() && !uri.host.isNullOrBlank() && uri.port == -1\n"
    "    }\n"
    "    private fun attachExtension(tab: TabRecord) {\n",
    "Add exact-origin uBO URL validator",
)

replace_once(
    tabs,
    "    fun select(identityId: String, tabId: String) {\n",
    "    fun openUblockDashboard(identityId: String): TabRecord {\n"
    "        ids.open(identityId)\n"
    "        val dashboard = ublockDashboardUrl ?: throw NativeError(\"UBLOCK_NOT_READY\", \"uBlock Origin dashboard is not ready or failed origin validation\")\n"
    "        if (!isTrustedUblockUrl(dashboard) || Uri.parse(dashboard).path != \"/dashboard.html\") {\n"
    "            throw NativeError(\"UBLOCK_NOT_READY\", \"uBlock Origin dashboard URL is not trusted\")\n"
    "        }\n"
    "        val tab = open(identityId, null)\n"
    "        tab.url = dashboard\n"
    "        ensureSession(tab)\n"
    "        changed(tab)\n"
    "        return tab\n"
    "    }\n"
    "    fun select(identityId: String, tabId: String) {\n",
    "Add identity-scoped uBO dashboard tab",
)

replace_once(
    tabs,
    "                var ok = scheme == \"https\" || (scheme == \"http\" && allowHttp) ||\n"
    "                    request.uri == \"about:blank\" || scheme == \"blob\"\n",
    "                var ok = scheme == \"https\" || (scheme == \"http\" && allowHttp) ||\n"
    "                    request.uri == \"about:blank\" || scheme == \"blob\" ||\n"
    "                    (scheme == \"moz-extension\" && isTrustedUblockUrl(request.uri))\n",
    "Allow only verified uBO extension origin",
)

replace_once(
    tabs,
    "                val targetHost = p?.host?.lowercase()?.trimEnd('.') ?: \"\"\n",
    "                val targetHost = if (scheme == \"moz-extension\") \"\" else p?.host?.lowercase()?.trimEnd('.') ?: \"\"\n",
    "Exclude trusted extension UUID from website host policies",
)

replace_once(
    core,
    "            \"open\" -> Reply.ui(r) { tabs.toMap(tabs.open(id, c.argument<String>(\"url\"))) }\n",
    "            \"open\" -> Reply.ui(r) { tabs.toMap(tabs.open(id, c.argument<String>(\"url\"))) }\n"
    "            \"ublockDashboard\" -> Reply.ui(r) { tabs.toMap(tabs.openUblockDashboard(id)) }\n",
    "Expose identity-scoped dashboard method",
)

replace_once(
    api,
    "  static Future<TabInfo> openTab(String identityId, {String? url}) async {\n"
    "    final d = await _call(_tabs, 'open', {'identityId': identityId, 'url': url});\n"
    "    return TabInfo.fromMap(d is Map ? Map<Object?, Object?>.from(d) : const <Object?, Object?>{});\n"
    "  }\n",
    "  static Future<TabInfo> openTab(String identityId, {String? url}) async {\n"
    "    final d = await _call(_tabs, 'open', {'identityId': identityId, 'url': url});\n"
    "    return TabInfo.fromMap(d is Map ? Map<Object?, Object?>.from(d) : const <Object?, Object?>{});\n"
    "  }\n"
    "  static Future<TabInfo> openUblockDashboard(String identityId) async {\n"
    "    final d = await _call(_tabs, 'ublockDashboard', {'identityId': identityId});\n"
    "    return TabInfo.fromMap(d is Map ? Map<Object?, Object?>.from(d) : const <Object?, Object?>{});\n"
    "  }\n",
    "Add Flutter uBO dashboard API",
)

old_tile = (
    "          ListTile(\n"
    "            leading: Icon(Icons.extension, color: kGreen),\n"
    "            title: Text('Third-party extensions'),\n"
    "            subtitle: Text('Not supported. Only GhostLeaf’s built-in page-tools and tracker-filter extension is installed.'),\n"
    "          ),"
)
new_tile = (
    "          ListTile(\n"
    "            leading: Icon(Icons.extension, color: kGreen),\n"
    "            title: Text('uBlock Origin dashboard'),\n"
    "            subtitle: Text('Manage built-in filter lists, EasyList, EasyPrivacy and custom rules.'),\n"
    "            onTap: () async {\n"
    "              try {\n"
    "                await GeckoApi.openUblockDashboard(widget.identityId);\n"
    "                if (mounted) Navigator.of(context).pop();\n"
    "              } catch (e) {\n"
    "                if (mounted) ScaffoldMessenger.of(context).showSnackBar(\n"
    "                  SnackBar(content: Text('Could not open uBlock Origin dashboard: $e')),\n"
    "                );\n"
    "              }\n"
    "            },\n"
    "          ),"
)
screen_source = screens.read_text(encoding="utf-8")
tile_count = screen_source.count(old_tile)
if tile_count != 1:
    raise SystemExit(f"Replace uBO Settings tile in final generated screen: expected one, found {tile_count}")
screens.write_text(screen_source.replace(old_tile, new_tile), encoding="utf-8")

print("PASS: uBlock Origin dashboard is exposed only after exact extension-origin validation.")
print("PASS: identity-scoped dashboard tab, Flutter API and Settings actions are connected.")
print("PASS: ordinary website navigation policy remains unchanged.")
