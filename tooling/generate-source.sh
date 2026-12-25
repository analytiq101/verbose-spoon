#!/usr/bin/env bash
set -euo pipefail
mkdir -p "$(dirname analysis_options.yaml)"
cat > analysis_options.yaml <<'GHOSTLEAF_EOF'
include: package:flutter_lints/flutter.yaml
analyzer:
  language:
    strict-casts: true
    strict-raw-types: true
linter:
  rules:
    - avoid_print
    - prefer_const_constructors
    - unawaited_futures
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/AndroidManifest.xml)"
cat > android/app/src/main/AndroidManifest.xml <<'GHOSTLEAF_EOF'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- The only permissions GhostLeaf asks for. No storage, location, camera, microphone or contacts. -->
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.USE_BIOMETRIC" />
    <uses-permission android:name="android.permission.HIDE_OVERLAY_WINDOWS" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <application
        android:label="GhostLeaf"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher"
        android:allowBackup="false"
        android:dataExtractionRules="@xml/data_extraction_rules"
        android:networkSecurityConfig="@xml/network_security_config"
        android:usesCleartextTraffic="false"
        android:enableOnBackInvokedCallback="true">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:taskAffinity=""
            android:excludeFromRecents="false"
            android:theme="@style/LaunchTheme"
            android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
            android:hardwareAccelerated="true"
            android:windowSoftInputMode="adjustResize">
            <meta-data android:name="io.flutter.embedding.android.NormalTheme"
                       android:resource="@style/NormalTheme" />
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
        <activity
            android:name=".PictureInPictureActivity"
            android:exported="false"
            android:launchMode="singleTask"
            android:taskAffinity=".pip"
            android:excludeFromRecents="true"
            android:supportsPictureInPicture="true"
            android:resizeableActivity="true"
            android:configChanges="screenSize|smallestScreenSize|screenLayout|orientation"
            android:theme="@style/NormalTheme" />
        <receiver
            android:name=".ShareChooserReceiver"
            android:enabled="true"
            android:exported="false" />
        <service
            android:name=".MediaPlaybackService"
            android:enabled="true"
            android:exported="false"
            android:foregroundServiceType="mediaPlayback" />
        <meta-data android:name="flutterEmbedding" android:value="2" />
    </application>
    <queries>
        <intent>
            <action android:name="android.intent.action.PROCESS_TEXT" />
            <data android:mimeType="text/plain" />
        </intent>
    </queries>
</manifest>
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/assets/ghostleaf/content.js)"
cat > android/app/src/main/assets/ghostleaf/content.js <<'GHOSTLEAF_EOF'
(function () {
  'use strict';
  var port = null;
  var styleEl = null;
  var CSS = [
    '#onetrust-banner-sdk', '#onetrust-consent-sdk', '#CybotCookiebotDialog', '#cookie-banner', '#cookie-notice',
    '#cookieConsent', '#cookie-consent', '#gdpr-banner', '#gdpr-consent', '#usercentrics-root', '#sp_message_container_',
    '.cookie-banner', '.cookie-notice', '.cookie-consent', '.cookiebanner', '.cc-window', '.cc-banner',
    '.fc-consent-root', '.truste_overlay', '.qc-cmp2-container', '.osano-cm-window', '.termly-styles-root',
    '[id^="sp_message_container"]', '[class*="cookie-banner"]', '[class*="cookieBanner"]', '[class*="consent-banner"]',
    '[aria-label="cookieconsent"]', 'ins.adsbygoogle', '[id^="google_ads_iframe"]', '.ad-slot', '.ad-container',
    '[data-ad-slot]', '[class*="advert-"]'
  ].join(',') + '{display:none !important;}';
  function setCosmetic(on) {
    try {
      if (on && !styleEl) {
        styleEl = document.createElement('style');
        styleEl.textContent = CSS;
        (document.head || document.documentElement).appendChild(styleEl);
      } else if (!on && styleEl) {
        styleEl.remove();
        styleEl = null;
      }
    } catch (e) { /* page without a document element yet */ }
  }
  var accessibilityStyle = null;
  function setAccessibility(m) {
    try {
      if (accessibilityStyle) { accessibilityStyle.remove(); accessibilityStyle = null; }
      var scale = Math.max(100, Math.min(200, Number(m.textScale) || 100));
      var textColors = ['', '#ffffff', '#000000', '#ffff00', '#bfefff'];
      var backgrounds = ['', '#000000', '#ffffff', '#252525', '#fff4d6'];
      var color = textColors[Math.max(0, Math.min(4, Number(m.textColor) || 0))];
      var bg = backgrounds[Math.max(0, Math.min(4, Number(m.backgroundColor) || 0))];
      var high = m.highContrast === true;
      if (scale === 100 && !color && !bg && !high) return;
      var factor = scale / 100;
      var textTargets = 'body :is(p,li,td,th,blockquote,figcaption,h1,h2,h3,h4,h5,h6,dd,dt)';
      var css = 'html{font-size:' + scale + '% !important;}';
      css += textTargets + '{font-size:calc(1em * ' + factor + ') !important;';
      css += '}';
      if (color) css += 'body,body *{color:' + color + ' !important;}';
      if (bg) css += 'html,body{background-color:' + bg + ' !important;}';
      if (high) css += textTargets + '{text-shadow:none !important;} a{text-decoration:underline !important;}';
      accessibilityStyle = document.createElement('style');
      accessibilityStyle.setAttribute('data-ghostleaf-accessibility','true');
      accessibilityStyle.textContent = css;
      (document.head || document.documentElement).appendChild(accessibilityStyle);
    } catch (e) { /* some pages restrict styling */ }
  }
  // Ignore refresh gestures that begin inside a nested page scroller (for example,
  // a YouTube description panel). The native pull-to-refresh handler receives
  // this state over the existing, per-tab native messaging port.
  function nestedScrollerAt(target, event) {
    function canScroll(el) {
      if (!el || el.nodeType !== 1 || el === document.body || el === document.documentElement) return false;
      try {
        var style = window.getComputedStyle(el);
        var overflowY = style && style.overflowY;
        return (overflowY === 'auto' || overflowY === 'scroll' || overflowY === 'overlay') &&
          el.scrollHeight > el.clientHeight + 2;
      } catch (e) { return false; }
    }
    // composedPath also sees scroll containers inside open or closed shadow trees.
    try {
      if (event && typeof event.composedPath === 'function') {
        var path = event.composedPath();
        for (var i = 0; i < path.length; i++) {
          if (canScroll(path[i])) return true;
        }
      }
    } catch (e) { /* use the ordinary ancestor walk below */ }
    var el = target && target.nodeType === 1 ? target : (target && target.parentElement);
    while (el && el !== document.body && el !== document.documentElement) {
      if (canScroll(el)) return true;
      // parentElement stops at a shadow root; continue from its host when present.
      el = el.parentElement || (el.getRootNode && el.getRootNode().host) || null;
    }
    return false;
  }
  function sendNestedTouch(active) {
    try {
      if (port) port.postMessage({ cmd: 'nestedTouch', active: active === true });
    } catch (e) { /* extension may be reconnecting */ }
  }
  document.addEventListener('touchstart', function (event) {
    var target = event.target;
    if (event.changedTouches && event.changedTouches.length) {
      var touch = event.changedTouches[0];
      var hit = document.elementFromPoint(touch.clientX, touch.clientY);
      if (hit) target = hit;
    }
    sendNestedTouch(nestedScrollerAt(target, event));
  }, { capture: true, passive: true });
  document.addEventListener('touchend', function () { sendNestedTouch(false); }, { capture: true, passive: true });
  document.addEventListener('touchcancel', function () { sendNestedTouch(false); }, { capture: true, passive: true });
  // Clear the native gesture guard if navigation or backgrounding interrupts a touch.
  document.addEventListener('visibilitychange', function () {
    if (document.visibilityState !== 'visible') sendNestedTouch(false);
  }, { capture: true, passive: true });
  window.addEventListener('pagehide', function () { sendNestedTouch(false); }, { capture: true, passive: true });
  window.addEventListener('blur', function () { sendNestedTouch(false); }, { capture: true, passive: true });
  setCosmetic(true);
  function reader() {
    var out = [];
    var root = document.querySelector('article, main, [role=main]') || document.body;
    if (!root) { return { title: document.title, blocks: out }; }
    var els = root.querySelectorAll('h1,h2,h3,p,li,pre,blockquote');
    for (var k = 0; k < els.length && out.length < 600; k++) {
      var el = els[k];
      if (el.closest('nav,aside,footer,form,[role=navigation],[aria-hidden=true]')) { continue; }
      var t = (el.textContent || '').replace(/\s+/g, ' ').trim();
      if (el.tagName === 'PRE') { t = (el.textContent || '').trim(); }
      if (!t || (el.tagName === 'LI' && t.length < 25)) { continue; }
      out.push({ t: el.tagName, x: t.slice(0, 6000) });
    }
    return { title: document.title, blocks: out };
  }
  function report() {
    var hosts = {};
    try {
      var rs = performance.getEntriesByType('resource');
      for (var k = 0; k < rs.length && k < 1500; k++) {
        try { hosts[new URL(rs[k].name).hostname] = 1; } catch (e) { /* skip */ }
      }
    } catch (e) { /* no timing API */ }
    var cookies = 0;
    try { cookies = document.cookie ? document.cookie.split(';').length : 0; } catch (e) { /* sandboxed */ }
    return { host: location.hostname, hosts: Object.keys(hosts), cookies: cookies };
  }
  try {
    port = browser.runtime.connectNative('ghostleaf');
    port.onMessage.addListener(function (m) {
      if (!m || typeof m !== 'object') { return; }
      if (m.cmd === 'cfg') {
        setCosmetic(m.cosmetic !== false);
        try { browser.runtime.sendMessage({ cmd: 'ghostleaf-tab-config', config: m.filter || {} }); } catch (e) { /* background config bridge unavailable */ }
        return;
      }
      if (m.cmd === 'accessibility') { setAccessibility(m); return; }
      var res = null;
      if (m.cmd === 'reader') { res = reader(); }
      else if (m.cmd === 'report') { res = report(); }
      else if (m.cmd === 'findPage') {
        var found = false;
        try {
          if (!m.query) {
            var selection = window.getSelection();
            if (selection) { selection.removeAllRanges(); }
            found = true;
          } else {
            found = window.find(String(m.query), false, m.backward === true, true, false, false, false);
          }
        } catch (e) { found = false; }
        res = { found: found };
      }
      if (res) { res.rid = m.rid; port.postMessage(res); }
    });
    browser.runtime.onMessage.addListener(function (m) {
      if (!m || m.cmd !== 'ghostleaf-discovery' || !port) return;
      try { port.postMessage({ cmd: 'learnedRequest', targetHost: String(m.targetHost || ''), originHost: String(m.originHost || ''), type: String(m.type || 'other') }); }
      catch (e) { port = null; }
    });
  } catch (e) { /* no native port: cosmetic CSS still applies */ }
})();
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/assets/ghostleaf/manifest.json)"
cat > android/app/src/main/assets/ghostleaf/manifest.json <<'GHOSTLEAF_EOF'
{
  "manifest_version": 2,
  "name": "GhostLeaf page tools",
  "version": "2.0",
  "description": "Built-in privacy and page tools. No third-party add-ons or remote code.",
  "browser_specific_settings": { "gecko": { "id": "ghostleaf@ghostleaf.app" } },
  "permissions": ["nativeMessaging", "nativeMessagingFromContent", "geckoViewAddons", "webRequest", "webRequestBlocking", "dns", "<all_urls>"],
  "background": {"scripts": ["blocked_hosts.js", "background.js"]},
  "content_scripts": [
    {
      "matches": ["http://*/*", "https://*/*"],
      "js": ["content.js"],
      "run_at": "document_start",
      "all_frames": false
    }
  ]
}
GHOSTLEAF_EOF
cat > android/app/src/main/assets/ghostleaf/background.js <<'GHOSTLEAF_EOF'
'use strict';
const ruleCategories = GHOSTLEAF_RULES_BY_CATEGORY || {};
const categoryNames = ['advertising', 'analytics', 'social', 'attribution', 'adult_content'];
const tabConfigs = new Map();
function normalizeHost(value) {
  const host = String(value || '').trim().toLowerCase().replace(/\.$/, '');
  if (host.length > 253 || !/^(?=.{1,253}$)(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)(?:\.(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?))+$/.test(host)) return '';
  return host;
}
function normalizeTabConfig(input) {
  const cfg = input && typeof input === 'object' ? input : {};
  const categories = cfg.categories && typeof cfg.categories === 'object' ? cfg.categories : {};
  return {
    categories: Object.fromEntries(categoryNames.map((key) => [key, categories[key] !== false])),
    allow: Array.isArray(cfg.allow) ? cfg.allow.map(normalizeHost).filter(Boolean) : [],
    block: Array.isArray(cfg.block) ? cfg.block.map(normalizeHost).filter(Boolean) : [],
    learned: Array.isArray(cfg.learned) ? cfg.learned.map(normalizeHost).filter(Boolean) : [],
    customRules: Array.isArray(cfg.customRules) ? cfg.customRules
      .filter((rule) => rule && typeof rule === 'object' && normalizeHost(rule.host))
      .map((rule) => ({ host: normalizeHost(rule.host), enabled: rule.enabled !== false })) : []
  };
}
browser.runtime.onMessage.addListener((message, sender) => {
  if (!message || message.cmd !== 'ghostleaf-tab-config' || !sender || !sender.tab ||
      !Number.isInteger(sender.tab.id)) return undefined;
  tabConfigs.set(sender.tab.id, normalizeTabConfig(message.config));
  return Promise.resolve({ ok: true });
});
if (browser.tabs && browser.tabs.onRemoved) {
  browser.tabs.onRemoved.addListener((tabId) => tabConfigs.delete(tabId));
}
function hostMatches(host, domain) {
  return host === domain || host.endsWith('.' + domain);
}
function isBlockedRequest(rawUrl, tabId) {
  try {
    const host = new URL(rawUrl).hostname.toLowerCase().replace(/\.$/, '');
    const cfg = tabConfigs.get(tabId) || normalizeTabConfig(null);
    if (cfg.block.some((domain) => hostMatches(host, domain))) return true;
    if (cfg.allow.some((domain) => hostMatches(host, domain))) return false;
    if (cfg.customRules.some((rule) => rule.enabled && hostMatches(host, rule.host))) return true;
    const labels = host.split('.');
    for (let k = 0; k < labels.length - 1; k++) {
      const ruleHost = labels.slice(k).join('.');
      for (const category of categoryNames) {
        if (cfg.categories[category] && (ruleCategories[category] || []).some((entry) => entry === ruleHost)) return true;
      }
    }
  } catch (_) { return false; }
  return false;
}
function isPrivateIpv4(octets) {
  if (!octets || octets.length !== 4) return false;
  const a = octets[0], b = octets[1], c = octets[2];
  return a === 0 || a === 10 || a === 127 || a >= 224 ||
    (a === 100 && b >= 64 && b <= 127) ||
    (a === 169 && b === 254) ||
    (a === 172 && b >= 16 && b <= 31) ||
    (a === 192 && b === 0) ||
    (a === 192 && b === 88 && c === 99) ||
    (a === 192 && b === 168) ||
    (a === 198 && (b === 18 || b === 19)) ||
    (a === 198 && b === 51 && c === 100) ||
    (a === 203 && b === 0 && c === 113);
}
function parseIpv4(host) {
  const m = host.match(/^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$/);
  if (!m) return null;
  const values = m.slice(1).map(Number);
  return values.every((v) => Number.isInteger(v) && v >= 0 && v <= 255) ? values : null;
}
function parseIpv6(host) {
  let value = host.toLowerCase();
  if (!value || value.indexOf('%') !== -1) return null;
  if (value.indexOf('.') !== -1) {
    const colon = value.lastIndexOf(':');
    if (colon < 0) return null;
    const v4 = parseIpv4(value.slice(colon + 1));
    if (!v4) return null;
    const high = ((v4[0] << 8) | v4[1]).toString(16);
    const low = ((v4[2] << 8) | v4[3]).toString(16);
    value = value.slice(0, colon + 1) + high + ':' + low;
  }
  if ((value.match(/::/g) || []).length > 1) return null;
  let groups;
  if (value.indexOf('::') !== -1) {
    const halves = value.split('::');
    const left = halves[0] ? halves[0].split(':') : [];
    const right = halves[1] ? halves[1].split(':') : [];
    const zeros = 8 - left.length - right.length;
    if (zeros < 1) return null;
    groups = left.concat(new Array(zeros).fill('0'), right);
  } else {
    groups = value.split(':');
    if (groups.length !== 8) return null;
  }
  if (groups.length !== 8 || groups.some((g) => !/^[0-9a-f]{1,4}$/.test(g))) return null;
  return groups.map((g) => parseInt(g, 16));
}
function ipv4FromGroups(groups) {
  return [groups[6] >>> 8, groups[6] & 255, groups[7] >>> 8, groups[7] & 255];
}
async function isLocalRequestAsync(rawUrl) {
  try {
    const u = new URL(rawUrl);
    if (isLocalRequest(rawUrl)) return true;
    if (!['http:', 'https:', 'ws:', 'wss:'].includes(u.protocol)) return false;
    const rawHost = u.hostname.toLowerCase().replaceAll('[', '').replaceAll(']', '');
    const host = rawHost.endsWith('.') ? rawHost.slice(0, -1) : rawHost;
    if (!host || host.indexOf(':') !== -1 || parseIpv4(host)) return isLocalRequest(rawUrl);
    if (!normalizeHost(host)) return true;
    if (!browser.dns || typeof browser.dns.resolve !== 'function') return true;
    let record;
    try {
      record = await browser.dns.resolve(host);
    } catch (error) {
      const reason = String([
        error && error.message,
        error && error.name,
        error && error.code,
        error
      ].filter(Boolean).join(' '));
      // Gecko documents this error when DNS is intentionally delegated to a remote SOCKS proxy.
      // Tor mode has SOCKS remote DNS enabled and direct fallback disabled.
      if (reason.indexOf('NS_ERROR_UNKNOWN_PROXY_HOST') !== -1) return false;
      return true;
    }
    if (!record || !Array.isArray(record.addresses) || record.addresses.length === 0) return true;
    return record.addresses.some((address) => {
      const value = String(address || '').trim();
      if (!value) return true;
      const addressUrl = value.indexOf(':') !== -1 ? 'https://[' + value + ']/' : 'https://' + value + '/';
      return isLocalRequest(addressUrl);
    });
  } catch (_) {
    return true;
  }
}
function isLocalRequest(rawUrl) {
  try {
    const h = new URL(rawUrl).hostname.toLowerCase().replace(/\.$/, '');
    if (h === 'localhost' || /\.(localhost|local|localdomain|lan|internal|intranet|home\.arpa)$/.test(h)) return true;
    const v4 = parseIpv4(h);
    if (v4) return isPrivateIpv4(v4);
    if (h.indexOf(':') === -1) return false;
    const ip = parseIpv6(h.replace(/^\[|\]$/g, ''));
    if (!ip) return true; // Fail closed for malformed IPv6 literals.
    if (ip.slice(0, 5).every((v) => v === 0) && ip[5] === 0xffff) {
      return isPrivateIpv4(ipv4FromGroups(ip));
    }
    const nat64WellKnown = ip[0] === 0x0064 && ip[1] === 0xff9b && ip.slice(2, 6).every((v) => v === 0);
    const nat64LocalUse = ip[0] === 0x0064 && ip[1] === 0xff9b && ip[2] === 0x0001;
    if (nat64LocalUse) return true;
    if (nat64WellKnown) return isPrivateIpv4(ipv4FromGroups(ip));
    if (ip.every((v) => v === 0) || (ip.slice(0, 7).every((v) => v === 0) && ip[7] === 1)) return true;
    if (ip.slice(0, 6).every((v) => v === 0)) return true; // deprecated IPv4-compatible ::/96
    if (ip[0] === 0x2002) return true; // 6to4 transition addresses
    if (ip[0] === 0x2001 && ip[1] === 0) return true; // Teredo transition addresses
    if (ip[0] === 0x2001 && ip[1] === 0x0db8) return true; // Documentation-only IPv6
    if ((ip[0] & 0xfe00) === 0xfc00) return true; // fc00::/7
    if ((ip[0] & 0xffc0) === 0xfe80) return true; // fe80::/10
    if ((ip[0] & 0xffc0) === 0xfec0) return true; // deprecated site-local fec0::/10
    if ((ip[0] & 0xff00) === 0xff00) return true; // ff00::/8 multicast
    return false;
  } catch (_) { return true; }
}
const discoveryLastSent = new Map();
const discoveryResourceTypes = new Set(['script', 'xmlhttprequest', 'beacon', 'ping']);
const compoundPublicSuffixes = new Set(['co.uk', 'org.uk', 'ac.uk', 'gov.uk', 'com.au', 'net.au', 'org.au', 'co.in', 'firm.in', 'net.in', 'org.in', 'gen.in', 'ind.in', 'ac.in', 'edu.in', 'gov.in', 'res.in', 'co.nz', 'com.br', 'com.cn', 'com.sg', 'com.my', 'co.jp', 'co.kr']);
function discoveryHost(rawUrl) {
  try {
    const u = new URL(rawUrl);
    if (u.protocol !== 'https:' && u.protocol !== 'http:') return '';
    const h = u.hostname.toLowerCase().replace(/^\[|\]$/g, '').replace(/\.$/, '');
    if (!h || h.includes(':') || /^\d{1,3}(?:\.\d{1,3}){3}$/.test(h) || !normalizeHost(h)) return '';
    return h;
  } catch (_) { return ''; }
}
function discoverySiteKey(host) {
  const labels = host.split('.');
  if (labels.length < 2) return host;
  const lastTwo = labels.slice(-2).join('.');
  return compoundPublicSuffixes.has(lastTwo) && labels.length >= 3 ? labels.slice(-3).join('.') : lastTwo;
}
function observeThirdParty(details) {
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
}
browser.webRequest.onBeforeRequest.addListener(
  async (details) => {
    const blocked = isBlockedRequest(details.url, details.tabId);
    if (blocked) return { cancel: true };
    if (await isLocalRequestAsync(details.url)) return { cancel: true };
    observeThirdParty(details);
    return {};
  },
  { urls: ['<all_urls>'] },
  ['blocking']
);
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Browser.kt)"
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Browser.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import android.content.Context
import android.view.View
import android.view.ViewGroup
import android.view.MotionEvent
import android.view.ViewConfiguration
import android.widget.FrameLayout
import android.widget.ProgressBar
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import org.mozilla.geckoview.GeckoSession
import org.mozilla.geckoview.WebResponse
import org.mozilla.geckoview.GeckoView
import java.io.File
import java.security.SecureRandom
import java.util.concurrent.ConcurrentHashMap
/**
 * Private bounded diagnostic log. Records lifecycle events and exception types only;
 * never page URLs, titles, cookies, request headers, or page content.
 */
internal object CrashDiagnostics {
    private const val FILE_NAME = "ghostleaf-diagnostics.log"
    private const val MAX_BYTES = 65536L
    @Volatile private var appContext: Context? = null
    fun init(ctx: Context) { appContext = ctx.applicationContext; record("process_start") }
    @Synchronized fun record(event: String, error: Throwable? = null) {
        val ctx = appContext ?: return
        val suffix = if (error == null) "" else " exception=" + error.javaClass.simpleName
        val line = System.currentTimeMillis().toString() + " " + event + suffix + "\n"
        try {
            val file = File(ctx.filesDir, FILE_NAME)
            file.appendText(line, Charsets.UTF_8)
            if (file.length() > MAX_BYTES) {
                val tail = file.readLines(Charsets.UTF_8).takeLast(500).joinToString("\n", postfix = "\n")
                file.writeText(tail, Charsets.UTF_8)
            }
        } catch (_: Exception) { /* Diagnostics are best-effort; never emit exception text or stack traces. */ }
    }
    fun read(ctx: Context): String {
        val file = File(ctx.applicationContext.filesDir, FILE_NAME)
        return try { if (file.exists()) file.readText(Charsets.UTF_8).takeLast(MAX_BYTES.toInt()) else "No diagnostic events have been recorded yet." }
        catch (e: Exception) { "Could not read diagnostic log: " + e.javaClass.simpleName }
    }
}
/**
 * Streams a download out of the Gecko session that started it, so the request carries that identity's own
 * cookies and nothing else ever sees them. The file lands in app cache and is then sealed into the vault by Dart.
 */
internal fun safeDownloadDisplayOrigin(raw: String): String {
    return try {
        val uri = java.net.URI(raw)
        val scheme = uri.scheme?.lowercase()
        val host = uri.host?.takeIf { it.isNotBlank() }
        if ((scheme == "https" || scheme == "http") && host != null && uri.rawUserInfo == null) "$scheme://$host" else ""
    } catch (_: Exception) {
        ""
    }
}
class GeckoDownloads(private val ctx: Context) {
    private class Offer(val identityId: String, val response: WebResponse, val created: Long)
    private class Job(val identityId: String, val response: WebResponse) {
        @Volatile var input: java.io.InputStream? = null
        @Volatile var output: java.io.OutputStream? = null
        @Volatile var cancelled: Boolean = false
        val finished = java.util.concurrent.CountDownLatch(1)
    }
    private val offers = ConcurrentHashMap<String, Offer>()
    private val active = ConcurrentHashMap<String, Job>()
    private val rnd = SecureRandom()
    private fun header(h: Map<String, String>?, name: String): String? =
        h?.entries?.firstOrNull { it.key.equals(name, true) }?.value
    private fun fileName(r: WebResponse): String {
        val cd = header(r.headers, "content-disposition") ?: ""
        val star = Regex("""filename\*\s*=\s*[^']*''([^;]+)""", RegexOption.IGNORE_CASE).find(cd)?.groupValues?.get(1)
        val plain = Regex("""filename\s*=\s*"?([^";]+)"?""", RegexOption.IGNORE_CASE).find(cd)?.groupValues?.get(1)
        var n = try { star?.let { java.net.URLDecoder.decode(it, "UTF-8") } } catch (e: Exception) { null } ?: plain
        if (n.isNullOrBlank()) n = r.uri.substringBefore('?').substringBefore('#').substringAfterLast('/')
        n = n.replace(Regex("""[\\/:*?"<>|\p{Cntrl}]"""), "_").trim().trim('.')
        return if (n.isEmpty()) "download" else n.take(120)
    }
    @Volatile private var acceptingDownloads = true
    @Synchronized
    fun offer(identityId: String, tabId: String, r: WebResponse) {
        if (!acceptingDownloads) {
            try { r.body?.close() } catch (e: Exception) { }
            return
        }
        val b = ByteArray(12)
        rnd.nextBytes(b)
        val token = b.joinToString("") { "%02x".format(it) }
        offers[token] = Offer(identityId, r, System.currentTimeMillis())
        val len = header(r.headers, "content-length")?.toLongOrNull() ?: -1L
        EventHub.emit("download", mapOf(
            "identityId" to identityId, "tabId" to tabId, "token" to token, "url" to safeDownloadDisplayOrigin(r.uri),
            "name" to fileName(r), "mime" to (header(r.headers, "content-type")?.substringBefore(';')?.trim() ?: ""), "length" to len,
        ))
        Io.main.postDelayed({ drop(token) }, 120_000)
    }
    private fun drop(token: String) {
        val o = offers.remove(token) ?: return
        try { o.response.body?.close() } catch (e: Exception) { }
    }
    @Synchronized
    fun start(identityId: String, token: String, maxBytes: Long) {
        if (!acceptingDownloads) {
            offers.remove(token)?.let { try { it.response.body?.close() } catch (e: Exception) { } }
            throw NativeError("CLEANUP", "Downloads are temporarily disabled during security cleanup")
        }
        val o = offers.remove(token) ?: throw NativeError("NO_DOWNLOAD", "This download offer expired")
        if (o.identityId != identityId) {
            try { o.response.body?.close() } catch (e: Exception) { }
            throw NativeError("OWNERSHIP", "This download belongs to another identity")
        }
        if (maxBytes < 0L) {
            try { o.response.body?.close() } catch (e: Exception) { }
            throw NativeError("LIMIT", "Download size limit cannot be negative")
        }
        val name = fileName(o.response)
        val total = header(o.response.headers, "content-length")?.toLongOrNull() ?: -1L
        if (maxBytes > 0L && total > maxBytes) {
            try { o.response.body?.close() } catch (e: Exception) { }
            throw NativeError("LIMIT", "Download exceeds the configured size limit")
        }
        val job = Job(identityId, o.response)
        if (active.putIfAbsent(token, job) != null) {
            try { o.response.body?.close() } catch (e: Exception) { }
            throw NativeError("DUPLICATE", "This download is already active")
        }
        Io.run {
            val dir = File(ctx.cacheDir, "gl_dl").apply { mkdirs() }
            val out = File(dir, "s_$token")
            try {
                val free = dir.usableSpace
                if (free < 256L * 1024L * 1024L || (total > 0 && total > free - 256L * 1024L * 1024L)) {
                    throw java.io.IOException("Not enough free storage while preserving the 256 MB safety reserve")
                }
                val input = o.response.body ?: throw java.io.IOException("empty response")
                synchronized(job) {
                    if (job.cancelled) throw java.io.IOException("canceled")
                    job.input = input
                }
                var done = 0L
                var last = 0L
                input.use { ins ->
                    out.outputStream().use { os ->
                        synchronized(job) {
                            if (job.cancelled) throw java.io.IOException("canceled")
                            job.output = os
                        }
                        val buf = ByteArray(64 * 1024)
                        while (true) {
                            synchronized(job) {
                                if (job.cancelled) throw java.io.IOException("canceled")
                            }
                            val n = ins.read(buf)
                            if (n < 0) break
                            if (n == 0) continue
                            if (maxBytes > 0L && done > maxBytes - n) throw java.io.IOException("download exceeded the configured size limit")
                            os.write(buf, 0, n)
                            done += n
                            if (done / (8L * 1024L * 1024L) != (done - n) / (8L * 1024L * 1024L) && dir.usableSpace < 256L * 1024L * 1024L) {
                                throw java.io.IOException("Stopped to preserve 256 MB of free device storage")
                            }
                            val now = System.currentTimeMillis()
                            if (now - last > 250) {
                                last = now
                                EventHub.emit("downloadProgress", mapOf("token" to token, "received" to done, "total" to total))
                            }
                        }
                    }
                }
                synchronized(job) { if (job.cancelled) throw java.io.IOException("canceled") }
                EventHub.emit("downloadDone", mapOf("token" to token, "path" to out.absolutePath, "name" to name, "size" to done))
            } catch (e: Exception) {
                out.delete()
                EventHub.emit("downloadFailed", mapOf("token" to token, "message" to (e.message ?: "download failed")))
            } finally {
                synchronized(job) {
                    job.input = null
                    job.output = null
                }
                active.remove(token, job)
                job.finished.countDown()
            }
        }
    }
    fun cancel(identityId: String, token: String) {
        val offer = offers[token]
        if (offer != null) {
            if (offer.identityId != identityId) throw NativeError("OWNERSHIP", "This download belongs to another identity")
            if (offers.remove(token, offer)) {
                try { offer.response.body?.close() } catch (e: Exception) { }
                return
            }
        }
        val job = active[token] ?: return
        if (job.identityId != identityId) throw NativeError("OWNERSHIP", "This download belongs to another identity")
        synchronized(job) {
            job.cancelled = true
            try { job.input?.close() } catch (e: Exception) { }
            try { job.output?.close() } catch (e: Exception) { }
        }
    }
    fun dropAll(): Boolean {
        val jobs = synchronized(this) {
            acceptingDownloads = false
            offers.keys.toList().forEach { drop(it) }
            active.values.toList()
        }
        jobs.forEach { job ->
            synchronized(job) {
                job.cancelled = true
                try { job.input?.close() } catch (e: Exception) { }
                try { job.output?.close() } catch (e: Exception) { }
            }
        }
        val deadline = System.nanoTime() + java.util.concurrent.TimeUnit.SECONDS.toNanos(5)
        var clean = true
        for (job in jobs) {
            val remaining = deadline - System.nanoTime()
            if (remaining <= 0L || !job.finished.await(remaining, java.util.concurrent.TimeUnit.NANOSECONDS)) clean = false
        }
        return clean && active.isEmpty()
    }
    @Synchronized
    fun resumeAfterPanic() {
        acceptingDownloads = true
    }
}
/** Hosts one GeckoView. The tab it shows is chosen by the creation params, and ownership is checked natively. */
class GeckoPlatformView(
    ctx: Context, private val tabs: TabManager, private val ids: IdentityManager, args: Map<*, *>?,
) : PlatformView {
    private val root = FrameLayout(ctx)
    private val view = GeckoView(ctx)
    private val pullIndicator = ProgressBar(ctx, null, android.R.attr.progressBarStyleHorizontal).apply {
        max = 100
        progress = 0
        visibility = View.GONE
        isIndeterminate = false
        alpha = 0.95f
    }
    private val pullGlyph = android.widget.TextView(ctx).apply {
        text = "↓"
        textSize = 26f
        gravity = android.view.Gravity.CENTER
        setTextColor(android.graphics.Color.rgb(94, 234, 212))
        background = android.graphics.drawable.GradientDrawable().apply {
            shape = android.graphics.drawable.GradientDrawable.OVAL
            setColor(android.graphics.Color.rgb(20, 26, 28))
        }
        elevation = 8f * ctx.resources.displayMetrics.density
        visibility = View.GONE
    }
    private val identityId = (args?.get("identityId") as? String) ?: ""
    private val tabId = (args?.get("tabId") as? String) ?: ""
    init {
        view.isFocusable = true
        view.isFocusableInTouchMode = true
        root.isFocusable = true
        root.isFocusableInTouchMode = true
        root.addView(view, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        root.addView(pullIndicator, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 4).apply {
            gravity = android.view.Gravity.TOP
        })
        root.addView(pullGlyph, FrameLayout.LayoutParams(
            (48f * ctx.resources.displayMetrics.density).toInt(),
            (48f * ctx.resources.displayMetrics.density).toInt(),
        ).apply {
            gravity = android.view.Gravity.TOP or android.view.Gravity.CENTER_HORIZONTAL
            topMargin = (12f * ctx.resources.displayMetrics.density).toInt()
        })
        CrashDiagnostics.record("geckoview_view_attach_begin")
        try {
            val s = tabs.activate(identityId, tabId)
            view.setSession(s)
            tabs.bindView(tabId, view)
            CrashDiagnostics.record("geckoview_view_attach_success")
            var downX = 0f
            var downY = 0f
            var pullCandidate = false
            var pullArmed = false
            val touchSlop = ViewConfiguration.get(ctx).scaledTouchSlop
            val density = ctx.resources.displayMetrics.density
            // Allow the gesture to start anywhere in the web viewport when the main page
            // is at its top. Ignore touches that begin inside a nested page scroller.
            // Refresh is performed only on ACTION_UP, never while the finger is held.
            val refreshDistance = 160f * density
            view.setOnTouchListener { v, event ->
                when (event.actionMasked) {
                    MotionEvent.ACTION_DOWN -> {
                        v.requestFocus()
                        v.requestFocusFromTouch()
                        downX = event.x
                        downY = event.y
                        pullCandidate = tabs.isAtTop(identityId, tabId) &&
                            !tabs.isTouchingNestedScroller(identityId, tabId)
                        pullArmed = false
                    }
                    MotionEvent.ACTION_MOVE -> {
                        if (pullCandidate) {
                            val dx = event.x - downX
                            val dy = event.y - downY
                            if (dy < 0f || kotlin.math.abs(dx) > kotlin.math.abs(dy) * 0.8f) {
                                pullCandidate = false
                                pullArmed = false
                            } else if (dy > touchSlop * 3.5f && dy > kotlin.math.abs(dx) * 1.7f &&
                                tabs.isAtTop(identityId, tabId) &&
                                !tabs.isTouchingNestedScroller(identityId, tabId)) {
                                pullIndicator.visibility = View.VISIBLE
                                pullIndicator.isIndeterminate = false
                                pullIndicator.progress = ((dy / refreshDistance) * 100f).toInt().coerceIn(0, 100)
                                pullGlyph.visibility = View.VISIBLE
                                pullGlyph.text = "↓"
                                pullGlyph.rotation = ((dy / refreshDistance) * 180f).coerceIn(0f, 180f)
                                pullArmed = dy >= refreshDistance
                            } else if (!tabs.isAtTop(identityId, tabId) ||
                                tabs.isTouchingNestedScroller(identityId, tabId)) {
                                pullCandidate = false
                                pullArmed = false
                            }
                        }
                    }
                    MotionEvent.ACTION_POINTER_DOWN -> {
                        // A pinch/zoom gesture must never be interpreted as pull-to-refresh.
                        pullCandidate = false
                        pullArmed = false
                        pullIndicator.isIndeterminate = false
                        pullIndicator.progress = 0
                        pullIndicator.visibility = View.GONE
                        pullGlyph.visibility = View.GONE
                        pullGlyph.rotation = 0f
                    }
                    MotionEvent.ACTION_UP -> {
                        val dy = event.y - downY
                        if (pullCandidate && pullArmed && dy >= refreshDistance &&
                            tabs.isAtTop(identityId, tabId) &&
                            !tabs.isTouchingNestedScroller(identityId, tabId)) {
                            pullIndicator.visibility = View.VISIBLE
                            pullIndicator.isIndeterminate = true
                            pullGlyph.visibility = View.VISIBLE
                            pullGlyph.text = "↻"
                            pullGlyph.rotation = 0f
                            tabs.reload(identityId, tabId)
                            pullIndicator.postDelayed({
                                pullIndicator.isIndeterminate = false
                                pullIndicator.progress = 0
                                pullIndicator.visibility = View.GONE
                                pullGlyph.visibility = View.GONE
                            }, 1400)
                        } else {
                            pullIndicator.isIndeterminate = false
                            pullIndicator.progress = 0
                            pullIndicator.visibility = View.GONE
                            pullGlyph.visibility = View.GONE
                            pullGlyph.rotation = 0f
                        }
                        pullCandidate = false
                        pullArmed = false
                    }
                    MotionEvent.ACTION_CANCEL -> {
                        pullIndicator.isIndeterminate = false
                        pullIndicator.progress = 0
                        pullIndicator.visibility = View.GONE
                        pullGlyph.visibility = View.GONE
                        pullGlyph.rotation = 0f
                        pullCandidate = false
                        pullArmed = false
                    }
                }
                ids.touch(identityId)
                false
            }
            view.requestFocus()
        } catch (e: Exception) {
            /* Bounded diagnostics record only the exception class. */
            CrashDiagnostics.record("geckoview_view_attach_failed", e)
        }
    }
    override fun getView(): View = root
    override fun dispose() {
        tabs.unbindView(tabId, view)
        try { view.releaseSession() } catch (e: Exception) {
            /* Bounded diagnostics record only the exception class. */
            CrashDiagnostics.record("geckoview_view_release_failed", e)
        }
        root.removeAllViews()
    }
}
class GeckoViewFactory(private val tabs: TabManager, private val ids: IdentityManager) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        GeckoPlatformView(context, tabs, ids, args as? Map<*, *>)
}
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Core.kt)"
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Core.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import androidx.fragment.app.FragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
/** Wires the identity, tab, security, privacy and browser modules to their Flutter channels. */
class Core(private val act: FragmentActivity) {
    private val app = act.applicationContext
    private val keys = KeyVault()
    private val db = IdentityDb(app, keys)
    val ids = IdentityManager(app, db, keys)
    private val downloads = GeckoDownloads(app)
    val tabs = TabManager(app, ids, downloads)
    init { tabs.activity = act }
    private var started = false
    private var booting = false
    /** Invalidates delayed background callbacks when the app resumes before persistence completes. */
    private var appStateGeneration = 0L
    private val bootWaiters = mutableListOf<Pair<MethodChannel.Result, () -> Unit>>()
    fun attach(engine: FlutterEngine) {
        val m = engine.dartExecutor.binaryMessenger
        EventChannel(m, "ghostleaf/events").setStreamHandler(EventHub)
        engine.platformViewsController.registry.registerViewFactory("ghostleaf/gecko", GeckoViewFactory(tabs, ids))
        MethodChannel(m, "ghostleaf/identity").setMethodCallHandler { c, r -> identity(c, r) }
        MethodChannel(m, "ghostleaf/tabs").setMethodCallHandler { c, r -> tabsCall(c, r) }
        MethodChannel(m, "ghostleaf/security").setMethodCallHandler { c, r -> security(c, r) }
        MethodChannel(m, "ghostleaf/privacy").setMethodCallHandler { c, r -> privacy(c, r) }
        MethodChannel(m, "ghostleaf/browser").setMethodCallHandler { c, r -> browser(c, r) }
    }
    /** Idempotent. All callers wait for Gecko and the built-in filter before any tab is exposed. */
    private fun boot(r: MethodChannel.Result, then: () -> Unit) {
        if (started) { then(); return }
        bootWaiters.add(r to then)
        if (booting) return
        booting = true
        fun finish(error: Exception?) {
            booting = false
            val waiters = bootWaiters.toList()
            bootWaiters.clear()
            if (error == null) started = true
            for ((result, continuation) in waiters) {
                if (error != null) {
                    fail(result, error)
                } else {
                    try {
                        continuation()
                    } catch (failure: Exception) {
                        fail(result, failure)
                    }
                }
            }
        }
        Io.run {
            try {
                ids.load()
                Io.ui {
                    tabs.startRuntime { error ->
                        if (error != null) {
                            finish(NativeError("ENGINE", error))
                        } else {
                            try {
                                ids.finishPendingWipes()
                                finish(null)
                            } catch (failure: Exception) {
                                finish(failure)
                            }
                        }
                    }
                }
            } catch (failure: Exception) {
                Io.ui { finish(failure) }
            }
        }
    }
    private fun fail(r: MethodChannel.Result, e: Exception) {
        if (e is NativeError) Reply.fail(r, e.code, e.message ?: "") else Reply.fail(r, "NATIVE_ERROR", e.message ?: e.javaClass.simpleName)
    }
    private fun MethodCall.s(k: String): String = argument<String>(k) ?: ""
    private fun MethodCall.b(k: String, d: Boolean): Boolean = argument<Boolean>(k) ?: d
    private fun MethodCall.n(k: String): Int? = argument<Number>(k)?.toInt()
    private fun identity(c: MethodCall, r: MethodChannel.Result) {
        when (c.method) {
            "list" -> boot(r) {
                Reply.ui(r) { mapOf("identities" to ids.all().map { ids.toMap(it, tabs.count(it.id)) }) }
            }
            "capabilities" -> Reply.ui(r) {
                mapOf("biometric" to BiometricLock.biometricAvailable(app), "credential" to BiometricLock.credentialAvailable(app))
            }
            "create" -> boot(r) {
                Reply.io(r) {
                    val i = ids.create(
                        c.s("name"), c.b("temporary", false), (c.n("color") ?: 0x10B981) and 0xFFFFFF, c.s("icon").ifEmpty { "person" },
                        c.s("closePolicy").ifEmpty { "manual" }, c.n("ttlMinutes") ?: 30,
                    )
                    ids.toMap(i, 0)
                }
            }
            "update" -> Reply.io(r) {
                ids.update(c.s("id"), c.argument<String>("name"), c.n("color")?.and(0xFFFFFF), c.argument<String>("icon"),
                    c.argument<Boolean>("keepHistory"), c.argument<String>("closePolicy"), c.n("ttlMinutes"))
                null
            }
            "delete" -> Reply.ui(r) {
                ids.delete(c.s("id"), c.argument<String>("confirm"))
                null
            }
            "setLock" -> Reply.io(r) {
                ids.setLock(c.s("id"), c.s("method"), c.argument<String>("pin"), c.b("autoLock", true), c.n("lockSeconds") ?: 300, c.b("reauth", false))
                null
            }
            "authenticate" -> Io.ui {
                try {
                    BiometricLock.prompt(act, c.s("title").ifEmpty { "Confirm it is you" }, true) { ok -> Reply.ok(r, ok) }
                } catch (e: Exception) {
                    Reply.ok(r, false)
                }
            }
            "unlock" -> unlock(c, r)
            "lock" -> Reply.ui(r) { ids.lock(c.s("id")); null }
            "lockAll" -> Reply.ui(r) { ids.lockAll(); null }
            "touch" -> Reply.ui(r) { ids.touch(c.s("id")); null }
            "sweep" -> Reply.ui(r) { ids.sweep(c.argument<String>("foreground")); null }
            "appState" -> if (c.b("foreground", true)) {
                appStateGeneration += 1L
                Reply.ui(r) { ids.sweep(null); null }
            } else {
                val generation = ++appStateGeneration
                tabs.persistAllAwaited { error ->
                    if (generation != appStateGeneration) {
                        // A newer foreground/background event superseded this delayed callback.
                        Reply.ok(r, null)
                    } else if (error != null) {
                        Reply.fail(r, "TAB_PERSIST_FAILED", error.message ?: "Could not save browser tabs")
                    } else {
                        ids.appBackgrounded()
                        Reply.ok(r, null)
                    }
                }
            }
            else -> r.notImplemented()
        }
    }
    private fun unlock(c: MethodCall, r: MethodChannel.Result) {
        val id = c.s("id")
        val i = ids.find(id)
        if (i == null) { Reply.fail(r, "NO_IDENTITY", "Unknown identity"); return }
        if (!ids.isLocked(id)) { Reply.ok(r, null); return }
        when (i.lockMethod) {
            "pin" -> Reply.io(r) { ids.verifyPin(id, c.s("pin")); null }
            "biometric", "device" -> Io.ui {
                try {
                    BiometricLock.prompt(act, "Unlock ${i.name}", i.lockMethod == "device") { ok ->
                        if (ok) { ids.markUnlocked(id); Reply.ok(r, null) } else {
                            ids.db.logEvent("unlock_failed", id, i.lockMethod)
                            Reply.fail(r, "AUTH_FAILED", "Authentication was not completed")
                        }
                    }
                } catch (e: Exception) {
                    fail(r, e)
                }
            }
            else -> Reply.fail(r, "BAD_METHOD", "This identity has no lock method")
        }
    }
    private fun tabsCall(c: MethodCall, r: MethodChannel.Result) {
        val id = c.s("identityId")
        when (c.method) {
            "list" -> boot(r) {
                Io.run {
                    try {
                        val i = ids.open(id)
                        val rows = if (!i.temporary && !tabs.isLoaded(id)) ids.db.loadTabs(i) else emptyList()
                        Io.ui {
                            try {
                                if (!i.temporary) tabs.loadRows(i, rows)
                                if (tabs.count(id) == 0) tabs.open(id, null)
                                Reply.ok(r, mapOf("tabs" to tabs.list(id), "selected" to tabs.selectedId(id)))
                            } catch (e: Exception) {
                                fail(r, e)
                            }
                        }
                    } catch (e: Exception) {
                        Io.ui { fail(r, e) }
                    }
                }
            }
            "open" -> Reply.ui(r) { tabs.toMap(tabs.open(id, c.argument<String>("url"))) }
            "close" -> Reply.ui(r) { tabs.owned(id, c.s("tabId")); tabs.closeTab(id, c.s("tabId")); null }
            "select" -> Reply.ui(r) { tabs.select(id, c.s("tabId")); null }
            "navigate" -> Reply.ui(r) { tabs.navigate(id, c.s("tabId"), c.s("url")); null }
            "approveNavigationOnce" -> Reply.ui(r) { tabs.approveNavigationOnce(id, c.s("tabId")); null }
            "back" -> Reply.ui(r) { tabs.back(id, c.s("tabId")); null }
            "forward" -> Reply.ui(r) { tabs.forward(id, c.s("tabId")); null }
            "reload" -> Reply.ui(r) { tabs.reload(id, c.s("tabId")); null }
            "stop" -> Reply.ui(r) { tabs.stop(id, c.s("tabId")); null }
            "exitFullScreen" -> Reply.ui(r) { tabs.exitFullScreen(id, c.s("tabId")); null }
            "pin" -> Reply.ui(r) { tabs.pin(id, c.s("tabId"), c.b("pinned", true)); null }
            "hide" -> Reply.ui(r) { tabs.deactivateIdentity(id); null }
            else -> r.notImplemented()
        }
    }
    private fun browser(c: MethodCall, r: MethodChannel.Result) {
        val id = c.s("identityId")
        when (c.method) {
            "bookmarks" -> Reply.io(r) { jsonToList(db.listBookmarks(ids.open(id))) }
            "addBookmark" -> Reply.io(r) {
                val i = ids.open(id)
                if (i.temporary) throw NativeError("TEMPORARY", "Temporary identities do not keep bookmarks")
                db.addBookmark(i, c.s("url"), c.s("title")); null
            }
            "removeBookmark" -> Reply.io(r) { db.removeBookmark(ids.open(id), (c.argument<Number>("rowId") ?: 0).toLong()); null }
            "readingList" -> Reply.io(r) { jsonToList(db.listReadingItems(ids.open(id))) }
            "saveReadingItem" -> Reply.io(r) {
                val i = ids.open(id)
                if (i.temporary) throw NativeError("TEMPORARY", "Temporary identities do not keep a reading list")
                val url = c.s("url")
                if (url.isBlank() || url.length > 8192 || !(url.startsWith("https://") || url.startsWith("http://")))
                    throw NativeError("BAD_URL", "Only valid HTTP or HTTPS pages can be saved")
                db.addReadingItem(i, url, c.s("title").take(512)); null
            }
            "removeReadingItem" -> Reply.io(r) { db.removeReadingItem(ids.open(id), (c.argument<Number>("rowId") ?: 0).toLong()); null }
            "history" -> Reply.io(r) { jsonToList(db.listHistory(ids.open(id), c.n("limit") ?: 200)) }
            "clearHistory" -> Reply.io(r) { db.clearHistory(ids.open(id)); null }
            "reader", "report" -> Io.ui {
                try {
                    tabs.askPage(id, c.s("tabId"), c.method) { res ->
                        if (res == null || res.isEmpty()) Reply.fail(r, "NO_PAGE_SCRIPT", "The page could not be inspected") else Reply.ok(r, res)
                    }
                } catch (e: Exception) {
                    fail(r, e)
                }
            }
            "findPage" -> Io.ui {
                try {
                    tabs.askPage(id, c.s("tabId"), c.method, mapOf(
                        "query" to c.s("query"),
                        "backward" to c.b("backward", false)
                    )) { res ->
                        if (res == null || res.isEmpty()) Reply.fail(r, "NO_PAGE_SCRIPT", "The page could not be searched") else Reply.ok(r, res)
                    }
                } catch (e: Exception) {
                    fail(r, e)
                }
            }
            "toggleDesktopMode" -> Reply.ui(r) {
                tabs.toggleDesktopMode(id, c.s("tabId"))
            }
            "setHttpMode" -> Reply.ui(r) {
                val enabled = c.b("enabled", false)
                if (enabled && (GeckoHost.flag(app, "useTor", false) || GeckoHost.flag(app, "bankingOnlyMode", false))) {
                    throw NativeError("HTTP_MODE_RESTRICTED", "HTTP cannot be enabled while Tor or Banking-only mode is active")
                }
                GeckoHost.peek()?.settings?.allowInsecureConnections =
                    if (enabled) org.mozilla.geckoview.GeckoRuntimeSettings.HTTPS_ONLY_PRIVATE
                    else org.mozilla.geckoview.GeckoRuntimeSettings.HTTPS_ONLY
                if (!enabled) tabs.enforceHttpsOnly()
                null
            }
            "setCosmetic" -> Reply.ui(r) { tabs.updateCosmetic(c.b("on", true)); null }
            "setAccessibility" -> Reply.ui(r) { tabs.updateAccessibility(id); null }
            "refreshFilterConfig" -> Reply.ui(r) { tabs.refreshFilterConfig(id); null }
            "downloadStart" -> Reply.ui(r) {
                ids.open(id)
                downloads.start(id, c.s("token"), (c.argument<Number>("maxBytes") ?: 0L).toLong()); null
            }
            "downloadCancel" -> Reply.ui(r) { downloads.cancel(id, c.s("token")); null }
            else -> r.notImplemented()
        }
    }
    private fun privacy(c: MethodCall, r: MethodChannel.Result) {
        val id = c.s("identityId")
        when (c.method) {
            "permissions" -> Reply.io(r) { jsonToList(db.listPermissions(ids.open(id))) }
            "setPermission" -> Reply.io(r) { db.setPermission(ids.open(id), c.s("origin"), c.s("perm"), if (c.b("allow", false)) 1 else 0); null }
            "removePermission" -> Reply.io(r) { db.removePermission(ids.open(id), c.s("key"), c.s("perm")); null }
            "clearData" -> clearIdentityData(id, c.argument<String>("confirm"), r)
            "panic" -> panicAsync(c.s("mode"), id, c.argument<String>("confirm"), r)
            else -> r.notImplemented()
        }
    }
    /** Resets one identity's browsing environment (storage, history, tabs). The identity, its lock and its bookmarks stay. */
    private fun clearIdentityData(id: String, confirm: String?, result: MethodChannel.Result) {
        var clearGateStarted = false
        try {
            val i = ids.open(id)
            if (!i.temporary && (confirm == null || confirm.trim() != i.name))
                throw NativeError("CONFIRM", "Type the identity name to confirm")
            val runtime = GeckoHost.peek()
                ?: throw NativeError("ENGINE_UNAVAILABLE", "Browser storage engine is unavailable; no data was cleared")
            ids.beginClear(id)
            clearGateStarted = true
            tabs.invalidatePersistence(id)
            tabs.closeAllOf(id)
            // Retire this context permanently before submitting the asynchronous Gecko wipe.
            // The new identity context cannot inherit cookies/storage even if the old wipe is interrupted.
            val retiredContext = ids.rotateContextForClear(i)
            runtime.storageController.clearDataForSessionContext(retiredContext)
            Reply.io(result) {
                try {
                    tabs.withPersistenceLock(id) {
                        if (!i.temporary) db.clearBrowsingData(i)
                        db.logEvent("identity_data_clear_requested", id, "gecko_storage_clear_submitted")
                    }
                    mapOf("database" to "cleared", "geckoStorage" to "clear_requested")
                } finally {
                    ids.completeClear(id)
                }
            }
            clearGateStarted = false
        } catch (e: Exception) {
            if (clearGateStarted) ids.completeClear(id)
            fail(result, e)
        }
    }
    /**
     * quick: ends every temporary identity and locks every permanent one. Permanent identities survive.
     * everything: removes all identities; needs the exact phrase WIPE EVERYTHING.
     */
    /**
     * Download cancellation may wait for blocked streams to close. Never perform that wait on
     * Android's main thread; return to the main thread only for identity and Gecko session changes.
     */
    private fun panicAsync(mode: String, id: String, confirm: String?, result: MethodChannel.Result) {
        if (mode == "everything" && confirm != "WIPE EVERYTHING") {
            fail(result, NativeError("CONFIRM", "Type WIPE EVERYTHING to confirm"))
            return
        }
        Io.run {
            val clean = try { downloads.dropAll() } catch (e: Exception) { false }
            Io.ui {
                if (!clean) {
                    fail(result, NativeError("DOWNLOAD_CLEANUP_TIMEOUT", "Active downloads did not finish cleanup; erase operation was stopped"))
                    return@ui
                }
                try {
                    val response = if (mode == "everything") {
                        for (identity in ids.all()) ids.destroy(identity, "panic: wipe everything")
                        db.clearEvents()
                        ids.load()
                        mapOf("destroyed" to "all")
                    } else {
                        val count = ids.all().count { it.temporary }
                        ids.destroyTemporary(null, "panic")
                        tabs.releaseAllPermanent()
                        ids.lockAll()
                        db.logEvent("panic", null, "quick")
                        mapOf("temporaryDestroyed" to count)
                    }
                    downloads.resumeAfterPanic()
                    Reply.ok(result, response)
                } catch (e: Exception) {
                    fail(result, e)
                }
            }
        }
    }
    private fun security(c: MethodCall, r: MethodChannel.Result) {
        when (c.method) {
            "events" -> Reply.io(r) { jsonToList(db.listEvents(c.n("limit") ?: 100)) }
            "clearEvents" -> Reply.io(r) { db.clearEvents(); null }
            "selfTest" -> boot(r) { Reply.ui(r) { SelfTest.run(ids, tabs, keys, db) } }
            "stats" -> Reply.ui(r) { mapOf("liveSessions" to tabs.liveSessionCount(), "identities" to ids.all().size) }
            else -> r.notImplemented()
        }
    }
    fun onWebFilePickerResult(resultCode: Int, data: android.content.Intent?) {
        tabs.resolveFilePrompt(resultCode, data)
    }
    fun onDestroy(finishing: Boolean) {
        tabs.cancelPendingFilePrompt()
        SharePromptHolder.abortPending()
        tabs.persistAll()
        if (finishing) {
            ids.destroyTemporary(null, "app exit")
            // Signal/cancel downloads without blocking Activity teardown on the main thread.
            Io.run {
                if (!downloads.dropAll()) db.logEvent("download_cleanup_timeout", null, "app exit")
            }
        }
    }
}
/** The isolation test suite from the spec, run on demand from the Security screen. */
object SelfTest {
    fun run(ids: IdentityManager, tabs: TabManager, keys: KeyVault, db: IdentityDb): List<Map<String, Any?>> {
        val out = ArrayList<Map<String, Any?>>()
        fun add(name: String, pass: Boolean, detail: String = "") { out.add(mapOf("name" to name, "pass" to pass, "detail" to detail)) }
        val all = ids.all()
        add("Every identity has its own storage context", all.map { it.contextId }.toSet().size == all.size)
        var a: Identity? = null
        var b: Identity? = null
        var c: Identity? = null
        try {
            a = ids.create("selftest-a", true, 0x336699, "person", "manual", 0)
            b = ids.create("selftest-b", true, 0x993366, "person", "manual", 0)
            add("Contexts never repeat", a.contextId != b.contextId && db.contextUsed(a.contextId) && db.contextUsed(b.contextId))
            val retiredContext = a.contextId
            val retired = ids.rotateContextForClear(a)
            add("Clear-data rotates to a fresh identity storage context and queues old context for wipe",
                retired == retiredContext && a.contextId != retiredContext && db.contextUsed(a.contextId) && db.pendingWipes().contains(retiredContext))
            val ta = tabs.open(a.id, null)
            var blocked = false
            try { tabs.owned(b.id, ta.id) } catch (e: NativeError) { blocked = e.code == "OWNERSHIP" }
            add("Identity B cannot reach a tab of identity A", blocked)
            var navBlocked = false
            try { tabs.navigate(b.id, ta.id, "https://example.com/") } catch (e: NativeError) { navBlocked = e.code == "OWNERSHIP" }
            add("Identity B cannot navigate a tab of identity A", navBlocked)
            val sealed = keys.seal(keys.key(a.id, a.wrappedKey), "${a.id}:t", "secret".toByteArray())
            var cross = false
            try { keys.open(keys.key(b.id, b.wrappedKey), "${a.id}:t", sealed) } catch (e: Exception) { cross = true }
            add("Identity B's key cannot open identity A's data", cross)
            add("Temporary identities are never written to the database", db.loadPermanent().none { it.id == a.id || it.id == b.id })
            c = ids.create("selftest-c", true, 0x669933, "person", "manual", 0)
            ids.setLock(c.id, "pin", "123456", true, 60, false)
            ids.lock(c.id)
            var lockedOut = false
            try { ids.open(c.id) } catch (e: NativeError) { lockedOut = e.code == "LOCKED" }
            var wrongPin = false
            try { ids.verifyPin(c.id, "000000") } catch (e: NativeError) { wrongPin = e.code == "WRONG_PIN" }
            add("A locked identity refuses access, and a wrong PIN is rejected", lockedOut && wrongPin)
            ids.verifyPin(c.id, "123456")
            add("The right PIN unlocks it", !ids.isLocked(c.id))
            val ctxA = a.contextId
            ids.destroy(a, "self-test")
            add("A destroyed temporary identity is gone", ids.find(a.id) == null && tabs.count(a.id) == 0 && db.contextUsed(ctxA))
            a = null
        } catch (e: Exception) {
            add("Self-test could not finish", false, e.message ?: e.javaClass.simpleName)
        } finally {
            for (x in listOf(a, b, c)) if (x != null && ids.find(x.id) != null) ids.destroy(x, "self-test")
        }
        add("Gecko runtime is running", GeckoHost.peek() != null)
        return out
    }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/kotlin/com/ghostleaf/ghostleaf/GeckoHost.kt)"
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/GeckoHost.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import android.content.Context
import org.mozilla.geckoview.ContentBlocking
import org.mozilla.geckoview.GeckoRuntime
import org.mozilla.geckoview.GeckoRuntimeSettings
import java.io.File
/**
 * One GeckoRuntime per process (GeckoView supports exactly one). Its settings are read once, when the
 * first tab is created, from the preferences the Flutter settings screen stores. Changing them in the
 * app therefore takes effect after the next app start.
 */
object GeckoHost {
    private var runtime: GeckoRuntime? = null
    private val dohProviders = listOf(
        "https://mozilla.cloudflare-dns.com/dns-query",
        "https://dns.quad9.net/dns-query",
        "https://dns.mullvad.net/dns-query",
    )
    internal data class DnsResolution(val uri: String?, val usedStrictFallback: Boolean)
    /** Strict DoH must never silently become system DNS because a saved custom URL is invalid. */
    internal fun resolveDns(mode: Int, provider: Int, custom: String): DnsResolution {
        if (mode <= 0) return DnsResolution(null, false)
        val selected = when (provider) {
            0, 1, 2 -> dohProviders[provider]
            3 -> try {
                val value = custom.trim()
                val parsed = java.net.URI(value)
                value.takeIf {
                    value.length <= 200 && it.none(Char::isWhitespace) &&
                        parsed.scheme.equals("https", ignoreCase = true) &&
                        !parsed.host.isNullOrBlank() && parsed.rawUserInfo == null &&
                        parsed.rawFragment == null
                }
            } catch (_: Exception) { null }
            else -> null
        }
        if (selected != null) return DnsResolution(selected, false)
        return if (mode >= 2) DnsResolution(dohProviders[0], true) else DnsResolution(null, false)
    }
    /** Reads a boolean the Flutter settings screen stored (shared_preferences keeps a "flutter." prefix). */
    fun flag(ctx: Context, key: String, default: Boolean): Boolean =
        (ctx.applicationContext.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE).all["flutter.$key"] as? Boolean) ?: default
    fun peek(): GeckoRuntime? = runtime
    @Synchronized
    fun get(ctx: Context): GeckoRuntime {
        runtime?.let { return it }
        val app = ctx.applicationContext
        val all = app.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE).all
        fun bool(k: String, d: Boolean): Boolean = (all["flutter.$k"] as? Boolean) ?: d
        fun int(k: String, d: Int): Int = (all["flutter.$k"] as? Number)?.toInt() ?: d
        fun str(k: String, d: String): String = (all["flutter.$k"] as? String) ?: d
        val tor = bool("useTor", false)
        val resist = tor || bool("fingerprintProtection", true)
        val blockWebRtc = tor || bool("blockWebRtc", true)
        val safeBrowsing = bool("safeBrowsing", true)
        val allowHttp = bool("allowHttpBrowsing", false) &&
            !bool("useTor", false) && !bool("bankingOnlyMode", false)
val maximum = bool("maximumSecurity", true)
        val yaml = buildString {
            append("prefs:\n")
            append("  privacy.resistFingerprinting: $resist\n")
            append("  fission.autostart: true\n")
            append("  media.peerconnection.enabled: ${!blockWebRtc}\n")
            append("  privacy.donottrackheader.enabled: true\n")
            append("  privacy.globalprivacycontrol.enabled: true\n")
            append("  privacy.trackingprotection.fingerprinting.enabled: true\n")
            append("  privacy.trackingprotection.cryptomining.enabled: true\n")
            append("  privacy.query_stripping.enabled: true\n")
            append("  privacy.query_stripping.enabled.pbmode: true\n")
            append("  network.http.referer.XOriginTrimmingPolicy: 2\n")
            append("  network.dns.disablePrefetch: true\n")
            append("  network.prefetch-next: false\n")
            append("  network.predictor.enabled: false\n")
            append("  network.http.speculative-parallel-limit: 0\n")
            append("  network.captive-portal-service.enabled: false\n")
            append("  network.connectivity-service.enabled: false\n")
            append("  browser.send_pings: false\n")
            append("  geo.enabled: false\n")
            append("  datareporting.healthreport.uploadEnabled: false\n")
            append("  toolkit.telemetry.enabled: false\n")
            append("  app.shield.optoutstudies.enabled: false\n")
            append("  dom.security.https_only_mode: ${!allowHttp}\n")
            append("  dom.security.https_only_mode_pbm: true\n")
            append("  dom.security.https_only_mode_send_http_background_request: false\n")
    append("  security.tls.version.min: 3\n")
    append("  security.tls.enable_0rtt_data: false\n")
    append("  security.ssl.require_safe_negotiation: true\n")
    append("  security.cert_pinning.enforcement_level: 2\n")
    append("  security.mixed_content.block_display_content: true\n")
    append("  network.IDN_show_punycode: true\n")
    append("  dom.battery.enabled: false\n")
    append("  beacon.enabled: false\n")
    if (tor) {
        append("  network.proxy.type: 1\n")
        append("  network.proxy.socks: \"127.0.0.1\"\n")
        append("  network.proxy.socks_port: 9050\n")
        append("  network.proxy.socks_version: 5\n")
        append("  network.proxy.socks_remote_dns: true\n")
        append("  network.proxy.failover_direct: false\n")
        append("  network.proxy.no_proxies_on: \"\"\n")
        append("  network.trr.mode: 5\n")
    }
    if (maximum) {
        append("  javascript.options.ion: false\n")
        append("  javascript.options.baselinejit: false\n")
        append("  javascript.options.native_regexp: false\n")
        append("  javascript.options.asmjs: false\n")
        append("  javascript.options.wasm: false\n")
        append("  webgl.disabled: true\n")
        append("  gfx.downloadable_fonts.enabled: false\n")
        append("  media.eme.enabled: false\n")
    }
        }
        val cfg = File(app.filesDir, "gecko-config.yaml")
        cfg.writeText(yaml)
        val cb = ContentBlocking.Settings.Builder()
            .antiTracking(ContentBlocking.AntiTracking.STRICT)
            .enhancedTrackingProtectionLevel(ContentBlocking.EtpLevel.STRICT)
            .cookieBehavior(ContentBlocking.CookieBehavior.ACCEPT_FIRST_PARTY_AND_ISOLATE_OTHERS)
            .cookieBehaviorPrivateMode(ContentBlocking.CookieBehavior.ACCEPT_FIRST_PARTY_AND_ISOLATE_OTHERS)
            .strictSocialTrackingProtection(true)
            .cookiePurging(true)
            .queryParameterStrippingEnabled(true)
            .queryParameterStrippingPrivateBrowsingEnabled(true)
            .safeBrowsing(if (safeBrowsing) ContentBlocking.SafeBrowsing.DEFAULT else ContentBlocking.SafeBrowsing.NONE)
            .build()
        val b = GeckoRuntimeSettings.Builder()
            .contentBlocking(cb)
            .globalPrivacyControlEnabled(true)
            .aboutConfigEnabled(false)
            .remoteDebuggingEnabled(false)
            .debugLogging(false)
            .consoleOutput(false)
            .loginAutofillEnabled(false)
            .allowInsecureConnections(
                if (allowHttp) GeckoRuntimeSettings.HTTPS_ONLY_PRIVATE else GeckoRuntimeSettings.HTTPS_ONLY
            )
            .configFilePath(cfg.absolutePath)
        val mode = int("dohMode", 2)
        val idx = int("dohProvider", 0)
        val dns = resolveDns(mode, idx, str("dohCustom", ""))
        if (!tor && dns.uri != null) {
            b.trustedRecursiveResolverUri(dns.uri)
            b.trustedRecursiveResolverMode(
                if (mode >= 2) GeckoRuntimeSettings.TRR_MODE_ONLY else GeckoRuntimeSettings.TRR_MODE_FIRST
            )
            if (dns.usedStrictFallback) {
                EventHub.emit("securityDegraded", mapOf(
                    "message" to "The saved custom DNS-over-HTTPS address is invalid or unavailable. Strict DNS protection remains ON using Cloudflare until you correct the custom address."
                ))
            }
        }
        // These process-boundary settings must be fixed before the sole GeckoRuntime starts.
        b.fissionEnabled(true)
        b.isolatedProcessEnabled(true)
        val settings = b.build()
        settings.setWebContentIsolationStrategy(
            GeckoRuntimeSettings.STRATEGY_ISOLATE_EVERYTHING
        )
        check(settings.getFissionEnabled() == true) { "Gecko Fission is required for site isolation" }
        check(settings.getWebContentIsolationStrategy() ==
            GeckoRuntimeSettings.STRATEGY_ISOLATE_EVERYTHING) { "Strict site isolation could not be configured" }
        check(settings.getIsolatedProcessEnabled()) { "Gecko content service isolation is required" }
        val rt = GeckoRuntime.create(app, settings)
        runtime = rt
        return rt
    }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/kotlin/com/ghostleaf/ghostleaf/IdentityDb.kt)"
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/IdentityDb.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import java.io.IOException
import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import org.json.JSONArray
import org.json.JSONObject
/** In-memory identity record. Temporary identities are never written to disk. */
class Identity(
    val id: String,
    var name: String,
    val temporary: Boolean,
    var contextId: String,
    var color: Int,
    var icon: String,
    var locked: Boolean,
    var autoLock: Boolean,
    var lockSeconds: Int,
    var keepHistory: Boolean,
    var closePolicy: String,
    var ttlMinutes: Int,
    var lastUsed: Long,
    val created: Long,
    val wrappedKey: ByteArray,
    var sortOrder: Int,
    var lockMethod: String = "none",
    var pinSalt: ByteArray? = null,
    var pinHash: ByteArray? = null,
    var pinFails: Int = 0,
    var pinNext: Long = 0L,
    var reauthOnSwitch: Boolean = false,
)
class TabRow(val id: String, val url: String, val title: String, val pinned: Boolean, val active: Boolean, val state: String = "")
/**
 * Application-managed data for permanent identities. Every table that belongs to an identity references
 * it with ON DELETE CASCADE, and everything sensitive (URLs, titles, origins) is AES-GCM encrypted with
 * that identity's own key, bound to the identity and column through the associated data.
 *
 * Room is not used on purpose: it needs an annotation-processor Gradle plugin, which cannot be
 * verified in this single-file build. The schema and constraints are the same ones Room would produce.
 */
class IdentityDb(ctx: Context, private val keys: KeyVault) :
    SQLiteOpenHelper(ctx.applicationContext, "ghostleaf_identities.db", null, 2) {
    override fun onConfigure(db: SQLiteDatabase) {
        db.setForeignKeyConstraintsEnabled(true)
    }
    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """CREATE TABLE identities(
                id TEXT PRIMARY KEY NOT NULL,
                name TEXT NOT NULL,
                context_id TEXT NOT NULL UNIQUE,
                color INTEGER NOT NULL,
                icon TEXT NOT NULL,
                locked INTEGER NOT NULL DEFAULT 0,
                auto_lock INTEGER NOT NULL DEFAULT 1,
                lock_seconds INTEGER NOT NULL DEFAULT 300,
                keep_history INTEGER NOT NULL DEFAULT 1,
                last_used INTEGER NOT NULL,
                created INTEGER NOT NULL,
                wrapped_key BLOB NOT NULL,
                sort_order INTEGER NOT NULL DEFAULT 0,
                lock_method TEXT NOT NULL DEFAULT 'none',
                pin_salt BLOB, pin_hash BLOB,
                pin_fails INTEGER NOT NULL DEFAULT 0,
                pin_next INTEGER NOT NULL DEFAULT 0,
                reauth_on_switch INTEGER NOT NULL DEFAULT 0)"""
        )
        db.execSQL("CREATE TABLE used_contexts(context_id TEXT PRIMARY KEY NOT NULL)")
        db.execSQL("CREATE TABLE pending_wipe(context_id TEXT PRIMARY KEY NOT NULL)")
        db.execSQL(
            """CREATE TABLE identity_tabs(
                id TEXT PRIMARY KEY NOT NULL,
                identity_id TEXT NOT NULL REFERENCES identities(id) ON DELETE CASCADE,
                url BLOB NOT NULL, title BLOB NOT NULL, state BLOB NOT NULL,
                pinned INTEGER NOT NULL DEFAULT 0,
                position INTEGER NOT NULL,
                active INTEGER NOT NULL DEFAULT 0)"""
        )
        db.execSQL("CREATE INDEX idx_tabs_identity ON identity_tabs(identity_id, position)")
        db.execSQL(
            """CREATE TABLE identity_bookmarks(
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                identity_id TEXT NOT NULL REFERENCES identities(id) ON DELETE CASCADE,
                url BLOB NOT NULL, title BLOB NOT NULL, created INTEGER NOT NULL)"""
        )
        db.execSQL("CREATE INDEX idx_bookmarks_identity ON identity_bookmarks(identity_id, created)")
        db.execSQL("""CREATE TABLE identity_reading_list(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            identity_id TEXT NOT NULL REFERENCES identities(id) ON DELETE CASCADE,
            url BLOB NOT NULL, title BLOB NOT NULL, url_hash TEXT NOT NULL,
            saved INTEGER NOT NULL, UNIQUE(identity_id, url_hash))""")
        db.execSQL("CREATE INDEX idx_reading_identity ON identity_reading_list(identity_id, saved)")
        db.execSQL(
            """CREATE TABLE identity_history(
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                identity_id TEXT NOT NULL REFERENCES identities(id) ON DELETE CASCADE,
                url BLOB NOT NULL, title BLOB NOT NULL, visited INTEGER NOT NULL)"""
        )
        db.execSQL("CREATE INDEX idx_history_identity ON identity_history(identity_id, visited)")
        db.execSQL(
            """CREATE TABLE identity_permissions(
                identity_id TEXT NOT NULL REFERENCES identities(id) ON DELETE CASCADE,
                origin_hash TEXT NOT NULL, origin BLOB NOT NULL, perm TEXT NOT NULL, value INTEGER NOT NULL,
                PRIMARY KEY(identity_id, origin_hash, perm))"""
        )
        db.execSQL(
            """CREATE TABLE security_events(
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                ts INTEGER NOT NULL, kind TEXT NOT NULL, identity_id TEXT, detail TEXT NOT NULL)"""
        )
    }
    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        if (oldVersion < 2) {
            db.execSQL("""CREATE TABLE identity_reading_list(
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                identity_id TEXT NOT NULL REFERENCES identities(id) ON DELETE CASCADE,
                url BLOB NOT NULL, title BLOB NOT NULL, url_hash TEXT NOT NULL,
                saved INTEGER NOT NULL, UNIQUE(identity_id, url_hash))""")
            db.execSQL("CREATE INDEX idx_reading_identity ON identity_reading_list(identity_id, saved)")
        }
    }
    private fun enc(i: Identity, col: String, s: String): ByteArray {
        val plain = s.toByteArray(Charsets.UTF_8)
        return try { keys.seal(keys.key(i.id, i.wrappedKey), "${i.id}:$col", plain) }
        finally { plain.fill(0) }
    }
    private fun dec(i: Identity, col: String, b: ByteArray): String {
        val plain = try {
            keys.open(keys.key(i.id, i.wrappedKey), "${i.id}:$col", b)
        } catch (e: Exception) {
            throw IOException("Identity database field authentication/decryption failed", e)
        }
        return try { String(plain, Charsets.UTF_8) } finally { plain.fill(0) }
    }
    fun loadPermanent(): List<Identity> {
        val out = ArrayList<Identity>()
        readableDatabase.rawQuery(
            "SELECT id,name,context_id,color,icon,locked,auto_lock,lock_seconds,keep_history,last_used,created,wrapped_key,sort_order,lock_method,pin_salt,pin_hash,pin_fails,pin_next,reauth_on_switch " +
                "FROM identities ORDER BY sort_order, created",
            null
        ).use { c ->
            while (c.moveToNext()) {
                out.add(
                    Identity(
                        id = c.getString(0), name = c.getString(1), temporary = false, contextId = c.getString(2),
                        color = c.getInt(3), icon = c.getString(4), locked = c.getInt(5) == 1, autoLock = c.getInt(6) == 1,
                        lockSeconds = c.getInt(7), keepHistory = c.getInt(8) == 1, closePolicy = "manual", ttlMinutes = 0,
                        lastUsed = c.getLong(9), created = c.getLong(10), wrappedKey = c.getBlob(11), sortOrder = c.getInt(12),
                        lockMethod = c.getString(13), pinSalt = if (c.isNull(14)) null else c.getBlob(14),
                        pinHash = if (c.isNull(15)) null else c.getBlob(15), pinFails = c.getInt(16), pinNext = c.getLong(17),
                        reauthOnSwitch = c.getInt(18) == 1,
                    )
                )
            }
        }
        return out
    }
    fun contextUsed(contextId: String): Boolean =
        readableDatabase.rawQuery("SELECT 1 FROM used_contexts WHERE context_id=?", arrayOf(contextId)).use { it.moveToFirst() }
    fun insert(i: Identity) {
        val db = writableDatabase
        db.beginTransaction()
        try {
            db.insertOrThrow("used_contexts", null, ContentValues().apply { put("context_id", i.contextId) })
            db.insertOrThrow("identities", null, ContentValues().apply {
                put("id", i.id); put("name", i.name); put("context_id", i.contextId); put("color", i.color)
                put("icon", i.icon); put("locked", if (i.locked) 1 else 0); put("auto_lock", if (i.autoLock) 1 else 0)
                put("lock_seconds", i.lockSeconds); put("keep_history", if (i.keepHistory) 1 else 0)
                put("last_used", i.lastUsed); put("created", i.created); put("wrapped_key", i.wrappedKey)
                put("sort_order", i.sortOrder); put("lock_method", i.lockMethod)
                put("pin_salt", i.pinSalt); put("pin_hash", i.pinHash)
                put("pin_fails", i.pinFails); put("pin_next", i.pinNext); put("reauth_on_switch", if (i.reauthOnSwitch) 1 else 0)
            })
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }
    fun update(i: Identity) {
        writableDatabase.update("identities", ContentValues().apply {
            put("name", i.name); put("color", i.color); put("icon", i.icon)
            put("locked", if (i.locked) 1 else 0); put("auto_lock", if (i.autoLock) 1 else 0)
            put("lock_seconds", i.lockSeconds); put("keep_history", if (i.keepHistory) 1 else 0)
            put("last_used", i.lastUsed); put("sort_order", i.sortOrder); put("lock_method", i.lockMethod)
            put("reauth_on_switch", if (i.reauthOnSwitch) 1 else 0)
        }, "id=?", arrayOf(i.id))
    }
    fun updatePin(i: Identity) {
        writableDatabase.update("identities", ContentValues().apply {
            put("lock_method", i.lockMethod); put("pin_salt", i.pinSalt); put("pin_hash", i.pinHash)
            put("pin_fails", i.pinFails); put("pin_next", i.pinNext)
        }, "id=?", arrayOf(i.id))
    }
    /** Writes every lock/PIN field in one SQLite statement so a partial lock transition cannot persist. */
    fun updateLockState(i: Identity) {
        val changed = writableDatabase.update("identities", ContentValues().apply {
            put("locked", if (i.locked) 1 else 0)
            put("auto_lock", if (i.autoLock) 1 else 0)
            put("lock_seconds", i.lockSeconds)
            put("lock_method", i.lockMethod)
            put("pin_salt", i.pinSalt)
            put("pin_hash", i.pinHash)
            put("pin_fails", i.pinFails)
            put("pin_next", i.pinNext)
            put("reauth_on_switch", if (i.reauthOnSwitch) 1 else 0)
        }, "id=?", arrayOf(i.id))
        if (changed != 1) throw IOException("Identity lock state could not be saved")
    }
    /** Records a context id of a temporary identity so it can never be handed out again. */
    fun markContextUsed(contextId: String) {
        writableDatabase.insertWithOnConflict("used_contexts", null, ContentValues().apply { put("context_id", contextId) },
            SQLiteDatabase.CONFLICT_IGNORE)
    }
    /** Atomically retires an old Gecko context and assigns a never-reused context to this identity. */
    fun rotateContext(i: Identity, newContextId: String) {
        val database = writableDatabase
        database.beginTransaction()
        try {
            if (!i.temporary) {
                val updated = database.update("identities", ContentValues().apply { put("context_id", newContextId) },
                    "id=?", arrayOf(i.id))
                if (updated != 1) throw IOException("Identity storage context could not be rotated")
            }
            database.insertWithOnConflict("used_contexts", null,
                ContentValues().apply { put("context_id", newContextId) }, SQLiteDatabase.CONFLICT_IGNORE)
            database.insertWithOnConflict("pending_wipe", null,
                ContentValues().apply { put("context_id", i.contextId) }, SQLiteDatabase.CONFLICT_IGNORE)
            database.setTransactionSuccessful()
        } finally {
            database.endTransaction()
        }
    }
    fun addPendingWipe(contextId: String) {
        writableDatabase.insertWithOnConflict("pending_wipe", null, ContentValues().apply { put("context_id", contextId) },
            SQLiteDatabase.CONFLICT_IGNORE)
    }
    fun removePendingWipe(contextId: String) {
        writableDatabase.delete("pending_wipe", "context_id=?", arrayOf(contextId))
    }
    fun pendingWipes(): List<String> {
        val out = ArrayList<String>()
        readableDatabase.rawQuery("SELECT context_id FROM pending_wipe", null).use { c -> while (c.moveToNext()) out.add(c.getString(0)) }
        return out
    }
    /** Cascades through tabs, bookmarks, history and permissions, and drops the only copy of the data key. */
    fun delete(id: String) {
        writableDatabase.delete("identities", "id=?", arrayOf(id))
        keys.forget(id)
    }
    fun deleteAll() {
        writableDatabase.delete("identities", null, null)
        keys.forgetAll()
    }
    fun replaceTabs(i: Identity, rows: List<TabRow>) {
        val db = writableDatabase
        db.beginTransaction()
        try {
            db.delete("identity_tabs", "identity_id=?", arrayOf(i.id))
            rows.forEachIndexed { pos, r ->
                db.insertOrThrow("identity_tabs", null, ContentValues().apply {
                    put("id", r.id); put("identity_id", i.id)
                    put("url", enc(i, "tab.url", r.url)); put("title", enc(i, "tab.title", r.title))
                    put("state", enc(i, "tab.state", r.state))
                    put("pinned", if (r.pinned) 1 else 0); put("position", pos); put("active", if (r.active) 1 else 0)
                })
            }
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }
    fun loadTabs(i: Identity): List<TabRow> {
        val out = ArrayList<TabRow>()
        readableDatabase.rawQuery(
            "SELECT id,url,title,pinned,active,state FROM identity_tabs WHERE identity_id=? ORDER BY position", arrayOf(i.id)
        ).use { c ->
            while (c.moveToNext()) {
                out.add(TabRow(c.getString(0), dec(i, "tab.url", c.getBlob(1)), dec(i, "tab.title", c.getBlob(2)), c.getInt(3) == 1, c.getInt(4) == 1,
                    dec(i, "tab.state", c.getBlob(5))))
            }
        }
        return out
    }
    fun addBookmark(i: Identity, url: String, title: String) {
        writableDatabase.insertOrThrow("identity_bookmarks", null, ContentValues().apply {
            put("identity_id", i.id); put("url", enc(i, "bm.url", url)); put("title", enc(i, "bm.title", title))
            put("created", System.currentTimeMillis())
        })
    }
    fun listBookmarks(i: Identity): String {
        val arr = JSONArray()
        readableDatabase.rawQuery(
            "SELECT id,url,title,created FROM identity_bookmarks WHERE identity_id=? ORDER BY created DESC", arrayOf(i.id)
        ).use { c ->
            while (c.moveToNext()) {
                arr.put(JSONObject().put("id", c.getLong(0)).put("url", dec(i, "bm.url", c.getBlob(1)))
                    .put("title", dec(i, "bm.title", c.getBlob(2))).put("created", c.getLong(3)))
            }
        }
        return arr.toString()
    }
    fun removeBookmark(i: Identity, rowId: Long) {
        writableDatabase.delete("identity_bookmarks", "id=? AND identity_id=?", arrayOf(rowId.toString(), i.id))
    }
    fun addReadingItem(i: Identity, url: String, title: String) {
        val k = keys.key(i.id, i.wrappedKey)
        val hash = keys.hmacHex(k, url)
        writableDatabase.insertWithOnConflict("identity_reading_list", null, ContentValues().apply {
            put("identity_id", i.id)
            put("url", enc(i, "read.url", url))
            put("title", enc(i, "read.title", title))
            put("url_hash", hash)
            put("saved", System.currentTimeMillis())
        }, SQLiteDatabase.CONFLICT_IGNORE)
    }
    fun listReadingItems(i: Identity): String {
        val arr = JSONArray()
        readableDatabase.rawQuery(
            "SELECT id,url,title,saved FROM identity_reading_list WHERE identity_id=? ORDER BY saved DESC", arrayOf(i.id)
        ).use { c ->
            while (c.moveToNext()) {
                arr.put(JSONObject().put("id", c.getLong(0))
                    .put("url", dec(i, "read.url", c.getBlob(1)))
                    .put("title", dec(i, "read.title", c.getBlob(2)))
                    .put("saved", c.getLong(3)))
            }
        }
        return arr.toString()
    }
    fun removeReadingItem(i: Identity, rowId: Long) {
        writableDatabase.delete("identity_reading_list", "id=? AND identity_id=?", arrayOf(rowId.toString(), i.id))
    }
    fun addHistory(i: Identity, url: String): Long {
        val db = writableDatabase
        val row = db.insertOrThrow("identity_history", null, ContentValues().apply {
            put("identity_id", i.id); put("url", enc(i, "h.url", url)); put("title", enc(i, "h.title", ""))
            put("visited", System.currentTimeMillis())
        })
        db.execSQL(
            "DELETE FROM identity_history WHERE identity_id=? AND id NOT IN " +
                "(SELECT id FROM identity_history WHERE identity_id=? ORDER BY id DESC LIMIT 500)",
            arrayOf(i.id, i.id)
        )
        return row
    }
    fun setHistoryTitle(i: Identity, rowId: Long, title: String) {
        writableDatabase.update("identity_history", ContentValues().apply { put("title", enc(i, "h.title", title)) },
            "id=? AND identity_id=?", arrayOf(rowId.toString(), i.id))
    }
    fun listHistory(i: Identity, limit: Int): String {
        val arr = JSONArray()
        readableDatabase.rawQuery(
            "SELECT id,url,title,visited FROM identity_history WHERE identity_id=? ORDER BY id DESC LIMIT ?",
            arrayOf(i.id, limit.toString())
        ).use { c ->
            while (c.moveToNext()) {
                arr.put(JSONObject().put("id", c.getLong(0)).put("url", dec(i, "h.url", c.getBlob(1)))
                    .put("title", dec(i, "h.title", c.getBlob(2))).put("visited", c.getLong(3)))
            }
        }
        return arr.toString()
    }
    fun clearHistory(i: Identity) {
        writableDatabase.delete("identity_history", "identity_id=?", arrayOf(i.id))
    }
    /** Clears history and saved tab state atomically while preserving bookmarks and identity settings. */
    fun clearBrowsingData(i: Identity) {
        val db = writableDatabase
        db.beginTransaction()
        try {
            db.delete("identity_history", "identity_id=?", arrayOf(i.id))
            db.delete("identity_tabs", "identity_id=?", arrayOf(i.id))
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }
    fun getPermission(i: Identity, origin: String, perm: String): Int? {
        val h = keys.hmacHex(keys.key(i.id, i.wrappedKey), origin)
        return readableDatabase.rawQuery(
            "SELECT value FROM identity_permissions WHERE identity_id=? AND origin_hash=? AND perm=?", arrayOf(i.id, h, perm)
        ).use { c -> if (c.moveToFirst()) c.getInt(0) else null }
    }
    fun setPermission(i: Identity, origin: String, perm: String, value: Int) {
        val k = keys.key(i.id, i.wrappedKey)
        writableDatabase.insertWithOnConflict("identity_permissions", null, ContentValues().apply {
            put("identity_id", i.id); put("origin_hash", keys.hmacHex(k, origin))
            put("origin", keys.seal(k, "${i.id}:perm.origin", origin.toByteArray(Charsets.UTF_8)))
            put("perm", perm); put("value", value)
        }, SQLiteDatabase.CONFLICT_REPLACE)
    }
    fun listPermissions(i: Identity): String {
        val arr = JSONArray()
        readableDatabase.rawQuery(
            "SELECT origin_hash,origin,perm,value FROM identity_permissions WHERE identity_id=?", arrayOf(i.id)
        ).use { c ->
            while (c.moveToNext()) {
                arr.put(JSONObject().put("key", c.getString(0)).put("origin", dec(i, "perm.origin", c.getBlob(1)))
                    .put("perm", c.getString(2)).put("value", c.getInt(3)))
            }
        }
        return arr.toString()
    }
    fun removePermission(i: Identity, originHash: String, perm: String) {
        writableDatabase.delete("identity_permissions", "identity_id=? AND origin_hash=? AND perm=?", arrayOf(i.id, originHash, perm))
    }
    fun logEvent(kind: String, identityId: String?, detail: String) {
        try {
            val db = writableDatabase
            db.insert("security_events", null, ContentValues().apply {
                put("ts", System.currentTimeMillis()); put("kind", kind); put("identity_id", identityId); put("detail", detail)
            })
            db.execSQL("DELETE FROM security_events WHERE id NOT IN (SELECT id FROM security_events ORDER BY id DESC LIMIT 200)")
        } catch (e: Exception) {
        }
    }
    fun listEvents(limit: Int): String {
        val arr = JSONArray()
        readableDatabase.rawQuery(
            "SELECT ts,kind,identity_id,detail FROM security_events ORDER BY id DESC LIMIT ?", arrayOf(limit.toString())
        ).use { c ->
            while (c.moveToNext()) {
                arr.put(JSONObject().put("ts", c.getLong(0)).put("kind", c.getString(1))
                    .put("identity", c.getString(2) ?: "").put("detail", c.getString(3)))
            }
        }
        return arr.toString()
    }
    fun clearEvents() {
        writableDatabase.delete("security_events", null, null)
    }
}
GHOSTLEAF_EOF
mkdir -p "android/app/src/test/kotlin/com/ghostleaf/ghostleaf"
cat > android/app/src/test/kotlin/com/ghostleaf/ghostleaf/DownloadPrivacyTest.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf

import org.junit.Assert.assertEquals
import org.junit.Test

class DownloadPrivacyTest {
    @Test fun stripsPathQueryAndFragmentFromDownloadOffer() {
        assertEquals(
            "https://example.com",
            safeDownloadDisplayOrigin("https://example.com/private/file.zip?token=secret#download")
        )
    }

    @Test fun preservesHttpSchemeForExistingConfirmationUi() {
        assertEquals("http://example.com", safeDownloadDisplayOrigin("http://example.com/file"))
    }

    @Test fun rejectsNonWebSchemesAndMalformedOrigins() {
        assertEquals("", safeDownloadDisplayOrigin("file:///data/local/tmp/file"))
        assertEquals("", safeDownloadDisplayOrigin("javascript:alert(1)"))
        assertEquals("", safeDownloadDisplayOrigin("https:///missing-host"))
    }
}
GHOSTLEAF_EOF
mkdir -p "android/app/src/test/kotlin/com/ghostleaf/ghostleaf"
cat > android/app/src/test/kotlin/com/ghostleaf/ghostleaf/ProbeConfidenceTest.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ProbeConfidenceTest {
    @Test fun mixedEvidenceFromDifferentOriginsDoesNotCombine() {
        val evidence = linkedMapOf<String, Set<String>>()
        evidence["site-one.example"] = setOf("beacon")
        for (i in 2..8) evidence["site-$i.example"] = setOf("script", "xmlhttprequest")
        assertFalse(probeQualifies(evidence, signal = true))
    }

    @Test fun sharedCdnScriptRequestsWithoutTrackerSignalDoNotQualify() {
        val evidence = (1..12).associate { "site-$it.example" to setOf("script", "xmlhttprequest") }
        assertFalse(probeQualifies(evidence, signal = false))
    }

    @Test fun suspiciousHostNeedsScriptEvidenceAcrossEightOrigins() {
        val seven = (1..7).associate { "site-$it.example" to setOf("xmlhttprequest") }
        val eight = seven + ("site-8.example" to setOf("script"))
        assertFalse(probeQualifies(seven, signal = true))
        assertTrue(probeQualifies(eight, signal = true))
    }

    @Test fun beaconEvidenceMustComeFromFiveDistinctOrigins() {
        val four = (1..4).associate { "site-$it.example" to setOf("beacon") }
        val five = four + ("site-5.example" to setOf("ping"))
        assertFalse(probeQualifies(four, signal = false))
        assertTrue(probeQualifies(five, signal = false))
    }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/kotlin/com/ghostleaf/ghostleaf/IdentityManager.kt)"
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/IdentityManager.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import android.content.Context
import java.security.MessageDigest
import java.security.SecureRandom
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.PBEKeySpec
/**
 * Owns every identity: permanent ones (persisted, encrypted) and temporary ones (memory only).
 * An identity is an independent browser environment: its own Gecko storage context, its own data key,
 * its own tabs, bookmarks, history, permissions and lock.
 */
class IdentityManager(private val ctx: Context, val db: IdentityDb, val keys: KeyVault) {
    private val map = LinkedHashMap<String, Identity>()
    private val unlocked = HashSet<String>()
    /** Identities whose encrypted tab state is being persisted before key eviction. */
    private val locking = HashSet<String>()
    /** Prevents navigation and asynchronous history/tab writes during a clear-data operation. */
    private val clearing = HashSet<String>()
    private val touched = HashMap<String, Long>()
    private val rnd = SecureRandom()
    /** Set by the tab manager: closes every live session of an identity. */
    var closeSessions: (String) -> Unit = {}
    var onLocked: (String) -> Unit = {}
    var onRemoved: (String) -> Unit = {}
    companion object {
        const val MAX_IDENTITIES = 24
        const val MAX_TEMPORARY = 8
        val POLICIES = setOf("manual", "lastTab", "appExit", "inactivity", "oneTime")
        val METHODS = setOf("none", "biometric", "device", "pin")
    }
    @Synchronized
    fun load() {
        map.clear()
        for (i in db.loadPermanent()) {
            map[i.id] = i
            if (i.locked) keys.lock(i.id) else keys.unlock(i.id)
        }
        if (map.isEmpty()) {
            val d = build("Personal", false, 0x10B981, "person", "manual", 0)
            db.insert(d)
            map[d.id] = d
        }
    }
    /**
     * Re-issues storage cleanup for every context whose deletion was requested.
     * GeckoView's clearDataForSessionContext API returns Unit, not a completion
     * result. Therefore a successful call only means the request was submitted;
     * it does NOT prove that disk cleanup has completed. Keep the durable markers
     * and retry on each runtime start instead of deleting them on a timer.
     */
    fun finishPendingWipes() {
        val rt = GeckoHost.get(ctx)
        for (contextId in db.pendingWipes()) {
            try {
                rt.storageController.clearDataForSessionContext(contextId)
            } catch (e: Exception) {
            }
        }
    }
    private fun newContextId(): String {
        while (true) {
            val b = ByteArray(16)
            rnd.nextBytes(b)
            val c = "gl_" + b.joinToString("") { "%02x".format(it) }
            if (!db.contextUsed(c)) return c
        }
    }
    @Synchronized
    fun rotateContextForClear(i: Identity): String {
        if (map[i.id] !== i) throw NativeError("NO_IDENTITY", "Unknown identity")
        val oldContext = i.contextId
        val newContext = newContextId()
        db.rotateContext(i, newContext)
        i.contextId = newContext
        return oldContext
    }
    private fun build(name: String, temporary: Boolean, color: Int, icon: String, policy: String, ttl: Int): Identity {
        val id = java.util.UUID.randomUUID().toString()
        val now = System.currentTimeMillis()
        return Identity(
            id = id, name = name, temporary = temporary, contextId = newContextId(), color = color, icon = icon,
            locked = false, autoLock = true, lockSeconds = 300, keepHistory = !temporary, closePolicy = policy,
            ttlMinutes = ttl, lastUsed = now, created = now, wrappedKey = keys.newWrappedKey(id), sortOrder = map.size,
        )
    }
    @Synchronized
    fun all(): List<Identity> = map.values.toList()
    @Synchronized
    fun find(id: String): Identity? = map[id]
    @Synchronized
    fun get(id: String): Identity = map[id] ?: throw NativeError("NO_IDENTITY", "Unknown identity")
    /** The one gate for everything that touches an identity's data: it must exist and be unlocked. */
    @Synchronized
    fun open(id: String): Identity {
        val i = get(id)
        if (clearing.contains(id)) throw NativeError("CLEARING", "This identity's browsing data is being cleared")
        if (isLocked(id)) throw NativeError("LOCKED", "This identity is locked")
        return i
    }
    @Synchronized
    fun isLocked(id: String): Boolean {
        val i = map[id] ?: return false
        return i.locked && !unlocked.contains(id)
    }
    @Synchronized
    fun isClearing(id: String): Boolean = clearing.contains(id)
    @Synchronized
    fun beginClear(id: String) {
        get(id)
        if (isLocked(id)) throw NativeError("LOCKED", "This identity is locked")
        if (!clearing.add(id)) throw NativeError("CLEARING", "This identity's browsing data is already being cleared")
    }
    @Synchronized
    fun completeClear(id: String) {
        clearing.remove(id)
    }
    @Synchronized
    fun touch(id: String) {
        touched[id] = System.currentTimeMillis()
        map[id]?.lastUsed = System.currentTimeMillis()
    }
    @Synchronized
    fun create(name: String, temporary: Boolean, color: Int, icon: String, policy: String, ttlMinutes: Int): Identity {
        val n = name.trim().take(40)
        if (n.isEmpty()) throw NativeError("BAD_NAME", "Give the identity a name")
        if (map.size >= MAX_IDENTITIES) throw NativeError("LIMIT", "Too many identities")
        if (temporary && map.values.count { it.temporary } >= MAX_TEMPORARY) throw NativeError("LIMIT", "Too many temporary identities")
        if (map.values.any { it.name.equals(n, true) && !it.temporary && !temporary }) throw NativeError("DUPLICATE", "That name is already used")
        val p = if (policy in POLICIES) policy else "manual"
        val ttl = if (p == "inactivity") ttlMinutes.coerceIn(1, 24 * 60).let { if (ttlMinutes <= 0) 30 else it } else 0
        val i = build(n, temporary, color, icon.take(16), p, ttl)
        if (temporary) {
            db.markContextUsed(i.contextId)
            db.addPendingWipe(i.contextId)
        } else {
            db.insert(i)
        }
        map[i.id] = i
        db.logEvent("identity_created", i.id, if (temporary) "temporary" else "permanent")
        return i
    }
    @Synchronized
    fun update(id: String, name: String?, color: Int?, icon: String?, keepHistory: Boolean?, policy: String?, ttlMinutes: Int?) {
        val i = open(id)
        if (name != null) {
            val n = name.trim().take(40)
            if (n.isEmpty()) throw NativeError("BAD_NAME", "Give the identity a name")
            i.name = n
        }
        if (color != null) i.color = color
        if (icon != null) i.icon = icon.take(16)
        if (keepHistory != null && !i.temporary) i.keepHistory = keepHistory
        if (i.temporary) {
            if (policy != null && policy in POLICIES) i.closePolicy = policy
            if (ttlMinutes != null && ttlMinutes > 0) i.ttlMinutes = ttlMinutes.coerceIn(1, 24 * 60)
        }
        if (!i.temporary) db.update(i)
    }
    /**
     * Deletes an identity and every trace of it. Permanent identities need their exact name typed:
     * nothing that holds a user's accounts is ever removed by a single stray tap.
     */
    fun delete(id: String, confirm: String?) {
        val i: Identity
        synchronized(this) {
            i = get(id)
            if (!i.temporary) {
                if (confirm == null || confirm.trim() != i.name) throw NativeError("CONFIRM", "Type the identity name to confirm")
                if (map.values.count { !it.temporary } <= 1) throw NativeError("LAST", "The last permanent identity cannot be deleted")
                if (isLocked(id)) throw NativeError("LOCKED", "Unlock this identity first")
            }
        }
        destroy(i, "deleted")
    }
    /**
     * Closes sessions, queues Gecko storage cleanup, removes identity rows and
     * forgets the in-memory data key. The context marker is retained because
     * GeckoView exposes no completion callback for clearDataForSessionContext.
     */
    fun destroy(i: Identity, why: String) {
        closeSessions(i.id)
        db.addPendingWipe(i.contextId)
        try {
            GeckoHost.peek()?.storageController?.clearDataForSessionContext(i.contextId)
        } catch (e: Exception) {
        }
        synchronized(this) {
            map.remove(i.id)
            unlocked.remove(i.id)
            touched.remove(i.id)
        }
        if (i.temporary) {
            keys.forget(i.id)
        } else {
            db.delete(i.id)
        }
        db.logEvent("identity_removed", null, why + (if (i.temporary) " (temporary)" else ""))
        onRemoved(i.id)
        EventHub.emit("identityRemoved", mapOf("identityId" to i.id, "reason" to why))
    }
    /** Stored form: version byte 2 followed by the Keystore HMAC of the PBKDF2 result. */
    private fun sealPin(pin: String, salt: ByteArray): ByteArray {
        val derived = hashPin(pin, salt)
        var peppered: ByteArray? = null
        return try {
            val candidate = keys.pepper(derived)
            peppered = candidate
            byteArrayOf(2) + candidate
        } finally {
            derived.fill(0)
            peppered?.fill(0)
        }
    }
    private fun matchesAndClear(candidate: ByteArray, expected: ByteArray): Boolean {
        return try { MessageDigest.isEqual(candidate, expected) } finally { candidate.fill(0) }
    }
    private fun hashPin(pin: String, salt: ByteArray, rounds: Int = 600_000): ByteArray {
        val chars = pin.toCharArray()
        val spec = PBEKeySpec(chars, salt, rounds, 256)
        try { return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded }
        finally { spec.clearPassword(); chars.fill('\u0000') }
    }
    @Synchronized
    fun setLock(id: String, method: String, pin: String?, autoLock: Boolean, lockSeconds: Int, reauth: Boolean) {
        val i = open(id)
        if (method !in METHODS) throw NativeError("BAD_METHOD", "Unknown lock method")
        if (method == "biometric" && !BiometricLock.biometricAvailable(ctx)) throw NativeError("NO_BIOMETRIC", "No fingerprint or face is enrolled on this device")
        if (method == "device" && !BiometricLock.credentialAvailable(ctx)) throw NativeError("NO_CREDENTIAL", "Set a screen lock on this device first")
        val old = listOf(i.lockMethod, i.locked, i.autoLock, i.lockSeconds, i.reauthOnSwitch,
            i.pinSalt, i.pinHash, i.pinFails, i.pinNext)
        try {
            if (method == "pin") {
                val p = pin ?: ""
                if (p.length < 6 || p.length > 32) throw NativeError("BAD_PIN", "Use 6 to 32 characters")
                val salt = ByteArray(16)
                rnd.nextBytes(salt)
                i.pinSalt = salt
                i.pinHash = sealPin(p, salt)
                i.pinFails = 0
                i.pinNext = 0
            } else {
                i.pinSalt = null
                i.pinHash = null
                i.pinFails = 0
                i.pinNext = 0
            }
            i.lockMethod = method
            i.locked = method != "none"
            i.autoLock = autoLock
            i.lockSeconds = lockSeconds.coerceIn(0, 24 * 3600)
            i.reauthOnSwitch = reauth
            if (!i.temporary) db.updateLockState(i)
        } catch (e: Exception) {
            val failedSalt = i.pinSalt
            val failedHash = i.pinHash
            val previousSalt = old[5] as ByteArray?
            val previousHash = old[6] as ByteArray?
            if (failedSalt !== previousSalt) failedSalt?.fill(0)
            if (failedHash !== previousHash) failedHash?.fill(0)
            i.lockMethod = old[0] as String
            i.locked = old[1] as Boolean
            i.autoLock = old[2] as Boolean
            i.lockSeconds = old[3] as Int
            i.reauthOnSwitch = old[4] as Boolean
            i.pinSalt = previousSalt
            i.pinHash = previousHash
            i.pinFails = old[7] as Int
            i.pinNext = old[8] as Long
            throw e
        }
        val previousSalt = old[5] as ByteArray?
        val previousHash = old[6] as ByteArray?
        if (previousSalt !== i.pinSalt) previousSalt?.fill(0)
        if (previousHash !== i.pinHash) previousHash?.fill(0)
        if (i.locked) unlocked.add(id) else unlocked.remove(id)
        keys.unlock(id)
        db.logEvent("lock_changed", id, method)
    }
    @Synchronized
    fun lock(id: String) {
        val i = map[id] ?: return
        if (!i.locked || locking.contains(id)) return
        val wasUnlocked = unlocked.remove(id)
        if (!wasUnlocked && isLocked(id)) return
        // Keep the identity closed while its tab state is persisted and its cached key is zeroed.
        locking.add(id)
        onLocked(id)
        EventHub.emit("identityLocked", mapOf("identityId" to id))
        db.logEvent("locked", id, "")
    }
    @Synchronized
    fun lockAll() {
        for (i in map.values.toList()) {
            if (i.temporary) continue
            val oldMethod = i.lockMethod
            val oldAutoLock = i.autoLock
            val oldSeconds = i.lockSeconds
            val oldLocked = i.locked
            val wasUnlocked = unlocked.contains(i.id)
            if (i.lockMethod == "none") {
                i.lockMethod = "device"
                i.autoLock = true
                i.lockSeconds = 0
            }
            // Ensure lock() sees an unlocked-set entry before the locked flag changes.
            if (!isLocked(i.id)) unlocked.add(i.id)
            i.locked = true
            try {
                db.updateLockState(i)
            } catch (e: Exception) {
                i.lockMethod = oldMethod
                i.autoLock = oldAutoLock
                i.lockSeconds = oldSeconds
                i.locked = oldLocked
                if (wasUnlocked) unlocked.add(i.id) else unlocked.remove(i.id)
                throw e
            }
            lock(i.id)
        }
    }
    /** Checks a PIN with exponential lockout after five wrong attempts. Returns normally only on success. */
    @Synchronized
    fun verifyPin(id: String, pin: String) {
        val i = get(id)
        if (locking.contains(id)) throw NativeError("LOCKING", "This identity is still being secured. Try again in a moment.")
        if (i.lockMethod != "pin") throw NativeError("BAD_METHOD", "This identity does not use a PIN")
        val now = System.currentTimeMillis()
        if (now < i.pinNext) throw NativeError("LOCKOUT", "Too many attempts. Try again in ${(i.pinNext - now) / 1000 + 1}s")
        val salt = i.pinSalt
        val want = i.pinHash
        var ok = false
    if (salt != null && want != null) {
        if (want.size == 33) {
            ok = matchesAndClear(sealPin(pin, salt), want)
        } else if (matchesAndClear(hashPin(pin, salt), want) || matchesAndClear(hashPin(pin, salt, 150_000), want)) {
            i.pinHash = sealPin(pin, salt)
            ok = true
        }
    }
        if (ok) {
            i.pinFails = 0
            i.pinNext = 0
            if (!i.temporary) db.updatePin(i)
            markUnlocked(id)
            return
        }
        i.pinFails += 1
        if (i.pinFails >= 5) {
            val wait = (30_000L shl (i.pinFails - 5).coerceAtMost(7)).coerceAtMost(3_600_000L)
            i.pinNext = now + wait
        }
        if (!i.temporary) db.updatePin(i)
        db.logEvent("unlock_failed", id, "pin")
        throw NativeError("WRONG_PIN", "Wrong PIN")
    }
    @Synchronized
    fun markUnlocked(id: String) {
        if (locking.contains(id)) {
            throw NativeError("LOCKING", "This identity is still being secured. Try again in a moment.")
        }
        unlocked.add(id)
        keys.unlock(id)
        touch(id)
        EventHub.emit("identityUnlocked", mapOf("identityId" to id))
        db.logEvent("unlocked", id, "")
    }
    /** Called after tab persistence and key eviction have both completed. */
    @Synchronized
    fun completeLock(id: String) {
        locking.remove(id)
    }
    /** Called when the app returns to the foreground and on a timer. */
    @Synchronized
    fun sweep(foregroundId: String?) {
        val now = System.currentTimeMillis()
        for (i in map.values.toList()) {
            if (i.locked && i.autoLock && unlocked.contains(i.id)) {
                val last = touched[i.id] ?: i.lastUsed
                if (now - last >= i.lockSeconds * 1000L) lock(i.id)
            }
        }
        for (i in map.values.toList()) {
            if (i.temporary && i.closePolicy == "inactivity") {
                val last = touched[i.id] ?: i.lastUsed
                if (now - last >= i.ttlMinutes * 60_000L) Io.ui { destroy(i, "inactivity") }
            }
        }
    }
    @Synchronized
    fun appBackgrounded() {
        for (i in map.values.toList()) {
            if (i.locked && i.autoLock && i.lockSeconds == 0) lock(i.id)
            if (i.temporary && i.closePolicy == "oneTime") Io.ui { destroy(i, "one-time identity left in the background") }
        }
    }
    fun destroyTemporary(onlyPolicy: String?, why: String) {
        for (i in all()) {
            if (i.temporary && (onlyPolicy == null || i.closePolicy == onlyPolicy)) destroy(i, why)
        }
    }
    fun toMap(i: Identity, tabCount: Int): Map<String, Any?> = mapOf(
        "id" to i.id, "name" to i.name, "temporary" to i.temporary, "color" to i.color, "icon" to i.icon,
        "locked" to i.locked, "isLocked" to isLocked(i.id), "lockMethod" to i.lockMethod, "autoLock" to i.autoLock,
        "lockSeconds" to i.lockSeconds, "keepHistory" to i.keepHistory, "closePolicy" to i.closePolicy,
        "ttlMinutes" to i.ttlMinutes, "lastUsed" to i.lastUsed, "created" to i.created, "reauthOnSwitch" to i.reauthOnSwitch,
        "tabCount" to tabCount, "fingerprint" to i.contextId.takeLast(6),
        "pinWaitMs" to (i.pinNext - System.currentTimeMillis()).coerceAtLeast(0L),
    )
}
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/kotlin/com/ghostleaf/ghostleaf/IntegrityChecker.kt)"
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/IntegrityChecker.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.os.Build
import android.os.Debug
import java.io.File
import java.net.InetSocketAddress
import java.net.Socket
import java.security.MessageDigest
/**
 * Best-effort tamper signals. None of these is a guarantee (a determined attacker on a rooted device can
 * hide from all of them); they raise the bar and let the app warn or, in strict mode, refuse to run.
 * Call from a background thread: the Frida probe opens a loopback socket.
 */
object IntegrityChecker {
    private val suPaths = listOf(
        "/system/bin/su", "/system/xbin/su", "/sbin/su", "/system/su", "/su/bin/su",
        "/data/local/xbin/su", "/data/local/bin/su", "/system/sd/xbin/su",
        "/system/app/Superuser.apk", "/system/app/SuperSU.apk", "/sbin/.magisk", "/data/adb/magisk",
    )
    private val hookMarkers = listOf("frida", "gum-js-loop", "linjector", "xposed", "lsposed", "substrate", "libriru")
    fun run(ctx: Context, expectedCert: String): Map<String, Any?> {
        val findings = ArrayList<String>()
        val rooted = suPaths.any { File(it).exists() } || (Build.TAGS?.contains("test-keys") == true)
        if (rooted) findings.add("Device appears to be rooted or running a test build")
        val hooked = detectHooks()
        if (hooked) findings.add("Hooking framework detected (Frida / Xposed / Substrate)")
        val debugger = Debug.isDebuggerConnected() || Debug.waitingForDebugger()
        if (debugger) findings.add("Debugger attached")
        val debuggable = (ctx.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        if (debuggable) findings.add("App was built as debuggable")
        val sha = signerSha256(ctx)
        val expected = expectedCert.replace(":", "").trim()
        val certOk: Boolean? = if (expected.isEmpty()) null else sha.equals(expected, ignoreCase = true)
        if (certOk == false) findings.add("Signing certificate does not match the official release (re-signed or modified APK)")
        return mapOf(
            "root" to rooted,
            "hooks" to hooked,
            "debugger" to debugger,
            "debuggable" to debuggable,
            "cert" to sha,
            "certOk" to certOk,
            "findings" to findings,
        )
    }
    private fun detectHooks(): Boolean {
        try {
            File("/proc/self/maps").useLines { lines ->
                if (lines.any { l -> val s = l.lowercase(); hookMarkers.any { m -> s.contains(m) } }) return true
            }
        } catch (e: Exception) {
        }
        try {
            Class.forName("de.robv.android.xposed.XposedBridge")
            return true
        } catch (e: Throwable) {
        }
        try {
            Socket().use { it.connect(InetSocketAddress("127.0.0.1", 27042), 150) }
            return true // frida-server default port is open
        } catch (e: Exception) {
        }
        return false
    }
    @Suppress("DEPRECATION")
    private fun signerSha256(ctx: Context): String {
        return try {
            val pm = ctx.packageManager
            val sig: Signature? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val si = pm.getPackageInfo(ctx.packageName, PackageManager.GET_SIGNING_CERTIFICATES).signingInfo
                when {
                    si == null -> null
                    si.hasMultipleSigners() -> si.apkContentsSigners.firstOrNull()
                    else -> si.signingCertificateHistory.lastOrNull()
                }
            } else {
                pm.getPackageInfo(ctx.packageName, PackageManager.GET_SIGNATURES).signatures?.firstOrNull()
            }
            if (sig == null) "" else MessageDigest.getInstance("SHA-256").digest(sig.toByteArray()).joinToString("") { "%02x".format(it) }
        } catch (e: Exception) {
            ""
        }
    }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/kotlin/com/ghostleaf/ghostleaf/KeyVault.kt)"
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/KeyVault.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import java.io.IOException
import java.security.KeyStore
import java.security.MessageDigest
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.Mac
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec
/**
 * Keystore-backed master key. It wraps one random AES-256 data key per identity, so deleting an identity
 * row destroys the only copy of the key that protects that identity's bookmarks, history and tab list.
 */
class KeyVault {
    companion object {
        private const val ALIAS = "ghostleaf_identity_master_v1"
        private const val TAG_BITS = 128
    }
    private val rng = SecureRandom()
    private val cache = HashMap<String, ByteArray>()
    private val lockedIds = HashSet<String>()
    private fun master(): SecretKey {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (ks.getKey(ALIAS, null) as? SecretKey)?.let { return it }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            try {
                return generate(true)
            } catch (e: Exception) {
            }
        }
        return generate(false)
    }
    private fun generate(strongBox: Boolean): SecretKey {
        val b = KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
        if (strongBox && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) b.setIsStrongBoxBacked(true)
        val g = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        g.init(b.build())
        return g.generateKey()
    }
    /** Creates a fresh data key and returns it wrapped (encrypted) by the master key. */
    fun newWrappedKey(identityId: String): ByteArray {
        val raw = ByteArray(32)
        rng.nextBytes(raw)
        try {
            val c = Cipher.getInstance("AES/GCM/NoPadding")
            c.init(Cipher.ENCRYPT_MODE, master())
            c.updateAAD("idkey:$identityId".toByteArray(Charsets.UTF_8))
            val ct = c.doFinal(raw)
            return c.iv + ct
        } finally {
            raw.fill(0)
        }
    }
    @Synchronized
    fun key(identityId: String, wrapped: ByteArray): SecretKeySpec {
        if (lockedIds.contains(identityId)) throw IOException("identity is locked")
        cache[identityId]?.let { return SecretKeySpec(it.copyOf(), "AES") }
        if (wrapped.size < 12 + 16) throw IOException("corrupt key")
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.DECRYPT_MODE, master(), GCMParameterSpec(TAG_BITS, wrapped.copyOfRange(0, 12)))
        c.updateAAD("idkey:$identityId".toByteArray(Charsets.UTF_8))
        val raw = c.doFinal(wrapped.copyOfRange(12, wrapped.size))
        try {
            cache[identityId] = raw.copyOf()
            return SecretKeySpec(raw, "AES")
        } finally {
            raw.fill(0)
        }
    }
    @Synchronized
    fun lock(identityId: String) {
        lockedIds.add(identityId)
        forget(identityId)
    }
    @Synchronized
    fun unlock(identityId: String) {
        lockedIds.remove(identityId)
    }
    @Synchronized
    fun forget(identityId: String) {
        cache.remove(identityId)?.fill(0)
    }
    @Synchronized
    fun forgetAll() {
        cache.values.forEach { it.fill(0) }
        cache.clear()
        lockedIds.clear()
    }
    fun seal(key: SecretKeySpec, aad: String, plain: ByteArray): ByteArray {
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.ENCRYPT_MODE, key)
        c.updateAAD(aad.toByteArray(Charsets.UTF_8))
        val ct = c.doFinal(plain)
        return c.iv + ct
    }
    fun open(key: SecretKeySpec, aad: String, blob: ByteArray): ByteArray {
        if (blob.size < 12 + 16) throw IOException("corrupt blob")
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(TAG_BITS, blob.copyOfRange(0, 12)))
        c.updateAAD(aad.toByteArray(Charsets.UTF_8))
        return c.doFinal(blob.copyOfRange(12, blob.size))
    }
    /** Deterministic keyed hash, used to look up a record without storing its plain text. */
    fun hmacHex(key: SecretKeySpec, text: String): String {
        val label = "hmac".toByteArray(Charsets.UTF_8)
        val encoded = key.encoded
        val seed = label + encoded
        val dk = try { MessageDigest.getInstance("SHA-256").digest(seed) } finally {
            label.fill(0); encoded.fill(0); seed.fill(0)
        }
        val input = text.toByteArray(Charsets.UTF_8)
        var digest: ByteArray? = null
        return try {
            val mac = Mac.getInstance("HmacSHA256")
            mac.init(SecretKeySpec(dk, "HmacSHA256"))
            val result = mac.doFinal(input)
            digest = result
            result.joinToString("") { "%02x".format(it) }
        } finally {
            digest?.fill(0)
            dk.fill(0)
            input.fill(0)
        }
    }
    /** HMAC with a key that never leaves the Android Keystore, so a copied database cannot be brute-forced elsewhere. */
    @Synchronized
    fun pepper(data: ByteArray): ByteArray {
        val alias = "ghostleaf_pin_pepper_v1"
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val k = (ks.getKey(alias, null) as? SecretKey) ?: KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_HMAC_SHA256, "AndroidKeyStore").run {
            init(KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_SIGN).build())
            generateKey()
        }
        return Mac.getInstance("HmacSHA256").run { init(k); doFinal(data) }
    }
    /** Destroys the master key: every wrapped identity key becomes permanently unreadable. */
    fun destroyMaster() {
        forgetAll()
        try {
            val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
            if (ks.containsAlias(ALIAS)) ks.deleteEntry(ALIAS)
        } catch (e: Exception) {
        }
    }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/kotlin/com/ghostleaf/ghostleaf/MainActivity.kt)"
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/MainActivity.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import android.content.Intent
import android.os.Bundle
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors
/**
 * Native URL safety policy. Keep this in Kotlin so GeckoView navigation is protected
 * even if Flutter UI checks are bypassed or unavailable.
 */
internal object GhostleafNetworkPolicy {
    private val brands = setOf(
        "paypal", "google", "facebook", "instagram", "whatsapp", "amazon", "apple", "microsoft",
        "netflix", "binance", "coinbase", "metamask", "hdfcbank", "icicibank", "onlinesbi",
        "axisbank", "kotak", "paytm", "phonepe", "flipkart", "linkedin", "outlook", "telegram",
        "chase", "wellsfargo", "bankofamerica", "citibank", "github", "yahoo", "icloud", "adobe",
        "ebay", "spotify", "youtube"
    )
    private val riskyTlds = setOf(
        "zip", "mov", "xyz", "top", "tk", "ml", "ga", "cf", "gq", "click", "link", "support",
        "loan", "download", "stream", "win", "bid", "cam", "icu", "buzz", "monster"
    )
    private val lureWords = listOf(
        "login", "signin", "verify", "secure", "account", "update", "wallet", "bank", "support",
        "billing", "confirm", "recover", "unlock", "refund", "claim", "reward", "kyc"
    )
    private fun parseLegacyIpv4(host: String): Long? {
        if (!host.matches(Regex("(?i)^(?:0x[0-9a-f]+|0[0-7]*|[0-9]+)(?:\\.(?:0x[0-9a-f]+|0[0-7]*|[0-9]+)){0,3}$"))) return null
        val parts = host.split(".")
        if (parts.size !in 1..4) return null
        fun number(part: String): Long? = try {
            when {
                part.startsWith("0x", true) -> part.substring(2).toLong(16)
                part.length > 1 && part.startsWith("0") -> part.substring(1).ifEmpty { "0" }.toLong(8)
                else -> part.toLong(10)
            }
        } catch (_: Exception) { null }
        val values = parts.map { number(it) ?: return null }
        if (values.dropLast(1).any { it !in 0..255 }) return null
        val finalBits = 8 * (5 - parts.size)
        val finalMax = (1L shl finalBits) - 1L
        if (values.last() !in 0..finalMax) return null
        var out = 0L
        for (v in values.dropLast(1)) out = (out shl 8) or v
        return (out shl finalBits) or values.last()
    }
    private fun privateV4(ip: Long): Boolean {
        val a = ((ip ushr 24) and 255).toInt()
        val b = ((ip ushr 16) and 255).toInt()
        val c = ((ip ushr 8) and 255).toInt()
        return a == 0 || a == 10 || a == 127 || a >= 224 ||
            (a == 100 && b in 64..127) || (a == 169 && b == 254) ||
            (a == 172 && b in 16..31) || (a == 192 && b == 168) ||
            (a == 192 && b == 0 && c == 0) || (a == 192 && b == 0 && c == 2) ||
            (a == 198 && b in 18..19) || (a == 198 && b == 51 && c == 100) ||
            (a == 203 && b == 0 && c == 113)
    }
    fun isPrivateHost(rawHost: String): Boolean {
        val h = rawHost.lowercase().trim().trim('[', ']').trimEnd('.')
        if (h.contains('%')) return true
        if (h.isEmpty() || h == "localhost" || h.endsWith(".localhost") || h.endsWith(".local") ||
            h.endsWith(".internal") || h.endsWith(".lan") || h.endsWith(".home.arpa") ||
            h.endsWith(".intranet")) return true
        if (!h.contains(':')) {
            val numeric = parseLegacyIpv4(h)
            if (numeric != null) return privateV4(numeric)
            if (h.matches(Regex("^[0-9.]+$")) || h.startsWith("0x")) return true
            return false
        }
        val bytes = try { java.net.InetAddress.getByName(h).address } catch (_: Exception) { return true }
        if (bytes.size != 16) return true
        val ip = try { java.net.InetAddress.getByAddress(bytes) } catch (_: Exception) { return true }
        if (ip.isAnyLocalAddress || ip.isLoopbackAddress || ip.isLinkLocalAddress ||
            ip.isSiteLocalAddress || ip.isMulticastAddress) return true
        if (bytes.take(10).all { it == 0.toByte() } && bytes[10] == 0xff.toByte() && bytes[11] == 0xff.toByte()) {
            val v4 = bytes.takeLast(4).fold(0L) { acc, byte -> (acc shl 8) or (byte.toInt() and 255).toLong() }
            return privateV4(v4)
        }
        if (bytes.take(12).all { it == 0.toByte() }) return true // deprecated IPv4-compatible ::/96
        val nat64WellKnown = bytes[0] == 0x00.toByte() && bytes[1] == 0x64.toByte() &&
            bytes[2] == 0xff.toByte() && bytes[3] == 0x9b.toByte()
        val nat64Local = bytes[0] == 0x00.toByte() && bytes[1] == 0x64.toByte() &&
            bytes[2] == 0xff.toByte() && bytes[3] == 0x9b.toByte() && bytes[4] == 0x00.toByte() &&
            bytes[5] == 0x01.toByte()
        if (nat64WellKnown || nat64Local) {
            val v4 = bytes.takeLast(4).fold(0L) { acc, byte -> (acc shl 8) or (byte.toInt() and 255).toLong() }
            return privateV4(v4) || nat64Local
        }
        val first = bytes[0].toInt() and 255
        val second = bytes[1].toInt() and 255
        if (first == 0x20 && second == 0x02) return true // 6to4 transition addresses
        if (first == 0x20 && second == 0x01 && bytes[2] == 0.toByte() && bytes[3] == 0.toByte()) return true // Teredo
        return (first and 0xfe) == 0xfc || first == 0xff
    }
    fun phishingReasons(rawHost: String): List<String> {
        val host = try { java.net.IDN.toASCII(rawHost.lowercase(), java.net.IDN.USE_STD3_ASCII_RULES) }
            catch (_: Exception) { rawHost.lowercase() }
        val labels = host.split('.').filter { it.isNotBlank() }
        if (labels.isEmpty()) return emptyList()
        val baseLabel = labels[(labels.size - 2).coerceAtLeast(0)]
        val tld = labels.last()
        val reasons = mutableListOf<String>()
        // A brand in a label to the left of the registrable-looking base is a common
        // deceptive-host pattern (for example, paypal.com.attacker.example).
        val brandInSubdomain = labels.dropLast(2).firstOrNull { part ->
            brands.any { brand -> part.contains(brand) }
        }
        if (brandInSubdomain != null) {
            reasons.add("A known brand name appears in a subdomain of an unrelated website.")
        }
        // Also catch brand tokens combined with extra words in the base label.
        val embeddedBrand = brands.firstOrNull { brand ->
            baseLabel != brand && baseLabel.split("-").contains(brand)
        }
        if (embeddedBrand != null) {
            reasons.add("The domain combines a known brand name with additional words.")
        }
        if (labels.any { it.startsWith("xn--") }) reasons.add("The address contains an internationalised domain label that may imitate another site.")
        fun normalizeLookalike(value: String) = value.replace("0", "o").replace("1", "l")
            .replace("3", "e").replace("5", "s").replace("rn", "m").replace("vv", "w")
        val normalized = normalizeLookalike(baseLabel.replace("-", ""))
        val exactBrand = brands.firstOrNull { it == baseLabel }
        if (exactBrand != null && tld in riskyTlds) {
            reasons.add("The domain uses a well-known brand name with an unusual top-level domain.")
        } else {
            val lookalike = brands.firstOrNull { brand ->
                (normalized == brand && baseLabel != brand && baseLabel.length >= 5) ||
                    baseLabel.split("-").any { token -> token != brand && normalizeLookalike(token) == brand }
            }
            if (lookalike != null) reasons.add("The domain spelling resembles the known brand $lookalike.")
            val likelyOfficialBrandDomain = brands.any { baseLabel == it } && tld in setOf("com", "in", "org", "net")
            if (!likelyOfficialBrandDomain && brands.any { host.contains(it) } && lureWords.any { host.contains(it) }) {
                reasons.add("The address combines a brand name with account or verification wording.")
            }
        }
        return reasons.distinct()
    }
}
class MainActivity : FlutterFragmentActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private lateinit var vault: VaultManager
    private var core: Core? = null
    private var fullscreenRequestedOrientation: Int? = null
    private var pendingExportId: String? = null
    private var pendingExportResult: MethodChannel.Result? = null
    override fun onCreate(savedInstanceState: Bundle?) {
        CrashDiagnostics.init(this)
        val previousHandler = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, error ->
            CrashDiagnostics.record("uncaught_exception_thread_" + thread.name, error)
            /* The platform uncaught-exception handler remains responsible for crash reporting. */
            if (previousHandler != null) previousHandler.uncaughtException(thread, error)
            else android.os.Process.killProcess(android.os.Process.myPid())
        }
        if (GeckoHost.flag(this, "screenshotProtection", true)) {
            window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
        super.onCreate(savedInstanceState)
        window.decorView.filterTouchesWhenObscured = true
    window.decorView.importantForAutofill = android.view.View.IMPORTANT_FOR_AUTOFILL_NO_EXCLUDE_DESCENDANTS
    if (android.os.Build.VERSION.SDK_INT >= 31) window.setHideOverlayWindows(true)
    }
    private var appLocked = true
    private var authRunning = false
    private fun showContent(visible: Boolean) {
        findViewById<android.view.View>(android.R.id.content)?.visibility =
            if (visible) android.view.View.VISIBLE else android.view.View.INVISIBLE
    }
    override fun onResume() {
        super.onResume()
        if (!appLocked) return
        val secure = (getSystemService(android.content.Context.KEYGUARD_SERVICE) as android.app.KeyguardManager).isDeviceSecure
        if (!secure || !GeckoHost.flag(this, "appLock", true)) { appLocked = false; showContent(true); return }
        showContent(false)
        if (authRunning) return
        authRunning = true
        try {
            BiometricLock.prompt(this, "Unlock GhostLeaf", true) { ok ->
                authRunning = false
                if (ok) { appLocked = false; showContent(true) } else moveTaskToBack(true)
            }
        } catch (e: Exception) {
            authRunning = false
            moveTaskToBack(true)
        }
    }
    override fun onStop() {
        super.onStop()
        if (!authRunning && !isChangingConfigurations) { appLocked = true; showContent(false) }
    }
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        vault = VaultManager(applicationContext)
        core = Core(this).also { it.attach(flutterEngine) }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ghostleaf/native")
            .setMethodCallHandler { call, result -> handle(call, result) }
    }
    @Suppress("DEPRECATION")
    fun launchWebFilePicker(intent: Intent) {
        startActivityForResult(intent, REQ_WEB_FILE)
    }
    fun setBrowserFullscreen(enabled: Boolean) {
        if (enabled) {
            if (fullscreenRequestedOrientation == null) {
                fullscreenRequestedOrientation = requestedOrientation
                requestedOrientation = android.content.pm.ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
            }
        } else {
            val previous = fullscreenRequestedOrientation
            fullscreenRequestedOrientation = null
            if (previous != null) requestedOrientation = previous
        }
        if (android.os.Build.VERSION.SDK_INT >= 30) {
            val bars = android.view.WindowInsets.Type.statusBars() or android.view.WindowInsets.Type.navigationBars()
            val controller = window.insetsController
            if (controller != null) {
                if (enabled) {
                    controller.systemBarsBehavior = android.view.WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
                    controller.hide(bars)
                } else {
                    controller.show(bars)
                }
            }
        } else {
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility = if (enabled) (
                android.view.View.SYSTEM_UI_FLAG_FULLSCREEN or
                android.view.View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or
                android.view.View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY or
                android.view.View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or
                android.view.View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION or
                android.view.View.SYSTEM_UI_FLAG_LAYOUT_STABLE
            ) else android.view.View.SYSTEM_UI_FLAG_VISIBLE
        }
    }
    private fun tempDir(): File = File(cacheDir, "gl_dl").apply { mkdirs() }
    /** Runs [block] off the UI thread and reports back on it. */
    private fun async(result: MethodChannel.Result, block: () -> Any?) {
        worker.execute {
            try {
                val r = block()
                runOnUiThread { result.success(r) }
            } catch (e: HashMismatchException) {
                runOnUiThread { result.error("HASH_MISMATCH", "SHA-256 does not match", null) }
            } catch (e: Exception) {
                runOnUiThread { result.error("NATIVE_ERROR", e.message ?: e.javaClass.simpleName, null) }
            }
        }
    }
    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "tempDir" -> result.success(tempDir().absolutePath)
            "readDiagnostics" -> result.success(CrashDiagnostics.read(this))
            "availableSpace" -> result.success(android.os.StatFs(cacheDir.absolutePath).availableBytes)
            "setScreenshotProtection" -> {
                val enabled = call.argument<Boolean>("enabled") ?: true
                if (enabled) window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
                else window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                result.success(null)
            }
            "purgeTemp" -> async(result) {
                tempDir().listFiles()?.forEach { it.delete() }
                null
            }
            "purgeStaleTemp" -> async(result) {
                val dir = tempDir()
                val entries = dir.listFiles() ?: throw IOException("Could not inspect temporary download storage")
                for (entry in entries) {
                    if (!entry.deleteRecursively() || entry.exists()) {
                        throw IOException("Could not remove stale plaintext download data")
                    }
                }
                null
            }
            "vaultList" -> async(result) { vault.listJson() }
            "vaultImport" -> async(result) {
                vault.importFile(
                    call.argument<String>("path") ?: "",
                    call.argument<String>("name") ?: "file",
                    call.argument<String>("mime") ?: "application/octet-stream",
                    call.argument<String>("expected") ?: "",
                )
            }
            "vaultDelete" -> async(result) {
                vault.delete(call.argument<String>("id") ?: "")
                null
            }
            "vaultWipe" -> async(result) {
                vault.wipeAll()
                null
            }
            "blobGet" -> async(result) { vault.blobGet(call.argument<String>("name") ?: "") }
            "blobPut" -> async(result) {
                vault.blobPut(call.argument<String>("name") ?: "", call.argument<String>("json") ?: "")
                null
            }
            "vaultRead" -> async(result) {
                vault.readEntry(call.argument<String>("id") ?: "", call.argument<Int>("max") ?: 0)
            }
            "vaultExport" -> startExport(call.argument<String>("id") ?: "", result)
            "privateDnsMode" -> result.success(
                Settings.Global.getString(contentResolver, "private_dns_mode") ?: "unknown"
            )
            "openNetworkSettings" -> {
                startActivity(Intent(Settings.ACTION_WIRELESS_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                result.success(null)
            }
            "integrity" -> async(result) { IntegrityChecker.run(applicationContext, call.argument<String>("expected") ?: "") }
            else -> result.notImplemented()
        }
    }
    private fun startExport(id: String, result: MethodChannel.Result) {
        if (pendingExportResult != null) {
            result.error("BUSY", "Another export is in progress", null)
            return
        }
        pendingExportId = id
        pendingExportResult = result
        worker.execute {
            val name = try { vault.entryName(id) } catch (e: Exception) { "file" }
            val mime = try { vault.entryMime(id) } catch (e: Exception) { "application/octet-stream" }
            runOnUiThread {
                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = mime
                    putExtra(Intent.EXTRA_TITLE, name)
                }
                @Suppress("DEPRECATION")
                startActivityForResult(intent, REQ_EXPORT)
            }
        }
    }
    fun requestMediaNotificationPermissionIfNeeded() {
        if (android.os.Build.VERSION.SDK_INT < 33 ||
            checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) ==
                android.content.pm.PackageManager.PERMISSION_GRANTED) return
        val prefs = getSharedPreferences("ghostleaf_media_permissions", MODE_PRIVATE)
        if (prefs.getBoolean("mediaNotificationAsked", false)) return
        prefs.edit().putBoolean("mediaNotificationAsked", true).apply()
        requestPermissions(
            arrayOf(android.Manifest.permission.POST_NOTIFICATIONS),
            REQ_MEDIA_NOTIFICATIONS,
        )
    }
    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQ_WEB_FILE) {
            core?.onWebFilePickerResult(resultCode, data)
            return
        }
        if (requestCode == REQ_WEB_SHARE) {
            SharePromptHolder.abortPending()
            return
        }
        if (requestCode != REQ_EXPORT) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val res = pendingExportResult
        val id = pendingExportId
        pendingExportResult = null
        pendingExportId = null
        val uri = data?.data
        if (res == null || id == null) return
        if (resultCode != RESULT_OK || uri == null) {
            res.success(false)
            return
        }
        worker.execute {
            try {
                contentResolver.openOutputStream(uri, "w")?.use { vault.exportTo(id, it) }
                    ?: throw java.io.IOException("cannot open destination")
                runOnUiThread { res.success(true) }
            } catch (e: Exception) {
                runOnUiThread { res.error("EXPORT_FAILED", e.message ?: "export failed", null) }
            }
        }
    }
    override fun onDestroy() {
        core?.onDestroy(isFinishing)
        worker.shutdown()
        super.onDestroy()
    }
    companion object {
        private const val REQ_EXPORT = 7101
        const val REQ_WEB_FILE = 7102
        const val REQ_WEB_SHARE = 7103
        const val REQ_MEDIA_NOTIFICATIONS = 7104
    }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/kotlin/com/ghostleaf/ghostleaf/PipSessionHolder.kt)"
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/PipSessionHolder.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import java.lang.ref.WeakReference
import org.mozilla.geckoview.GeckoSession
/** Owns the source/clone relationship for the single GeckoView PiP window. UI-thread only. */
object PipSessionHolder {
    var session: GeckoSession? = null
    var sourceSession: GeckoSession? = null
    var activeActivity: WeakReference<PictureInPictureActivity>? = null
    fun getActiveActivity(): PictureInPictureActivity? = activeActivity?.get()
    fun take(): GeckoSession? {
        val value = session
        session = null
        return value
    }
    fun clearSource(source: GeckoSession) {
        if (sourceSession === source) sourceSession = null
    }
    @androidx.annotation.OptIn(markerClass = [org.mozilla.geckoview.ExperimentalGeckoViewApi::class])
    fun releaseSource(source: GeckoSession) {
        clearSource(source)
        try {
            val shouldDeactivate = source.getSessionPictureInPicture().setKeepActive(false)
            if (shouldDeactivate) source.setActive(false)
        } catch (_: Exception) {
        }
    }
    @androidx.annotation.OptIn(markerClass = [org.mozilla.geckoview.ExperimentalGeckoViewApi::class])
    fun closeWindowFor(source: GeckoSession) {
        if (sourceSession !== source) return
        clearSource(source)
        val window = getActiveActivity()
        if (window != null && window.isShowingSource(source)) window.closeForGecko()
        val pending = session
        session = null
        try { pending?.close() } catch (_: Exception) { }
        releaseSource(source)
    }
}
GHOSTLEAF_EOF
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/PictureInPictureActivity.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import android.app.Activity
import android.app.PictureInPictureParams
import android.content.Intent
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.util.Rational
import android.view.ViewGroup
import android.view.WindowManager
import org.mozilla.geckoview.GeckoSession
import org.mozilla.geckoview.GeckoView
/** Dedicated protected Android PiP window for a cloned Gecko video session. */
@androidx.annotation.OptIn(markerClass = [org.mozilla.geckoview.ExperimentalGeckoViewApi::class])
class PictureInPictureActivity : Activity() {
    private lateinit var geckoView: GeckoView
    private var pipSession: GeckoSession? = null
    private var sourceSession: GeckoSession? = null
    private var hasEnteredPip = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (GeckoHost.flag(this, "screenshotProtection", true)) {
            window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        }
        geckoView = GeckoView(this).apply {
            layoutParams = ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        }
        setContentView(geckoView)
        PipSessionHolder.activeActivity = java.lang.ref.WeakReference(this)
        val session = PipSessionHolder.take()
        if (session == null) {
            finish()
            return
        }
        attachSession(session)
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        PipSessionHolder.take()?.let { adoptSession(it) }
    }

    fun isShowingSource(source: GeckoSession): Boolean = sourceSession === source

    /** Gecko requested closure; do not send a second exit notification from onDestroy. */
    fun closeForGecko() {
        sourceSession = null
        finish()
    }

    fun adoptSession(session: GeckoSession) {
        if (isFinishing) {
            try { session.close() } catch (_: Exception) { }
            return
        }
        val previous = sourceSession
        val next = PipSessionHolder.sourceSession
        sourceSession = null
        if (previous != null && previous !== next) {
            try { previous.getSessionPictureInPicture().exit() } catch (_: Exception) { }
            PipSessionHolder.releaseSource(previous)
        }
        releaseClone()
        attachSession(session)
    }

    private fun attachSession(session: GeckoSession) {
        pipSession = session
        sourceSession = PipSessionHolder.sourceSession
        sourceSession?.getSessionPictureInPicture()?.setKeepActive(true)
        geckoView.setSession(session)
        session.loadUri("about:blank")
    }

    private fun releaseClone() {
        val current = pipSession ?: return
        try { geckoView.releaseSession() } catch (_: Exception) { }
        try { current.close() } catch (_: Exception) { }
        pipSession = null
    }

    private fun releaseSession() {
        val source = sourceSession
        sourceSession = null
        if (source != null) {
            PipSessionHolder.clearSource(source)
            try { source.getSessionPictureInPicture().exit() } catch (_: Exception) { }
            PipSessionHolder.releaseSource(source)
        }
        releaseClone()
    }

    override fun onResume() {
        super.onResume()
        if (!hasEnteredPip) {
            hasEnteredPip = true
            if (Build.VERSION.SDK_INT >= 26 &&
                packageManager.hasSystemFeature(android.content.pm.PackageManager.FEATURE_PICTURE_IN_PICTURE)) {
                val params = PictureInPictureParams.Builder()
                    .setAspectRatio(Rational(16, 9))
                    .build()
                if (!enterPictureInPictureMode(params)) finish()
            } else {
                finish()
            }
        }
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        if (!isInPictureInPictureMode && hasEnteredPip) finish()
    }

    override fun onDestroy() {
        releaseSession()
        if (PipSessionHolder.getActiveActivity() === this) PipSessionHolder.activeActivity = null
        PipSessionHolder.session = null
        super.onDestroy()
    }
}
GHOSTLEAF_EOF
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/SharePromptHolder.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import org.mozilla.geckoview.GeckoResult
import org.mozilla.geckoview.GeckoSession
/** Completes Gecko Web Share prompts from the Android Sharesheet's chosen-target callback. UI-thread only. */
object SharePromptHolder {
    private data class PendingShare(
        val token: String,
        val prompt: GeckoSession.PromptDelegate.SharePrompt,
        val result: GeckoResult<GeckoSession.PromptDelegate.PromptResponse>,
    )
    private var pending: PendingShare? = null

    fun launch(
        activity: MainActivity,
        prompt: GeckoSession.PromptDelegate.SharePrompt,
        result: GeckoResult<GeckoSession.PromptDelegate.PromptResponse>,
    ) {
        abortPending()
        val text = prompt.text?.take(4096)?.takeIf { it.isNotBlank() }
        val url = prompt.uri?.takeIf {
            it.length <= 4096 && (it.startsWith("https://", true) || it.startsWith("http://", true))
        }
        val payload = listOfNotNull(text, url).joinToString("\n").take(8192)
        if (payload.isBlank()) {
            result.complete(prompt.confirm(GeckoSession.PromptDelegate.SharePrompt.Result.FAILURE))
            return
        }
        val token = java.util.UUID.randomUUID().toString()
        pending = PendingShare(token, prompt, result)
        val callback = Intent(activity, ShareChooserReceiver::class.java).apply {
            action = "com.ghostleaf.ghostleaf.SHARE_CHOSEN"
            putExtra("shareToken", token)
        }
        // The Sharesheet must fill in the chosen target; this explicit, non-exported receiver therefore requires a mutable callback on Android 12+.
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0)
        try {
            val callbackIntent = PendingIntent.getBroadcast(activity, token.hashCode(), callback, flags)
            val send = Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_TEXT, payload)
            }
            val chooser = Intent.createChooser(send, "Share from GhostLeaf", callbackIntent.intentSender)
            activity.startActivityForResult(chooser, MainActivity.REQ_WEB_SHARE)
        } catch (_: Exception) {
            complete(token, GeckoSession.PromptDelegate.SharePrompt.Result.FAILURE)
        }
    }

    fun onChosen(token: String, selected: Boolean) {
        complete(
            token,
            if (selected) GeckoSession.PromptDelegate.SharePrompt.Result.SUCCESS
            else GeckoSession.PromptDelegate.SharePrompt.Result.FAILURE,
        )
    }

    private fun complete(token: String, outcome: Int) {
        val current = pending ?: return
        if (current.token != token) return
        pending = null
        current.result.complete(current.prompt.confirm(outcome))
    }

    fun abortPending() {
        val current = pending ?: return
        pending = null
        current.result.complete(current.prompt.confirm(GeckoSession.PromptDelegate.SharePrompt.Result.ABORT))
    }
}

class ShareChooserReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val token = intent.getStringExtra("shareToken") ?: return
        val selected = if (Build.VERSION.SDK_INT >= 33) {
            intent.getParcelableExtra(Intent.EXTRA_CHOSEN_COMPONENT, ComponentName::class.java) != null
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra<ComponentName>(Intent.EXTRA_CHOSEN_COMPONENT) != null
        }
        SharePromptHolder.onChosen(token, selected)
    }
}
GHOSTLEAF_EOF
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/MediaPlaybackService.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.session.PlaybackState
import android.media.session.MediaSession
import android.os.Build
import android.os.IBinder
import android.content.pm.ServiceInfo
import org.mozilla.geckoview.GeckoSession

/** Keeps ordinary-identity Gecko media alive when the browser Activity is backgrounded. */
object MediaPlaybackController {
    @Volatile var owner: GeckoSession? = null
        private set
    @Volatile var geckoMedia: org.mozilla.geckoview.MediaSession? = null
        private set
    @Volatile var title: String = "GhostLeaf audio"
        private set
    @Volatile var artist: String = ""
        private set
    @Volatile var album: String = ""
        private set
    @Volatile var playing: Boolean = false
        private set
    @Volatile var positionMs: Long = 0L
        private set
    @Volatile var durationMs: Long = 0L
        private set
    @Volatile var playbackRate: Float = 1f
        private set
    var service: MediaPlaybackService? = null

    fun bind(session: GeckoSession, media: org.mozilla.geckoview.MediaSession, allowBackground: Boolean) {
        if (owner != null && owner !== session) {
            try { geckoMedia?.pause() } catch (_: Exception) { }
            playing = false
            service?.stopPlayback()
        }
        owner = session
        geckoMedia = media
        if (!allowBackground) {
            playing = false
            service?.stopPlayback()
        }
    }

    fun start(context: Context, session: GeckoSession, media: org.mozilla.geckoview.MediaSession, allowBackground: Boolean) {
        bind(session, media, allowBackground)
        playing = true
        if (!allowBackground) return
        try {
            val intent = Intent(context, MediaPlaybackService::class.java).setAction(MediaPlaybackService.ACTION_UPDATE)
            if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(intent) else context.startService(intent)
        } catch (_: Exception) {
            // Gecko playback may continue even if Android refuses a foreground-service start.
        }
    }

    fun pause(context: Context, session: GeckoSession) {
        if (owner !== session) return
        playing = false
        service?.refreshNotification()
    }

    fun updateMetadata(session: GeckoSession, meta: org.mozilla.geckoview.MediaSession.Metadata) {
        if (owner !== session) return
        title = meta.title?.take(160)?.ifBlank { "GhostLeaf audio" } ?: "GhostLeaf audio"
        artist = meta.artist?.take(160).orEmpty()
        album = meta.album?.take(160).orEmpty()
        service?.refreshNotification()
    }

    fun updatePosition(session: GeckoSession, state: org.mozilla.geckoview.MediaSession.PositionState) {
        if (owner !== session) return
        positionMs = if (state.position.isFinite()) (state.position * 1000.0).toLong().coerceAtLeast(0L) else 0L
        durationMs = if (state.duration.isFinite()) (state.duration * 1000.0).toLong().coerceAtLeast(0L) else 0L
        playbackRate = if (state.playbackRate.isFinite()) state.playbackRate.toFloat() else 1f
        service?.refreshPlaybackState()
    }

    fun stopFor(context: Context, session: GeckoSession) {
        if (owner !== session) return
        owner = null
        geckoMedia = null
        playing = false
        positionMs = 0L
        durationMs = 0L
        title = "GhostLeaf audio"
        artist = ""
        album = ""
        service?.stopPlayback()
        try { context.stopService(Intent(context, MediaPlaybackService::class.java)) } catch (_: Exception) { }
    }
}

class MediaPlaybackService : Service() {
    companion object {
        const val ACTION_UPDATE = "com.ghostleaf.ghostleaf.MEDIA_UPDATE"
        const val ACTION_PLAY = "com.ghostleaf.ghostleaf.MEDIA_PLAY"
        const val ACTION_PAUSE = "com.ghostleaf.ghostleaf.MEDIA_PAUSE"
        const val ACTION_STOP = "com.ghostleaf.ghostleaf.MEDIA_STOP"
        private const val CHANNEL_ID = "ghostleaf_media_playback"
        private const val NOTIFICATION_ID = 7201
    }

    private lateinit var systemSession: MediaSession
    private lateinit var audioManager: AudioManager
    private var focusRequest: AudioFocusRequest? = null
    private var foreground = false

    private val focusListener = AudioManager.OnAudioFocusChangeListener { change ->
        val gecko = MediaPlaybackController.geckoMedia ?: return@OnAudioFocusChangeListener
        val signal = when (change) {
            AudioManager.AUDIOFOCUS_GAIN -> org.mozilla.geckoview.MediaSession.SYSTEM_AUDIO_FOCUS_GAIN
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> org.mozilla.geckoview.MediaSession.SYSTEM_AUDIO_FOCUS_TRANSIENT_LOSS
            AudioManager.AUDIOFOCUS_LOSS -> org.mozilla.geckoview.MediaSession.SYSTEM_AUDIO_FOCUS_PERMANENT_LOSS
            else -> null
        }
        if (signal != null) gecko.notifySystemAudioFocusChange(signal)
    }

    override fun onCreate() {
        super.onCreate()
        audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        createChannel()
        systemSession = MediaSession(this, "GhostLeaf media").apply {
            setFlags(MediaSession.FLAG_HANDLES_MEDIA_BUTTONS or MediaSession.FLAG_HANDLES_TRANSPORT_CONTROLS)
            setCallback(object : MediaSession.Callback() {
                override fun onPlay() { MediaPlaybackController.geckoMedia?.play() }
                override fun onPause() { MediaPlaybackController.geckoMedia?.pause() }
                override fun onStop() {
                    val source = MediaPlaybackController.owner
                    if (source != null) {
                        try { MediaPlaybackController.geckoMedia?.stop() } catch (_: Exception) { }
                        MediaPlaybackController.stopFor(this@MediaPlaybackService, source)
                    }
                }
                override fun onSeekTo(pos: Long) {
                    MediaPlaybackController.geckoMedia?.seekTo(pos / 1000.0, false)
                }
            })
            val openApp = PendingIntent.getActivity(
                this@MediaPlaybackService, 7201,
                Intent(this@MediaPlaybackService, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            setSessionActivity(openApp)
            isActive = true
        }
        MediaPlaybackController.service = this
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_PLAY -> MediaPlaybackController.geckoMedia?.play()
            ACTION_PAUSE -> MediaPlaybackController.geckoMedia?.pause()
            ACTION_STOP -> {
                val source = MediaPlaybackController.owner
                if (source != null) {
                    try { MediaPlaybackController.geckoMedia?.stop() } catch (_: Exception) { }
                    MediaPlaybackController.stopFor(this, source)
                }
            }
        }
        if (MediaPlaybackController.geckoMedia == null) {
            stopSelf()
            return START_NOT_STICKY
        }
        val notification = buildNotification()
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        foreground = true
        refreshPlaybackState()
        updateAudioFocus()
        return START_NOT_STICKY
    }

    private fun createChannel() {
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, "Background media", NotificationManager.IMPORTANCE_LOW).apply {
                setShowBadge(false)
                setSound(null, null)
            }
        )
    }

    private fun actionPendingIntent(action: String, request: Int): PendingIntent {
        val intent = Intent(this, MediaPlaybackService::class.java).setAction(action)
        return PendingIntent.getService(
            this, request, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun buildNotification(): Notification {
        val isPlaying = MediaPlaybackController.playing
        val toggleAction = if (isPlaying) ACTION_PAUSE else ACTION_PLAY
        val toggleIcon = if (isPlaying) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play
        val toggleTitle = if (isPlaying) "Pause" else "Play"
        val content = MediaPlaybackController.artist.ifBlank { MediaPlaybackController.album.ifBlank { "Background playback" } }
        return Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setContentTitle(MediaPlaybackController.title)
            .setContentText(content)
            .setCategory(Notification.CATEGORY_TRANSPORT)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOnlyAlertOnce(true)
            .setOngoing(isPlaying)
            .setStyle(
                Notification.MediaStyle()
                    .setMediaSession(systemSession.sessionToken)
                    .setShowActionsInCompactView(0, 1)
            )
            .addAction(Notification.Action.Builder(toggleIcon, toggleTitle, actionPendingIntent(toggleAction, 1)).build())
            .addAction(Notification.Action.Builder(android.R.drawable.ic_menu_close_clear_cancel, "Stop", actionPendingIntent(ACTION_STOP, 2)).build())
            .build()
    }

    fun refreshNotification() {
        if (!foreground) return
        val manager = getSystemService(NotificationManager::class.java)
        manager.notify(NOTIFICATION_ID, buildNotification())
        refreshPlaybackState()
        updateAudioFocus()
    }

    fun refreshPlaybackState() {
        if (!::systemSession.isInitialized) return
        val isPlaying = MediaPlaybackController.playing
        systemSession.setMetadata(
            MediaMetadata.Builder()
                .putString(MediaMetadata.METADATA_KEY_TITLE, MediaPlaybackController.title)
                .putString(MediaMetadata.METADATA_KEY_ARTIST, MediaPlaybackController.artist)
                .putString(MediaMetadata.METADATA_KEY_ALBUM, MediaPlaybackController.album)
                .putLong(MediaMetadata.METADATA_KEY_DURATION, MediaPlaybackController.durationMs)
                .build()
        )
        val actions = PlaybackState.ACTION_PLAY or PlaybackState.ACTION_PAUSE or
            PlaybackState.ACTION_STOP or PlaybackState.ACTION_SEEK_TO
        systemSession.setPlaybackState(
            PlaybackState.Builder().setActions(actions).setState(
                if (isPlaying) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED,
                MediaPlaybackController.positionMs,
                if (isPlaying) MediaPlaybackController.playbackRate else 0f,
            ).build()
        )
    }

    private fun updateAudioFocus() {
        if (MediaPlaybackController.playing) {
            if (focusRequest == null) {
                val attributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
                focusRequest = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                    .setAudioAttributes(attributes)
                    .setOnAudioFocusChangeListener(focusListener)
                    .build()
            }
            focusRequest?.let { audioManager.requestAudioFocus(it) }
        } else {
            focusRequest?.let { audioManager.abandonAudioFocusRequest(it) }
            focusRequest = null
        }
    }

    fun stopPlayback() {
        updateAudioFocus()
        if (foreground) {
            stopForeground(STOP_FOREGROUND_REMOVE)
            foreground = false
        }
        stopSelf()
    }

    override fun onDestroy() {
        updateAudioFocus()
        systemSession.isActive = false
        systemSession.release()
        if (MediaPlaybackController.service === this) MediaPlaybackController.service = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Security.kt)"
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Security.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import android.content.Context
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
/** Native biometric / device-credential prompt. Nothing is stored: the result only releases one identity. */
object BiometricLock {
    private const val STRONG = BiometricManager.Authenticators.BIOMETRIC_STRONG
    private const val CRED = BiometricManager.Authenticators.DEVICE_CREDENTIAL
    fun biometricAvailable(ctx: Context): Boolean =
        BiometricManager.from(ctx).canAuthenticate(STRONG) == BiometricManager.BIOMETRIC_SUCCESS
    fun credentialAvailable(ctx: Context): Boolean =
        BiometricManager.from(ctx).canAuthenticate(STRONG or CRED) == BiometricManager.BIOMETRIC_SUCCESS
    fun prompt(act: FragmentActivity, title: String, allowCredential: Boolean, done: (Boolean) -> Unit) {
        val strength = if (android.os.Build.VERSION.SDK_INT in 28..29) BiometricManager.Authenticators.BIOMETRIC_WEAK else STRONG
        val auth = if (allowCredential) (strength or CRED) else STRONG
        val info = BiometricPrompt.PromptInfo.Builder()
            .setTitle(title)
            .setAllowedAuthenticators(auth)
            .apply { if (!allowCredential) setNegativeButtonText("Cancel") }
            .build()
        var finished = false
        val cb = object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                if (!finished) { finished = true; done(true) }
            }
            override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                if (!finished) { finished = true; done(false) }
            }
        }
        BiometricPrompt(act, ContextCompat.getMainExecutor(act), cb).authenticate(info)
    }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Tabs.kt)"
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Tabs.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import android.content.Context
import android.net.Uri
import org.json.JSONArray
import org.json.JSONObject
import org.mozilla.geckoview.AllowOrDeny
import org.mozilla.geckoview.ContentBlocking
import org.mozilla.geckoview.GeckoResult
import org.mozilla.geckoview.GeckoSession
import org.mozilla.geckoview.GeckoView
import org.mozilla.geckoview.GeckoSessionSettings
import org.mozilla.geckoview.WebExtension
import org.mozilla.geckoview.WebResponse
import java.util.UUID
/** One browser tab. [session] is null while the tab is suspended (lazy sessions keep memory low). */
class TabRecord(val id: String, val identityId: String) {
    var session: GeckoSession? = null
    var desktopMode = false
    var url = ""
    var title = ""
    var pinned = false
    var progress = 0
    var loading = false
    var canBack = false
    var canFwd = false
    var secure = false
    var blocked = 0
    var state = ""
    @Volatile var scrollY = 0f
    /** True while the current finger gesture began inside a nested page scroller. */
    @Volatile var nestedTouchActive = false
    var historyRow = -1L
    var lastUsed = System.currentTimeMillis()
    var port: WebExtension.Port? = null
    var dirty = false
    /** One exact URL approved by the user after the phishing interstitial; consumed once. */
    var approvedOnceUrl: String? = null
    /** Full destination retained only in native memory while its warning dialog is open. */
    var pendingApprovalUrl: String? = null
    var pendingApprovalAtMs: Long = 0L
    val waiting = HashMap<String, (Map<String, Any?>) -> Unit>()
}
/**
 * All tabs of all identities. Every public method takes the identity id and checks that the tab really
 * belongs to it and that the identity is unlocked: the Flutter side cannot reach another identity's tab by guessing an id.
 */
internal fun probeQualifies(evidenceByOrigin: Map<String, Set<String>>, signal: Boolean): Boolean {
    val beaconOrigins = evidenceByOrigin.values.count { it.contains("beacon") || it.contains("ping") }
    val scriptOrigins = evidenceByOrigin.values.count { it.contains("script") || it.contains("xmlhttprequest") }
    return beaconOrigins >= 5 || (signal && scriptOrigins >= 8)
}
class TabManager(private val ctx: Context, private val ids: IdentityManager, private val downloads: GeckoDownloads) {
    /** Set by Core. Needed to draw native dialogs and launch browser-owned pickers. */
    var activity: android.app.Activity? = null
    private data class PendingFilePrompt(
        val prompt: GeckoSession.PromptDelegate.FilePrompt,
        val result: GeckoResult<GeckoSession.PromptDelegate.PromptResponse>,
    )
    private val filePromptLock = Any()
    private var pendingFilePrompt: PendingFilePrompt? = null
    private val tabs = LinkedHashMap<String, TabRecord>()
    private val attachedViews = java.util.concurrent.ConcurrentHashMap<String, java.lang.ref.WeakReference<GeckoView>>()
    fun bindView(tabId: String, view: GeckoView) {
        attachedViews[tabId] = java.lang.ref.WeakReference(view)
    }
    fun unbindView(tabId: String, view: GeckoView) {
        attachedViews.computeIfPresent(tabId) { _, ref -> if (ref.get() === view) null else ref }
    }
    private val selected = HashMap<String, String>()
    private val learningEvidence = HashMap<String, JSONObject>()
    private val learningLock = Any()
    private val loaded: MutableSet<String> = java.util.concurrent.ConcurrentHashMap.newKeySet()
    private var extension: WebExtension? = null
    private var runtimeStartInProgress = false
    private val runtimeStartCallbacks = mutableListOf<(String?) -> Unit>()
    private val persistPending = HashSet<String>()
    private val persistenceLocks = java.util.concurrent.ConcurrentHashMap<String, Any>()
    private val persistenceEpochs = java.util.concurrent.ConcurrentHashMap<String, Long>()
    var cosmetic = true
    val maxLive = 5
    val maxTabsPerIdentity = 40

    /** Opens Android's system document picker for a Gecko file input. Only one picker can be pending. */
    fun requestFilePrompt(prompt: GeckoSession.PromptDelegate.FilePrompt): GeckoResult<GeckoSession.PromptDelegate.PromptResponse>? {
        val result = GeckoResult<GeckoSession.PromptDelegate.PromptResponse>()
        val act = activity
        if (act == null || act.isFinishing || act.isDestroyed) {
            result.complete(prompt.dismiss())
            return result
        }
        val accepted = synchronized(filePromptLock) {
            if (pendingFilePrompt != null) false
            else {
                pendingFilePrompt = PendingFilePrompt(prompt, result)
                true
            }
        }
        if (!accepted) {
            result.complete(prompt.dismiss())
            return result
        }
        val intent = if (prompt.type == GeckoSession.PromptDelegate.FilePrompt.Type.FOLDER) {
            android.content.Intent(android.content.Intent.ACTION_OPEN_DOCUMENT_TREE)
        } else {
            val mimeTypes = prompt.mimeTypes?.filter {
                it.length <= 127 && it.contains('/') && !it.contains(';') && !it.contains(' ')
            }?.distinct().orEmpty()
            android.content.Intent(android.content.Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(android.content.Intent.CATEGORY_OPENABLE)
                type = if (mimeTypes.size == 1) mimeTypes.first() else "*/*"
                if (mimeTypes.size > 1) putExtra(android.content.Intent.EXTRA_MIME_TYPES, mimeTypes.toTypedArray())
                putExtra(
                    android.content.Intent.EXTRA_ALLOW_MULTIPLE,
                    prompt.type == GeckoSession.PromptDelegate.FilePrompt.Type.MULTIPLE,
                )
            }
        }.apply { addFlags(android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION) }
        try {
            val host = act as? MainActivity ?: throw IllegalStateException("Browser activity is unavailable")
            host.launchWebFilePicker(intent)
        } catch (_: Exception) {
            synchronized(filePromptLock) {
                if (pendingFilePrompt?.result === result) pendingFilePrompt = null
            }
            result.complete(prompt.dismiss())
        }
        return result
    }

    /** Completes the pending Gecko prompt with only the URI(s) explicitly selected by the user. */
    fun resolveFilePrompt(resultCode: Int, data: android.content.Intent?) {
        val pending = synchronized(filePromptLock) {
            val current = pendingFilePrompt
            pendingFilePrompt = null
            current
        } ?: return
        if (resultCode != android.app.Activity.RESULT_OK) {
            pending.result.complete(pending.prompt.dismiss())
            return
        }
        val selected = ArrayList<android.net.Uri>()
        val clip = data?.clipData
        if (clip != null) {
            for (index in 0 until clip.itemCount) clip.getItemAt(index).uri?.let { selected.add(it) }
        } else {
            data?.data?.let { selected.add(it) }
        }
        val uris = selected.distinct()
        if (uris.isEmpty()) {
            pending.result.complete(pending.prompt.dismiss())
            return
        }
        try {
            val response = if (pending.prompt.type == GeckoSession.PromptDelegate.FilePrompt.Type.MULTIPLE) {
                pending.prompt.confirm(ctx, uris.toTypedArray())
            } else {
                pending.prompt.confirm(ctx, uris.first())
            }
            pending.result.complete(response)
        } catch (_: Exception) {
            pending.result.complete(pending.prompt.dismiss())
        }
    }

    fun cancelPendingFilePrompt() {
        val pending = synchronized(filePromptLock) {
            val current = pendingFilePrompt
            pendingFilePrompt = null
            current
        } ?: return
        pending.result.complete(pending.prompt.dismiss())
    }

    init {
        ids.closeSessions = { id -> Io.ui { closeAllOf(id) } }
        ids.onLocked = { id ->
            clearLearningEvidence(id)
            Io.ui { onIdentityLocked(id) }
        }
        ids.onRemoved = { id -> clearLearningForIdentity(id) }
    }
    private fun clearLearningEvidence(identityId: String) {
        synchronized(learningLock) {
            val prefix = identityId + ":"
            learningEvidence.keys.filter { it.startsWith(prefix) }.forEach { learningEvidence.remove(it) }
        }
    }
    private fun clearLearningForIdentity(identityId: String) {
        clearLearningEvidence(identityId)
        ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .edit().remove("flutter.filterConfig." + identityId).apply()
    }
    /**
     * Completes only after the built-in request-filter extension is installed and
     * private-session access is configured. Native boot must not expose tabs before
     * this callback succeeds; otherwise initial requests can bypass GhostLeaf rules.
     */
    fun startRuntime(onReady: (String?) -> Unit) {
        if (extension != null) {
            onReady(null)
            return
        }
        runtimeStartCallbacks.add(onReady)
        if (runtimeStartInProgress) return
        runtimeStartInProgress = true
        fun finish(error: String?) {
            runtimeStartInProgress = false
            val callbacks = runtimeStartCallbacks.toList()
            runtimeStartCallbacks.clear()
            callbacks.forEach { callback -> runCatching { callback(error) } }
        }
        try {
            val rt = GeckoHost.get(ctx)
            rt.webExtensionController.ensureBuiltIn("resource://android/assets/ghostleaf/", "ghostleaf@ghostleaf.app").accept(
                { e ->
                    Io.ui {
                        if (e == null) {
                            val message = "GeckoView did not return the built-in filtering extension"
                            EventHub.emit("securityDegraded", mapOf("message" to message))
                            finish(message)
                        } else {
                            try {
                                extension = e
                                rt.webExtensionController.setAllowedInPrivateBrowsing(e, true)
                                for (t in tabs.values) attachExtension(t)
                                finish(null)
                            } catch (failure: Exception) {
                                extension = null
                                val message = "Could not activate the built-in filtering extension: ${failure.message ?: failure.javaClass.simpleName}"
                                EventHub.emit("securityDegraded", mapOf("message" to message))
                                finish(message)
                            }
                        }
                    }
                },
                { error ->
                    Io.ui {
                        val message = "Built-in tracker filter failed to install. Browsing startup was stopped. Details: ${error?.message ?: error?.javaClass?.simpleName ?: "unknown error"}"
                        EventHub.emit("securityDegraded", mapOf("message" to message))
                        finish(message)
                    }
                }
            )
        } catch (failure: Exception) {
            val message = "Could not start the built-in filtering extension: ${failure.message ?: failure.javaClass.simpleName}"
            EventHub.emit("securityDegraded", mapOf("message" to message))
            finish(message)
        }
    }
    private fun attachExtension(tab: TabRecord) {
        val ext = extension ?: return
        val s = tab.session ?: return
        s.webExtensionController.setMessageDelegate(ext, object : WebExtension.MessageDelegate {
            override fun onConnect(port: WebExtension.Port) {
                tab.port = port
                port.setDelegate(object : WebExtension.PortDelegate {
                    override fun onPortMessage(message: Any, port: WebExtension.Port) {
                        if (message is JSONObject) fromPage(tab, message)
                    }
                    override fun onDisconnect(port: WebExtension.Port) {
                        if (tab.port === port) {
                            tab.port = null
                            tab.nestedTouchActive = false
                        }
                    }
                })
                port.postMessage(JSONObject().put("cmd", "cfg").put("cosmetic", cosmetic).put("filter", filterConfig(tab.identityId)))
                port.postMessage(accessibilityConfig(tab.identityId))
            }
        }, "ghostleaf")
    }
    private fun fromPage(tab: TabRecord, m: JSONObject) {
        if (m.optString("cmd") == "nestedTouch") {
            tab.nestedTouchActive = m.optBoolean("active", false)
            return
        }
        if (m.optString("cmd") == "learnedRequest") {
            recordLearnedRequest(tab, m.optString("targetHost"), m.optString("originHost"), m.optString("type"))
            return
        }
        val rid = m.optString("rid")
        val cb = tab.waiting.remove(rid) ?: return
        cb(jsonToMap(m))
    }
    private fun normalizeLearnedHost(raw: String): String? {
        val host = raw.trim().lowercase().trimEnd('.')
        if (host.length > 253 || host.contains(':') || Regex("""^\d{1,3}(?:\.\d{1,3}){3}$""").matches(host)) return null
        if (!Regex("""^(?=.{1,253}$)(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)(?:\.(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?))+$""").matches(host)) return null
        return host
    }
    private fun learnedSiteKey(host: String): String {
        val labels = host.split('.')
        if (labels.size < 2) return host
        val suffix = labels.takeLast(2).joinToString(".")
        val compound = setOf("co.uk", "org.uk", "ac.uk", "gov.uk", "com.au", "net.au", "org.au", "co.in", "firm.in", "net.in", "org.in", "gen.in", "ind.in", "ac.in", "edu.in", "gov.in", "res.in", "co.nz", "com.br", "com.cn", "com.sg", "com.my", "co.jp", "co.kr")
        return if (suffix in compound && labels.size >= 3) labels.takeLast(3).joinToString(".") else suffix
    }
    private fun protectedLearningHost(host: String): Boolean {
        val protected = listOf(
            "onlinesbi.sbi", "sbi.co.in", "hdfcbank.com", "icicibank.com", "axisbank.com", "kotak.com",
            "paytm.com", "phonepe.com", "razorpay.com", "npci.org.in", "zerodha.com", "groww.in",
            "uidai.gov.in", "incometax.gov.in", "gst.gov.in", "digilocker.gov.in", "passportindia.gov.in", "epfindia.gov.in",
            "googleapis.com", "gstatic.com", "googleusercontent.com", "cloudflare.com", "cloudfront.net",
            "amazonaws.com", "akamai.net", "akamaized.net", "fastly.net", "jsdelivr.net", "unpkg.com",
            "microsoft.com", "apple.com", "mozilla.org", "wikipedia.org", "youtube.com"
        )
        if (protected.any { host == it || host.endsWith("." + it) }) return true
        return host.endsWith(".gov") || host.endsWith(".gov.in") || host.endsWith(".edu") ||
            host.endsWith(".edu.in") || host.endsWith(".ac.in") || host.endsWith(".bank.in")
    }
    private fun recordLearnedRequest(tab: TabRecord, targetRaw: String, originRaw: String, typeRaw: String) {
        val appPrefs = ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        if (!appPrefs.getBoolean("flutter.autoLearnTrackers", true)) return
        val identity = runCatching { ids.get(tab.identityId) }.getOrNull() ?: return
        if (identity.temporary || ids.isLocked(tab.identityId)) return
        val target = normalizeLearnedHost(targetRaw) ?: return
        val origin = normalizeLearnedHost(originRaw) ?: return
        val originSite = learnedSiteKey(origin)
        if (originSite.isBlank() || originSite == "unknown" ||
            originSite == learnedSiteKey(target) || protectedLearningHost(target)) return
        val type = typeRaw.trim().lowercase()
        if (type !in setOf("script", "xmlhttprequest", "beacon", "ping")) return
        var activated = false
        synchronized(learningLock) {
            if (ids.isLocked(tab.identityId)) return@synchronized
            val evidenceKey = tab.identityId + ":" + target
            val entry = learningEvidence[evidenceKey]?.let { JSONObject(it.toString()) } ?: JSONObject()
            val evidenceByOrigin = entry.optJSONObject("evidenceByOrigin") ?: JSONObject()
            val originEvidence = evidenceByOrigin.optJSONObject(originSite) ?: JSONObject()
            val originTypes = originEvidence.optJSONArray("types") ?: JSONArray()
            var seenType = false
            for (i in 0 until originTypes.length()) if (originTypes.optString(i) == type) seenType = true
            if (!seenType && originTypes.length() < 4) originTypes.put(type)
            val now = System.currentTimeMillis()
            originEvidence.put("types", originTypes).put("lastSeen", now)
            evidenceByOrigin.put(originSite, originEvidence)
            if (evidenceByOrigin.length() > 12) {
                var oldestKey: String? = null
                var oldestTime = Long.MAX_VALUE
                val keys = evidenceByOrigin.keys()
                while (keys.hasNext()) {
                    val candidate = keys.next()
                    if (candidate == originSite) continue
                    val seen = evidenceByOrigin.optJSONObject(candidate)?.optLong("lastSeen", Long.MAX_VALUE) ?: Long.MAX_VALUE
                    if (seen < oldestTime) {
                        oldestTime = seen
                        oldestKey = candidate
                    }
                }
                oldestKey?.let { evidenceByOrigin.remove(it) }
            }
            val evidenceMap = linkedMapOf<String, Set<String>>()
            val originKeys = evidenceByOrigin.keys()
            while (originKeys.hasNext()) {
                val key = originKeys.next()
                val values = evidenceByOrigin.optJSONObject(key)?.optJSONArray("types") ?: JSONArray()
                val typeSet = linkedSetOf<String>()
                for (i in 0 until values.length()) typeSet.add(values.optString(i))
                evidenceMap[key] = typeSet
            }
            val signal = Regex("""(^|[.-])(track|tracking|pixel|analytics|metric|metrics|ads|adserver|adservice|beacon|collect|telemetry|conversion|remarket|retarget)([.-]|$)""").containsMatchIn(target)
            val qualifies = probeQualifies(evidenceMap, signal)
            val configKey = "flutter.filterConfig." + tab.identityId
            val config = try { JSONObject(appPrefs.getString(configKey, "{}") ?: "{}") } catch (_: Exception) { JSONObject() }
            fun matchesConfiguredHost(array: JSONArray): Boolean {
                for (i in 0 until array.length()) {
                    val configured = normalizeLearnedHost(array.optString(i)) ?: continue
                    if (target == configured || target.endsWith("." + configured)) return true
                }
                return false
            }
            val allow = config.optJSONArray("allow") ?: JSONArray()
            val block = config.optJSONArray("block") ?: JSONArray()
            val dismissed = config.optJSONArray("dismissedLearned") ?: JSONArray()
            val suppressed = matchesConfiguredHost(allow) || matchesConfiguredHost(block) || matchesConfiguredHost(dismissed)
            val wasActive = entry.optBoolean("active", false)
            val active = qualifies && !suppressed
            entry.put("evidenceByOrigin", evidenceByOrigin).put("lastSeen", now).put("active", active)
            learningEvidence[evidenceKey] = JSONObject(entry.toString())
            val prefix = tab.identityId + ":"
            val identityEntries = learningEvidence.entries.filter { it.key.startsWith(prefix) }
            if (identityEntries.size > 1500) {
                val oldest = identityEntries.filter { it.key != evidenceKey }
                    .minByOrNull { it.value.optLong("lastSeen", Long.MAX_VALUE) }
                if (oldest != null) learningEvidence.remove(oldest.key)
            }
            val learned = config.optJSONArray("learned") ?: JSONArray()
            val customRules = config.optJSONArray("customRules") ?: JSONArray()
            if (suppressed || (!active && wasActive)) {
                val keptLearned = JSONArray()
                for (i in 0 until learned.length()) if (learned.optString(i) != target) keptLearned.put(learned.optString(i))
                val keptRules = JSONArray()
                for (i in 0 until customRules.length()) {
                    val rule = customRules.optJSONObject(i) ?: continue
                    if (rule.optString("host") == target && rule.optString("source") == "probe") continue
                    keptRules.put(rule)
                }
                val removedRule = keptLearned.length() != learned.length() || keptRules.length() != customRules.length()
                config.put("learned", keptLearned).put("customRules", keptRules)
                appPrefs.edit().putString(configKey, config.toString()).apply()
                if (removedRule || (!suppressed && wasActive && !active)) activated = true
            } else if (active) {
                var learnedPresent = false
                for (i in 0 until learned.length()) if (learned.optString(i) == target) learnedPresent = true
                if (!learnedPresent) learned.put(target)
                var rulePresent = false
                for (i in 0 until customRules.length()) {
                    if (customRules.optJSONObject(i)?.optString("host") == target) rulePresent = true
                }
                if (!rulePresent) {
                    customRules.put(JSONObject()
                        .put("host", target)
                        .put("enabled", true)
                        .put("source", "probe")
                        .put("updatedAt", now))
                }
                if (!learnedPresent || !rulePresent || !wasActive) {
                    config.put("learned", learned).put("customRules", customRules)
                    appPrefs.edit().putString(configKey, config.toString()).apply()
                    activated = true
                }
            }
        }
        if (activated) refreshFilterConfig(tab.identityId)
    }
    /** Asks the page script for something (reader text, site report). Times out after five seconds. */
    fun askPage(identityId: String, tabId: String, cmd: String, payload: Map<String, Any?> = emptyMap(), done: (Map<String, Any?>?) -> Unit) {
        val tab = owned(identityId, tabId)
        val port = tab.port
        if (port == null) { done(null); return }
        val rid = UUID.randomUUID().toString()
        tab.waiting[rid] = { r -> done(r) }
        val message = JSONObject().put("cmd", cmd).put("rid", rid)
        payload.forEach { (key, value) -> message.put(key, value) }
        port.postMessage(message)
        Io.main.postDelayed({ tab.waiting.remove(rid)?.invoke(emptyMap()) }, 5000)
    }
    private fun filterConfig(identityId: String): JSONObject {
        val prefs = ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val key = "flutter.filterConfig.$identityId"
        val raw = prefs.getString(key, null)
        val config = try { JSONObject(raw ?: "{}") } catch (_: Exception) { JSONObject() }
        if (!config.has("customRules")) {
            val migrated = JSONArray()
            val legacy = config.optJSONArray("learned") ?: JSONArray()
            for (i in 0 until legacy.length()) {
                val host = legacy.optString(i)
                if (host.isNotBlank()) migrated.put(JSONObject()
                    .put("host", host).put("enabled", true).put("source", "probe"))
            }
            config.put("customRules", migrated)
            prefs.edit().putString(key, config.toString()).apply()
        }
        return config
    }
    fun refreshFilterConfig(identityId: String) {
        ids.open(identityId)
        val config = filterConfig(identityId)
        for (tab in tabs.values) {
            if (tab.identityId == identityId) {
                tab.port?.postMessage(JSONObject().put("cmd", "cfg").put("cosmetic", cosmetic).put("filter", config))
            }
        }
    }
    private fun accessibilityConfig(identityId: String): JSONObject {
        val prefs = ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        return JSONObject()
            .put("cmd", "accessibility")
            .put("textScale", prefs.getInt("flutter.webTextScale", 100))
            .put("textColor", prefs.getInt("flutter.webTextColor", 0))
            .put("backgroundColor", prefs.getInt("flutter.webBackgroundColor", 0))
            .put("highContrast", prefs.getBoolean("flutter.webHighContrast", false))
    }
    fun updateAccessibility(identityId: String) {
        if (identityId.isNotEmpty()) ids.open(identityId)
        val config = accessibilityConfig(identityId)
        for (tab in tabs.values) if (identityId.isEmpty() || tab.identityId == identityId) tab.port?.postMessage(config)
    }
    fun updateCosmetic(on: Boolean) {
        cosmetic = on
        for (t in tabs.values) t.port?.postMessage(
            JSONObject().put("cmd", "cfg").put("cosmetic", on).put("filter", filterConfig(t.identityId))
        )
    }
    fun owned(identityId: String, tabId: String): TabRecord {
        ids.open(identityId)
        val t = tabs[tabId] ?: throw NativeError("NO_TAB", "Unknown tab")
        if (t.identityId != identityId) throw NativeError("OWNERSHIP", "This tab belongs to another identity")
        return t
    }
    fun tabsOf(identityId: String): List<TabRecord> = tabs.values.filter { it.identityId == identityId }
    fun count(identityId: String): Int = tabs.values.count { it.identityId == identityId }
    fun toMap(t: TabRecord): Map<String, Any?> = mapOf(
        "id" to t.id, "identityId" to t.identityId, "url" to t.url, "title" to t.title, "pinned" to t.pinned,
        "loading" to t.loading, "progress" to t.progress, "canBack" to t.canBack, "canForward" to t.canFwd,
        "secure" to t.secure, "blocked" to t.blocked, "selected" to (selected[t.identityId] == t.id), "live" to (t.session != null),
    )
    fun list(identityId: String): List<Map<String, Any?>> {
        ids.open(identityId)
        return tabsOf(identityId).map { toMap(it) }
    }
    fun selectedId(identityId: String): String? = selected[identityId]
    fun exitFullScreen(identityId: String, tabId: String) {
        owned(identityId, tabId).session?.exitFullScreen()
    }
    private val multiLabelSuffixes = setOf(
        "co.uk", "org.uk", "ac.uk", "gov.uk", "com.au", "net.au", "org.au", "co.nz", "co.in", "net.in",
        "org.in", "gov.in", "ac.in", "co.jp", "co.kr", "co.za", "com.br", "com.cn", "com.mx", "com.tr",
        "com.sg", "com.hk", "com.ar", "github.io", "blogspot.com", "herokuapp.com", "vercel.app", "netlify.app",
        "pages.dev", "workers.dev", "web.app", "firebaseapp.com"
    )
    private val financialDomains = setOf(
        "hdfcbank.com", "icicibank.com", "onlinesbi.sbi", "sbi.co.in", "axisbank.com", "kotak.com",
        "paypal.com", "chase.com", "wellsfargo.com", "bankofamerica.com", "citibank.com", "citi.com",
        "paytm.com", "phonepe.com", "coinbase.com", "binance.com", "revolut.com", "wise.com", "stripe.com"
    )
    private fun registrableDomain(host: String): String {
        if (host.contains(':') || host.matches(Regex("^[0-9.]+$"))) return host
        val parts = host.split('.').filter { it.isNotEmpty() }
        if (parts.size <= 2) return host
        val suffix = parts.takeLast(2).joinToString(".")
        return if (suffix in multiLabelSuffixes) parts.takeLast(3).joinToString(".") else suffix
    }
    private fun isFinancialHost(host: String): Boolean = financialDomains.contains(registrableDomain(host))
    fun isPrivateHost(host: String): Boolean = GhostleafNetworkPolicy.isPrivateHost(host)
    private fun safeUrl(u: String, identity: Identity): String {
        val s = u.trim()
        if (s == "about:blank") return s
        val p = try { Uri.parse(s) } catch (e: Exception) { null }
        val scheme = p?.scheme?.lowercase()
        val allowHttp = GeckoHost.flag(ctx, "allowHttpBrowsing", false) &&
            !identity.temporary && !GeckoHost.flag(ctx, "useTor", false) &&
            !GeckoHost.flag(ctx, "bankingOnlyMode", false)
        if (p == null || (scheme != "https" && !(scheme == "http" && allowHttp))) {
            throw NativeError("HTTPS_ONLY", if (identity.temporary) "Private identities require HTTPS" else "HTTP is disabled; enable the optional HTTP setting for normal identities")
        }
        val host = p.host ?: throw NativeError("BAD_URL", "Invalid address")
        if (!p.userInfo.isNullOrEmpty()) throw NativeError("URL_CREDENTIALS", "Addresses containing embedded usernames or passwords are blocked")
        if (isPrivateHost(host)) throw NativeError("PRIVATE_HOST", "Local and private network addresses are blocked")
        return s
    }
    private fun newSession(i: Identity, tab: TabRecord): GeckoSession {
        val settings = GeckoSessionSettings.Builder()
            .contextId(i.contextId)
            .usePrivateMode(i.temporary)
            .userAgentMode(if (tab.desktopMode) GeckoSessionSettings.USER_AGENT_MODE_DESKTOP else GeckoSessionSettings.USER_AGENT_MODE_MOBILE)
            .viewportMode(if (tab.desktopMode) GeckoSessionSettings.VIEWPORT_MODE_DESKTOP else GeckoSessionSettings.VIEWPORT_MODE_MOBILE)
            .suspendMediaWhenInactive(i.temporary)
            .build()
        return GeckoSession(settings)
    }
    fun toggleDesktopMode(identityId: String, tabId: String): Boolean {
        val tab = owned(identityId, tabId)
        val enabled = !tab.desktopMode
        tab.desktopMode = enabled
        val session = tab.session
        if (session != null) {
            session.settings.setUserAgentMode(if (enabled) GeckoSessionSettings.USER_AGENT_MODE_DESKTOP else GeckoSessionSettings.USER_AGENT_MODE_MOBILE)
            session.settings.setViewportMode(if (enabled) GeckoSessionSettings.VIEWPORT_MODE_DESKTOP else GeckoSessionSettings.VIEWPORT_MODE_MOBILE)
            session.reload()
        }
        changed(tab)
        return enabled
    }
    fun ensureSession(tab: TabRecord): GeckoSession {
        tab.session?.let { return it }
        val i = ids.open(tab.identityId)
        val s = newSession(i, tab)
        wire(tab, s, i)
        tab.session = s
        CrashDiagnostics.record("gecko_session_open_begin")
        s.open(GeckoHost.get(ctx))
        CrashDiagnostics.record("gecko_session_open_returned")
        attachExtension(tab)
        if (tab.state.isNotEmpty()) {
            val st = try { GeckoSession.SessionState.fromString(tab.state) } catch (e: Exception) { null }
            if (st != null) s.restoreState(st) else if (tab.url.isNotEmpty()) s.loadUri(tab.url)
        } else if (tab.url.isNotEmpty()) {
            CrashDiagnostics.record("gecko_initial_navigation_begin")
            s.loadUri(tab.url)
            CrashDiagnostics.record("gecko_initial_navigation_returned")
        }
        enforceCap(tab)
        return s
    }
    /** Frees a permanent identity's session; the tab keeps its saved state and reopens on demand. */
    private fun suspend(t: TabRecord) {
        val s = t.session ?: return
        PipSessionHolder.closeWindowFor(s)
        MediaPlaybackController.stopFor(ctx, s)
        t.session = null
        t.port = null
        t.loading = false
        try { s.close() } catch (e: Exception) { }
        changed(t)
    }
    private fun recoverCrashedTab(tab: TabRecord) {
        val attached = attachedViews[tab.id]?.get()
        suspend(tab)
        if (attached == null) {
            EventHub.emit("tabCrashed", mapOf("identityId" to tab.identityId, "tabId" to tab.id))
            return
        }
        try {
            val restored = ensureSession(tab)
            attached.setSession(restored)
            changed(tab)
            EventHub.emit("tabRecovered", mapOf("identityId" to tab.identityId, "tabId" to tab.id))
        } catch (e: Exception) {
            CrashDiagnostics.record("gecko_content_process_recovery_failed", e)
            try { suspend(tab) } catch (_: Exception) { }
            EventHub.emit("tabCrashed", mapOf("identityId" to tab.identityId, "tabId" to tab.id))
        }
    }
    private fun enforceCap(keep: TabRecord) {
        val live = tabs.values.filter { it.session != null }
        if (live.size <= maxLive) return
        // Selected tabs in other identities remain selected and reopen lazily after eviction.
        val victims = live.filter { it !== keep }
            .sortedBy { it.lastUsed }
        var extra = live.size - maxLive
        for (v in victims) {
            if (extra <= 0) break
            suspend(v)
            extra--
        }
    }
    /**
     * External handoffs are limited to well-known schemes and require a real user gesture.
     * Never parse intent: URIs or forward arbitrary extras supplied by web content.
     */
    private fun openExternalLink(uriString: String, hasUserGesture: Boolean): Boolean {
        if (!hasUserGesture || uriString.length > 4096) return false
        val uri = try { android.net.Uri.parse(uriString) } catch (_: Exception) { return false }
        if (!uri.userInfo.isNullOrEmpty() || uri.port != -1) return false
        val scheme = uri.scheme?.lowercase() ?: return false
        val intent = when (scheme) {
            "upi" -> {
                if (uri.host?.lowercase() != "pay" || !uri.path.isNullOrEmpty()) return false
                val vpa = uri.getQueryParameter("pa") ?: return false
                if (!vpa.matches(Regex("[A-Za-z0-9._-]{2,256}@[A-Za-z0-9.-]{2,64}"))) return false
                android.content.Intent(android.content.Intent.ACTION_VIEW, uri)
            }
            "tel" -> {
                val number = uri.schemeSpecificPart ?: return false
                if (number.length !in 1..40 || !number.matches(Regex("[0-9+(). -]+"))) return false
                android.content.Intent(android.content.Intent.ACTION_DIAL, uri)
            }
            "sms" -> {
                val number = uri.schemeSpecificPart ?: return false
                if (number.length !in 1..40 || !number.matches(Regex("[0-9+(). -]+"))) return false
                android.content.Intent(android.content.Intent.ACTION_SENDTO, uri)
            }
            "mailto" -> {
                val address = uri.schemeSpecificPart ?: return false
                if (address.length !in 1..512 || address.any { it.code == 13 || it.code == 10 || it.code < 32 }) return false
                android.content.Intent(android.content.Intent.ACTION_SENDTO, uri)
            }
            "geo" -> {
                if ((uri.schemeSpecificPart ?: "").length > 512) return false
                android.content.Intent(android.content.Intent.ACTION_VIEW, uri)
            }
            else -> return false
        }
        val act = activity ?: return false
        return try {
            val title = if (scheme == "upi") "Choose payment app" else "Open link with"
            act.startActivity(android.content.Intent.createChooser(intent, title))
            true
        } catch (_: Exception) {
            false
        }
    }

    @androidx.annotation.OptIn(markerClass = [org.mozilla.geckoview.ExperimentalGeckoViewApi::class])
    private fun wire(tab: TabRecord, s: GeckoSession, i: Identity) {
        s.setMediaSessionDelegate(object : org.mozilla.geckoview.MediaSession.Delegate {
            override fun onActivated(session: GeckoSession, mediaSession: org.mozilla.geckoview.MediaSession) {
                MediaPlaybackController.bind(session, mediaSession, !i.temporary)
            }
            override fun onPlay(session: GeckoSession, mediaSession: org.mozilla.geckoview.MediaSession) {
                if (!i.temporary) (activity as? MainActivity)?.requestMediaNotificationPermissionIfNeeded()
                MediaPlaybackController.start(ctx, session, mediaSession, !i.temporary)
            }
            override fun onPause(session: GeckoSession, mediaSession: org.mozilla.geckoview.MediaSession) {
                MediaPlaybackController.pause(ctx, session)
            }
            override fun onStop(session: GeckoSession, mediaSession: org.mozilla.geckoview.MediaSession) {
                MediaPlaybackController.stopFor(ctx, session)
            }
            override fun onMetadata(
                session: GeckoSession, mediaSession: org.mozilla.geckoview.MediaSession,
                meta: org.mozilla.geckoview.MediaSession.Metadata,
            ) {
                MediaPlaybackController.updateMetadata(session, meta)
            }
            override fun onPositionState(
                session: GeckoSession, mediaSession: org.mozilla.geckoview.MediaSession,
                state: org.mozilla.geckoview.MediaSession.PositionState,
            ) {
                MediaPlaybackController.updatePosition(session, state)
            }
        })
        s.setPictureInPictureDelegate(object : org.mozilla.geckoview.PictureInPictureController.SessionPictureInPicture.Delegate {
            override fun onEnterPictureInPicture(session: GeckoSession, placementToken: String) {
                if (placementToken.isBlank()) return
                val host = activity as? MainActivity ?: return
                try {
                    val pipSession = GeckoSession(
                        org.mozilla.geckoview.GeckoSessionSettings.Builder()
                            .pictureInPictureToken(placementToken)
                            .build()
                    )
                    pipSession.open(GeckoHost.get(ctx))
                    PipSessionHolder.sourceSession = session
                    val window = PipSessionHolder.getActiveActivity()
                    if (window != null && !window.isFinishing) {
                        window.adoptSession(pipSession)
                    } else {
                        PipSessionHolder.session = pipSession
                        host.startActivity(
                            android.content.Intent(host, PictureInPictureActivity::class.java)
                                .addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                        )
                    }
                } catch (_: Exception) {
                    PipSessionHolder.closeWindowFor(session)
                }
            }
            override fun onExitPictureInPicture(session: GeckoSession) {
                val window = PipSessionHolder.getActiveActivity()
                if (window != null && window.isShowingSource(session)) {
                    PipSessionHolder.clearSource(session)
                    window.closeForGecko()
                    PipSessionHolder.releaseSource(session)
                } else if (PipSessionHolder.sourceSession === session) {
                    PipSessionHolder.closeWindowFor(session)
                }
            }
        })
        s.navigationDelegate = object : GeckoSession.NavigationDelegate {
            override fun onLocationChange(
                session: GeckoSession, url: String?,
                perms: MutableList<GeckoSession.PermissionDelegate.ContentPermission>, hasUserGesture: Boolean,
            ) {
                tab.url = url ?: ""
                ids.touch(tab.identityId)
                changed(tab)
            }
            override fun onCanGoBack(session: GeckoSession, canGoBack: Boolean) {
                tab.canBack = canGoBack
                changed(tab)
            }
            override fun onCanGoForward(session: GeckoSession, canGoForward: Boolean) {
                tab.canFwd = canGoForward
                changed(tab)
            }
            override fun onLoadRequest(session: GeckoSession, request: GeckoSession.NavigationDelegate.LoadRequest): GeckoResult<AllowOrDeny>? {
                val p = try { Uri.parse(request.uri) } catch (e: Exception) { null }
                val scheme = p?.scheme?.lowercase() ?: ""
                val allowHttp = GeckoHost.flag(ctx, "allowHttpBrowsing", false) &&
                    !i.temporary && !GeckoHost.flag(ctx, "useTor", false) &&
                    !GeckoHost.flag(ctx, "bankingOnlyMode", false)
                var ok = scheme == "https" || (scheme == "http" && allowHttp) ||
                    request.uri == "about:blank" || scheme == "blob"
                var blockReason = if (scheme == "http" && !allowHttp)
                    "HTTPS-only mode blocked this HTTP navigation" else "Blocked unsupported navigation scheme"
                val targetHost = p?.host?.lowercase()?.trimEnd('.') ?: ""
                val sourceHost = try { Uri.parse(request.triggerUri ?: tab.url).host?.lowercase()?.trimEnd('.') ?: "" } catch (_: Exception) { "" }
                if (scheme in setOf("upi", "tel", "mailto", "sms", "geo")) {
                    val opened = openExternalLink(request.uri, request.hasUserGesture)
                    if (!opened) {
                        EventHub.emit("blockedNavigation", mapOf(
                            "identityId" to tab.identityId, "tabId" to tab.id, "scheme" to scheme,
                            "reason" to if (request.hasUserGesture) "No safe external handler was available" else "External handoff requires a user gesture",
                            "from" to sourceHost, "to" to targetHost, "redirect" to false,
                        ))
                    }
                    return GeckoResult.fromValue(AllowOrDeny.DENY)
                }
                val approvedOnce = tab.approvedOnceUrl == request.uri
                if (approvedOnce) tab.approvedOnceUrl = null
                if (ok && !p?.userInfo.isNullOrEmpty()) {
                    ok = false
                    blockReason = "Blocked a URL containing embedded username or password credentials"
                }
                if (ok && targetHost.isNotEmpty() && isPrivateHost(targetHost)) {
                    ok = false
                    blockReason = "Blocked navigation to a local or private network address"
                }
                val bankingOnly = GeckoHost.flag(ctx, "bankingOnlyMode", false)
                if (ok && targetHost.isNotEmpty() && bankingOnly && !isFinancialHost(targetHost)) {
                    ok = false
                    blockReason = "Banking-only mode blocked a site outside the financial allowlist"
                }
                if (ok && scheme == "blob" && bankingOnly && !isFinancialHost(sourceHost)) {
                    ok = false
                    blockReason = "Banking-only mode blocked a document from a non-financial origin"
                }
                val phishingReasons = if (ok && !approvedOnce && targetHost.isNotEmpty())
                    GhostleafNetworkPolicy.phishingReasons(targetHost) else emptyList()
                if (ok && phishingReasons.isNotEmpty()) {
                    ok = false
                    blockReason = "Potential phishing site blocked: " + phishingReasons.joinToString(" ")
                }
                val domainLock = GeckoHost.flag(ctx, "domainLockEnabled", true)
                val sameSite = sourceHost.isNotEmpty() && targetHost.isNotEmpty() &&
                    registrableDomain(sourceHost) == registrableDomain(targetHost)
                val automaticCrossSite = !request.hasUserGesture && !request.isDirectNavigation &&
                    sourceHost.isNotEmpty() && targetHost.isNotEmpty() && !sameSite
                if (ok && domainLock && automaticCrossSite) {
                    ok = false
                    blockReason = "Domain Lock stopped an automatic cross-site navigation"
                }
                if (!ok) {
                    val phishingBlocked = blockReason.startsWith("Potential phishing site")
                    val domainLockBlocked = domainLock && automaticCrossSite
                    if (phishingBlocked || domainLockBlocked) {
                        // Keep full URLs out of event payloads: paths and query tokens stay native-only.
                        tab.pendingApprovalUrl = request.uri
                        tab.pendingApprovalAtMs = System.currentTimeMillis()
                    }
                    EventHub.emit("blockedNavigation", mapOf(
                        "identityId" to tab.identityId, "tabId" to tab.id, "scheme" to scheme,
                        "reason" to blockReason, "from" to sourceHost, "to" to targetHost,
                        "redirect" to (request.isRedirect || domainLockBlocked || phishingBlocked),
                    ))
                }
                return GeckoResult.fromValue(if (ok) AllowOrDeny.ALLOW else AllowOrDeny.DENY)
            }
            override fun onNewSession(session: GeckoSession, uri: String): GeckoResult<GeckoSession>? {
                if (count(tab.identityId) >= maxTabsPerIdentity) return GeckoResult.fromValue<GeckoSession>(null)
                val child = TabRecord(UUID.randomUUID().toString(), tab.identityId)
                val cs = newSession(i, child)
                wire(child, cs, i)
                child.session = cs
                tabs[child.id] = child
                selected[tab.identityId] = child.id
                Io.main.post { attachExtension(child); changedList(tab.identityId) }
                return GeckoResult.fromValue(cs)
            }
        }
        s.promptDelegate = object : GeckoSession.PromptDelegate {
            // JavaScript alert(), confirm() and prompt() must be answered natively.
            // Keep this delegate's existing ChoicePrompt implementation intact: YouTube's
            // MENU and MULTIPLE filter menus depend on its exact response handling.
            override fun onAlertPrompt(
                session: GeckoSession, prompt: GeckoSession.PromptDelegate.AlertPrompt,
            ): GeckoResult<GeckoSession.PromptDelegate.PromptResponse>? {
                val result = GeckoResult<GeckoSession.PromptDelegate.PromptResponse>()
                val act = activity
                if (act == null || act.isFinishing || act.isDestroyed) {
                    result.complete(prompt.dismiss())
                    return result
                }
                android.app.AlertDialog.Builder(act)
                    .setTitle(prompt.title?.take(120) ?: "Website message")
                    .setMessage(prompt.message?.take(4000) ?: "")
                    .setPositiveButton(android.R.string.ok) { _, _ -> result.complete(prompt.dismiss()) }
                    .setOnCancelListener { result.complete(prompt.dismiss()) }
                    .show()
                return result
            }
            override fun onButtonPrompt(
                session: GeckoSession, prompt: GeckoSession.PromptDelegate.ButtonPrompt,
            ): GeckoResult<GeckoSession.PromptDelegate.PromptResponse>? {
                val result = GeckoResult<GeckoSession.PromptDelegate.PromptResponse>()
                val act = activity
                if (act == null || act.isFinishing || act.isDestroyed) {
                    result.complete(prompt.confirm(GeckoSession.PromptDelegate.ButtonPrompt.Type.NEGATIVE))
                    return result
                }
                android.app.AlertDialog.Builder(act)
                    .setTitle(prompt.title?.take(120) ?: "Website confirmation")
                    .setMessage(prompt.message?.take(4000) ?: "")
                    .setNegativeButton(android.R.string.cancel) { _, _ ->
                        result.complete(prompt.confirm(GeckoSession.PromptDelegate.ButtonPrompt.Type.NEGATIVE))
                    }
                    .setPositiveButton(android.R.string.ok) { _, _ ->
                        result.complete(prompt.confirm(GeckoSession.PromptDelegate.ButtonPrompt.Type.POSITIVE))
                    }
                    .setOnCancelListener {
                        result.complete(prompt.confirm(GeckoSession.PromptDelegate.ButtonPrompt.Type.NEGATIVE))
                    }
                    .show()
                return result
            }
            override fun onTextPrompt(
                session: GeckoSession, prompt: GeckoSession.PromptDelegate.TextPrompt,
            ): GeckoResult<GeckoSession.PromptDelegate.PromptResponse>? {
                val result = GeckoResult<GeckoSession.PromptDelegate.PromptResponse>()
                val act = activity
                if (act == null || act.isFinishing || act.isDestroyed) {
                    result.complete(prompt.dismiss())
                    return result
                }
                val input = android.widget.EditText(act).apply {
                    setSingleLine(true)
                    setText(prompt.defaultValue?.take(4096) ?: "")
                }
                android.app.AlertDialog.Builder(act)
                    .setTitle(prompt.title?.take(120) ?: "Website input")
                    .setMessage(prompt.message?.take(4000) ?: "")
                    .setView(input)
                    .setNegativeButton(android.R.string.cancel) { _, _ -> result.complete(prompt.dismiss()) }
                    .setPositiveButton(android.R.string.ok) { _, _ -> result.complete(prompt.confirm(input.text.toString())) }
                    .setOnCancelListener { result.complete(prompt.dismiss()) }
                    .show()
                return result
            }
            override fun onFilePrompt(
                session: GeckoSession, prompt: GeckoSession.PromptDelegate.FilePrompt,
            ): GeckoResult<GeckoSession.PromptDelegate.PromptResponse>? {
                return requestFilePrompt(prompt)
            }
            override fun onSharePrompt(
                session: GeckoSession, prompt: GeckoSession.PromptDelegate.SharePrompt,
            ): GeckoResult<GeckoSession.PromptDelegate.PromptResponse>? {
                val result = GeckoResult<GeckoSession.PromptDelegate.PromptResponse>()
                val act = activity as? MainActivity
                if (act == null || act.isFinishing || act.isDestroyed) {
                    result.complete(prompt.dismiss())
                    return result
                }
                SharePromptHolder.launch(act, prompt, result)
                return result
            }
            override fun onChoicePrompt(
                session: GeckoSession, prompt: GeckoSession.PromptDelegate.ChoicePrompt,
            ): GeckoResult<GeckoSession.PromptDelegate.PromptResponse>? {
                val result = GeckoResult<GeckoSession.PromptDelegate.PromptResponse>()
                val act = activity
                if (act == null || act.isFinishing) {
                    result.complete(prompt.dismiss())
                    return result
                }
                val choices = prompt.choices
                val labels = choices.map { it.label ?: "" }.toTypedArray<CharSequence>()
                val builder = android.app.AlertDialog.Builder(act).setTitle(prompt.title)
                when (prompt.type) {
                    GeckoSession.PromptDelegate.ChoicePrompt.Type.MULTIPLE -> {
                        val checked = BooleanArray(choices.size) { choices[it].selected }
                        builder.setMultiChoiceItems(labels, checked) { _, which, isChecked ->
                            checked[which] = isChecked
                        }
                        builder.setPositiveButton("OK") { _, _ ->
                            val chosen = choices.filterIndexed { idx, _ -> checked[idx] }.toTypedArray()
                            result.complete(prompt.confirm(chosen))
                        }
                        builder.setNegativeButton("Cancel") { _, _ -> result.complete(prompt.dismiss()) }
                    }
                    GeckoSession.PromptDelegate.ChoicePrompt.Type.MENU -> {
                        builder.setItems(labels) { _, which -> result.complete(prompt.confirm(choices[which])) }
                    }
                    else -> {
                        val selectedIndex = choices.indexOfFirst { it.selected }.coerceAtLeast(0)
                        builder.setSingleChoiceItems(labels, selectedIndex) { dialog, which ->
                            result.complete(prompt.confirm(choices[which]))
                            dialog.dismiss()
                        }
                    }
                }
                builder.setOnCancelListener { result.complete(prompt.dismiss()) }
                builder.show()
                return result
            }
        }
        s.progressDelegate = object : GeckoSession.ProgressDelegate {
            override fun onPageStart(session: GeckoSession, url: String) {
                tab.loading = true
                tab.progress = 0
                tab.blocked = 0
                changed(tab)
            }
            override fun onPageStop(session: GeckoSession, success: Boolean) {
                tab.loading = false
                tab.progress = 100
                changed(tab)
                val id = ids.find(tab.identityId) ?: return
                if (success && id.keepHistory && !id.temporary && !ids.isClearing(tab.identityId) && tab.url.startsWith("http")) {
                    val u = tab.url
                    val epoch = persistenceEpoch(tab.identityId)
                    Io.run {
                        withPersistenceLock(tab.identityId) {
                            if (persistenceEpoch(tab.identityId) == epoch && !ids.isClearing(tab.identityId) &&
                                ids.find(tab.identityId) != null) {
                                tab.historyRow = ids.db.addHistory(id, u)
                            }
                        }
                    }
                }
                persistSoon(tab.identityId)
            }
            override fun onProgressChange(session: GeckoSession, progress: Int) {
                tab.progress = progress
                changed(tab)
            }
            override fun onSecurityChange(session: GeckoSession, securityInfo: GeckoSession.ProgressDelegate.SecurityInformation) {
                tab.secure = securityInfo.isSecure
                changed(tab)
            }
            override fun onSessionStateChange(session: GeckoSession, sessionState: GeckoSession.SessionState) {
                tab.state = sessionState.toString()
            }
        }
        s.compositorScrollDelegate = object : GeckoSession.CompositorScrollDelegate {
            override fun onScrollChanged(session: GeckoSession, update: GeckoSession.ScrollPositionUpdate) {
                tab.scrollY = update.scrollY
            }
        }
        s.contentDelegate = object : GeckoSession.ContentDelegate {
            override fun onContextMenu(
                session: GeckoSession,
                screenX: Int,
                screenY: Int,
                element: GeckoSession.ContentDelegate.ContextElement,
            ) {
                showWebContextMenu(tab.identityId, tab.id, element)
            }
            override fun onFullScreen(session: GeckoSession, fullScreen: Boolean) {
                (activity as? MainActivity)?.setBrowserFullscreen(fullScreen)
                EventHub.emit("fullScreen", mapOf(
                    "identityId" to tab.identityId, "tabId" to tab.id, "active" to fullScreen,
                ))
            }
            override fun onTitleChange(session: GeckoSession, title: String?) {
                tab.title = title ?: ""
                changed(tab)
                val row = tab.historyRow
                val id = ids.find(tab.identityId)
                if (row > 0 && id != null && !id.temporary && id.keepHistory && !ids.isClearing(tab.identityId)) {
                    val t = tab.title
                    val epoch = persistenceEpoch(tab.identityId)
                    Io.run {
                        withPersistenceLock(tab.identityId) {
                            if (persistenceEpoch(tab.identityId) == epoch && !ids.isClearing(tab.identityId) &&
                                ids.find(tab.identityId) != null) {
                                ids.db.setHistoryTitle(id, row, t)
                            }
                        }
                    }
                }
            }
            override fun onExternalResponse(session: GeckoSession, response: WebResponse) {
                downloads.offer(tab.identityId, tab.id, response)
            }
            override fun onCloseRequest(session: GeckoSession) {
                closeTab(tab.identityId, tab.id)
            }
            override fun onCrash(session: GeckoSession) {
                /* Bounded diagnostics record the content-process crash without page data. */
                CrashDiagnostics.record("gecko_content_process_crash")
                recoverCrashedTab(tab)
            }
            override fun onKill(session: GeckoSession) {
                /* Bounded diagnostics record the content-process kill without page data. */
                CrashDiagnostics.record("gecko_content_process_killed")
                recoverCrashedTab(tab)
            }
        }
        s.contentBlockingDelegate = object : ContentBlocking.Delegate {
            override fun onContentBlocked(session: GeckoSession, event: ContentBlocking.BlockEvent) {
                tab.blocked += 1
                EventHub.emit("blocked", mapOf("identityId" to tab.identityId, "tabId" to tab.id))
                changed(tab)
            }
        }
        s.permissionDelegate = object : GeckoSession.PermissionDelegate {
            override fun onContentPermissionRequest(
                session: GeckoSession, perm: GeckoSession.PermissionDelegate.ContentPermission,
            ): GeckoResult<Int>? {
                val name = permName(perm.permission)
                val origin = perm.uri
                val stored = try { ids.db.getPermission(i, origin, name) } catch (e: Exception) { null }
                val allow = when (stored) {
                    1 -> true
                    0 -> false
                    else -> false
                }
                if (stored == null && !allow) {
                    EventHub.emit("permissionDenied", mapOf("identityId" to tab.identityId, "tabId" to tab.id, "origin" to origin, "perm" to name))
                }
                return GeckoResult.fromValue(
                    if (allow) GeckoSession.PermissionDelegate.ContentPermission.VALUE_ALLOW
                    else GeckoSession.PermissionDelegate.ContentPermission.VALUE_DENY
                )
            }
            override fun onAndroidPermissionsRequest(
                session: GeckoSession, permissions: Array<out String>?, callback: GeckoSession.PermissionDelegate.Callback,
            ) {
                callback.reject()
            }
        }
    }
    fun isAtTop(identityId: String, tabId: String): Boolean =
        owned(identityId, tabId).scrollY <= 0.5f
    fun isTouchingNestedScroller(identityId: String, tabId: String): Boolean =
        owned(identityId, tabId).nestedTouchActive
    /** Native GeckoView long-press menu for links, images and media. */
    private fun showWebContextMenu(
        identityId: String,
        tabId: String,
        element: GeckoSession.ContentDelegate.ContextElement,
    ) {
        val act = activity ?: return
        val link = element.linkUri?.takeIf { it.startsWith("https://") || it.startsWith("http://") }
        val media = element.srcUri?.takeIf { it.startsWith("https://") || it.startsWith("http://") }
        val image = element.type == GeckoSession.ContentDelegate.ContextElement.TYPE_IMAGE
        val actions = ArrayList<Pair<String, () -> Unit>>()
        if (link != null) {
            actions.add("Open link in new tab" to { open(identityId, link) })
            actions.add("Copy link" to {
                val cm = ctx.getSystemService(Context.CLIPBOARD_SERVICE) as android.content.ClipboardManager
                cm.setPrimaryClip(android.content.ClipData.newPlainText("Link", link))
            })
            actions.add("Share link" to {
                val send = android.content.Intent(android.content.Intent.ACTION_SEND).apply {
                    type = "text/plain"; putExtra(android.content.Intent.EXTRA_TEXT, link)
                }
                act.startActivity(android.content.Intent.createChooser(send, "Share link"))
            })
        }
        if (media != null) {
            val label = if (image) "image" else "media"
            actions.add("Open $label in new tab" to { open(identityId, media) })
            if (image) {
                actions.add("Copy image address" to {
                    val cm = ctx.getSystemService(Context.CLIPBOARD_SERVICE) as android.content.ClipboardManager
                    cm.setPrimaryClip(android.content.ClipData.newPlainText("Image address", media))
                })
            }
            val shareLabel = if (image) "Share image link" else "Share media link"
            actions.add(shareLabel to {
                val send = android.content.Intent(android.content.Intent.ACTION_SEND).apply {
                    type = "text/plain"
                    putExtra(android.content.Intent.EXTRA_TEXT, media)
                }
                act.startActivity(android.content.Intent.createChooser(send, shareLabel))
            })
        }
        // Keep a useful webpage menu even when the long-pressed point is plain page
        // content rather than a link, image or media element.
        val pageUrl = owned(identityId, tabId).url
            .takeIf { it.startsWith("https://") || it.startsWith("http://") }
        if (pageUrl != null) {
            actions.add("Copy page address" to {
                val cm = ctx.getSystemService(Context.CLIPBOARD_SERVICE) as android.content.ClipboardManager
                cm.setPrimaryClip(android.content.ClipData.newPlainText("Page address", pageUrl))
            })
            actions.add("Share page" to {
                val send = android.content.Intent(android.content.Intent.ACTION_SEND).apply {
                    type = "text/plain"; putExtra(android.content.Intent.EXTRA_TEXT, pageUrl)
                }
                act.startActivity(android.content.Intent.createChooser(send, "Share page"))
            })
            actions.add("Reload page" to {
                owned(identityId, tabId).session?.reload()
            })
        }
        val heading = element.title?.takeIf { it.isNotBlank() }
            ?: element.altText?.takeIf { it.isNotBlank() }
            ?: element.linkText?.takeIf { it.isNotBlank() }
            ?: "Webpage"
        act.runOnUiThread {
            android.app.AlertDialog.Builder(act)
                .setTitle(heading.take(100))
                .setItems(actions.map { it.first }.toTypedArray()) { _, which ->
                    try { actions[which].second.invoke() } catch (e: Exception) {
                        android.widget.Toast.makeText(act, "Action unavailable", android.widget.Toast.LENGTH_SHORT).show()
                    }
                }
                .setOnCancelListener { }
                .show()
        }
    }
    private fun permName(t: Int): String = when (t) {
        GeckoSession.PermissionDelegate.PERMISSION_GEOLOCATION -> "geolocation"
        GeckoSession.PermissionDelegate.PERMISSION_DESKTOP_NOTIFICATION -> "notifications"
        GeckoSession.PermissionDelegate.PERMISSION_PERSISTENT_STORAGE -> "storage"
        GeckoSession.PermissionDelegate.PERMISSION_AUTOPLAY_AUDIBLE -> "autoplay"
        GeckoSession.PermissionDelegate.PERMISSION_MEDIA_KEY_SYSTEM_ACCESS -> "drm"
        else -> "other"
    }
    private fun changed(tab: TabRecord) {
        if (tab.dirty) return
        tab.dirty = true
        Io.main.postDelayed({
            tab.dirty = false
            if (tabs.containsKey(tab.id)) EventHub.emit("tab", toMap(tab))
        }, 80)
    }
    private fun changedList(identityId: String) {
        EventHub.emit("tabList", mapOf("identityId" to identityId, "tabs" to tabsOf(identityId).map { toMap(it) }))
    }
    fun persistenceEpoch(identityId: String): Long = persistenceEpochs[identityId] ?: 0L
    fun invalidatePersistence(identityId: String) {
        persistenceEpochs[identityId] = persistenceEpoch(identityId) + 1L
        persistPending.remove(identityId)
    }
    fun withPersistenceLock(identityId: String, action: () -> Unit) {
        val lock = persistenceLocks.computeIfAbsent(identityId) { Any() }
        synchronized(lock) { action() }
    }
    private fun persistSoon(identityId: String) {
        val i = ids.find(identityId) ?: return
        if (i.temporary || ids.isClearing(identityId)) return
        if (!persistPending.add(identityId)) return
        val epoch = persistenceEpoch(identityId)
        Io.main.postDelayed({
            persistPending.remove(identityId)
            persistNow(identityId, epoch)
        }, 2500)
    }
    fun persistNow(identityId: String, expectedEpoch: Long = persistenceEpoch(identityId)) {
        val i = ids.find(identityId) ?: return
        if (ids.isLocked(identityId) || ids.isClearing(identityId) || i.temporary || !loaded.contains(identityId)) return
        val rows = tabsOf(identityId).map { TabRow(it.id, it.url, it.title, it.pinned, selected[identityId] == it.id, it.state) }
        Io.run {
            withPersistenceLock(identityId) {
                if (persistenceEpoch(identityId) == expectedEpoch && !ids.isClearing(identityId) &&
                    !ids.isLocked(identityId) && loaded.contains(identityId) && ids.find(identityId) != null) {
                    ids.db.replaceTabs(i, rows)
                }
            }
        }
    }
    fun persistAll() {
        for (i in ids.all()) persistNow(i.id)
    }
    /** Persists every loaded permanent identity and calls back only after all writes finish. */
    fun persistAllAwaited(done: (Exception?) -> Unit) {
        val snapshots = ids.all().mapNotNull { identity ->
            if (identity.temporary || ids.isLocked(identity.id) || ids.isClearing(identity.id) ||
                !loaded.contains(identity.id)) null
            else {
                invalidatePersistence(identity.id)
                val epoch = persistenceEpoch(identity.id)
                val rows = tabsOf(identity.id).map {
                    TabRow(it.id, it.url, it.title, it.pinned, selected[identity.id] == it.id, it.state)
                }
                Triple(identity, epoch, rows)
            }
        }
        Io.run {
            var failure: Exception? = null
            for ((identity, epoch, rows) in snapshots) {
                try {
                    withPersistenceLock(identity.id) {
                        if (persistenceEpoch(identity.id) == epoch && !ids.isClearing(identity.id) &&
                            !ids.isLocked(identity.id) && loaded.contains(identity.id)) {
                            ids.db.replaceTabs(identity, rows)
                        }
                    }
                } catch (e: Exception) {
                    failure = e
                    break
                }
            }
            Io.ui { done(failure) }
        }
    }
    /** Brings the saved tabs of a permanent identity into memory (suspended). */
    fun loadRows(i: Identity, rows: List<TabRow>) {
        if (!loaded.add(i.id)) return
        for (r in rows) {
            val t = TabRecord(r.id, i.id)
            t.url = r.url; t.title = r.title; t.pinned = r.pinned; t.state = r.state
            tabs[t.id] = t
            if (r.active) selected[i.id] = t.id
        }
        if (selected[i.id] == null) tabsOf(i.id).firstOrNull()?.let { selected[i.id] = it.id }
    }
    fun markLoaded(id: String) {
        loaded.add(id)
    }
    fun isLoaded(id: String): Boolean = loaded.contains(id)
    fun open(identityId: String, url: String?): TabRecord {
        val i = ids.open(identityId)
        if (count(identityId) >= maxTabsPerIdentity) throw NativeError("LIMIT", "Too many tabs in this identity")
        val u = if (url.isNullOrBlank()) "" else safeUrl(url, i)
        val t = TabRecord(UUID.randomUUID().toString(), identityId)
        t.url = u
        tabs[t.id] = t
        loaded.add(identityId)
        select(identityId, t.id)
        ids.touch(identityId)
        persistSoon(identityId)
        changedList(identityId)
        if (i.temporary) { /* nothing is written for temporary identities */ }
        return t
    }
    fun select(identityId: String, tabId: String) {
        val t = owned(identityId, tabId)
        selected[identityId] = tabId
        t.lastUsed = System.currentTimeMillis()
        for (o in tabs.values) {
            val s = o.session ?: continue
            if (o !== t) { try { s.setActive(false) } catch (e: Exception) { } }
        }
        persistSoon(identityId)
    }
    /** Called by the platform view when a tab becomes visible. */
    fun activate(identityId: String, tabId: String): GeckoSession {
        val t = owned(identityId, tabId)
        val s = ensureSession(t)
        t.lastUsed = System.currentTimeMillis()
        s.setActive(true)
        return s
    }
    fun deactivateIdentity(identityId: String) {
        for (t in tabsOf(identityId)) t.session?.let {
            PipSessionHolder.closeWindowFor(it)
            MediaPlaybackController.stopFor(ctx, it)
            try { it.setActive(false) } catch (e: Exception) { }
        }
    }
    fun enforceHttpsOnly() {
        for (tab in tabs.values) {
            if (!tab.url.startsWith("http://", ignoreCase = true)) continue
            try {
                tab.session?.stop()
                tab.session?.loadUri("about:blank")
            } catch (_: Exception) {
            }
            tab.url = "about:blank"
            tab.title = ""
            tab.state = ""
            changed(tab)
        }
    }
    fun navigate(identityId: String, tabId: String, url: String) {
        val t = owned(identityId, tabId)
        val identity = ids.open(identityId)
        val u = safeUrl(url, identity)
        val s = ensureSession(t)
        t.url = u
        s.loadUri(u)
        ids.touch(identityId)
        changed(t)
    }
    fun approveNavigationOnce(identityId: String, tabId: String) {
        val t = owned(identityId, tabId)
        ids.open(identityId)
        val u = t.pendingApprovalUrl
            ?: throw NativeError("NO_PENDING_NAVIGATION", "There is no blocked destination waiting for approval")
        val age = System.currentTimeMillis() - t.pendingApprovalAtMs
        t.pendingApprovalUrl = null
        t.pendingApprovalAtMs = 0L
        if (age !in 0..120_000L || u.length > 8192 || !u.startsWith("https://")) {
            throw NativeError("STALE_NAVIGATION", "The blocked destination expired; try opening the link again")
        }
        t.approvedOnceUrl = u
        navigate(identityId, tabId, u)
    }
    fun back(identityId: String, tabId: String) { owned(identityId, tabId).session?.goBack() }
    fun forward(identityId: String, tabId: String) { owned(identityId, tabId).session?.goForward() }
    fun reload(identityId: String, tabId: String) { owned(identityId, tabId).session?.reload() }
    fun stop(identityId: String, tabId: String) { owned(identityId, tabId).session?.stop() }
    fun pin(identityId: String, tabId: String, pinned: Boolean) {
        owned(identityId, tabId).pinned = pinned
        persistSoon(identityId)
        changedList(identityId)
    }
    fun closeTab(identityId: String, tabId: String) {
        val t = tabs[tabId] ?: return
        if (t.identityId != identityId) return
        tabs.remove(tabId)
        t.session?.let {
            PipSessionHolder.closeWindowFor(it)
            MediaPlaybackController.stopFor(ctx, it)
        }
        try { t.session?.close() } catch (e: Exception) { }
        t.session = null
        if (selected[identityId] == tabId) {
            val rest = tabsOf(identityId)
            if (rest.isEmpty()) selected.remove(identityId) else selected[identityId] = rest.last().id
        }
        persistSoon(identityId)
        changedList(identityId)
        val i = ids.find(identityId)
        if (i != null && i.temporary && tabsOf(identityId).isEmpty() && (i.closePolicy == "lastTab" || i.closePolicy == "oneTime")) {
            ids.destroy(i, "last tab closed")
        }
    }
    fun closeAllOf(identityId: String) {
        for (t in tabsOf(identityId)) {
            tabs.remove(t.id)
            t.session?.let {
                PipSessionHolder.closeWindowFor(it)
                MediaPlaybackController.stopFor(ctx, it)
            }
            try { t.session?.close() } catch (e: Exception) { }
            t.session = null
        }
        selected.remove(identityId)
        loaded.remove(identityId)
    }
    private fun onIdentityLocked(identityId: String) {
        val identity = ids.find(identityId)
        val wasLoaded = identity != null && !identity.temporary && loaded.contains(identityId)
        val rows = if (wasLoaded) {
            tabsOf(identityId).map { TabRow(it.id, it.url, it.title, it.pinned, selected[identityId] == it.id, it.state) }
        } else emptyList()
        val epoch = persistenceEpoch(identityId)
        persistPending.remove(identityId)
        // Close every GeckoSession and stop media/PiP before invalidating the identity key.
        closeAllOf(identityId)
        Io.run {
            try {
                if (identity != null && wasLoaded) withPersistenceLock(identityId) {
                    if (persistenceEpoch(identityId) == epoch && !ids.isClearing(identityId)) {
                        ids.db.replaceTabs(identity, rows)
                    }
                }
            } catch (e: Exception) {
                ids.db.logEvent("identity_lock_persist_failed", identityId, e.javaClass.simpleName)
            } finally {
                ids.keys.lock(identityId)
                ids.completeLock(identityId)
            }
        }
    }
    /** Panic / lock-all: persists, then frees every session of permanent identities (state stays encrypted on disk). */
    fun releaseAllPermanent() {
        persistAll()
        for (t in tabs.values.toList()) {
            if (ids.find(t.identityId)?.temporary == false) suspend(t)
        }
    }
    fun liveSessionCount(): Int = tabs.values.count { it.session != null }
    fun contextOf(identityId: String, tabId: String): String? = tabs[tabId]?.session?.settings?.contextId
}
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Util.kt)"
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/Util.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.Executors
/** Background executor for database, crypto and file work. Gecko and view calls stay on the main thread. */
object Io {
    private val pool = Executors.newFixedThreadPool(3)
    val main = Handler(Looper.getMainLooper())
    fun run(block: () -> Unit) {
        pool.execute {
            try {
                block()
            } catch (e: Exception) {
            }
        }
    }
    fun ui(block: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) block() else main.post(block)
    }
}
/** Raised by native code for an expected failure. [code] is shown to Dart as a stable machine-readable string. */
class NativeError(val code: String, message: String) : Exception(message)
/** Every method of the identity, tabs, security, privacy and browser channels answers with {ok, data} or {ok:false, code, message}. */
object Reply {
    fun ok(r: MethodChannel.Result, data: Any? = null) {
        r.success(hashMapOf("ok" to true, "data" to data))
    }
    fun fail(r: MethodChannel.Result, code: String, message: String) {
        r.success(hashMapOf("ok" to false, "code" to code, "message" to message))
    }
    /** Runs [block] on the background executor and answers on the main thread. */
    fun io(r: MethodChannel.Result, block: () -> Any?) {
        Io.run {
            val out: Any? = try {
                hashMapOf("ok" to true, "data" to block())
            } catch (e: NativeError) {
                hashMapOf("ok" to false, "code" to e.code, "message" to (e.message ?: ""))
            } catch (e: Exception) {
                hashMapOf("ok" to false, "code" to "NATIVE_ERROR", "message" to (e.message ?: e.javaClass.simpleName))
            }
            Io.ui { r.success(out) }
        }
    }
    /** Runs [block] on the main thread (Gecko calls) and answers with its value. */
    fun ui(r: MethodChannel.Result, block: () -> Any?) {
        Io.ui {
            try {
                ok(r, block())
            } catch (e: NativeError) {
                fail(r, e.code, e.message ?: "")
            } catch (e: Exception) {
                fail(r, "NATIVE_ERROR", e.message ?: e.javaClass.simpleName)
            }
        }
    }
}
/** One stream to Dart for everything that happens without being asked (page state, locks, downloads). */
object EventHub : EventChannel.StreamHandler {
    @Volatile
    private var sink: EventChannel.EventSink? = null
    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
    }
    override fun onCancel(arguments: Any?) {
        sink = null
    }
    fun emit(type: String, data: Map<String, Any?> = emptyMap()) {
        val m = HashMap<String, Any?>(data)
        m["type"] = type
        Io.ui { sink?.success(m) }
    }
}
fun jsonToList(json: String): List<Map<String, Any?>> {
    val arr = JSONArray(json)
    val out = ArrayList<Map<String, Any?>>(arr.length())
    for (i in 0 until arr.length()) {
        val o = arr.getJSONObject(i)
        val m = HashMap<String, Any?>()
        val it = o.keys()
        while (it.hasNext()) {
            val k = it.next()
            m[k] = o.get(k)
        }
        out.add(m)
    }
    return out
}
fun jsonToMap(o: JSONObject): Map<String, Any?> {
    val m = HashMap<String, Any?>()
    val it = o.keys()
    while (it.hasNext()) {
        val k = it.next()
        val v = o.get(k)
        m[k] = when (v) {
            is JSONObject -> jsonToMap(v)
            is JSONArray -> (0 until v.length()).map { i ->
                val e = v.get(i)
                if (e is JSONObject) jsonToMap(e) else if (e == JSONObject.NULL) null else e
            }
            JSONObject.NULL -> null
            else -> v
        }
    }
    return m
}
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/kotlin/com/ghostleaf/ghostleaf/VaultManager.kt)"
cat > android/app/src/main/kotlin/com/ghostleaf/ghostleaf/VaultManager.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import android.content.Context
import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import org.json.JSONArray
import org.json.JSONObject
import java.io.BufferedOutputStream
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.EOFException
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.nio.ByteBuffer
import java.security.KeyStore
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.UUID
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec
class HashMismatchException : IOException("SHA-256 mismatch")
/**
 * Encrypted download vault.
 *
 * Envelope encryption: every file gets a random 256-bit data key. The data key is wrapped by a master key
 * that lives in the Android Keystore (StrongBox when available) and never leaves it. File contents are
 * sealed in 1 MiB AES-256-GCM chunks whose additional data binds file id, chunk index and "last chunk"
 * flag, so chunks cannot be reordered, dropped or truncated undetected. The index (names, sizes, hashes)
 * is encrypted with the master key as well, so file names are not readable from disk.
 */
class VaultManager(private val ctx: Context) {
    companion object {
        private const val ALIAS = "ghostleaf_vault_master_v1"
        private const val CHUNK = 1 shl 20
        private const val TAG_BITS = 128
        private val MAGIC = byteArrayOf(0x47, 0x4C, 0x56, 0x32) // "GLV2"
    }
    private val dir = File(ctx.filesDir, "vault").apply { mkdirs() }
    private val indexFile = File(dir, "index.bin")
    private val lock = Any()
    private val rng = SecureRandom()
    private fun masterKey(): SecretKey {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (ks.getKey(ALIAS, null) as? SecretKey)?.let { return it }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            try {
                return generate(true)
            } catch (e: Exception) {
            }
        }
        return generate(false)
    }
    private fun generate(strongBox: Boolean): SecretKey {
        val b = KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
        if (strongBox && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) b.setIsStrongBoxBacked(true)
        val g = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        g.init(b.build())
        return g.generateKey()
    }
    private fun seal(plain: ByteArray, aad: ByteArray): ByteArray {
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.ENCRYPT_MODE, masterKey())
        c.updateAAD(aad)
        val ct = c.doFinal(plain)
        return c.iv + ct
    }
    private fun unseal(blob: ByteArray, aad: ByteArray): ByteArray {
        if (blob.size < 12 + 16) throw IOException("corrupt blob")
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.DECRYPT_MODE, masterKey(), GCMParameterSpec(TAG_BITS, blob.copyOfRange(0, 12)))
        c.updateAAD(aad)
        return c.doFinal(blob.copyOfRange(12, blob.size))
    }
    private fun readIndex(): JSONArray {
        if (!indexFile.exists()) return JSONArray()
        val plain = try { unseal(indexFile.readBytes(), "index".toByteArray()) }
        catch (e: Exception) {
            throw IOException("Vault index is corrupt or cannot be authenticated; refusing to replace it", e)
        }
        try {
            val arr = JSONArray(String(plain, Charsets.UTF_8))
            for (i in 0 until arr.length()) {
                val entry = arr.getJSONObject(i)
                val id = entry.getString("id")
                if (!Regex("^[0-9a-fA-F-]{36}$").matches(id) ||
                    !entry.has("name") || !entry.has("mime") ||
                    entry.optLong("size", -1L) < 0L ||
                    !Regex("^[0-9a-fA-F]{64}$").matches(entry.optString("sha256"))) {
                    throw IOException("invalid vault index entry")
                }
            }
            return arr
        } catch (e: Exception) {
            throw IOException("Vault index is corrupt or cannot be authenticated; refusing to replace it", e)
        } finally { plain.fill(0) }
    }
    private fun writeIndex(arr: JSONArray) {
        val tmp = File(dir, "index." + UUID.randomUUID().toString() + ".tmp")
        try {
            val encrypted = seal(arr.toString().toByteArray(Charsets.UTF_8), "index".toByteArray())
            java.io.FileOutputStream(tmp).use { stream ->
                stream.write(encrypted)
                stream.fd.sync()
            }
            if (!tmp.renameTo(indexFile)) throw IOException("Could not atomically replace vault index; original index was preserved")
        } finally {
            if (tmp.exists()) tmp.delete()
        }
    }
    fun listJson(): String = synchronized(lock) { readIndex().toString() }
    private fun find(id: String): JSONObject? {
        val a = readIndex()
        for (i in 0 until a.length()) {
            val o = a.getJSONObject(i)
            if (o.getString("id") == id) return o
        }
        return null
    }
    private fun aad(id: String, index: Long, last: Boolean): ByteArray {
        val idb = id.toByteArray(Charsets.UTF_8)
        val bb = ByteBuffer.allocate(idb.size + 9)
        bb.put(idb)
        bb.putLong(index)
        bb.put((if (last) 1 else 0).toByte())
        return bb.array()
    }
    private fun readFully(ins: InputStream, buf: ByteArray): Int {
        var n = 0
        while (n < buf.size) {
            val r = ins.read(buf, n, buf.size - n)
            if (r < 0) break
            n += r
        }
        return n
    }
    private fun writeChunk(o: DataOutputStream, key: SecretKeySpec, id: String, idx: Long, last: Boolean, plain: ByteArray, n: Int) {
        val nonce = ByteArray(12)
        ByteBuffer.wrap(nonce).putLong(4, idx)
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.ENCRYPT_MODE, key, GCMParameterSpec(TAG_BITS, nonce))
        c.updateAAD(aad(id, idx, last))
        val ct = c.doFinal(plain, 0, n)
        o.writeByte(if (last) 1 else 0)
        o.writeInt(ct.size)
        o.write(nonce)
        o.write(ct)
    }
    /** Encrypts [src] into the vault, deletes it, returns the index entry as JSON. */
    fun importFile(srcPath: String, name: String, mime: String, expectedSha256: String): String {
        val src = File(srcPath)
        if (!src.isFile) throw IOException("source missing")
        val id = UUID.randomUUID().toString()
        val out = File(dir, "$id.glv")
        val tmp = File(dir, "$id.part")
        val md = MessageDigest.getInstance("SHA-256")
        val dataKey = ByteArray(32).also { rng.nextBytes(it) }
        var total = 0L
        try {
            DataOutputStream(BufferedOutputStream(FileOutputStream(tmp), 1 shl 16)).use { o ->
                o.write(MAGIC)
                val wrapped = seal(dataKey, id.toByteArray(Charsets.UTF_8))
                o.writeShort(wrapped.size)
                o.write(wrapped)
                val key = SecretKeySpec(dataKey, "AES")
                FileInputStream(src).use { ins ->
                    var cur = ByteArray(CHUNK)
                    var nxt = ByteArray(CHUNK)
                    try {
                        var curN = readFully(ins, cur)
                        var idx = 0L
                        while (true) {
                            val nxtN = if (curN == CHUNK) readFully(ins, nxt) else 0
                            val last = nxtN <= 0
                            md.update(cur, 0, curN)
                            total += curN
                            writeChunk(o, key, id, idx, last, cur, curN)
                            if (last) break
                            val t = cur; cur = nxt; nxt = t
                            curN = nxtN
                            idx++
                        }
                    } finally { cur.fill(0); nxt.fill(0) }
                }
            }
            val hash = md.digest().joinToString("") { "%02x".format(it) }
            if (expectedSha256.isNotEmpty() && !expectedSha256.equals(hash, ignoreCase = true)) {
                throw HashMismatchException()
            }
            if (!tmp.renameTo(out)) throw IOException("rename failed")
            val entry = JSONObject()
                .put("id", id)
                .put("name", name)
                .put("mime", mime)
                .put("size", total)
                .put("sha256", hash)
                .put("added", System.currentTimeMillis())
            synchronized(lock) {
                val arr = readIndex()
                arr.put(entry)
                writeIndex(arr)
            }
            src.delete()
            return entry.toString()
        } catch (e: Exception) {
            tmp.delete()
            out.delete()
            if (e is HashMismatchException) src.delete()
            throw e
        } finally {
            dataKey.fill(0)
        }
    }
    private fun decryptTo(id: String, sink: OutputStream) {
        val file = File(dir, "$id.glv")
        DataInputStream(file.inputStream().buffered()).use { ins ->
            val magic = ByteArray(4)
            ins.readFully(magic)
            if (!magic.contentEquals(MAGIC)) throw IOException("not a vault file")
            val wrapped = ByteArray(ins.readUnsignedShort())
            ins.readFully(wrapped)
            val dataKey = unseal(wrapped, id.toByteArray(Charsets.UTF_8))
            try {
                val key = SecretKeySpec(dataKey, "AES")
                var idx = 0L
                while (true) {
                    val last = try {
                        ins.readUnsignedByte() == 1
                    } catch (e: EOFException) {
                        throw IOException("vault file truncated")
                    }
                    val len = ins.readInt()
                    if (len < 16 || len > CHUNK + 16) throw IOException("corrupt chunk")
                    val nonce = ByteArray(12)
                    ins.readFully(nonce)
                    val ct = ByteArray(len)
                    ins.readFully(ct)
                    val c = Cipher.getInstance("AES/GCM/NoPadding")
                    c.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(TAG_BITS, nonce))
                    c.updateAAD(aad(id, idx, last))
                    val plain = c.doFinal(ct)
                    try { sink.write(plain) } finally { plain.fill(0); ct.fill(0); nonce.fill(0) }
                    if (last) break
                    idx++
                }
            } finally {
                dataKey.fill(0)
            }
        }
        sink.flush()
    }
    fun exportTo(id: String, sink: OutputStream) {
        synchronized(lock) { if (find(id) == null) throw IOException("unknown entry") }
        decryptTo(id, sink)
    }
    private fun blobName(name: String): String {
        if (!Regex("^[a-z]{1,16}$").matches(name)) throw IOException("bad blob name")
        return name
    }
    fun blobGet(name: String): String = synchronized(lock) {
        val f = File(dir, blobName(name) + ".blob")
        if (!f.exists()) "" else {
            val plain = unseal(f.readBytes(), ("blob:" + name).toByteArray())
            try { String(plain, Charsets.UTF_8) } finally { plain.fill(0) }
        }
    }
    fun blobPut(name: String, json: String) {
        synchronized(lock) {
            val f = File(dir, blobName(name) + ".blob")
            val tmp = File(dir, name + "." + UUID.randomUUID().toString() + ".btmp")
            val plain = json.toByteArray(Charsets.UTF_8)
            try {
                val encrypted = seal(plain, ("blob:" + name).toByteArray())
                java.io.FileOutputStream(tmp).use { stream ->
                    stream.write(encrypted)
                    stream.fd.sync()
                }
                if (!tmp.renameTo(f)) throw IOException("Could not atomically replace vault blob; original blob was preserved")
            } finally {
                plain.fill(0)
                if (tmp.exists()) tmp.delete()
            }
        }
    }
    private class LimitedSink(private val max: Int) : ByteArrayOutputStream() {
        override fun write(b: ByteArray, off: Int, len: Int) {
            if (size() + len > max) throw IOException("too large")
            super.write(b, off, len)
        }
    }
    /** Decrypts a vault file into memory for in-app preview. Refuses anything above [maxBytes]. */
    fun readEntry(id: String, maxBytes: Int): ByteArray {
        synchronized(lock) { if (find(id) == null) throw IOException("unknown entry") }
        val sink = LimitedSink(maxBytes)
        decryptTo(id, sink)
        return sink.toByteArray()
    }
    fun entryName(id: String): String = synchronized(lock) { find(id)?.optString("name") ?: "file" }
    fun entryMime(id: String): String = synchronized(lock) { find(id)?.optString("mime") ?: "application/octet-stream" }
    fun delete(id: String) {
        synchronized(lock) {
            val arr = readIndex()
            val keep = JSONArray()
            var found = false
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                if (o.getString("id") == id) found = true else keep.put(o)
            }
            if (!found) return
            val file = File(dir, "$id.glv")
            val tombstone = File(dir, "$id." + UUID.randomUUID().toString() + ".deleting")
            if (file.exists() && !file.renameTo(tombstone)) throw IOException("Could not stage vault entry for deletion")
            try {
                writeIndex(keep)
            } catch (e: Exception) {
                if (tombstone.exists() && !tombstone.renameTo(file)) {
                    throw IOException("Vault index update failed and the encrypted entry could not be restored", e)
                }
                throw e
            }
            if (tombstone.exists() && !tombstone.delete()) {
                throw IOException("Vault entry was removed from the index but encrypted file cleanup failed")
            }
        }
    }
    /**
     * Destroys the vault key and all vault files. Never report success if either
     * key invalidation or file removal fails. Key deletion is attempted first so
     * that successfully deleting the Keystore alias cryptographically invalidates
     * any ciphertext copies that could not be physically removed.
     */
    fun wipeAll() {
        synchronized(lock) {
            var keyFailure: Exception? = null
            var fileFailure: Exception? = null
            try {
                val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
                if (ks.containsAlias(ALIAS)) ks.deleteEntry(ALIAS)
                if (ks.containsAlias(ALIAS)) throw IOException("Vault master key still exists after deletion")
            } catch (e: Exception) {
                keyFailure = e
            }
            try {
                val children = dir.listFiles()
                if (children == null && dir.exists()) throw IOException("Cannot enumerate vault directory")
                children?.forEach { file ->
                    if (!file.deleteRecursively() || file.exists()) {
                        throw IOException("Could not remove vault item: ${file.name}")
                    }
                }
                if (dir.listFiles()?.isNotEmpty() == true) throw IOException("Vault directory is not empty")
            } catch (e: Exception) {
                fileFailure = e
            }
            if (keyFailure != null || fileFailure != null) {
                val cause = keyFailure ?: fileFailure
                throw IOException(
                    "Vault wipe incomplete (key=${keyFailure == null}, files=${fileFailure == null})",
                    cause,
                )
            }
        }
    }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/res/values-night/styles.xml)"
cat > android/app/src/main/res/values-night/styles.xml <<'GHOSTLEAF_EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <!-- AppCompat parents are required by the native biometric prompt (crashes on Android 8 and below otherwise). -->
    <style name="LaunchTheme" parent="Theme.AppCompat.DayNight.NoActionBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
    <style name="NormalTheme" parent="Theme.AppCompat.DayNight.NoActionBar">
        <item name="android:windowBackground">?android:colorBackground</item>
    </style>
</resources>
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/res/values/styles.xml)"
cat > android/app/src/main/res/values/styles.xml <<'GHOSTLEAF_EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <!-- AppCompat parents are required by the native biometric prompt (crashes on Android 8 and below otherwise). -->
    <style name="LaunchTheme" parent="Theme.AppCompat.DayNight.NoActionBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
    <style name="NormalTheme" parent="Theme.AppCompat.DayNight.NoActionBar">
        <item name="android:windowBackground">?android:colorBackground</item>
    </style>
</resources>
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/res/xml/data_extraction_rules.xml)"
cat > android/app/src/main/res/xml/data_extraction_rules.xml <<'GHOSTLEAF_EOF'
<?xml version="1.0" encoding="utf-8"?>
<data-extraction-rules>
    <cloud-backup>
        <exclude domain="root" /><exclude domain="file" /><exclude domain="database" />
        <exclude domain="sharedpref" /><exclude domain="external" />
    </cloud-backup>
    <device-transfer>
        <exclude domain="root" /><exclude domain="file" /><exclude domain="database" />
        <exclude domain="sharedpref" /><exclude domain="external" />
    </device-transfer>
</data-extraction-rules>
GHOSTLEAF_EOF
mkdir -p "$(dirname android/app/src/main/res/xml/network_security_config.xml)"
cat > android/app/src/main/res/xml/network_security_config.xml <<'GHOSTLEAF_EOF'
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <base-config cleartextTrafficPermitted="false">
        <trust-anchors>
            <certificates src="system" />
        </trust-anchors>
    </base-config>
</network-security-config>
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/main.dart)"
cat > lib/main.dart <<'GHOSTLEAF_EOF'
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services/settings_store.dart';
import 'ui/browser_screen.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF111827),
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF111827),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  final settings = await AppSettings.load();
  runApp(GhostLeafApp(settings: settings));
}
class GhostLeafApp extends StatelessWidget {
  const GhostLeafApp({super.key, required this.settings});
  final AppSettings settings;
  Color _accent() => const [
    Color(0xFF10B981), Color(0xFF3B82F6), Color(0xFF8B5CF6),
    Color(0xFFEC4899), Color(0xFFF59E0B), Color(0xFF34D399),
    Color(0xFFFB7185), Color(0xFF6366F1), Color(0xFF14B8A6),
  ][settings.accentColor.clamp(0, 8).toInt()];
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final mode = switch (settings.themeMode) { 'light' => ThemeMode.light, 'system' => ThemeMode.system, _ => ThemeMode.dark };
        final accent = _accent();
        return MaterialApp(
          title: 'GhostLeaf', debugShowCheckedModeBanner: false, themeMode: mode,
          theme: ThemeData(brightness: Brightness.light, scaffoldBackgroundColor: const Color(0xFFF5F7FA), colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.light), useMaterial3: true),
          darkTheme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: const Color(0xFF0B0F17), colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark).copyWith(surface: const Color(0xFF111827)), useMaterial3: true),
          builder: (context, child) {
            final textColor = switch (settings.appTextColor) {
              1 => Colors.white, 2 => Colors.black, 3 => Colors.yellow, _ => null,
            };
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(textScaler: TextScaler.linear(settings.appFontScale / 100)),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: textColor),
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
          home: BrowserScreen(settings: settings),
        );
      },
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/security/security_shield.dart)"
cat > lib/security/security_shield.dart <<'GHOSTLEAF_EOF'
import 'dart:io';
class NavigationDecision {
  final bool allow;
  final String reason;
  const NavigationDecision(this.allow, [this.reason = '']);
}
const Map<String, List<String>> kTrackerRuleCategories = {
  'advertising': [
    'doubleclick.net', 'googlesyndication.com', 'googleadservices.com', 'adservice.google.com',
    'adnxs.com', 'adsrvr.org', 'rubiconproject.com', 'pubmatic.com', 'openx.net', 'casalemedia.com',
    'indexww.com', 'smartadserver.com', 'criteo.com', 'criteo.net', 'taboola.com', 'outbrain.com',
    'amazon-adsystem.com', 'adform.net', 'bidswitch.net', 'contextweb.com', 'lijit.com',
    'sharethrough.com', 'teads.tv', '3lift.com', 'triplelift.com', 'yieldmo.com', 'moatads.com',
    'adsafeprotected.com', 'doubleverify.com', 'serving-sys.com', 'mathtag.com', 'bluekai.com',
    'krxd.net', 'exelator.com', 'rlcdn.com', 'agkn.com', 'tapad.com', 'liadm.com', 'id5-sync.com',
    'demdex.net', 'omtrdc.net', '2o7.net', 'everesttech.net', 'adroll.com', 'rtbhouse.com',
    'sitescout.com', 'ads.yahoo.com', 'advertising.com',
  ],
  'analytics': [
    'google-analytics.com', 'googletagmanager.com', 'googletagservices.com', 'analytics.google.com',
    'scorecardresearch.com', 'quantserve.com', 'quantcount.com', 'imrworldwide.com', 'chartbeat.net',
    'chartbeat.com', 'hotjar.com', 'hotjar.io', 'mixpanel.com', 'segment.io', 'segment.com',
    'amplitude.com', 'heapanalytics.com', 'fullstory.com', 'mouseflow.com', 'crazyegg.com',
    'clarity.ms', 'luckyorange.com', 'inspectlet.com', 'smartlook.com', 'nr-data.net',
    'optimizely.com', 'kissmetrics.com', 'woopra.com', 'statcounter.com', 'parsely.com',
    'analytics.yahoo.com', 'app-measurement.com', 'tiqcdn.com', 'ensighten.com', 'bizible.com',
    'hs-analytics.net', 'hsadspixel.net', 'mktoresp.com', 'pardot.com',
  ],
  'social': [
    'facebook.net', 'analytics.twitter.com', 'ads-twitter.com', 'ads.linkedin.com',
    'px.ads.linkedin.com', 'snap.licdn.com', 'analytics.tiktok.com', 'ads.tiktok.com',
    'business-api.tiktok.com', 'tr.snapchat.com', 'sc-static.net', 'ads.pinterest.com',
    'ct.pinterest.com', 'log.pinterest.com', 'events.reddit.com', 'alb.reddit.com', 'bat.bing.com',
  ],
  'attribution': [
    'appsflyer.com', 'app.adjust.com', 'api.branch.io', 'kochava.com', 'singular.net', 'flurry.com',
  ],
  'adult_content': [
    // LEAFSHIELD_NSFW_DOMAINS
  ],
};
final List<String> kTrackerDomains = List.unmodifiable(
    kTrackerRuleCategories.entries.where((entry) => entry.key != 'adult_content').expand((entry) => entry.value));
final List<String> kAdultContentDomains = List.unmodifiable(kTrackerRuleCategories['adult_content'] ?? const <String>[]);
const Set<String> kTrackingParamNames = {
  'gclid', 'gclsrc', 'dclid', 'gbraid', 'wbraid', 'gad_source', 'gad_campaignid', 'fbclid',
  'igshid', 'igsh', 'msclkid', 'yclid', 'twclid', 'ttclid', 'li_fat_id', 'mc_eid', 'mc_cid',
  '_hsenc', '_hsmi', 'hsctatracking', 'vero_id', 'mkt_tok', 'ef_id', 's_kwcid', 'oly_enc_id',
  'oly_anon_id', '_openstat', 'ref_src', 'rb_clickid', 'irclickid', 'cjevent', '__s', '_ga',
  '_gl', 'trk', 'trkcampaign', 'sc_cid', 'fbadid',
};
const List<String> kTrackingParamPrefixes = ['utm_', 'mtm_', 'pk_', 'hsa_', 'pf_rd_', 'pd_rd_'];
enum SearchEngine { duckDuckGo, brave, startpage, searxng }
extension SearchEngineInfo on SearchEngine {
  String get label {
    switch (this) {
      case SearchEngine.duckDuckGo:
        return 'DuckDuckGo';
      case SearchEngine.brave:
        return 'Brave Search';
      case SearchEngine.startpage:
        return 'Startpage';
      case SearchEngine.searxng:
        return 'SearXNG (your instance)';
    }
  }
}
class SecurityShield {
  static const String homeUrl = 'https://duckduckgo.com';
  static const String _searchHost = 'duckduckgo.com';
  static const Set<String> _multiLabelSuffixes = {
    'co.uk', 'org.uk', 'ac.uk', 'gov.uk', 'com.au', 'net.au', 'org.au', 'co.nz', 'co.in', 'net.in',
    'org.in', 'gov.in', 'ac.in', 'co.jp', 'co.kr', 'co.za', 'com.br', 'com.cn', 'com.mx', 'com.tr',
    'com.sg', 'com.hk', 'com.ar', 'github.io', 'blogspot.com', 'herokuapp.com', 'vercel.app',
    'netlify.app', 'pages.dev', 'workers.dev', 'web.app', 'firebaseapp.com',
  };
  static String _clean(String host) {
    var s = host.trim().toLowerCase();
    if (s.startsWith('[') && s.endsWith(']')) s = s.substring(1, s.length - 1);
    final zone = s.indexOf('%');
    if (zone >= 0) s = s.substring(0, zone);
    while (s.endsWith('.')) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }
  static List<int>? _parseLegacyIPv4(String s) {
    final parts = s.split('.');
    if (parts.isEmpty || parts.length > 4) return null;
    final nums = <int>[];
    for (final p in parts) {
      if (p.isEmpty) return null;
      int? v;
      if (p.startsWith('0x')) {
        v = int.tryParse(p.substring(2), radix: 16);
      } else if (p.length > 1 && p.startsWith('0')) {
        v = int.tryParse(p.substring(1), radix: 8);
      } else {
        v = int.tryParse(p);
      }
      if (v == null || v < 0) return null;
      nums.add(v);
    }
    final lastBytes = 5 - nums.length;
    for (var i = 0; i < nums.length - 1; i++) {
      if (nums[i] > 255) return null;
    }
    if (nums.last > (1 << (8 * lastBytes)) - 1) return null;
    var addr = 0;
    for (var i = 0; i < nums.length - 1; i++) {
      addr = (addr << 8) | nums[i];
    }
    addr = (addr << (8 * lastBytes)) | nums.last;
    return [(addr >> 24) & 255, (addr >> 16) & 255, (addr >> 8) & 255, addr & 255];
  }
  static bool _privateV4(List<int> b) =>
      b[0] == 0 ||
      b[0] == 10 ||
      b[0] == 127 ||
      b[0] >= 224 ||
      (b[0] == 100 && b[1] >= 64 && b[1] <= 127) ||
      (b[0] == 169 && b[1] == 254) ||
      (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
      (b[0] == 192 && b[1] == 168) ||
      (b[0] == 192 && b[1] == 0 && b[2] == 0) ||
      (b[0] == 198 && (b[1] == 18 || b[1] == 19)) ||
      (b[0] == 192 && b[1] == 0 && b[2] == 2) ||
      (b[0] == 198 && b[1] == 51 && b[2] == 100) ||
      (b[0] == 203 && b[1] == 0 && b[2] == 113);
  static bool _privateV6(List<int> b) {
    if (b.length != 16) return true;
    final allZeroPrefix10 = b.sublist(0, 10).every((x) => x == 0);
    if (allZeroPrefix10 && b[10] == 0xff && b[11] == 0xff) return _privateV4(b.sublist(12)); // ::ffff:a.b.c.d
    if (b.sublist(0, 12).every((x) => x == 0)) return true; // ::, ::1, IPv4-compatible
    if (b[0] == 0x00 && b[1] == 0x64 && b[2] == 0xff && b[3] == 0x9b && b[4] == 0 && b[5] == 1) return true; // local-use NAT64 64:ff9b:1::/48
    if (b[0] == 0x00 && b[1] == 0x64 && b[2] == 0xff && b[3] == 0x9b) return _privateV4(b.sublist(12)); // well-known NAT64
    return (b[0] & 0xfe) == 0xfc ||
        (b[0] == 0xfe && (b[1] & 0xc0) == 0x80) ||
        (b[0] == 0xfe && (b[1] & 0xc0) == 0xc0) ||
        b[0] == 0xff ||
        (b[0] == 0x20 && b[1] == 0x02) ||
        (b[0] == 0x20 && b[1] == 0x01 && b[2] == 0 && b[3] == 0);
  }
  static bool isPrivateOrLocalHost(String rawHost) {
    final h = _clean(rawHost);
    if (h.isEmpty || !h.contains('.') && !h.contains(':')) return true; // empty or single-label intranet name
    if (h == 'localhost' || h.endsWith('.localhost')) return true;
    for (final s in const ['.local', '.internal', '.lan', '.localdomain', '.home.arpa', '.intranet']) {
      if (h.endsWith(s)) return true;
    }
    if (h.contains(':')) {
      final ip = InternetAddress.tryParse(h);
      return ip == null ? true : _privateV6(ip.rawAddress);
    }
    final v4 = _parseLegacyIPv4(h);
    return v4 != null && _privateV4(v4);
  }
  static bool isTrackerOrAdHost(String host) {
    final h = _clean(host);
    return kTrackerDomains.any((d) => h == d || h.endsWith('.$d'));
  }
  static bool isAdultContentHost(String host) {
    final h = _clean(host);
    return kAdultContentDomains.any((d) => h == d || h.endsWith('.$d'));
  }
  static bool isIpLiteral(String host) {
    final h = _clean(host);
    return h.contains(':') || _parseLegacyIPv4(h) != null;
  }
  static String baseDomain(String host) {
    final h = _clean(host);
    if (h.contains(':') || _parseLegacyIPv4(h) != null) return h; // IP literal
    final p = h.split('.');
    if (p.length <= 2) return h;
    final last2 = '${p[p.length - 2]}.${p.last}';
    if (_multiLabelSuffixes.contains(last2) && p.length >= 3) {
      return '${p[p.length - 3]}.$last2';
    }
    return last2;
  }
  static NavigationDecision evaluateNavigation({
    required Uri targetUri,
    required String? lockedBaseDomain,
    required bool domainLockEnabled,
    required bool hasUserGesture,
  }) {
    final scheme = targetUri.scheme.toLowerCase();
    if (targetUri.toString() == 'about:blank') return const NavigationDecision(true);
    if (scheme == 'http') return const NavigationDecision(false, 'Blocked insecure HTTP connection');
    if (scheme != 'https') return NavigationDecision(false, 'Blocked non-web scheme: $scheme');
    final host = targetUri.host;
    if (targetUri.userInfo.isNotEmpty) return const NavigationDecision(false, 'Blocked URL with embedded credentials');
    if (isPrivateOrLocalHost(host)) return NavigationDecision(false, 'Blocked local/private host: $host');
    if (isAdultContentHost(host)) return NavigationDecision(false, 'Blocked adult-content domain: $host');
    if (isTrackerOrAdHost(host)) return NavigationDecision(false, 'Blocked tracker/ad domain: $host');
    if (domainLockEnabled &&
        !hasUserGesture &&
        lockedBaseDomain != null &&
        lockedBaseDomain.isNotEmpty &&
        baseDomain(host) != lockedBaseDomain) {
      return NavigationDecision(false, 'Domain Lock blocked automatic redirect to $host');
    }
    return const NavigationDecision(true);
  }
  static bool isTrackingParam(String rawName) {
    var n = rawName.toLowerCase();
    try {
      n = Uri.decodeQueryComponent(n);
    } catch (_) {
    }
    if (kTrackingParamNames.contains(n)) return true;
    for (final p in kTrackingParamPrefixes) {
      if (n.startsWith(p)) return true;
    }
    return false;
  }
  static Uri stripTrackingParams(Uri uri) {
    if (!uri.hasQuery || uri.query.isEmpty) return uri;
    final parts = uri.query.split('&').where((p) => p.isNotEmpty).toList();
    final kept = <String>[];
    for (final part in parts) {
      final eq = part.indexOf('=');
      final name = eq < 0 ? part : part.substring(0, eq);
      if (!isTrackingParam(name)) kept.add(part);
    }
    if (kept.length == parts.length) return uri;
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: uri.path,
      query: kept.isEmpty ? null : kept.join('&'),
      fragment: uri.hasFragment ? uri.fragment : null,
    );
  }
  static Uri? parseSearxBase(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return null;
    if (!s.contains('://')) s = 'https://$s';
    final u = Uri.tryParse(s);
    if (u == null || u.scheme != 'https' || u.host.isEmpty || u.userInfo.isNotEmpty) return null;
    if (isPrivateOrLocalHost(u.host) || isTrackerOrAdHost(u.host)) return null;
    return Uri(scheme: 'https', host: u.host, port: u.hasPort ? u.port : null);
  }
  static String homeFor(SearchEngine engine, {String searxBase = ''}) {
    switch (engine) {
      case SearchEngine.brave:
        return 'https://search.brave.com';
      case SearchEngine.startpage:
        return 'https://www.startpage.com';
      case SearchEngine.searxng:
        return parseSearxBase(searxBase)?.toString() ?? homeUrl;
      case SearchEngine.duckDuckGo:
        return homeUrl;
    }
  }
  static Uri searchUri(String query, {SearchEngine engine = SearchEngine.duckDuckGo, String searxBase = ''}) {
    switch (engine) {
      case SearchEngine.brave:
        return Uri.https('search.brave.com', '/search', {'q': query});
      case SearchEngine.startpage:
        return Uri.https('www.startpage.com', '/sp/search', {'query': query});
      case SearchEngine.searxng:
        final base = parseSearxBase(searxBase);
        if (base != null) return base.replace(path: '/search', queryParameters: {'q': query});
        return Uri.https(_searchHost, '/', {'q': query});
      case SearchEngine.duckDuckGo:
        return Uri.https(_searchHost, '/', {'q': query});
    }
  }
  static final RegExp _httpPrefix = RegExp(r'^https?://', caseSensitive: false);
  static final RegExp _domainLike = RegExp(
    r'^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}(?::\d{1,5})?(?:[/?#]\S*)?$',
    caseSensitive: false,
  );
  static String normalizeUserInput(
    String rawInput, {
    SearchEngine engine = SearchEngine.duckDuckGo,
    String searxBase = '',
  }) {
    final input = rawInput.trim();
    if (input.isEmpty) return homeFor(engine, searxBase: searxBase);
    final m = _httpPrefix.firstMatch(input);
    if (m != null) return 'https://${input.substring(m.end)}';
    if (_domainLike.hasMatch(input)) return 'https://$input';
    return searchUri(input, engine: engine, searxBase: searxBase).toString();
  }
}
GHOSTLEAF_EOF
python3 - <<'PYNSFW'
from pathlib import Path
import re

rules_path = Path('leafshield/nsfw-domains.txt')
source_path = Path('lib/security/security_shield.dart')
if not rules_path.is_file():
    raise SystemExit('Missing first-party LeafShield NSFW seed: ' + str(rules_path))
domains = []
for line_number, raw in enumerate(rules_path.read_text(encoding='utf-8').splitlines(), 1):
    line = raw.strip().lower()
    if not line or line.startswith('#'):
        continue
    if not re.fullmatch(r'(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}', line):
        raise SystemExit(f'Invalid domain in {rules_path}:{line_number}: {raw!r}')
    domains.append(line)
if len(domains) < 20 or len(domains) != len(set(domains)):
    raise SystemExit('LeafShield NSFW seed must contain at least 20 unique domains')
source = source_path.read_text(encoding='utf-8')
marker = "  'adult_content': [\n    // LEAFSHIELD_NSFW_DOMAINS\n  ],"
if source.count(marker) != 1:
    raise SystemExit('Expected exactly one LeafShield NSFW generation marker')
replacement = "  'adult_content': [\n    " + ', '.join(repr(domain) for domain in domains) + "\n  ],"
source_path.write_text(source.replace(marker, replacement), encoding='utf-8')
print(f'Generated LeafShield NSFW category from {len(domains)} first-party domains')
PYNSFW
mkdir -p "$(dirname lib/security/threat_heuristics.dart)"
cat > lib/security/threat_heuristics.dart <<'GHOSTLEAF_EOF'
import 'security_shield.dart';
class ThreatVerdict {
  final int score;
  final List<String> reasons;
  const ThreatVerdict(this.score, this.reasons);
  bool get suspicious => score >= 2;
  static const ThreatVerdict clean = ThreatVerdict(0, <String>[]);
}
class ThreatHeuristics {
  static const List<String> _brands = [
    'paypal', 'google', 'facebook', 'instagram', 'whatsapp', 'amazon', 'apple', 'microsoft', 'netflix',
    'binance', 'coinbase', 'metamask', 'hdfcbank', 'icicibank', 'sbi', 'onlinesbi', 'axisbank', 'kotak',
    'paytm', 'phonepe', 'flipkart', 'linkedin', 'twitter', 'dropbox', 'github', 'outlook', 'telegram',
    'chase', 'wellsfargo', 'bankofamerica', 'citibank', 'blockchain', 'steam', 'discord', 'yahoo',
    'icloud', 'office365', 'adobe', 'ebay', 'spotify', 'snapchat', 'tiktok', 'youtube',
  ];
  static const Set<String> _trusted = {
    'amazonaws.com', 'googleusercontent.com', 'githubusercontent.com', 'googleapis.com', 'gstatic.com',
    'microsoftonline.com', 'live.com', 'windows.net', 'azureedge.net', 'paypal.me', 'youtu.be',
    'onlinesbi.sbi', 'sbi.co.in', 'hdfcbank.com', 'icicibank.com', 'axisbank.com', 'kotak.com',
  };
  static const Set<String> _riskyTlds = {
    'zip', 'mov', 'xyz', 'top', 'tk', 'ml', 'ga', 'cf', 'gq', 'click', 'link', 'country', 'kim', 'work',
    'support', 'rest', 'loan', 'men', 'date', 'download', 'stream', 'gdn', 'racing', 'review', 'trade',
    'win', 'bid', 'cam', 'icu', 'buzz', 'monster',
  };
  static const List<String> _lureWords = [
    'login', 'signin', 'verify', 'secure', 'account', 'update', 'wallet', 'bank', 'support', 'billing',
    'confirm', 'recover', 'unlock', 'refund', 'claim', 'reward', 'kyc',
  ];
  static const Set<String> _banking = {
    'hdfcbank.com', 'icicibank.com', 'onlinesbi.sbi', 'sbi.co.in', 'axisbank.com', 'kotak.com',
    'paypal.com', 'chase.com', 'wellsfargo.com', 'bankofamerica.com', 'citibank.com', 'citi.com',
    'paytm.com', 'phonepe.com', 'coinbase.com', 'binance.com', 'revolut.com', 'wise.com', 'stripe.com',
  };
  static bool isBankingHost(String host) {
    final b = SecurityShield.baseDomain(host);
    return _banking.contains(b);
  }
  static String _normalizeLookalike(String s) {
    return s
        .replaceAll('0', 'o')
        .replaceAll('1', 'l')
        .replaceAll('3', 'e')
        .replaceAll('5', 's')
        .replaceAll('rn', 'm')
        .replaceAll('vv', 'w')
        .replaceAll('-', '');
  }
  static int _distance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = List<int>.filled(b.length + 1, 0);
      cur[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        var v = prev[j] + 1;
        if (cur[j - 1] + 1 < v) v = cur[j - 1] + 1;
        if (prev[j - 1] + cost < v) v = prev[j - 1] + cost;
        cur[j] = v;
      }
      prev = cur;
    }
    return prev[b.length];
  }
  static ThreatVerdict assess(String rawHost) {
    final host = rawHost.trim().toLowerCase();
    if (host.isEmpty || SecurityShield.isIpLiteral(host)) return ThreatVerdict.clean;
    final base = SecurityShield.baseDomain(host);
    if (_trusted.contains(base)) return ThreatVerdict.clean;
    var score = 0;
    final reasons = <String>[];
    if (host.split('.').any((l) => l.startsWith('xn--')) || host.codeUnits.any((c) => c > 127)) {
      score += 3;
      reasons.add('Address uses look-alike (internationalised) characters.');
    }
    final baseLabels = base.split('.');
    final label = baseLabels.first;
    final tld = baseLabels.last;
    final subPart = host.length > base.length ? host.substring(0, host.length - base.length - 1) : '';
    final subLabels = subPart.isEmpty ? <String>[] : subPart.split('.');
    final tokens = label.split('-');
    final squashed = label.replaceAll('-', '');
    final risky = _riskyTlds.contains(tld);
    for (final brand in _brands) {
      if (label == brand) {
        if (risky) {
          score += 2;
          reasons.add('Uses the name "$brand" on an unusual ".$tld" domain.');
        }
        break;
      }
      if (subLabels.contains(brand)) {
        score += 3;
        reasons.add('"$brand" appears as a subdomain of an unrelated site ($base).');
        break;
      }
      if (tokens.length > 1 && tokens.contains(brand)) {
        score += 3;
        reasons.add('Contains the brand name "$brand" plus extra words; the real site is not on this domain.');
        break;
      }
      if (_normalizeLookalike(label) == brand) {
        score += 3;
        reasons.add('Looks like "$brand" but is spelled differently.');
        break;
      }
      if (brand.length >= 6 && squashed.length >= 6 && _distance(squashed, brand) == 1) {
        score += 3;
        reasons.add('Looks like "$brand" but is spelled differently.');
        break;
      }
    }
    if (risky && _lureWords.any((w) => host.contains(w))) {
      score += 2;
      reasons.add('Unusual ".$tld" domain combined with account/login wording.');
    }
    if (subLabels.length >= 4) {
      score += 1;
      reasons.add('Unusually deep subdomain nesting.');
    }
    return ThreatVerdict(score, reasons);
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/services/download_manager.dart)"
cat > lib/services/download_manager.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import '../security/security_shield.dart';
import 'download_utils.dart';
import 'native_bridge.dart';
import 'settings_store.dart';
enum DownloadState { queued, running, paused, finishing, done, failed, canceled }
class _Fatal implements Exception {
  const _Fatal(this.message);
  final String message;
  @override
  String toString() => message;
}
class _Seg {
  _Seg(this.start, this.end) : pos = start;
  final int start;
  final int end; // inclusive; -1 = unbounded (unknown length)
  int pos; // next byte to write
}
class _Mutex {
  Future<void> _tail = Future<void>.value();
  Future<T> run<T>(Future<T> Function() f) {
    final c = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        c.complete(await f());
      } catch (e, s) {
        c.completeError(e, s);
      }
    });
    return c.future;
  }
}
class DownloadTask {
  DownloadTask({
    required this.id,
    required this.url,
    required this.fileName,
    required this.risk,
    this.mime,
    this.userAgent,
    this.expectedSha256,
  });
  final String id;
  final Uri url;
  String fileName;
  final String? mime;
  final String? userAgent;
  final String? expectedSha256;
  DownloadRisk risk;
  DownloadState state = DownloadState.queued;
  int total = -1;
  int received = 0;
  double bytesPerSec = 0;
  String? error;
  String? sha256;
  String? vaultId;
  int connections = 1;
  int autoRetries = 0;
  String? sessionToken;
  String? identityId;
  final List<_Seg> _segs = [];
  final _Mutex _io = _Mutex();
  RandomAccessFile? _raf;
  String? _tmpPath;
  HttpClient? _client;
  bool _pause = false;
  bool _stop = false;
  bool _abort = false;
  bool _ranged = false;
  Uri? _finalUri;
  String? _validator; // strong ETag or Last-Modified, sent as If-Range on resume
  int _lastRecv = 0;
  int _lastSpaceCheck = 0;
  DateTime _lastAt = DateTime.now();
  bool get _halt => _pause || _stop || _abort;
  bool get isActive => state == DownloadState.running || state == DownloadState.queued || state == DownloadState.finishing;
  double get progress => total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0;
  double get etaSeconds => bytesPerSec > 1 && total > 0 ? (total - received) / bytesPerSec : double.nan;
}
class DownloadManager extends ChangeNotifier {
  DownloadManager({required this.settings, required this.stats});
  final AppSettings settings;
  final PrivacyStats stats;
  final List<DownloadTask> tasks = [];
  static const int _maxParallel = 3;
  static const int _minSegmentedBytes = 4 * 1024 * 1024;
  static const int _segmentTarget = 2 * 1024 * 1024;
  Timer? _ticker;
  String? _tmpDir;
  int _seq = 0;
  bool _disposed = false;
  void _changed() {
    if (!_disposed) notifyListeners();
  }
  Future<DownloadTask> enqueue({
    required Uri url,
    required String fileName,
    String? mime,
    String? userAgent,
    String? expectedSha256,
  }) async {
    if (settings.useTor) {
      throw StateError('Direct downloads are off in Tor mode. Use "With login" from the page.');
    }
    if (settings.blockRiskyDownloads && RiskAnalyzer.assess(fileName, mime).level == RiskLevel.high) {
      throw StateError('Blocked: high-risk file type.');
    }
    _tmpDir ??= await NativeBridge.tempDir();
    final hash = (expectedSha256 ?? '').trim().toLowerCase();
    final t = DownloadTask(
      id: 'd${DateTime.now().microsecondsSinceEpoch}_${_seq++}',
      url: url,
      fileName: fileName,
      mime: mime,
      userAgent: userAgent,
      expectedSha256: RegExp(r'^[0-9a-f]{64}$').hasMatch(hash) ? hash : null,
      risk: RiskAnalyzer.assess(fileName, mime),
    );
    tasks.insert(0, t);
    _changed();
    _pump();
    return t;
  }
  void _pump() {
    var running = tasks.where((t) => t.state == DownloadState.running || t.state == DownloadState.finishing).length;
    for (final t in tasks.reversed) {
      if (running >= _maxParallel) break;
      if (t.state == DownloadState.queued) {
        running++;
        unawaited(_run(t));
      }
    }
    _ticker ??= Timer.periodic(const Duration(milliseconds: 500), (_) => _tick());
  }
  void _tick() {
    final now = DateTime.now();
    var any = false;
    for (final t in tasks) {
      if (t.state != DownloadState.running) continue;
      any = true;
      final dt = now.difference(t._lastAt).inMilliseconds / 1000.0;
      if (dt <= 0) continue;
      final inst = (t.received - t._lastRecv) / dt;
      t.bytesPerSec = t.bytesPerSec == 0 ? inst : t.bytesPerSec * 0.7 + inst * 0.3;
      t._lastRecv = t.received;
      t._lastAt = now;
    }
    if (any) {
      _changed();
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
  }
  void pause(DownloadTask t) {
    if (t.sessionToken != null) return;
    if (t.state == DownloadState.running) {
      t._pause = true;
      t._client?.close(force: true);
    } else if (t.state == DownloadState.queued) {
      t.state = DownloadState.paused;
      _changed();
    }
  }
  void pauseAll() {
    for (final t in tasks) {
      pause(t);
    }
  }
  void resumeAll() {
    for (final t in tasks) {
      if (t.state == DownloadState.paused) resume(t);
    }
  }
  Future<void> clearFinished() async {
    for (final t in List<DownloadTask>.of(tasks)) {
      if (t.state == DownloadState.done || t.state == DownloadState.canceled || t.state == DownloadState.failed) {
        await remove(t);
      }
    }
  }
  void resume(DownloadTask t) {
    if (t.state == DownloadState.paused || t.state == DownloadState.failed) {
      t.autoRetries = 0;
      t.state = DownloadState.queued;
      t.error = null;
      _changed();
      _pump();
    }
  }
  Future<void> Function(String token)? onSessionCancel;
  DownloadTask trackSession({required String token, required String identityId, required Uri url, required String fileName, String? mime, int total = -1}) {
    final t = DownloadTask(id: 's$token', url: url, fileName: fileName, mime: mime, risk: RiskAnalyzer.assess(fileName, mime));
    t.sessionToken = token;
    t.identityId = identityId;
    t.total = total;
    t.state = DownloadState.running;
    tasks.insert(0, t);
    _changed();
    return t;
  }
  DownloadTask? _bySession(String token) {
    for (final t in tasks) {
      if (t.sessionToken == token) return t;
    }
    return null;
  }
  void sessionProgress(String token, int received, int total) {
    final t = _bySession(token);
    if (t == null || t.state != DownloadState.running) return;
    t.received = received;
    if (total > 0) t.total = total;
    _changed();
  }
  Future<void> sessionDone(String token, String path, String name, int size) async {
    final t = _bySession(token);
    if (t == null || t.state != DownloadState.running) {
      try {
        await File(path).delete();
      } catch (_) {}
      return;
    }
    t.state = DownloadState.finishing;
    _changed();
    try {
      final entry = await NativeBridge.vaultImport(path: path, name: name, mime: t.mime ?? 'application/octet-stream');
      t.fileName = name;
      t.sha256 = entry.sha256;
      t.vaultId = entry.id;
      t.total = entry.size;
      t.received = entry.size;
      t.state = DownloadState.done;
      stats.bump(downloads: 1);
    } catch (e) {
      t.state = DownloadState.failed;
      t.error = e is PlatformException ? (e.message ?? 'Could not store the file') : e.toString();
    } finally {
      try { await File(path).delete(); } catch (_) {}
    }
    _changed();
  }
  void sessionFailed(String token, String message) {
    final t = _bySession(token);
    if (t == null || t.state == DownloadState.canceled) return;
    t.state = DownloadState.failed;
    t.error = message;
    _changed();
  }
  void dropIdentity(String identityId) {
    for (final t in List<DownloadTask>.of(tasks)) {
      if (t.identityId == identityId &&
          t.state != DownloadState.done &&
          t.state != DownloadState.canceled &&
          t.state != DownloadState.finishing) {
        unawaited(cancel(t));
      }
    }
    _changed();
  }
  Future<void> cancel(DownloadTask t) async {
    if (t.sessionToken != null) {
      if (t.state != DownloadState.done &&
          t.state != DownloadState.canceled &&
          t.state != DownloadState.finishing) {
        await onSessionCancel?.call(t.sessionToken!);
        if (t.state != DownloadState.finishing && t.state != DownloadState.done) {
          t.state = DownloadState.canceled;
          _changed();
          _pump();
        }
      }
      return;
    }
    if (t.state == DownloadState.done ||
        t.state == DownloadState.canceled ||
        t.state == DownloadState.finishing) return;
    t._stop = true;
    t._client?.close(force: true);
    await t._io.run(() async {
      if (t.state != DownloadState.finishing && t.state != DownloadState.done) {
        await _discard(t);
      }
    });
    if (t.state != DownloadState.finishing && t.state != DownloadState.done) {
      t.state = DownloadState.canceled;
      _changed();
      _pump();
    }
  }
  Future<void> remove(DownloadTask t) async {
    if (t.state == DownloadState.running || t.state == DownloadState.finishing) return;
    await _discard(t);
    tasks.remove(t);
    _changed();
  }
  Future<void> cancelAll() async {
    Object? failure;
    for (final t in List<DownloadTask>.of(tasks)) {
      try {
        await cancel(t);
      } catch (e) {
        failure ??= e;
      }
    }
    try {
      await NativeBridge.purgeTemp();
    } catch (e) {
      failure ??= e;
    }
    if (failure != null) {
      throw StateError('Download cleanup failed; temporary files may remain.');
    }
  }

  Future<void> _run(DownloadTask t) async {
    if (t._stop) {
      await t._io.run(() async { await _discard(t); });
      t.state = DownloadState.canceled;
      _changed();
      return;
    }
    t.state = DownloadState.running;
    t.error = null;
    t._pause = false;
    t._stop = false;
    t._abort = false;
    t._lastRecv = t.received;
    t._lastAt = DateTime.now();
    _changed();
    try {
      await _transfer(t);
      if (t._pause) {
        t.state = DownloadState.paused;
      } else if (t._stop) {
        await _discard(t);
        t.state = DownloadState.canceled;
      } else {
        await _finish(t);
      }
    } on _Fatal catch (e) {
      _fail(t, e.message);
    } on PlatformException catch (e) {
      await _discard(t);
      _fail(t, e.code == 'HASH_MISMATCH' ? 'SHA-256 does not match the value you entered. File deleted.' : (e.message ?? 'Vault error'));
    } on TimeoutException {
      _halted(t, 'Connection timed out');
    } on SocketException catch (e) {
      _halted(t, 'Network error: ${e.message}');
    } on HandshakeException {
      _halted(t, 'Secure connection failed (TLS error)');
    } on HttpException catch (e) {
      _halted(t, e.message);
    } on FileSystemException catch (e) {
      _fail(t, 'Storage error: ${e.message}');
    } catch (e) {
      _halted(t, 'Unexpected error: $e');
    } finally {
      t._client?.close(force: true);
      t._client = null;
      _changed();
      _pump();
    }
  }
  void _fail(DownloadTask t, String message) {
    if (t._pause) {
      t.state = DownloadState.paused;
    } else if (t._stop) {
      t.state = DownloadState.canceled;
    } else {
      t.state = DownloadState.failed;
      t.error = message;
    }
  }
  void _halted(DownloadTask t, String message) {
    _fail(t, message);
    if (t.state != DownloadState.failed || t.autoRetries >= 3 || _disposed) return;
    t.autoRetries++;
    final n = t.autoRetries;
    t.error = '$message. Retrying ($n/3)…';
    unawaited(Future<void>.delayed(Duration(seconds: 5 * n), () {
      if (!_disposed && t.state == DownloadState.failed && t.autoRetries == n) {
        t.state = DownloadState.queued;
        _changed();
        _pump();
      }
    }));
  }
  Future<void> _discard(DownloadTask t) async {
    final raf = t._raf;
    t._raf = null;
    try {
      await raf?.close();
    } catch (_) {
    }
    final p = t._tmpPath;
    if (p != null) {
      final file = File(p);
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {
        if (await file.exists()) {
          throw FileSystemException('Could not remove plaintext download staging file', p);
        }
      }
      if (await file.exists()) {
        throw FileSystemException('Plaintext download staging file still exists after cleanup', p);
      }
      t._tmpPath = null;
    }
    t._segs.clear();
    t._ranged = false;
    t.received = 0;
  }

  Future<void> _guard(Uri u) async {
    final d = SecurityShield.evaluateNavigation(
      targetUri: u,
      lockedBaseDomain: null,
      domainLockEnabled: false,
      hasUserGesture: true,
    );
    if (!d.allow) throw _Fatal(d.reason);
    if (SecurityShield.isIpLiteral(u.host)) return; // literal already vetted by evaluateNavigation
    final addrs = await InternetAddress.lookup(u.host).timeout(const Duration(seconds: 10));
    for (final a in addrs) {
      if (SecurityShield.isPrivateOrLocalHost(a.address)) {
        throw const _Fatal('Blocked: the server name resolves to a private/local address.');
      }
    }
  }
  Future<String?> _cookieFor(Uri u) async => null;
  Future<void> _drain(HttpClientResponse r) async {
    try {
      await r.listen(null).cancel();
    } catch (_) {
    }
  }
  Future<HttpClientResponse> _request(
    DownloadTask t,
    HttpClient c,
    Uri start, {
    String? cookie,
    String? range,
    String? ifRange,
  }) async {
    var uri = start;
    for (var hop = 0; hop < 6; hop++) {
      await _guard(uri);
      final req = await c.getUrl(uri).timeout(const Duration(seconds: 30));
      req.followRedirects = false;
      req.headers.set(HttpHeaders.acceptHeader, '*/*');
      req.headers.set(HttpHeaders.acceptLanguageHeader, 'en-US,en;q=0.5');
      req.headers.set('Sec-GPC', '1');
      req.headers.set('DNT', '1');
      if (cookie != null && cookie.isNotEmpty && uri.host == t.url.host) {
        req.headers.set(HttpHeaders.cookieHeader, cookie);
      }
      if (range != null) {
        req.headers.set(HttpHeaders.rangeHeader, range);
        if (ifRange != null) req.headers.set(HttpHeaders.ifRangeHeader, ifRange);
      }
      final resp = await req.close().timeout(const Duration(seconds: 30));
      final code = resp.statusCode;
      if (code == 301 || code == 302 || code == 303 || code == 307 || code == 308) {
        final loc = resp.headers.value(HttpHeaders.locationHeader);
        await _drain(resp);
        if (loc == null || loc.isEmpty) throw const HttpException('Redirect without a target');
        uri = uri.resolve(loc);
        continue;
      }
      if (code >= 400) {
        await _drain(resp);
        if (code == 401 || code == 403) {
          throw _Fatal('Access denied (HTTP $code). The site may require sign-in or block downloads.');
        }
        if (code == 404 || code == 410) throw _Fatal('File not found (HTTP $code).');
        if (code == 416) throw const _Fatal('The server rejected the requested byte range.');
        throw HttpException('Server error (HTTP $code)');
      }
      t._finalUri = uri;
      return resp;
    }
    throw const _Fatal('Too many redirects.');
  }
  Future<HttpClientResponse> _rangeRequest(DownloadTask t, HttpClient c, _Seg s, String? cookie) async {
    final r = await _request(
      t,
      c,
      t._finalUri ?? t.url,
      cookie: cookie,
      range: 'bytes=${s.pos}-${s.end < 0 ? '' : s.end}',
      ifRange: t._validator,
    );
    if (r.statusCode != 206) {
      await _drain(r);
      throw const _Fatal('The file changed on the server or resume is not supported. Start the download again.');
    }
    final m = RegExp(r'bytes\s+(\d+)-(\d+)/(\d+|\*)').firstMatch(r.headers.value('content-range') ?? '');
    if (m == null || int.parse(m.group(1)!) != s.pos) {
      await _drain(r);
      throw const _Fatal('The server answered with an unexpected byte range.');
    }
    return r;
  }
  Future<ConnectionTask<Socket>> _pinnedConnectionFactory(
    Uri uri,
    String? proxyHost,
    int? proxyPort,
  ) async {
    if (proxyHost != null || proxyPort != null) {
      throw const SocketException('Proxy downloads are not supported by the pinned direct connection.');
    }
    final addresses = await InternetAddress.lookup(uri.host).timeout(const Duration(seconds: 10));
    if (addresses.isEmpty ||
        addresses.any((address) => SecurityShield.isPrivateOrLocalHost(address.address))) {
      throw const SocketException('Blocked: download host resolved to a private/local address.');
    }
    final port = uri.hasPort ? uri.port : (uri.scheme.toLowerCase() == 'https' ? 443 : 80);
    final rawStart = Socket.startConnect(addresses.first, port);
    if (uri.scheme.toLowerCase() != 'https') return rawStart;
    var cancelled = false;
    final upgraded = rawStart.then((task) async {
      final raw = await task.socket;
      if (cancelled) {
        raw.destroy();
        throw const SocketException('Connection cancelled');
      }
      final secure = await SecureSocket.secure(raw, host: uri.host);
      if (cancelled) {
        secure.destroy();
        throw const SocketException('Connection cancelled');
      }
      return secure;
    });
    return ConnectionTask.fromSocket(upgraded, () {
      cancelled = true;
      unawaited(rawStart.then((task) => task.cancel()).catchError((_) {}));
    });
  }
  Future<void> _transfer(DownloadTask t) async {
    _tmpDir ??= await NativeBridge.tempDir();
    if (t._stop) return;
    final client = HttpClient()
      ..connectionFactory = _pinnedConnectionFactory
      ..findProxy = ((_) => 'DIRECT')
      ..connectionTimeout = const Duration(seconds: 20)
      ..idleTimeout = const Duration(seconds: 15)
      ..autoUncompress = false;
    final ua = t.userAgent;
    if (ua != null && ua.isNotEmpty) client.userAgent = ua;
    t._client = client;
    final cookie = await _cookieFor(t.url);
    if (t._stop) return;
    final maxBytes = settings.maxDownloadMiB * 1024 * 1024;
    if (await NativeBridge.availableSpace() < 256 * 1024 * 1024) {
      throw const _Fatal('Not enough free storage. GhostLeaf preserves a 256 MB safety reserve.');
    }
    if (t._stop) return;
    if (t._raf != null && t._ranged) {
      final open = t._segs.where((s) => s.pos <= s.end).toList();
      t.connections = open.length;
      await _runAll(t, client, [for (final s in open) _runSeg(t, client, s, cookie, maxBytes)]);
      return;
    }
    if (t._raf != null) await _discard(t);
    if (t._stop) return;
    final resp = await _request(t, client, t.url, cookie: cookie);
    if (t._stop) {
      await _drain(resp);
      return;
    }
    final len = resp.contentLength;
    final available = await NativeBridge.availableSpace();
    if (t._stop) {
      await _drain(resp);
      return;
    }
    if (len > 0 && len > available - 256 * 1024 * 1024) {
      await _drain(resp);
      throw _Fatal('Not enough free storage for ${formatBytes(len)} while preserving the 256 MB safety reserve.');
    }
    final etag = resp.headers.value(HttpHeaders.etagHeader);
    final lastMod = resp.headers.value(HttpHeaders.lastModifiedHeader);
    t._validator = (etag != null && etag.isNotEmpty && !etag.startsWith('W/')) ? etag : lastMod;
    final acceptsRanges = (resp.headers.value(HttpHeaders.acceptRangesHeader) ?? '').toLowerCase().contains('bytes');
    t.total = len > 0 ? len : -1;
    if (maxBytes > 0 && t.total > maxBytes) {
      await _drain(resp);
      throw _Fatal('File is ${formatBytes(t.total)}, above your configured limit of ${formatBytes(maxBytes)}.');
    }
    final path = '$_tmpDir/${t.id}.part';
    t._tmpPath = path;
    t._raf = await File(path).open(mode: FileMode.write);
    t.received = 0;
    t._lastRecv = 0;
    final canSegment = acceptsRanges && t.total >= _minSegmentedBytes && settings.segments > 1 && t._validator != null;
    if (!canSegment) {
      t._ranged = false;
      t.connections = 1;
      final seg = _Seg(0, t.total > 0 ? t.total - 1 : -1);
      t._segs.add(seg);
      await _runAll(t, client, [_runSeg(t, client, seg, cookie, maxBytes, first: resp)]);
      return;
    }
    t._ranged = true;
    await t._raf!.truncate(t.total);
    final n = math.max(2, math.min(settings.segments, (t.total / _segmentTarget).ceil()));
    final size = (t.total / n).ceil();
    for (var i = 0; i < n; i++) {
      final start = i * size;
      if (start >= t.total) break;
      t._segs.add(_Seg(start, math.min(t.total - 1, start + size - 1)));
    }
    t.connections = t._segs.length;
    final futures = <Future<void>>[
      for (var i = 0; i < t._segs.length; i++)
        _runSeg(t, client, t._segs[i], cookie, maxBytes, first: i == 0 ? resp : null),
    ];
    await _runAll(t, client, futures);
  }
  Future<void> _runAll(DownloadTask t, HttpClient client, List<Future<void>> futures) async {
    try {
      await Future.wait(futures, eagerError: true);
    } catch (_) {
      t._abort = true;
      client.close(force: true);
      await Future.wait(futures.map((f) => f.then<void>((_) {}, onError: (Object _) {})));
      rethrow;
    }
  }
  Future<void> _runSeg(
    DownloadTask t,
    HttpClient client,
    _Seg s,
    String? cookie,
    int maxBytes, {
    HttpClientResponse? first,
  }) async {
    var resp = first;
    var attempt = 0;
    while (true) {
      if (t._halt || t._stop) return;
      try {
        resp ??= await _rangeRequest(t, client, s, cookie);
        await _pipe(t, s, resp, maxBytes);
        return;
      } catch (e) {
        resp = null;
        if (t._halt || t._stop) return;
        if (e is _Fatal) rethrow;
        attempt++;
        if (attempt > 4) rethrow;
        await Future<void>.delayed(Duration(seconds: 1 << (attempt - 1)));
      }
    }
  }
  Future<void> _pipe(DownloadTask t, _Seg s, HttpClientResponse resp, int maxBytes) async {
    await for (final chunk in resp.timeout(const Duration(seconds: 30))) {
      if (t._halt || t._stop) return;
      var data = chunk;
      if (s.end >= 0) {
        final remain = s.end - s.pos + 1;
        if (remain <= 0) break;
        if (data.length > remain) data = data.sublist(0, remain);
      }
      final pos = s.pos;
      final raf = t._raf;
      if (raf == null) return;
      await t._io.run(() async {
        await raf.setPosition(pos);
        await raf.writeFrom(data);
      });
      s.pos += data.length;
      t.received += data.length;
      if (t.received - t._lastSpaceCheck >= 8 * 1024 * 1024) {
        t._lastSpaceCheck = t.received;
        final available = await NativeBridge.availableSpace();
        if (available < 256 * 1024 * 1024) {
          throw const _Fatal('Stopped to preserve 256 MB of free device storage. Free space and resume.');
        }
      }
      if (s.end < 0 && maxBytes > 0 && s.pos > maxBytes) {
        throw _Fatal('Download exceeded your limit of ${formatBytes(maxBytes)}.');
      }
      if (s.end >= 0 && s.pos > s.end) break;
    }
    if (s.end >= 0 && s.pos <= s.end && !t._halt) {
      throw const SocketException('Connection closed before the segment finished');
    }
  }
  Future<void> _finish(DownloadTask t) async {
    t.state = DownloadState.finishing;
    _changed();
    final raf = t._raf;
    final path = t._tmpPath;
    if (raf == null || path == null) throw const _Fatal('Temporary file is missing.');
    final complete = t._segs.every((s) => s.end < 0 || s.pos > s.end) && (t.total <= 0 || t.received >= t.total);
    if (!complete) throw const HttpException('Download ended before all bytes arrived');
    await raf.flush();
    await raf.setPosition(0);
    final head = await raf.read(16);
    await raf.close();
    t._raf = null;
    t.risk = RiskAnalyzer.assess(t.fileName, t.mime, head: head);
    final entry = await NativeBridge.vaultImport(
      path: path,
      name: t.fileName,
      mime: t.mime ?? 'application/octet-stream',
      expectedSha256: t.expectedSha256,
    );
    try {
      await File(path).delete();
    } catch (_) {
    }
    t._tmpPath = null;
    t.sha256 = entry.sha256;
    t.vaultId = entry.id;
    t.total = t.total > 0 ? t.total : entry.size;
    t.received = t.total;
    t.state = DownloadState.done;
    stats.bump(downloads: 1);
  }
  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    for (final t in tasks) {
      t._stop = true;
      t._client?.close(force: true);
    }
    super.dispose();
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/services/download_utils.dart)"
cat > lib/services/download_utils.dart <<'GHOSTLEAF_EOF'
class FileNamer {
  static final RegExp _controlChars =
      RegExp(r'[\u0000-\u001F\u007F\u200B-\u200F\u202A-\u202E\u2066-\u2069\uFEFF]');
  static final RegExp _badChars = RegExp(r'[\\/:*?"<>|]');
  static const Map<String, String> _mimeExt = {
    'application/pdf': 'pdf',
    'image/png': 'png',
    'image/jpeg': 'jpg',
    'image/gif': 'gif',
    'image/webp': 'webp',
    'text/plain': 'txt',
    'text/html': 'html',
    'application/zip': 'zip',
    'application/json': 'json',
    'video/mp4': 'mp4',
    'audio/mpeg': 'mp3',
    'application/vnd.android.package-archive': 'apk',
  };
  static String? _fromContentDisposition(String? cd) {
    if (cd == null || cd.isEmpty) return null;
    final star = RegExp(r"filename\*\s*=\s*([^']*)'[^']*'([^;]+)", caseSensitive: false).firstMatch(cd);
    if (star != null) {
      try {
        return Uri.decodeComponent(star.group(2)!.trim());
      } catch (_) {
      }
    }
    final quoted = RegExp(r'filename\s*=\s*"((?:[^"\\]|\\.)*)"', caseSensitive: false).firstMatch(cd);
    if (quoted != null) return quoted.group(1)!.replaceAll(r'\"', '"');
    final plain = RegExp(r'filename\s*=\s*([^;]+)', caseSensitive: false).firstMatch(cd);
    if (plain != null) return plain.group(1)!.trim();
    return null;
  }
  static String sanitize(String raw, {String fallback = 'download'}) {
    var s = raw.replaceAll(_controlChars, '');
    s = s.replaceAll(_badChars, '_');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    while (s.startsWith('.')) {
      s = s.substring(1);
    }
    s = s.replaceAll(RegExp(r'[. ]+$'), '');
    if (s.isEmpty) return fallback;
    if (s.length > 120) {
      final dot = s.lastIndexOf('.');
      if (dot > 0 && s.length - dot <= 12) {
        final ext = s.substring(dot);
        s = s.substring(0, 120 - ext.length) + ext;
      } else {
        s = s.substring(0, 120);
      }
    }
    return s;
  }
  static String fromHeaders({required Uri url, String? contentDisposition, String? suggested, String? mime}) {
    String? name = _fromContentDisposition(contentDisposition);
    if (name == null || name.trim().isEmpty) {
      if (suggested != null && suggested.trim().isNotEmpty) name = suggested;
    }
    if (name == null || name.trim().isEmpty) {
      final segs = url.pathSegments.where((s) => s.isNotEmpty).toList();
      if (segs.isNotEmpty) {
        try {
          name = Uri.decodeComponent(segs.last);
        } catch (_) {
          name = segs.last;
        }
      }
    }
    var out = sanitize(name ?? 'download');
    if (!out.contains('.')) {
      final base = (mime ?? '').split(';').first.trim().toLowerCase();
      final ext = _mimeExt[base];
      if (ext != null) out = '$out.$ext';
    }
    return out;
  }
}
enum RiskLevel { low, medium, high }
class DownloadRisk {
  final RiskLevel level;
  final String note;
  const DownloadRisk(this.level, this.note);
  static const DownloadRisk none = DownloadRisk(RiskLevel.low, '');
}
class RiskAnalyzer {
  static const Set<String> _high = {
    'apk', 'xapk', 'apks', 'exe', 'msi', 'bat', 'cmd', 'com', 'scr', 'pif', 'js', 'jse', 'vbs', 'vbe',
    'wsf', 'wsh', 'ps1', 'psm1', 'sh', 'bash', 'jar', 'dex', 'so', 'appimage', 'dmg', 'pkg', 'deb',
    'rpm', 'iso', 'lnk', 'reg', 'hta', 'cpl', 'docm', 'xlsm', 'pptm', 'dotm',
  };
  static const Set<String> _medium = {
    'zip', 'rar', '7z', 'tar', 'gz', 'tgz', 'bz2', 'xz', 'html', 'htm', 'xhtml', 'svg', 'mht',
  };
  static String extensionOf(String fileName) {
    final lower = fileName.toLowerCase();
    final dot = lower.lastIndexOf('.');
    return dot >= 0 ? lower.substring(dot + 1) : '';
  }
  static DownloadRisk assess(String fileName, String? mime, {List<int>? head}) {
    final lower = fileName.toLowerCase();
    final ext = extensionOf(fileName);
    var level = RiskLevel.low;
    var note = '';
    if (_high.contains(ext)) {
      level = RiskLevel.high;
      note = ext == 'apk' || ext == 'xapk' || ext == 'apks'
          ? 'Android app package: installing it outside a trusted store can compromise your device.'
          : 'Executable or script file type.';
    } else if (_medium.contains(ext)) {
      level = RiskLevel.medium;
      note = 'Archives and web documents can carry harmful content.';
    }
    final dbl = RegExp(r'\.(pdf|docx?|xlsx?|pptx?|jpe?g|png|gif|txt|mp3|mp4|zip)\.([a-z0-9]{2,8})$').firstMatch(lower);
    if (dbl != null && _high.contains(dbl.group(2))) {
      level = RiskLevel.high;
      note = 'Disguised as .${dbl.group(1)} but is really .${dbl.group(2)}.';
    }
    if (head != null && head.length >= 4) {
      String? kind;
      if (head[0] == 0x4D && head[1] == 0x5A) {
        kind = 'Windows executable';
      } else if (head[0] == 0x7F && head[1] == 0x45 && head[2] == 0x4C && head[3] == 0x46) {
        kind = 'native executable (ELF)';
      } else if (head[0] == 0x64 && head[1] == 0x65 && head[2] == 0x78 && head[3] == 0x0A) {
        kind = 'Android DEX code';
      } else if (head[0] == 0x23 && head[1] == 0x21) {
        kind = 'script';
      }
      if (kind != null && !_high.contains(ext)) {
        level = RiskLevel.high;
        note = 'The file content is a $kind, which does not match ".$ext".';
      }
    }
    return DownloadRisk(level, note);
  }
}
String formatBytes(num bytes) {
  if (bytes < 0) return '?';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var v = bytes.toDouble();
  var i = 0;
  while (v >= 1024 && i < units.length - 1) {
    v /= 1024;
    i++;
  }
  return '${v.toStringAsFixed(i == 0 || v >= 100 ? 0 : 1)} ${units[i]}';
}
String formatEta(double seconds) {
  if (seconds.isNaN || seconds.isInfinite || seconds < 0) return '--';
  final s = seconds.round();
  if (s < 60) return '${s}s';
  if (s < 3600) return '${s ~/ 60}m ${s % 60}s';
  return '${s ~/ 3600}h ${(s % 3600) ~/ 60}m';
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/services/gecko_api.dart)"
cat > lib/services/gecko_api.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'dart:ui' show Color;
import 'package:flutter/services.dart';
import 'native_bridge.dart';
class NativeFailure implements Exception {
  const NativeFailure(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => message.isEmpty ? code : message;
}
class IdentityInfo {
  const IdentityInfo({
    required this.id,
    required this.name,
    required this.temporary,
    required this.color,
    required this.icon,
    required this.isLocked,
    required this.lockMethod,
    required this.autoLock,
    required this.lockSeconds,
    required this.keepHistory,
    required this.closePolicy,
    required this.ttlMinutes,
    required this.reauthOnSwitch,
    required this.tabCount,
    required this.fingerprint,
    required this.pinWaitMs,
  });
  final String id;
  final String name;
  final bool temporary;
  final int color;
  final String icon;
  final bool isLocked;
  final String lockMethod; // none | pin | biometric | device
  final bool autoLock;
  final int lockSeconds;
  final bool keepHistory;
  final String closePolicy; // manual | lastTab | appExit | inactivity | oneTime
  final int ttlMinutes;
  final bool reauthOnSwitch;
  final int tabCount;
  final String fingerprint;
  final int pinWaitMs;
  bool get hasLock => lockMethod != 'none';
  Color get tint => Color(0xFF000000 | color);
  factory IdentityInfo.fromMap(Map<Object?, Object?> m) => IdentityInfo(
        id: (m['id'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        temporary: m['temporary'] == true,
        color: (m['color'] as num?)?.toInt() ?? 0x10B981,
        icon: (m['icon'] ?? 'person').toString(),
        isLocked: m['isLocked'] == true,
        lockMethod: (m['lockMethod'] ?? 'none').toString(),
        autoLock: m['autoLock'] != false,
        lockSeconds: (m['lockSeconds'] as num?)?.toInt() ?? 300,
        keepHistory: m['keepHistory'] != false,
        closePolicy: (m['closePolicy'] ?? 'manual').toString(),
        ttlMinutes: (m['ttlMinutes'] as num?)?.toInt() ?? 0,
        reauthOnSwitch: m['reauthOnSwitch'] == true,
        tabCount: (m['tabCount'] as num?)?.toInt() ?? 0,
        fingerprint: (m['fingerprint'] ?? '').toString(),
        pinWaitMs: (m['pinWaitMs'] as num?)?.toInt() ?? 0,
      );
}
class TabInfo {
  const TabInfo({
    required this.id,
    required this.identityId,
    required this.url,
    required this.title,
    required this.pinned,
    required this.loading,
    required this.progress,
    required this.canBack,
    required this.canForward,
    required this.secure,
    required this.blocked,
  });
  final String id;
  final String identityId;
  final String url;
  final String title;
  final bool pinned;
  final bool loading;
  final int progress;
  final bool canBack;
  final bool canForward;
  final bool secure;
  final int blocked;
  factory TabInfo.fromMap(Map<Object?, Object?> m) => TabInfo(
        id: (m['id'] ?? '').toString(),
        identityId: (m['identityId'] ?? '').toString(),
        url: (m['url'] ?? '').toString(),
        title: (m['title'] ?? '').toString(),
        pinned: m['pinned'] == true,
        loading: m['loading'] == true,
        progress: (m['progress'] as num?)?.toInt() ?? 0,
        canBack: m['canBack'] == true,
        canForward: m['canForward'] == true,
        secure: m['secure'] == true,
        blocked: (m['blocked'] as num?)?.toInt() ?? 0,
      );
  String get host => Uri.tryParse(url)?.host ?? '';
  String get label => title.isNotEmpty ? title : (host.isNotEmpty ? host : 'New tab');
}
class GeckoApi {
  static const MethodChannel _identity = MethodChannel('ghostleaf/identity');
  static const MethodChannel _tabs = MethodChannel('ghostleaf/tabs');
  static const MethodChannel _security = MethodChannel('ghostleaf/security');
  static const MethodChannel _privacy = MethodChannel('ghostleaf/privacy');
  static const MethodChannel _browser = MethodChannel('ghostleaf/browser');
  static const EventChannel _events = EventChannel('ghostleaf/events');
  static Stream<Map<Object?, Object?>>? _stream;
  static Stream<Map<Object?, Object?>> get events =>
      _stream ??= _events.receiveBroadcastStream().map((Object? e) => e is Map ? Map<Object?, Object?>.from(e) : <Object?, Object?>{}).asBroadcastStream();
  static Future<Object?> _call(MethodChannel ch, String method, [Map<String, Object?> args = const <String, Object?>{}]) async {
    final Object? raw;
    try {
      raw = await ch.invokeMethod<Object?>(method, args);
    } on PlatformException catch (e) {
      throw NativeFailure(e.code, e.message ?? '');
    } on MissingPluginException {
      throw const NativeFailure('UNAVAILABLE', 'The native module is not available');
    }
    if (raw is! Map) throw const NativeFailure('BAD_REPLY', 'Unexpected native reply');
    if (raw['ok'] == true) return raw['data'];
    throw NativeFailure((raw['code'] ?? 'NATIVE_ERROR').toString(), (raw['message'] ?? '').toString());
  }
  static List<Map<Object?, Object?>> _rows(Object? d) {
    if (d is! List) return const <Map<Object?, Object?>>[];
    return [for (final e in d) if (e is Map) Map<Object?, Object?>.from(e)];
  }
  static Future<List<IdentityInfo>> listIdentities() async {
    final d = await _call(_identity, 'list');
    final rows = d is Map ? _rows(d['identities']) : const <Map<Object?, Object?>>[];
    return [for (final m in rows) IdentityInfo.fromMap(m)];
  }
  static Future<({bool biometric, bool credential})> capabilities() async {
    final d = await _call(_identity, 'capabilities');
    final m = d is Map ? d : const <Object?, Object?>{};
    return (biometric: m['biometric'] == true, credential: m['credential'] == true);
  }
  static Future<IdentityInfo> createIdentity({
    required String name,
    required bool temporary,
    required int color,
    String icon = 'person',
    String closePolicy = 'manual',
    int ttlMinutes = 30,
  }) async {
    final d = await _call(_identity, 'create', {
      'name': name, 'temporary': temporary, 'color': color, 'icon': icon, 'closePolicy': closePolicy, 'ttlMinutes': ttlMinutes,
    });
    return IdentityInfo.fromMap(d is Map ? Map<Object?, Object?>.from(d) : const <Object?, Object?>{});
  }
  static Future<void> updateIdentity(String id, {String? name, int? color, String? icon, bool? keepHistory, String? closePolicy, int? ttlMinutes}) async {
    await _call(_identity, 'update', {
      'id': id, 'name': name, 'color': color, 'icon': icon, 'keepHistory': keepHistory, 'closePolicy': closePolicy, 'ttlMinutes': ttlMinutes,
    });
  }
  static Future<void> deleteIdentity(String id, {String? confirm}) => _call(_identity, 'delete', {'id': id, 'confirm': confirm});
  static Future<void> setLock(String id, {required String method, String? pin, bool autoLock = true, int lockSeconds = 300, bool reauth = false}) =>
      _call(_identity, 'setLock', {'id': id, 'method': method, 'pin': pin, 'autoLock': autoLock, 'lockSeconds': lockSeconds, 'reauth': reauth});
  static Future<bool> authenticate(String title) async => (await _call(_identity, 'authenticate', {'title': title})) == true;
  static Future<void> unlock(String id, {String? pin}) => _call(_identity, 'unlock', {'id': id, 'pin': pin});
  static Future<void> lock(String id) => _call(_identity, 'lock', {'id': id});
  static Future<void> lockAll() => _call(_identity, 'lockAll');
  static Future<void> touch(String id) => _call(_identity, 'touch', {'id': id});
  static Future<void> sweep(String? foreground) => _call(_identity, 'sweep', {'foreground': foreground});
  static Future<void> appState({required bool foreground}) => _call(_identity, 'appState', {'foreground': foreground});
  static Future<({List<TabInfo> tabs, String? selected})> listTabs(String identityId) async {
    final d = await _call(_tabs, 'list', {'identityId': identityId});
    final m = d is Map ? d : const <Object?, Object?>{};
    return (tabs: [for (final t in _rows(m['tabs'])) TabInfo.fromMap(t)], selected: m['selected'] as String?);
  }
  static Future<TabInfo> openTab(String identityId, {String? url}) async {
    final d = await _call(_tabs, 'open', {'identityId': identityId, 'url': url});
    return TabInfo.fromMap(d is Map ? Map<Object?, Object?>.from(d) : const <Object?, Object?>{});
  }
  static Future<void> closeTab(String identityId, String tabId) => _call(_tabs, 'close', {'identityId': identityId, 'tabId': tabId});
  static Future<void> selectTab(String identityId, String tabId) => _call(_tabs, 'select', {'identityId': identityId, 'tabId': tabId});
  static Future<void> navigate(String identityId, String tabId, String url) =>
      _call(_tabs, 'navigate', {'identityId': identityId, 'tabId': tabId, 'url': url});
  static Future<void> approveNavigationOnce(String identityId, String tabId) =>
      _call(_tabs, 'approveNavigationOnce', {'identityId': identityId, 'tabId': tabId});
  static Future<void> back(String identityId, String tabId) => _call(_tabs, 'back', {'identityId': identityId, 'tabId': tabId});
  static Future<void> forward(String identityId, String tabId) => _call(_tabs, 'forward', {'identityId': identityId, 'tabId': tabId});
  static Future<void> reload(String identityId, String tabId) => _call(_tabs, 'reload', {'identityId': identityId, 'tabId': tabId});
  static Future<void> stop(String identityId, String tabId) => _call(_tabs, 'stop', {'identityId': identityId, 'tabId': tabId});
  static Future<void> exitFullScreen(String identityId, String tabId) => _call(_tabs, 'exitFullScreen', {'identityId': identityId, 'tabId': tabId});
  static Future<void> pinTab(String identityId, String tabId, bool pinned) =>
      _call(_tabs, 'pin', {'identityId': identityId, 'tabId': tabId, 'pinned': pinned});
  static Future<void> hideIdentity(String identityId) => _call(_tabs, 'hide', {'identityId': identityId});
  static Future<List<Map<Object?, Object?>>> bookmarks(String identityId) async => _rows(await _call(_browser, 'bookmarks', {'identityId': identityId}));
  static Future<void> addBookmark(String identityId, String url, String title) =>
      _call(_browser, 'addBookmark', {'identityId': identityId, 'url': url, 'title': title});
  static Future<void> removeBookmark(String identityId, int rowId) => _call(_browser, 'removeBookmark', {'identityId': identityId, 'rowId': rowId});
  static Future<List<Map<Object?, Object?>>> readingList(String identityId) async => _rows(await _call(_browser, 'readingList', {'identityId': identityId}));
  static Future<void> saveReadingItem(String identityId, String url, String title) =>
      _call(_browser, 'saveReadingItem', {'identityId': identityId, 'url': url, 'title': title});
  static Future<void> removeReadingItem(String identityId, int rowId) =>
      _call(_browser, 'removeReadingItem', {'identityId': identityId, 'rowId': rowId});
  static Future<List<Map<Object?, Object?>>> history(String identityId) async => _rows(await _call(_browser, 'history', {'identityId': identityId, 'limit': 200}));
  static Future<void> clearHistory(String identityId) => _call(_browser, 'clearHistory', {'identityId': identityId});
  static Future<Map<Object?, Object?>> pageTool(String identityId, String tabId, String which) async {
    final d = await _call(_browser, which, {'identityId': identityId, 'tabId': tabId});
    return d is Map ? Map<Object?, Object?>.from(d) : const <Object?, Object?>{};
  }
  static Future<bool> findPage(String identityId, String tabId, String query, {bool backward = false}) async {
    final d = await _call(_browser, 'findPage', {
      'identityId': identityId, 'tabId': tabId, 'query': query, 'backward': backward,
    });
    return d is Map && d['found'] == true;
  }
  static Future<bool> toggleDesktopMode(String identityId, String tabId) async {
    final d = await _call(_browser, 'toggleDesktopMode', {
      'identityId': identityId, 'tabId': tabId,
    });
    return d == true;
  }
  static Future<void> setHttpMode(bool enabled) => _call(_browser, 'setHttpMode', {'enabled': enabled});
  static Future<void> setCosmetic(String identityId, bool on) => _call(_browser, 'setCosmetic', {'identityId': identityId, 'on': on});
  static Future<void> setAccessibility(String identityId) => _call(_browser, 'setAccessibility', {'identityId': identityId});
  static Future<void> refreshFilterConfig(String identityId) => _call(_browser, 'refreshFilterConfig', {'identityId': identityId});
  static Future<void> downloadStart(String identityId, String token, int maxBytes) =>
      _call(_browser, 'downloadStart', {'identityId': identityId, 'token': token, 'maxBytes': maxBytes});
  static Future<void> downloadCancel(String identityId, String token) => _call(_browser, 'downloadCancel', {'identityId': identityId, 'token': token});
  static Future<List<Map<Object?, Object?>>> permissions(String identityId) async => _rows(await _call(_privacy, 'permissions', {'identityId': identityId}));
  static Future<void> setPermission(String identityId, String origin, String perm, bool allow) =>
      _call(_privacy, 'setPermission', {'identityId': identityId, 'origin': origin, 'perm': perm, 'allow': allow});
  static Future<void> removePermission(String identityId, String key, String perm) =>
      _call(_privacy, 'removePermission', {'identityId': identityId, 'key': key, 'perm': perm});
  static Future<Map<Object?, Object?>> clearData(String identityId, {String? confirm}) async {
    final d = await _call(_privacy, 'clearData', {'identityId': identityId, 'confirm': confirm});
    return d is Map ? Map<Object?, Object?>.from(d) : const <Object?, Object?>{};
  }
  static Future<Map<Object?, Object?>> panic(String mode, {String identityId = '', String? confirm, bool wipeVault = false}) async {
    final d = await _call(_privacy, 'panic', {'mode': mode, 'identityId': identityId, 'confirm': confirm});
    if (wipeVault) await NativeBridge.vaultWipe();
    return d is Map ? Map<Object?, Object?>.from(d) : const <Object?, Object?>{};
  }
  static Future<List<Map<Object?, Object?>>> securityEvents() async => _rows(await _call(_security, 'events', {'limit': 100}));
  static Future<void> clearSecurityEvents() => _call(_security, 'clearEvents');
  static Future<List<Map<Object?, Object?>>> selfTest() async => _rows(await _call(_security, 'selfTest'));
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/services/identity_controller.dart)"
cat > lib/services/identity_controller.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'download_manager.dart';
import 'gecko_api.dart';
import 'settings_store.dart';
String? homeNavigationTabId({required String? selectedTabId, required String? startupTabId, required Iterable<String> tabIds}) {
  final existing = tabIds.toSet();
  if (selectedTabId != null && existing.contains(selectedTabId)) return selectedTabId;
  if (startupTabId != null && existing.contains(startupTabId)) return startupTabId;
  return null;
}
class IdentityController extends ChangeNotifier {
  IdentityController({required this.settings, required this.stats, required this.downloads}) {
    _sub = GeckoApi.events.listen(_onEvent, onError: (Object _) {});
    downloads.onSessionCancel = (t) async {
      final id = _tokenOwner[t];
      try {
        if (id != null) await _safe(() => GeckoApi.downloadCancel(id, t));
      } finally {
        _tokenOwner.remove(t);
      }
    };
  }
  final AppSettings settings;
  final PrivacyStats stats;
  final DownloadManager downloads;
  StreamSubscription<Map<Object?, Object?>>? _sub;
  final Map<String, String> _tokenOwner = {};
  List<IdentityInfo> identities = const [];
  String? activeId;
  List<TabInfo> tabs = const [];
  String? selectedTabId;
  String? homeTabId;
  bool ready = false;
  String? fatal;
  bool fullScreen = false;
  bool biometric = false;
  bool credential = false;
  final ValueNotifier<Map<Object?, Object?>?> downloadOffer = ValueNotifier<Map<Object?, Object?>?>(null);
  final ValueNotifier<Map<Object?, Object?>?> redirectWarning = ValueNotifier<Map<Object?, Object?>?>(null);
  final ValueNotifier<String?> securityWarning = ValueNotifier<String?>(null);
  final ValueNotifier<String?> toast = ValueNotifier<String?>(null);
  IdentityInfo? get active {
    for (final i in identities) {
      if (i.id == activeId) return i;
    }
    return null;
  }
  TabInfo? get selected {
    for (final t in tabs) {
      if (t.id == selectedTabId) return t;
    }
    return null;
  }
  Future<void> _safe(Future<void> Function() f) async {
    try {
      await f();
    } on NativeFailure catch (e) {
      toast.value = e.toString();
    }
  }
  Future<void> start() async {
    try {
      final c = await GeckoApi.capabilities();
      biometric = c.biometric;
      credential = c.credential;
      identities = await GeckoApi.listIdentities();
      if (identities.isEmpty) {
        await GeckoApi.createIdentity(name: 'Personal', temporary: false, color: 0x10B981);
        identities = await GeckoApi.listIdentities();
      }
      ready = true;
      notifyListeners();
      final first = identities.firstWhere((i) => !i.temporary, orElse: () => identities.first);
      await switchTo(first.id);
      if (!settings.restoreSession) {
        // Keep the native selected tab available for the first Home navigation,
        // but do not select or display it until the user opens a site.
        homeTabId = selectedTabId;
        selectedTabId = null;
        notifyListeners();
      }
    } on NativeFailure catch (e) {
      fatal = e.toString();
      notifyListeners();
    }
  }
  Future<void> refreshIdentities() async {
    identities = await GeckoApi.listIdentities();
    notifyListeners();
  }
  Future<void> switchTo(String id) async {
    final old = activeId;
    if (old != null && old != id) {
      await _safe(() => GeckoApi.hideIdentity(old));
    }
    activeId = id;
    tabs = const [];
    selectedTabId = null;
    homeTabId = null;
    notifyListeners();
    await refreshIdentities();
    final i = active;
    if (i == null) return;
    if (i.isLocked) return;
    await loadTabs();
    unawaited(_safe(() => GeckoApi.sweep(id)));
  }
  Future<void> loadTabs() async {
    final id = activeId;
    if (id == null) return;
    try {
      final r = await GeckoApi.listTabs(id);
      if (activeId != id) return;
      tabs = r.tabs;
      selectedTabId = r.selected ?? (r.tabs.isEmpty ? null : r.tabs.first.id);
    } on NativeFailure catch (e) {
      if (e.code != 'LOCKED') toast.value = e.toString();
      tabs = const [];
      selectedTabId = null;
    }
    notifyListeners();
  }
  Future<void> unlock(String id, {String? pin}) async {
    await GeckoApi.unlock(id, pin: pin);
    await refreshIdentities();
    if (id == activeId) await loadTabs();
  }
  Future<void> newTab({String? url}) async {
    final id = activeId;
    if (id == null) return;
    await _safe(() async {
      final t = await GeckoApi.openTab(id, url: url);
      await GeckoApi.selectTab(id, t.id);
      selectedTabId = t.id;
      homeTabId = null;
      await loadTabs();
    });
  }
  Future<void> selectTab(String tabId) async {
    final id = activeId;
    if (id == null) return;
    selectedTabId = tabId;
    notifyListeners();
    await _safe(() => GeckoApi.selectTab(id, tabId));
  }
  Future<void> closeTab(String tabId) async {
    final id = activeId;
    if (id == null) return;
    await _safe(() => GeckoApi.closeTab(id, tabId));
    await loadTabs();
    if (tabs.isEmpty) await newTab();
  }
  Future<void> go(String input) async {
    final id = activeId;
    final t = selectedTabId;
    if (id == null || t == null) return;
    await _safe(() => GeckoApi.navigate(id, t, input));
  }
  Future<void> navigateFromHome(String input) async {
    final id = activeId;
    if (id == null) return;
    final target = homeNavigationTabId(
      selectedTabId: selectedTabId,
      startupTabId: homeTabId,
      tabIds: tabs.map((tab) => tab.id),
    );
    if (target == null) {
      homeTabId = null;
      await newTab(url: input);
      return;
    }
    await _safe(() async {
      await GeckoApi.selectTab(id, target);
      selectedTabId = target;
      homeTabId = null;
      await GeckoApi.navigate(id, target, input);
      await loadTabs();
    });
  }
  Future<IdentityInfo?> create({required String name, required bool temporary, required int color, String closePolicy = 'manual', int ttl = 30}) async {
    try {
      final i = await GeckoApi.createIdentity(name: name, temporary: temporary, color: color, closePolicy: closePolicy, ttlMinutes: ttl);
      await refreshIdentities();
      return i;
    } on NativeFailure catch (e) {
      toast.value = e.toString();
      return null;
    }
  }
  Future<void> remove(String id, {String? confirm}) async {
    await GeckoApi.deleteIdentity(id, confirm: confirm);
    await _afterRemoval(id);
  }
  Future<void> _afterRemoval(String id) async {
    downloads.dropIdentity(id);
    identities = await GeckoApi.listIdentities();
    if (activeId == id) {
      activeId = null;
      tabs = const [];
      selectedTabId = null;
      if (identities.isEmpty) {
        await GeckoApi.createIdentity(name: 'Personal', temporary: false, color: 0x10B981);
        identities = await GeckoApi.listIdentities();
      }
      notifyListeners();
      await switchTo(identities.first.id);
    } else {
      notifyListeners();
    }
  }
  Future<bool> acceptDownload(Map<Object?, Object?> offer) async {
    final identity = (offer['identityId'] ?? '').toString();
    final token = (offer['token'] ?? '').toString();
    final url = Uri.tryParse((offer['url'] ?? '').toString());
    final name = (offer['name'] ?? 'download').toString();
    final mime = (offer['mime'] ?? '').toString();
    final length = (offer['length'] as num?)?.toInt() ?? -1;
    if (identity.isEmpty || token.isEmpty || url == null ||
        (url.scheme != 'https' && url.scheme != 'http')) {
      if (token.isNotEmpty) await declineDownload(offer);
      toast.value = 'This download offer is invalid or has expired.';
      return false;
    }
    _tokenOwner[token] = identity;
    downloads.trackSession(
      token: token,
      identityId: identity,
      url: url,
      fileName: name,
      mime: mime.isEmpty ? null : mime,
      total: length,
    );
    try {
      // Gecko owns the original response (including its exact path, headers and cookies).
      // Never re-fetch the redacted display origin as a substitute download URL.
      await GeckoApi.downloadStart(identity, token, settings.maxDownloadMiB * 1024 * 1024);
      return true;
    } catch (e) {
      _tokenOwner.remove(token);
      downloads.sessionFailed(token, e.toString());
      try { await GeckoApi.downloadCancel(identity, token); } catch (_) {}
      toast.value = 'Download could not start: $e';
      return false;
    }
  }
  Future<void> declineDownload(Map<Object?, Object?> offer) async {
    final identity = (offer['identityId'] ?? '').toString();
    final token = (offer['token'] ?? '').toString();
    await _safe(() => GeckoApi.downloadCancel(identity, token));
  }
  void _onEvent(Map<Object?, Object?> e) {
    final type = (e['type'] ?? '').toString();
    switch (type) {
      case 'tab':
        final t = TabInfo.fromMap(e);
        if (t.identityId != activeId) return;
        final k = tabs.indexWhere((x) => x.id == t.id);
        if (k >= 0) {
          final list = List<TabInfo>.of(tabs);
          list[k] = t;
          tabs = list;
          notifyListeners();
        }
        break;
      case 'tabList':
        if ((e['identityId'] ?? '').toString() != activeId) return;
        final rows = e['tabs'];
        if (rows is List) {
          tabs = [for (final r in rows) if (r is Map) TabInfo.fromMap(Map<Object?, Object?>.from(r))];
          if (!tabs.any((t) => t.id == selectedTabId)) selectedTabId = tabs.isEmpty ? null : tabs.first.id;
          notifyListeners();
        }
        break;
      case 'fullScreen':
        if ((e['identityId'] ?? '').toString() != activeId) return;
        final eventTabId = (e['tabId'] ?? '').toString();
        if (eventTabId.isEmpty || !tabs.any((tab) => tab.id == eventTabId)) return;
        final active = e['active'] == true;
        // GeckoView may report fullscreen before Flutter's selected-tab state catches
        // up. Accept entry for a real tab in the active identity, but never let a
        // late exit event from an old tab close the currently selected tab's mode.
        if (!active && eventTabId != selectedTabId) return;
        if (active && selectedTabId != eventTabId) selectedTabId = eventTabId;
        if (fullScreen == active) return;
        fullScreen = active;
        notifyListeners();
        break;
      case 'blocked':
        stats.bump(blocked: 1);
        break;
      case 'securityDegraded':
        securityWarning.value = (e['message'] ?? 'A security component did not start').toString();
        break;
      case 'blockedNavigation':
        stats.bump(blocked: 1);
        final reason = (e['reason'] ?? '').toString();
        final confirmable = reason.contains('Domain Lock') || reason.startsWith('Potential phishing site');
        if (e['redirect'] == true && confirmable &&
            (e['identityId'] ?? '').toString() == activeId && (e['tabId'] ?? '').toString() == selectedTabId) {
          redirectWarning.value = Map<Object?, Object?>.from(e);
        } else {
          toast.value = (e['reason'] ?? 'A navigation was blocked').toString();
        }
        break;
      case 'identityLocked':
        final lockedId = (e['identityId'] ?? '').toString();
        downloads.dropIdentity(lockedId);
        unawaited(refreshIdentities());
        if (lockedId == activeId) {
          tabs = const [];
          selectedTabId = null;
          notifyListeners();
        }
        break;
      case 'identityUnlocked':
        unawaited(refreshIdentities());
        break;
      case 'identityRemoved':
        unawaited(_afterRemoval((e['identityId'] ?? '').toString()));
        stats.bump(wipe: 1);
        break;
      case 'permissionDenied':
        toast.value = 'Blocked ${(e['perm'] ?? '').toString()} request from ${Uri.tryParse((e['origin'] ?? '').toString())?.host ?? 'a site'}';
        break;
      case 'tabCrashed':
        toast.value = 'A tab crashed; it will reopen when selected';
        break;
      case 'tabRecovered':
        toast.value = 'A crashed tab was restored';
        break;
      case 'download':
        downloadOffer.value = e;
        break;
      case 'downloadProgress':
        downloads.sessionProgress((e['token'] ?? '').toString(), (e['received'] as num?)?.toInt() ?? 0, (e['total'] as num?)?.toInt() ?? -1);
        break;
      case 'downloadDone':
        unawaited(downloads.sessionDone((e['token'] ?? '').toString(), (e['path'] ?? '').toString(), (e['name'] ?? 'download').toString(), (e['size'] as num?)?.toInt() ?? 0));
        break;
      case 'downloadFailed':
        downloads.sessionFailed((e['token'] ?? '').toString(), (e['message'] ?? 'Download failed').toString());
        break;
    }
  }
  @override
  void dispose() {
    _sub?.cancel();
    downloadOffer.dispose();
    redirectWarning.dispose();
    securityWarning.dispose();
    toast.dispose();
    super.dispose();
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/services/native_bridge.dart)"
cat > lib/services/native_bridge.dart <<'GHOSTLEAF_EOF'
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart';
class VaultEntry {
  final String id;
  final String name;
  final String mime;
  final int size;
  final String sha256;
  final int addedMs;
  const VaultEntry({
    required this.id,
    required this.name,
    required this.mime,
    required this.size,
    required this.sha256,
    required this.addedMs,
  });
  factory VaultEntry.fromJson(Map<String, dynamic> m) => VaultEntry(
        id: (m['id'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        mime: (m['mime'] ?? 'application/octet-stream').toString(),
        size: (m['size'] as num?)?.toInt() ?? 0,
        sha256: (m['sha256'] ?? '').toString(),
        addedMs: (m['added'] as num?)?.toInt() ?? 0,
      );
}
class IntegrityReport {
  final bool rooted;
  final bool hooked;
  final bool debugger;
  final bool debuggable;
  final bool? certOk; // null = no official certificate configured at build time
  final String certSha256;
  final List<String> findings;
  const IntegrityReport({
    required this.rooted,
    required this.hooked,
    required this.debugger,
    required this.debuggable,
    required this.certOk,
    required this.certSha256,
    required this.findings,
  });
  static const IntegrityReport unknown = IntegrityReport(
    rooted: false,
    hooked: false,
    debugger: false,
    debuggable: false,
    certOk: null,
    certSha256: '',
    findings: <String>[],
  );
  bool get compromised => hooked || debugger || debuggable || certOk == false;
  bool get clean => findings.isEmpty;
  factory IntegrityReport.fromMap(Map<String, dynamic> m) {
    final raw = m['findings'];
    return IntegrityReport(
      rooted: m['root'] == true,
      hooked: m['hooks'] == true,
      debugger: m['debugger'] == true,
      debuggable: m['debuggable'] == true,
      certOk: m['certOk'] as bool?,
      certSha256: (m['cert'] ?? '').toString(),
      findings: raw is List<dynamic> ? raw.map((e) => e.toString()).toList() : <String>[],
    );
  }
}
class NativeBridge {
  static const MethodChannel _ch = MethodChannel('ghostleaf/native');
  static Future<String> tempDir() async => await _ch.invokeMethod<String>('tempDir') ?? '';
  static Future<void> purgeTemp() async {
    await _ch.invokeMethod<void>('purgeTemp');
  }
  static Future<void> purgeStaleTemp() async {
    await _ch.invokeMethod<void>('purgeStaleTemp');
  }
  static Future<int> availableSpace() async =>
      await _ch.invokeMethod<int>('availableSpace') ?? 0;
  static Future<String> readDiagnostics() async =>
      await _ch.invokeMethod<String>('readDiagnostics') ?? 'No diagnostic data returned.';
  static Future<void> setScreenshotProtection(bool enabled) async {
    await _ch.invokeMethod<void>('setScreenshotProtection', <String, Object>{'enabled': enabled});
  }
  static Future<List<VaultEntry>> vaultList() async {
    final s = await _ch.invokeMethod<String>('vaultList') ?? '[]';
    final decoded = jsonDecode(s) as List<dynamic>;
    return [for (final e in decoded) VaultEntry.fromJson(e as Map<String, dynamic>)];
  }
  static Future<VaultEntry> vaultImport({
    required String path,
    required String name,
    required String mime,
    String? expectedSha256,
  }) async {
    final s = await _ch.invokeMethod<String>('vaultImport', <String, dynamic>{
          'path': path,
          'name': name,
          'mime': mime,
          'expected': expectedSha256 ?? '',
        }) ??
        '{}';
    return VaultEntry.fromJson(jsonDecode(s) as Map<String, dynamic>);
  }
  static Future<String> blobGet(String name) async =>
      await _ch.invokeMethod<String>('blobGet', <String, dynamic>{'name': name}) ?? '';
  static Future<void> blobPut(String name, String json) async {
    await _ch.invokeMethod<void>('blobPut', <String, dynamic>{'name': name, 'json': json});
  }
  static Future<Uint8List> vaultRead(String id, int maxBytes) async =>
      await _ch.invokeMethod<Uint8List>('vaultRead', <String, dynamic>{'id': id, 'max': maxBytes}) ?? Uint8List(0);
  static Future<bool> vaultExport(String id) async =>
      await _ch.invokeMethod<bool>('vaultExport', <String, dynamic>{'id': id}) ?? false;
  static Future<void> vaultDelete(String id) async {
    await _ch.invokeMethod<void>('vaultDelete', <String, dynamic>{'id': id});
  }
  static Future<void> vaultWipe() async {
    await _ch.invokeMethod<void>('vaultWipe');
  }
  static Future<String> privateDnsMode() async => await _ch.invokeMethod<String>('privateDnsMode') ?? 'unknown';
  static Future<void> openNetworkSettings() async {
    await _ch.invokeMethod<void>('openNetworkSettings');
  }
  static Future<IntegrityReport> integrity(String expectedCertSha256) async {
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('integrity', <String, dynamic>{'expected': expectedCertSha256});
      return m == null ? IntegrityReport.unknown : IntegrityReport.fromMap(m);
    } catch (_) {
      return IntegrityReport.unknown;
    }
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/services/secure_stores.dart)"
cat > lib/services/secure_stores.dart <<'GHOSTLEAF_EOF'
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'native_bridge.dart';
class PasswordEntry {
  final String id;
  final String site;
  final String user;
  final String password;
  final String note;
  const PasswordEntry({
    required this.id,
    required this.site,
    required this.user,
    required this.password,
    required this.note,
  });
}
class PasswordStore extends ChangeNotifier {
  PasswordStore({
    Future<String> Function()? readBlob,
    Future<void> Function(String json)? writeBlob,
  })  : _readBlob = readBlob ?? (() => NativeBridge.blobGet('passwords')),
        _writeBlob = writeBlob ?? ((json) => NativeBridge.blobPut('passwords', json));

  final Future<String> Function() _readBlob;
  final Future<void> Function(String json) _writeBlob;
  final List<PasswordEntry> items = [];
  bool _loaded = false;
  String? loadError;
  bool get ready => _loaded && loadError == null;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      final s = await _readBlob();
      final decoded = s.isEmpty ? <dynamic>[] : jsonDecode(s);
      if (decoded is! List) throw const FormatException('Password vault data is not a list');
      final loaded = <PasswordEntry>[];
      for (final value in decoded) {
        if (value is! Map) throw const FormatException('Password vault entry is malformed');
        final m = Map<String, dynamic>.from(value);
        final id = m['id'], site = m['site'], user = m['user'], password = m['password'];
        final note = m['note'] ?? '';
        if (id is! String || site is! String || user is! String ||
            password is! String || note is! String) {
          throw const FormatException('Password vault entry has invalid fields');
        }
        loaded.add(PasswordEntry(id: id, site: site, user: user, password: password, note: note));
      }
      items..clear()..addAll(loaded);
      _loaded = true;
      loadError = null;
    } catch (_) {
      // Never reinterpret a damaged vault as empty: a later save must not overwrite it.
      loadError = 'Could not read saved passwords. No changes were made.';
    }
    notifyListeners();
  }

  Future<void> _save(List<PasswordEntry> next) => _writeBlob(jsonEncode([
        for (final p in next)
          <String, String>{'id': p.id, 'site': p.site, 'user': p.user, 'password': p.password, 'note': p.note},
      ]));

  Future<void> upsert(PasswordEntry e) async {
    if (!ready) throw StateError(loadError ?? 'Password vault is not ready');
    final next = List<PasswordEntry>.of(items);
    final i = next.indexWhere((x) => x.id == e.id);
    if (i >= 0) {
      next[i] = e;
    } else {
      next.insert(0, e);
    }
    await _save(next);
    items..clear()..addAll(next);
    notifyListeners();
  }

  Future<void> remove(PasswordEntry e) async {
    if (!ready) throw StateError(loadError ?? 'Password vault is not ready');
    final next = List<PasswordEntry>.of(items)..removeWhere((x) => x.id == e.id);
    await _save(next);
    items..clear()..addAll(next);
    notifyListeners();
  }

  void forget() {
    items.clear();
    _loaded = false;
    loadError = null;
    notifyListeners();
  }

  static String newId() => '${DateTime.now().microsecondsSinceEpoch}${math.Random.secure().nextInt(1 << 20)}';
}
String generatePassword({int length = 20}) {
  const chars = 'abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789!@#\$%^&*-_=+?';
  final r = math.Random.secure();
  return String.fromCharCodes([for (var i = 0; i < length; i++) chars.codeUnitAt(r.nextInt(chars.length))]);
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/services/settings_store.dart)"
cat > lib/services/settings_store.dart <<'GHOSTLEAF_EOF'
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'gecko_api.dart';
import '../security/security_shield.dart';
class AppSettings extends ChangeNotifier {
  AppSettings._(this._p);
  final SharedPreferences _p;
  static Future<AppSettings> load() async => AppSettings._(await SharedPreferences.getInstance());
  Future<void> reloadFromNative() async {
    await _p.reload();
    notifyListeners();
  }
  Future<void> _set(String key, Object value) async {
    if (value is bool) {
      await _p.setBool(key, value);
    } else if (value is int) {
      await _p.setInt(key, value);
    } else if (value is String) {
      await _p.setString(key, value);
    }
    notifyListeners();
  }
  SearchEngine get searchEngine {
    final i = _p.getInt('searchEngine') ?? 0;
    return SearchEngine.values[math.max(0, math.min(i, SearchEngine.values.length - 1))];
  }
  Future<void> setSearchEngine(SearchEngine e) => _set('searchEngine', e.index);
  String get searxBase => _p.getString('searxBase') ?? '';
  Future<void> setSearxBase(String v) => _set('searxBase', v.trim());
  int get dohMode => _p.getInt('dohMode') ?? 2;
  Future<void> setDohMode(int v) => _set('dohMode', v);
  int get dohProvider => _p.getInt('dohProvider') ?? 0;
  Future<void> setDohProvider(int v) => _set('dohProvider', v);
  String get dohCustom => _p.getString('dohCustom') ?? '';
  Future<void> setDohCustom(String v) => _set('dohCustom', v.trim());
  bool get blockWebRtc => _p.getBool('blockWebRtc') ?? true;
  Future<void> setBlockWebRtc(bool v) => _set('blockWebRtc', v);
  bool get allowHttpBrowsing => _p.getBool('allowHttpBrowsing') ?? false;
  Future<void> setAllowHttpBrowsing(bool v) async {
    final previous = allowHttpBrowsing;
    await _set('allowHttpBrowsing', v);
    try {
      await GeckoApi.setHttpMode(v);
    } catch (_) {
      await _set('allowHttpBrowsing', previous);
      rethrow;
    }
  }
  bool get fingerprintProtection => _p.getBool('fingerprintProtection') ?? true;
  Future<void> setFingerprintProtection(bool v) => _set('fingerprintProtection', v);
  bool get cosmeticCleanup => _p.getBool('cosmeticCleanup') ?? true;
  Future<void> setCosmeticCleanup(bool v) => _set('cosmeticCleanup', v);
  bool get maximumSecurity => _p.getBool('maximumSecurity') ?? true;
  Future<void> setMaximumSecurity(bool v) => _set('maximumSecurity', v);
  bool get useTor => _p.getBool('useTor') ?? false;
  Future<void> setUseTor(bool v) async {
    await _set('useTor', v);
    await GeckoApi.setHttpMode(allowHttpBrowsing && !v && !bankingOnlyMode);
  }
  bool get blockRiskyDownloads => _p.getBool('blockRiskyDownloads') ?? true;
  Future<void> setBlockRiskyDownloads(bool v) => _set('blockRiskyDownloads', v);
  bool get safeBrowsing => _p.getBool('safeBrowsing') ?? true;
  Future<void> setSafeBrowsing(bool v) => _set('safeBrowsing', v);
  bool get domainLockEnabled => _p.getBool('domainLockEnabled') ?? true;
  Future<void> setDomainLockEnabled(bool v) => _set('domainLockEnabled', v);
  bool get bankingOnlyMode => _p.getBool('bankingOnlyMode') ?? false;
  Future<void> setBankingOnlyMode(bool v) async {
    await _set('bankingOnlyMode', v);
    await GeckoApi.setHttpMode(allowHttpBrowsing && !useTor && !v);
  }
  bool get appLock => _p.getBool('appLock') ?? true;
  Future<void> setAppLock(bool v) => _set('appLock', v);
  bool get restoreSession => _p.getBool('restoreSession') ?? false;
  Future<void> setRestoreSession(bool v) => _set('restoreSession', v);
  bool get showLibrary => _p.getBool('showLibrary') ?? false;
  Future<void> setShowLibrary(bool v) => _set('showLibrary', v);
  bool get showRecentlyVisited => _p.getBool('showRecentlyVisited') ?? false;
  Future<void> setShowRecentlyVisited(bool v) => _set('showRecentlyVisited', v);
  String get themeMode => _p.getString('themeMode') ?? 'dark';
  Future<void> setThemeMode(String v) => _set('themeMode', v);
  int get accentColor => _p.getInt('accentColor') ?? 0;
  Future<void> setAccentColor(int v) => _set('accentColor', v);
  bool get compactMode => _p.getBool('compactMode') ?? false;
  Future<void> setCompactMode(bool v) => _set('compactMode', v);
  int get appFontScale => (_p.getInt('appFontScale') ?? 100).clamp(100, 150).toInt();
  Future<void> setAppFontScale(int v) => _set('appFontScale', v.clamp(100, 150));
  int get appTextColor => (_p.getInt('appTextColor') ?? 0).clamp(0, 3).toInt();
  Future<void> setAppTextColor(int v) => _set('appTextColor', v.clamp(0, 3));
  int get webTextScale => (_p.getInt('webTextScale') ?? 100).clamp(100, 200).toInt();
  Future<void> setWebTextScale(int v) => _set('webTextScale', v.clamp(100, 200));
  int get webTextColor => (_p.getInt('webTextColor') ?? 0).clamp(0, 4).toInt();
  Future<void> setWebTextColor(int v) => _set('webTextColor', v.clamp(0, 4));
  int get webBackgroundColor => (_p.getInt('webBackgroundColor') ?? 0).clamp(0, 4).toInt();
  Future<void> setWebBackgroundColor(int v) => _set('webBackgroundColor', v.clamp(0, 4));
  bool get webHighContrast => _p.getBool('webHighContrast') ?? false;
  Future<void> setWebHighContrast(bool v) => _set('webHighContrast', v);
  Future<void> resetAccessibility() async {
    await _p.setInt('appFontScale', 100);
    await _p.setInt('appTextColor', 0);
    await _p.setInt('webTextScale', 100);
    await _p.setInt('webTextColor', 0);
    await _p.setInt('webBackgroundColor', 0);
    await _p.setBool('webHighContrast', false);
    notifyListeners();
  }
  bool get screenshotProtection => _p.getBool('screenshotProtection') ?? true;
  Future<void> setScreenshotProtection(bool v) => _set('screenshotProtection', v);
  bool get autoLearnTrackers => _p.getBool('autoLearnTrackers') ?? true;
  Future<void> setAutoLearnTrackers(bool v) => _set('autoLearnTrackers', v);
  List<String> learnedFilterRules(String identityId) => List<String>.from(_filterConfig(identityId)['learned'] as List);
  bool get strictIntegrity => _p.getBool('strictIntegrity') ?? const String.fromEnvironment('EXPECTED_CERT_SHA256') != '';
  Future<void> setStrictIntegrity(bool v) => _set('strictIntegrity', v);
  bool get panicWipesVault => _p.getBool('panicWipesVault') ?? false;
  Future<void> setPanicWipesVault(bool v) => _set('panicWipesVault', v);
  int get maxDownloadMiB => 0; // No fixed per-file size cap; low-storage guard remains active.
  Future<void> setMaxDownloadMiB(int v) => _set('maxDownloadMiB', v);
  int get segments => _p.getInt('segments') ?? 4;
  Future<void> setSegments(int v) => _set('segments', v);
  Map<String, Object?> _filterConfig(String identityId) {
    final raw = _p.getString('filterConfig.$identityId');
    Map<String, dynamic> saved = <String, dynamic>{};
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) saved = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    final stored = saved['categories'] is Map
        ? Map<String, dynamic>.from(saved['categories'] as Map)
        : <String, dynamic>{};
    return <String, Object?>{
      'categories': <String, bool>{
        for (final key in const ['advertising', 'analytics', 'social', 'attribution', 'adult_content'])
          key: stored[key] != false,
      },
      'allow': saved['allow'] is List ? List<String>.from((saved['allow'] as List).whereType<String>()) : <String>[],
      'block': saved['block'] is List ? List<String>.from((saved['block'] as List).whereType<String>()) : <String>[],
      'learned': saved['learned'] is List ? List<String>.from((saved['learned'] as List).whereType<String>()) : <String>[],
      'customRules': saved['customRules'] is List
          ? (saved['customRules'] as List).whereType<Map<String, dynamic>>().map((e) => Map<String, Object?>.from(e)).toList()
          : (saved['learned'] is List
              ? (saved['learned'] as List).whereType<String>().map((host) => <String, Object?>{'host': host, 'enabled': true, 'source': 'probe'}).toList()
              : <Map<String, Object?>>[]),
    };
  }
  List<Map<String, Object?>> customFilterRules(String identityId) =>
      List<Map<String, Object?>>.from(_filterConfig(identityId)['customRules'] as List);
  Future<void> upsertCustomFilterRule(String identityId, String rawHost, {String? replaceHost, bool? enabled}) async {
    var host = rawHost.trim().toLowerCase();
    if (host.endsWith('.')) host = host.substring(0, host.length - 1);
    final labels = host.split('.');
    final validHost = host.length <= 253 && labels.length >= 2 && labels.every((label) =>
        label.isNotEmpty && label.length <= 63 && !label.startsWith('-') && !label.endsWith('-') &&
        RegExp('^[a-z0-9-]+$').hasMatch(label));
    if (!validHost) throw ArgumentError('Enter a valid domain name, such as example.com');
    final config = _filterConfig(identityId);
    final rules = List<Map<String, Object?>>.from(config['customRules'] as List);
    final oldHost = replaceHost ?? host;
    final index = rules.indexWhere((r) => r['host'] == oldHost);
    final previous = index >= 0 ? rules[index] : <String, Object?>{};
    final rule = <String, Object?>{
      'host': host,
      'enabled': enabled ?? previous['enabled'] != false,
      'source': previous['source'] ?? 'manual',
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    };
    if (index >= 0) {
      rules[index] = rule;
    } else if (!rules.any((r) => r['host'] == host)) {
      rules.add(rule);
    }
    final dismissed = List<String>.from(config['dismissedLearned'] as List? ?? const <String>[])
      ..remove(host)..remove(oldHost);
    config['dismissedLearned'] = dismissed;
    config['customRules'] = rules;
    await _set('filterConfig.$identityId', jsonEncode(config));
  }
  Future<void> setCustomFilterRuleEnabled(String identityId, String host, bool enabled) async {
    final config = _filterConfig(identityId);
    final rules = List<Map<String, Object?>>.from(config['customRules'] as List);
    final index = rules.indexWhere((r) => r['host'] == host);
    if (index < 0) return;
    rules[index] = <String, Object?>{...rules[index], 'enabled': enabled, 'updatedAt': DateTime.now().millisecondsSinceEpoch};
    config['customRules'] = rules;
    await _set('filterConfig.$identityId', jsonEncode(config));
  }
  Future<void> removeCustomFilterRule(String identityId, String host) async {
    final config = _filterConfig(identityId);
    final rules = List<Map<String, Object?>>.from(config['customRules'] as List)..removeWhere((r) => r['host'] == host);
    config['customRules'] = rules;
    config['learned'] = List<String>.from(config['learned'] as List)..remove(host);
    final dismissed = List<String>.from(config['dismissedLearned'] as List? ?? const <String>[]);
    if (!dismissed.contains(host)) dismissed.add(host);
    config['dismissedLearned'] = dismissed;
    await _set('filterConfig.$identityId', jsonEncode(config));
  }
  List<String> filterExceptions(String identityId, String action) =>
      List<String>.from(_filterConfig(identityId)[action] as List);
  Future<void> setFilterCategory(String identityId, String category, bool enabled) async {
    const valid = {'advertising', 'analytics', 'social', 'attribution', 'adult_content'};
    if (!valid.contains(category)) throw ArgumentError('Unknown filter category');
    final config = _filterConfig(identityId);
    final categories = Map<String, bool>.from(config['categories'] as Map);
    categories[category] = enabled;
    config['categories'] = categories;
    await _set('filterConfig.$identityId', jsonEncode(config));
  }
  Future<void> addFilterException(String identityId, String action, String rawHost) async {
    if (action != 'allow' && action != 'block') throw ArgumentError('Invalid exception action');
    final host = rawHost.trim().toLowerCase().replaceFirst(RegExp(r'\.$'), '');
    final validHost = host.length <= 253 &&
        RegExp(r'^(?=.{1,253}$)(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)(?:\.(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?))+$').hasMatch(host);
    if (!validHost) throw ArgumentError('Enter a valid domain name, such as example.com');
    final config = _filterConfig(identityId);
    final opposite = action == 'allow' ? 'block' : 'allow';
    final oppositeList = List<String>.from(config[opposite] as List)..remove(host);
    final target = List<String>.from(config[action] as List);
    if (!target.contains(host)) target.add(host);
    final learned = List<String>.from(config['learned'] as List)..remove(host);
    final customRules = List<Map<String, Object?>>.from(config['customRules'] as List)
      ..removeWhere((rule) => rule['host'] == host && rule['source'] == 'probe');
    final dismissed = List<String>.from(config['dismissedLearned'] as List? ?? const <String>[]);
    if (!dismissed.contains(host)) dismissed.add(host);
    config['learned'] = learned;
    config['customRules'] = customRules;
    config['dismissedLearned'] = dismissed;
    config[opposite] = oppositeList;
    config[action] = target;
    await _set('filterConfig.$identityId', jsonEncode(config));
  }
  Future<void> removeFilterException(String identityId, String action, String host) async {
    final config = _filterConfig(identityId);
    final values = List<String>.from(config[action] as List)..remove(host);
    final dismissed = List<String>.from(config['dismissedLearned'] as List? ?? const <String>[])..remove(host);
    config[action] = values;
    config['dismissedLearned'] = dismissed;
    await _set('filterConfig.$identityId', jsonEncode(config));
  }
}
class PrivacyStats extends ChangeNotifier {
  int blockedNavigations = 0;
  int linksCleaned = 0;
  int fingerprintAttempts = 0;
  int cookiesDeleted = 0;
  int tabsExpired = 0;
  int downloadsSecured = 0;
  int wipes = 0;
  void bump({
    int blocked = 0,
    int links = 0,
    int fingerprint = 0,
    int cookies = 0,
    int expired = 0,
    int downloads = 0,
    int wipe = 0,
  }) {
    blockedNavigations += blocked;
    linksCleaned += links;
    fingerprintAttempts += fingerprint;
    cookiesDeleted += cookies;
    tabsExpired += expired;
    downloadsSecured += downloads;
    wipes += wipe;
    notifyListeners();
  }
  void reset() {
    blockedNavigations = 0;
    linksCleaned = 0;
    fingerprintAttempts = 0;
    cookiesDeleted = 0;
    tabsExpired = 0;
    downloadsSecured = 0;
    wipes = 0;
    notifyListeners();
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/ui/browser_screen.dart)"
cat > lib/ui/browser_screen.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../security/security_shield.dart';
import '../security/threat_heuristics.dart';
import '../services/download_manager.dart';
import '../services/download_utils.dart';
import '../services/gecko_api.dart';
import '../services/identity_controller.dart';
import '../services/native_bridge.dart';
import '../services/secure_stores.dart';
import '../services/settings_store.dart';
import 'gecko_view.dart';
import 'identity_screens.dart';
import 'screens.dart';
import 'vault_screens.dart';
const String _kExpectedCert = String.fromEnvironment('EXPECTED_CERT_SHA256');
class BrowserScreen extends StatefulWidget {
  const BrowserScreen({super.key, required this.settings});
  final AppSettings settings;
  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}
class _BrowserScreenState extends State<BrowserScreen> with WidgetsBindingObserver {
  late final PrivacyStats _stats = PrivacyStats();
  late final DownloadManager _downloads = DownloadManager(settings: widget.settings, stats: _stats);
  late final IdentityController _c = IdentityController(settings: widget.settings, stats: _stats, downloads: _downloads);
  final PasswordStore _passwords = PasswordStore();
  final TextEditingController _urlCtl = TextEditingController();
  final FocusNode _urlFocus = FocusNode();
  IntegrityReport _integrity = IntegrityReport.unknown;
  bool _booted = false;
  bool _showHome = true;
  bool _exitDialogOpen = false;
  bool _returnedFromBackground = false;
  Future<List<Map<Object?, Object?>>> _homeHistory = Future.value(const <Map<Object?, Object?>>[]);
  String? _homeHistoryIdentityId;
  String _shownUrl = '';
  AppSettings get _s => widget.settings;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _c.addListener(_syncUrl);
    _s.addListener(_onSettingsChanged);
    _c.downloadOffer.addListener(_onOffer);
    _c.redirectWarning.addListener(_onRedirectWarning);
    _c.securityWarning.addListener(_onSecurityWarning);
    _c.toast.addListener(_onToast);
    unawaited(_boot());
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c.removeListener(_syncUrl);
    _s.removeListener(_onSettingsChanged);
    _c.downloadOffer.removeListener(_onOffer);
    _c.redirectWarning.removeListener(_onRedirectWarning);
    _c.securityWarning.removeListener(_onSecurityWarning);
    _c.toast.removeListener(_onToast);
    _c.dispose();
    _downloads.dispose();
    _stats.dispose();
    _urlCtl.dispose();
    _urlFocus.dispose();
    super.dispose();
  }
  Future<void> _boot() async {
    _integrity = await NativeBridge.integrity(_kExpectedCert);
    await NativeBridge.purgeStaleTemp();
    if (!_integrity.compromised || !_s.strictIntegrity) {
      await _c.start();
      await GeckoApi.setCosmetic(_c.activeId ?? '', _s.cosmeticCleanup).then((_) {}, onError: (Object _) {});
      await GeckoApi.setAccessibility('').then((_) {}, onError: (Object _) {});
    }
    final homeIdentity = _c.activeId;
    _homeHistoryIdentityId = homeIdentity;
    _homeHistory = homeIdentity == null
        ? Future.value(const <Map<Object?, Object?>>[])
        : GeckoApi.history(homeIdentity);
    if (mounted) setState(() { _booted = true; _showHome = true; });
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _returnedFromBackground = true;
      unawaited(GeckoApi.appState(foreground: false).then((_) {}, onError: (Object _) {}));
    } else if (state == AppLifecycleState.resumed) {
      if (_returnedFromBackground) {
        _returnedFromBackground = false;
        _urlFocus.unfocus();
        if (mounted) {
          setState(() => _showHome = true);
          _shownUrl = '';
          _urlCtl.clear();
        }
      }
      unawaited(() async {
        try {
          await GeckoApi.appState(foreground: true);
          await _c.refreshIdentities();
          final a = _c.active;
          if (a != null && !a.isLocked && _c.tabs.isEmpty) await _c.loadTabs();
        } catch (_) {
        }
      }());
    }
  }
  void _onSettingsChanged() {
    unawaited(GeckoApi.setAccessibility('').then((_) {}, onError: (Object _) {}));
  }
  void _syncUrl() {
    final identityId = _c.activeId;
    if (identityId != _homeHistoryIdentityId) {
      // Never leave the previous identity's recent-site Future attached to the Home screen.
      _homeHistoryIdentityId = identityId;
      _homeHistory = identityId == null
          ? Future.value(const <Map<Object?, Object?>>[])
          : GeckoApi.history(identityId);
      if (mounted) setState(() {});
    }
    final t = _c.selected;
    final u = _showHome ? '' : (t?.url ?? '');
    if (u != _shownUrl && !_urlFocus.hasFocus) {
      _shownUrl = u;
      _urlCtl.value = TextEditingValue(
        text: u,
        selection: TextSelection.collapsed(offset: u.length),
      );
    }
  }
  void _onToast() {
    final m = _c.toast.value;
    if (m == null || !mounted) return;
    _c.toast.value = null;
    _toast(m);
  }
  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 4)));
  }
  void _onSecurityWarning() {
    if (mounted) setState(() {});
  }
  bool _redirectDialogOpen = false;
  void _onRedirectWarning() {
    final warning = _c.redirectWarning.value;
    if (warning == null || !mounted || _redirectDialogOpen) return;
    _c.redirectWarning.value = null;
    _redirectDialogOpen = true;
    unawaited(_showRedirectWarning(warning).whenComplete(() => _redirectDialogOpen = false));
  }
  Future<void> _showRedirectWarning(Map<Object?, Object?> warning) async {
    final identityId = (warning['identityId'] ?? '').toString();
    final tabId = (warning['tabId'] ?? '').toString();
    final from = (warning['from'] ?? 'current site').toString();
    final to = (warning['to'] ?? 'unknown site').toString();
    final reason = (warning['reason'] ?? '').toString();
    final phishing = reason.startsWith('Potential phishing site');
    if (identityId.isEmpty || tabId.isEmpty || to.isEmpty || to == 'unknown site') return;
    final choice = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF111827),
          icon: const Icon(Icons.shield_outlined, color: Color(0xFFFBBF24), size: 34),
          title: Text(phishing ? 'Potential phishing site blocked' : 'Redirect stopped by Domain Lock',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(phishing
                ? 'GhostLeaf detected warning signs in this website address. The page was stopped before it could load.'
                : 'This page tried to move you to a different website automatically.',
                style: const TextStyle(color: Color(0xFFE5E7EB))),
            if (phishing) ...[
              const SizedBox(height: 10),
              Text(reason.replaceFirst('Potential phishing site blocked: ', ''),
                  style: const TextStyle(color: Color(0xFFFBBF24), fontSize: 12)),
            ],
            const SizedBox(height: 14),
            const Text('FROM', style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.bold)),
            SelectableText(from, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text('DESTINATION', style: TextStyle(color: Color(0xFFFBBF24), fontSize: 11, fontWeight: FontWeight.bold)),
            SelectableText(to, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text(phishing
                ? 'Proceed once allows only this exact URL one time. GhostLeaf will check later navigations again.'
                : 'Open once approves only this destination navigation. Domain Lock stays enabled for later redirects.',
                style: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 12)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Stay here', style: TextStyle(color: Color(0xFFE5E7EB)))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(phishing ? 'Proceed once' : 'Open once')),
          ],
        ),
    );
    if (choice == true && mounted && _c.activeId == identityId && _c.selectedTabId == tabId) {
      try {
        await GeckoApi.approveNavigationOnce(identityId, tabId);
        await _c.loadTabs();
      } on NativeFailure catch (e) {
        _toast(e.toString());
      }
    }
  }
  Future<void> _submit(String text) async {
    _urlFocus.unfocus();
    final url = SecurityShield.normalizeUserInput(text, engine: _s.searchEngine, searxBase: _s.searxBase);
    if (mounted) setState(() => _showHome = false);
    await _c.navigateFromHome(url);
    final id = _c.activeId;
    if (id != null) unawaited(GeckoApi.touch(id).then((_) {}, onError: (Object _) {}));
  }
  Future<void> _home() async {
    _urlFocus.unfocus();
    final id = _c.activeId;
    _homeHistoryIdentityId = id;
    _homeHistory = id == null
        ? Future.value(const <Map<Object?, Object?>>[])
        : GeckoApi.history(id);
    if (mounted) {
      setState(() => _showHome = true);
      _shownUrl = '';
      _urlCtl.clear();
    }
  }
  Future<void> _navigateFromHome(String input) async {
    final url = SecurityShield.normalizeUserInput(input, engine: _s.searchEngine, searxBase: _s.searxBase);
    if (mounted) setState(() => _showHome = false);
    await _c.navigateFromHome(url);
  }
  void _focusSearch() {
    if (mounted) setState(() => _showHome = true);
    _urlFocus.requestFocus();
    _urlCtl.selection = TextSelection(baseOffset: 0, extentOffset: _urlCtl.text.length);
  }
  Future<void> _showMoreSheet() async {
    final actions = <(String, IconData, String)>[
      ('newTab', Icons.add_box_outlined, 'New tab'),
      ('bookmark', Icons.bookmark_add_outlined, 'Bookmark this page'),
      ('saveLater', Icons.bookmark_added_outlined, 'Save to reading list'),
      ('readingList', Icons.bookmark_added_outlined, 'Open reading list'),
      ('history', Icons.history, 'History'),
      ('downloads', Icons.download_outlined, 'Downloads and vault'),
      ('passwords', Icons.key_outlined, 'Password vault'),
      ('reader', Icons.chrome_reader_mode_outlined, 'Reader mode'),
      ('translate', Icons.translate, 'Translate page'),
      ('find', Icons.search, 'Find in page'),
      ('desktop', Icons.desktop_windows_outlined, 'Toggle desktop site'),
      ('copyLink', Icons.link, 'Copy page link'),
      ('report', Icons.shield_outlined, 'Site privacy report'),
      ('security', Icons.security, 'Security centre'),
      ('privacy', Icons.privacy_tip_outlined, 'Privacy centre'),
      ('settings', Icons.settings_outlined, 'Settings'),
      ('exit', Icons.exit_to_app, 'Exit GhostLeaf'),
    ];
    final dark = Theme.of(context).brightness == Brightness.dark;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBar,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.88),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(8, 4, 8, 10),
                child: Row(children: [
                  Expanded(child: Text('More', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                  Text('All actions', style: TextStyle(fontSize: 11, color: Colors.grey)),
                ]),
              ),
              Flexible(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 5,
                  crossAxisSpacing: 7,
                  childAspectRatio: 2.85,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (final action in actions)
                      Material(
                        color: dark ? const Color(0xFF1F2937) : const Color(0xFFFFFFFF),
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            Navigator.pop(ctx);
                            unawaited(_menu(action.$1));
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            child: Row(children: [
                              Icon(action.$2, size: 18, color: action.$1 == 'exit' ? Colors.redAccent : kGreen),
                              const SizedBox(width: 7),
                              Expanded(child: Text(
                                action.$3,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                                  color: action.$1 == 'exit' ? Colors.redAccent : null),
                              )),
                            ]),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
  Future<void> _tabAction(Future<void> Function(String id, String tab) f) async {
    final id = _c.activeId;
    final t = _c.selectedTabId;
    if (id == null || t == null) return;
    try {
      await f(id, t);
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  void _onOffer() {
    final o = _c.downloadOffer.value;
    if (o == null || !mounted) return;
    _c.downloadOffer.value = null;
    unawaited(_askDownload(o));
  }
  Future<void> _askDownload(Map<Object?, Object?> o) async {
    final name = (o['name'] ?? 'download').toString();
    final mime = (o['mime'] ?? '').toString();
    final len = (o['length'] as num?)?.toInt() ?? -1;
    final url = Uri.tryParse((o['url'] ?? '').toString());
    final identity = (o['identityId'] ?? '').toString();
    final token = (o['token'] ?? '').toString();
    if (identity.isEmpty || token.isEmpty || url == null ||
        (url.scheme != 'https' && url.scheme != 'http')) {
      await _c.declineDownload(o);
      _toast('This download offer is invalid or has expired.');
      return;
    }
    final risk = RiskAnalyzer.assess(name, mime.isEmpty ? null : mime);
    if (widget.settings.blockRiskyDownloads && risk.level == RiskLevel.high) {
      await _c.declineDownload(o);
      _toast('Blocked a high-risk download. You can change this in Settings.');
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Download file?'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('${url.host}${len > 0 ? '  ·  ${_size(len)}' : ''}', style: const TextStyle(color: Colors.white60, fontSize: 12)),
          if (risk.level != RiskLevel.low) Padding(padding: const EdgeInsets.only(top: 8), child: Text('⚠ ${risk.note}', style: const TextStyle(color: Colors.orange))),
          const SizedBox(height: 8),
          const Text('The file is encrypted into the vault. Nothing is saved to shared storage.', style: TextStyle(fontSize: 11, color: Colors.white54)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, 'no'), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'download'), child: const Text('Download securely')),
        ],
      ),
    );
    if (!mounted) {
      await _c.declineDownload(o);
      return;
    }
    if (choice == 'download') {
      final started = await _c.acceptDownload(o);
      if (started) _toast('Added to downloads');
    } else {
      await _c.declineDownload(o);
    }
  }
  String _size(int b) {
    if (b >= 1 << 30) return '${(b / (1 << 30)).toStringAsFixed(1)} GB';
    if (b >= 1 << 20) return '${(b / (1 << 20)).toStringAsFixed(1)} MB';
    return '${math.max(1, b ~/ 1024)} KB';
  }
  Future<void> _reader() async {
    final id = _c.activeId;
    final t = _c.selectedTabId;
    if (id == null || t == null) return;
    try {
      final res = await GeckoApi.pageTool(id, t, 'reader');
      final list = res['blocks'];
      final blocks = <ReaderBlock>[
        if (list is List)
          for (final b in list)
            if (b is Map) ReaderBlock((b['t'] ?? 'P').toString(), (b['x'] ?? '').toString()),
      ];
      if (blocks.isEmpty) return _toast('No readable article found on this page');
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReaderScreen(title: (res['title'] ?? '').toString(), blocks: blocks)));
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _translatePage() async {
    final tab = _c.selected;
    if (tab == null || tab.url.isEmpty) return _toast('Open a webpage first');
    final page = Uri.tryParse(tab.url);
    if (page == null || !page.hasScheme || !{'http', 'https'}.contains(page.scheme)) {
      return _toast('This page cannot be translated');
    }
    const languages = <(String, String)>[
      ('Hindi', 'hi'), ('English', 'en'), ('Bengali', 'bn'), ('Tamil', 'ta'),
      ('Telugu', 'te'), ('Marathi', 'mr'), ('Gujarati', 'gu'), ('Kannada', 'kn'),
      ('Malayalam', 'ml'), ('Punjabi', 'pa'), ('Urdu', 'ur'),
      ('French', 'fr'), ('German', 'de'), ('Spanish', 'es'), ('Japanese', 'ja'),
    ];
    final target = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: kBar,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Translate page', style: TextStyle(fontWeight: FontWeight.bold))),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('The page URL will be sent to Google Translate. Choose a language.',
                  style: TextStyle(color: Colors.white60, fontSize: 12)),
            ),
            for (final language in languages)
              ListTile(
                leading: const Icon(Icons.translate),
                title: Text(language.$1),
                onTap: () => Navigator.pop(ctx, language.$2),
              ),
          ],
        ),
      ),
    );
    if (target == null || !mounted) return;
    final translated = Uri.https('translate.google.com', '/translate', {
      'sl': 'auto',
      'tl': target,
      'u': page.toString(),
    }).toString();
    await _navigateFromHome(translated);
  }
  Future<void> _findPage(String query, {bool backward = false}) async {
    final id = _c.activeId;
    final tab = _c.selected;
    if (id == null || tab == null) return _toast('Open a webpage first');
    try {
      final found = await GeckoApi.findPage(id, tab.id, query, backward: backward);
      if (query.isNotEmpty) _toast(found ? 'Match found' : 'No further match');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _findInPage() async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Find in page'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(hintText: 'Search this page'),
          onSubmitted: (value) => unawaited(_findPage(value)),
        ),
        actions: [
          TextButton(onPressed: () => unawaited(_findPage('')), child: const Text('Clear')),
          TextButton(onPressed: () => unawaited(_findPage(controller.text, backward: true)), child: const Text('Previous')),
          FilledButton(onPressed: () => unawaited(_findPage(controller.text)), child: const Text('Next')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
    controller.dispose();
  }
  Future<void> _toggleDesktopSite() async {
    final id = _c.activeId;
    final tab = _c.selected;
    if (id == null || tab == null || tab.url.isEmpty) return _toast('Open a webpage first');
    try {
      final enabled = await GeckoApi.toggleDesktopMode(id, tab.id);
      _toast(enabled ? 'Desktop site requested. Reloading page…' : 'Mobile site requested. Reloading page…');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _copyPageLink() async {
    final url = _c.selected?.url ?? '';
    if (url.isEmpty) return _toast('Open a webpage first');
    await Clipboard.setData(ClipboardData(text: url));
    _toast('Page link copied');
  }
  Future<void> _report() async {
    final id = _c.activeId;
    final tab = _c.selected;
    if (id == null || tab == null) return;
    final host = tab.host;
    if (host.isEmpty) return _toast('Open a page first');
    var hosts = <String>{};
    var cookies = 0;
    try {
      final res = await GeckoApi.pageTool(id, tab.id, 'report');
      final h = res['hosts'];
      if (h is List) hosts = {for (final x in h) x.toString()};
      cookies = (res['cookies'] as num?)?.toInt() ?? 0;
    } on NativeFailure {
    }
    final base = SecurityShield.baseDomain(host);
    final third = hosts.where((h) => h.isNotEmpty && SecurityShield.baseDomain(h) != base).toSet();
    final trackers = third.where(SecurityShield.isTrackerOrAdHost).length;
    final verdict = ThreatHeuristics.assess(host);
    var score = 100;
    score -= math.min(40, third.length * 4);
    score -= math.min(45, trackers * 15);
    score -= math.min(10, cookies);
    if (!tab.url.startsWith('https://')) score -= 50;
    if (verdict.suspicious) score -= 30;
    score = math.max(0, score);
    final report = SiteReport(
      host: host,
      score: score,
      grade: SiteReport.gradeFor(score),
      thirdParties: third.length,
      trackerHits: trackers,
      blockedByEngine: tab.blocked,
      cookies: cookies,
      notes: verdict.reasons,
    );
    if (!mounted) return;
    await showModalBottomSheet<void>(context: context, builder: (_) => SiteReportSheet(report: report));
  }
  Future<void> _bookmarkThis() async {
    final id = _c.activeId;
    final t = _c.selected;
    if (id == null || t == null || t.url.isEmpty) return;
    try {
      await GeckoApi.addBookmark(id, t.url, t.title);
      _toast('Bookmarked in ${_c.active?.name ?? 'this identity'}');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _openBookmarks() async {
    final id = _c.activeId;
    if (id == null) return;
    final url = await Navigator.of(context).push<String>(MaterialPageRoute<String>(builder: (_) => BookmarksScreen(identityId: id, title: 'Bookmarks: ${_c.active?.name ?? ''}')));
    if (url != null) {
      if (mounted) setState(() => _showHome = false);
      if (_c.selectedTabId == null) await _c.newTab(url: url); else await _c.go(url);
    }
  }
  Future<void> _saveForLater() async {
    final id = _c.activeId;
    final t = _c.selected;
    if (id == null || t == null || t.url.isEmpty) return _toast('Open a webpage first');
    try {
      await GeckoApi.saveReadingItem(id, t.url, t.title);
      _toast('Saved to Reading List');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _openReadingList() async {
    final id = _c.activeId;
    if (id == null) return;
    final url = await Navigator.of(context).push<String>(MaterialPageRoute<String>(
      builder: (_) => ReadingListScreen(identityId: id, title: 'Reading List: ${_c.active?.name ?? ''}')));
    if (url != null) {
      if (mounted) setState(() => _showHome = false);
      if (_c.selectedTabId == null) await _c.newTab(url: url); else await _c.go(url);
    }
  }
  Future<void> _openHistory() async {
    final id = _c.activeId;
    if (id == null) return;
    final url = await Navigator.of(context).push<String>(MaterialPageRoute<String>(builder: (_) => HistoryScreen(identityId: id, title: 'History: ${_c.active?.name ?? ''}')));
    if (url != null) {
      if (mounted) setState(() => _showHome = false);
      if (_c.selectedTabId == null) await _c.newTab(url: url); else await _c.go(url);
    }
  }
  Future<bool> _authForVault() async {
    if (!_c.credential && !_c.biometric) return true;
    try {
      return await GeckoApi.authenticate('Open the password vault');
    } on NativeFailure {
      return false;
    }
  }
  Future<void> _openPasswords() async {
    if (!await _authForVault()) return;
    if (!mounted) return;
    final host = _c.selected?.host ?? '';
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PasswordsScreen(store: _passwords, currentHost: host)));
    _passwords.forget();
  }
  Future<void> _openDownloads() async {
    if (!await _authForVault()) return;
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DownloadsScreen(manager: _downloads)));
  }
  Future<void> _closeOtherTabs(String keepId) async {
    final identityId = _c.activeId;
    if (identityId == null) return;
    final targets = List<TabInfo>.from(_c.tabs.where((tab) => tab.id != keepId));
    for (final tab in targets) {
      await GeckoApi.closeTab(identityId, tab.id);
    }
    await _c.loadTabs();
    if (_c.tabs.any((tab) => tab.id == keepId)) await _c.selectTab(keepId);
    if (mounted) setState(() => _showHome = false);
  }
  Future<void> _closeAllTabs() async {
    final identityId = _c.activeId;
    if (identityId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Close all tabs?'),
        content: Text('Close all ${_c.tabs.length} tabs in ${_c.active?.name ?? 'this identity'}? Other identities are not affected.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Close all')),
        ],
      ),
    );
    if (confirmed != true) return;
    for (final tab in List<TabInfo>.from(_c.tabs)) {
      await GeckoApi.closeTab(identityId, tab.id);
    }
    await _c.loadTabs();
    if (mounted) setState(() => _showHome = true);
  }
  Future<void> _showTabActions(TabInfo tab) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: kBar,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(tab.label, maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: Text(tab.host)),
          ListTile(leading: const Icon(Icons.open_in_browser), title: const Text('Switch to tab'), onTap: () => Navigator.pop(ctx, 'select')),
          ListTile(leading: Icon(tab.pinned ? Icons.push_pin : Icons.push_pin_outlined), title: Text(tab.pinned ? 'Unpin tab' : 'Pin tab'), onTap: () => Navigator.pop(ctx, 'pin')),
          ListTile(leading: const Icon(Icons.tab_unselected), title: const Text('Close other tabs'), onTap: () => Navigator.pop(ctx, 'others')),
          ListTile(leading: const Icon(Icons.close), title: const Text('Close tab'), onTap: () => Navigator.pop(ctx, 'close')),
        ]),
      ),
    );
    final id = _c.activeId;
    if (id == null || !mounted) return;
    if (choice == 'select') {
      setState(() => _showHome = false);
      await _c.selectTab(tab.id);
    } else if (choice == 'pin') {
      await GeckoApi.pinTab(id, tab.id, !tab.pinned);
      await _c.loadTabs();
    } else if (choice == 'others') {
      await _closeOtherTabs(tab.id);
    } else if (choice == 'close') {
      await _c.closeTab(tab.id);
    }
  }
  Future<void> _showTabs() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBar,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        maxChildSize: 0.96,
        builder: (ctx, scroll) => ListenableBuilder(
          listenable: _c,
          builder: (ctx, _) => ListView(controller: scroll, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Column(children: [
                Row(children: [
                  Expanded(child: Text('Tabs · ${_c.active?.name ?? ''}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      unawaited(_c.newTab());
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('New tab'),
                  ),
                ]),
                Row(children: [
                  TextButton(onPressed: _c.selectedTabId == null || _c.tabs.length < 2 ? null : () => unawaited(_closeOtherTabs(_c.selectedTabId!)), child: const Text('Close others')),
                  const Spacer(),
                  TextButton(onPressed: _c.tabs.isEmpty ? null : () {
                    Navigator.pop(ctx);
                    unawaited(_closeAllTabs());
                  }, child: const Text('Close all')),
                ]),
              ]),
            ),
            if (_c.tabs.isEmpty)
              const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No open tabs. Create a new tab to start browsing.'))),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.18,
              children: [
                for (final t in _c.tabs)
                  Card(
                    color: t.id == _c.selectedTabId ? const Color(0xFF1D3432) : kCard,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        Navigator.pop(ctx);
                        if (mounted) setState(() => _showHome = false);
                        unawaited(_c.selectTab(t.id));
                      },
                      onLongPress: () {
                        Navigator.pop(ctx);
                        unawaited(_showTabActions(t));
                      },
                      child: Stack(children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Icon(ThreatHeuristics.isBankingHost(t.host) ? Icons.account_balance : (t.pinned ? Icons.push_pin : Icons.public), color: kGreen, size: 22),
                            const Spacer(),
                            Text(t.label, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 3),
                            Text(t.host, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white54)),
                          ]),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: IconButton(
                            tooltip: 'Close tab',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => unawaited(_c.closeTab(t.id)),
                          ),
                        ),
                        if (t.loading)
                          const Positioned(left: 0, right: 0, bottom: 0, child: LinearProgressIndicator(minHeight: 2)),
                      ]),
                    ),
                  ),
              ],
            ),
          ]),
        ),
      ),
    );
  }
  Future<void> _menu(String v) async {
    switch (v) {
      case 'newTab':
        return _c.newTab();
      case 'bookmark':
        return _bookmarkThis();
      case 'bookmarks':
        return _openBookmarks();
      case 'saveLater':
        return _saveForLater();
      case 'readingList':
        return _openReadingList();
      case 'history':
        return _openHistory();
      case 'reader':
        return _reader();
      case 'translate':
        return _translatePage();
      case 'find':
        return _findInPage();
      case 'desktop':
        return _toggleDesktopSite();
      case 'copyLink':
        return _copyPageLink();
      case 'report':
        return _report();
      case 'downloads':
        return _openDownloads();
      case 'passwords':
        return _openPasswords();
      case 'security':
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SecurityCenterScreen(controller: _c, settings: _s)));
        return;
      case 'privacy':
        await Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => PrivacyScreen(stats: _stats, settings: _s, integrity: _integrity, identity: _c.active, biometric: _c.biometric || _c.credential)));
        return;
      case 'settings':
        final settingsIdentity = _c.activeId;
        if (settingsIdentity == null) return;
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SettingsScreen(settings: _s, identityId: settingsIdentity)));
        if (mounted) setState(() {});
        unawaited(GeckoApi.setCosmetic(_c.activeId ?? '', _s.cosmeticCleanup).then((_) {}, onError: (Object _) {}));
        return;
      case 'lock':
        final id = _c.activeId;
        if (id != null) await GeckoApi.lock(id);
        return;
      case 'exit':
        await _exitApp();
        return;
    }
  }
  Future<void> _quickPanic() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quick Panic'),
        content: Text(_s.panicWipesVault
          ? 'This will destroy all temporary identities, lock every permanent identity, cancel active downloads, and permanently erase the encrypted download vault.'
          : 'This will destroy all temporary identities, lock every permanent identity, and cancel active downloads. Permanent identity data and saved vault downloads will be kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm panic'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final authenticated = await GeckoApi.authenticate('Confirm Quick Panic');
      if (!authenticated || !mounted) {
        _toast('Quick Panic cancelled: device authentication was not completed.');
        return;
      }
      await _downloads.cancelAll();
      await GeckoApi.panic('quick', wipeVault: _s.panicWipesVault);
      _stats.bump(wipe: 1);
      await _c.refreshIdentities();
      final current = _c.activeId;
      if (current == null || _c.identities.every((i) => i.id != current)) {
        if (_c.identities.isNotEmpty) await _c.switchTo(_c.identities.first.id);
      } else {
        await _c.loadTabs();
      }
      _toast('Quick Panic complete. Temporary identities removed; permanent identities are locked. Unlock an identity to continue.');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    } catch (e) {
      _toast('Quick Panic failed: $e');
    }
  }
  Future<void> _exitApp() async {
    // Back can be delivered more than once while the confirmation dialog is opening.
    // Keep one exit transaction active so duplicate dialogs cannot race each other.
    if (_exitDialogOpen || !mounted) return;
    _exitDialogOpen = true;
    try {
      final leave = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Exit GhostLeaf?'),
          content: const Text('Open tabs will be saved according to their identity settings.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Exit')),
          ],
        ),
      );
      if (leave != true || !mounted) return;
      _urlFocus.unfocus();
      setState(() {
        _showHome = true;
        _shownUrl = '';
        _urlCtl.clear();
      });
      try {
        await GeckoApi.appState(foreground: false);
      } catch (e) {
        if (mounted) _toast('Could not save tabs before exit: $e');
        return;
      }
      if (mounted) SystemNavigator.pop();
    } finally {
      _exitDialogOpen = false;
    }
  }
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = const [
      Color(0xFF10B981), Color(0xFF3B82F6), Color(0xFF8B5CF6),
      Color(0xFFEC4899), Color(0xFFF59E0B), Color(0xFF34D399),
      Color(0xFFFB7185), Color(0xFF6366F1), Color(0xFF14B8A6),
    ][_s.accentColor.clamp(0, 8).toInt()];
    kBar = dark ? const Color(0xFF111827) : const Color(0xFFE8EDF2);
    kCard = dark ? const Color(0xFF1F2937) : const Color(0xFFFFFFFF);
    kGreen = accent;
    if (!_booted) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_integrity.compromised && _s.strictIntegrity) {
      return IntegrityBlockedScreen(report: _integrity, onExit: () => SystemNavigator.pop());
    }
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        if (_c.fatal != null) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.orange),
                  const SizedBox(height: 12),
                  const Text('The browser engine could not start', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(_c.fatal!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: () {
                    _c.fatal = null;
                    unawaited(_c.start());
                  }, child: const Text('Try again')),
                ]),
              ),
            ),
          );
        }
        final a = _c.active;
        final t = _c.selected;
        final verdict = t == null ? ThreatVerdict.clean : ThreatHeuristics.assess(t.host);
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (_c.fullScreen && a != null && t != null) {
              unawaited(GeckoApi.exitFullScreen(a.id, t.id));
              return;
            }
            final homeUrl = SecurityShield.homeFor(_s.searchEngine, searxBase: _s.searxBase);
            // The Home screen is a browser UI state, not a navigation entry in Gecko history.
            // Pressing Back from Home must exit even when the selected tab still holds a prior page.
            if (_showHome || (t != null && t.url == homeUrl)) {
              unawaited(_exitApp());
            } else if (t != null && t.canBack) {
              unawaited(_tabAction(GeckoApi.back));
            } else if (_c.tabs.length > 1 && t != null) {
              unawaited(_c.closeTab(t.id));
            } else {
              unawaited(_exitApp());
            }
          },
          child: Scaffold(
            resizeToAvoidBottomInset: true,
            body: SafeArea(
              top: !_c.fullScreen,
              bottom: !_c.fullScreen,
              child: Column(children: [
                if (!_c.fullScreen) _topBar(a, t),
                if (!_c.fullScreen && _c.securityWarning.value != null)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFF7F1D1D),
                    padding: const EdgeInsets.fromLTRB(12, 9, 4, 9),
                    child: Row(children: [
                      const Icon(Icons.shield_outlined, color: Color(0xFFFCA5A5), size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_c.securityWarning.value!, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))),
                      IconButton(tooltip: 'Dismiss warning', visualDensity: VisualDensity.compact, onPressed: () => _c.securityWarning.value = null, icon: const Icon(Icons.close, color: Colors.white70, size: 18)),
                    ]),
                  ),
                if (!_c.fullScreen && _s.bankingOnlyMode)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFF064E3B),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    child: const Row(children: [
                      Icon(Icons.account_balance, color: Color(0xFF6EE7B7), size: 17),
                      SizedBox(width: 8),
                      Expanded(child: Text('BANKING-ONLY MODE ACTIVE · Only approved financial sites can open', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700))),
                    ]),
                  ),
                if (!_c.fullScreen && t != null && t.loading) LinearProgressIndicator(value: t.progress > 0 ? t.progress / 100 : null, minHeight: 2, color: kGreen),
                if (!_c.fullScreen && verdict.suspicious)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFF451A03),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFFBBF24), size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text('POSSIBLE LOOK-ALIKE SITE\n${verdict.reasons.join('; ')}',
                          style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600))),
                    ]),
                  ),
                Expanded(child: _body(a, t)),
                if (!_c.fullScreen) _bottomBar(a, t),
              ]),
            ),
          ),
        );
      },
    );
  }
  Widget _body(IdentityInfo? a, TabInfo? t) {
    if (a == null) return const Center(child: CircularProgressIndicator());
    if (a.isLocked) return IdentityLockedView(key: ValueKey<String>('lock-${a.id}'), controller: _c, identity: a);
    if (_showHome) return _homeDashboard(a, t);
    if (t == null) return const Center(child: CircularProgressIndicator());
    return GeckoSurface(identityId: a.id, tabId: t.id);
  }
  Widget _homeDashboard(IdentityInfo identity, TabInfo? tab) {
    final secure = tab?.secure ?? false;
    final compact = _s.compactMode;
    final gap = compact ? 12.0 : 20.0;
    return ListView(
      padding: EdgeInsets.fromLTRB(compact ? 14 : 20, compact ? 16 : 28, compact ? 14 : 20, 24),
      children: [
        SizedBox(height: compact ? 2 : 10),
        const Center(child: Icon(Icons.eco, size: 42, color: Color(0xFF5EEAD4))),
        const SizedBox(height: 8),
        const Center(child: Text('GhostLeaf', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: 0.4))),
        const Center(child: Text('Private browsing, on your terms', style: TextStyle(color: Colors.white60, fontSize: 12))),
        SizedBox(height: gap),
        Card(color: kCard, child: ListTile(
          leading: Icon(Icons.shield_outlined, color: secure ? kGreen : Colors.white54, size: 28),
          title: Text(secure ? 'Secure connection' : 'Security overview'),
          subtitle: Text('${tab?.blocked ?? 0} trackers blocked · ${identity.name} identity'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => unawaited(_menu('security')),
        )),
        SizedBox(height: gap),
        const Text('Quick access', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final site in const <(String, String, IconData)>[
            ('DuckDuckGo', 'https://duckduckgo.com', Icons.search),
            ('YouTube', 'https://www.youtube.com', Icons.play_circle_outline),
            ('Wikipedia', 'https://www.wikipedia.org', Icons.menu_book_outlined),
            ('GitHub', 'https://github.com', Icons.code),
          ])
            ActionChip(avatar: Icon(site.$3, size: 18), label: Text(site.$1), onPressed: () => unawaited(_navigateFromHome(site.$2))),
        ]),
        if (_s.showLibrary) ...[
          SizedBox(height: gap),
          const Text('Your library', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Card(color: kCard, child: Column(children: [
            ListTile(leading: const Icon(Icons.bookmarks_outlined), title: const Text('Bookmarks'), trailing: const Icon(Icons.chevron_right), onTap: _openBookmarks),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.bookmark_added_outlined), title: const Text('Reading List'), trailing: const Icon(Icons.chevron_right), onTap: _openReadingList),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.download_outlined), title: const Text('Downloads'), trailing: const Icon(Icons.chevron_right), onTap: _openDownloads),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.history), title: const Text('History'), trailing: const Icon(Icons.chevron_right), onTap: _openHistory),
          ])),
        ],
        if (_s.showRecentlyVisited) ...[
          SizedBox(height: gap),
          Row(children: [
            const Expanded(child: Text('Recently visited', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
            TextButton(onPressed: _openHistory, child: const Text('See all')),
          ]),
          FutureBuilder<List<Map<Object?, Object?>>>(future: _homeHistory, builder: (context, snapshot) {
            final rows = snapshot.data ?? const <Map<Object?, Object?>>[];
            if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
            if (rows.isEmpty) return const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Text('Your recent sites will appear here when history is enabled.', style: TextStyle(color: Colors.white54)));
            return Card(color: kCard, child: Column(children: [
              for (final row in rows.take(5))
                ListTile(dense: true, leading: const Icon(Icons.public, size: 19),
                  title: Text((row['title'] ?? row['url'] ?? 'Website').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text((row['url'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => unawaited(_navigateFromHome((row['url'] ?? '').toString()))),
            ]));
          }),
        ],
      ],
    );
  }
  Widget _topBar(IdentityInfo? a, TabInfo? t) {
    return Container(
      color: kBar,
      padding: const EdgeInsets.fromLTRB(6, 4, 2, 4),
      child: Row(children: [
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => showIdentitySwitcher(context, _c),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: a == null ? const Icon(Icons.person) : IdentityAvatar(identity: a, size: 34),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: TextField(
            controller: _urlCtl,
            focusNode: _urlFocus,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.go,
            style: const TextStyle(fontSize: 14),
            onSubmitted: _submit,
            onTap: () => _urlCtl.selection = TextSelection(baseOffset: 0, extentOffset: _urlCtl.text.length),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: kCard,
              hintText: 'Search or enter address',
              prefixIcon: Icon(t != null && t.secure ? Icons.lock : Icons.lock_open, size: 16, color: t != null && t.secure ? kGreen : Colors.white38),
              prefixIconConstraints: const BoxConstraints(minWidth: 32),
              suffixIcon: t == null || _showHome ? null : IconButton(tooltip: t.loading ? 'Stop loading' : 'Refresh', visualDensity: VisualDensity.compact, icon: Icon(t.loading ? Icons.close : Icons.refresh, size: 19), onPressed: a == null || a.isLocked ? null : () => _tabAction(t.loading ? GeckoApi.stop : GeckoApi.reload)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            ),
          ),
        ),
        if (t != null && t.blocked > 0)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Tooltip(message: '${t.blocked} trackers blocked', child: Chip(avatar: Icon(Icons.shield, size: 14, color: kGreen), label: Text('${t.blocked}', style: const TextStyle(fontSize: 11)), visualDensity: VisualDensity.compact, padding: EdgeInsets.zero)),
          ),
        IconButton(icon: const Icon(Icons.exit_to_app, size: 21), tooltip: 'Exit GhostLeaf', onPressed: _exitApp),
        IconButton(icon: const Icon(Icons.local_fire_department, color: Color(0xFFEF4444), size: 22), tooltip: 'Quick panic', onPressed: _quickPanic),
      ]),
    );
  }
  Widget _bottomBar(IdentityInfo? a, TabInfo? t) {
    final locked = a == null || a.isLocked;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: kBar,
        border: Border(top: BorderSide(color: dark ? Colors.white10 : const Color(0xFFD5DCE5))),
      ),
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        _navItem(Icons.home_outlined, 'Home', _showHome, _home),
        _navItem(Icons.bookmarks_outlined, 'Bookmarks', false, _openBookmarks, disabled: locked),
        _navItem(Icons.search, 'Search', false, _focusSearch, disabled: locked),
        _navItem(Icons.tab, 'Tabs ${_c.tabs.length}', false, _showTabs, disabled: locked),
        _navItem(Icons.more_horiz, 'More', false, _showMoreSheet),
      ]),
    );
  }
  Widget _navItem(IconData icon, String label, bool selected, VoidCallback action, {bool disabled = false}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final inactive = dark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final disabledColor = dark ? const Color(0xFF64748B) : const Color(0xFF94A3B8);
    return Expanded(
      child: InkWell(
        onTap: disabled ? null : action,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 21, color: disabled ? disabledColor : selected ? kGreen : inactive),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 10, fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: disabled ? disabledColor : selected ? kGreen : inactive)),
          ]),
        ),
      ),
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/ui/gecko_view.dart)"
cat > lib/ui/gecko_view.dart <<'GHOSTLEAF_EOF'
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
class GeckoSurface extends StatelessWidget {
  const GeckoSurface({super.key, required this.identityId, required this.tabId});
  final String identityId;
  final String tabId;
  static const String viewType = 'ghostleaf/gecko';
  @override
  Widget build(BuildContext context) {
    return PlatformViewLink(
      key: ValueKey<String>('$identityId/$tabId'),
      viewType: viewType,
      surfaceFactory: (BuildContext context, PlatformViewController controller) {
        return AndroidViewSurface(
          controller: controller as AndroidViewController,
          gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
            Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
          },
          hitTestBehavior: PlatformViewHitTestBehavior.opaque,
        );
      },
      onCreatePlatformView: (PlatformViewCreationParams params) {
        return PlatformViewsService.initExpensiveAndroidView(
          id: params.id,
          viewType: viewType,
          layoutDirection: TextDirection.ltr,
          creationParams: <String, Object?>{'identityId': identityId, 'tabId': tabId},
          creationParamsCodec: const StandardMessageCodec(),
          onFocus: () => params.onFocusChanged(true),
        )
          ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
          ..create();
      },
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/ui/identity_screens.dart)"
cat > lib/ui/identity_screens.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'package:flutter/material.dart';
import '../services/gecko_api.dart';
import '../services/identity_controller.dart';
import '../services/settings_store.dart';
import 'screens.dart';
const Map<String, IconData> kIdentityIcons = {
  'person': Icons.person,
  'work': Icons.work,
  'shopping': Icons.shopping_bag,
  'bank': Icons.account_balance,
  'game': Icons.sports_esports,
  'school': Icons.school,
  'shield': Icons.shield,
  'bolt': Icons.bolt,
};
const List<int> kIdentityColors = [0x10B981, 0x3B82F6, 0xF59E0B, 0xEF4444, 0x8B5CF6, 0xEC4899, 0x14B8A6, 0x64748B];
const Map<String, String> kClosePolicies = {
  'manual': 'Only when I delete it',
  'lastTab': 'When its last tab closes',
  'appExit': 'When the app exits',
  'inactivity': 'After a period of inactivity',
  'oneTime': 'One-time: when I leave it',
};
IconData iconFor(IdentityInfo i) => i.temporary ? Icons.timer_outlined : (kIdentityIcons[i.icon] ?? Icons.person);
class IdentityAvatar extends StatelessWidget {
  const IdentityAvatar({super.key, required this.identity, this.size = 36});
  final IdentityInfo identity;
  final double size;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: identity.tint.withValues(alpha: 0.25), shape: BoxShape.circle, border: Border.all(color: identity.tint, width: 2)),
      child: Icon(iconFor(identity), size: size * 0.55, color: identity.tint),
    );
  }
}
String _plain(Object e) => e is NativeFailure ? e.toString() : 'Something went wrong';
void _say(BuildContext context, String m) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
}
Future<void> showIdentitySwitcher(BuildContext context, IdentityController c) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kBar,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => ListenableBuilder(
        listenable: c,
        builder: (ctx, _) => ListView(controller: scroll, children: [
          const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text('Identities', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Each identity is a separate browser: its own cookies, storage, history, tabs and permissions.',
                style: TextStyle(fontSize: 12, color: Colors.white60)),
          ),
          for (final i in c.identities)
            ListTile(
              leading: IdentityAvatar(identity: i),
              title: Row(children: [
                Flexible(child: Text(i.name, overflow: TextOverflow.ellipsis)),
                if (i.temporary) const Padding(padding: EdgeInsets.only(left: 6), child: Chip(label: Text('temporary', style: TextStyle(fontSize: 10)), visualDensity: VisualDensity.compact)),
                if (i.hasLock) Padding(padding: const EdgeInsets.only(left: 6), child: Icon(i.isLocked ? Icons.lock : Icons.lock_open, size: 16, color: Colors.white54)),
              ]),
              subtitle: Text('${i.tabCount} tab${i.tabCount == 1 ? '' : 's'}${i.id == c.activeId ? ' · current' : ''}', style: const TextStyle(fontSize: 12)),
              selected: i.id == c.activeId,
              onTap: () async {
                Navigator.pop(ctx);
                await _switch(context, c, i);
              },
              trailing: PopupMenuButton<String>(
                onSelected: (v) => _menu(context, c, i, v),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  const PopupMenuItem(value: 'lock', child: Text('Lock settings')),
                  if (i.hasLock && !i.isLocked) const PopupMenuItem(value: 'lockNow', child: Text('Lock now')),
                  const PopupMenuItem(value: 'perms', child: Text('Site permissions')),
                  const PopupMenuItem(value: 'clear', child: Text('Clear its data')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          const Divider(),
          ListTile(leading: Icon(Icons.add_circle_outline, color: kGreen), title: const Text('New permanent identity'), onTap: () {
            Navigator.pop(ctx);
            unawaited(showIdentityEditor(context, c, temporary: false));
          }),
          ListTile(leading: Icon(Icons.timer_outlined, color: kGreen), title: const Text('New temporary identity'), subtitle: const Text('Kept in memory only, destroyed by its policy'), onTap: () {
            Navigator.pop(ctx);
            unawaited(showIdentityEditor(context, c, temporary: true));
          }),
          const SizedBox(height: 24),
        ]),
      ),
    ),
  );
}
Future<void> _switch(BuildContext context, IdentityController c, IdentityInfo i) async {
  try {
    await c.switchTo(i.id);
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
  }
}
Future<void> _menu(BuildContext context, IdentityController c, IdentityInfo i, String v) async {
  try {
    switch (v) {
      case 'edit':
        await showIdentityEditor(context, c, edit: i);
        break;
      case 'lock':
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LockSettingsScreen(controller: c, identity: i)));
        break;
      case 'lockNow':
        await GeckoApi.lock(i.id);
        break;
      case 'perms':
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PermissionsScreen(identity: i)));
        break;
      case 'clear':
        await _confirmData(context, c, i);
        break;
      case 'delete':
        await _confirmDelete(context, c, i);
        break;
    }
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
  }
}
Future<String?> _typeToConfirm(BuildContext context, String title, String body, String phrase) {
  final ctl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(body),
        const SizedBox(height: 12),
        Text('Type "$phrase" to confirm.', style: const TextStyle(fontSize: 12, color: Colors.white60)),
        TextField(controller: ctl, autofocus: true),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text), child: const Text('Confirm')),
      ],
    ),
  );
}
Future<void> _confirmDelete(BuildContext context, IdentityController c, IdentityInfo i) async {
  String? typed;
  if (!i.temporary) {
    typed = await _typeToConfirm(context, 'Delete "${i.name}"?',
        'Its cookies, logins, tabs, history, bookmarks and permissions are destroyed. This cannot be undone.', i.name);
    if (typed == null) return;
  }
  try {
    await c.remove(i.id, confirm: typed);
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
  }
}
Future<void> _confirmData(BuildContext context, IdentityController c, IdentityInfo i) async {
  String? typed;
  if (!i.temporary) {
    typed = await _typeToConfirm(context, 'Clear data of "${i.name}"?', 'Closes its tabs and erases its cookies, storage, cache and history. The identity, its lock and its bookmarks stay.', i.name);
    if (typed == null) return;
  }
  Map<Object?, Object?> result = const <Object?, Object?>{};
  try {
    result = await GeckoApi.clearData(i.id, confirm: typed);
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
    return;
  } finally {
    if (i.id == c.activeId) {
      try { await c.loadTabs(); } catch (_) {}
    }
  }
  if (context.mounted) {
    final storage = result['geckoStorage'];
    _say(context, storage == 'clear_requested'
        ? 'History and tabs cleared. GeckoView storage cleanup was requested; completion cannot be confirmed.'
        : 'History and tabs cleared.');
  }
}
Future<void> showIdentityEditor(BuildContext context, IdentityController c, {IdentityInfo? edit, bool temporary = false}) async {
  final isTemp = edit?.temporary ?? temporary;
  final name = TextEditingController(text: edit?.name ?? '');
  var color = edit?.color ?? kIdentityColors[c.identities.length % kIdentityColors.length];
  var icon = edit?.icon ?? 'person';
  var policy = edit?.closePolicy ?? (isTemp ? 'appExit' : 'manual');
  var ttl = (edit?.ttlMinutes ?? 0) > 0 ? edit!.ttlMinutes : 30;
  var keepHistory = edit?.keepHistory ?? true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text(edit == null ? (isTemp ? 'New temporary identity' : 'New identity') : 'Edit identity'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: name, maxLength: 40, decoration: const InputDecoration(labelText: 'Name'), autofocus: edit == null),
            Wrap(spacing: 8, children: [
              for (final k in kIdentityColors)
                GestureDetector(
                  onTap: () => set(() => color = k),
                  child: CircleAvatar(radius: 14, backgroundColor: Color(0xFF000000 | k), child: color == k ? const Icon(Icons.check, size: 16, color: Colors.white) : null),
                ),
            ]),
            const SizedBox(height: 12),
            if (!isTemp)
              Wrap(spacing: 6, children: [
                for (final e in kIdentityIcons.entries)
                  ChoiceChip(label: Icon(e.value, size: 18), selected: icon == e.key, onSelected: (_) => set(() => icon = e.key)),
              ]),
            if (isTemp) ...[
              const Text('Destroy this identity', style: TextStyle(fontSize: 12, color: Colors.white60)),
              DropdownButton<String>(
                isExpanded: true,
                value: policy,
                items: [for (final e in kClosePolicies.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                onChanged: (v) => set(() => policy = v ?? policy),
              ),
              if (policy == 'inactivity')
                DropdownButton<int>(
                  isExpanded: true,
                  value: const [5, 15, 30, 60, 240].contains(ttl) ? ttl : 30,
                  items: [for (final m in const [5, 15, 30, 60, 240]) DropdownMenuItem(value: m, child: Text('After $m min idle'))],
                  onChanged: (v) => set(() => ttl = v ?? ttl),
                ),
              const Text('Temporary identities live in memory only: nothing about them is written to disk.', style: TextStyle(fontSize: 11, color: Colors.white54)),
            ] else
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Keep history'), value: keepHistory, onChanged: (v) => set(() => keepHistory = v)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(edit == null ? 'Create' : 'Save')),
        ],
      ),
    ),
  );
  if (ok != true) return;
  try {
    if (edit == null) {
      final i = await c.create(name: name.text, temporary: isTemp, color: color, closePolicy: policy, ttl: ttl);
      if (i != null) await c.switchTo(i.id);
    } else {
      await GeckoApi.updateIdentity(edit.id, name: name.text, color: color, icon: icon, keepHistory: keepHistory, closePolicy: isTemp ? policy : null, ttlMinutes: isTemp ? ttl : null);
      await c.refreshIdentities();
    }
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
  }
}
class LockSettingsScreen extends StatefulWidget {
  const LockSettingsScreen({super.key, required this.controller, required this.identity});
  final IdentityController controller;
  final IdentityInfo identity;
  @override
  State<LockSettingsScreen> createState() => _LockSettingsScreenState();
}
class _LockSettingsScreenState extends State<LockSettingsScreen> {
  late String _method = widget.identity.lockMethod;
  late bool _auto = widget.identity.autoLock;
  late int _secs = widget.identity.lockSeconds;
  late bool _reauth = widget.identity.reauthOnSwitch;
  final TextEditingController _pin = TextEditingController();
  bool _busy = false;
  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }
  Future<void> _save() async {
    if (_method == 'pin' && _pin.text.isEmpty && widget.identity.lockMethod != 'pin') {
      _say(context, 'Choose a PIN of at least 6 digits');
      return;
    }
    if (_method == 'pin' && _pin.text.isNotEmpty && _pin.text.length < 6) {
      _say(context, 'The PIN needs at least 6 characters');
      return;
    }
    setState(() => _busy = true);
    try {
      await GeckoApi.setLock(widget.identity.id,
          method: _method, pin: _pin.text.isEmpty ? null : _pin.text, autoLock: _auto, lockSeconds: _secs, reauth: _reauth);
      await widget.controller.refreshIdentities();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _say(context, _plain(e));
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text('Lock: ${widget.identity.name}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('This lock protects only this identity. Opening it, or its saved logins and history, needs the method below.',
            style: TextStyle(color: Colors.white70)),
        RadioGroup<String>(
          groupValue: _method,
          onChanged: (v) => setState(() => _method = v ?? _method),
          child: Column(children: [
            const RadioListTile<String>(title: Text('No lock'), value: 'none'),
            if (c.biometric || _method == 'biometric')
              const RadioListTile<String>(title: Text('Fingerprint / face'), subtitle: Text('Biometric only'), value: 'biometric'),
            if (c.credential || _method == 'device')
              const RadioListTile<String>(title: Text('Device screen lock'), subtitle: Text('Biometric, PIN, pattern or password of the phone'), value: 'device'),
            const RadioListTile<String>(title: Text('Separate PIN'), subtitle: Text('Its own PIN, with lockout after wrong tries'), value: 'pin'),
          ]),
        ),
        if (_method == 'pin')
          TextField(controller: _pin, obscureText: true, keyboardType: TextInputType.visiblePassword, decoration: InputDecoration(labelText: widget.identity.lockMethod == 'pin' ? 'New PIN (leave empty to keep)' : 'PIN (6+ characters)')),
        if (_method != 'none') ...[
          SwitchListTile(title: const Text('Auto-lock'), value: _auto, onChanged: (v) => setState(() => _auto = v)),
          if (_auto)
            ListTile(
              title: const Text('Lock after'),
              trailing: DropdownButton<int>(
                value: const [0, 30, 60, 300, 900].contains(_secs) ? _secs : 300,
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Leaving the app')),
                  DropdownMenuItem(value: 30, child: Text('30 seconds')),
                  DropdownMenuItem(value: 60, child: Text('1 minute')),
                  DropdownMenuItem(value: 300, child: Text('5 minutes')),
                  DropdownMenuItem(value: 900, child: Text('15 minutes')),
                ],
                onChanged: (v) => setState(() => _secs = v ?? _secs),
              ),
            ),
          SwitchListTile(title: const Text('Ask again when switching to it'), value: _reauth, onChanged: (v) => setState(() => _reauth = v)),
        ],
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _save, child: const Text('Save')),
      ]),
    );
  }
}
class IdentityLockedView extends StatefulWidget {
  const IdentityLockedView({super.key, required this.controller, required this.identity});
  final IdentityController controller;
  final IdentityInfo identity;
  @override
  State<IdentityLockedView> createState() => _IdentityLockedViewState();
}
class _IdentityLockedViewState extends State<IdentityLockedView> {
  final TextEditingController _pin = TextEditingController();
  String? _error;
  bool _busy = false;
  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }
  Future<void> _unlock() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.controller.unlock(widget.identity.id, pin: widget.identity.lockMethod == 'pin' ? _pin.text : null);
      _pin.clear();
    } on NativeFailure catch (e) {
      await widget.controller.refreshIdentities();
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    final i = widget.identity;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IdentityAvatar(identity: i, size: 64),
          const SizedBox(height: 12),
          Text('${i.name} is locked', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          if (i.lockMethod == 'pin')
            SizedBox(
              width: 240,
              child: TextField(controller: _pin, obscureText: true, textAlign: TextAlign.center, keyboardType: TextInputType.visiblePassword, onSubmitted: (_) => _unlock(), decoration: const InputDecoration(hintText: 'PIN')),
            ),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: Colors.orange))),
          const SizedBox(height: 16),
          FilledButton.icon(onPressed: _busy ? null : _unlock, icon: Icon(i.lockMethod == 'pin' ? Icons.lock_open : Icons.fingerprint), label: const Text('Unlock')),
          TextButton(onPressed: () => showIdentitySwitcher(context, widget.controller), child: const Text('Use another identity')),
        ]),
      ),
    );
  }
}
class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key, required this.identity});
  final IdentityInfo identity;
  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}
class _PermissionsScreenState extends State<PermissionsScreen> {
  List<Map<Object?, Object?>> _rows = const [];
  bool _loading = true;
  final Set<String> _busyRows = <String>{};
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await GeckoApi.permissions(widget.identity.id);
      if (mounted) setState(() => _rows = r);
    } catch (e) {
      if (mounted) _say(context, _plain(e));
    }
    if (mounted) setState(() => _loading = false);
  }
  Future<void> _changeDecision(Map<Object?, Object?> row, String choice) async {
    final origin = (row['origin'] ?? '').toString();
    final perm = (row['perm'] ?? '').toString();
    final key = (row['key'] ?? '').toString();
    final rowId = '$key|$perm';
    if (origin.isEmpty || perm.isEmpty || key.isEmpty || _busyRows.contains(rowId)) return;
    setState(() => _busyRows.add(rowId));
    try {
      if (choice == 'reset') {
        await GeckoApi.removePermission(widget.identity.id, key, perm);
      } else {
        await GeckoApi.setPermission(widget.identity.id, origin, perm, choice == 'allow');
      }
      await _load();
    } catch (e) {
      if (mounted) _say(context, _plain(e));
    } finally {
      if (mounted) setState(() => _busyRows.remove(rowId));
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text('Permissions: ${widget.identity.name}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Text(
                  'Decisions apply only to this identity. Sites are denied by default. Android runtime permissions remain denied by platform policy; a site-level allow cannot override that restriction.',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
              ),
              Expanded(
                child: _rows.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No saved site decisions. All supported site permissions are currently denied by default.',
                              textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
                        ),
                      )
                    : ListView(children: [
                        for (final r in _rows)
                          Builder(builder: (context) {
                            final origin = (r['origin'] ?? '').toString();
                            final perm = (r['perm'] ?? '').toString();
                            final key = (r['key'] ?? '').toString();
                            final rowId = '$key|$perm';
                            final busy = _busyRows.contains(rowId);
                            return ListTile(
                              title: Text(Uri.tryParse(origin)?.host ?? origin),
                              subtitle: Text('$perm: ${r['value'] == 1 ? 'allowed' : 'blocked'}'),
                              trailing: PopupMenuButton<String>(
                                enabled: !busy,
                                tooltip: 'Change site permission',
                                onSelected: (choice) => unawaited(_changeDecision(r, choice)),
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'allow', child: Text('Allow for this identity')),
                                  PopupMenuItem(value: 'block', child: Text('Block for this identity')),
                                  PopupMenuItem(value: 'reset', child: Text('Reset to deny by default')),
                                ],
                              ),
                            );
                          }),
                      ]),
              ),
            ]),
    );
  }
}
class SecurityCenterScreen extends StatefulWidget {
  const SecurityCenterScreen({super.key, required this.controller, required this.settings});
  final IdentityController controller;
  final AppSettings settings;
  @override
  State<SecurityCenterScreen> createState() => _SecurityCenterScreenState();
}
class _SecurityCenterScreenState extends State<SecurityCenterScreen> {
  List<Map<Object?, Object?>> _events = const [];
  List<Map<Object?, Object?>>? _tests;
  bool _testing = false;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await GeckoApi.securityEvents();
      if (mounted) setState(() => _events = r);
    } catch (_) {
    }
  }
  Future<void> _runTests() async {
    setState(() => _testing = true);
    try {
      final r = await GeckoApi.selfTest();
      if (mounted) setState(() => _tests = r);
    } catch (e) {
      if (mounted) _say(context, _plain(e));
    }
    if (mounted) {
      setState(() => _testing = false);
      unawaited(widget.controller.refreshIdentities());
      unawaited(_load());
    }
  }
  Future<void> _quickPanic() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quick Panic'),
        content: Text(widget.settings.panicWipesVault
            ? 'Destroys all temporary identities, locks every permanent identity, cancels active downloads, and permanently erases the encrypted download vault.'
            : 'Destroys all temporary identities, locks every permanent identity, and cancels active downloads. Permanent identity data and saved vault downloads are kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm panic'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final authenticated = await GeckoApi.authenticate('Confirm Quick Panic');
      if (!authenticated || !mounted) {
        _say(context, 'Quick Panic cancelled: device authentication was not completed.');
        return;
      }
      await widget.controller.downloads.cancelAll();
      await GeckoApi.panic('quick', wipeVault: widget.settings.panicWipesVault);
      await widget.controller.refreshIdentities();
      await widget.controller.loadTabs();
      unawaited(_load());
      if (mounted) _say(context, 'Quick Panic complete. Temporary identities removed; permanent identities are locked.');
    } catch (e) {
      if (mounted) _say(context, _plain(e));
    }
  }
  Future<void> _wipeAll() async {
    final typed = await _typeToConfirm(context, 'Erase everything?', widget.settings.panicWipesVault
        ? 'Deletes every identity and irreversibly destroys the encrypted download vault. This cannot be undone.'
        : 'Deletes every identity, including permanent ones, with all their logins, tabs, bookmarks and history. This cannot be undone.', 'WIPE EVERYTHING');
    if (typed == null) return;
    try {
      await widget.controller.downloads.cancelAll();
      await GeckoApi.panic('everything', confirm: typed, wipeVault: widget.settings.panicWipesVault);
      await widget.controller.start();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) _say(context, _plain(e));
    }
  }
  @override
  Widget build(BuildContext context) {
    String when(Object? ts) {
      final d = DateTime.fromMillisecondsSinceEpoch((ts as num?)?.toInt() ?? 0);
      String two(int n) => n.toString().padLeft(2, '0');
      return '${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
    }
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: const Text('Security centre')),
      body: ListView(children: [
        ListTile(leading: const Icon(Icons.bolt, color: Colors.orange), title: const Text('Quick panic'), subtitle: const Text('Temporary identities removed; storage cleanup is queued for retry. Permanent data is kept.'), onTap: _quickPanic),
        ListTile(leading: const Icon(Icons.delete_forever, color: Colors.redAccent), title: const Text('Erase everything'), subtitle: const Text('Requires typing a confirmation phrase'), onTap: _wipeAll),
        const Divider(),
        ListTile(
          leading: Icon(Icons.verified_user, color: kGreen),
          title: const Text('Run isolation tests'),
          subtitle: const Text('Creates throwaway identities and checks that they cannot reach each other'),
          trailing: _testing ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : null,
          onTap: _testing ? null : _runTests,
        ),
        if (_tests != null)
          for (final t in _tests!)
            ListTile(
              dense: true,
              leading: Icon(t['pass'] == true ? Icons.check_circle : Icons.error, color: t['pass'] == true ? kGreen : Colors.redAccent, size: 20),
              title: Text((t['name'] ?? '').toString()),
              subtitle: (t['detail'] ?? '').toString().isEmpty ? null : Text((t['detail'] ?? '').toString()),
            ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(children: [
            Expanded(child: Text('SECURITY LOG', style: TextStyle(fontSize: 12, color: kGreen, letterSpacing: 1))),
            TextButton(
              onPressed: () async {
                try {
                  await GeckoApi.clearSecurityEvents();
                } catch (_) {}
                await _load();
              },
              child: const Text('Clear'),
            ),
          ]),
        ),
        if (_events.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('Nothing recorded.', style: TextStyle(color: Colors.white54))),
        for (final e in _events)
          ListTile(
            dense: true,
            title: Text((e['kind'] ?? '').toString().replaceAll('_', ' ')),
            subtitle: Text([
              widget.controller.identities.where((i) => i.id == e['identity']).map((i) => i.name).join(),
              (e['detail'] ?? '').toString(),
            ].where((s) => s.isNotEmpty).join(' · ')),
            trailing: Text(when(e['ts']), style: const TextStyle(fontSize: 11, color: Colors.white38)),
          ),
        const SizedBox(height: 24),
      ]),
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/ui/screens.dart)"
cat > lib/ui/screens.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../security/security_shield.dart';
import '../services/download_manager.dart';
import '../services/download_utils.dart';
import '../services/gecko_api.dart';
import '../services/native_bridge.dart';
import '../services/settings_store.dart';
import 'vault_screens.dart';
Color kBar = const Color(0xFF111827);
Color kGreen = const Color(0xFF10B981);
Color kCard = const Color(0xFF1F2937);
class IntegrityBlockedScreen extends StatelessWidget {
  const IntegrityBlockedScreen({super.key, required this.report, required this.onExit});
  final IntegrityReport report;
  final VoidCallback onExit;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F17),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.gpp_bad, size: 56, color: Color(0xFFEF4444)),
            const SizedBox(height: 12),
            const Text('Integrity check failed', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Strict integrity mode is on, so GhostLeaf will not run in this state:',
                style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            for (final f in report.findings) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $f')),
            const Spacer(),
            FilledButton(onPressed: onExit, child: const Text('Exit')),
          ]),
        ),
      ),
    );
  }
}
class ReaderBlock {
  final String tag;
  final String text;
  const ReaderBlock(this.tag, this.text);
}
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.title, required this.blocks});
  final String title;
  final List<ReaderBlock> blocks;
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}
class _ReaderScreenState extends State<ReaderScreen> {
  double _scale = 1.0;
  TextStyle _style(String tag) {
    switch (tag) {
      case 'H1':
        return const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, height: 1.3);
      case 'H2':
        return const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, height: 1.3);
      case 'H3':
      case 'H4':
        return const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.3);
      case 'PRE':
        return const TextStyle(fontSize: 13, fontFamily: 'monospace', height: 1.4);
      case 'BLOCKQUOTE':
        return const TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.white70, height: 1.6);
      default:
        return const TextStyle(fontSize: 16, height: 1.6);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBar,
        title: const Text('Reader'),
        actions: [
          IconButton(
              icon: const Icon(Icons.text_decrease),
              onPressed: () => setState(() => _scale = (_scale - 0.1).clamp(0.7, 2.0))),
          IconButton(
              icon: const Icon(Icons.text_increase),
              onPressed: () => setState(() => _scale = (_scale + 0.1).clamp(0.7, 2.0))),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          Text(widget.title, style: const TextStyle(fontSize: 12, color: Colors.white54)),
          const SizedBox(height: 12),
          for (final b in widget.blocks)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SelectableText(
                b.tag == 'LI' ? '•  ${b.text}' : b.text,
                textScaler: TextScaler.linear(_scale),
                style: _style(b.tag),
              ),
            ),
          const SizedBox(height: 12),
          const Text('Text-only view: no images, scripts or network requests.',
              style: TextStyle(fontSize: 11, color: Colors.white38)),
        ],
      ),
    );
  }
}
class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key, required this.manager});
  final DownloadManager manager;
  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}
class _DownloadsScreenState extends State<DownloadsScreen> {
  List<VaultEntry> _entries = const [];
  bool _loading = true;
  int _doneSeen = 0;
  String _query = '';
  @override
  void initState() {
    super.initState();
    widget.manager.addListener(_onManager);
    _reload();
  }
  @override
  void dispose() {
    widget.manager.removeListener(_onManager);
    super.dispose();
  }
  void _onManager() {
    final done = widget.manager.tasks.where((t) => t.state == DownloadState.done).length;
    if (done != _doneSeen) {
      _doneSeen = done;
      _reload();
    }
  }
  Future<void> _reload() async {
    try {
      final list = await NativeBridge.vaultList();
      list.sort((a, b) => b.addedMs.compareTo(a.addedMs));
      if (!mounted) return;
      setState(() {
        _entries = list;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }
  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }
  Future<bool> _confirm(String title, String body, String ok) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(ok)),
        ],
      ),
    );
    return r ?? false;
  }
  Future<void> _export(VaultEntry e) async {
    final risk = RiskAnalyzer.assess(e.name, e.mime);
    if (risk.level == RiskLevel.high) {
      final ok = await _confirm('Export risky file?', '${e.name}\n\n${risk.note}\n\nOnly export files you trust.', 'Export');
      if (!ok) return;
    }
    try {
      final saved = await NativeBridge.vaultExport(e.id);
      _toast(saved ? 'Decrypted copy saved.' : 'Export cancelled.');
    } catch (_) {
      _toast('Export failed.');
    }
  }
  Future<void> _delete(VaultEntry e) async {
    if (!await _confirm('Delete from vault?', e.name, 'Delete')) return;
    await NativeBridge.vaultDelete(e.id);
    await _reload();
  }
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: kBar,
          title: const Text('Downloads & Vault'),
          actions: [
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'pause') widget.manager.pauseAll();
                if (v == 'resume') widget.manager.resumeAll();
                if (v == 'clear') unawaited(widget.manager.clearFinished());
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'pause', child: Text('Pause all')),
                PopupMenuItem(value: 'resume', child: Text('Resume all')),
                PopupMenuItem(value: 'clear', child: Text('Clear finished')),
              ],
            ),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'Transfers'), Tab(text: 'Encrypted vault')]),
        ),
        body: TabBarView(children: [_transfers(), _vault()]),
      ),
    );
  }
  Widget _transfers() {
    return ListenableBuilder(
      listenable: widget.manager,
      builder: (context, _) {
        final tasks = widget.manager.tasks;
        if (tasks.isEmpty) {
          return const Center(child: Text('No transfers yet.', style: TextStyle(color: Colors.white54)));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: tasks.length,
          itemBuilder: (_, i) => _taskCard(tasks[i]),
        );
      },
    );
  }
  Widget _taskCard(DownloadTask t) {
    final m = widget.manager;
    String status;
    switch (t.state) {
      case DownloadState.queued:
        status = 'Queued';
        break;
      case DownloadState.running:
        status = '${formatBytes(t.received)} / ${t.total > 0 ? formatBytes(t.total) : '?'}'
            '  •  ${formatBytes(t.bytesPerSec)}/s  •  ETA ${formatEta(t.etaSeconds)}'
            '${t.connections > 1 ? '  •  ${t.connections} connections' : ''}';
        break;
      case DownloadState.paused:
        status = 'Paused at ${formatBytes(t.received)}';
        break;
      case DownloadState.finishing:
        status = 'Encrypting into vault…';
        break;
      case DownloadState.done:
        status = 'Sealed in vault  •  ${formatBytes(t.total)}';
        break;
      case DownloadState.failed:
        status = t.error ?? 'Failed';
        break;
      case DownloadState.canceled:
        status = 'Cancelled';
        break;
    }
    final risky = t.risk.level != RiskLevel.low && t.risk.note.isNotEmpty;
    return Card(
      color: kCard,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.fileName, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(t.url.host, style: const TextStyle(fontSize: 11, color: Colors.white54)),
          const SizedBox(height: 8),
          if (t.state == DownloadState.running || t.state == DownloadState.paused)
            LinearProgressIndicator(value: t.total > 0 ? t.progress : null, color: kGreen),
          const SizedBox(height: 6),
          Text(status,
              style: TextStyle(fontSize: 12, color: t.state == DownloadState.failed ? const Color(0xFFF87171) : Colors.white70)),
          if (t.sha256 != null)
            SelectableText('SHA-256 ${t.sha256}', style: const TextStyle(fontSize: 10, color: Colors.white54)),
          if (risky)
            Text('⚠ ${t.risk.note}',
                style: TextStyle(fontSize: 12, color: t.risk.level == RiskLevel.high ? const Color(0xFFF87171) : Colors.orange)),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (t.state == DownloadState.running || t.state == DownloadState.queued)
              IconButton(tooltip: 'Pause', icon: const Icon(Icons.pause), onPressed: () => m.pause(t)),
            if (t.state == DownloadState.paused || t.state == DownloadState.failed)
              IconButton(tooltip: 'Resume / retry', icon: const Icon(Icons.play_arrow), onPressed: () => m.resume(t)),
            if (t.state != DownloadState.done && t.state != DownloadState.canceled && t.state != DownloadState.finishing)
              IconButton(tooltip: 'Cancel', icon: const Icon(Icons.close), onPressed: () => m.cancel(t)),
            if (t.state == DownloadState.done || t.state == DownloadState.canceled || t.state == DownloadState.failed)
              IconButton(tooltip: 'Clear', icon: const Icon(Icons.delete_outline), onPressed: () => m.remove(t)),
          ]),
        ]),
      ),
    );
  }
  Widget _vault() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_entries.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Downloads are sealed here with AES-256-GCM. The key never leaves the Android Keystore.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
        ),
      );
    }
    final q = _query.trim().toLowerCase();
    final shown = q.isEmpty ? _entries : _entries.where((e) => e.name.toLowerCase().contains(q)).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search vault', isDense: true),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      Expanded(child: _vaultList(shown)),
    ]);
  }
  Widget _vaultList(List<VaultEntry> shown) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: shown.length,
      itemBuilder: (_, i) {
        final e = shown[i];
        final kind = previewKindFor(e.name);
        return Card(
          color: kCard,
          child: ListTile(
            title: Text(e.name, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text('${formatBytes(e.size)}  •  ${e.sha256.length >= 12 ? e.sha256.substring(0, 12) : e.sha256}…'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (kind != null)
                IconButton(
                  tooltip: 'Preview',
                  icon: const Icon(Icons.visibility_outlined),
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => VaultPreviewScreen(entry: e, kind: kind))),
                ),
              IconButton(tooltip: 'Export decrypted copy', icon: const Icon(Icons.save_alt), onPressed: () => _export(e)),
              IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(e)),
            ]),
          ),
        );
      },
    );
  }
}
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.settings, required this.identityId});
  final AppSettings settings;
  final String identityId;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}
class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _searx = TextEditingController(text: widget.settings.searxBase);
  late final TextEditingController _doh = TextEditingController(text: widget.settings.dohCustom);
  @override
  void initState() {
    super.initState();
    unawaited(widget.settings.reloadFromNative());
  }
  @override
  void dispose() {
    _searx.dispose();
    _doh.dispose();
    super.dispose();
  }
  Widget _dropdown<T>(String title, T value, Map<T, String> options, ValueChanged<T> onChanged, {String? subtitle}) {
    return ListTile(
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: DropdownButton<T>(
        value: value,
        underline: const SizedBox.shrink(),
        items: [for (final e in options.entries) DropdownMenuItem<T>(value: e.key, child: Text(e.value))],
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }
  Widget _header(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(t.toUpperCase(), style: TextStyle(fontSize: 12, color: kGreen, letterSpacing: 1)),
      );
  Future<void> _addFilterException() async {
    final controller = TextEditingController();
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Website exception'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(labelText: 'Domain', hintText: 'example.com', helperText: 'Applies to this domain and its subdomains.'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, 'allow'), child: const Text('Allow trackers')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'block'), child: const Text('Block trackers')),
        ],
      ),
    );
    final host = controller.text;
    controller.dispose();
    if (choice == null || !mounted) return;
    try {
      await widget.settings.addFilterException(widget.identityId, choice, host);
      await GeckoApi.refreshFilterConfig(widget.identityId);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
  Future<void> _removeFilterException(String action, String host) async {
    await widget.settings.removeFilterException(widget.identityId, action, host);
    await GeckoApi.refreshFilterConfig(widget.identityId);
  }
  Future<void> _allowLearnedHost(String host) async {
    await widget.settings.addFilterException(widget.identityId, 'allow', host);
    await GeckoApi.refreshFilterConfig(widget.identityId);
  }
  Future<void> _setFilterCategory(String category, bool enabled) async {
    await widget.settings.setFilterCategory(widget.identityId, category, enabled);
    await GeckoApi.refreshFilterConfig(widget.identityId);
  }
  Future<void> _copyDiagnostics() async {
    try {
      final log = await NativeBridge.readDiagnostics();
      await Clipboard.setData(ClipboardData(text: log));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Diagnostic log copied. Paste it into this chat.')),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not read diagnostic log: $e')),
      );
    }
  }
  Future<void> _setScreenshotProtection(bool enabled) async {
    final s = widget.settings;
    if (!enabled) {
      final authenticated = await GeckoApi.authenticate('Turn off screenshot protection');
      if (!authenticated || !mounted) return;
    }
    final previous = s.screenshotProtection;
    try {
      await NativeBridge.setScreenshotProtection(enabled);
      await s.setScreenshotProtection(enabled);
    } catch (e) {
      if (s.screenshotProtection != previous) await s.setScreenshotProtection(previous);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not change screenshot protection: $e')),
        );
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(children: [
          _header('Identities'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('Every identity has a separate Gecko storage context and cookie jar. Use a dedicated locked identity for banking. Lock, auto-lock, temporary lifetime and permissions are configured from the identity switcher.',
                style: TextStyle(fontSize: 12, color: Colors.white60)),
          ),
          _header('Secure DNS (applies after restarting the app)'),
          _dropdown<int>('DNS-over-HTTPS', s.dohMode, const {0: 'Off (system DNS)', 1: 'On, fall back to system', 2: 'On, never fall back'}, s.setDohMode),
          _dropdown<int>('Provider', s.dohProvider, const {0: 'Cloudflare', 1: 'Quad9', 2: 'Mullvad', 3: 'Custom'}, s.setDohProvider),
          if (s.dohProvider == 3)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _doh,
                decoration: const InputDecoration(labelText: 'DoH URL (https://…/dns-query)'),
                keyboardType: TextInputType.url,
                onSubmitted: s.setDohCustom,
                onEditingComplete: () => s.setDohCustom(_doh.text),
              ),
            ),
          _header('Search'),
          _dropdown<SearchEngine>('Search engine', s.searchEngine,
              {for (final e in SearchEngine.values) e: e.label}, s.setSearchEngine),
          _header('Home screen'),
          SwitchListTile(title: const Text('Show Library on Home'), subtitle: const Text('Shows Bookmarks, Downloads and History shortcuts.'), value: s.showLibrary, onChanged: s.setShowLibrary),
          SwitchListTile(title: const Text('Show Recently Visited on Home'), subtitle: const Text('Shows recent browsing history on the start page.'), value: s.showRecentlyVisited, onChanged: s.setShowRecentlyVisited),
          _header('Appearance'),
          _dropdown<String>('Theme', s.themeMode, const {'dark': 'Dark', 'light': 'Light', 'system': 'Follow system'}, s.setThemeMode),
          _dropdown<int>('Accent colour', s.accentColor, const {
            0: 'Mint', 1: 'Ocean blue', 2: 'Violet', 3: 'Rose',
            4: 'Amber', 5: 'Emerald', 6: 'Coral', 7: 'Indigo', 8: 'Teal',
          }, s.setAccentColor),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Wrap(spacing: 10, runSpacing: 8, children: [
              for (final entry in const <(int, Color)>[
                (0, Color(0xFF10B981)), (1, Color(0xFF3B82F6)), (2, Color(0xFF8B5CF6)),
                (3, Color(0xFFEC4899)), (4, Color(0xFFF59E0B)), (5, Color(0xFF34D399)),
                (6, Color(0xFFFB7185)), (7, Color(0xFF6366F1)), (8, Color(0xFF14B8A6)),
              ])
                InkWell(
                  onTap: () => s.setAccentColor(entry.$1),
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    width: 30, height: 30,
                    decoration: BoxDecoration(
                      color: entry.$2, shape: BoxShape.circle,
                      border: Border.all(color: s.accentColor == entry.$1 ? Theme.of(context).colorScheme.onSurface : Colors.transparent, width: 3),
                    ),
                    child: s.accentColor == entry.$1 ? const Icon(Icons.check, size: 17, color: Colors.white) : null,
                  ),
                ),
            ]),
          ),
          SwitchListTile(title: const Text('Compact layout'), subtitle: const Text('Reduces spacing on the Home screen.'), value: s.compactMode, onChanged: s.setCompactMode),
          _header('Accessibility — app'),
          _dropdown<int>('App text size', s.appFontScale, const {100: 'Normal', 115: 'Large', 130: 'Extra large', 150: 'Maximum'}, s.setAppFontScale,
            subtitle: 'Changes GhostLeaf menus, settings, labels and buttons.'),
          _dropdown<int>('App text colour', s.appTextColor, const {0: 'Theme default', 1: 'White', 2: 'Black', 3: 'Yellow'}, s.setAppTextColor),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: Theme.of(context).dividerColor)),
              child: Text('Accessibility preview — GhostLeaf menus and settings', style: TextStyle(fontSize: 16 * s.appFontScale / 100, fontWeight: FontWeight.w600,
                color: const [null, Colors.white, Colors.black, Colors.yellow][s.appTextColor])),
            ),
          ),
          _header('Accessibility — webpages'),
          _dropdown<int>('Webpage text size', s.webTextScale, const {100: 'Normal', 125: 'Large', 150: 'Extra large', 175: 'Very large', 200: 'Maximum'}, s.setWebTextScale,
            subtitle: 'Applies to text in supported webpage content.'),
          _dropdown<int>('Webpage text colour', s.webTextColor, const {0: 'Website default', 1: 'White', 2: 'Black', 3: 'Yellow', 4: 'Light blue'}, s.setWebTextColor),
          _dropdown<int>('Webpage background', s.webBackgroundColor, const {0: 'Website default', 1: 'Black', 2: 'White', 3: 'Dark grey', 4: 'Cream'}, s.setWebBackgroundColor),
          SwitchListTile(title: const Text('High contrast webpages'), subtitle: const Text('Improves text contrast and link visibility.'), value: s.webHighContrast, onChanged: s.setWebHighContrast),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reset accessibility settings'),
              onPressed: () async {
                await s.resetAccessibility();
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Accessibility settings reset')));
              },
            ),
          ),
          _header('Startup'),
          SwitchListTile(
            title: const Text('Restore previous browsing session'),
            subtitle: const Text('OFF by default: GhostLeaf opens Home. Saved tabs remain in the Tabs screen and can be reopened manually.'),
            value: s.restoreSession,
            onChanged: s.setRestoreSession,
          ),
          if (s.searchEngine == SearchEngine.searxng)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searx,
                decoration: const InputDecoration(labelText: 'SearXNG instance (https://…)'),
                keyboardType: TextInputType.url,
                onSubmitted: s.setSearxBase,
                onEditingComplete: () => s.setSearxBase(_searx.text),
              ),
            ),
          _header('Network protection'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'GhostLeaf-owned rules are configured separately for each identity. Changes apply to its open tabs immediately. Local and private-network destinations remain blocked.',
              style: TextStyle(fontSize: 12, color: Colors.white60),
            ),
          ),
          SwitchListTile(
            title: const Text('Automatically learn tracker rules'),
            subtitle: const Text('GhostLeaf observes third-party requests and activates only high-confidence rules seen across multiple websites. Temporary identities are not learned.'),
            value: s.autoLearnTrackers,
            onChanged: s.setAutoLearnTrackers,
          ),
          ListTile(
            title: const Text('Automatically learned rules'),
            subtitle: Text('${s.learnedFilterRules(widget.identityId).length} active rule(s). Use Allow to undo a false positive.'),
          ),
          for (final host in s.learnedFilterRules(widget.identityId))
            ListTile(
              dense: true,
              leading: Icon(Icons.auto_awesome, color: kGreen),
              title: Text(host),
              subtitle: const Text('Automatically learned · active'),
              trailing: IconButton(
                tooltip: 'Allow this domain',
                icon: const Icon(Icons.check_circle_outline),
                onPressed: () => _allowLearnedHost(host),
              ),
            ),
          for (final entry in const <(String, String)>[
            ('advertising', 'Advertising'),
            ('analytics', 'Analytics'),
            ('social', 'Social widgets'),
            ('attribution', 'Attribution'),
            ('adult_content', 'Adult websites'),
          ])
            SwitchListTile(
              title: Text(entry.$2),
              subtitle: Text(entry.$1 == 'adult_content' ? 'Block known adult and pornographic website domains' : 'Block this category of tracker hosts'),
              value: s.filterCategories(widget.identityId)[entry.$1] ?? true,
              onChanged: (v) => _setFilterCategory(entry.$1, v),
            ),
          ListTile(
            title: const Text('Website exceptions'),
            subtitle: const Text('Allow exceptions override static and automatically learned rules. Block exceptions force tracker blocking for a domain and its subdomains.'),
            trailing: IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: _addFilterException),
          ),
          for (final action in const ['allow', 'block'])
            for (final host in s.filterExceptions(widget.identityId, action))
              ListTile(
                dense: true,
                leading: Icon(action == 'allow' ? Icons.check_circle_outline : Icons.block,
                    color: action == 'allow' ? kGreen : Colors.orange),
                title: Text(host),
                subtitle: Text(action == 'allow' ? 'Trackers allowed' : 'Trackers blocked'),
                trailing: IconButton(
                  tooltip: 'Remove exception',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _removeFilterException(action, host),
                ),
              ),
          _header('Diagnostics'),
          ListTile(
            leading: const Icon(Icons.bug_report_outlined),
            title: const Text('Copy diagnostic log'),
            subtitle: const Text('Copies recent browser lifecycle and crash events. Does not include webpage URLs or page content.'),
            trailing: const Icon(Icons.copy),
            onTap: _copyDiagnostics,
          ),
          _header('Engine hardening (applies after restarting the app)'),
          ListTile(
            leading: Icon(Icons.layers_outlined, color: kGreen),
            title: Text('Site isolation (Gecko Fission)'),
            subtitle: Text('Enabled in the Gecko runtime configuration.'),
          ),
          ListTile(
            leading: Icon(Icons.block, color: kGreen),
            title: Text('Network tracker and adult-site blocking'),
            subtitle: Text('GhostLeaf-owned advertising, analytics, social, attribution and adult-site rules. Categories and website exceptions are configured per identity above.'),
          ),
          ListTile(
            leading: Icon(Icons.extension, color: kGreen),
            title: Text('Third-party extensions'),
            subtitle: Text('Not supported. Only GhostLeaf’s built-in page-tools and tracker-filter extension is installed.'),
          ),
          ListTile(
            leading: Icon(Icons.warning_amber_rounded, color: kGreen),
            title: Text('Local phishing heuristics'),
            subtitle: Text('Checks look-alike domains and suspicious URL patterns locally. This is not a cloud AI model.'),
          ),
          SwitchListTile(
            title: const Text('Maximum security'),
            subtitle: const Text('No JavaScript JIT, WebAssembly, WebGL, web fonts or DRM. Some sites slow down or break. Applies after restarting the app.'),
            value: s.maximumSecurity,
            onChanged: s.setMaximumSecurity,
          ),
          SwitchListTile(
            title: const Text('Allow HTTP sites in normal identities'),
            subtitle: const Text('Optional unencrypted browsing. Private identities remain HTTPS-only; local/private network addresses stay blocked. Turning this off closes open HTTP tabs. Disabled while Tor or Banking-only mode is active.'),
            value: s.allowHttpBrowsing,
            onChanged: (enabled) async {
              if (enabled && (s.useTor || s.bankingOnlyMode)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('HTTP is unavailable while Tor or Banking-only mode is active.')),
                );
                return;
              }
              if (enabled) {
                final approved = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Allow unencrypted HTTP?'),
                    content: const Text('HTTP pages are not encrypted. People or networks between you and a site may read or modify traffic. This setting applies only to normal identities; private identities remain HTTPS-only and local/private network protections stay enabled.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Keep HTTPS-only')),
                      FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Allow HTTP')),
                    ],
                  ),
                );
                if (approved != true || !mounted) return;
              }
              try {
                await s.setAllowHttpBrowsing(enabled);
              } catch (error) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Could not change HTTP mode: $error')),
                );
              }
            },
          ),
          SwitchListTile(
            title: const Text('Block WebRTC'),
            subtitle: const Text('Stops IP leaks around a VPN; breaks in-browser video calls'),
            value: s.blockWebRtc,
            onChanged: s.setBlockWebRtc,
          ),
          SwitchListTile(
            title: const Text('Fingerprint protection'),
            subtitle: const Text('Firefox resist-fingerprinting: uniform screen, timezone, fonts and timing'),
            value: s.fingerprintProtection,
            onChanged: s.setFingerprintProtection,
          ),
          SwitchListTile(
            title: const Text('Hide cookie banners and ad slots'),
            subtitle: const Text('Page style rules for well-known consent pop-ups and ad containers'),
            value: s.cosmeticCleanup,
            onChanged: s.setCosmeticCleanup,
          ),
          SwitchListTile(
            title: const Text('Google Safe Browsing'),
            subtitle: const Text('Malware warnings, but sends hashed URL prefixes to Google'),
            value: s.safeBrowsing,
            onChanged: s.setSafeBrowsing,
          ),
          SwitchListTile(
            title: const Text('Domain Lock'),
            subtitle: const Text('Stops automatic redirects to a different site. You can approve a single destination without disabling protection.'),
            value: s.domainLockEnabled,
            onChanged: s.setDomainLockEnabled,
          ),
          SwitchListTile(
            title: const Text('Banking-only mode'),
            subtitle: const Text('Restricts navigation to a built-in allowlist of banks and payment providers. This applies to the whole browser until switched off.'),
            value: s.bankingOnlyMode,
            onChanged: s.setBankingOnlyMode,
          ),
          _header('Downloads'),
          ListTile(
            leading: Icon(Icons.all_inclusive, color: kGreen),
            title: Text('No fixed per-file size limit'),
            subtitle: Text('Downloads stop automatically before critically low device storage (256 MB reserve).'),
          ),
          _dropdown<int>('Parallel connections per file', s.segments,
              const {1: '1', 2: '2', 4: '4', 6: '6'}, s.setSegments),
          _header('Panic & integrity'),
          SwitchListTile(
            title: const Text('Panic also erases the vault'),
            subtitle: const Text('Irreversible: every encrypted download is destroyed'),
            value: s.panicWipesVault,
            onChanged: s.setPanicWipesVault,
          ),
          SwitchListTile(
            title: const Text('Route through Tor (needs Orbot)'),
            subtitle: const Text('Start Orbot first. Pages will not load without it. Restart GhostLeaf after changing. Not as anonymous as Tor Browser.'),
            value: s.useTor,
            onChanged: s.setUseTor,
          ),
          SwitchListTile(
            title: const Text('Block risky downloads'),
            subtitle: const Text('Refuses apps, programs and other files rated high risk'),
            value: s.blockRiskyDownloads,
            onChanged: s.setBlockRiskyDownloads,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.screenshot_monitor),
            title: const Text('Screenshot protection'),
            subtitle: const Text('Blocks screenshots, screen recording and app previews. Turning it off requires biometric or device authentication.'),
            value: s.screenshotProtection,
            onChanged: _setScreenshotProtection,
          ),
          SwitchListTile(
            title: const Text('App lock'),
            subtitle: const Text('Ask for biometrics or your screen lock when GhostLeaf opens'),
            value: s.appLock,
            onChanged: s.setAppLock,
          ),
          SwitchListTile(
            title: const Text('Strict integrity mode'),
            subtitle: const Text('Refuse to run if hooking, debugging or a re-signed APK is detected'),
            value: s.strictIntegrity,
            onChanged: s.setStrictIntegrity,
          ),
          const SizedBox(height: 32),
        ]),
      ),
    );
  }
}
class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({
    super.key,
    required this.stats,
    required this.settings,
    required this.integrity,
    required this.identity,
    required this.biometric,
  });
  final PrivacyStats stats;
  final AppSettings settings;
  final IntegrityReport integrity;
  final IdentityInfo? identity;
  final bool biometric;
  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}
class _PrivacyScreenState extends State<PrivacyScreen> {
  String _dns = '…';
  @override
  void initState() {
    super.initState();
    NativeBridge.privateDnsMode().then((m) {
      if (mounted) setState(() => _dns = m);
    });
  }
  Widget _stat(String label, int v) => ListTile(
        dense: true,
        title: Text(label),
        trailing: Text('$v', style: const TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.bold, fontSize: 16)),
      );
  Widget _row(String label, String value, {bool good = true}) => ListTile(
        dense: true,
        title: Text(label),
        trailing: Text(value, style: TextStyle(color: good ? const Color(0xFF34D399) : Colors.orange)),
      );
  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final i = widget.integrity;
    final dnsGood = _dns == 'hostname' || _dns == 'opportunistic';
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: const Text('Privacy centre')),
      body: ListenableBuilder(
        listenable: widget.stats,
        builder: (context, _) => ListView(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('${widget.identity?.name ?? 'No identity'} — counters for this session only. Nothing here is saved or sent anywhere.',
                style: const TextStyle(color: Colors.white70)),
          ),
          _stat('Trackers and unsafe navigations blocked', widget.stats.blockedNavigations),
          _stat('Tracking links cleaned', widget.stats.linksCleaned),
          _stat('Downloads sealed in vault', widget.stats.downloadsSecured),
          _stat('Identities destroyed', widget.stats.wipes),
          const Divider(),
          _row('HTTPS-only', s.allowHttpBrowsing && !s.useTor && !s.bankingOnlyMode ? 'Private identities only' : 'On'),
          _row('Third-party cookies', 'Blocked'),
          _row('Telemetry sent to GhostLeaf', '0 bytes'),
          _row('WebRTC', s.blockWebRtc ? 'Blocked' : 'Allowed', good: s.blockWebRtc),
          _row('Fingerprint protection', s.fingerprintProtection ? 'On' : 'Off', good: s.fingerprintProtection),
          _row('Identity isolation', 'Separate cookie jar per identity'),
          _row('Lock on this identity', (widget.identity?.hasLock ?? false) ? (widget.identity?.lockMethod ?? '') : 'None', good: widget.identity?.hasLock ?? false),
          _row('Secure DNS (DoH)', s.dohMode == 0 ? 'Off' : 'On', good: s.dohMode != 0),
          _row('Android Private DNS (DNS-over-TLS)', _dns, good: dnsGood),
          if (!dnsGood)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton(onPressed: NativeBridge.openNetworkSettings, child: const Text('Open network settings to enable Private DNS')),
              ),
            ),
          const Divider(),
          _row('App integrity', i.clean ? 'Clean' : 'Issues found', good: i.clean),
          if (i.certOk == null) _row('Release signature check', 'Not configured', good: false),
          for (final f in i.findings)
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Text('• $f', style: const TextStyle(color: Colors.orange, fontSize: 12))),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}
class SiteReport {
  final String host;
  final int score;
  final String grade;
  final int thirdParties;
  final int trackerHits;
  final int blockedByEngine;
  final int cookies;
  final List<String> notes;
  const SiteReport({
    required this.host,
    required this.score,
    required this.grade,
    required this.thirdParties,
    required this.trackerHits,
    required this.blockedByEngine,
    required this.cookies,
    required this.notes,
  });
  static String gradeFor(int score) {
    if (score >= 90) return 'A+';
    if (score >= 80) return 'A';
    if (score >= 65) return 'B';
    if (score >= 50) return 'C';
    return 'D';
  }
}
class SiteReportSheet extends StatelessWidget {
  const SiteReportSheet({super.key, required this.report});
  final SiteReport report;
  @override
  Widget build(BuildContext context) {
    final r = report;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(12)),
            child: Text(r.grade, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF34D399))),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(r.host, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
        ]),
        const SizedBox(height: 16),
        Text('Score ${r.score}/100'),
        Text('Third-party hosts contacted: ${r.thirdParties}'),
        Text('Known tracker hosts that got through: ${r.trackerHits}'),
        Text('Cookies stored: ${r.cookies}'),
        Text('Blocked by the engine on this page: ${r.blockedByEngine}'),
        const Text('HTTPS: enforced'),
        for (final n in r.notes) Padding(padding: const EdgeInsets.only(top: 6), child: Text('⚠ $n', style: const TextStyle(color: Colors.orange))),
        const SizedBox(height: 8),
        const Text('Computed on-device from what this page loaded.', style: TextStyle(fontSize: 11, color: Colors.white38)),
      ]),
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/ui/vault_screens.dart)"
cat > lib/ui/vault_screens.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/download_utils.dart';
import '../services/gecko_api.dart';
import '../services/native_bridge.dart';
import '../services/secure_stores.dart';
import 'screens.dart';
class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key, required this.identityId, required this.title});
  final String identityId;
  final String title;
  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}
class _BookmarksScreenState extends State<BookmarksScreen> {
  List<Map<Object?, Object?>>? _rows;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await GeckoApi.bookmarks(widget.identityId);
      if (mounted) setState(() => _rows = r);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }
  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text(widget.title)),
      body: _error != null
          ? Center(child: Text(_error!))
          : rows == null
              ? const Center(child: CircularProgressIndicator())
              : rows.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No bookmarks in this identity. Bookmarks are encrypted and never shared between identities.',
                            textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
                      ),
                    )
                  : ListView(children: [
                      for (final b in rows)
                        ListTile(
                          title: Text((b['title'] ?? '').toString().isEmpty ? (b['url'] ?? '').toString() : (b['title'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text((b['url'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () => Navigator.pop(context, (b['url'] ?? '').toString()),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              try {
                                await GeckoApi.removeBookmark(widget.identityId, (b['id'] as num?)?.toInt() ?? 0);
                              } catch (_) {}
                              await _load();
                            },
                          ),
                        ),
                    ]),
    );
  }
}
class ReadingListScreen extends StatefulWidget {
  const ReadingListScreen({super.key, required this.identityId, required this.title});
  final String identityId;
  final String title;
  @override
  State<ReadingListScreen> createState() => _ReadingListScreenState();
}
class _ReadingListScreenState extends State<ReadingListScreen> {
  List<Map<Object?, Object?>>? _rows;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final rows = await GeckoApi.readingList(widget.identityId);
      if (mounted) setState(() { _rows = rows; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }
  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text(widget.title)),
      body: _error != null
          ? Center(child: Text(_error!))
          : rows == null
              ? const Center(child: CircularProgressIndicator())
              : rows.isEmpty
                  ? const Center(child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Your Reading List is empty. Save a webpage from More to read it later.',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
                    ))
                  : ListView(children: [
                      for (final item in rows)
                        ListTile(
                          leading: const Icon(Icons.article_outlined),
                          title: Text((item['title'] ?? '').toString().isEmpty
                            ? (item['url'] ?? '').toString()
                            : (item['title'] ?? '').toString(),
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Text((item['url'] ?? '').toString(),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () => Navigator.pop(context, (item['url'] ?? '').toString()),
                          trailing: IconButton(
                            tooltip: 'Remove from Reading List',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await GeckoApi.removeReadingItem(widget.identityId, (item['id'] as num?)?.toInt() ?? 0);
                              await _load();
                            },
                          ),
                        ),
                    ]),
    );
  }
}
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.identityId, required this.title});
  final String identityId;
  final String title;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}
class _HistoryScreenState extends State<HistoryScreen> {
  List<Map<Object?, Object?>>? _rows;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await GeckoApi.history(widget.identityId);
      if (mounted) setState(() => _rows = r);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }
  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBar,
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Clear history',
            onPressed: () async {
              try {
                await GeckoApi.clearHistory(widget.identityId);
              } catch (_) {}
              await _load();
            },
          ),
        ],
      ),
      body: _error != null
          ? Center(child: Text(_error!))
          : rows == null
              ? const Center(child: CircularProgressIndicator())
              : rows.isEmpty
                  ? const Center(child: Text('No history.', style: TextStyle(color: Colors.white54)))
                  : ListView(children: [
                      for (final h in rows)
                        ListTile(
                          dense: true,
                          title: Text((h['title'] ?? '').toString().isEmpty ? (h['url'] ?? '').toString() : (h['title'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text((h['url'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () => Navigator.pop(context, (h['url'] ?? '').toString()),
                        ),
                    ]),
    );
  }
}
class PasswordsScreen extends StatefulWidget {
  const PasswordsScreen({super.key, required this.store, required this.currentHost});
  final PasswordStore store;
  final String currentHost;
  @override
  State<PasswordsScreen> createState() => _PasswordsScreenState();
}
class _PasswordsScreenState extends State<PasswordsScreen> {
  Timer? _clipTimer;
  bool _showPassword = false;
  @override
  void initState() {
    super.initState();
    unawaited(widget.store.ensureLoaded());
  }
  @override
  void dispose() {
    _clipTimer?.cancel();
    super.dispose();
  }
  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }
  Future<void> _copy(String value, String what) async {
    await Clipboard.setData(ClipboardData(text: value));
    _clipTimer?.cancel();
    _clipTimer = Timer(const Duration(seconds: 30), () {
      unawaited(Clipboard.setData(const ClipboardData(text: '')));
    });
    _toast('$what copied. Clipboard clears in 30 seconds.');
  }
  Future<void> _edit(PasswordEntry? existing) async {
    if (!widget.store.ready) {
      _toast(widget.store.loadError ?? 'Passwords are still loading');
      return;
    }
    _showPassword = false;
    final site = TextEditingController(text: existing?.site ?? widget.currentHost);
    final user = TextEditingController(text: existing?.user ?? '');
    final pass = TextEditingController(text: existing?.password ?? '');
    final note = TextEditingController(text: existing?.note ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add login' : 'Edit login'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: site, decoration: const InputDecoration(labelText: 'Website')),
              TextField(controller: user, decoration: const InputDecoration(labelText: 'Username / email')),
              TextField(
                controller: pass,
                obscureText: !_showPassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      tooltip: _showPassword ? 'Hide password' : 'Show password',
                      icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setDialogState(() => _showPassword = !_showPassword),
                    ),
                    IconButton(
                      tooltip: 'Generate',
                      icon: const Icon(Icons.casino_outlined),
                      onPressed: () => pass.text = generatePassword(),
                    ),
                  ]),
                ),
              ),
              TextField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    final entry = PasswordEntry(
      id: existing?.id ?? PasswordStore.newId(),
      site: site.text.trim(),
      user: user.text.trim(),
      password: pass.text,
      note: note.text.trim(),
    );
    site.dispose();
    user.dispose();
    pass.dispose();
    note.dispose();
    if (ok == true && entry.site.isNotEmpty && entry.password.isNotEmpty) {
      try {
        await widget.store.upsert(entry);
        _toast('Password saved');
      } catch (e) {
        _toast('Could not save password: $e');
      }
    }
  }
  Future<void> _remove(PasswordEntry entry) async {
    try {
      await widget.store.remove(entry);
      _toast('Password removed');
    } catch (e) {
      _toast('Could not remove password: $e');
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: const Text('Passwords')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: kGreen,
        onPressed: widget.store.ready ? () => _edit(null) : null,
        child: const Icon(Icons.add),
      ),
      body: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final items = widget.store.items;
          if (!widget.store.ready) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(widget.store.loadError ?? 'Loading saved passwords…', textAlign: TextAlign.center),
                  if (widget.store.loadError != null)
                    TextButton(onPressed: () => widget.store.ensureLoaded(), child: const Text('Retry')),
                ]),
              ),
            );
          }
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                    'Logins are sealed with AES-256-GCM (key in the Android Keystore). '
                    'There is no autofill: copy a value, paste it, and the clipboard is cleared after 30 seconds.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54)),
              ),
            );
          }
          return ListView(padding: const EdgeInsets.only(bottom: 88), children: [
            for (final e in items)
              ListTile(
                title: Text(e.site),
                subtitle: Text(e.user.isEmpty ? '(no username)' : e.user),
                onTap: () => _edit(e),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                      tooltip: 'Copy username', icon: const Icon(Icons.person_outline), onPressed: () => _copy(e.user, 'Username')),
                  IconButton(tooltip: 'Copy password', icon: const Icon(Icons.key), onPressed: () => _copy(e.password, 'Password')),
                  IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _remove(e)),
                ]),
              ),
          ]);
        },
      ),
    );
  }
}
enum PreviewKind { image, text }
PreviewKind? previewKindFor(String name) {
  switch (RiskAnalyzer.extensionOf(name)) {
    case 'png':
    case 'jpg':
    case 'jpeg':
    case 'gif':
    case 'webp':
    case 'bmp':
      return PreviewKind.image;
    case 'txt':
    case 'md':
    case 'csv':
    case 'json':
    case 'log':
      return PreviewKind.text;
    default:
      return null;
  }
}
class VaultPreviewScreen extends StatefulWidget {
  const VaultPreviewScreen({super.key, required this.entry, required this.kind});
  final VaultEntry entry;
  final PreviewKind kind;
  @override
  State<VaultPreviewScreen> createState() => _VaultPreviewScreenState();
}
class _VaultPreviewScreenState extends State<VaultPreviewScreen> {
  Uint8List? _bytes;
  String? _error;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }
  Future<void> _load() async {
    final limit = widget.kind == PreviewKind.image ? 12 * 1024 * 1024 : 512 * 1024;
    try {
      final b = await NativeBridge.vaultRead(widget.entry.id, limit);
      if (mounted) setState(() => _bytes = b);
    } catch (_) {
      if (mounted) setState(() => _error = 'Too large to preview here. Use Export instead.');
    }
  }
  @override
  void dispose() {
    _bytes = null;
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final b = _bytes;
    Widget body;
    if (_error != null) {
      body = Center(child: Text(_error!, style: const TextStyle(color: Colors.white70)));
    } else if (b == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (widget.kind == PreviewKind.image) {
      body = InteractiveViewer(
        child: Center(
          child: Image.memory(b, errorBuilder: (_, __, ___) => const Text('This image could not be decoded.')),
        ),
      );
    } else {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SelectableText(utf8.decode(b, allowMalformed: true), style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
      );
    }
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text(widget.entry.name, overflow: TextOverflow.ellipsis)),
      body: body,
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname pubspec.yaml)"
cat > pubspec.yaml <<'GHOSTLEAF_EOF'
name: ghostleaf
description: Hardened, privacy-first Android browser with isolated identities (Gecko engine), tracker blocking, encrypted download vault and panic wipe.
publish_to: 'none'
version: 2.1.0+2
environment:
  sdk: '>=3.4.0 <4.0.0'
dependencies:
  flutter:
    sdk: flutter
  shared_preferences: 2.5.6
dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: 4.0.0
flutter:
  uses-material-design: true
GHOSTLEAF_EOF
mkdir -p "$(dirname test/identity_test.dart)"
cat > test/identity_test.dart <<'GHOSTLEAF_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/services/gecko_api.dart';
void main() {
  group('IdentityInfo', () {
    test('parses a native identity map and applies safe defaults', () {
      final i = IdentityInfo.fromMap(<Object?, Object?>{'id': 'a1', 'name': 'Work', 'temporary': false, 'color': 0x3B82F6, 'isLocked': true, 'lockMethod': 'pin'});
      expect(i.name, 'Work');
      expect(i.hasLock, isTrue);
      expect(i.isLocked, isTrue);
      expect(i.keepHistory, isTrue);
      expect(i.tint.toARGB32(), 0xFF3B82F6);
    });
    test('no lock method means no lock', () {
      final i = IdentityInfo.fromMap(<Object?, Object?>{'id': 'b', 'name': 'x'});
      expect(i.hasLock, isFalse);
      expect(i.closePolicy, 'manual');
    });
  });
  group('TabInfo', () {
    test('label falls back to the host, then to a placeholder', () {
      expect(TabInfo.fromMap(<Object?, Object?>{'id': '1', 'url': 'https://example.com/a'}).label, 'example.com');
      expect(TabInfo.fromMap(<Object?, Object?>{'id': '2', 'title': 'Hello'}).label, 'Hello');
      expect(TabInfo.fromMap(<Object?, Object?>{'id': '3'}).label, 'New tab');
    });
  });
  test('NativeFailure prints its message, or the code when there is none', () {
    expect(const NativeFailure('LOCKED', 'This identity is locked').toString(), 'This identity is locked');
    expect(const NativeFailure('LOCKED', '').toString(), 'LOCKED');
  });
}
GHOSTLEAF_EOF
mkdir -p "$(dirname test/home_navigation_test.dart)"
cat > test/home_navigation_test.dart <<'GHOSTLEAF_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/services/identity_controller.dart';
void main() {
  test('keeps the currently selected tab when one is active', () {
    expect(homeNavigationTabId(selectedTabId: 'tab-2', startupTabId: 'tab-1', tabIds: ['tab-1', 'tab-2']), 'tab-2');
  });
  test('reuses the startup tab when Home is shown with session restore disabled', () {
    expect(homeNavigationTabId(selectedTabId: null, startupTabId: 'tab-1', tabIds: ['tab-1']), 'tab-1');
  });
  test('does not reuse a stale startup tab that no longer exists', () {
    expect(homeNavigationTabId(selectedTabId: null, startupTabId: 'old-tab', tabIds: ['new-tab']), isNull);
  });
  test('returns no tab when there are no existing tabs', () {
    expect(homeNavigationTabId(selectedTabId: null, startupTabId: null, tabIds: const []), isNull);
  });
}
GHOSTLEAF_EOF
mkdir -p "$(dirname test/security_shield_test.dart)"
cat > test/security_shield_test.dart <<'GHOSTLEAF_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/security/security_shield.dart';
void main() {
  group('isPrivateOrLocalHost', () {
    for (final h in [
      '127.0.0.1', '127.1', '2130706433', '0x7f.0.0.1', '0177.0.0.1', '10.1.2.3', '172.20.0.1',
      '192.168.1.1', '169.254.169.254', '100.64.0.1', '0.0.0.0', 'localhost', 'localhost.', 'a.localhost',
      'printer.local', 'router', '::1', '::ffff:127.0.0.1', 'fc00::1', 'fe80::1', 'fec0::1',
      '::8.8.8.8', '2002:c0a8:101::1', '2001:0:4136:e378:8000:63bf:3fff:fdd2',
      '64:ff9b:1::1', '192.0.2.1', '198.51.100.1', '203.0.113.1', 'fe80::1%wlan0', '',
    ]) {
      test('blocks $h', () => expect(SecurityShield.isPrivateOrLocalHost(h), isTrue));
    }
    for (final h in ['duckduckgo.com', '8.8.8.8', '172.32.0.1', 'example.co.uk', '2606:4700::1111']) {
      test('allows $h', () => expect(SecurityShield.isPrivateOrLocalHost(h), isFalse));
    }
  });
  test('tracker matching is suffix-aware, not substring', () {
    expect(SecurityShield.isTrackerOrAdHost('stats.doubleclick.net'), isTrue);
    expect(SecurityShield.isTrackerOrAdHost('notdoubleclick.net'), isFalse);
    expect(SecurityShield.isTrackerOrAdHost('adjust.com'), isFalse);
    expect(SecurityShield.isTrackerOrAdHost('connect.facebook.net'), isTrue);
  });
  test('rule registry has stable, disjoint categories', () {
    expect(kTrackerRuleCategories.keys.toSet(),
        {'advertising', 'analytics', 'social', 'attribution', 'adult_content'});
    final all = kTrackerRuleCategories.values.expand((v) => v).toList();
    expect(all.length, all.toSet().length);
    expect(kTrackerDomains.toSet().intersection(kAdultContentDomains.toSet()), isEmpty);
    expect(all.toSet(), {...kTrackerDomains, ...kAdultContentDomains});
    expect(kTrackerRuleCategories['advertising'], contains('doubleclick.net'));
    expect(kTrackerRuleCategories['analytics'], contains('google-analytics.com'));
    expect(kTrackerRuleCategories['social'], contains('facebook.net'));
    expect(kTrackerRuleCategories['attribution'], contains('appsflyer.com'));
    expect(kAdultContentDomains, contains('pornhub.com'));
    expect(kAdultContentDomains.length, greaterThanOrEqualTo(20));
    expect(SecurityShield.isAdultContentHost('www.pornhub.com'), isTrue);
    expect(SecurityShield.isAdultContentHost('notpornhub.com'), isFalse);
    expect(SecurityShield.isAdultContentHost('example.com'), isFalse);
  });
  test('baseDomain handles multi-label suffixes', () {
    expect(SecurityShield.baseDomain('www.bbc.co.uk'), 'bbc.co.uk');
    expect(SecurityShield.baseDomain('a.b.example.com'), 'example.com');
    expect(SecurityShield.baseDomain('evil.co.uk'), isNot(SecurityShield.baseDomain('bbc.co.uk')));
  });
  group('evaluateNavigation', () {
    NavigationDecision eval(String u, {String? lock = 'example.com', bool gesture = false}) =>
        SecurityShield.evaluateNavigation(
            targetUri: Uri.parse(u), lockedBaseDomain: lock, domainLockEnabled: true, hasUserGesture: gesture);
    test('blocks http, javascript, file, intent', () {
      for (final u in ['http://example.com', 'javascript:alert(1)', 'file:///etc/passwd', 'intent://x#Intent;end']) {
        expect(eval(u).allow, isFalse, reason: u);
      }
    });
    test('blocks known adult domains and their subdomains', () {
      expect(eval('https://pornhub.com/').allow, isFalse);
      expect(eval('https://www.xvideos.com/').allow, isFalse);
      expect(eval('https://notpornhub.com/', gesture: true).allow, isTrue);
    });
    test('blocks credentials in URL', () => expect(eval('https://example.com@evil.com/').allow, isFalse));
    test('lock blocks automatic cross-site redirect only', () {
      expect(eval('https://other.org/').allow, isFalse);
      expect(eval('https://other.org/', gesture: true).allow, isTrue);
      expect(eval('https://sub.example.com/').allow, isTrue);
    });
    test('QR redirect from qrfy.io to youtu.be requires explicit approval', () {
      expect(eval('https://youtu.be/P_58qzW25Ww', lock: 'qrfy.io').allow, isFalse);
      expect(eval('https://youtu.be/P_58qzW25Ww', lock: 'qrfy.io', gesture: true).allow, isTrue);
    });
  });
  group('normalizeUserInput', () {
    test('upgrades http, case-insensitively', () {
      expect(SecurityShield.normalizeUserInput('http://example.com'), 'https://example.com');
      expect(SecurityShield.normalizeUserInput('HTTP://Example.com/a'), 'https://Example.com/a');
    });
    test('domains vs searches', () {
      expect(SecurityShield.normalizeUserInput('example.com/x?y=1'), 'https://example.com/x?y=1');
      expect(SecurityShield.normalizeUserInput('node.js tutorial'), startsWith('https://duckduckgo.com/?q='));
      expect(SecurityShield.normalizeUserInput('e.g.'), startsWith('https://duckduckgo.com/?q='));
      expect(SecurityShield.normalizeUserInput('javascript:alert(document.domain)'), startsWith('https://duckduckgo.com/?q='));
    });
    test('empty goes home', () => expect(SecurityShield.normalizeUserInput('  '), SecurityShield.homeUrl));
    test('other engines', () {
      expect(SecurityShield.normalizeUserInput('hello world', engine: SearchEngine.brave),
          startsWith('https://search.brave.com/search?q='));
      expect(SecurityShield.normalizeUserInput('hi', engine: SearchEngine.startpage),
          startsWith('https://www.startpage.com/sp/search?query='));
      expect(SecurityShield.normalizeUserInput('hi', engine: SearchEngine.searxng, searxBase: 'searx.example.org'),
          'https://searx.example.org/search?q=hi');
      expect(SecurityShield.normalizeUserInput('hi', engine: SearchEngine.searxng), startsWith('https://duckduckgo.com/'));
    });
    test('searx base must be public https', () {
      expect(SecurityShield.parseSearxBase('http://x.example.org'), isNull);
      expect(SecurityShield.parseSearxBase('192.168.1.5'), isNull);
      expect(SecurityShield.parseSearxBase(''), isNull);
    });
  });
  group('stripTrackingParams', () {
    String clean(String u) => SecurityShield.stripTrackingParams(Uri.parse(u)).toString();
    test('removes only tracking parameters', () {
      expect(clean('https://amazon.com/item?utm_source=facebook'), 'https://amazon.com/item');
      expect(clean('https://a.com/x?id=3&utm_medium=x&fbclid=1#f'), 'https://a.com/x?id=3#f');
      expect(clean('https://a.com/?GCLID=1&q=a%20b'), 'https://a.com/?q=a%20b');
    });
    test('leaves clean URLs untouched', () {
      final u = Uri.parse('https://a.com/?q=1&page=2');
      expect(identical(SecurityShield.stripTrackingParams(u), u), isTrue);
    });
  });
}
GHOSTLEAF_EOF
mkdir -p "$(dirname test/services_test.dart)"
cat > test/services_test.dart <<'GHOSTLEAF_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/security/threat_heuristics.dart';
import 'package:ghostleaf/services/download_utils.dart';
void main() {
  group('FileNamer', () {
    test('RFC 5987 filename*', () {
      final n = FileNamer.fromHeaders(
          url: Uri.parse('https://x.com/d'), contentDisposition: "attachment; filename*=UTF-8''na%C3%AFve%20file.txt");
      expect(n, 'naïve file.txt');
    });
    test('quoted filename', () {
      expect(FileNamer.fromHeaders(url: Uri.parse('https://x.com/d'), contentDisposition: 'attachment; filename="a b.pdf"'),
          'a b.pdf');
    });
    test('falls back to URL path and MIME', () {
      expect(FileNamer.fromHeaders(url: Uri.parse('https://x.com/files/report%20final.pdf?x=1')), 'report final.pdf');
      expect(FileNamer.fromHeaders(url: Uri.parse('https://x.com/download'), mime: 'application/pdf; charset=binary'),
          'download.pdf');
    });
    test('sanitize blocks path tricks and bidi overrides', () {
      final s = FileNamer.sanitize('../../etc/passwd');
      expect(s.contains('/'), isFalse);
      expect(s.startsWith('.'), isFalse);
      expect(FileNamer.sanitize('photo${String.fromCharCode(0x202E)}gpj.exe'), 'photogpj.exe');
      expect(FileNamer.sanitize('   '), 'download');
    });
    test('long names keep their extension', () {
      final s = FileNamer.sanitize('${'a' * 300}.pdf');
      expect(s.length, 120);
      expect(s.endsWith('.pdf'), isTrue);
    });
  });
  group('RiskAnalyzer', () {
    test('by extension', () {
      expect(RiskAnalyzer.assess('setup.apk', null).level, RiskLevel.high);
      expect(RiskAnalyzer.assess('photo.jpg', null).level, RiskLevel.low);
      expect(RiskAnalyzer.assess('a.zip', null).level, RiskLevel.medium);
      expect(RiskAnalyzer.assess('invoice.pdf.exe', null).level, RiskLevel.high);
    });
    test('by content', () {
      expect(RiskAnalyzer.assess('photo.jpg', null, head: [0x4D, 0x5A, 0, 0]).level, RiskLevel.high);
      expect(RiskAnalyzer.assess('notes.txt', null, head: [0x68, 0x65, 0x6C, 0x6C]).level, RiskLevel.low);
    });
  });
  test('formatBytes', () {
    expect(formatBytes(0), '0 B');
    expect(formatBytes(1536), '1.5 KB');
    expect(formatBytes(5 * 1024 * 1024), '5.0 MB');
  });
  group('ThreatHeuristics', () {
    for (final h in ['paypa1.com', 'secure-paypal-login.xyz', 'paypal.com.evil.xyz', 'xn--pypal-4ve.com', 'amazon.zip']) {
      test('flags $h', () => expect(ThreatHeuristics.assess(h).suspicious, isTrue));
    }
    for (final h in [
      'duckduckgo.com', 'github.com', 'accounts.google.com', 'bbc.co.uk', 'en.wikipedia.org', 'amazon.in',
      'mail.yahoo.com', 'example.com', '8.8.8.8',
    ]) {
      test('allows $h', () => expect(ThreatHeuristics.assess(h).suspicious, isFalse));
    }
    test('banking hosts', () {
      expect(ThreatHeuristics.isBankingHost('netbanking.hdfcbank.com'), isTrue);
      expect(ThreatHeuristics.isBankingHost('example.com'), isFalse);
    });
  });
}
GHOSTLEAF_EOF
cat >> android/build.gradle.kts <<'GHOSTLEAF_EOF'
allprojects {
    repositories {
        // Google-hosted Maven Central mirror avoids transient repo1.maven.org 429 responses.
        maven { url = uri("https://maven-central.storage-download.googleapis.com/maven2/") }
        maven { url = uri("https://maven.mozilla.org/maven2/") }
    }
}
GHOSTLEAF_EOF
cat >> android/app/build.gradle.kts <<'GHOSTLEAF_EOF'
android {
    compileSdk {
        version = release(37) { minorApiLevel = 2 }
    }
    defaultConfig {
        minSdk = 29
    }
    androidResources {
        // Keep underscore-prefixed asset directories available to app-owned resources.
        // Keep the other default exclusions but deliberately allow underscore directories.
        ignoreAssetsPattern = "!.svn:!.git:!.ds_store:!*.scc:.*:!CVS:!thumbs.db:!picasa.ini:!*~"
    }
    packaging {
        jniLibs { useLegacyPackaging = true }
    }
    buildTypes {
        release {
            isDebuggable = false
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}
dependencies {
    implementation("org.mozilla.geckoview:geckoview-omni:162.0.20261214154921")
    implementation("androidx.appcompat:appcompat:1.7.0")
    implementation("androidx.biometric:biometric:1.1.0")
    implementation("androidx.fragment:fragment:1.8.5")
    testImplementation("junit:junit:4.13.2")
}
GHOSTLEAF_EOF
mkdir -p android/app/src/test/java/com/ghostleaf/ghostleaf
cat > android/app/src/test/java/com/ghostleaf/ghostleaf/NetworkAddressPolicyTest.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
class NetworkAddressPolicyTest {
    @Test fun strictDohUsesKnownResolverWhenCustomUrlIsInvalid() {
        val result = GeckoHost.resolveDns(2, 3, "not-a-resolver")
        assertEquals("https://mozilla.cloudflare-dns.com/dns-query", result.uri)
        assertTrue(result.usedStrictFallback)
    }
    @Test fun opportunisticDohMayFallBackToSystemWhenCustomUrlIsInvalid() {
        val result = GeckoHost.resolveDns(1, 3, "not-a-resolver")
        assertNull(result.uri)
        assertFalse(result.usedStrictFallback)
    }
    @Test fun strictDohAcceptsValidCustomHttpsResolver() {
        val result = GeckoHost.resolveDns(2, 3, "https://resolver.example/dns-query")
        assertEquals("https://resolver.example/dns-query", result.uri)
        assertFalse(result.usedStrictFallback)
    }
    @Test fun dohOffDoesNotConfigureResolver() {
        assertNull(GeckoHost.resolveDns(0, 0, "").uri)
    }
    @Test fun blocksPrivateAndLoopbackIpv4() {
        listOf("127.0.0.1", "10.1.2.3", "192.168.1.1", "172.16.0.1", "169.254.1.2",
            "100.64.0.1", "0.0.0.0", "224.0.0.1", "192.0.2.1", "198.51.100.1", "203.0.113.1").forEach {
            assertTrue("$it must be blocked", GhostleafNetworkPolicy.isPrivateHost(it))
        }
    }
    @Test fun blocksLegacyIpv4Representations() {
        listOf("127.1", "2130706433", "0x7f000001", "0177.0.0.1").forEach {
            assertTrue("$it must be blocked", GhostleafNetworkPolicy.isPrivateHost(it))
        }
    }
    @Test fun blocksLocalNamesAndPrivateIpv6() {
        listOf("localhost", "printer.local", "router.lan", "::1", "fc00::1", "fe80::1",
            "::8.8.8.8", "2002:c0a8:101::1", "2001:0:4136:e378:8000:63bf:3fff:fdd2",
            "64:ff9b:1::1", "fec0::1", "fe80::1%wlan0").forEach {
            assertTrue("$it must be blocked", GhostleafNetworkPolicy.isPrivateHost(it))
        }
    }
    @Test fun permitsOrdinaryPublicHostsAndAddresses() {
        listOf("example.com", "8.8.8.8", "1.1.1.1", "2606:4700:4700::1111").forEach {
            assertFalse("$it should be allowed by the private-host check", GhostleafNetworkPolicy.isPrivateHost(it))
        }
    }
    @Test fun detectsHighConfidenceBrandLookalikes() {
        assertTrue(GhostleafNetworkPolicy.phishingReasons("paypa1-login.xyz").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("amazon.zip").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("xn--pypal-4ve.com").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("example.com").isEmpty())
    }
    @Test fun detectsBrandNamesHiddenInDeceptiveSubdomainsAndBaseLabels() {
        assertTrue(GhostleafNetworkPolicy.phishingReasons("paypal.com.attacker.example").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("hdfcbank.com.evil.in").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("paypal-shop.example").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("login.paypal.com").isEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("secure.hdfcbank.com").isEmpty())
    }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/ui/browser_screen.dart)"
cat > lib/ui/browser_screen.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../security/security_shield.dart';
import '../security/threat_heuristics.dart';
import '../services/download_manager.dart';
import '../services/download_utils.dart';
import '../services/gecko_api.dart';
import '../services/identity_controller.dart';
import '../services/native_bridge.dart';
import '../services/secure_stores.dart';
import '../services/settings_store.dart';
import 'gecko_view.dart';
import 'identity_screens.dart';
import 'screens.dart';
import 'vault_screens.dart';
const String _kExpectedCert = String.fromEnvironment('EXPECTED_CERT_SHA256');
class BrowserScreen extends StatefulWidget {
  const BrowserScreen({super.key, required this.settings});
  final AppSettings settings;
  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}
class _BrowserScreenState extends State<BrowserScreen> with WidgetsBindingObserver {
  late final PrivacyStats _stats = PrivacyStats();
  late final DownloadManager _downloads = DownloadManager(settings: widget.settings, stats: _stats);
  late final IdentityController _c = IdentityController(settings: widget.settings, stats: _stats, downloads: _downloads);
  final PasswordStore _passwords = PasswordStore();
  final TextEditingController _urlCtl = TextEditingController();
  final FocusNode _urlFocus = FocusNode();
  IntegrityReport _integrity = IntegrityReport.unknown;
  bool _booted = false;
  bool _showHome = true;
  bool _exitDialogOpen = false;
  bool _returnedFromBackground = false;
  Future<List<Map<Object?, Object?>>> _homeHistory = Future.value(const <Map<Object?, Object?>>[]);
  String _shownUrl = '';
  AppSettings get _s => widget.settings;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _c.addListener(_syncUrl);
    _s.addListener(_onSettingsChanged);
    _c.downloadOffer.addListener(_onOffer);
    _c.redirectWarning.addListener(_onRedirectWarning);
    _c.securityWarning.addListener(_onSecurityWarning);
    _c.toast.addListener(_onToast);
    unawaited(_boot());
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c.removeListener(_syncUrl);
    _s.removeListener(_onSettingsChanged);
    _c.downloadOffer.removeListener(_onOffer);
    _c.redirectWarning.removeListener(_onRedirectWarning);
    _c.securityWarning.removeListener(_onSecurityWarning);
    _c.toast.removeListener(_onToast);
    _c.dispose();
    _downloads.dispose();
    _stats.dispose();
    _urlCtl.dispose();
    _urlFocus.dispose();
    super.dispose();
  }
  Future<void> _boot() async {
    _integrity = await NativeBridge.integrity(_kExpectedCert);
    await NativeBridge.purgeStaleTemp();
    if (!_integrity.compromised || !_s.strictIntegrity) {
      await _c.start();
      await GeckoApi.setCosmetic(_c.activeId ?? '', _s.cosmeticCleanup).then((_) {}, onError: (Object _) {});
      await GeckoApi.setAccessibility('').then((_) {}, onError: (Object _) {});
    }
    final homeIdentity = _c.activeId;
    if (homeIdentity != null) _homeHistory = GeckoApi.history(homeIdentity);
    if (mounted) setState(() { _booted = true; _showHome = true; });
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _returnedFromBackground = true;
      unawaited(GeckoApi.appState(foreground: false).then((_) {}, onError: (Object _) {}));
    } else if (state == AppLifecycleState.resumed) {
      if (_returnedFromBackground) {
        _returnedFromBackground = false;
        _urlFocus.unfocus();
        if (mounted) {
          setState(() => _showHome = true);
          _shownUrl = '';
          _urlCtl.clear();
        }
      }
      unawaited(() async {
        try {
          await GeckoApi.appState(foreground: true);
          await _c.refreshIdentities();
          final a = _c.active;
          if (a != null && !a.isLocked && _c.tabs.isEmpty) await _c.loadTabs();
        } catch (_) {
        }
      }());
    }
  }
  void _onSettingsChanged() {
    unawaited(GeckoApi.setAccessibility('').then((_) {}, onError: (Object _) {}));
  }
  void _syncUrl() {
    final t = _c.selected;
    final u = _showHome ? '' : (t?.url ?? '');
    if (u != _shownUrl && !_urlFocus.hasFocus) {
      _shownUrl = u;
      _urlCtl.value = TextEditingValue(
        text: u,
        selection: TextSelection.collapsed(offset: u.length),
      );
    }
  }
  void _onToast() {
    final m = _c.toast.value;
    if (m == null || !mounted) return;
    _c.toast.value = null;
    _toast(m);
  }
  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 4)));
  }
  void _onSecurityWarning() {
    if (mounted) setState(() {});
  }
  bool _redirectDialogOpen = false;
  void _onRedirectWarning() {
    final warning = _c.redirectWarning.value;
    if (warning == null || !mounted || _redirectDialogOpen) return;
    _c.redirectWarning.value = null;
    _redirectDialogOpen = true;
    unawaited(_showRedirectWarning(warning).whenComplete(() => _redirectDialogOpen = false));
  }
  Future<void> _showRedirectWarning(Map<Object?, Object?> warning) async {
    final identityId = (warning['identityId'] ?? '').toString();
    final tabId = (warning['tabId'] ?? '').toString();
    final destination = (warning['url'] ?? '').toString();
    final from = (warning['from'] ?? 'current site').toString();
    final to = (warning['to'] ?? Uri.tryParse(destination)?.host ?? 'unknown site').toString();
    final reason = (warning['reason'] ?? '').toString();
    final phishing = reason.startsWith('Potential phishing site');
    if (identityId.isEmpty || tabId.isEmpty || destination.isEmpty || !destination.startsWith('https://')) return;
    final choice = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF111827),
          icon: const Icon(Icons.shield_outlined, color: Color(0xFFFBBF24), size: 34),
          title: Text(phishing ? 'Potential phishing site blocked' : 'Redirect stopped by Domain Lock',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(phishing
                ? 'GhostLeaf detected warning signs in this website address. The page was stopped before it could load.'
                : 'This page tried to move you to a different website automatically.',
                style: const TextStyle(color: Color(0xFFE5E7EB))),
            if (phishing) ...[
              const SizedBox(height: 10),
              Text(reason.replaceFirst('Potential phishing site blocked: ', ''),
                  style: const TextStyle(color: Color(0xFFFBBF24), fontSize: 12)),
            ],
            const SizedBox(height: 14),
            const Text('FROM', style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.bold)),
            SelectableText(from, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text('DESTINATION', style: TextStyle(color: Color(0xFFFBBF24), fontSize: 11, fontWeight: FontWeight.bold)),
            SelectableText(to, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text(phishing
                ? 'Proceed once allows only this exact URL one time. GhostLeaf will check later navigations again.'
                : 'Open once approves only this destination navigation. Domain Lock stays enabled for later redirects.',
                style: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 12)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Stay here', style: TextStyle(color: Color(0xFFE5E7EB)))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(phishing ? 'Proceed once' : 'Open once')),
          ],
        ),
    );
    if (choice == true && mounted && _c.activeId == identityId && _c.selectedTabId == tabId) {
      try {
        if (phishing) {
          await GeckoApi.approveNavigationOnce(identityId, tabId, destination);
        } else {
          await GeckoApi.navigate(identityId, tabId, destination);
        }
        await _c.loadTabs();
      } on NativeFailure catch (e) {
        _toast(e.toString());
      }
    }
  }
  Future<void> _submit(String text) async {
    _urlFocus.unfocus();
    final url = SecurityShield.normalizeUserInput(text, engine: _s.searchEngine, searxBase: _s.searxBase);
    if (mounted) setState(() => _showHome = false);
    await _c.navigateFromHome(url);
    final id = _c.activeId;
    if (id != null) unawaited(GeckoApi.touch(id).then((_) {}, onError: (Object _) {}));
  }
  Future<void> _home() async {
    _urlFocus.unfocus();
    final id = _c.activeId;
    if (id != null) _homeHistory = GeckoApi.history(id);
    if (mounted) {
      setState(() => _showHome = true);
      _shownUrl = '';
      _urlCtl.clear();
    }
  }
  Future<void> _navigateFromHome(String input) async {
    final url = SecurityShield.normalizeUserInput(input, engine: _s.searchEngine, searxBase: _s.searxBase);
    if (mounted) setState(() => _showHome = false);
    await _c.navigateFromHome(url);
  }
  void _focusSearch() {
    if (mounted) setState(() => _showHome = true);
    _urlFocus.requestFocus();
    _urlCtl.selection = TextSelection(baseOffset: 0, extentOffset: _urlCtl.text.length);
  }
  Future<void> _showMoreSheet() async {
    final actions = <(String, IconData, String)>[
      ('newTab', Icons.add_box_outlined, 'New tab'),
      ('bookmark', Icons.bookmark_add_outlined, 'Bookmark this page'),
      ('saveLater', Icons.bookmark_added_outlined, 'Save to reading list'),
      ('readingList', Icons.bookmark_added_outlined, 'Open reading list'),
      ('history', Icons.history, 'History'),
      ('downloads', Icons.download_outlined, 'Downloads and vault'),
      ('passwords', Icons.key_outlined, 'Password vault'),
      ('reader', Icons.chrome_reader_mode_outlined, 'Reader mode'),
      ('translate', Icons.translate, 'Translate page'),
      ('find', Icons.search, 'Find in page'),
      ('desktop', Icons.desktop_windows_outlined, 'Toggle desktop site'),
      ('copyLink', Icons.link, 'Copy page link'),
      ('report', Icons.shield_outlined, 'Site privacy report'),
      ('security', Icons.security, 'Security centre'),
      ('privacy', Icons.privacy_tip_outlined, 'Privacy centre'),
      ('settings', Icons.settings_outlined, 'Settings'),
      ('exit', Icons.exit_to_app, 'Exit GhostLeaf'),
    ];
    final dark = Theme.of(context).brightness == Brightness.dark;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBar,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.88),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(8, 4, 8, 10),
                child: Row(children: [
                  Expanded(child: Text('More', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                  Text('All actions', style: TextStyle(fontSize: 11, color: Colors.grey)),
                ]),
              ),
              Flexible(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 5,
                  crossAxisSpacing: 7,
                  childAspectRatio: 2.85,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (final action in actions)
                      Material(
                        color: dark ? const Color(0xFF1F2937) : const Color(0xFFFFFFFF),
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            Navigator.pop(ctx);
                            unawaited(_menu(action.$1));
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            child: Row(children: [
                              Icon(action.$2, size: 18, color: action.$1 == 'exit' ? Colors.redAccent : kGreen),
                              const SizedBox(width: 7),
                              Expanded(child: Text(
                                action.$3,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                                  color: action.$1 == 'exit' ? Colors.redAccent : null),
                              )),
                            ]),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
  Future<void> _tabAction(Future<void> Function(String id, String tab) f) async {
    final id = _c.activeId;
    final t = _c.selectedTabId;
    if (id == null || t == null) return;
    try {
      await f(id, t);
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  void _onOffer() {
    final o = _c.downloadOffer.value;
    if (o == null || !mounted) return;
    _c.downloadOffer.value = null;
    unawaited(_askDownload(o));
  }
  Future<void> _askDownload(Map<Object?, Object?> o) async {
    final name = (o['name'] ?? 'download').toString();
    final mime = (o['mime'] ?? '').toString();
    final len = (o['length'] as num?)?.toInt() ?? -1;
    final url = Uri.tryParse((o['url'] ?? '').toString());
    final identity = (o['identityId'] ?? '').toString();
    final token = (o['token'] ?? '').toString();
    if (identity.isEmpty || token.isEmpty || url == null ||
        (url.scheme != 'https' && url.scheme != 'http')) {
      await _c.declineDownload(o);
      _toast('This download offer is invalid or has expired.');
      return;
    }
    final risk = RiskAnalyzer.assess(name, mime.isEmpty ? null : mime);
    if (widget.settings.blockRiskyDownloads && risk.level == RiskLevel.high) {
      await _c.declineDownload(o);
      _toast('Blocked a high-risk download. You can change this in Settings.');
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Download file?'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('${url.host}${len > 0 ? '  ·  ${_size(len)}' : ''}', style: const TextStyle(color: Colors.white60, fontSize: 12)),
          if (risk.level != RiskLevel.low) Padding(padding: const EdgeInsets.only(top: 8), child: Text('⚠ ${risk.note}', style: const TextStyle(color: Colors.orange))),
          const SizedBox(height: 8),
          const Text('The file is encrypted into the vault. Nothing is saved to shared storage.', style: TextStyle(fontSize: 11, color: Colors.white54)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, 'no'), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'download'), child: const Text('Download securely')),
        ],
      ),
    );
    if (!mounted) {
      await _c.declineDownload(o);
      return;
    }
    if (choice == 'download') {
      final started = await _c.acceptDownload(o);
      if (started) _toast('Added to downloads');
    } else {
      await _c.declineDownload(o);
    }
  }
  String _size(int b) {
    if (b >= 1 << 30) return '${(b / (1 << 30)).toStringAsFixed(1)} GB';
    if (b >= 1 << 20) return '${(b / (1 << 20)).toStringAsFixed(1)} MB';
    return '${math.max(1, b ~/ 1024)} KB';
  }
  Future<void> _reader() async {
    final id = _c.activeId;
    final t = _c.selectedTabId;
    if (id == null || t == null) return;
    try {
      final res = await GeckoApi.pageTool(id, t, 'reader');
      final list = res['blocks'];
      final blocks = <ReaderBlock>[
        if (list is List)
          for (final b in list)
            if (b is Map) ReaderBlock((b['t'] ?? 'P').toString(), (b['x'] ?? '').toString()),
      ];
      if (blocks.isEmpty) return _toast('No readable article found on this page');
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReaderScreen(title: (res['title'] ?? '').toString(), blocks: blocks)));
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _translatePage() async {
    final tab = _c.selected;
    if (tab == null || tab.url.isEmpty) return _toast('Open a webpage first');
    final page = Uri.tryParse(tab.url);
    if (page == null || !page.hasScheme || !{'http', 'https'}.contains(page.scheme)) {
      return _toast('This page cannot be translated');
    }
    const languages = <(String, String)>[
      ('Hindi', 'hi'), ('English', 'en'), ('Bengali', 'bn'), ('Tamil', 'ta'),
      ('Telugu', 'te'), ('Marathi', 'mr'), ('Gujarati', 'gu'), ('Kannada', 'kn'),
      ('Malayalam', 'ml'), ('Punjabi', 'pa'), ('Urdu', 'ur'),
      ('French', 'fr'), ('German', 'de'), ('Spanish', 'es'), ('Japanese', 'ja'),
    ];
    final target = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: kBar,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Translate page', style: TextStyle(fontWeight: FontWeight.bold))),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('The page URL will be sent to Google Translate. Choose a language.',
                  style: TextStyle(color: Colors.white60, fontSize: 12)),
            ),
            for (final language in languages)
              ListTile(
                leading: const Icon(Icons.translate),
                title: Text(language.$1),
                onTap: () => Navigator.pop(ctx, language.$2),
              ),
          ],
        ),
      ),
    );
    if (target == null || !mounted) return;
    final translated = Uri.https('translate.google.com', '/translate', {
      'sl': 'auto',
      'tl': target,
      'u': page.toString(),
    }).toString();
    await _navigateFromHome(translated);
  }
  Future<void> _findPage(String query, {bool backward = false}) async {
    final id = _c.activeId;
    final tab = _c.selected;
    if (id == null || tab == null) return _toast('Open a webpage first');
    try {
      final found = await GeckoApi.findPage(id, tab.id, query, backward: backward);
      if (query.isNotEmpty) _toast(found ? 'Match found' : 'No further match');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _findInPage() async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Find in page'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(hintText: 'Search this page'),
          onSubmitted: (value) => unawaited(_findPage(value)),
        ),
        actions: [
          TextButton(onPressed: () => unawaited(_findPage('')), child: const Text('Clear')),
          TextButton(onPressed: () => unawaited(_findPage(controller.text, backward: true)), child: const Text('Previous')),
          FilledButton(onPressed: () => unawaited(_findPage(controller.text)), child: const Text('Next')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
    controller.dispose();
  }
  Future<void> _toggleDesktopSite() async {
    final id = _c.activeId;
    final tab = _c.selected;
    if (id == null || tab == null || tab.url.isEmpty) return _toast('Open a webpage first');
    try {
      final enabled = await GeckoApi.toggleDesktopMode(id, tab.id);
      _toast(enabled ? 'Desktop site requested. Reloading page…' : 'Mobile site requested. Reloading page…');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _copyPageLink() async {
    final url = _c.selected?.url ?? '';
    if (url.isEmpty) return _toast('Open a webpage first');
    await Clipboard.setData(ClipboardData(text: url));
    _toast('Page link copied');
  }
  Future<void> _report() async {
    final id = _c.activeId;
    final tab = _c.selected;
    if (id == null || tab == null) return;
    final host = tab.host;
    if (host.isEmpty) return _toast('Open a page first');
    var hosts = <String>{};
    var cookies = 0;
    try {
      final res = await GeckoApi.pageTool(id, tab.id, 'report');
      final h = res['hosts'];
      if (h is List) hosts = {for (final x in h) x.toString()};
      cookies = (res['cookies'] as num?)?.toInt() ?? 0;
    } on NativeFailure {
    }
    final base = SecurityShield.baseDomain(host);
    final third = hosts.where((h) => h.isNotEmpty && SecurityShield.baseDomain(h) != base).toSet();
    final trackers = third.where(SecurityShield.isTrackerOrAdHost).length;
    final verdict = ThreatHeuristics.assess(host);
    var score = 100;
    score -= math.min(40, third.length * 4);
    score -= math.min(45, trackers * 15);
    score -= math.min(10, cookies);
    if (!tab.url.startsWith('https://')) score -= 50;
    if (verdict.suspicious) score -= 30;
    score = math.max(0, score);
    final report = SiteReport(
      host: host,
      score: score,
      grade: SiteReport.gradeFor(score),
      thirdParties: third.length,
      trackerHits: trackers,
      blockedByEngine: tab.blocked,
      cookies: cookies,
      notes: verdict.reasons,
    );
    if (!mounted) return;
    await showModalBottomSheet<void>(context: context, builder: (_) => SiteReportSheet(report: report));
  }
  Future<void> _bookmarkThis() async {
    final id = _c.activeId;
    final t = _c.selected;
    if (id == null || t == null || t.url.isEmpty) return;
    try {
      await GeckoApi.addBookmark(id, t.url, t.title);
      _toast('Bookmarked in ${_c.active?.name ?? 'this identity'}');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _openBookmarks() async {
    final id = _c.activeId;
    if (id == null) return;
    final url = await Navigator.of(context).push<String>(MaterialPageRoute<String>(builder: (_) => BookmarksScreen(identityId: id, title: 'Bookmarks: ${_c.active?.name ?? ''}')));
    if (url != null) {
      if (mounted) setState(() => _showHome = false);
      if (_c.selectedTabId == null) await _c.newTab(url: url); else await _c.go(url);
    }
  }
  Future<void> _saveForLater() async {
    final id = _c.activeId;
    final t = _c.selected;
    if (id == null || t == null || t.url.isEmpty) return _toast('Open a webpage first');
    try {
      await GeckoApi.saveReadingItem(id, t.url, t.title);
      _toast('Saved to Reading List');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _openReadingList() async {
    final id = _c.activeId;
    if (id == null) return;
    final url = await Navigator.of(context).push<String>(MaterialPageRoute<String>(
      builder: (_) => ReadingListScreen(identityId: id, title: 'Reading List: ${_c.active?.name ?? ''}')));
    if (url != null) {
      if (mounted) setState(() => _showHome = false);
      if (_c.selectedTabId == null) await _c.newTab(url: url); else await _c.go(url);
    }
  }
  Future<void> _openHistory() async {
    final id = _c.activeId;
    if (id == null) return;
    final url = await Navigator.of(context).push<String>(MaterialPageRoute<String>(builder: (_) => HistoryScreen(identityId: id, title: 'History: ${_c.active?.name ?? ''}')));
    if (url != null) {
      if (mounted) setState(() => _showHome = false);
      if (_c.selectedTabId == null) await _c.newTab(url: url); else await _c.go(url);
    }
  }
  Future<bool> _authForVault() async {
    if (!_c.credential && !_c.biometric) return true;
    try {
      return await GeckoApi.authenticate('Open the password vault');
    } on NativeFailure {
      return false;
    }
  }
  Future<void> _openPasswords() async {
    if (!await _authForVault()) return;
    if (!mounted) return;
    final host = _c.selected?.host ?? '';
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PasswordsScreen(store: _passwords, currentHost: host)));
    _passwords.forget();
  }
  Future<void> _openDownloads() async {
    if (!await _authForVault()) return;
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DownloadsScreen(manager: _downloads)));
  }
  Future<void> _closeOtherTabs(String keepId) async {
    final identityId = _c.activeId;
    if (identityId == null) return;
    final targets = List<TabInfo>.from(_c.tabs.where((tab) => tab.id != keepId));
    for (final tab in targets) {
      await GeckoApi.closeTab(identityId, tab.id);
    }
    await _c.loadTabs();
    if (_c.tabs.any((tab) => tab.id == keepId)) await _c.selectTab(keepId);
    if (mounted) setState(() => _showHome = false);
  }
  Future<void> _closeAllTabs() async {
    final identityId = _c.activeId;
    if (identityId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Close all tabs?'),
        content: Text('Close all ${_c.tabs.length} tabs in ${_c.active?.name ?? 'this identity'}? Other identities are not affected.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Close all')),
        ],
      ),
    );
    if (confirmed != true) return;
    for (final tab in List<TabInfo>.from(_c.tabs)) {
      await GeckoApi.closeTab(identityId, tab.id);
    }
    await _c.loadTabs();
    if (mounted) setState(() => _showHome = true);
  }
  Future<void> _showTabActions(TabInfo tab) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: kBar,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(tab.label, maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: Text(tab.host)),
          ListTile(leading: const Icon(Icons.open_in_browser), title: const Text('Switch to tab'), onTap: () => Navigator.pop(ctx, 'select')),
          ListTile(leading: Icon(tab.pinned ? Icons.push_pin : Icons.push_pin_outlined), title: Text(tab.pinned ? 'Unpin tab' : 'Pin tab'), onTap: () => Navigator.pop(ctx, 'pin')),
          ListTile(leading: const Icon(Icons.tab_unselected), title: const Text('Close other tabs'), onTap: () => Navigator.pop(ctx, 'others')),
          ListTile(leading: const Icon(Icons.close), title: const Text('Close tab'), onTap: () => Navigator.pop(ctx, 'close')),
        ]),
      ),
    );
    final id = _c.activeId;
    if (id == null || !mounted) return;
    if (choice == 'select') {
      setState(() => _showHome = false);
      await _c.selectTab(tab.id);
    } else if (choice == 'pin') {
      await GeckoApi.pinTab(id, tab.id, !tab.pinned);
      await _c.loadTabs();
    } else if (choice == 'others') {
      await _closeOtherTabs(tab.id);
    } else if (choice == 'close') {
      await _c.closeTab(tab.id);
    }
  }
  Future<void> _showTabs() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBar,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        maxChildSize: 0.96,
        builder: (ctx, scroll) => ListenableBuilder(
          listenable: _c,
          builder: (ctx, _) => ListView(controller: scroll, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Column(children: [
                Row(children: [
                  Expanded(child: Text('Tabs · ${_c.active?.name ?? ''}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      unawaited(_c.newTab());
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('New tab'),
                  ),
                ]),
                Row(children: [
                  TextButton(onPressed: _c.selectedTabId == null || _c.tabs.length < 2 ? null : () => unawaited(_closeOtherTabs(_c.selectedTabId!)), child: const Text('Close others')),
                  const Spacer(),
                  TextButton(onPressed: _c.tabs.isEmpty ? null : () {
                    Navigator.pop(ctx);
                    unawaited(_closeAllTabs());
                  }, child: const Text('Close all')),
                ]),
              ]),
            ),
            if (_c.tabs.isEmpty)
              const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No open tabs. Create a new tab to start browsing.'))),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.18,
              children: [
                for (final t in _c.tabs)
                  Card(
                    color: t.id == _c.selectedTabId ? const Color(0xFF1D3432) : kCard,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        Navigator.pop(ctx);
                        if (mounted) setState(() => _showHome = false);
                        unawaited(_c.selectTab(t.id));
                      },
                      onLongPress: () {
                        Navigator.pop(ctx);
                        unawaited(_showTabActions(t));
                      },
                      child: Stack(children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Icon(ThreatHeuristics.isBankingHost(t.host) ? Icons.account_balance : (t.pinned ? Icons.push_pin : Icons.public), color: kGreen, size: 22),
                            const Spacer(),
                            Text(t.label, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 3),
                            Text(t.host, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white54)),
                          ]),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: IconButton(
                            tooltip: 'Close tab',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => unawaited(_c.closeTab(t.id)),
                          ),
                        ),
                        if (t.loading)
                          const Positioned(left: 0, right: 0, bottom: 0, child: LinearProgressIndicator(minHeight: 2)),
                      ]),
                    ),
                  ),
              ],
            ),
          ]),
        ),
      ),
    );
  }
  Future<void> _menu(String v) async {
    switch (v) {
      case 'newTab':
        return _c.newTab();
      case 'bookmark':
        return _bookmarkThis();
      case 'bookmarks':
        return _openBookmarks();
      case 'saveLater':
        return _saveForLater();
      case 'readingList':
        return _openReadingList();
      case 'history':
        return _openHistory();
      case 'reader':
        return _reader();
      case 'translate':
        return _translatePage();
      case 'find':
        return _findInPage();
      case 'desktop':
        return _toggleDesktopSite();
      case 'copyLink':
        return _copyPageLink();
      case 'report':
        return _report();
      case 'downloads':
        return _openDownloads();
      case 'passwords':
        return _openPasswords();
      case 'security':
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SecurityCenterScreen(controller: _c, settings: _s)));
        return;
      case 'privacy':
        await Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => PrivacyScreen(stats: _stats, settings: _s, integrity: _integrity, identity: _c.active, biometric: _c.biometric || _c.credential)));
        return;
      case 'settings':
        final settingsIdentity = _c.activeId;
        if (settingsIdentity == null) return;
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SettingsScreen(settings: _s, identityId: settingsIdentity)));
        if (mounted) setState(() {});
        unawaited(GeckoApi.setCosmetic(_c.activeId ?? '', _s.cosmeticCleanup).then((_) {}, onError: (Object _) {}));
        return;
      case 'lock':
        final id = _c.activeId;
        if (id != null) await GeckoApi.lock(id);
        return;
      case 'exit':
        await _exitApp();
        return;
    }
  }
  Future<void> _quickPanic() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quick Panic'),
        content: Text(_s.panicWipesVault
          ? 'This will destroy all temporary identities, lock every permanent identity, cancel active downloads, and permanently erase the encrypted download vault.'
          : 'This will destroy all temporary identities, lock every permanent identity, and cancel active downloads. Permanent identity data and saved vault downloads will be kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm panic'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final authenticated = await GeckoApi.authenticate('Confirm Quick Panic');
      if (!authenticated || !mounted) {
        _toast('Quick Panic cancelled: device authentication was not completed.');
        return;
      }
      await _downloads.cancelAll();
      await GeckoApi.panic('quick', wipeVault: _s.panicWipesVault);
      _stats.bump(wipe: 1);
      await _c.refreshIdentities();
      final current = _c.activeId;
      if (current == null || _c.identities.every((i) => i.id != current)) {
        if (_c.identities.isNotEmpty) await _c.switchTo(_c.identities.first.id);
      } else {
        await _c.loadTabs();
      }
      _toast('Quick Panic complete. Temporary identities removed; permanent identities are locked. Unlock an identity to continue.');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    } catch (e) {
      _toast('Quick Panic failed: $e');
    }
  }
  Future<void> _exitApp() async {
    // Back can be delivered more than once while the confirmation dialog is opening.
    // Keep one exit transaction active so duplicate dialogs cannot race each other.
    if (_exitDialogOpen || !mounted) return;
    _exitDialogOpen = true;
    try {
      final leave = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Exit GhostLeaf?'),
          content: const Text('Open tabs will be saved according to their identity settings.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Exit')),
          ],
        ),
      );
      if (leave != true || !mounted) return;
      _urlFocus.unfocus();
      setState(() {
        _showHome = true;
        _shownUrl = '';
        _urlCtl.clear();
      });
      try {
        await GeckoApi.appState(foreground: false);
      } catch (e) {
        if (mounted) _toast('Could not save tabs before exit: $e');
        return;
      }
      if (mounted) SystemNavigator.pop();
    } finally {
      _exitDialogOpen = false;
    }
  }
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = const [
      Color(0xFF10B981), Color(0xFF3B82F6), Color(0xFF8B5CF6),
      Color(0xFFEC4899), Color(0xFFF59E0B), Color(0xFF34D399),
      Color(0xFFFB7185), Color(0xFF6366F1), Color(0xFF14B8A6),
    ][_s.accentColor.clamp(0, 8).toInt()];
    kBar = dark ? const Color(0xFF111827) : const Color(0xFFE8EDF2);
    kCard = dark ? const Color(0xFF1F2937) : const Color(0xFFFFFFFF);
    kGreen = accent;
    if (!_booted) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_integrity.compromised && _s.strictIntegrity) {
      return IntegrityBlockedScreen(report: _integrity, onExit: () => SystemNavigator.pop());
    }
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        if (_c.fatal != null) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.orange),
                  const SizedBox(height: 12),
                  const Text('The browser engine could not start', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(_c.fatal!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: () {
                    _c.fatal = null;
                    unawaited(_c.start());
                  }, child: const Text('Try again')),
                ]),
              ),
            ),
          );
        }
        final a = _c.active;
        final t = _c.selected;
        final verdict = t == null ? ThreatVerdict.clean : ThreatHeuristics.assess(t.host);
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            final homeUrl = SecurityShield.homeFor(_s.searchEngine, searxBase: _s.searxBase);
            // The Home screen is a browser UI state, not a navigation entry in Gecko history.
            // Pressing Back from Home must exit even when the selected tab still holds a prior page.
            if (_showHome || (t != null && t.url == homeUrl)) {
              unawaited(_exitApp());
            } else if (t != null && t.canBack) {
              unawaited(_tabAction(GeckoApi.back));
            } else if (_c.tabs.length > 1 && t != null) {
              unawaited(_c.closeTab(t.id));
            } else {
              unawaited(_exitApp());
            }
          },
          child: Scaffold(
            resizeToAvoidBottomInset: true,
            body: SafeArea(
              child: Column(children: [
                _topBar(a, t),
                if (_c.securityWarning.value != null)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFF7F1D1D),
                    padding: const EdgeInsets.fromLTRB(12, 9, 4, 9),
                    child: Row(children: [
                      const Icon(Icons.shield_outlined, color: Color(0xFFFCA5A5), size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_c.securityWarning.value!, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))),
                      IconButton(tooltip: 'Dismiss warning', visualDensity: VisualDensity.compact, onPressed: () => _c.securityWarning.value = null, icon: const Icon(Icons.close, color: Colors.white70, size: 18)),
                    ]),
                  ),
                if (_s.bankingOnlyMode)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFF064E3B),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    child: const Row(children: [
                      Icon(Icons.account_balance, color: Color(0xFF6EE7B7), size: 17),
                      SizedBox(width: 8),
                      Expanded(child: Text('BANKING-ONLY MODE ACTIVE · Only approved financial sites can open', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700))),
                    ]),
                  ),
                if (t != null && t.loading) LinearProgressIndicator(value: t.progress > 0 ? t.progress / 100 : null, minHeight: 2, color: kGreen),
                if (verdict.suspicious)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFF451A03),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFFBBF24), size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text('POSSIBLE LOOK-ALIKE SITE\n${verdict.reasons.join('; ')}',
                          style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600))),
                    ]),
                  ),
                Expanded(child: _body(a, t)),
                _bottomBar(a, t),
              ]),
            ),
          ),
        );
      },
    );
  }
  Widget _body(IdentityInfo? a, TabInfo? t) {
    if (a == null) return const Center(child: CircularProgressIndicator());
    if (a.isLocked) return IdentityLockedView(key: ValueKey<String>('lock-${a.id}'), controller: _c, identity: a);
    if (_showHome) return _homeDashboard(a, t);
    if (t == null) return const Center(child: CircularProgressIndicator());
    return GeckoSurface(identityId: a.id, tabId: t.id);
  }
  Widget _homeDashboard(IdentityInfo identity, TabInfo? tab) {
    final secure = tab?.secure ?? false;
    final compact = _s.compactMode;
    final gap = compact ? 12.0 : 20.0;
    return ListView(
      padding: EdgeInsets.fromLTRB(compact ? 14 : 20, compact ? 16 : 28, compact ? 14 : 20, 24),
      children: [
        SizedBox(height: compact ? 2 : 10),
        const Center(child: Icon(Icons.eco, size: 42, color: Color(0xFF5EEAD4))),
        const SizedBox(height: 8),
        const Center(child: Text('GhostLeaf', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: 0.4))),
        const Center(child: Text('Private browsing, on your terms', style: TextStyle(color: Colors.white60, fontSize: 12))),
        SizedBox(height: gap),
        Card(color: kCard, child: ListTile(
          leading: Icon(Icons.shield_outlined, color: secure ? kGreen : Colors.white54, size: 28),
          title: Text(secure ? 'Secure connection' : 'Security overview'),
          subtitle: Text('${tab?.blocked ?? 0} trackers blocked · ${identity.name} identity'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => unawaited(_menu('security')),
        )),
        SizedBox(height: gap),
        const Text('Quick access', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final site in const <(String, String, IconData)>[
            ('DuckDuckGo', 'https://duckduckgo.com', Icons.search),
            ('YouTube', 'https://www.youtube.com', Icons.play_circle_outline),
            ('Wikipedia', 'https://www.wikipedia.org', Icons.menu_book_outlined),
            ('GitHub', 'https://github.com', Icons.code),
          ])
            ActionChip(avatar: Icon(site.$3, size: 18), label: Text(site.$1), onPressed: () => unawaited(_navigateFromHome(site.$2))),
        ]),
        if (_s.showLibrary) ...[
          SizedBox(height: gap),
          const Text('Your library', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Card(color: kCard, child: Column(children: [
            ListTile(leading: const Icon(Icons.bookmarks_outlined), title: const Text('Bookmarks'), trailing: const Icon(Icons.chevron_right), onTap: _openBookmarks),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.bookmark_added_outlined), title: const Text('Reading List'), trailing: const Icon(Icons.chevron_right), onTap: _openReadingList),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.download_outlined), title: const Text('Downloads'), trailing: const Icon(Icons.chevron_right), onTap: _openDownloads),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.history), title: const Text('History'), trailing: const Icon(Icons.chevron_right), onTap: _openHistory),
          ])),
        ],
        if (_s.showRecentlyVisited) ...[
          SizedBox(height: gap),
          Row(children: [
            const Expanded(child: Text('Recently visited', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
            TextButton(onPressed: _openHistory, child: const Text('See all')),
          ]),
          FutureBuilder<List<Map<Object?, Object?>>>(future: _homeHistory, builder: (context, snapshot) {
            final rows = snapshot.data ?? const <Map<Object?, Object?>>[];
            if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
            if (rows.isEmpty) return const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Text('Your recent sites will appear here when history is enabled.', style: TextStyle(color: Colors.white54)));
            return Card(color: kCard, child: Column(children: [
              for (final row in rows.take(5))
                ListTile(dense: true, leading: const Icon(Icons.public, size: 19),
                  title: Text((row['title'] ?? row['url'] ?? 'Website').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text((row['url'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => unawaited(_navigateFromHome((row['url'] ?? '').toString()))),
            ]));
          }),
        ],
      ],
    );
  }
  Widget _topBar(IdentityInfo? a, TabInfo? t) {
    return Container(
      color: kBar,
      padding: const EdgeInsets.fromLTRB(6, 4, 2, 4),
      child: Row(children: [
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => showIdentitySwitcher(context, _c),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: a == null ? const Icon(Icons.person) : IdentityAvatar(identity: a, size: 34),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: TextField(
            controller: _urlCtl,
            focusNode: _urlFocus,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.go,
            style: const TextStyle(fontSize: 14),
            onSubmitted: _submit,
            onTap: () => _urlCtl.selection = TextSelection(baseOffset: 0, extentOffset: _urlCtl.text.length),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: kCard,
              hintText: 'Search or enter address',
              prefixIcon: Icon(t != null && t.secure ? Icons.lock : Icons.lock_open, size: 16, color: t != null && t.secure ? kGreen : Colors.white38),
              prefixIconConstraints: const BoxConstraints(minWidth: 32),
              suffixIcon: t == null || _showHome ? null : IconButton(tooltip: t.loading ? 'Stop loading' : 'Refresh', visualDensity: VisualDensity.compact, icon: Icon(t.loading ? Icons.close : Icons.refresh, size: 19), onPressed: a == null || a.isLocked ? null : () => _tabAction(t.loading ? GeckoApi.stop : GeckoApi.reload)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            ),
          ),
        ),
        if (t != null && t.blocked > 0)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Tooltip(message: '${t.blocked} trackers blocked', child: Chip(avatar: Icon(Icons.shield, size: 14, color: kGreen), label: Text('${t.blocked}', style: const TextStyle(fontSize: 11)), visualDensity: VisualDensity.compact, padding: EdgeInsets.zero)),
          ),
        IconButton(icon: const Icon(Icons.exit_to_app, size: 21), tooltip: 'Exit GhostLeaf', onPressed: _exitApp),
        IconButton(icon: const Icon(Icons.local_fire_department, color: Color(0xFFEF4444), size: 22), tooltip: 'Quick panic', onPressed: _quickPanic),
      ]),
    );
  }
  Widget _bottomBar(IdentityInfo? a, TabInfo? t) {
    final locked = a == null || a.isLocked;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: kBar,
        border: Border(top: BorderSide(color: dark ? Colors.white10 : const Color(0xFFD5DCE5))),
      ),
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        _navItem(Icons.home_outlined, 'Home', _showHome, _home),
        _navItem(Icons.bookmarks_outlined, 'Bookmarks', false, _openBookmarks, disabled: locked),
        _navItem(Icons.search, 'Search', false, _focusSearch, disabled: locked),
        _navItem(Icons.tab, 'Tabs ${_c.tabs.length}', false, _showTabs, disabled: locked),
        _navItem(Icons.more_horiz, 'More', false, _showMoreSheet),
      ]),
    );
  }
  Widget _navItem(IconData icon, String label, bool selected, VoidCallback action, {bool disabled = false}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final inactive = dark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final disabledColor = dark ? const Color(0xFF64748B) : const Color(0xFF94A3B8);
    return Expanded(
      child: InkWell(
        onTap: disabled ? null : action,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 21, color: disabled ? disabledColor : selected ? kGreen : inactive),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 10, fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: disabled ? disabledColor : selected ? kGreen : inactive)),
          ]),
        ),
      ),
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/ui/gecko_view.dart)"
cat > lib/ui/gecko_view.dart <<'GHOSTLEAF_EOF'
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
class GeckoSurface extends StatelessWidget {
  const GeckoSurface({super.key, required this.identityId, required this.tabId});
  final String identityId;
  final String tabId;
  static const String viewType = 'ghostleaf/gecko';
  @override
  Widget build(BuildContext context) {
    return PlatformViewLink(
      key: ValueKey<String>('$identityId/$tabId'),
      viewType: viewType,
      surfaceFactory: (BuildContext context, PlatformViewController controller) {
        return AndroidViewSurface(
          controller: controller as AndroidViewController,
          gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
            Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
          },
          hitTestBehavior: PlatformViewHitTestBehavior.opaque,
        );
      },
      onCreatePlatformView: (PlatformViewCreationParams params) {
        return PlatformViewsService.initExpensiveAndroidView(
          id: params.id,
          viewType: viewType,
          layoutDirection: TextDirection.ltr,
          creationParams: <String, Object?>{'identityId': identityId, 'tabId': tabId},
          creationParamsCodec: const StandardMessageCodec(),
          onFocus: () => params.onFocusChanged(true),
        )
          ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
          ..create();
      },
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/ui/identity_screens.dart)"
cat > lib/ui/identity_screens.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'package:flutter/material.dart';
import '../services/gecko_api.dart';
import '../services/identity_controller.dart';
import '../services/settings_store.dart';
import 'screens.dart';
const Map<String, IconData> kIdentityIcons = {
  'person': Icons.person,
  'work': Icons.work,
  'shopping': Icons.shopping_bag,
  'bank': Icons.account_balance,
  'game': Icons.sports_esports,
  'school': Icons.school,
  'shield': Icons.shield,
  'bolt': Icons.bolt,
};
const List<int> kIdentityColors = [0x10B981, 0x3B82F6, 0xF59E0B, 0xEF4444, 0x8B5CF6, 0xEC4899, 0x14B8A6, 0x64748B];
const Map<String, String> kClosePolicies = {
  'manual': 'Only when I delete it',
  'lastTab': 'When its last tab closes',
  'appExit': 'When the app exits',
  'inactivity': 'After a period of inactivity',
  'oneTime': 'One-time: when I leave it',
};
IconData iconFor(IdentityInfo i) => i.temporary ? Icons.timer_outlined : (kIdentityIcons[i.icon] ?? Icons.person);
class IdentityAvatar extends StatelessWidget {
  const IdentityAvatar({super.key, required this.identity, this.size = 36});
  final IdentityInfo identity;
  final double size;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: identity.tint.withValues(alpha: 0.25), shape: BoxShape.circle, border: Border.all(color: identity.tint, width: 2)),
      child: Icon(iconFor(identity), size: size * 0.55, color: identity.tint),
    );
  }
}
String _plain(Object e) => e is NativeFailure ? e.toString() : 'Something went wrong';
void _say(BuildContext context, String m) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
}
Future<void> showIdentitySwitcher(BuildContext context, IdentityController c) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kBar,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => ListenableBuilder(
        listenable: c,
        builder: (ctx, _) => ListView(controller: scroll, children: [
          const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text('Identities', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Each identity is a separate browser: its own cookies, storage, history, tabs and permissions.',
                style: TextStyle(fontSize: 12, color: Colors.white60)),
          ),
          for (final i in c.identities)
            ListTile(
              leading: IdentityAvatar(identity: i),
              title: Row(children: [
                Flexible(child: Text(i.name, overflow: TextOverflow.ellipsis)),
                if (i.temporary) const Padding(padding: EdgeInsets.only(left: 6), child: Chip(label: Text('temporary', style: TextStyle(fontSize: 10)), visualDensity: VisualDensity.compact)),
                if (i.hasLock) Padding(padding: const EdgeInsets.only(left: 6), child: Icon(i.isLocked ? Icons.lock : Icons.lock_open, size: 16, color: Colors.white54)),
              ]),
              subtitle: Text('${i.tabCount} tab${i.tabCount == 1 ? '' : 's'}${i.id == c.activeId ? ' · current' : ''}', style: const TextStyle(fontSize: 12)),
              selected: i.id == c.activeId,
              onTap: () async {
                Navigator.pop(ctx);
                await _switch(context, c, i);
              },
              trailing: PopupMenuButton<String>(
                onSelected: (v) => _menu(context, c, i, v),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  const PopupMenuItem(value: 'lock', child: Text('Lock settings')),
                  if (i.hasLock && !i.isLocked) const PopupMenuItem(value: 'lockNow', child: Text('Lock now')),
                  const PopupMenuItem(value: 'perms', child: Text('Site permissions')),
                  const PopupMenuItem(value: 'clear', child: Text('Clear its data')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          const Divider(),
          ListTile(leading: Icon(Icons.add_circle_outline, color: kGreen), title: const Text('New permanent identity'), onTap: () {
            Navigator.pop(ctx);
            unawaited(showIdentityEditor(context, c, temporary: false));
          }),
          ListTile(leading: Icon(Icons.timer_outlined, color: kGreen), title: const Text('New temporary identity'), subtitle: const Text('Kept in memory only, destroyed by its policy'), onTap: () {
            Navigator.pop(ctx);
            unawaited(showIdentityEditor(context, c, temporary: true));
          }),
          const SizedBox(height: 24),
        ]),
      ),
    ),
  );
}
Future<void> _switch(BuildContext context, IdentityController c, IdentityInfo i) async {
  try {
    await c.switchTo(i.id);
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
  }
}
Future<void> _menu(BuildContext context, IdentityController c, IdentityInfo i, String v) async {
  try {
    switch (v) {
      case 'edit':
        await showIdentityEditor(context, c, edit: i);
        break;
      case 'lock':
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LockSettingsScreen(controller: c, identity: i)));
        break;
      case 'lockNow':
        await GeckoApi.lock(i.id);
        break;
      case 'perms':
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PermissionsScreen(identity: i)));
        break;
      case 'clear':
        await _confirmData(context, c, i);
        break;
      case 'delete':
        await _confirmDelete(context, c, i);
        break;
    }
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
  }
}
Future<String?> _typeToConfirm(BuildContext context, String title, String body, String phrase) {
  final ctl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(body),
        const SizedBox(height: 12),
        Text('Type "$phrase" to confirm.', style: const TextStyle(fontSize: 12, color: Colors.white60)),
        TextField(controller: ctl, autofocus: true),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text), child: const Text('Confirm')),
      ],
    ),
  );
}
Future<void> _confirmDelete(BuildContext context, IdentityController c, IdentityInfo i) async {
  String? typed;
  if (!i.temporary) {
    typed = await _typeToConfirm(context, 'Delete "${i.name}"?',
        'Its cookies, logins, tabs, history, bookmarks and permissions are destroyed. This cannot be undone.', i.name);
    if (typed == null) return;
  }
  try {
    await c.remove(i.id, confirm: typed);
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
  }
}
Future<void> _confirmData(BuildContext context, IdentityController c, IdentityInfo i) async {
  String? typed;
  if (!i.temporary) {
    typed = await _typeToConfirm(context, 'Clear data of "${i.name}"?', 'Closes its tabs and erases its cookies, storage, cache and history. The identity, its lock and its bookmarks stay.', i.name);
    if (typed == null) return;
  }
  Map<Object?, Object?> result = const <Object?, Object?>{};
  try {
    result = await GeckoApi.clearData(i.id, confirm: typed);
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
    return;
  } finally {
    if (i.id == c.activeId) {
      try { await c.loadTabs(); } catch (_) {}
    }
  }
  if (context.mounted) {
    final storage = result['geckoStorage'];
    _say(context, storage == 'clear_requested'
        ? 'History and tabs cleared. GeckoView storage cleanup was requested; completion cannot be confirmed.'
        : 'History and tabs cleared.');
  }
}
Future<void> showIdentityEditor(BuildContext context, IdentityController c, {IdentityInfo? edit, bool temporary = false}) async {
  final isTemp = edit?.temporary ?? temporary;
  final name = TextEditingController(text: edit?.name ?? '');
  var color = edit?.color ?? kIdentityColors[c.identities.length % kIdentityColors.length];
  var icon = edit?.icon ?? 'person';
  var policy = edit?.closePolicy ?? (isTemp ? 'appExit' : 'manual');
  var ttl = (edit?.ttlMinutes ?? 0) > 0 ? edit!.ttlMinutes : 30;
  var keepHistory = edit?.keepHistory ?? true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text(edit == null ? (isTemp ? 'New temporary identity' : 'New identity') : 'Edit identity'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: name, maxLength: 40, decoration: const InputDecoration(labelText: 'Name'), autofocus: edit == null),
            Wrap(spacing: 8, children: [
              for (final k in kIdentityColors)
                GestureDetector(
                  onTap: () => set(() => color = k),
                  child: CircleAvatar(radius: 14, backgroundColor: Color(0xFF000000 | k), child: color == k ? const Icon(Icons.check, size: 16, color: Colors.white) : null),
                ),
            ]),
            const SizedBox(height: 12),
            if (!isTemp)
              Wrap(spacing: 6, children: [
                for (final e in kIdentityIcons.entries)
                  ChoiceChip(label: Icon(e.value, size: 18), selected: icon == e.key, onSelected: (_) => set(() => icon = e.key)),
              ]),
            if (isTemp) ...[
              const Text('Destroy this identity', style: TextStyle(fontSize: 12, color: Colors.white60)),
              DropdownButton<String>(
                isExpanded: true,
                value: policy,
                items: [for (final e in kClosePolicies.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                onChanged: (v) => set(() => policy = v ?? policy),
              ),
              if (policy == 'inactivity')
                DropdownButton<int>(
                  isExpanded: true,
                  value: const [5, 15, 30, 60, 240].contains(ttl) ? ttl : 30,
                  items: [for (final m in const [5, 15, 30, 60, 240]) DropdownMenuItem(value: m, child: Text('After $m min idle'))],
                  onChanged: (v) => set(() => ttl = v ?? ttl),
                ),
              const Text('Temporary identities live in memory only: nothing about them is written to disk.', style: TextStyle(fontSize: 11, color: Colors.white54)),
            ] else
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Keep history'), value: keepHistory, onChanged: (v) => set(() => keepHistory = v)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(edit == null ? 'Create' : 'Save')),
        ],
      ),
    ),
  );
  if (ok != true) return;
  try {
    if (edit == null) {
      final i = await c.create(name: name.text, temporary: isTemp, color: color, closePolicy: policy, ttl: ttl);
      if (i != null) await c.switchTo(i.id);
    } else {
      await GeckoApi.updateIdentity(edit.id, name: name.text, color: color, icon: icon, keepHistory: keepHistory, closePolicy: isTemp ? policy : null, ttlMinutes: isTemp ? ttl : null);
      await c.refreshIdentities();
    }
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
  }
}
class LockSettingsScreen extends StatefulWidget {
  const LockSettingsScreen({super.key, required this.controller, required this.identity});
  final IdentityController controller;
  final IdentityInfo identity;
  @override
  State<LockSettingsScreen> createState() => _LockSettingsScreenState();
}
class _LockSettingsScreenState extends State<LockSettingsScreen> {
  late String _method = widget.identity.lockMethod;
  late bool _auto = widget.identity.autoLock;
  late int _secs = widget.identity.lockSeconds;
  late bool _reauth = widget.identity.reauthOnSwitch;
  final TextEditingController _pin = TextEditingController();
  bool _busy = false;
  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }
  Future<void> _save() async {
    if (_method == 'pin' && _pin.text.isEmpty && widget.identity.lockMethod != 'pin') {
      _say(context, 'Choose a PIN of at least 6 digits');
      return;
    }
    if (_method == 'pin' && _pin.text.isNotEmpty && _pin.text.length < 6) {
      _say(context, 'The PIN needs at least 6 characters');
      return;
    }
    setState(() => _busy = true);
    try {
      await GeckoApi.setLock(widget.identity.id,
          method: _method, pin: _pin.text.isEmpty ? null : _pin.text, autoLock: _auto, lockSeconds: _secs, reauth: _reauth);
      await widget.controller.refreshIdentities();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _say(context, _plain(e));
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text('Lock: ${widget.identity.name}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('This lock protects only this identity. Opening it, or its saved logins and history, needs the method below.',
            style: TextStyle(color: Colors.white70)),
        RadioGroup<String>(
          groupValue: _method,
          onChanged: (v) => setState(() => _method = v ?? _method),
          child: Column(children: [
            const RadioListTile<String>(title: Text('No lock'), value: 'none'),
            if (c.biometric || _method == 'biometric')
              const RadioListTile<String>(title: Text('Fingerprint / face'), subtitle: Text('Biometric only'), value: 'biometric'),
            if (c.credential || _method == 'device')
              const RadioListTile<String>(title: Text('Device screen lock'), subtitle: Text('Biometric, PIN, pattern or password of the phone'), value: 'device'),
            const RadioListTile<String>(title: Text('Separate PIN'), subtitle: Text('Its own PIN, with lockout after wrong tries'), value: 'pin'),
          ]),
        ),
        if (_method == 'pin')
          TextField(controller: _pin, obscureText: true, keyboardType: TextInputType.visiblePassword, decoration: InputDecoration(labelText: widget.identity.lockMethod == 'pin' ? 'New PIN (leave empty to keep)' : 'PIN (6+ characters)')),
        if (_method != 'none') ...[
          SwitchListTile(title: const Text('Auto-lock'), value: _auto, onChanged: (v) => setState(() => _auto = v)),
          if (_auto)
            ListTile(
              title: const Text('Lock after'),
              trailing: DropdownButton<int>(
                value: const [0, 30, 60, 300, 900].contains(_secs) ? _secs : 300,
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Leaving the app')),
                  DropdownMenuItem(value: 30, child: Text('30 seconds')),
                  DropdownMenuItem(value: 60, child: Text('1 minute')),
                  DropdownMenuItem(value: 300, child: Text('5 minutes')),
                  DropdownMenuItem(value: 900, child: Text('15 minutes')),
                ],
                onChanged: (v) => setState(() => _secs = v ?? _secs),
              ),
            ),
          SwitchListTile(title: const Text('Ask again when switching to it'), value: _reauth, onChanged: (v) => setState(() => _reauth = v)),
        ],
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _save, child: const Text('Save')),
      ]),
    );
  }
}
class IdentityLockedView extends StatefulWidget {
  const IdentityLockedView({super.key, required this.controller, required this.identity});
  final IdentityController controller;
  final IdentityInfo identity;
  @override
  State<IdentityLockedView> createState() => _IdentityLockedViewState();
}
class _IdentityLockedViewState extends State<IdentityLockedView> {
  final TextEditingController _pin = TextEditingController();
  String? _error;
  bool _busy = false;
  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }
  Future<void> _unlock() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.controller.unlock(widget.identity.id, pin: widget.identity.lockMethod == 'pin' ? _pin.text : null);
      _pin.clear();
    } on NativeFailure catch (e) {
      await widget.controller.refreshIdentities();
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    final i = widget.identity;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IdentityAvatar(identity: i, size: 64),
          const SizedBox(height: 12),
          Text('${i.name} is locked', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          if (i.lockMethod == 'pin')
            SizedBox(
              width: 240,
              child: TextField(controller: _pin, obscureText: true, textAlign: TextAlign.center, keyboardType: TextInputType.visiblePassword, onSubmitted: (_) => _unlock(), decoration: const InputDecoration(hintText: 'PIN')),
            ),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: Colors.orange))),
          const SizedBox(height: 16),
          FilledButton.icon(onPressed: _busy ? null : _unlock, icon: Icon(i.lockMethod == 'pin' ? Icons.lock_open : Icons.fingerprint), label: const Text('Unlock')),
          TextButton(onPressed: () => showIdentitySwitcher(context, widget.controller), child: const Text('Use another identity')),
        ]),
      ),
    );
  }
}
class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key, required this.identity});
  final IdentityInfo identity;
  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}
class _PermissionsScreenState extends State<PermissionsScreen> {
  List<Map<Object?, Object?>> _rows = const [];
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await GeckoApi.permissions(widget.identity.id);
      if (mounted) setState(() => _rows = r);
    } catch (e) {
      if (mounted) _say(context, _plain(e));
    }
    if (mounted) setState(() => _loading = false);
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text('Permissions: ${widget.identity.name}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No saved decisions. Sites are denied location, notifications and similar powers by default, and a decision here applies to this identity only.',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
                  ),
                )
              : ListView(children: [
                  for (final r in _rows)
                    ListTile(
                      title: Text(Uri.tryParse((r['origin'] ?? '').toString())?.host ?? (r['origin'] ?? '').toString()),
                      subtitle: Text('${r['perm']}: ${r['value'] == 1 ? 'allowed' : 'blocked'}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          try {
                            await GeckoApi.removePermission(widget.identity.id, (r['key'] ?? '').toString(), (r['perm'] ?? '').toString());
                            await _load();
                          } catch (e) {
                            if (context.mounted) _say(context, _plain(e));
                          }
                        },
                      ),
                    ),
                ]),
    );
  }
}
class SecurityCenterScreen extends StatefulWidget {
  const SecurityCenterScreen({super.key, required this.controller, required this.settings});
  final IdentityController controller;
  final AppSettings settings;
  @override
  State<SecurityCenterScreen> createState() => _SecurityCenterScreenState();
}
class _SecurityCenterScreenState extends State<SecurityCenterScreen> {
  List<Map<Object?, Object?>> _events = const [];
  List<Map<Object?, Object?>>? _tests;
  bool _testing = false;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await GeckoApi.securityEvents();
      if (mounted) setState(() => _events = r);
    } catch (_) {
    }
  }
  Future<void> _runTests() async {
    setState(() => _testing = true);
    try {
      final r = await GeckoApi.selfTest();
      if (mounted) setState(() => _tests = r);
    } catch (e) {
      if (mounted) _say(context, _plain(e));
    }
    if (mounted) {
      setState(() => _testing = false);
      unawaited(widget.controller.refreshIdentities());
      unawaited(_load());
    }
  }
  Future<void> _quickPanic() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quick Panic'),
        content: Text(widget.settings.panicWipesVault
            ? 'Destroys all temporary identities, locks every permanent identity, cancels active downloads, and permanently erases the encrypted download vault.'
            : 'Destroys all temporary identities, locks every permanent identity, and cancels active downloads. Permanent identity data and saved vault downloads are kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm panic'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final authenticated = await GeckoApi.authenticate('Confirm Quick Panic');
      if (!authenticated || !mounted) {
        _say(context, 'Quick Panic cancelled: device authentication was not completed.');
        return;
      }
      await widget.controller.downloads.cancelAll();
      await GeckoApi.panic('quick', wipeVault: widget.settings.panicWipesVault);
      await widget.controller.refreshIdentities();
      await widget.controller.loadTabs();
      unawaited(_load());
      if (mounted) _say(context, 'Quick Panic complete. Temporary identities removed; permanent identities are locked.');
    } catch (e) {
      if (mounted) _say(context, _plain(e));
    }
  }
  Future<void> _wipeAll() async {
    final typed = await _typeToConfirm(context, 'Erase everything?', widget.settings.panicWipesVault
        ? 'Deletes every identity and irreversibly destroys the encrypted download vault. This cannot be undone.'
        : 'Deletes every identity, including permanent ones, with all their logins, tabs, bookmarks and history. This cannot be undone.', 'WIPE EVERYTHING');
    if (typed == null) return;
    try {
      await widget.controller.downloads.cancelAll();
      await GeckoApi.panic('everything', confirm: typed, wipeVault: widget.settings.panicWipesVault);
      await widget.controller.start();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) _say(context, _plain(e));
    }
  }
  @override
  Widget build(BuildContext context) {
    String when(Object? ts) {
      final d = DateTime.fromMillisecondsSinceEpoch((ts as num?)?.toInt() ?? 0);
      String two(int n) => n.toString().padLeft(2, '0');
      return '${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
    }
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: const Text('Security centre')),
      body: ListView(children: [
        ListTile(leading: const Icon(Icons.bolt, color: Colors.orange), title: const Text('Quick panic'), subtitle: const Text('Temporary identities removed; storage cleanup is queued for retry. Permanent data is kept.'), onTap: _quickPanic),
        ListTile(leading: const Icon(Icons.delete_forever, color: Colors.redAccent), title: const Text('Erase everything'), subtitle: const Text('Requires typing a confirmation phrase'), onTap: _wipeAll),
        const Divider(),
        ListTile(
          leading: Icon(Icons.verified_user, color: kGreen),
          title: const Text('Run isolation tests'),
          subtitle: const Text('Creates throwaway identities and checks that they cannot reach each other'),
          trailing: _testing ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : null,
          onTap: _testing ? null : _runTests,
        ),
        if (_tests != null)
          for (final t in _tests!)
            ListTile(
              dense: true,
              leading: Icon(t['pass'] == true ? Icons.check_circle : Icons.error, color: t['pass'] == true ? kGreen : Colors.redAccent, size: 20),
              title: Text((t['name'] ?? '').toString()),
              subtitle: (t['detail'] ?? '').toString().isEmpty ? null : Text((t['detail'] ?? '').toString()),
            ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(children: [
            Expanded(child: Text('SECURITY LOG', style: TextStyle(fontSize: 12, color: kGreen, letterSpacing: 1))),
            TextButton(
              onPressed: () async {
                try {
                  await GeckoApi.clearSecurityEvents();
                } catch (_) {}
                await _load();
              },
              child: const Text('Clear'),
            ),
          ]),
        ),
        if (_events.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('Nothing recorded.', style: TextStyle(color: Colors.white54))),
        for (final e in _events)
          ListTile(
            dense: true,
            title: Text((e['kind'] ?? '').toString().replaceAll('_', ' ')),
            subtitle: Text([
              widget.controller.identities.where((i) => i.id == e['identity']).map((i) => i.name).join(),
              (e['detail'] ?? '').toString(),
            ].where((s) => s.isNotEmpty).join(' · ')),
            trailing: Text(when(e['ts']), style: const TextStyle(fontSize: 11, color: Colors.white38)),
          ),
        const SizedBox(height: 24),
      ]),
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/ui/screens.dart)"
cat > lib/ui/screens.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../security/security_shield.dart';
import '../services/download_manager.dart';
import '../services/download_utils.dart';
import '../services/gecko_api.dart';
import '../services/native_bridge.dart';
import '../services/settings_store.dart';
import 'vault_screens.dart';
Color kBar = const Color(0xFF111827);
Color kGreen = const Color(0xFF10B981);
Color kCard = const Color(0xFF1F2937);
class IntegrityBlockedScreen extends StatelessWidget {
  const IntegrityBlockedScreen({super.key, required this.report, required this.onExit});
  final IntegrityReport report;
  final VoidCallback onExit;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F17),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.gpp_bad, size: 56, color: Color(0xFFEF4444)),
            const SizedBox(height: 12),
            const Text('Integrity check failed', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Strict integrity mode is on, so GhostLeaf will not run in this state:',
                style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            for (final f in report.findings) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $f')),
            const Spacer(),
            FilledButton(onPressed: onExit, child: const Text('Exit')),
          ]),
        ),
      ),
    );
  }
}
class ReaderBlock {
  final String tag;
  final String text;
  const ReaderBlock(this.tag, this.text);
}
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.title, required this.blocks});
  final String title;
  final List<ReaderBlock> blocks;
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}
class _ReaderScreenState extends State<ReaderScreen> {
  double _scale = 1.0;
  TextStyle _style(String tag) {
    switch (tag) {
      case 'H1':
        return const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, height: 1.3);
      case 'H2':
        return const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, height: 1.3);
      case 'H3':
      case 'H4':
        return const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.3);
      case 'PRE':
        return const TextStyle(fontSize: 13, fontFamily: 'monospace', height: 1.4);
      case 'BLOCKQUOTE':
        return const TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.white70, height: 1.6);
      default:
        return const TextStyle(fontSize: 16, height: 1.6);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBar,
        title: const Text('Reader'),
        actions: [
          IconButton(
              icon: const Icon(Icons.text_decrease),
              onPressed: () => setState(() => _scale = (_scale - 0.1).clamp(0.7, 2.0))),
          IconButton(
              icon: const Icon(Icons.text_increase),
              onPressed: () => setState(() => _scale = (_scale + 0.1).clamp(0.7, 2.0))),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          Text(widget.title, style: const TextStyle(fontSize: 12, color: Colors.white54)),
          const SizedBox(height: 12),
          for (final b in widget.blocks)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SelectableText(
                b.tag == 'LI' ? '•  ${b.text}' : b.text,
                textScaler: TextScaler.linear(_scale),
                style: _style(b.tag),
              ),
            ),
          const SizedBox(height: 12),
          const Text('Text-only view: no images, scripts or network requests.',
              style: TextStyle(fontSize: 11, color: Colors.white38)),
        ],
      ),
    );
  }
}
class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key, required this.manager});
  final DownloadManager manager;
  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}
class _DownloadsScreenState extends State<DownloadsScreen> {
  List<VaultEntry> _entries = const [];
  bool _loading = true;
  int _doneSeen = 0;
  String _query = '';
  @override
  void initState() {
    super.initState();
    widget.manager.addListener(_onManager);
    _reload();
  }
  @override
  void dispose() {
    widget.manager.removeListener(_onManager);
    super.dispose();
  }
  void _onManager() {
    final done = widget.manager.tasks.where((t) => t.state == DownloadState.done).length;
    if (done != _doneSeen) {
      _doneSeen = done;
      _reload();
    }
  }
  Future<void> _reload() async {
    try {
      final list = await NativeBridge.vaultList();
      list.sort((a, b) => b.addedMs.compareTo(a.addedMs));
      if (!mounted) return;
      setState(() {
        _entries = list;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }
  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }
  Future<bool> _confirm(String title, String body, String ok) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(ok)),
        ],
      ),
    );
    return r ?? false;
  }
  Future<void> _export(VaultEntry e) async {
    final risk = RiskAnalyzer.assess(e.name, e.mime);
    if (risk.level == RiskLevel.high) {
      final ok = await _confirm('Export risky file?', '${e.name}\n\n${risk.note}\n\nOnly export files you trust.', 'Export');
      if (!ok) return;
    }
    try {
      final saved = await NativeBridge.vaultExport(e.id);
      _toast(saved ? 'Decrypted copy saved.' : 'Export cancelled.');
    } catch (_) {
      _toast('Export failed.');
    }
  }
  Future<void> _delete(VaultEntry e) async {
    if (!await _confirm('Delete from vault?', e.name, 'Delete')) return;
    await NativeBridge.vaultDelete(e.id);
    await _reload();
  }
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: kBar,
          title: const Text('Downloads & Vault'),
          actions: [
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'pause') widget.manager.pauseAll();
                if (v == 'resume') widget.manager.resumeAll();
                if (v == 'clear') unawaited(widget.manager.clearFinished());
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'pause', child: Text('Pause all')),
                PopupMenuItem(value: 'resume', child: Text('Resume all')),
                PopupMenuItem(value: 'clear', child: Text('Clear finished')),
              ],
            ),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'Transfers'), Tab(text: 'Encrypted vault')]),
        ),
        body: TabBarView(children: [_transfers(), _vault()]),
      ),
    );
  }
  Widget _transfers() {
    return ListenableBuilder(
      listenable: widget.manager,
      builder: (context, _) {
        final tasks = widget.manager.tasks;
        if (tasks.isEmpty) {
          return const Center(child: Text('No transfers yet.', style: TextStyle(color: Colors.white54)));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: tasks.length,
          itemBuilder: (_, i) => _taskCard(tasks[i]),
        );
      },
    );
  }
  Widget _taskCard(DownloadTask t) {
    final m = widget.manager;
    String status;
    switch (t.state) {
      case DownloadState.queued:
        status = 'Queued';
        break;
      case DownloadState.running:
        status = '${formatBytes(t.received)} / ${t.total > 0 ? formatBytes(t.total) : '?'}'
            '  •  ${formatBytes(t.bytesPerSec)}/s  •  ETA ${formatEta(t.etaSeconds)}'
            '${t.connections > 1 ? '  •  ${t.connections} connections' : ''}';
        break;
      case DownloadState.paused:
        status = 'Paused at ${formatBytes(t.received)}';
        break;
      case DownloadState.finishing:
        status = 'Encrypting into vault…';
        break;
      case DownloadState.done:
        status = 'Sealed in vault  •  ${formatBytes(t.total)}';
        break;
      case DownloadState.failed:
        status = t.error ?? 'Failed';
        break;
      case DownloadState.canceled:
        status = 'Cancelled';
        break;
    }
    final risky = t.risk.level != RiskLevel.low && t.risk.note.isNotEmpty;
    return Card(
      color: kCard,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.fileName, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(t.url.host, style: const TextStyle(fontSize: 11, color: Colors.white54)),
          const SizedBox(height: 8),
          if (t.state == DownloadState.running || t.state == DownloadState.paused)
            LinearProgressIndicator(value: t.total > 0 ? t.progress : null, color: kGreen),
          const SizedBox(height: 6),
          Text(status,
              style: TextStyle(fontSize: 12, color: t.state == DownloadState.failed ? const Color(0xFFF87171) : Colors.white70)),
          if (t.sha256 != null)
            SelectableText('SHA-256 ${t.sha256}', style: const TextStyle(fontSize: 10, color: Colors.white54)),
          if (risky)
            Text('⚠ ${t.risk.note}',
                style: TextStyle(fontSize: 12, color: t.risk.level == RiskLevel.high ? const Color(0xFFF87171) : Colors.orange)),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (t.state == DownloadState.running || t.state == DownloadState.queued)
              IconButton(tooltip: 'Pause', icon: const Icon(Icons.pause), onPressed: () => m.pause(t)),
            if (t.state == DownloadState.paused || t.state == DownloadState.failed)
              IconButton(tooltip: 'Resume / retry', icon: const Icon(Icons.play_arrow), onPressed: () => m.resume(t)),
            if (t.state != DownloadState.done && t.state != DownloadState.canceled && t.state != DownloadState.finishing)
              IconButton(tooltip: 'Cancel', icon: const Icon(Icons.close), onPressed: () => m.cancel(t)),
            if (t.state == DownloadState.done || t.state == DownloadState.canceled || t.state == DownloadState.failed)
              IconButton(tooltip: 'Clear', icon: const Icon(Icons.delete_outline), onPressed: () => m.remove(t)),
          ]),
        ]),
      ),
    );
  }
  Widget _vault() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_entries.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Downloads are sealed here with AES-256-GCM. The key never leaves the Android Keystore.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
        ),
      );
    }
    final q = _query.trim().toLowerCase();
    final shown = q.isEmpty ? _entries : _entries.where((e) => e.name.toLowerCase().contains(q)).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search vault', isDense: true),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      Expanded(child: _vaultList(shown)),
    ]);
  }
  Widget _vaultList(List<VaultEntry> shown) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: shown.length,
      itemBuilder: (_, i) {
        final e = shown[i];
        final kind = previewKindFor(e.name);
        return Card(
          color: kCard,
          child: ListTile(
            title: Text(e.name, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text('${formatBytes(e.size)}  •  ${e.sha256.length >= 12 ? e.sha256.substring(0, 12) : e.sha256}…'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (kind != null)
                IconButton(
                  tooltip: 'Preview',
                  icon: const Icon(Icons.visibility_outlined),
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => VaultPreviewScreen(entry: e, kind: kind))),
                ),
              IconButton(tooltip: 'Export decrypted copy', icon: const Icon(Icons.save_alt), onPressed: () => _export(e)),
              IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(e)),
            ]),
          ),
        );
      },
    );
  }
}
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.settings, required this.identityId});
  final AppSettings settings;
  final String identityId;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}
class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _searx = TextEditingController(text: widget.settings.searxBase);
  late final TextEditingController _doh = TextEditingController(text: widget.settings.dohCustom);
  @override
  void initState() {
    super.initState();
    unawaited(widget.settings.reloadFromNative());
  }
  @override
  void dispose() {
    _searx.dispose();
    _doh.dispose();
    super.dispose();
  }
  Widget _dropdown<T>(String title, T value, Map<T, String> options, ValueChanged<T> onChanged, {String? subtitle}) {
    return ListTile(
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: DropdownButton<T>(
        value: value,
        underline: const SizedBox.shrink(),
        items: [for (final e in options.entries) DropdownMenuItem<T>(value: e.key, child: Text(e.value))],
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }
  Widget _header(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(t.toUpperCase(), style: TextStyle(fontSize: 12, color: kGreen, letterSpacing: 1)),
      );
  Future<void> _addFilterException() async {
    final controller = TextEditingController();
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Website exception'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(labelText: 'Domain', hintText: 'example.com', helperText: 'Applies to this domain and its subdomains.'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, 'allow'), child: const Text('Allow trackers')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'block'), child: const Text('Block trackers')),
        ],
      ),
    );
    final host = controller.text;
    controller.dispose();
    if (choice == null || !mounted) return;
    try {
      await widget.settings.addFilterException(widget.identityId, choice, host);
      await GeckoApi.refreshFilterConfig(widget.identityId);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
  Future<void> _removeFilterException(String action, String host) async {
    await widget.settings.removeFilterException(widget.identityId, action, host);
    await GeckoApi.refreshFilterConfig(widget.identityId);
  }
  Future<void> _allowLearnedHost(String host) async {
    await widget.settings.addFilterException(widget.identityId, 'allow', host);
    await GeckoApi.refreshFilterConfig(widget.identityId);
  }
  Future<void> _setFilterCategory(String category, bool enabled) async {
    await widget.settings.setFilterCategory(widget.identityId, category, enabled);
    await GeckoApi.refreshFilterConfig(widget.identityId);
  }
  Future<void> _copyDiagnostics() async {
    try {
      final log = await NativeBridge.readDiagnostics();
      await Clipboard.setData(ClipboardData(text: log));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Diagnostic log copied. Paste it into this chat.')),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not read diagnostic log: $e')),
      );
    }
  }
  Future<void> _setScreenshotProtection(bool enabled) async {
    final s = widget.settings;
    if (!enabled) {
      final authenticated = await GeckoApi.authenticate('Turn off screenshot protection');
      if (!authenticated || !mounted) return;
    }
    final previous = s.screenshotProtection;
    try {
      await NativeBridge.setScreenshotProtection(enabled);
      await s.setScreenshotProtection(enabled);
    } catch (e) {
      if (s.screenshotProtection != previous) await s.setScreenshotProtection(previous);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not change screenshot protection: $e')),
        );
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(children: [
          _header('Identities'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('Every identity has a separate Gecko storage context and cookie jar. Use a dedicated locked identity for banking. Lock, auto-lock, temporary lifetime and permissions are configured from the identity switcher.',
                style: TextStyle(fontSize: 12, color: Colors.white60)),
          ),
          _header('Secure DNS (applies after restarting the app)'),
          _dropdown<int>('DNS-over-HTTPS', s.dohMode, const {0: 'Off (system DNS)', 1: 'On, fall back to system', 2: 'On, never fall back'}, s.setDohMode),
          _dropdown<int>('Provider', s.dohProvider, const {0: 'Cloudflare', 1: 'Quad9', 2: 'Mullvad', 3: 'Custom'}, s.setDohProvider),
          if (s.dohProvider == 3)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _doh,
                decoration: const InputDecoration(labelText: 'DoH URL (https://…/dns-query)'),
                keyboardType: TextInputType.url,
                onSubmitted: s.setDohCustom,
                onEditingComplete: () => s.setDohCustom(_doh.text),
              ),
            ),
          _header('Search'),
          _dropdown<SearchEngine>('Search engine', s.searchEngine,
              {for (final e in SearchEngine.values) e: e.label}, s.setSearchEngine),
          _header('Home screen'),
          SwitchListTile(title: const Text('Show Library on Home'), subtitle: const Text('Shows Bookmarks, Downloads and History shortcuts.'), value: s.showLibrary, onChanged: s.setShowLibrary),
          SwitchListTile(title: const Text('Show Recently Visited on Home'), subtitle: const Text('Shows recent browsing history on the start page.'), value: s.showRecentlyVisited, onChanged: s.setShowRecentlyVisited),
          _header('Appearance'),
          _dropdown<String>('Theme', s.themeMode, const {'dark': 'Dark', 'light': 'Light', 'system': 'Follow system'}, s.setThemeMode),
          _dropdown<int>('Accent colour', s.accentColor, const {
            0: 'Mint', 1: 'Ocean blue', 2: 'Violet', 3: 'Rose',
            4: 'Amber', 5: 'Emerald', 6: 'Coral', 7: 'Indigo', 8: 'Teal',
          }, s.setAccentColor),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Wrap(spacing: 10, runSpacing: 8, children: [
              for (final entry in const <(int, Color)>[
                (0, Color(0xFF10B981)), (1, Color(0xFF3B82F6)), (2, Color(0xFF8B5CF6)),
                (3, Color(0xFFEC4899)), (4, Color(0xFFF59E0B)), (5, Color(0xFF34D399)),
                (6, Color(0xFFFB7185)), (7, Color(0xFF6366F1)), (8, Color(0xFF14B8A6)),
              ])
                InkWell(
                  onTap: () => s.setAccentColor(entry.$1),
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    width: 30, height: 30,
                    decoration: BoxDecoration(
                      color: entry.$2, shape: BoxShape.circle,
                      border: Border.all(color: s.accentColor == entry.$1 ? Theme.of(context).colorScheme.onSurface : Colors.transparent, width: 3),
                    ),
                    child: s.accentColor == entry.$1 ? const Icon(Icons.check, size: 17, color: Colors.white) : null,
                  ),
                ),
            ]),
          ),
          SwitchListTile(title: const Text('Compact layout'), subtitle: const Text('Reduces spacing on the Home screen.'), value: s.compactMode, onChanged: s.setCompactMode),
          _header('Accessibility — app'),
          _dropdown<int>('App text size', s.appFontScale, const {100: 'Normal', 115: 'Large', 130: 'Extra large', 150: 'Maximum'}, s.setAppFontScale,
            subtitle: 'Changes GhostLeaf menus, settings, labels and buttons.'),
          _dropdown<int>('App text colour', s.appTextColor, const {0: 'Theme default', 1: 'White', 2: 'Black', 3: 'Yellow'}, s.setAppTextColor),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: Theme.of(context).dividerColor)),
              child: Text('Accessibility preview — GhostLeaf menus and settings', style: TextStyle(fontSize: 16 * s.appFontScale / 100, fontWeight: FontWeight.w600,
                color: const [null, Colors.white, Colors.black, Colors.yellow][s.appTextColor])),
            ),
          ),
          _header('Accessibility — webpages'),
          _dropdown<int>('Webpage text size', s.webTextScale, const {100: 'Normal', 125: 'Large', 150: 'Extra large', 175: 'Very large', 200: 'Maximum'}, s.setWebTextScale,
            subtitle: 'Applies to text in supported webpage content.'),
          _dropdown<int>('Webpage text colour', s.webTextColor, const {0: 'Website default', 1: 'White', 2: 'Black', 3: 'Yellow', 4: 'Light blue'}, s.setWebTextColor),
          _dropdown<int>('Webpage background', s.webBackgroundColor, const {0: 'Website default', 1: 'Black', 2: 'White', 3: 'Dark grey', 4: 'Cream'}, s.setWebBackgroundColor),
          SwitchListTile(title: const Text('High contrast webpages'), subtitle: const Text('Improves text contrast and link visibility.'), value: s.webHighContrast, onChanged: s.setWebHighContrast),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reset accessibility settings'),
              onPressed: () async {
                await s.resetAccessibility();
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Accessibility settings reset')));
              },
            ),
          ),
          _header('Startup'),
          SwitchListTile(
            title: const Text('Restore previous browsing session'),
            subtitle: const Text('OFF by default: GhostLeaf opens Home. Saved tabs remain in the Tabs screen and can be reopened manually.'),
            value: s.restoreSession,
            onChanged: s.setRestoreSession,
          ),
          if (s.searchEngine == SearchEngine.searxng)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searx,
                decoration: const InputDecoration(labelText: 'SearXNG instance (https://…)'),
                keyboardType: TextInputType.url,
                onSubmitted: s.setSearxBase,
                onEditingComplete: () => s.setSearxBase(_searx.text),
              ),
            ),
          _header('Network protection'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'GhostLeaf-owned rules are configured separately for each identity. Changes apply to its open tabs immediately. Local and private-network destinations remain blocked.',
              style: TextStyle(fontSize: 12, color: Colors.white60),
            ),
          ),
          SwitchListTile(
            title: const Text('Automatically learn tracker rules'),
            subtitle: const Text('GhostLeaf observes third-party requests and activates only high-confidence rules seen across multiple websites. Temporary identities are not learned.'),
            value: s.autoLearnTrackers,
            onChanged: s.setAutoLearnTrackers,
          ),
          ListTile(
            title: const Text('Automatically learned rules'),
            subtitle: Text('${s.learnedFilterRules(widget.identityId).length} active rule(s). Use Allow to undo a false positive.'),
          ),
          for (final host in s.learnedFilterRules(widget.identityId))
            ListTile(
              dense: true,
              leading: Icon(Icons.auto_awesome, color: kGreen),
              title: Text(host),
              subtitle: const Text('Automatically learned · active'),
              trailing: IconButton(
                tooltip: 'Allow this domain',
                icon: const Icon(Icons.check_circle_outline),
                onPressed: () => _allowLearnedHost(host),
              ),
            ),
          for (final entry in const <(String, String)>[
            ('advertising', 'Advertising'),
            ('analytics', 'Analytics'),
            ('social', 'Social widgets'),
            ('attribution', 'Attribution'),
            ('adult_content', 'Adult websites'),
          ])
            SwitchListTile(
              title: Text(entry.$2),
              subtitle: Text(entry.$1 == 'adult_content' ? 'Block known adult and pornographic website domains' : 'Block this category of tracker hosts'),
              value: s.filterCategories(widget.identityId)[entry.$1] ?? true,
              onChanged: (v) => _setFilterCategory(entry.$1, v),
            ),
          ListTile(
            title: const Text('Website exceptions'),
            subtitle: const Text('Allow exceptions override static and automatically learned rules. Block exceptions force tracker blocking for a domain and its subdomains.'),
            trailing: IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: _addFilterException),
          ),
          for (final action in const ['allow', 'block'])
            for (final host in s.filterExceptions(widget.identityId, action))
              ListTile(
                dense: true,
                leading: Icon(action == 'allow' ? Icons.check_circle_outline : Icons.block,
                    color: action == 'allow' ? kGreen : Colors.orange),
                title: Text(host),
                subtitle: Text(action == 'allow' ? 'Trackers allowed' : 'Trackers blocked'),
                trailing: IconButton(
                  tooltip: 'Remove exception',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _removeFilterException(action, host),
                ),
              ),
          _header('Diagnostics'),
          ListTile(
            leading: const Icon(Icons.bug_report_outlined),
            title: const Text('Copy diagnostic log'),
            subtitle: const Text('Copies recent browser lifecycle and crash events. Does not include webpage URLs or page content.'),
            trailing: const Icon(Icons.copy),
            onTap: _copyDiagnostics,
          ),
          _header('Engine hardening (applies after restarting the app)'),
          ListTile(
            leading: Icon(Icons.layers_outlined, color: kGreen),
            title: Text('Site isolation (Gecko Fission)'),
            subtitle: Text('Enabled in the Gecko runtime configuration.'),
          ),
          ListTile(
            leading: Icon(Icons.block, color: kGreen),
            title: Text('Network tracker and adult-site blocking'),
            subtitle: Text('GhostLeaf-owned advertising, analytics, social, attribution and adult-site rules. Categories and website exceptions are configured per identity above.'),
          ),
          ListTile(
            leading: Icon(Icons.extension, color: kGreen),
            title: Text('Third-party extensions'),
            subtitle: Text('Not supported. Only GhostLeaf’s built-in page-tools and tracker-filter extension is installed.'),
          ),
          ListTile(
            leading: Icon(Icons.warning_amber_rounded, color: kGreen),
            title: Text('Local phishing heuristics'),
            subtitle: Text('Checks look-alike domains and suspicious URL patterns locally. This is not a cloud AI model.'),
          ),
          SwitchListTile(
            title: const Text('Maximum security'),
            subtitle: const Text('No JavaScript JIT, WebAssembly, WebGL, web fonts or DRM. Some sites slow down or break. Applies after restarting the app.'),
            value: s.maximumSecurity,
            onChanged: s.setMaximumSecurity,
          ),
          SwitchListTile(
            title: const Text('Block WebRTC'),
            subtitle: const Text('Stops IP leaks around a VPN; breaks in-browser video calls'),
            value: s.blockWebRtc,
            onChanged: s.setBlockWebRtc,
          ),
          SwitchListTile(
            title: const Text('Fingerprint protection'),
            subtitle: const Text('Firefox resist-fingerprinting: uniform screen, timezone, fonts and timing'),
            value: s.fingerprintProtection,
            onChanged: s.setFingerprintProtection,
          ),
          SwitchListTile(
            title: const Text('Hide cookie banners and ad slots'),
            subtitle: const Text('Page style rules for well-known consent pop-ups and ad containers'),
            value: s.cosmeticCleanup,
            onChanged: s.setCosmeticCleanup,
          ),
          SwitchListTile(
            title: const Text('Google Safe Browsing'),
            subtitle: const Text('Malware warnings, but sends hashed URL prefixes to Google'),
            value: s.safeBrowsing,
            onChanged: s.setSafeBrowsing,
          ),
          SwitchListTile(
            title: const Text('Domain Lock'),
            subtitle: const Text('Stops automatic redirects to a different site. You can approve a single destination without disabling protection.'),
            value: s.domainLockEnabled,
            onChanged: s.setDomainLockEnabled,
          ),
          SwitchListTile(
            title: const Text('Banking-only mode'),
            subtitle: const Text('Restricts navigation to a built-in allowlist of banks and payment providers. This applies to the whole browser until switched off.'),
            value: s.bankingOnlyMode,
            onChanged: s.setBankingOnlyMode,
          ),
          _header('Downloads'),
          ListTile(
            leading: Icon(Icons.all_inclusive, color: kGreen),
            title: Text('No fixed per-file size limit'),
            subtitle: Text('Downloads stop automatically before critically low device storage (256 MB reserve).'),
          ),
          _dropdown<int>('Parallel connections per file', s.segments,
              const {1: '1', 2: '2', 4: '4', 6: '6'}, s.setSegments),
          _header('Panic & integrity'),
          SwitchListTile(
            title: const Text('Panic also erases the vault'),
            subtitle: const Text('Irreversible: every encrypted download is destroyed'),
            value: s.panicWipesVault,
            onChanged: s.setPanicWipesVault,
          ),
          SwitchListTile(
            title: const Text('Route through Tor (needs Orbot)'),
            subtitle: const Text('Start Orbot first. Pages will not load without it. Restart GhostLeaf after changing. Not as anonymous as Tor Browser.'),
            value: s.useTor,
            onChanged: s.setUseTor,
          ),
          SwitchListTile(
            title: const Text('Block risky downloads'),
            subtitle: const Text('Refuses apps, programs and other files rated high risk'),
            value: s.blockRiskyDownloads,
            onChanged: s.setBlockRiskyDownloads,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.screenshot_monitor),
            title: const Text('Screenshot protection'),
            subtitle: const Text('Blocks screenshots, screen recording and app previews. Turning it off requires biometric or device authentication.'),
            value: s.screenshotProtection,
            onChanged: _setScreenshotProtection,
          ),
          SwitchListTile(
            title: const Text('App lock'),
            subtitle: const Text('Ask for biometrics or your screen lock when GhostLeaf opens'),
            value: s.appLock,
            onChanged: s.setAppLock,
          ),
          SwitchListTile(
            title: const Text('Strict integrity mode'),
            subtitle: const Text('Refuse to run if hooking, debugging or a re-signed APK is detected'),
            value: s.strictIntegrity,
            onChanged: s.setStrictIntegrity,
          ),
          const SizedBox(height: 32),
        ]),
      ),
    );
  }
}
class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({
    super.key,
    required this.stats,
    required this.settings,
    required this.integrity,
    required this.identity,
    required this.biometric,
  });
  final PrivacyStats stats;
  final AppSettings settings;
  final IntegrityReport integrity;
  final IdentityInfo? identity;
  final bool biometric;
  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}
class _PrivacyScreenState extends State<PrivacyScreen> {
  String _dns = '…';
  @override
  void initState() {
    super.initState();
    NativeBridge.privateDnsMode().then((m) {
      if (mounted) setState(() => _dns = m);
    });
  }
  Widget _stat(String label, int v) => ListTile(
        dense: true,
        title: Text(label),
        trailing: Text('$v', style: const TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.bold, fontSize: 16)),
      );
  Widget _row(String label, String value, {bool good = true}) => ListTile(
        dense: true,
        title: Text(label),
        trailing: Text(value, style: TextStyle(color: good ? const Color(0xFF34D399) : Colors.orange)),
      );
  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final i = widget.integrity;
    final dnsGood = _dns == 'hostname' || _dns == 'opportunistic';
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: const Text('Privacy centre')),
      body: ListenableBuilder(
        listenable: widget.stats,
        builder: (context, _) => ListView(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('${widget.identity?.name ?? 'No identity'} — counters for this session only. Nothing here is saved or sent anywhere.',
                style: const TextStyle(color: Colors.white70)),
          ),
          _stat('Trackers and unsafe navigations blocked', widget.stats.blockedNavigations),
          _stat('Tracking links cleaned', widget.stats.linksCleaned),
          _stat('Downloads sealed in vault', widget.stats.downloadsSecured),
          _stat('Identities destroyed', widget.stats.wipes),
          const Divider(),
          _row('HTTPS-only', s.allowHttpBrowsing && !s.useTor && !s.bankingOnlyMode ? 'Private identities only' : 'On'),
          _row('Third-party cookies', 'Blocked'),
          _row('Telemetry sent to GhostLeaf', '0 bytes'),
          _row('WebRTC', s.blockWebRtc ? 'Blocked' : 'Allowed', good: s.blockWebRtc),
          _row('Fingerprint protection', s.fingerprintProtection ? 'On' : 'Off', good: s.fingerprintProtection),
          _row('Identity isolation', 'Separate cookie jar per identity'),
          _row('Lock on this identity', (widget.identity?.hasLock ?? false) ? (widget.identity?.lockMethod ?? '') : 'None', good: widget.identity?.hasLock ?? false),
          _row('Secure DNS (DoH)', s.dohMode == 0 ? 'Off' : 'On', good: s.dohMode != 0),
          _row('Android Private DNS (DNS-over-TLS)', _dns, good: dnsGood),
          if (!dnsGood)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton(onPressed: NativeBridge.openNetworkSettings, child: const Text('Open network settings to enable Private DNS')),
              ),
            ),
          const Divider(),
          _row('App integrity', i.clean ? 'Clean' : 'Issues found', good: i.clean),
          if (i.certOk == null) _row('Release signature check', 'Not configured', good: false),
          for (final f in i.findings)
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Text('• $f', style: const TextStyle(color: Colors.orange, fontSize: 12))),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}
class SiteReport {
  final String host;
  final int score;
  final String grade;
  final int thirdParties;
  final int trackerHits;
  final int blockedByEngine;
  final int cookies;
  final List<String> notes;
  const SiteReport({
    required this.host,
    required this.score,
    required this.grade,
    required this.thirdParties,
    required this.trackerHits,
    required this.blockedByEngine,
    required this.cookies,
    required this.notes,
  });
  static String gradeFor(int score) {
    if (score >= 90) return 'A+';
    if (score >= 80) return 'A';
    if (score >= 65) return 'B';
    if (score >= 50) return 'C';
    return 'D';
  }
}
class SiteReportSheet extends StatelessWidget {
  const SiteReportSheet({super.key, required this.report});
  final SiteReport report;
  @override
  Widget build(BuildContext context) {
    final r = report;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(12)),
            child: Text(r.grade, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF34D399))),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(r.host, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
        ]),
        const SizedBox(height: 16),
        Text('Score ${r.score}/100'),
        Text('Third-party hosts contacted: ${r.thirdParties}'),
        Text('Known tracker hosts that got through: ${r.trackerHits}'),
        Text('Cookies stored: ${r.cookies}'),
        Text('Blocked by the engine on this page: ${r.blockedByEngine}'),
        const Text('HTTPS: enforced'),
        for (final n in r.notes) Padding(padding: const EdgeInsets.only(top: 6), child: Text('⚠ $n', style: const TextStyle(color: Colors.orange))),
        const SizedBox(height: 8),
        const Text('Computed on-device from what this page loaded.', style: TextStyle(fontSize: 11, color: Colors.white38)),
      ]),
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/ui/vault_screens.dart)"
cat > lib/ui/vault_screens.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/download_utils.dart';
import '../services/gecko_api.dart';
import '../services/native_bridge.dart';
import '../services/secure_stores.dart';
import 'screens.dart';
class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key, required this.identityId, required this.title});
  final String identityId;
  final String title;
  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}
class _BookmarksScreenState extends State<BookmarksScreen> {
  List<Map<Object?, Object?>>? _rows;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await GeckoApi.bookmarks(widget.identityId);
      if (mounted) setState(() => _rows = r);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }
  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text(widget.title)),
      body: _error != null
          ? Center(child: Text(_error!))
          : rows == null
              ? const Center(child: CircularProgressIndicator())
              : rows.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No bookmarks in this identity. Bookmarks are encrypted and never shared between identities.',
                            textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
                      ),
                    )
                  : ListView(children: [
                      for (final b in rows)
                        ListTile(
                          title: Text((b['title'] ?? '').toString().isEmpty ? (b['url'] ?? '').toString() : (b['title'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text((b['url'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () => Navigator.pop(context, (b['url'] ?? '').toString()),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              try {
                                await GeckoApi.removeBookmark(widget.identityId, (b['id'] as num?)?.toInt() ?? 0);
                              } catch (_) {}
                              await _load();
                            },
                          ),
                        ),
                    ]),
    );
  }
}
class ReadingListScreen extends StatefulWidget {
  const ReadingListScreen({super.key, required this.identityId, required this.title});
  final String identityId;
  final String title;
  @override
  State<ReadingListScreen> createState() => _ReadingListScreenState();
}
class _ReadingListScreenState extends State<ReadingListScreen> {
  List<Map<Object?, Object?>>? _rows;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final rows = await GeckoApi.readingList(widget.identityId);
      if (mounted) setState(() { _rows = rows; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }
  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text(widget.title)),
      body: _error != null
          ? Center(child: Text(_error!))
          : rows == null
              ? const Center(child: CircularProgressIndicator())
              : rows.isEmpty
                  ? const Center(child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Your Reading List is empty. Save a webpage from More to read it later.',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
                    ))
                  : ListView(children: [
                      for (final item in rows)
                        ListTile(
                          leading: const Icon(Icons.article_outlined),
                          title: Text((item['title'] ?? '').toString().isEmpty
                            ? (item['url'] ?? '').toString()
                            : (item['title'] ?? '').toString(),
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Text((item['url'] ?? '').toString(),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () => Navigator.pop(context, (item['url'] ?? '').toString()),
                          trailing: IconButton(
                            tooltip: 'Remove from Reading List',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await GeckoApi.removeReadingItem(widget.identityId, (item['id'] as num?)?.toInt() ?? 0);
                              await _load();
                            },
                          ),
                        ),
                    ]),
    );
  }
}
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.identityId, required this.title});
  final String identityId;
  final String title;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}
class _HistoryScreenState extends State<HistoryScreen> {
  List<Map<Object?, Object?>>? _rows;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await GeckoApi.history(widget.identityId);
      if (mounted) setState(() => _rows = r);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }
  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBar,
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Clear history',
            onPressed: () async {
              try {
                await GeckoApi.clearHistory(widget.identityId);
              } catch (_) {}
              await _load();
            },
          ),
        ],
      ),
      body: _error != null
          ? Center(child: Text(_error!))
          : rows == null
              ? const Center(child: CircularProgressIndicator())
              : rows.isEmpty
                  ? const Center(child: Text('No history.', style: TextStyle(color: Colors.white54)))
                  : ListView(children: [
                      for (final h in rows)
                        ListTile(
                          dense: true,
                          title: Text((h['title'] ?? '').toString().isEmpty ? (h['url'] ?? '').toString() : (h['title'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text((h['url'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () => Navigator.pop(context, (h['url'] ?? '').toString()),
                        ),
                    ]),
    );
  }
}
class PasswordsScreen extends StatefulWidget {
  const PasswordsScreen({super.key, required this.store, required this.currentHost});
  final PasswordStore store;
  final String currentHost;
  @override
  State<PasswordsScreen> createState() => _PasswordsScreenState();
}
class _PasswordsScreenState extends State<PasswordsScreen> {
  Timer? _clipTimer;
  bool _showPassword = false;
  @override
  void initState() {
    super.initState();
    unawaited(widget.store.ensureLoaded());
  }
  @override
  void dispose() {
    _clipTimer?.cancel();
    super.dispose();
  }
  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }
  Future<void> _copy(String value, String what) async {
    await Clipboard.setData(ClipboardData(text: value));
    _clipTimer?.cancel();
    _clipTimer = Timer(const Duration(seconds: 30), () {
      unawaited(Clipboard.setData(const ClipboardData(text: '')));
    });
    _toast('$what copied. Clipboard clears in 30 seconds.');
  }
  Future<void> _edit(PasswordEntry? existing) async {
    if (!widget.store.ready) {
      _toast(widget.store.loadError ?? 'Passwords are still loading');
      return;
    }
    _showPassword = false;
    final site = TextEditingController(text: existing?.site ?? widget.currentHost);
    final user = TextEditingController(text: existing?.user ?? '');
    final pass = TextEditingController(text: existing?.password ?? '');
    final note = TextEditingController(text: existing?.note ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add login' : 'Edit login'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: site, decoration: const InputDecoration(labelText: 'Website')),
              TextField(controller: user, decoration: const InputDecoration(labelText: 'Username / email')),
              TextField(
                controller: pass,
                obscureText: !_showPassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      tooltip: _showPassword ? 'Hide password' : 'Show password',
                      icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setDialogState(() => _showPassword = !_showPassword),
                    ),
                    IconButton(
                      tooltip: 'Generate',
                      icon: const Icon(Icons.casino_outlined),
                      onPressed: () => pass.text = generatePassword(),
                    ),
                  ]),
                ),
              ),
              TextField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    final entry = PasswordEntry(
      id: existing?.id ?? PasswordStore.newId(),
      site: site.text.trim(),
      user: user.text.trim(),
      password: pass.text,
      note: note.text.trim(),
    );
    site.dispose();
    user.dispose();
    pass.dispose();
    note.dispose();
    if (ok == true && entry.site.isNotEmpty && entry.password.isNotEmpty) {
      try {
        await widget.store.upsert(entry);
        _toast('Password saved');
      } catch (e) {
        _toast('Could not save password: $e');
      }
    }
  }
  Future<void> _remove(PasswordEntry entry) async {
    try {
      await widget.store.remove(entry);
      _toast('Password removed');
    } catch (e) {
      _toast('Could not remove password: $e');
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: const Text('Passwords')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: kGreen,
        onPressed: widget.store.ready ? () => _edit(null) : null,
        child: const Icon(Icons.add),
      ),
      body: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final items = widget.store.items;
          if (!widget.store.ready) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(widget.store.loadError ?? 'Loading saved passwords…', textAlign: TextAlign.center),
                  if (widget.store.loadError != null)
                    TextButton(onPressed: () => widget.store.ensureLoaded(), child: const Text('Retry')),
                ]),
              ),
            );
          }
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                    'Logins are sealed with AES-256-GCM (key in the Android Keystore). '
                    'There is no autofill: copy a value, paste it, and the clipboard is cleared after 30 seconds.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54)),
              ),
            );
          }
          return ListView(padding: const EdgeInsets.only(bottom: 88), children: [
            for (final e in items)
              ListTile(
                title: Text(e.site),
                subtitle: Text(e.user.isEmpty ? '(no username)' : e.user),
                onTap: () => _edit(e),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                      tooltip: 'Copy username', icon: const Icon(Icons.person_outline), onPressed: () => _copy(e.user, 'Username')),
                  IconButton(tooltip: 'Copy password', icon: const Icon(Icons.key), onPressed: () => _copy(e.password, 'Password')),
                  IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _remove(e)),
                ]),
              ),
          ]);
        },
      ),
    );
  }
}
enum PreviewKind { image, text }
PreviewKind? previewKindFor(String name) {
  switch (RiskAnalyzer.extensionOf(name)) {
    case 'png':
    case 'jpg':
    case 'jpeg':
    case 'gif':
    case 'webp':
    case 'bmp':
      return PreviewKind.image;
    case 'txt':
    case 'md':
    case 'csv':
    case 'json':
    case 'log':
      return PreviewKind.text;
    default:
      return null;
  }
}
class VaultPreviewScreen extends StatefulWidget {
  const VaultPreviewScreen({super.key, required this.entry, required this.kind});
  final VaultEntry entry;
  final PreviewKind kind;
  @override
  State<VaultPreviewScreen> createState() => _VaultPreviewScreenState();
}
class _VaultPreviewScreenState extends State<VaultPreviewScreen> {
  Uint8List? _bytes;
  String? _error;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }
  Future<void> _load() async {
    final limit = widget.kind == PreviewKind.image ? 12 * 1024 * 1024 : 512 * 1024;
    try {
      final b = await NativeBridge.vaultRead(widget.entry.id, limit);
      if (mounted) setState(() => _bytes = b);
    } catch (_) {
      if (mounted) setState(() => _error = 'Too large to preview here. Use Export instead.');
    }
  }
  @override
  void dispose() {
    _bytes = null;
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final b = _bytes;
    Widget body;
    if (_error != null) {
      body = Center(child: Text(_error!, style: const TextStyle(color: Colors.white70)));
    } else if (b == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (widget.kind == PreviewKind.image) {
      body = InteractiveViewer(
        child: Center(
          child: Image.memory(b, errorBuilder: (_, __, ___) => const Text('This image could not be decoded.')),
        ),
      );
    } else {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SelectableText(utf8.decode(b, allowMalformed: true), style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
      );
    }
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text(widget.entry.name, overflow: TextOverflow.ellipsis)),
      body: body,
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname pubspec.yaml)"
cat > pubspec.yaml <<'GHOSTLEAF_EOF'
name: ghostleaf
description: Hardened, privacy-first Android browser with isolated identities (Gecko engine), tracker blocking, encrypted download vault and panic wipe.
publish_to: 'none'
version: 2.1.0+2
environment:
  sdk: '>=3.4.0 <4.0.0'
dependencies:
  flutter:
    sdk: flutter
  shared_preferences: 2.5.6
dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: 4.0.0
flutter:
  uses-material-design: true
GHOSTLEAF_EOF
mkdir -p "$(dirname test/identity_test.dart)"
cat > test/identity_test.dart <<'GHOSTLEAF_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/services/gecko_api.dart';
void main() {
  group('IdentityInfo', () {
    test('parses a native identity map and applies safe defaults', () {
      final i = IdentityInfo.fromMap(<Object?, Object?>{'id': 'a1', 'name': 'Work', 'temporary': false, 'color': 0x3B82F6, 'isLocked': true, 'lockMethod': 'pin'});
      expect(i.name, 'Work');
      expect(i.hasLock, isTrue);
      expect(i.isLocked, isTrue);
      expect(i.keepHistory, isTrue);
      expect(i.tint.toARGB32(), 0xFF3B82F6);
    });
    test('no lock method means no lock', () {
      final i = IdentityInfo.fromMap(<Object?, Object?>{'id': 'b', 'name': 'x'});
      expect(i.hasLock, isFalse);
      expect(i.closePolicy, 'manual');
    });
  });
  group('TabInfo', () {
    test('label falls back to the host, then to a placeholder', () {
      expect(TabInfo.fromMap(<Object?, Object?>{'id': '1', 'url': 'https://example.com/a'}).label, 'example.com');
      expect(TabInfo.fromMap(<Object?, Object?>{'id': '2', 'title': 'Hello'}).label, 'Hello');
      expect(TabInfo.fromMap(<Object?, Object?>{'id': '3'}).label, 'New tab');
    });
  });
  test('NativeFailure prints its message, or the code when there is none', () {
    expect(const NativeFailure('LOCKED', 'This identity is locked').toString(), 'This identity is locked');
    expect(const NativeFailure('LOCKED', '').toString(), 'LOCKED');
  });
}
GHOSTLEAF_EOF
mkdir -p "$(dirname test/home_navigation_test.dart)"
cat > test/home_navigation_test.dart <<'GHOSTLEAF_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/services/identity_controller.dart';
void main() {
  test('keeps the currently selected tab when one is active', () {
    expect(homeNavigationTabId(selectedTabId: 'tab-2', startupTabId: 'tab-1', tabIds: ['tab-1', 'tab-2']), 'tab-2');
  });
  test('reuses the startup tab when Home is shown with session restore disabled', () {
    expect(homeNavigationTabId(selectedTabId: null, startupTabId: 'tab-1', tabIds: ['tab-1']), 'tab-1');
  });
  test('does not reuse a stale startup tab that no longer exists', () {
    expect(homeNavigationTabId(selectedTabId: null, startupTabId: 'old-tab', tabIds: ['new-tab']), isNull);
  });
  test('returns no tab when there are no existing tabs', () {
    expect(homeNavigationTabId(selectedTabId: null, startupTabId: null, tabIds: const []), isNull);
  });
}
GHOSTLEAF_EOF
mkdir -p "$(dirname test/security_shield_test.dart)"
cat > test/security_shield_test.dart <<'GHOSTLEAF_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/security/security_shield.dart';
void main() {
  group('isPrivateOrLocalHost', () {
    for (final h in [
      '127.0.0.1', '127.1', '2130706433', '0x7f.0.0.1', '0177.0.0.1', '10.1.2.3', '172.20.0.1',
      '192.168.1.1', '169.254.169.254', '100.64.0.1', '0.0.0.0', 'localhost', 'localhost.', 'a.localhost',
      'printer.local', 'router', '::1', '::ffff:127.0.0.1', 'fc00::1', 'fe80::1', 'fec0::1',
      '::8.8.8.8', '2002:c0a8:101::1', '2001:0:4136:e378:8000:63bf:3fff:fdd2',
      '64:ff9b:1::1', '192.0.2.1', '198.51.100.1', '203.0.113.1', 'fe80::1%wlan0', '',
    ]) {
      test('blocks $h', () => expect(SecurityShield.isPrivateOrLocalHost(h), isTrue));
    }
    for (final h in ['duckduckgo.com', '8.8.8.8', '172.32.0.1', 'example.co.uk', '2606:4700::1111']) {
      test('allows $h', () => expect(SecurityShield.isPrivateOrLocalHost(h), isFalse));
    }
  });
  test('tracker matching is suffix-aware, not substring', () {
    expect(SecurityShield.isTrackerOrAdHost('stats.doubleclick.net'), isTrue);
    expect(SecurityShield.isTrackerOrAdHost('notdoubleclick.net'), isFalse);
    expect(SecurityShield.isTrackerOrAdHost('adjust.com'), isFalse);
    expect(SecurityShield.isTrackerOrAdHost('connect.facebook.net'), isTrue);
  });
  test('rule registry has stable, disjoint categories', () {
    expect(kTrackerRuleCategories.keys.toSet(),
        {'advertising', 'analytics', 'social', 'attribution', 'adult_content'});
    final all = kTrackerRuleCategories.values.expand((v) => v).toList();
    expect(all.length, all.toSet().length);
    expect(kTrackerDomains.toSet().intersection(kAdultContentDomains.toSet()), isEmpty);
    expect(all.toSet(), {...kTrackerDomains, ...kAdultContentDomains});
    expect(kTrackerRuleCategories['advertising'], contains('doubleclick.net'));
    expect(kTrackerRuleCategories['analytics'], contains('google-analytics.com'));
    expect(kTrackerRuleCategories['social'], contains('facebook.net'));
    expect(kTrackerRuleCategories['attribution'], contains('appsflyer.com'));
    expect(kAdultContentDomains, contains('pornhub.com'));
    expect(kAdultContentDomains.length, greaterThanOrEqualTo(20));
    expect(SecurityShield.isAdultContentHost('www.pornhub.com'), isTrue);
    expect(SecurityShield.isAdultContentHost('notpornhub.com'), isFalse);
    expect(SecurityShield.isAdultContentHost('example.com'), isFalse);
  });
  test('baseDomain handles multi-label suffixes', () {
    expect(SecurityShield.baseDomain('www.bbc.co.uk'), 'bbc.co.uk');
    expect(SecurityShield.baseDomain('a.b.example.com'), 'example.com');
    expect(SecurityShield.baseDomain('evil.co.uk'), isNot(SecurityShield.baseDomain('bbc.co.uk')));
  });
  group('evaluateNavigation', () {
    NavigationDecision eval(String u, {String? lock = 'example.com', bool gesture = false}) =>
        SecurityShield.evaluateNavigation(
            targetUri: Uri.parse(u), lockedBaseDomain: lock, domainLockEnabled: true, hasUserGesture: gesture);
    test('blocks http, javascript, file, intent', () {
      for (final u in ['http://example.com', 'javascript:alert(1)', 'file:///etc/passwd', 'intent://x#Intent;end']) {
        expect(eval(u).allow, isFalse, reason: u);
      }
    });
    test('blocks known adult domains and their subdomains', () {
      expect(eval('https://pornhub.com/').allow, isFalse);
      expect(eval('https://www.xvideos.com/').allow, isFalse);
      expect(eval('https://notpornhub.com/', gesture: true).allow, isTrue);
    });
    test('blocks credentials in URL', () => expect(eval('https://example.com@evil.com/').allow, isFalse));
    test('lock blocks automatic cross-site redirect only', () {
      expect(eval('https://other.org/').allow, isFalse);
      expect(eval('https://other.org/', gesture: true).allow, isTrue);
      expect(eval('https://sub.example.com/').allow, isTrue);
    });
    test('QR redirect from qrfy.io to youtu.be requires explicit approval', () {
      expect(eval('https://youtu.be/P_58qzW25Ww', lock: 'qrfy.io').allow, isFalse);
      expect(eval('https://youtu.be/P_58qzW25Ww', lock: 'qrfy.io', gesture: true).allow, isTrue);
    });
  });
  group('normalizeUserInput', () {
    test('upgrades http, case-insensitively', () {
      expect(SecurityShield.normalizeUserInput('http://example.com'), 'https://example.com');
      expect(SecurityShield.normalizeUserInput('HTTP://Example.com/a'), 'https://Example.com/a');
    });
    test('domains vs searches', () {
      expect(SecurityShield.normalizeUserInput('example.com/x?y=1'), 'https://example.com/x?y=1');
      expect(SecurityShield.normalizeUserInput('node.js tutorial'), startsWith('https://duckduckgo.com/?q='));
      expect(SecurityShield.normalizeUserInput('e.g.'), startsWith('https://duckduckgo.com/?q='));
      expect(SecurityShield.normalizeUserInput('javascript:alert(document.domain)'), startsWith('https://duckduckgo.com/?q='));
    });
    test('empty goes home', () => expect(SecurityShield.normalizeUserInput('  '), SecurityShield.homeUrl));
    test('other engines', () {
      expect(SecurityShield.normalizeUserInput('hello world', engine: SearchEngine.brave),
          startsWith('https://search.brave.com/search?q='));
      expect(SecurityShield.normalizeUserInput('hi', engine: SearchEngine.startpage),
          startsWith('https://www.startpage.com/sp/search?query='));
      expect(SecurityShield.normalizeUserInput('hi', engine: SearchEngine.searxng, searxBase: 'searx.example.org'),
          'https://searx.example.org/search?q=hi');
      expect(SecurityShield.normalizeUserInput('hi', engine: SearchEngine.searxng), startsWith('https://duckduckgo.com/'));
    });
    test('searx base must be public https', () {
      expect(SecurityShield.parseSearxBase('http://x.example.org'), isNull);
      expect(SecurityShield.parseSearxBase('192.168.1.5'), isNull);
      expect(SecurityShield.parseSearxBase(''), isNull);
    });
  });
  group('stripTrackingParams', () {
    String clean(String u) => SecurityShield.stripTrackingParams(Uri.parse(u)).toString();
    test('removes only tracking parameters', () {
      expect(clean('https://amazon.com/item?utm_source=facebook'), 'https://amazon.com/item');
      expect(clean('https://a.com/x?id=3&utm_medium=x&fbclid=1#f'), 'https://a.com/x?id=3#f');
      expect(clean('https://a.com/?GCLID=1&q=a%20b'), 'https://a.com/?q=a%20b');
    });
    test('leaves clean URLs untouched', () {
      final u = Uri.parse('https://a.com/?q=1&page=2');
      expect(identical(SecurityShield.stripTrackingParams(u), u), isTrue);
    });
  });
}
GHOSTLEAF_EOF
mkdir -p "$(dirname test/services_test.dart)"
cat > test/services_test.dart <<'GHOSTLEAF_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/security/threat_heuristics.dart';
import 'package:ghostleaf/services/download_utils.dart';
void main() {
  group('FileNamer', () {
    test('RFC 5987 filename*', () {
      final n = FileNamer.fromHeaders(
          url: Uri.parse('https://x.com/d'), contentDisposition: "attachment; filename*=UTF-8''na%C3%AFve%20file.txt");
      expect(n, 'naïve file.txt');
    });
    test('quoted filename', () {
      expect(FileNamer.fromHeaders(url: Uri.parse('https://x.com/d'), contentDisposition: 'attachment; filename="a b.pdf"'),
          'a b.pdf');
    });
    test('falls back to URL path and MIME', () {
      expect(FileNamer.fromHeaders(url: Uri.parse('https://x.com/files/report%20final.pdf?x=1')), 'report final.pdf');
      expect(FileNamer.fromHeaders(url: Uri.parse('https://x.com/download'), mime: 'application/pdf; charset=binary'),
          'download.pdf');
    });
    test('sanitize blocks path tricks and bidi overrides', () {
      final s = FileNamer.sanitize('../../etc/passwd');
      expect(s.contains('/'), isFalse);
      expect(s.startsWith('.'), isFalse);
      expect(FileNamer.sanitize('photo${String.fromCharCode(0x202E)}gpj.exe'), 'photogpj.exe');
      expect(FileNamer.sanitize('   '), 'download');
    });
    test('long names keep their extension', () {
      final s = FileNamer.sanitize('${'a' * 300}.pdf');
      expect(s.length, 120);
      expect(s.endsWith('.pdf'), isTrue);
    });
  });
  group('RiskAnalyzer', () {
    test('by extension', () {
      expect(RiskAnalyzer.assess('setup.apk', null).level, RiskLevel.high);
      expect(RiskAnalyzer.assess('photo.jpg', null).level, RiskLevel.low);
      expect(RiskAnalyzer.assess('a.zip', null).level, RiskLevel.medium);
      expect(RiskAnalyzer.assess('invoice.pdf.exe', null).level, RiskLevel.high);
    });
    test('by content', () {
      expect(RiskAnalyzer.assess('photo.jpg', null, head: [0x4D, 0x5A, 0, 0]).level, RiskLevel.high);
      expect(RiskAnalyzer.assess('notes.txt', null, head: [0x68, 0x65, 0x6C, 0x6C]).level, RiskLevel.low);
    });
  });
  test('formatBytes', () {
    expect(formatBytes(0), '0 B');
    expect(formatBytes(1536), '1.5 KB');
    expect(formatBytes(5 * 1024 * 1024), '5.0 MB');
  });
  group('ThreatHeuristics', () {
    for (final h in ['paypa1.com', 'secure-paypal-login.xyz', 'paypal.com.evil.xyz', 'xn--pypal-4ve.com', 'amazon.zip']) {
      test('flags $h', () => expect(ThreatHeuristics.assess(h).suspicious, isTrue));
    }
    for (final h in [
      'duckduckgo.com', 'github.com', 'accounts.google.com', 'bbc.co.uk', 'en.wikipedia.org', 'amazon.in',
      'mail.yahoo.com', 'example.com', '8.8.8.8',
    ]) {
      test('allows $h', () => expect(ThreatHeuristics.assess(h).suspicious, isFalse));
    }
    test('banking hosts', () {
      expect(ThreatHeuristics.isBankingHost('netbanking.hdfcbank.com'), isTrue);
      expect(ThreatHeuristics.isBankingHost('example.com'), isFalse);
    });
  });
}
GHOSTLEAF_EOF
cat >> android/build.gradle.kts <<'GHOSTLEAF_EOF'
allprojects {
    repositories {
        maven { url = uri("https://maven.mozilla.org/maven2/") }
    }
}
GHOSTLEAF_EOF
cat >> android/app/build.gradle.kts <<'GHOSTLEAF_EOF'
android {
    compileSdk {
        version = release(37) { minorApiLevel = 2 }
    }
    defaultConfig {
        minSdk = 29
    }
    androidResources {
        // Keep underscore-prefixed asset directories available to app-owned resources.
        // Keep the other default exclusions but deliberately allow underscore directories.
        ignoreAssetsPattern = "!.svn:!.git:!.ds_store:!*.scc:.*:!CVS:!thumbs.db:!picasa.ini:!*~"
    }
    packaging {
        jniLibs { useLegacyPackaging = true }
    }
    buildTypes {
        release {
            isDebuggable = false
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}
dependencies {
    implementation("org.mozilla.geckoview:geckoview-omni:162.0.20261214154921")
    implementation("androidx.appcompat:appcompat:1.7.0")
    implementation("androidx.biometric:biometric:1.1.0")
    implementation("androidx.fragment:fragment:1.8.5")
    testImplementation("junit:junit:4.13.2")
}
GHOSTLEAF_EOF
mkdir -p android/app/src/test/java/com/ghostleaf/ghostleaf
cat > android/app/src/test/java/com/ghostleaf/ghostleaf/NetworkAddressPolicyTest.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
class NetworkAddressPolicyTest {
    @Test fun strictDohUsesKnownResolverWhenCustomUrlIsInvalid() {
        val result = GeckoHost.resolveDns(2, 3, "not-a-resolver")
        assertEquals("https://mozilla.cloudflare-dns.com/dns-query", result.uri)
        assertTrue(result.usedStrictFallback)
    }
    @Test fun opportunisticDohMayFallBackToSystemWhenCustomUrlIsInvalid() {
        val result = GeckoHost.resolveDns(1, 3, "not-a-resolver")
        assertNull(result.uri)
        assertFalse(result.usedStrictFallback)
    }
    @Test fun strictDohAcceptsValidCustomHttpsResolver() {
        val result = GeckoHost.resolveDns(2, 3, "https://resolver.example/dns-query")
        assertEquals("https://resolver.example/dns-query", result.uri)
        assertFalse(result.usedStrictFallback)
    }
    @Test fun dohOffDoesNotConfigureResolver() {
        assertNull(GeckoHost.resolveDns(0, 0, "").uri)
    }
    @Test fun blocksPrivateAndLoopbackIpv4() {
        listOf("127.0.0.1", "10.1.2.3", "192.168.1.1", "172.16.0.1", "169.254.1.2",
            "100.64.0.1", "0.0.0.0", "224.0.0.1", "192.0.2.1", "198.51.100.1", "203.0.113.1").forEach {
            assertTrue("$it must be blocked", GhostleafNetworkPolicy.isPrivateHost(it))
        }
    }
    @Test fun blocksLegacyIpv4Representations() {
        listOf("127.1", "2130706433", "0x7f000001", "0177.0.0.1").forEach {
            assertTrue("$it must be blocked", GhostleafNetworkPolicy.isPrivateHost(it))
        }
    }
    @Test fun blocksLocalNamesAndPrivateIpv6() {
        listOf("localhost", "printer.local", "router.lan", "::1", "fc00::1", "fe80::1",
            "::8.8.8.8", "2002:c0a8:101::1", "2001:0:4136:e378:8000:63bf:3fff:fdd2",
            "64:ff9b:1::1", "fec0::1", "fe80::1%wlan0").forEach {
            assertTrue("$it must be blocked", GhostleafNetworkPolicy.isPrivateHost(it))
        }
    }
    @Test fun permitsOrdinaryPublicHostsAndAddresses() {
        listOf("example.com", "8.8.8.8", "1.1.1.1", "2606:4700:4700::1111").forEach {
            assertFalse("$it should be allowed by the private-host check", GhostleafNetworkPolicy.isPrivateHost(it))
        }
    }
    @Test fun detectsHighConfidenceBrandLookalikes() {
        assertTrue(GhostleafNetworkPolicy.phishingReasons("paypa1-login.xyz").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("amazon.zip").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("xn--pypal-4ve.com").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("example.com").isEmpty())
    }
    @Test fun detectsBrandNamesHiddenInDeceptiveSubdomainsAndBaseLabels() {
        assertTrue(GhostleafNetworkPolicy.phishingReasons("paypal.com.attacker.example").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("hdfcbank.com.evil.in").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("paypal-shop.example").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("login.paypal.com").isEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("secure.hdfcbank.com").isEmpty())
    }
}
GHOSTLEAF_EOF

mkdir -p "$(dirname lib/ui/browser_screen.dart)"
cat > lib/ui/browser_screen.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../security/security_shield.dart';
import '../security/threat_heuristics.dart';
import '../services/download_manager.dart';
import '../services/download_utils.dart';
import '../services/gecko_api.dart';
import '../services/identity_controller.dart';
import '../services/native_bridge.dart';
import '../services/secure_stores.dart';
import '../services/settings_store.dart';
import 'gecko_view.dart';
import 'identity_screens.dart';
import 'screens.dart';
import 'vault_screens.dart';
const String _kExpectedCert = String.fromEnvironment('EXPECTED_CERT_SHA256');
class BrowserScreen extends StatefulWidget {
  const BrowserScreen({super.key, required this.settings});
  final AppSettings settings;
  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}
class _BrowserScreenState extends State<BrowserScreen> with WidgetsBindingObserver {
  late final PrivacyStats _stats = PrivacyStats();
  late final DownloadManager _downloads = DownloadManager(settings: widget.settings, stats: _stats);
  late final IdentityController _c = IdentityController(settings: widget.settings, stats: _stats, downloads: _downloads);
  final PasswordStore _passwords = PasswordStore();
  final TextEditingController _urlCtl = TextEditingController();
  final FocusNode _urlFocus = FocusNode();
  IntegrityReport _integrity = IntegrityReport.unknown;
  bool _booted = false;
  bool _showHome = true;
  bool _exitDialogOpen = false;
  bool _returnedFromBackground = false;
  Future<List<Map<Object?, Object?>>> _homeHistory = Future.value(const <Map<Object?, Object?>>[]);
  String? _homeHistoryIdentityId;
  String _shownUrl = '';
  AppSettings get _s => widget.settings;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _c.addListener(_syncUrl);
    _s.addListener(_onSettingsChanged);
    _c.downloadOffer.addListener(_onOffer);
    _c.redirectWarning.addListener(_onRedirectWarning);
    _c.securityWarning.addListener(_onSecurityWarning);
    _c.toast.addListener(_onToast);
    unawaited(_boot());
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c.removeListener(_syncUrl);
    _s.removeListener(_onSettingsChanged);
    _c.downloadOffer.removeListener(_onOffer);
    _c.redirectWarning.removeListener(_onRedirectWarning);
    _c.securityWarning.removeListener(_onSecurityWarning);
    _c.toast.removeListener(_onToast);
    _c.dispose();
    _downloads.dispose();
    _stats.dispose();
    _urlCtl.dispose();
    _urlFocus.dispose();
    super.dispose();
  }
  Future<void> _boot() async {
    _integrity = await NativeBridge.integrity(_kExpectedCert);
    await NativeBridge.purgeStaleTemp();
    if (!_integrity.compromised || !_s.strictIntegrity) {
      await _c.start();
      await GeckoApi.setCosmetic(_c.activeId ?? '', _s.cosmeticCleanup).then((_) {}, onError: (Object _) {});
      await GeckoApi.setAccessibility('').then((_) {}, onError: (Object _) {});
    }
    final homeIdentity = _c.activeId;
    _homeHistoryIdentityId = homeIdentity;
    _homeHistory = homeIdentity == null
        ? Future.value(const <Map<Object?, Object?>>[])
        : GeckoApi.history(homeIdentity);
    if (mounted) setState(() { _booted = true; _showHome = true; });
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _returnedFromBackground = true;
      unawaited(GeckoApi.appState(foreground: false).then((_) {}, onError: (Object _) {}));
    } else if (state == AppLifecycleState.resumed) {
      if (_returnedFromBackground) {
        _returnedFromBackground = false;
        _urlFocus.unfocus();
        if (mounted) {
          setState(() => _showHome = true);
          _shownUrl = '';
          _urlCtl.clear();
        }
      }
      unawaited(() async {
        try {
          await GeckoApi.appState(foreground: true);
          await _c.refreshIdentities();
          final a = _c.active;
          if (a != null && !a.isLocked && _c.tabs.isEmpty) await _c.loadTabs();
        } catch (_) {
        }
      }());
    }
  }
  void _onSettingsChanged() {
    unawaited(GeckoApi.setAccessibility('').then((_) {}, onError: (Object _) {}));
  }
  void _syncUrl() {
    final identityId = _c.activeId;
    if (identityId != _homeHistoryIdentityId) {
      // Never keep the previous identity's recent-site Future attached to Home.
      _homeHistoryIdentityId = identityId;
      _homeHistory = identityId == null
          ? Future.value(const <Map<Object?, Object?>>[])
          : GeckoApi.history(identityId);
      if (mounted) setState(() {});
    }
    final t = _c.selected;
    final u = _showHome ? '' : (t?.url ?? '');
    if (u != _shownUrl && !_urlFocus.hasFocus) {
      _shownUrl = u;
      _urlCtl.value = TextEditingValue(
        text: u,
        selection: TextSelection.collapsed(offset: u.length),
      );
    }
  }
  void _onToast() {
    final m = _c.toast.value;
    if (m == null || !mounted) return;
    _c.toast.value = null;
    _toast(m);
  }
  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 4)));
  }
  void _onSecurityWarning() {
    if (mounted) setState(() {});
  }
  bool _redirectDialogOpen = false;
  void _onRedirectWarning() {
    final warning = _c.redirectWarning.value;
    if (warning == null || !mounted || _redirectDialogOpen) return;
    _c.redirectWarning.value = null;
    _redirectDialogOpen = true;
    unawaited(_showRedirectWarning(warning).whenComplete(() => _redirectDialogOpen = false));
  }
  Future<void> _showRedirectWarning(Map<Object?, Object?> warning) async {
    final identityId = (warning['identityId'] ?? '').toString();
    final tabId = (warning['tabId'] ?? '').toString();
    final from = (warning['from'] ?? 'current site').toString();
    final to = (warning['to'] ?? 'unknown site').toString();
    final reason = (warning['reason'] ?? '').toString();
    final phishing = reason.startsWith('Potential phishing site');
    if (identityId.isEmpty || tabId.isEmpty) return;
    final choice = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF111827),
          icon: const Icon(Icons.shield_outlined, color: Color(0xFFFBBF24), size: 34),
          title: Text(phishing ? 'Potential phishing site blocked' : 'Redirect stopped by Domain Lock',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(phishing
                ? 'GhostLeaf detected warning signs in this website address. The page was stopped before it could load.'
                : 'This page tried to move you to a different website automatically.',
                style: const TextStyle(color: Color(0xFFE5E7EB))),
            if (phishing) ...[
              const SizedBox(height: 10),
              Text(reason.replaceFirst('Potential phishing site blocked: ', ''),
                  style: const TextStyle(color: Color(0xFFFBBF24), fontSize: 12)),
            ],
            const SizedBox(height: 14),
            const Text('FROM', style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.bold)),
            SelectableText(from, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text('DESTINATION', style: TextStyle(color: Color(0xFFFBBF24), fontSize: 11, fontWeight: FontWeight.bold)),
            SelectableText(to, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text(phishing
                ? 'Proceed once allows only this exact URL one time. GhostLeaf will check later navigations again.'
                : 'Open once approves only this destination navigation. Domain Lock stays enabled for later redirects.',
                style: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 12)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Stay here', style: TextStyle(color: Color(0xFFE5E7EB)))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(phishing ? 'Proceed once' : 'Open once')),
          ],
        ),
    );
    if (choice == true && mounted && _c.activeId == identityId && _c.selectedTabId == tabId) {
      try {
        // Both phishing and Domain Lock retain the exact blocked HTTPS URL natively.
        // Consume that pending URL once; never reconstruct it from the hostname-only event.
        await GeckoApi.approveNavigationOnce(identityId, tabId);
        await _c.loadTabs();
      } on NativeFailure catch (e) {
        _toast(e.toString());
      }
    }
  }
  Future<void> _submit(String text) async {
    _urlFocus.unfocus();
    final url = SecurityShield.normalizeUserInput(text, engine: _s.searchEngine, searxBase: _s.searxBase);
    if (mounted) setState(() => _showHome = false);
    await _c.navigateFromHome(url);
    final id = _c.activeId;
    if (id != null) unawaited(GeckoApi.touch(id).then((_) {}, onError: (Object _) {}));
  }
  Future<void> _home() async {
    _urlFocus.unfocus();
    final id = _c.activeId;
    _homeHistoryIdentityId = id;
    _homeHistory = id == null
        ? Future.value(const <Map<Object?, Object?>>[])
        : GeckoApi.history(id);
    if (mounted) {
      setState(() => _showHome = true);
      _shownUrl = '';
      _urlCtl.clear();
    }
  }
  Future<void> _navigateFromHome(String input) async {
    final url = SecurityShield.normalizeUserInput(input, engine: _s.searchEngine, searxBase: _s.searxBase);
    if (mounted) setState(() => _showHome = false);
    await _c.navigateFromHome(url);
  }
  void _focusSearch() {
    if (mounted) setState(() => _showHome = true);
    _urlFocus.requestFocus();
    _urlCtl.selection = TextSelection(baseOffset: 0, extentOffset: _urlCtl.text.length);
  }
  Future<void> _showMoreSheet() async {
    if (_c.fullScreen || !mounted) return;
    var closeScheduled = false;
    final actions = <(String, IconData, String)>[
      ('newTab', Icons.add_box_outlined, 'New tab'),
      ('bookmark', Icons.bookmark_add_outlined, 'Bookmark this page'),
      ('saveLater', Icons.bookmark_added_outlined, 'Save to reading list'),
      ('readingList', Icons.bookmark_added_outlined, 'Open reading list'),
      ('history', Icons.history, 'History'),
      ('downloads', Icons.download_outlined, 'Downloads and vault'),
      ('passwords', Icons.key_outlined, 'Password vault'),
      ('reader', Icons.chrome_reader_mode_outlined, 'Reader mode'),
      ('translate', Icons.translate, 'Translate page'),
      ('find', Icons.search, 'Find in page'),
      ('desktop', Icons.desktop_windows_outlined, 'Toggle desktop site'),
      ('copyLink', Icons.link, 'Copy page link'),
      ('report', Icons.shield_outlined, 'Site privacy report'),
      ('security', Icons.security, 'Security centre'),
      ('privacy', Icons.privacy_tip_outlined, 'Privacy centre'),
      ('settings', Icons.settings_outlined, 'Settings'),
      ('exit', Icons.exit_to_app, 'Exit GhostLeaf'),
    ];
    final dark = Theme.of(context).brightness == Brightness.dark;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBar,
      builder: (ctx) => AnimatedBuilder(
        animation: _c,
        builder: (ctx, _) {
          if (_c.fullScreen && !closeScheduled) {
            closeScheduled = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (ctx.mounted) Navigator.of(ctx).pop();
            });
          }
          return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.88),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(8, 4, 8, 10),
                child: Row(children: [
                  Expanded(child: Text('More', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                  Text('All actions', style: TextStyle(fontSize: 11, color: Colors.grey)),
                ]),
              ),
              Flexible(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 5,
                  crossAxisSpacing: 7,
                  childAspectRatio: 2.85,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (final action in actions)
                      Material(
                        color: dark ? const Color(0xFF1F2937) : const Color(0xFFFFFFFF),
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            Navigator.pop(ctx);
                            unawaited(_menu(action.$1));
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            child: Row(children: [
                              Icon(action.$2, size: 18, color: action.$1 == 'exit' ? Colors.redAccent : kGreen),
                              const SizedBox(width: 7),
                              Expanded(child: Text(
                                action.$3,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                                  color: action.$1 == 'exit' ? Colors.redAccent : null),
                              )),
                            ]),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ]),
          ),
        ),
          );
        },
      ),
    );
  }
  Future<void> _tabAction(Future<void> Function(String id, String tab) f) async {
    final id = _c.activeId;
    final t = _c.selectedTabId;
    if (id == null || t == null) return;
    try {
      await f(id, t);
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  void _onOffer() {
    final o = _c.downloadOffer.value;
    if (o == null || !mounted) return;
    _c.downloadOffer.value = null;
    unawaited(_askDownload(o));
  }
  Future<void> _askDownload(Map<Object?, Object?> o) async {
    final name = (o['name'] ?? 'download').toString();
    final mime = (o['mime'] ?? '').toString();
    final len = (o['length'] as num?)?.toInt() ?? -1;
    final url = Uri.tryParse((o['url'] ?? '').toString());
    final identity = (o['identityId'] ?? '').toString();
    final token = (o['token'] ?? '').toString();
    if (identity.isEmpty || token.isEmpty || url == null ||
        (url.scheme != 'https' && url.scheme != 'http')) {
      await _c.declineDownload(o);
      _toast('This download offer is invalid or has expired.');
      return;
    }
    final risk = RiskAnalyzer.assess(name, mime.isEmpty ? null : mime);
    if (widget.settings.blockRiskyDownloads && risk.level == RiskLevel.high) {
      await _c.declineDownload(o);
      _toast('Blocked a high-risk download. You can change this in Settings.');
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Download file?'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('${url.host}${len > 0 ? '  ·  ${_size(len)}' : ''}', style: const TextStyle(color: Colors.white60, fontSize: 12)),
          if (risk.level != RiskLevel.low) Padding(padding: const EdgeInsets.only(top: 8), child: Text('⚠ ${risk.note}', style: const TextStyle(color: Colors.orange))),
          const SizedBox(height: 8),
          const Text('The file is encrypted into the vault. Nothing is saved to shared storage.', style: TextStyle(fontSize: 11, color: Colors.white54)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, 'no'), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'download'), child: const Text('Download securely')),
        ],
      ),
    );
    if (!mounted) {
      await _c.declineDownload(o);
      return;
    }
    if (choice == 'download') {
      final started = await _c.acceptDownload(o);
      if (started) _toast('Added to downloads');
    } else {
      await _c.declineDownload(o);
    }
  }
  String _size(int b) {
    if (b >= 1 << 30) return '${(b / (1 << 30)).toStringAsFixed(1)} GB';
    if (b >= 1 << 20) return '${(b / (1 << 20)).toStringAsFixed(1)} MB';
    return '${math.max(1, b ~/ 1024)} KB';
  }
  Future<void> _reader() async {
    final id = _c.activeId;
    final t = _c.selectedTabId;
    if (id == null || t == null) return;
    try {
      final res = await GeckoApi.pageTool(id, t, 'reader');
      final list = res['blocks'];
      final blocks = <ReaderBlock>[
        if (list is List)
          for (final b in list)
            if (b is Map) ReaderBlock((b['t'] ?? 'P').toString(), (b['x'] ?? '').toString()),
      ];
      if (blocks.isEmpty) return _toast('No readable article found on this page');
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReaderScreen(title: (res['title'] ?? '').toString(), blocks: blocks)));
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _translatePage() async {
    final tab = _c.selected;
    if (tab == null || tab.url.isEmpty) return _toast('Open a webpage first');
    final page = Uri.tryParse(tab.url);
    if (page == null || !page.hasScheme || !{'http', 'https'}.contains(page.scheme)) {
      return _toast('This page cannot be translated');
    }
    const languages = <(String, String)>[
      ('Hindi', 'hi'), ('English', 'en'), ('Bengali', 'bn'), ('Tamil', 'ta'),
      ('Telugu', 'te'), ('Marathi', 'mr'), ('Gujarati', 'gu'), ('Kannada', 'kn'),
      ('Malayalam', 'ml'), ('Punjabi', 'pa'), ('Urdu', 'ur'),
      ('French', 'fr'), ('German', 'de'), ('Spanish', 'es'), ('Japanese', 'ja'),
    ];
    final target = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: kBar,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Translate page', style: TextStyle(fontWeight: FontWeight.bold))),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('The page URL will be sent to Google Translate. Choose a language.',
                  style: TextStyle(color: Colors.white60, fontSize: 12)),
            ),
            for (final language in languages)
              ListTile(
                leading: const Icon(Icons.translate),
                title: Text(language.$1),
                onTap: () => Navigator.pop(ctx, language.$2),
              ),
          ],
        ),
      ),
    );
    if (target == null || !mounted) return;
    final translated = Uri.https('translate.google.com', '/translate', {
      'sl': 'auto',
      'tl': target,
      'u': page.toString(),
    }).toString();
    await _navigateFromHome(translated);
  }
  Future<void> _findPage(String query, {bool backward = false}) async {
    final id = _c.activeId;
    final tab = _c.selected;
    if (id == null || tab == null) return _toast('Open a webpage first');
    try {
      final found = await GeckoApi.findPage(id, tab.id, query, backward: backward);
      if (query.isNotEmpty) _toast(found ? 'Match found' : 'No further match');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _findInPage() async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Find in page'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(hintText: 'Search this page'),
          onSubmitted: (value) => unawaited(_findPage(value)),
        ),
        actions: [
          TextButton(onPressed: () => unawaited(_findPage('')), child: const Text('Clear')),
          TextButton(onPressed: () => unawaited(_findPage(controller.text, backward: true)), child: const Text('Previous')),
          FilledButton(onPressed: () => unawaited(_findPage(controller.text)), child: const Text('Next')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
    controller.dispose();
  }
  Future<void> _toggleDesktopSite() async {
    final id = _c.activeId;
    final tab = _c.selected;
    if (id == null || tab == null || tab.url.isEmpty) return _toast('Open a webpage first');
    try {
      final enabled = await GeckoApi.toggleDesktopMode(id, tab.id);
      _toast(enabled ? 'Desktop site requested. Reloading page…' : 'Mobile site requested. Reloading page…');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _copyPageLink() async {
    final url = _c.selected?.url ?? '';
    if (url.isEmpty) return _toast('Open a webpage first');
    await Clipboard.setData(ClipboardData(text: url));
    _toast('Page link copied');
  }
  Future<void> _report() async {
    final id = _c.activeId;
    final tab = _c.selected;
    if (id == null || tab == null) return;
    final host = tab.host;
    if (host.isEmpty) return _toast('Open a page first');
    var hosts = <String>{};
    var cookies = 0;
    try {
      final res = await GeckoApi.pageTool(id, tab.id, 'report');
      final h = res['hosts'];
      if (h is List) hosts = {for (final x in h) x.toString()};
      cookies = (res['cookies'] as num?)?.toInt() ?? 0;
    } on NativeFailure {
    }
    final base = SecurityShield.baseDomain(host);
    final third = hosts.where((h) => h.isNotEmpty && SecurityShield.baseDomain(h) != base).toSet();
    final trackers = third.where(SecurityShield.isTrackerOrAdHost).length;
    final verdict = ThreatHeuristics.assess(host);
    var score = 100;
    score -= math.min(40, third.length * 4);
    score -= math.min(45, trackers * 15);
    score -= math.min(10, cookies);
    if (!tab.url.startsWith('https://')) score -= 50;
    if (verdict.suspicious) score -= 30;
    score = math.max(0, score);
    final report = SiteReport(
      host: host,
      score: score,
      grade: SiteReport.gradeFor(score),
      thirdParties: third.length,
      trackerHits: trackers,
      blockedByEngine: tab.blocked,
      cookies: cookies,
      notes: verdict.reasons,
    );
    if (!mounted) return;
    await showModalBottomSheet<void>(context: context, builder: (_) => SiteReportSheet(report: report));
  }
  Future<void> _bookmarkThis() async {
    final id = _c.activeId;
    final t = _c.selected;
    if (id == null || t == null || t.url.isEmpty) return;
    try {
      await GeckoApi.addBookmark(id, t.url, t.title);
      _toast('Bookmarked in ${_c.active?.name ?? 'this identity'}');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _openBookmarks() async {
    final id = _c.activeId;
    if (id == null) return;
    final url = await Navigator.of(context).push<String>(MaterialPageRoute<String>(builder: (_) => BookmarksScreen(identityId: id, title: 'Bookmarks: ${_c.active?.name ?? ''}')));
    if (url != null) {
      if (mounted) setState(() => _showHome = false);
      if (_c.selectedTabId == null) await _c.newTab(url: url); else await _c.go(url);
    }
  }
  Future<void> _saveForLater() async {
    final id = _c.activeId;
    final t = _c.selected;
    if (id == null || t == null || t.url.isEmpty) return _toast('Open a webpage first');
    try {
      await GeckoApi.saveReadingItem(id, t.url, t.title);
      _toast('Saved to Reading List');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    }
  }
  Future<void> _openReadingList() async {
    final id = _c.activeId;
    if (id == null) return;
    final url = await Navigator.of(context).push<String>(MaterialPageRoute<String>(
      builder: (_) => ReadingListScreen(identityId: id, title: 'Reading List: ${_c.active?.name ?? ''}')));
    if (url != null) {
      if (mounted) setState(() => _showHome = false);
      if (_c.selectedTabId == null) await _c.newTab(url: url); else await _c.go(url);
    }
  }
  Future<void> _openHistory() async {
    final id = _c.activeId;
    if (id == null) return;
    final url = await Navigator.of(context).push<String>(MaterialPageRoute<String>(builder: (_) => HistoryScreen(identityId: id, title: 'History: ${_c.active?.name ?? ''}')));
    if (url != null) {
      if (mounted) setState(() => _showHome = false);
      if (_c.selectedTabId == null) await _c.newTab(url: url); else await _c.go(url);
    }
  }
  Future<bool> _authForVault() async {
    if (!_c.credential && !_c.biometric) return true;
    try {
      return await GeckoApi.authenticate('Open the password vault');
    } on NativeFailure {
      return false;
    }
  }
  Future<void> _openPasswords() async {
    if (!await _authForVault()) return;
    if (!mounted) return;
    final host = _c.selected?.host ?? '';
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PasswordsScreen(store: _passwords, currentHost: host)));
    _passwords.forget();
  }
  Future<void> _openDownloads() async {
    if (!await _authForVault()) return;
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DownloadsScreen(manager: _downloads)));
  }
  Future<void> _closeOtherTabs(String keepId) async {
    final identityId = _c.activeId;
    if (identityId == null) return;
    final targets = List<TabInfo>.from(_c.tabs.where((tab) => tab.id != keepId));
    for (final tab in targets) {
      await GeckoApi.closeTab(identityId, tab.id);
    }
    await _c.loadTabs();
    if (_c.tabs.any((tab) => tab.id == keepId)) await _c.selectTab(keepId);
    if (mounted) setState(() => _showHome = false);
  }
  Future<void> _closeAllTabs() async {
    final identityId = _c.activeId;
    if (identityId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Close all tabs?'),
        content: Text('Close all ${_c.tabs.length} tabs in ${_c.active?.name ?? 'this identity'}? Other identities are not affected.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Close all')),
        ],
      ),
    );
    if (confirmed != true) return;
    for (final tab in List<TabInfo>.from(_c.tabs)) {
      await GeckoApi.closeTab(identityId, tab.id);
    }
    await _c.loadTabs();
    if (mounted) setState(() => _showHome = true);
  }
  Future<void> _showTabActions(TabInfo tab) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: kBar,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(tab.label, maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: Text(tab.host)),
          ListTile(leading: const Icon(Icons.open_in_browser), title: const Text('Switch to tab'), onTap: () => Navigator.pop(ctx, 'select')),
          ListTile(leading: Icon(tab.pinned ? Icons.push_pin : Icons.push_pin_outlined), title: Text(tab.pinned ? 'Unpin tab' : 'Pin tab'), onTap: () => Navigator.pop(ctx, 'pin')),
          ListTile(leading: const Icon(Icons.tab_unselected), title: const Text('Close other tabs'), onTap: () => Navigator.pop(ctx, 'others')),
          ListTile(leading: const Icon(Icons.close), title: const Text('Close tab'), onTap: () => Navigator.pop(ctx, 'close')),
        ]),
      ),
    );
    final id = _c.activeId;
    if (id == null || !mounted) return;
    if (choice == 'select') {
      setState(() => _showHome = false);
      await _c.selectTab(tab.id);
    } else if (choice == 'pin') {
      await GeckoApi.pinTab(id, tab.id, !tab.pinned);
      await _c.loadTabs();
    } else if (choice == 'others') {
      await _closeOtherTabs(tab.id);
    } else if (choice == 'close') {
      await _c.closeTab(tab.id);
    }
  }
  Future<void> _showTabs() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBar,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        maxChildSize: 0.96,
        builder: (ctx, scroll) => ListenableBuilder(
          listenable: _c,
          builder: (ctx, _) => ListView(controller: scroll, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Column(children: [
                Row(children: [
                  Expanded(child: Text('Tabs · ${_c.active?.name ?? ''}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      unawaited(_c.newTab());
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('New tab'),
                  ),
                ]),
                Row(children: [
                  TextButton(onPressed: _c.selectedTabId == null || _c.tabs.length < 2 ? null : () => unawaited(_closeOtherTabs(_c.selectedTabId!)), child: const Text('Close others')),
                  const Spacer(),
                  TextButton(onPressed: _c.tabs.isEmpty ? null : () {
                    Navigator.pop(ctx);
                    unawaited(_closeAllTabs());
                  }, child: const Text('Close all')),
                ]),
              ]),
            ),
            if (_c.tabs.isEmpty)
              const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No open tabs. Create a new tab to start browsing.'))),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.18,
              children: [
                for (final t in _c.tabs)
                  Card(
                    color: t.id == _c.selectedTabId ? const Color(0xFF1D3432) : kCard,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        Navigator.pop(ctx);
                        if (mounted) setState(() => _showHome = false);
                        unawaited(_c.selectTab(t.id));
                      },
                      onLongPress: () {
                        Navigator.pop(ctx);
                        unawaited(_showTabActions(t));
                      },
                      child: Stack(children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Icon(ThreatHeuristics.isBankingHost(t.host) ? Icons.account_balance : (t.pinned ? Icons.push_pin : Icons.public), color: kGreen, size: 22),
                            const Spacer(),
                            Text(t.label, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 3),
                            Text(t.host, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white54)),
                          ]),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: IconButton(
                            tooltip: 'Close tab',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => unawaited(_c.closeTab(t.id)),
                          ),
                        ),
                        if (t.loading)
                          const Positioned(left: 0, right: 0, bottom: 0, child: LinearProgressIndicator(minHeight: 2)),
                      ]),
                    ),
                  ),
              ],
            ),
          ]),
        ),
      ),
    );
  }
  Future<void> _menu(String v) async {
    switch (v) {
      case 'newTab':
        return _c.newTab();
      case 'bookmark':
        return _bookmarkThis();
      case 'bookmarks':
        return _openBookmarks();
      case 'saveLater':
        return _saveForLater();
      case 'readingList':
        return _openReadingList();
      case 'history':
        return _openHistory();
      case 'reader':
        return _reader();
      case 'translate':
        return _translatePage();
      case 'find':
        return _findInPage();
      case 'desktop':
        return _toggleDesktopSite();
      case 'copyLink':
        return _copyPageLink();
      case 'report':
        return _report();
      case 'downloads':
        return _openDownloads();
      case 'passwords':
        return _openPasswords();
      case 'security':
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SecurityCenterScreen(controller: _c, settings: _s)));
        return;
      case 'privacy':
        await Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => PrivacyScreen(stats: _stats, settings: _s, integrity: _integrity, identity: _c.active, biometric: _c.biometric || _c.credential)));
        return;
      case 'settings':
        final settingsIdentity = _c.activeId;
        if (settingsIdentity == null) return;
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SettingsScreen(settings: _s, identityId: settingsIdentity)));
        if (mounted) setState(() {});
        unawaited(GeckoApi.setCosmetic(_c.activeId ?? '', _s.cosmeticCleanup).then((_) {}, onError: (Object _) {}));
        return;
      case 'lock':
        final id = _c.activeId;
        if (id != null) await GeckoApi.lock(id);
        return;
      case 'exit':
        await _exitApp();
        return;
    }
  }
  Future<void> _quickPanic() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quick Panic'),
        content: Text(_s.panicWipesVault
          ? 'This will destroy all temporary identities, lock every permanent identity, cancel active downloads, and permanently erase the encrypted download vault.'
          : 'This will destroy all temporary identities, lock every permanent identity, and cancel active downloads. Permanent identity data and saved vault downloads will be kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm panic'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final authenticated = await GeckoApi.authenticate('Confirm Quick Panic');
      if (!authenticated || !mounted) {
        _toast('Quick Panic cancelled: device authentication was not completed.');
        return;
      }
      await _downloads.cancelAll();
      await GeckoApi.panic('quick', wipeVault: _s.panicWipesVault);
      _stats.bump(wipe: 1);
      await _c.refreshIdentities();
      final current = _c.activeId;
      if (current == null || _c.identities.every((i) => i.id != current)) {
        if (_c.identities.isNotEmpty) await _c.switchTo(_c.identities.first.id);
      } else {
        await _c.loadTabs();
      }
      _toast('Quick Panic complete. Temporary identities removed; permanent identities are locked. Unlock an identity to continue.');
    } on NativeFailure catch (e) {
      _toast(e.toString());
    } catch (e) {
      _toast('Quick Panic failed: $e');
    }
  }
  Future<void> _exitApp() async {
    // Back can be delivered more than once while the confirmation dialog is opening.
    // Keep one exit transaction active so duplicate dialogs cannot race each other.
    if (_exitDialogOpen || !mounted) return;
    _exitDialogOpen = true;
    try {
      final leave = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Exit GhostLeaf?'),
          content: const Text('Open tabs will be saved according to their identity settings.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Exit')),
          ],
        ),
      );
      if (leave != true || !mounted) return;
      _urlFocus.unfocus();
      setState(() {
        _showHome = true;
        _shownUrl = '';
        _urlCtl.clear();
      });
      try {
        await _downloads.cancelAll();
        await GeckoApi.appState(foreground: false);
      } catch (e) {
        if (mounted) _toast('Could not clean downloads or save tabs before exit: $e');
        return;
      }
      if (mounted) SystemNavigator.pop();
    } finally {
      _exitDialogOpen = false;
    }
  }
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = const [
      Color(0xFF10B981), Color(0xFF3B82F6), Color(0xFF8B5CF6),
      Color(0xFFEC4899), Color(0xFFF59E0B), Color(0xFF34D399),
      Color(0xFFFB7185), Color(0xFF6366F1), Color(0xFF14B8A6),
    ][_s.accentColor.clamp(0, 8).toInt()];
    kBar = dark ? const Color(0xFF111827) : const Color(0xFFE8EDF2);
    kCard = dark ? const Color(0xFF1F2937) : const Color(0xFFFFFFFF);
    kGreen = accent;
    if (!_booted) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_integrity.compromised && _s.strictIntegrity) {
      return IntegrityBlockedScreen(report: _integrity, onExit: () => SystemNavigator.pop());
    }
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        if (_c.fatal != null) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.orange),
                  const SizedBox(height: 12),
                  const Text('The browser engine could not start', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(_c.fatal!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: () {
                    _c.fatal = null;
                    unawaited(_c.start());
                  }, child: const Text('Try again')),
                ]),
              ),
            ),
          );
        }
        final a = _c.active;
        final t = _c.selected;
        final verdict = t == null ? ThreatVerdict.clean : ThreatHeuristics.assess(t.host);
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            final homeUrl = SecurityShield.homeFor(_s.searchEngine, searxBase: _s.searxBase);
            // The Home screen is a browser UI state, not a navigation entry in Gecko history.
            // Pressing Back from Home must exit even when the selected tab still holds a prior page.
            if (_showHome || (t != null && t.url == homeUrl)) {
              unawaited(_exitApp());
            } else if (t != null && t.canBack) {
              unawaited(_tabAction(GeckoApi.back));
            } else if (_c.tabs.length > 1 && t != null) {
              unawaited(_c.closeTab(t.id));
            } else {
              unawaited(_exitApp());
            }
          },
          child: Scaffold(
            resizeToAvoidBottomInset: true,
            body: SafeArea(
              child: Column(children: [
                _topBar(a, t),
                if (_c.securityWarning.value != null)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFF7F1D1D),
                    padding: const EdgeInsets.fromLTRB(12, 9, 4, 9),
                    child: Row(children: [
                      const Icon(Icons.shield_outlined, color: Color(0xFFFCA5A5), size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_c.securityWarning.value!, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))),
                      IconButton(tooltip: 'Dismiss warning', visualDensity: VisualDensity.compact, onPressed: () => _c.securityWarning.value = null, icon: const Icon(Icons.close, color: Colors.white70, size: 18)),
                    ]),
                  ),
                if (_s.bankingOnlyMode)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFF064E3B),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    child: const Row(children: [
                      Icon(Icons.account_balance, color: Color(0xFF6EE7B7), size: 17),
                      SizedBox(width: 8),
                      Expanded(child: Text('BANKING-ONLY MODE ACTIVE · Only approved financial sites can open', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700))),
                    ]),
                  ),
                if (t != null && t.loading) LinearProgressIndicator(value: t.progress > 0 ? t.progress / 100 : null, minHeight: 2, color: kGreen),
                if (verdict.suspicious)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFF451A03),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFFBBF24), size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text('POSSIBLE LOOK-ALIKE SITE\n${verdict.reasons.join('; ')}',
                          style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600))),
                    ]),
                  ),
                Expanded(child: _body(a, t)),
                _bottomBar(a, t),
              ]),
            ),
          ),
        );
      },
    );
  }
  Widget _body(IdentityInfo? a, TabInfo? t) {
    if (a == null) return const Center(child: CircularProgressIndicator());
    if (a.isLocked) return IdentityLockedView(key: ValueKey<String>('lock-${a.id}'), controller: _c, identity: a);
    if (_showHome) return _homeDashboard(a, t);
    if (t == null) return const Center(child: CircularProgressIndicator());
    return GeckoSurface(identityId: a.id, tabId: t.id);
  }
  Widget _homeDashboard(IdentityInfo identity, TabInfo? tab) {
    final secure = tab?.secure ?? false;
    final compact = _s.compactMode;
    final gap = compact ? 12.0 : 20.0;
    return ListView(
      padding: EdgeInsets.fromLTRB(compact ? 14 : 20, compact ? 16 : 28, compact ? 14 : 20, 24),
      children: [
        SizedBox(height: compact ? 2 : 10),
        const Center(child: Icon(Icons.eco, size: 42, color: Color(0xFF5EEAD4))),
        const SizedBox(height: 8),
        const Center(child: Text('GhostLeaf', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: 0.4))),
        const Center(child: Text('Private browsing, on your terms', style: TextStyle(color: Colors.white60, fontSize: 12))),
        SizedBox(height: gap),
        Card(color: kCard, child: ListTile(
          leading: Icon(Icons.shield_outlined, color: secure ? kGreen : Colors.white54, size: 28),
          title: Text(secure ? 'Secure connection' : 'Security overview'),
          subtitle: Text('${tab?.blocked ?? 0} trackers blocked · ${identity.name} identity'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => unawaited(_menu('security')),
        )),
        SizedBox(height: gap),
        const Text('Quick access', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final site in const <(String, String, IconData)>[
            ('DuckDuckGo', 'https://duckduckgo.com', Icons.search),
            ('YouTube', 'https://www.youtube.com', Icons.play_circle_outline),
            ('Wikipedia', 'https://www.wikipedia.org', Icons.menu_book_outlined),
            ('GitHub', 'https://github.com', Icons.code),
          ])
            ActionChip(avatar: Icon(site.$3, size: 18), label: Text(site.$1), onPressed: () => unawaited(_navigateFromHome(site.$2))),
        ]),
        if (_s.showLibrary) ...[
          SizedBox(height: gap),
          const Text('Your library', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Card(color: kCard, child: Column(children: [
            ListTile(leading: const Icon(Icons.bookmarks_outlined), title: const Text('Bookmarks'), trailing: const Icon(Icons.chevron_right), onTap: _openBookmarks),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.bookmark_added_outlined), title: const Text('Reading List'), trailing: const Icon(Icons.chevron_right), onTap: _openReadingList),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.download_outlined), title: const Text('Downloads'), trailing: const Icon(Icons.chevron_right), onTap: _openDownloads),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.history), title: const Text('History'), trailing: const Icon(Icons.chevron_right), onTap: _openHistory),
          ])),
        ],
        if (_s.showRecentlyVisited) ...[
          SizedBox(height: gap),
          Row(children: [
            const Expanded(child: Text('Recently visited', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
            TextButton(onPressed: _openHistory, child: const Text('See all')),
          ]),
          FutureBuilder<List<Map<Object?, Object?>>>(future: _homeHistory, builder: (context, snapshot) {
            final rows = snapshot.data ?? const <Map<Object?, Object?>>[];
            if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
            if (rows.isEmpty) return const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Text('Your recent sites will appear here when history is enabled.', style: TextStyle(color: Colors.white54)));
            return Card(color: kCard, child: Column(children: [
              for (final row in rows.take(5))
                ListTile(dense: true, leading: const Icon(Icons.public, size: 19),
                  title: Text((row['title'] ?? row['url'] ?? 'Website').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text((row['url'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => unawaited(_navigateFromHome((row['url'] ?? '').toString()))),
            ]));
          }),
        ],
      ],
    );
  }
  Widget _topBar(IdentityInfo? a, TabInfo? t) {
    return Container(
      color: kBar,
      padding: const EdgeInsets.fromLTRB(6, 4, 2, 4),
      child: Row(children: [
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => showIdentitySwitcher(context, _c),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: a == null ? const Icon(Icons.person) : IdentityAvatar(identity: a, size: 34),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: TextField(
            controller: _urlCtl,
            focusNode: _urlFocus,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.go,
            style: const TextStyle(fontSize: 14),
            onSubmitted: _submit,
            onTap: () => _urlCtl.selection = TextSelection(baseOffset: 0, extentOffset: _urlCtl.text.length),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: kCard,
              hintText: 'Search or enter address',
              prefixIcon: Icon(t != null && t.secure ? Icons.lock : Icons.lock_open, size: 16, color: t != null && t.secure ? kGreen : Colors.white38),
              prefixIconConstraints: const BoxConstraints(minWidth: 32),
              suffixIcon: t == null || _showHome ? null : IconButton(tooltip: t.loading ? 'Stop loading' : 'Refresh', visualDensity: VisualDensity.compact, icon: Icon(t.loading ? Icons.close : Icons.refresh, size: 19), onPressed: a == null || a.isLocked ? null : () => _tabAction(t.loading ? GeckoApi.stop : GeckoApi.reload)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            ),
          ),
        ),
        if (t != null && t.blocked > 0)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Tooltip(message: '${t.blocked} trackers blocked', child: Chip(avatar: Icon(Icons.shield, size: 14, color: kGreen), label: Text('${t.blocked}', style: const TextStyle(fontSize: 11)), visualDensity: VisualDensity.compact, padding: EdgeInsets.zero)),
          ),
        IconButton(icon: const Icon(Icons.exit_to_app, size: 21), tooltip: 'Exit GhostLeaf', onPressed: _exitApp),
        IconButton(icon: const Icon(Icons.local_fire_department, color: Color(0xFFEF4444), size: 22), tooltip: 'Quick panic', onPressed: _quickPanic),
      ]),
    );
  }
  Widget _bottomBar(IdentityInfo? a, TabInfo? t) {
    final locked = a == null || a.isLocked;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: kBar,
        border: Border(top: BorderSide(color: dark ? Colors.white10 : const Color(0xFFD5DCE5))),
      ),
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        _navItem(Icons.home_outlined, 'Home', _showHome, _home),
        _navItem(Icons.bookmarks_outlined, 'Bookmarks', false, _openBookmarks, disabled: locked),
        _navItem(Icons.search, 'Search', false, _focusSearch, disabled: locked),
        _navItem(Icons.tab, 'Tabs ${_c.tabs.length}', false, _showTabs, disabled: locked),
        _navItem(Icons.more_horiz, 'More', false, _showMoreSheet),
      ]),
    );
  }
  Widget _navItem(IconData icon, String label, bool selected, VoidCallback action, {bool disabled = false}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final inactive = dark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final disabledColor = dark ? const Color(0xFF64748B) : const Color(0xFF94A3B8);
    return Expanded(
      child: InkWell(
        onTap: disabled ? null : action,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 21, color: disabled ? disabledColor : selected ? kGreen : inactive),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 10, fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: disabled ? disabledColor : selected ? kGreen : inactive)),
          ]),
        ),
      ),
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/ui/gecko_view.dart)"
cat > lib/ui/gecko_view.dart <<'GHOSTLEAF_EOF'
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
class GeckoSurface extends StatelessWidget {
  const GeckoSurface({super.key, required this.identityId, required this.tabId});
  final String identityId;
  final String tabId;
  static const String viewType = 'ghostleaf/gecko';
  @override
  Widget build(BuildContext context) {
    return PlatformViewLink(
      key: ValueKey<String>('$identityId/$tabId'),
      viewType: viewType,
      surfaceFactory: (BuildContext context, PlatformViewController controller) {
        return AndroidViewSurface(
          controller: controller as AndroidViewController,
          gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
            Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
          },
          hitTestBehavior: PlatformViewHitTestBehavior.opaque,
        );
      },
      onCreatePlatformView: (PlatformViewCreationParams params) {
        return PlatformViewsService.initExpensiveAndroidView(
          id: params.id,
          viewType: viewType,
          layoutDirection: TextDirection.ltr,
          creationParams: <String, Object?>{'identityId': identityId, 'tabId': tabId},
          creationParamsCodec: const StandardMessageCodec(),
          onFocus: () => params.onFocusChanged(true),
        )
          ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
          ..create();
      },
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/ui/identity_screens.dart)"
cat > lib/ui/identity_screens.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'package:flutter/material.dart';
import '../services/gecko_api.dart';
import '../services/identity_controller.dart';
import '../services/settings_store.dart';
import 'screens.dart';
const Map<String, IconData> kIdentityIcons = {
  'person': Icons.person,
  'work': Icons.work,
  'shopping': Icons.shopping_bag,
  'bank': Icons.account_balance,
  'game': Icons.sports_esports,
  'school': Icons.school,
  'shield': Icons.shield,
  'bolt': Icons.bolt,
};
const List<int> kIdentityColors = [0x10B981, 0x3B82F6, 0xF59E0B, 0xEF4444, 0x8B5CF6, 0xEC4899, 0x14B8A6, 0x64748B];
const Map<String, String> kClosePolicies = {
  'manual': 'Only when I delete it',
  'lastTab': 'When its last tab closes',
  'appExit': 'When the app exits',
  'inactivity': 'After a period of inactivity',
  'oneTime': 'One-time: when I leave it',
};
IconData iconFor(IdentityInfo i) => i.temporary ? Icons.timer_outlined : (kIdentityIcons[i.icon] ?? Icons.person);
class IdentityAvatar extends StatelessWidget {
  const IdentityAvatar({super.key, required this.identity, this.size = 36});
  final IdentityInfo identity;
  final double size;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: identity.tint.withValues(alpha: 0.25), shape: BoxShape.circle, border: Border.all(color: identity.tint, width: 2)),
      child: Icon(iconFor(identity), size: size * 0.55, color: identity.tint),
    );
  }
}
String _plain(Object e) => e is NativeFailure ? e.toString() : 'Something went wrong';
void _say(BuildContext context, String m) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
}
Future<void> showIdentitySwitcher(BuildContext context, IdentityController c) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kBar,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => ListenableBuilder(
        listenable: c,
        builder: (ctx, _) => ListView(controller: scroll, children: [
          const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text('Identities', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Each identity is a separate browser: its own cookies, storage, history, tabs and permissions.',
                style: TextStyle(fontSize: 12, color: Colors.white60)),
          ),
          for (final i in c.identities)
            ListTile(
              leading: IdentityAvatar(identity: i),
              title: Row(children: [
                Flexible(child: Text(i.name, overflow: TextOverflow.ellipsis)),
                if (i.temporary) const Padding(padding: EdgeInsets.only(left: 6), child: Chip(label: Text('temporary', style: TextStyle(fontSize: 10)), visualDensity: VisualDensity.compact)),
                if (i.hasLock) Padding(padding: const EdgeInsets.only(left: 6), child: Icon(i.isLocked ? Icons.lock : Icons.lock_open, size: 16, color: Colors.white54)),
              ]),
              subtitle: Text('${i.tabCount} tab${i.tabCount == 1 ? '' : 's'}${i.id == c.activeId ? ' · current' : ''}', style: const TextStyle(fontSize: 12)),
              selected: i.id == c.activeId,
              onTap: () async {
                Navigator.pop(ctx);
                await _switch(context, c, i);
              },
              trailing: PopupMenuButton<String>(
                onSelected: (v) => _menu(context, c, i, v),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  const PopupMenuItem(value: 'lock', child: Text('Lock settings')),
                  if (i.hasLock && !i.isLocked) const PopupMenuItem(value: 'lockNow', child: Text('Lock now')),
                  const PopupMenuItem(value: 'perms', child: Text('Site permissions')),
                  const PopupMenuItem(value: 'clear', child: Text('Clear its data')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          const Divider(),
          ListTile(leading: Icon(Icons.add_circle_outline, color: kGreen), title: const Text('New permanent identity'), onTap: () {
            Navigator.pop(ctx);
            unawaited(showIdentityEditor(context, c, temporary: false));
          }),
          ListTile(leading: Icon(Icons.timer_outlined, color: kGreen), title: const Text('New temporary identity'), subtitle: const Text('Kept in memory only, destroyed by its policy'), onTap: () {
            Navigator.pop(ctx);
            unawaited(showIdentityEditor(context, c, temporary: true));
          }),
          const SizedBox(height: 24),
        ]),
      ),
    ),
  );
}
Future<void> _switch(BuildContext context, IdentityController c, IdentityInfo i) async {
  try {
    await c.switchTo(i.id);
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
  }
}
Future<void> _menu(BuildContext context, IdentityController c, IdentityInfo i, String v) async {
  try {
    switch (v) {
      case 'edit':
        await showIdentityEditor(context, c, edit: i);
        break;
      case 'lock':
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LockSettingsScreen(controller: c, identity: i)));
        break;
      case 'lockNow':
        await GeckoApi.lock(i.id);
        break;
      case 'perms':
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PermissionsScreen(identity: i)));
        break;
      case 'clear':
        await _confirmData(context, c, i);
        break;
      case 'delete':
        await _confirmDelete(context, c, i);
        break;
    }
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
  }
}
Future<String?> _typeToConfirm(BuildContext context, String title, String body, String phrase) {
  final ctl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(body),
        const SizedBox(height: 12),
        Text('Type "$phrase" to confirm.', style: const TextStyle(fontSize: 12, color: Colors.white60)),
        TextField(controller: ctl, autofocus: true),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text), child: const Text('Confirm')),
      ],
    ),
  );
}
Future<void> _confirmDelete(BuildContext context, IdentityController c, IdentityInfo i) async {
  String? typed;
  if (!i.temporary) {
    typed = await _typeToConfirm(context, 'Delete "${i.name}"?',
        'Its cookies, logins, tabs, history, bookmarks and permissions are destroyed. This cannot be undone.', i.name);
    if (typed == null) return;
  }
  try {
    await c.remove(i.id, confirm: typed);
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
  }
}
Future<void> _confirmData(BuildContext context, IdentityController c, IdentityInfo i) async {
  String? typed;
  if (!i.temporary) {
    typed = await _typeToConfirm(context, 'Clear data of "${i.name}"?', 'Closes its tabs and erases its cookies, storage, cache and history. The identity, its lock and its bookmarks stay.', i.name);
    if (typed == null) return;
  }
  Map<Object?, Object?> result = const <Object?, Object?>{};
  try {
    result = await GeckoApi.clearData(i.id, confirm: typed);
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
    return;
  } finally {
    if (i.id == c.activeId) {
      try { await c.loadTabs(); } catch (_) {}
    }
  }
  if (context.mounted) {
    final storage = result['geckoStorage'];
    _say(context, storage == 'clear_requested'
        ? 'History and tabs cleared. GeckoView storage cleanup was requested; completion cannot be confirmed.'
        : 'History and tabs cleared.');
  }
}
Future<void> showIdentityEditor(BuildContext context, IdentityController c, {IdentityInfo? edit, bool temporary = false}) async {
  final isTemp = edit?.temporary ?? temporary;
  final name = TextEditingController(text: edit?.name ?? '');
  var color = edit?.color ?? kIdentityColors[c.identities.length % kIdentityColors.length];
  var icon = edit?.icon ?? 'person';
  var policy = edit?.closePolicy ?? (isTemp ? 'appExit' : 'manual');
  var ttl = (edit?.ttlMinutes ?? 0) > 0 ? edit!.ttlMinutes : 30;
  var keepHistory = edit?.keepHistory ?? true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text(edit == null ? (isTemp ? 'New temporary identity' : 'New identity') : 'Edit identity'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: name, maxLength: 40, decoration: const InputDecoration(labelText: 'Name'), autofocus: edit == null),
            Wrap(spacing: 8, children: [
              for (final k in kIdentityColors)
                GestureDetector(
                  onTap: () => set(() => color = k),
                  child: CircleAvatar(radius: 14, backgroundColor: Color(0xFF000000 | k), child: color == k ? const Icon(Icons.check, size: 16, color: Colors.white) : null),
                ),
            ]),
            const SizedBox(height: 12),
            if (!isTemp)
              Wrap(spacing: 6, children: [
                for (final e in kIdentityIcons.entries)
                  ChoiceChip(label: Icon(e.value, size: 18), selected: icon == e.key, onSelected: (_) => set(() => icon = e.key)),
              ]),
            if (isTemp) ...[
              const Text('Destroy this identity', style: TextStyle(fontSize: 12, color: Colors.white60)),
              DropdownButton<String>(
                isExpanded: true,
                value: policy,
                items: [for (final e in kClosePolicies.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                onChanged: (v) => set(() => policy = v ?? policy),
              ),
              if (policy == 'inactivity')
                DropdownButton<int>(
                  isExpanded: true,
                  value: const [5, 15, 30, 60, 240].contains(ttl) ? ttl : 30,
                  items: [for (final m in const [5, 15, 30, 60, 240]) DropdownMenuItem(value: m, child: Text('After $m min idle'))],
                  onChanged: (v) => set(() => ttl = v ?? ttl),
                ),
              const Text('Temporary identities live in memory only: nothing about them is written to disk.', style: TextStyle(fontSize: 11, color: Colors.white54)),
            ] else
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Keep history'), value: keepHistory, onChanged: (v) => set(() => keepHistory = v)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(edit == null ? 'Create' : 'Save')),
        ],
      ),
    ),
  );
  if (ok != true) return;
  try {
    if (edit == null) {
      final i = await c.create(name: name.text, temporary: isTemp, color: color, closePolicy: policy, ttl: ttl);
      if (i != null) await c.switchTo(i.id);
    } else {
      await GeckoApi.updateIdentity(edit.id, name: name.text, color: color, icon: icon, keepHistory: keepHistory, closePolicy: isTemp ? policy : null, ttlMinutes: isTemp ? ttl : null);
      await c.refreshIdentities();
    }
  } catch (e) {
    if (context.mounted) _say(context, _plain(e));
  }
}
class LockSettingsScreen extends StatefulWidget {
  const LockSettingsScreen({super.key, required this.controller, required this.identity});
  final IdentityController controller;
  final IdentityInfo identity;
  @override
  State<LockSettingsScreen> createState() => _LockSettingsScreenState();
}
class _LockSettingsScreenState extends State<LockSettingsScreen> {
  late String _method = widget.identity.lockMethod;
  late bool _auto = widget.identity.autoLock;
  late int _secs = widget.identity.lockSeconds;
  late bool _reauth = widget.identity.reauthOnSwitch;
  final TextEditingController _pin = TextEditingController();
  bool _busy = false;
  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }
  Future<void> _save() async {
    if (_method == 'pin' && _pin.text.isEmpty && widget.identity.lockMethod != 'pin') {
      _say(context, 'Choose a PIN of at least 6 digits');
      return;
    }
    if (_method == 'pin' && _pin.text.isNotEmpty && _pin.text.length < 6) {
      _say(context, 'The PIN needs at least 6 characters');
      return;
    }
    setState(() => _busy = true);
    try {
      await GeckoApi.setLock(widget.identity.id,
          method: _method, pin: _pin.text.isEmpty ? null : _pin.text, autoLock: _auto, lockSeconds: _secs, reauth: _reauth);
      await widget.controller.refreshIdentities();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _say(context, _plain(e));
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text('Lock: ${widget.identity.name}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('This lock protects only this identity. Opening it, or its saved logins and history, needs the method below.',
            style: TextStyle(color: Colors.white70)),
        RadioGroup<String>(
          groupValue: _method,
          onChanged: (v) => setState(() => _method = v ?? _method),
          child: Column(children: [
            const RadioListTile<String>(title: Text('No lock'), value: 'none'),
            if (c.biometric || _method == 'biometric')
              const RadioListTile<String>(title: Text('Fingerprint / face'), subtitle: Text('Biometric only'), value: 'biometric'),
            if (c.credential || _method == 'device')
              const RadioListTile<String>(title: Text('Device screen lock'), subtitle: Text('Biometric, PIN, pattern or password of the phone'), value: 'device'),
            const RadioListTile<String>(title: Text('Separate PIN'), subtitle: Text('Its own PIN, with lockout after wrong tries'), value: 'pin'),
          ]),
        ),
        if (_method == 'pin')
          TextField(controller: _pin, obscureText: true, keyboardType: TextInputType.visiblePassword, decoration: InputDecoration(labelText: widget.identity.lockMethod == 'pin' ? 'New PIN (leave empty to keep)' : 'PIN (6+ characters)')),
        if (_method != 'none') ...[
          SwitchListTile(title: const Text('Auto-lock'), value: _auto, onChanged: (v) => setState(() => _auto = v)),
          if (_auto)
            ListTile(
              title: const Text('Lock after'),
              trailing: DropdownButton<int>(
                value: const [0, 30, 60, 300, 900].contains(_secs) ? _secs : 300,
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Leaving the app')),
                  DropdownMenuItem(value: 30, child: Text('30 seconds')),
                  DropdownMenuItem(value: 60, child: Text('1 minute')),
                  DropdownMenuItem(value: 300, child: Text('5 minutes')),
                  DropdownMenuItem(value: 900, child: Text('15 minutes')),
                ],
                onChanged: (v) => setState(() => _secs = v ?? _secs),
              ),
            ),
          SwitchListTile(title: const Text('Ask again when switching to it'), value: _reauth, onChanged: (v) => setState(() => _reauth = v)),
        ],
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _save, child: const Text('Save')),
      ]),
    );
  }
}
class IdentityLockedView extends StatefulWidget {
  const IdentityLockedView({super.key, required this.controller, required this.identity});
  final IdentityController controller;
  final IdentityInfo identity;
  @override
  State<IdentityLockedView> createState() => _IdentityLockedViewState();
}
class _IdentityLockedViewState extends State<IdentityLockedView> {
  final TextEditingController _pin = TextEditingController();
  String? _error;
  bool _busy = false;
  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }
  Future<void> _unlock() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.controller.unlock(widget.identity.id, pin: widget.identity.lockMethod == 'pin' ? _pin.text : null);
      _pin.clear();
    } on NativeFailure catch (e) {
      await widget.controller.refreshIdentities();
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    final i = widget.identity;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IdentityAvatar(identity: i, size: 64),
          const SizedBox(height: 12),
          Text('${i.name} is locked', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          if (i.lockMethod == 'pin')
            SizedBox(
              width: 240,
              child: TextField(controller: _pin, obscureText: true, textAlign: TextAlign.center, keyboardType: TextInputType.visiblePassword, onSubmitted: (_) => _unlock(), decoration: const InputDecoration(hintText: 'PIN')),
            ),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: Colors.orange))),
          const SizedBox(height: 16),
          FilledButton.icon(onPressed: _busy ? null : _unlock, icon: Icon(i.lockMethod == 'pin' ? Icons.lock_open : Icons.fingerprint), label: const Text('Unlock')),
          TextButton(onPressed: () => showIdentitySwitcher(context, widget.controller), child: const Text('Use another identity')),
        ]),
      ),
    );
  }
}
class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key, required this.identity});
  final IdentityInfo identity;
  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}
class _PermissionsScreenState extends State<PermissionsScreen> {
  List<Map<Object?, Object?>> _rows = const [];
  bool _loading = true;
  final Set<String> _busyRows = <String>{};
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await GeckoApi.permissions(widget.identity.id);
      if (mounted) setState(() => _rows = r);
    } catch (e) {
      if (mounted) _say(context, _plain(e));
    }
    if (mounted) setState(() => _loading = false);
  }
  Future<void> _changeDecision(Map<Object?, Object?> row, String choice) async {
    final origin = (row['origin'] ?? '').toString();
    final perm = (row['perm'] ?? '').toString();
    final key = (row['key'] ?? '').toString();
    final rowId = '$key|$perm';
    if (origin.isEmpty || perm.isEmpty || key.isEmpty || _busyRows.contains(rowId)) return;
    setState(() => _busyRows.add(rowId));
    try {
      if (choice == 'reset') {
        await GeckoApi.removePermission(widget.identity.id, key, perm);
      } else {
        await GeckoApi.setPermission(widget.identity.id, origin, perm, choice == 'allow');
      }
      await _load();
    } catch (e) {
      if (mounted) _say(context, _plain(e));
    } finally {
      if (mounted) setState(() => _busyRows.remove(rowId));
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text('Permissions: ${widget.identity.name}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Text(
                  'Decisions apply only to this identity. Sites are denied by default. Android runtime permissions remain denied by platform policy; a site-level allow cannot override that restriction.',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
              ),
              Expanded(
                child: _rows.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No saved site decisions. All supported site permissions are currently denied by default.',
                              textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
                        ),
                      )
                    : ListView(children: [
                        for (final r in _rows)
                          Builder(builder: (context) {
                            final origin = (r['origin'] ?? '').toString();
                            final perm = (r['perm'] ?? '').toString();
                            final key = (r['key'] ?? '').toString();
                            final rowId = '$key|$perm';
                            final busy = _busyRows.contains(rowId);
                            return ListTile(
                              title: Text(Uri.tryParse(origin)?.host ?? origin),
                              subtitle: Text('$perm: ${r['value'] == 1 ? 'allowed' : 'blocked'}'),
                              trailing: PopupMenuButton<String>(
                                enabled: !busy,
                                tooltip: 'Change site permission',
                                onSelected: (choice) => unawaited(_changeDecision(r, choice)),
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'allow', child: Text('Allow for this identity')),
                                  PopupMenuItem(value: 'block', child: Text('Block for this identity')),
                                  PopupMenuItem(value: 'reset', child: Text('Reset to deny by default')),
                                ],
                              ),
                            );
                          }),
                      ]),
              ),
            ]),
    );
  }
}
class SecurityCenterScreen extends StatefulWidget {
  const SecurityCenterScreen({super.key, required this.controller, required this.settings});
  final IdentityController controller;
  final AppSettings settings;
  @override
  State<SecurityCenterScreen> createState() => _SecurityCenterScreenState();
}
class _SecurityCenterScreenState extends State<SecurityCenterScreen> {
  List<Map<Object?, Object?>> _events = const [];
  List<Map<Object?, Object?>>? _tests;
  bool _testing = false;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await GeckoApi.securityEvents();
      if (mounted) setState(() => _events = r);
    } catch (_) {
    }
  }
  Future<void> _runTests() async {
    setState(() => _testing = true);
    try {
      final r = await GeckoApi.selfTest();
      if (mounted) setState(() => _tests = r);
    } catch (e) {
      if (mounted) _say(context, _plain(e));
    }
    if (mounted) {
      setState(() => _testing = false);
      unawaited(widget.controller.refreshIdentities());
      unawaited(_load());
    }
  }
  Future<void> _quickPanic() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quick Panic'),
        content: Text(widget.settings.panicWipesVault
            ? 'Destroys all temporary identities, locks every permanent identity, cancels active downloads, and permanently erases the encrypted download vault.'
            : 'Destroys all temporary identities, locks every permanent identity, and cancels active downloads. Permanent identity data and saved vault downloads are kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm panic'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final authenticated = await GeckoApi.authenticate('Confirm Quick Panic');
      if (!authenticated || !mounted) {
        _say(context, 'Quick Panic cancelled: device authentication was not completed.');
        return;
      }
      await widget.controller.downloads.cancelAll();
      await GeckoApi.panic('quick', wipeVault: widget.settings.panicWipesVault);
      await widget.controller.refreshIdentities();
      await widget.controller.loadTabs();
      unawaited(_load());
      if (mounted) _say(context, 'Quick Panic complete. Temporary identities removed; permanent identities are locked.');
    } catch (e) {
      if (mounted) _say(context, _plain(e));
    }
  }
  Future<void> _wipeAll() async {
    final typed = await _typeToConfirm(context, 'Erase everything?', widget.settings.panicWipesVault
        ? 'Deletes every identity and irreversibly destroys the encrypted download vault. This cannot be undone.'
        : 'Deletes every identity, including permanent ones, with all their logins, tabs, bookmarks and history. This cannot be undone.', 'WIPE EVERYTHING');
    if (typed == null) return;
    try {
      await widget.controller.downloads.cancelAll();
      await GeckoApi.panic('everything', confirm: typed, wipeVault: widget.settings.panicWipesVault);
      await widget.controller.start();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) _say(context, _plain(e));
    }
  }
  @override
  Widget build(BuildContext context) {
    String when(Object? ts) {
      final d = DateTime.fromMillisecondsSinceEpoch((ts as num?)?.toInt() ?? 0);
      String two(int n) => n.toString().padLeft(2, '0');
      return '${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
    }
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: const Text('Security centre')),
      body: ListView(children: [
        ListTile(leading: const Icon(Icons.bolt, color: Colors.orange), title: const Text('Quick panic'), subtitle: const Text('Temporary identities removed; storage cleanup is queued for retry. Permanent data is kept.'), onTap: _quickPanic),
        ListTile(leading: const Icon(Icons.delete_forever, color: Colors.redAccent), title: const Text('Erase everything'), subtitle: const Text('Requires typing a confirmation phrase'), onTap: _wipeAll),
        const Divider(),
        ListTile(
          leading: Icon(Icons.verified_user, color: kGreen),
          title: const Text('Run isolation tests'),
          subtitle: const Text('Creates throwaway identities and checks that they cannot reach each other'),
          trailing: _testing ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : null,
          onTap: _testing ? null : _runTests,
        ),
        if (_tests != null)
          for (final t in _tests!)
            ListTile(
              dense: true,
              leading: Icon(t['pass'] == true ? Icons.check_circle : Icons.error, color: t['pass'] == true ? kGreen : Colors.redAccent, size: 20),
              title: Text((t['name'] ?? '').toString()),
              subtitle: (t['detail'] ?? '').toString().isEmpty ? null : Text((t['detail'] ?? '').toString()),
            ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(children: [
            Expanded(child: Text('SECURITY LOG', style: TextStyle(fontSize: 12, color: kGreen, letterSpacing: 1))),
            TextButton(
              onPressed: () async {
                try {
                  await GeckoApi.clearSecurityEvents();
                } catch (_) {}
                await _load();
              },
              child: const Text('Clear'),
            ),
          ]),
        ),
        if (_events.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('Nothing recorded.', style: TextStyle(color: Colors.white54))),
        for (final e in _events)
          ListTile(
            dense: true,
            title: Text((e['kind'] ?? '').toString().replaceAll('_', ' ')),
            subtitle: Text([
              widget.controller.identities.where((i) => i.id == e['identity']).map((i) => i.name).join(),
              (e['detail'] ?? '').toString(),
            ].where((s) => s.isNotEmpty).join(' · ')),
            trailing: Text(when(e['ts']), style: const TextStyle(fontSize: 11, color: Colors.white38)),
          ),
        const SizedBox(height: 24),
      ]),
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/ui/screens.dart)"
cat > lib/ui/screens.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../security/security_shield.dart';
import '../services/download_manager.dart';
import '../services/download_utils.dart';
import '../services/gecko_api.dart';
import '../services/native_bridge.dart';
import '../services/settings_store.dart';
import 'vault_screens.dart';
Color kBar = const Color(0xFF111827);
Color kGreen = const Color(0xFF10B981);
Color kCard = const Color(0xFF1F2937);
class IntegrityBlockedScreen extends StatelessWidget {
  const IntegrityBlockedScreen({super.key, required this.report, required this.onExit});
  final IntegrityReport report;
  final VoidCallback onExit;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F17),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.gpp_bad, size: 56, color: Color(0xFFEF4444)),
            const SizedBox(height: 12),
            const Text('Integrity check failed', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Strict integrity mode is on, so GhostLeaf will not run in this state:',
                style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            for (final f in report.findings) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $f')),
            const Spacer(),
            FilledButton(onPressed: onExit, child: const Text('Exit')),
          ]),
        ),
      ),
    );
  }
}
class ReaderBlock {
  final String tag;
  final String text;
  const ReaderBlock(this.tag, this.text);
}
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.title, required this.blocks});
  final String title;
  final List<ReaderBlock> blocks;
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}
class _ReaderScreenState extends State<ReaderScreen> {
  double _scale = 1.0;
  TextStyle _style(String tag) {
    switch (tag) {
      case 'H1':
        return const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, height: 1.3);
      case 'H2':
        return const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, height: 1.3);
      case 'H3':
      case 'H4':
        return const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.3);
      case 'PRE':
        return const TextStyle(fontSize: 13, fontFamily: 'monospace', height: 1.4);
      case 'BLOCKQUOTE':
        return const TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.white70, height: 1.6);
      default:
        return const TextStyle(fontSize: 16, height: 1.6);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBar,
        title: const Text('Reader'),
        actions: [
          IconButton(
              icon: const Icon(Icons.text_decrease),
              onPressed: () => setState(() => _scale = (_scale - 0.1).clamp(0.7, 2.0))),
          IconButton(
              icon: const Icon(Icons.text_increase),
              onPressed: () => setState(() => _scale = (_scale + 0.1).clamp(0.7, 2.0))),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          Text(widget.title, style: const TextStyle(fontSize: 12, color: Colors.white54)),
          const SizedBox(height: 12),
          for (final b in widget.blocks)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SelectableText(
                b.tag == 'LI' ? '•  ${b.text}' : b.text,
                textScaler: TextScaler.linear(_scale),
                style: _style(b.tag),
              ),
            ),
          const SizedBox(height: 12),
          const Text('Text-only view: no images, scripts or network requests.',
              style: TextStyle(fontSize: 11, color: Colors.white38)),
        ],
      ),
    );
  }
}
class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key, required this.manager});
  final DownloadManager manager;
  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}
class _DownloadsScreenState extends State<DownloadsScreen> {
  List<VaultEntry> _entries = const [];
  bool _loading = true;
  int _doneSeen = 0;
  String _query = '';
  @override
  void initState() {
    super.initState();
    widget.manager.addListener(_onManager);
    _reload();
  }
  @override
  void dispose() {
    widget.manager.removeListener(_onManager);
    super.dispose();
  }
  void _onManager() {
    final done = widget.manager.tasks.where((t) => t.state == DownloadState.done).length;
    if (done != _doneSeen) {
      _doneSeen = done;
      _reload();
    }
  }
  Future<void> _reload() async {
    try {
      final list = await NativeBridge.vaultList();
      list.sort((a, b) => b.addedMs.compareTo(a.addedMs));
      if (!mounted) return;
      setState(() {
        _entries = list;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }
  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }
  Future<bool> _confirm(String title, String body, String ok) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(ok)),
        ],
      ),
    );
    return r ?? false;
  }
  Future<void> _export(VaultEntry e) async {
    final risk = RiskAnalyzer.assess(e.name, e.mime);
    if (risk.level == RiskLevel.high) {
      final ok = await _confirm('Export risky file?', '${e.name}\n\n${risk.note}\n\nOnly export files you trust.', 'Export');
      if (!ok) return;
    }
    try {
      final saved = await NativeBridge.vaultExport(e.id);
      _toast(saved ? 'Decrypted copy saved.' : 'Export cancelled.');
    } catch (_) {
      _toast('Export failed.');
    }
  }
  Future<void> _delete(VaultEntry e) async {
    if (!await _confirm('Delete from vault?', e.name, 'Delete')) return;
    await NativeBridge.vaultDelete(e.id);
    await _reload();
  }
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: kBar,
          title: const Text('Downloads & Vault'),
          actions: [
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'pause') widget.manager.pauseAll();
                if (v == 'resume') widget.manager.resumeAll();
                if (v == 'clear') unawaited(widget.manager.clearFinished());
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'pause', child: Text('Pause all')),
                PopupMenuItem(value: 'resume', child: Text('Resume all')),
                PopupMenuItem(value: 'clear', child: Text('Clear finished')),
              ],
            ),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'Transfers'), Tab(text: 'Encrypted vault')]),
        ),
        body: TabBarView(children: [_transfers(), _vault()]),
      ),
    );
  }
  Widget _transfers() {
    return ListenableBuilder(
      listenable: widget.manager,
      builder: (context, _) {
        final tasks = widget.manager.tasks;
        if (tasks.isEmpty) {
          return const Center(child: Text('No transfers yet.', style: TextStyle(color: Colors.white54)));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: tasks.length,
          itemBuilder: (_, i) => _taskCard(tasks[i]),
        );
      },
    );
  }
  Widget _taskCard(DownloadTask t) {
    final m = widget.manager;
    String status;
    switch (t.state) {
      case DownloadState.queued:
        status = 'Queued';
        break;
      case DownloadState.running:
        status = '${formatBytes(t.received)} / ${t.total > 0 ? formatBytes(t.total) : '?'}'
            '  •  ${formatBytes(t.bytesPerSec)}/s  •  ETA ${formatEta(t.etaSeconds)}'
            '${t.connections > 1 ? '  •  ${t.connections} connections' : ''}';
        break;
      case DownloadState.paused:
        status = 'Paused at ${formatBytes(t.received)}';
        break;
      case DownloadState.finishing:
        status = 'Encrypting into vault…';
        break;
      case DownloadState.done:
        status = 'Sealed in vault  •  ${formatBytes(t.total)}';
        break;
      case DownloadState.failed:
        status = t.error ?? 'Failed';
        break;
      case DownloadState.canceled:
        status = 'Cancelled';
        break;
    }
    final risky = t.risk.level != RiskLevel.low && t.risk.note.isNotEmpty;
    return Card(
      color: kCard,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.fileName, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(t.url.host, style: const TextStyle(fontSize: 11, color: Colors.white54)),
          const SizedBox(height: 8),
          if (t.state == DownloadState.running || t.state == DownloadState.paused)
            LinearProgressIndicator(value: t.total > 0 ? t.progress : null, color: kGreen),
          const SizedBox(height: 6),
          Text(status,
              style: TextStyle(fontSize: 12, color: t.state == DownloadState.failed ? const Color(0xFFF87171) : Colors.white70)),
          if (t.sha256 != null)
            SelectableText('SHA-256 ${t.sha256}', style: const TextStyle(fontSize: 10, color: Colors.white54)),
          if (risky)
            Text('⚠ ${t.risk.note}',
                style: TextStyle(fontSize: 12, color: t.risk.level == RiskLevel.high ? const Color(0xFFF87171) : Colors.orange)),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (t.state == DownloadState.running || t.state == DownloadState.queued)
              IconButton(tooltip: 'Pause', icon: const Icon(Icons.pause), onPressed: () => m.pause(t)),
            if (t.state == DownloadState.paused || t.state == DownloadState.failed)
              IconButton(tooltip: 'Resume / retry', icon: const Icon(Icons.play_arrow), onPressed: () => m.resume(t)),
            if (t.state != DownloadState.done && t.state != DownloadState.canceled && t.state != DownloadState.finishing)
              IconButton(tooltip: 'Cancel', icon: const Icon(Icons.close), onPressed: () => m.cancel(t)),
            if (t.state == DownloadState.done || t.state == DownloadState.canceled || t.state == DownloadState.failed)
              IconButton(tooltip: 'Clear', icon: const Icon(Icons.delete_outline), onPressed: () => m.remove(t)),
          ]),
        ]),
      ),
    );
  }
  Widget _vault() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_entries.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Downloads are sealed here with AES-256-GCM. The key never leaves the Android Keystore.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
        ),
      );
    }
    final q = _query.trim().toLowerCase();
    final shown = q.isEmpty ? _entries : _entries.where((e) => e.name.toLowerCase().contains(q)).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search vault', isDense: true),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      Expanded(child: _vaultList(shown)),
    ]);
  }
  Widget _vaultList(List<VaultEntry> shown) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: shown.length,
      itemBuilder: (_, i) {
        final e = shown[i];
        final kind = previewKindFor(e.name);
        return Card(
          color: kCard,
          child: ListTile(
            title: Text(e.name, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text('${formatBytes(e.size)}  •  ${e.sha256.length >= 12 ? e.sha256.substring(0, 12) : e.sha256}…'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (kind != null)
                IconButton(
                  tooltip: 'Preview',
                  icon: const Icon(Icons.visibility_outlined),
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => VaultPreviewScreen(entry: e, kind: kind))),
                ),
              IconButton(tooltip: 'Export decrypted copy', icon: const Icon(Icons.save_alt), onPressed: () => _export(e)),
              IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(e)),
            ]),
          ),
        );
      },
    );
  }
}
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.settings, required this.identityId});
  final AppSettings settings;
  final String identityId;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}
class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _searx = TextEditingController(text: widget.settings.searxBase);
  late final TextEditingController _doh = TextEditingController(text: widget.settings.dohCustom);
  @override
  void initState() {
    super.initState();
    unawaited(widget.settings.reloadFromNative());
  }
  @override
  void dispose() {
    _searx.dispose();
    _doh.dispose();
    super.dispose();
  }
  Widget _dropdown<T>(String title, T value, Map<T, String> options, ValueChanged<T> onChanged, {String? subtitle}) {
    return ListTile(
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: DropdownButton<T>(
        value: value,
        underline: const SizedBox.shrink(),
        items: [for (final e in options.entries) DropdownMenuItem<T>(value: e.key, child: Text(e.value))],
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }
  Widget _header(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(t.toUpperCase(), style: TextStyle(fontSize: 12, color: kGreen, letterSpacing: 1)),
      );
  Future<void> _addFilterException() async {
    final controller = TextEditingController();
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Website exception'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(labelText: 'Domain', hintText: 'example.com', helperText: 'Applies to this domain and its subdomains.'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, 'allow'), child: const Text('Allow trackers')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'block'), child: const Text('Block trackers')),
        ],
      ),
    );
    final host = controller.text;
    controller.dispose();
    if (choice == null || !mounted) return;
    try {
      await widget.settings.addFilterException(widget.identityId, choice, host);
      await GeckoApi.refreshFilterConfig(widget.identityId);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
  Future<void> _removeFilterException(String action, String host) async {
    await widget.settings.removeFilterException(widget.identityId, action, host);
    await GeckoApi.refreshFilterConfig(widget.identityId);
  }
  Future<void> _allowLearnedHost(String host) async {
    await widget.settings.addFilterException(widget.identityId, 'allow', host);
    await GeckoApi.refreshFilterConfig(widget.identityId);
  }
  Future<void> _setFilterCategory(String category, bool enabled) async {
    await widget.settings.setFilterCategory(widget.identityId, category, enabled);
    await GeckoApi.refreshFilterConfig(widget.identityId);
  }
  Future<void> _copyDiagnostics() async {
    try {
      final log = await NativeBridge.readDiagnostics();
      await Clipboard.setData(ClipboardData(text: log));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Diagnostic log copied. Paste it into this chat.')),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not read diagnostic log: $e')),
      );
    }
  }
  Future<void> _setScreenshotProtection(bool enabled) async {
    final s = widget.settings;
    if (!enabled) {
      final authenticated = await GeckoApi.authenticate('Turn off screenshot protection');
      if (!authenticated || !mounted) return;
    }
    final previous = s.screenshotProtection;
    try {
      await NativeBridge.setScreenshotProtection(enabled);
      await s.setScreenshotProtection(enabled);
    } catch (e) {
      if (s.screenshotProtection != previous) await s.setScreenshotProtection(previous);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not change screenshot protection: $e')),
        );
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(children: [
          _header('Identities'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('Every identity has a separate Gecko storage context and cookie jar. Use a dedicated locked identity for banking. Lock, auto-lock, temporary lifetime and permissions are configured from the identity switcher.',
                style: TextStyle(fontSize: 12, color: Colors.white60)),
          ),
          _header('Secure DNS (applies after restarting the app)'),
          _dropdown<int>('DNS-over-HTTPS', s.dohMode, const {0: 'Off (system DNS)', 1: 'On, fall back to system', 2: 'On, never fall back'}, s.setDohMode),
          _dropdown<int>('Provider', s.dohProvider, const {0: 'Cloudflare', 1: 'Quad9', 2: 'Mullvad', 3: 'Custom'}, s.setDohProvider),
          if (s.dohProvider == 3)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _doh,
                decoration: const InputDecoration(labelText: 'DoH URL (https://…/dns-query)'),
                keyboardType: TextInputType.url,
                onSubmitted: s.setDohCustom,
                onEditingComplete: () => s.setDohCustom(_doh.text),
              ),
            ),
          _header('Search'),
          _dropdown<SearchEngine>('Search engine', s.searchEngine,
              {for (final e in SearchEngine.values) e: e.label}, s.setSearchEngine),
          _header('Home screen'),
          SwitchListTile(title: const Text('Show Library on Home'), subtitle: const Text('Shows Bookmarks, Downloads and History shortcuts.'), value: s.showLibrary, onChanged: s.setShowLibrary),
          SwitchListTile(title: const Text('Show Recently Visited on Home'), subtitle: const Text('Shows recent browsing history on the start page.'), value: s.showRecentlyVisited, onChanged: s.setShowRecentlyVisited),
          _header('Appearance'),
          _dropdown<String>('Theme', s.themeMode, const {'dark': 'Dark', 'light': 'Light', 'system': 'Follow system'}, s.setThemeMode),
          _dropdown<int>('Accent colour', s.accentColor, const {
            0: 'Mint', 1: 'Ocean blue', 2: 'Violet', 3: 'Rose',
            4: 'Amber', 5: 'Emerald', 6: 'Coral', 7: 'Indigo', 8: 'Teal',
          }, s.setAccentColor),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Wrap(spacing: 10, runSpacing: 8, children: [
              for (final entry in const <(int, Color)>[
                (0, Color(0xFF10B981)), (1, Color(0xFF3B82F6)), (2, Color(0xFF8B5CF6)),
                (3, Color(0xFFEC4899)), (4, Color(0xFFF59E0B)), (5, Color(0xFF34D399)),
                (6, Color(0xFFFB7185)), (7, Color(0xFF6366F1)), (8, Color(0xFF14B8A6)),
              ])
                InkWell(
                  onTap: () => s.setAccentColor(entry.$1),
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    width: 30, height: 30,
                    decoration: BoxDecoration(
                      color: entry.$2, shape: BoxShape.circle,
                      border: Border.all(color: s.accentColor == entry.$1 ? Theme.of(context).colorScheme.onSurface : Colors.transparent, width: 3),
                    ),
                    child: s.accentColor == entry.$1 ? const Icon(Icons.check, size: 17, color: Colors.white) : null,
                  ),
                ),
            ]),
          ),
          SwitchListTile(title: const Text('Compact layout'), subtitle: const Text('Reduces spacing on the Home screen.'), value: s.compactMode, onChanged: s.setCompactMode),
          _header('Accessibility — app'),
          _dropdown<int>('App text size', s.appFontScale, const {100: 'Normal', 115: 'Large', 130: 'Extra large', 150: 'Maximum'}, s.setAppFontScale,
            subtitle: 'Changes GhostLeaf menus, settings, labels and buttons.'),
          _dropdown<int>('App text colour', s.appTextColor, const {0: 'Theme default', 1: 'White', 2: 'Black', 3: 'Yellow'}, s.setAppTextColor),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: Theme.of(context).dividerColor)),
              child: Text('Accessibility preview — GhostLeaf menus and settings', style: TextStyle(fontSize: 16 * s.appFontScale / 100, fontWeight: FontWeight.w600,
                color: const [null, Colors.white, Colors.black, Colors.yellow][s.appTextColor])),
            ),
          ),
          _header('Accessibility — webpages'),
          _dropdown<int>('Webpage text size', s.webTextScale, const {100: 'Normal', 125: 'Large', 150: 'Extra large', 175: 'Very large', 200: 'Maximum'}, s.setWebTextScale,
            subtitle: 'Applies to text in supported webpage content.'),
          _dropdown<int>('Webpage text colour', s.webTextColor, const {0: 'Website default', 1: 'White', 2: 'Black', 3: 'Yellow', 4: 'Light blue'}, s.setWebTextColor),
          _dropdown<int>('Webpage background', s.webBackgroundColor, const {0: 'Website default', 1: 'Black', 2: 'White', 3: 'Dark grey', 4: 'Cream'}, s.setWebBackgroundColor),
          SwitchListTile(title: const Text('High contrast webpages'), subtitle: const Text('Improves text contrast and link visibility.'), value: s.webHighContrast, onChanged: s.setWebHighContrast),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reset accessibility settings'),
              onPressed: () async {
                await s.resetAccessibility();
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Accessibility settings reset')));
              },
            ),
          ),
          _header('Startup'),
          SwitchListTile(
            title: const Text('Restore previous browsing session'),
            subtitle: const Text('OFF by default: GhostLeaf opens Home. Saved tabs remain in the Tabs screen and can be reopened manually.'),
            value: s.restoreSession,
            onChanged: s.setRestoreSession,
          ),
          if (s.searchEngine == SearchEngine.searxng)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searx,
                decoration: const InputDecoration(labelText: 'SearXNG instance (https://…)'),
                keyboardType: TextInputType.url,
                onSubmitted: s.setSearxBase,
                onEditingComplete: () => s.setSearxBase(_searx.text),
              ),
            ),
          _header('Network protection'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'GhostLeaf-owned rules are configured separately for each identity. Changes apply to its open tabs immediately. Local and private-network destinations remain blocked.',
              style: TextStyle(fontSize: 12, color: Colors.white60),
            ),
          ),
          SwitchListTile(
            title: const Text('Automatically learn tracker rules'),
            subtitle: const Text('GhostLeaf observes third-party requests and activates only high-confidence rules seen across multiple websites. Temporary identities are not learned.'),
            value: s.autoLearnTrackers,
            onChanged: s.setAutoLearnTrackers,
          ),
          ListTile(
            title: const Text('Automatically learned rules'),
            subtitle: Text('${s.learnedFilterRules(widget.identityId).length} active rule(s). Use Allow to undo a false positive.'),
          ),
          for (final host in s.learnedFilterRules(widget.identityId))
            ListTile(
              dense: true,
              leading: Icon(Icons.auto_awesome, color: kGreen),
              title: Text(host),
              subtitle: const Text('Automatically learned · active'),
              trailing: IconButton(
                tooltip: 'Allow this domain',
                icon: const Icon(Icons.check_circle_outline),
                onPressed: () => _allowLearnedHost(host),
              ),
            ),
          for (final entry in const <(String, String)>[
            ('advertising', 'Advertising'),
            ('analytics', 'Analytics'),
            ('social', 'Social widgets'),
            ('attribution', 'Attribution'),
            ('adult_content', 'Adult websites'),
          ])
            SwitchListTile(
              title: Text(entry.$2),
              subtitle: Text(entry.$1 == 'adult_content' ? 'Block known adult and pornographic website domains' : 'Block this category of tracker hosts'),
              value: s.filterCategories(widget.identityId)[entry.$1] ?? true,
              onChanged: (v) => _setFilterCategory(entry.$1, v),
            ),
          ListTile(
            title: const Text('Website exceptions'),
            subtitle: const Text('Allow exceptions override static and automatically learned rules. Block exceptions force tracker blocking for a domain and its subdomains.'),
            trailing: IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: _addFilterException),
          ),
          for (final action in const ['allow', 'block'])
            for (final host in s.filterExceptions(widget.identityId, action))
              ListTile(
                dense: true,
                leading: Icon(action == 'allow' ? Icons.check_circle_outline : Icons.block,
                    color: action == 'allow' ? kGreen : Colors.orange),
                title: Text(host),
                subtitle: Text(action == 'allow' ? 'Trackers allowed' : 'Trackers blocked'),
                trailing: IconButton(
                  tooltip: 'Remove exception',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _removeFilterException(action, host),
                ),
              ),
          _header('Diagnostics'),
          ListTile(
            leading: const Icon(Icons.bug_report_outlined),
            title: const Text('Copy diagnostic log'),
            subtitle: const Text('Copies recent browser lifecycle and crash events. Does not include webpage URLs or page content.'),
            trailing: const Icon(Icons.copy),
            onTap: _copyDiagnostics,
          ),
          _header('Engine hardening (applies after restarting the app)'),
          ListTile(
            leading: Icon(Icons.layers_outlined, color: kGreen),
            title: Text('Site isolation (Gecko Fission)'),
            subtitle: Text('Enabled in the Gecko runtime configuration.'),
          ),
          ListTile(
            leading: Icon(Icons.block, color: kGreen),
            title: Text('Network tracker and adult-site blocking'),
            subtitle: Text('GhostLeaf-owned advertising, analytics, social, attribution and adult-site rules. Categories and website exceptions are configured per identity above.'),
          ),
          ListTile(
            leading: Icon(Icons.extension, color: kGreen),
            title: Text('Third-party extensions'),
            subtitle: Text('Not supported. Only GhostLeaf’s built-in page-tools and tracker-filter extension is installed.'),
          ),
          ListTile(
            leading: Icon(Icons.warning_amber_rounded, color: kGreen),
            title: Text('Local phishing heuristics'),
            subtitle: Text('Checks look-alike domains and suspicious URL patterns locally. This is not a cloud AI model.'),
          ),
          SwitchListTile(
            title: const Text('Maximum security'),
            subtitle: const Text('No JavaScript JIT, WebAssembly, WebGL, web fonts or DRM. Some sites slow down or break. Applies after restarting the app.'),
            value: s.maximumSecurity,
            onChanged: s.setMaximumSecurity,
          ),
          SwitchListTile(
            title: const Text('Block WebRTC'),
            subtitle: const Text('Stops IP leaks around a VPN; breaks in-browser video calls'),
            value: s.blockWebRtc,
            onChanged: s.setBlockWebRtc,
          ),
          SwitchListTile(
            title: const Text('Fingerprint protection'),
            subtitle: const Text('Firefox resist-fingerprinting: uniform screen, timezone, fonts and timing'),
            value: s.fingerprintProtection,
            onChanged: s.setFingerprintProtection,
          ),
          SwitchListTile(
            title: const Text('Hide cookie banners and ad slots'),
            subtitle: const Text('Page style rules for well-known consent pop-ups and ad containers'),
            value: s.cosmeticCleanup,
            onChanged: s.setCosmeticCleanup,
          ),
          SwitchListTile(
            title: const Text('Google Safe Browsing'),
            subtitle: const Text('Malware warnings, but sends hashed URL prefixes to Google'),
            value: s.safeBrowsing,
            onChanged: s.setSafeBrowsing,
          ),
          SwitchListTile(
            title: const Text('Domain Lock'),
            subtitle: const Text('Stops automatic redirects to a different site. You can approve a single destination without disabling protection.'),
            value: s.domainLockEnabled,
            onChanged: s.setDomainLockEnabled,
          ),
          SwitchListTile(
            title: const Text('Banking-only mode'),
            subtitle: const Text('Restricts navigation to a built-in allowlist of banks and payment providers. This applies to the whole browser until switched off.'),
            value: s.bankingOnlyMode,
            onChanged: s.setBankingOnlyMode,
          ),
          _header('Downloads'),
          ListTile(
            leading: Icon(Icons.all_inclusive, color: kGreen),
            title: Text('No fixed per-file size limit'),
            subtitle: Text('Downloads stop automatically before critically low device storage (256 MB reserve).'),
          ),
          _dropdown<int>('Parallel connections per file', s.segments,
              const {1: '1', 2: '2', 4: '4', 6: '6'}, s.setSegments),
          _header('Panic & integrity'),
          SwitchListTile(
            title: const Text('Panic also erases the vault'),
            subtitle: const Text('Irreversible: every encrypted download is destroyed'),
            value: s.panicWipesVault,
            onChanged: s.setPanicWipesVault,
          ),
          SwitchListTile(
            title: const Text('Route through Tor (needs Orbot)'),
            subtitle: const Text('Start Orbot first. Pages will not load without it. Restart GhostLeaf after changing. Not as anonymous as Tor Browser.'),
            value: s.useTor,
            onChanged: s.setUseTor,
          ),
          SwitchListTile(
            title: const Text('Block risky downloads'),
            subtitle: const Text('Refuses apps, programs and other files rated high risk'),
            value: s.blockRiskyDownloads,
            onChanged: s.setBlockRiskyDownloads,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.screenshot_monitor),
            title: const Text('Screenshot protection'),
            subtitle: const Text('Blocks screenshots, screen recording and app previews. Turning it off requires biometric or device authentication.'),
            value: s.screenshotProtection,
            onChanged: _setScreenshotProtection,
          ),
          SwitchListTile(
            title: const Text('App lock'),
            subtitle: const Text('Ask for biometrics or your screen lock when GhostLeaf opens'),
            value: s.appLock,
            onChanged: s.setAppLock,
          ),
          SwitchListTile(
            title: const Text('Strict integrity mode'),
            subtitle: const Text('Refuse to run if hooking, debugging or a re-signed APK is detected'),
            value: s.strictIntegrity,
            onChanged: s.setStrictIntegrity,
          ),
          const SizedBox(height: 32),
        ]),
      ),
    );
  }
}
class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({
    super.key,
    required this.stats,
    required this.settings,
    required this.integrity,
    required this.identity,
    required this.biometric,
  });
  final PrivacyStats stats;
  final AppSettings settings;
  final IntegrityReport integrity;
  final IdentityInfo? identity;
  final bool biometric;
  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}
class _PrivacyScreenState extends State<PrivacyScreen> {
  String _dns = '…';
  @override
  void initState() {
    super.initState();
    NativeBridge.privateDnsMode().then((m) {
      if (mounted) setState(() => _dns = m);
    });
  }
  Widget _stat(String label, int v) => ListTile(
        dense: true,
        title: Text(label),
        trailing: Text('$v', style: const TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.bold, fontSize: 16)),
      );
  Widget _row(String label, String value, {bool good = true}) => ListTile(
        dense: true,
        title: Text(label),
        trailing: Text(value, style: TextStyle(color: good ? const Color(0xFF34D399) : Colors.orange)),
      );
  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final i = widget.integrity;
    final dnsGood = _dns == 'hostname' || _dns == 'opportunistic';
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: const Text('Privacy centre')),
      body: ListenableBuilder(
        listenable: widget.stats,
        builder: (context, _) => ListView(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('${widget.identity?.name ?? 'No identity'} — counters for this session only. Nothing here is saved or sent anywhere.',
                style: const TextStyle(color: Colors.white70)),
          ),
          _stat('Trackers and unsafe navigations blocked', widget.stats.blockedNavigations),
          _stat('Tracking links cleaned', widget.stats.linksCleaned),
          _stat('Downloads sealed in vault', widget.stats.downloadsSecured),
          _stat('Identities destroyed', widget.stats.wipes),
          const Divider(),
          _row('HTTPS-only', s.allowHttpBrowsing && !s.useTor && !s.bankingOnlyMode ? 'Private identities only' : 'On'),
          _row('Third-party cookies', 'Blocked'),
          _row('Telemetry sent to GhostLeaf', '0 bytes'),
          _row('WebRTC', s.blockWebRtc ? 'Blocked' : 'Allowed', good: s.blockWebRtc),
          _row('Fingerprint protection', s.fingerprintProtection ? 'On' : 'Off', good: s.fingerprintProtection),
          _row('Identity isolation', 'Separate cookie jar per identity'),
          _row('Lock on this identity', (widget.identity?.hasLock ?? false) ? (widget.identity?.lockMethod ?? '') : 'None', good: widget.identity?.hasLock ?? false),
          _row('Secure DNS (DoH)', s.dohMode == 0 ? 'Off' : 'On', good: s.dohMode != 0),
          _row('Android Private DNS (DNS-over-TLS)', _dns, good: dnsGood),
          if (!dnsGood)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton(onPressed: NativeBridge.openNetworkSettings, child: const Text('Open network settings to enable Private DNS')),
              ),
            ),
          const Divider(),
          _row('App integrity', i.clean ? 'Clean' : 'Issues found', good: i.clean),
          if (i.certOk == null) _row('Release signature check', 'Not configured', good: false),
          for (final f in i.findings)
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Text('• $f', style: const TextStyle(color: Colors.orange, fontSize: 12))),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}
class SiteReport {
  final String host;
  final int score;
  final String grade;
  final int thirdParties;
  final int trackerHits;
  final int blockedByEngine;
  final int cookies;
  final List<String> notes;
  const SiteReport({
    required this.host,
    required this.score,
    required this.grade,
    required this.thirdParties,
    required this.trackerHits,
    required this.blockedByEngine,
    required this.cookies,
    required this.notes,
  });
  static String gradeFor(int score) {
    if (score >= 90) return 'A+';
    if (score >= 80) return 'A';
    if (score >= 65) return 'B';
    if (score >= 50) return 'C';
    return 'D';
  }
}
class SiteReportSheet extends StatelessWidget {
  const SiteReportSheet({super.key, required this.report});
  final SiteReport report;
  @override
  Widget build(BuildContext context) {
    final r = report;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(12)),
            child: Text(r.grade, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF34D399))),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(r.host, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
        ]),
        const SizedBox(height: 16),
        Text('Score ${r.score}/100'),
        Text('Third-party hosts contacted: ${r.thirdParties}'),
        Text('Known tracker hosts that got through: ${r.trackerHits}'),
        Text('Cookies stored: ${r.cookies}'),
        Text('Blocked by the engine on this page: ${r.blockedByEngine}'),
        const Text('HTTPS: enforced'),
        for (final n in r.notes) Padding(padding: const EdgeInsets.only(top: 6), child: Text('⚠ $n', style: const TextStyle(color: Colors.orange))),
        const SizedBox(height: 8),
        const Text('Computed on-device from what this page loaded.', style: TextStyle(fontSize: 11, color: Colors.white38)),
      ]),
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname lib/ui/vault_screens.dart)"
cat > lib/ui/vault_screens.dart <<'GHOSTLEAF_EOF'
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/download_utils.dart';
import '../services/gecko_api.dart';
import '../services/native_bridge.dart';
import '../services/secure_stores.dart';
import 'screens.dart';
class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key, required this.identityId, required this.title});
  final String identityId;
  final String title;
  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}
class _BookmarksScreenState extends State<BookmarksScreen> {
  List<Map<Object?, Object?>>? _rows;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await GeckoApi.bookmarks(widget.identityId);
      if (mounted) setState(() => _rows = r);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }
  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text(widget.title)),
      body: _error != null
          ? Center(child: Text(_error!))
          : rows == null
              ? const Center(child: CircularProgressIndicator())
              : rows.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No bookmarks in this identity. Bookmarks are encrypted and never shared between identities.',
                            textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
                      ),
                    )
                  : ListView(children: [
                      for (final b in rows)
                        ListTile(
                          title: Text((b['title'] ?? '').toString().isEmpty ? (b['url'] ?? '').toString() : (b['title'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text((b['url'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () => Navigator.pop(context, (b['url'] ?? '').toString()),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              try {
                                await GeckoApi.removeBookmark(widget.identityId, (b['id'] as num?)?.toInt() ?? 0);
                              } catch (_) {}
                              await _load();
                            },
                          ),
                        ),
                    ]),
    );
  }
}
class ReadingListScreen extends StatefulWidget {
  const ReadingListScreen({super.key, required this.identityId, required this.title});
  final String identityId;
  final String title;
  @override
  State<ReadingListScreen> createState() => _ReadingListScreenState();
}
class _ReadingListScreenState extends State<ReadingListScreen> {
  List<Map<Object?, Object?>>? _rows;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final rows = await GeckoApi.readingList(widget.identityId);
      if (mounted) setState(() { _rows = rows; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }
  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text(widget.title)),
      body: _error != null
          ? Center(child: Text(_error!))
          : rows == null
              ? const Center(child: CircularProgressIndicator())
              : rows.isEmpty
                  ? const Center(child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Your Reading List is empty. Save a webpage from More to read it later.',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
                    ))
                  : ListView(children: [
                      for (final item in rows)
                        ListTile(
                          leading: const Icon(Icons.article_outlined),
                          title: Text((item['title'] ?? '').toString().isEmpty
                            ? (item['url'] ?? '').toString()
                            : (item['title'] ?? '').toString(),
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Text((item['url'] ?? '').toString(),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () => Navigator.pop(context, (item['url'] ?? '').toString()),
                          trailing: IconButton(
                            tooltip: 'Remove from Reading List',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await GeckoApi.removeReadingItem(widget.identityId, (item['id'] as num?)?.toInt() ?? 0);
                              await _load();
                            },
                          ),
                        ),
                    ]),
    );
  }
}
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.identityId, required this.title});
  final String identityId;
  final String title;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}
class _HistoryScreenState extends State<HistoryScreen> {
  List<Map<Object?, Object?>>? _rows;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await GeckoApi.history(widget.identityId);
      if (mounted) setState(() => _rows = r);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }
  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBar,
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Clear history',
            onPressed: () async {
              try {
                await GeckoApi.clearHistory(widget.identityId);
              } catch (_) {}
              await _load();
            },
          ),
        ],
      ),
      body: _error != null
          ? Center(child: Text(_error!))
          : rows == null
              ? const Center(child: CircularProgressIndicator())
              : rows.isEmpty
                  ? const Center(child: Text('No history.', style: TextStyle(color: Colors.white54)))
                  : ListView(children: [
                      for (final h in rows)
                        ListTile(
                          dense: true,
                          title: Text((h['title'] ?? '').toString().isEmpty ? (h['url'] ?? '').toString() : (h['title'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text((h['url'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () => Navigator.pop(context, (h['url'] ?? '').toString()),
                        ),
                    ]),
    );
  }
}
class PasswordsScreen extends StatefulWidget {
  const PasswordsScreen({super.key, required this.store, required this.currentHost});
  final PasswordStore store;
  final String currentHost;
  @override
  State<PasswordsScreen> createState() => _PasswordsScreenState();
}
class _PasswordsScreenState extends State<PasswordsScreen> {
  Timer? _clipTimer;
  bool _showPassword = false;
  @override
  void initState() {
    super.initState();
    unawaited(widget.store.ensureLoaded());
  }
  @override
  void dispose() {
    _clipTimer?.cancel();
    super.dispose();
  }
  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }
  Future<void> _copy(String value, String what) async {
    await Clipboard.setData(ClipboardData(text: value));
    _clipTimer?.cancel();
    _clipTimer = Timer(const Duration(seconds: 30), () {
      unawaited(Clipboard.setData(const ClipboardData(text: '')));
    });
    _toast('$what copied. Clipboard clears in 30 seconds.');
  }
  Future<void> _edit(PasswordEntry? existing) async {
    if (!widget.store.ready) {
      _toast(widget.store.loadError ?? 'Passwords are still loading');
      return;
    }
    _showPassword = false;
    final site = TextEditingController(text: existing?.site ?? widget.currentHost);
    final user = TextEditingController(text: existing?.user ?? '');
    final pass = TextEditingController(text: existing?.password ?? '');
    final note = TextEditingController(text: existing?.note ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add login' : 'Edit login'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: site, decoration: const InputDecoration(labelText: 'Website')),
              TextField(controller: user, decoration: const InputDecoration(labelText: 'Username / email')),
              TextField(
                controller: pass,
                obscureText: !_showPassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      tooltip: _showPassword ? 'Hide password' : 'Show password',
                      icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setDialogState(() => _showPassword = !_showPassword),
                    ),
                    IconButton(
                      tooltip: 'Generate',
                      icon: const Icon(Icons.casino_outlined),
                      onPressed: () => pass.text = generatePassword(),
                    ),
                  ]),
                ),
              ),
              TextField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    final entry = PasswordEntry(
      id: existing?.id ?? PasswordStore.newId(),
      site: site.text.trim(),
      user: user.text.trim(),
      password: pass.text,
      note: note.text.trim(),
    );
    site.dispose();
    user.dispose();
    pass.dispose();
    note.dispose();
    if (ok == true && entry.site.isNotEmpty && entry.password.isNotEmpty) {
      try {
        await widget.store.upsert(entry);
        _toast('Password saved');
      } catch (e) {
        _toast('Could not save password: $e');
      }
    }
  }
  Future<void> _remove(PasswordEntry entry) async {
    try {
      await widget.store.remove(entry);
      _toast('Password removed');
    } catch (e) {
      _toast('Could not remove password: $e');
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: const Text('Passwords')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: kGreen,
        onPressed: widget.store.ready ? () => _edit(null) : null,
        child: const Icon(Icons.add),
      ),
      body: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final items = widget.store.items;
          if (!widget.store.ready) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(widget.store.loadError ?? 'Loading saved passwords…', textAlign: TextAlign.center),
                  if (widget.store.loadError != null)
                    TextButton(onPressed: () => widget.store.ensureLoaded(), child: const Text('Retry')),
                ]),
              ),
            );
          }
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                    'Logins are sealed with AES-256-GCM (key in the Android Keystore). '
                    'There is no autofill: copy a value, paste it, and the clipboard is cleared after 30 seconds.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54)),
              ),
            );
          }
          return ListView(padding: const EdgeInsets.only(bottom: 88), children: [
            for (final e in items)
              ListTile(
                title: Text(e.site),
                subtitle: Text(e.user.isEmpty ? '(no username)' : e.user),
                onTap: () => _edit(e),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                      tooltip: 'Copy username', icon: const Icon(Icons.person_outline), onPressed: () => _copy(e.user, 'Username')),
                  IconButton(tooltip: 'Copy password', icon: const Icon(Icons.key), onPressed: () => _copy(e.password, 'Password')),
                  IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _remove(e)),
                ]),
              ),
          ]);
        },
      ),
    );
  }
}
enum PreviewKind { image, text }
PreviewKind? previewKindFor(String name) {
  switch (RiskAnalyzer.extensionOf(name)) {
    case 'png':
    case 'jpg':
    case 'jpeg':
    case 'gif':
    case 'webp':
    case 'bmp':
      return PreviewKind.image;
    case 'txt':
    case 'md':
    case 'csv':
    case 'json':
    case 'log':
      return PreviewKind.text;
    default:
      return null;
  }
}
class VaultPreviewScreen extends StatefulWidget {
  const VaultPreviewScreen({super.key, required this.entry, required this.kind});
  final VaultEntry entry;
  final PreviewKind kind;
  @override
  State<VaultPreviewScreen> createState() => _VaultPreviewScreenState();
}
class _VaultPreviewScreenState extends State<VaultPreviewScreen> {
  Uint8List? _bytes;
  String? _error;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }
  Future<void> _load() async {
    final limit = widget.kind == PreviewKind.image ? 12 * 1024 * 1024 : 512 * 1024;
    try {
      final b = await NativeBridge.vaultRead(widget.entry.id, limit);
      if (mounted) setState(() => _bytes = b);
    } catch (_) {
      if (mounted) setState(() => _error = 'Too large to preview here. Use Export instead.');
    }
  }
  @override
  void dispose() {
    _bytes = null;
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final b = _bytes;
    Widget body;
    if (_error != null) {
      body = Center(child: Text(_error!, style: const TextStyle(color: Colors.white70)));
    } else if (b == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (widget.kind == PreviewKind.image) {
      body = InteractiveViewer(
        child: Center(
          child: Image.memory(b, errorBuilder: (_, __, ___) => const Text('This image could not be decoded.')),
        ),
      );
    } else {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SelectableText(utf8.decode(b, allowMalformed: true), style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
      );
    }
    return Scaffold(
      appBar: AppBar(backgroundColor: kBar, title: Text(widget.entry.name, overflow: TextOverflow.ellipsis)),
      body: body,
    );
  }
}
GHOSTLEAF_EOF
mkdir -p "$(dirname pubspec.yaml)"
cat > pubspec.yaml <<'GHOSTLEAF_EOF'
name: ghostleaf
description: Hardened, privacy-first Android browser with isolated identities (Gecko engine), tracker blocking, encrypted download vault and panic wipe.
publish_to: 'none'
version: 2.1.0+2
environment:
  sdk: '>=3.4.0 <4.0.0'
dependencies:
  flutter:
    sdk: flutter
  shared_preferences: 2.5.6
dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: 4.0.0
flutter:
  uses-material-design: true
GHOSTLEAF_EOF
mkdir -p "$(dirname test/identity_test.dart)"
cat > test/identity_test.dart <<'GHOSTLEAF_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/services/gecko_api.dart';
void main() {
  group('IdentityInfo', () {
    test('parses a native identity map and applies safe defaults', () {
      final i = IdentityInfo.fromMap(<Object?, Object?>{'id': 'a1', 'name': 'Work', 'temporary': false, 'color': 0x3B82F6, 'isLocked': true, 'lockMethod': 'pin'});
      expect(i.name, 'Work');
      expect(i.hasLock, isTrue);
      expect(i.isLocked, isTrue);
      expect(i.keepHistory, isTrue);
      expect(i.tint.toARGB32(), 0xFF3B82F6);
    });
    test('no lock method means no lock', () {
      final i = IdentityInfo.fromMap(<Object?, Object?>{'id': 'b', 'name': 'x'});
      expect(i.hasLock, isFalse);
      expect(i.closePolicy, 'manual');
    });
  });
  group('TabInfo', () {
    test('label falls back to the host, then to a placeholder', () {
      expect(TabInfo.fromMap(<Object?, Object?>{'id': '1', 'url': 'https://example.com/a'}).label, 'example.com');
      expect(TabInfo.fromMap(<Object?, Object?>{'id': '2', 'title': 'Hello'}).label, 'Hello');
      expect(TabInfo.fromMap(<Object?, Object?>{'id': '3'}).label, 'New tab');
    });
  });
  test('NativeFailure prints its message, or the code when there is none', () {
    expect(const NativeFailure('LOCKED', 'This identity is locked').toString(), 'This identity is locked');
    expect(const NativeFailure('LOCKED', '').toString(), 'LOCKED');
  });
}
GHOSTLEAF_EOF
mkdir -p "$(dirname test/home_navigation_test.dart)"
cat > test/home_navigation_test.dart <<'GHOSTLEAF_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/services/identity_controller.dart';
void main() {
  test('keeps the currently selected tab when one is active', () {
    expect(homeNavigationTabId(selectedTabId: 'tab-2', startupTabId: 'tab-1', tabIds: ['tab-1', 'tab-2']), 'tab-2');
  });
  test('reuses the startup tab when Home is shown with session restore disabled', () {
    expect(homeNavigationTabId(selectedTabId: null, startupTabId: 'tab-1', tabIds: ['tab-1']), 'tab-1');
  });
  test('does not reuse a stale startup tab that no longer exists', () {
    expect(homeNavigationTabId(selectedTabId: null, startupTabId: 'old-tab', tabIds: ['new-tab']), isNull);
  });
  test('returns no tab when there are no existing tabs', () {
    expect(homeNavigationTabId(selectedTabId: null, startupTabId: null, tabIds: const []), isNull);
  });
}
GHOSTLEAF_EOF
mkdir -p "$(dirname test/security_shield_test.dart)"
cat > test/security_shield_test.dart <<'GHOSTLEAF_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/security/security_shield.dart';
void main() {
  group('isPrivateOrLocalHost', () {
    for (final h in [
      '127.0.0.1', '127.1', '2130706433', '0x7f.0.0.1', '0177.0.0.1', '10.1.2.3', '172.20.0.1',
      '192.168.1.1', '169.254.169.254', '100.64.0.1', '0.0.0.0', 'localhost', 'localhost.', 'a.localhost',
      'printer.local', 'router', '::1', '::ffff:127.0.0.1', 'fc00::1', 'fe80::1', 'fec0::1',
      '::8.8.8.8', '2002:c0a8:101::1', '2001:0:4136:e378:8000:63bf:3fff:fdd2',
      '64:ff9b:1::1', '192.0.2.1', '198.51.100.1', '203.0.113.1', 'fe80::1%wlan0', '',
    ]) {
      test('blocks $h', () => expect(SecurityShield.isPrivateOrLocalHost(h), isTrue));
    }
    for (final h in ['duckduckgo.com', '8.8.8.8', '172.32.0.1', 'example.co.uk', '2606:4700::1111']) {
      test('allows $h', () => expect(SecurityShield.isPrivateOrLocalHost(h), isFalse));
    }
  });
  test('tracker matching is suffix-aware, not substring', () {
    expect(SecurityShield.isTrackerOrAdHost('stats.doubleclick.net'), isTrue);
    expect(SecurityShield.isTrackerOrAdHost('notdoubleclick.net'), isFalse);
    expect(SecurityShield.isTrackerOrAdHost('adjust.com'), isFalse);
    expect(SecurityShield.isTrackerOrAdHost('connect.facebook.net'), isTrue);
  });
  test('rule registry has stable, disjoint categories', () {
    expect(kTrackerRuleCategories.keys.toSet(),
        {'advertising', 'analytics', 'social', 'attribution', 'adult_content'});
    final all = kTrackerRuleCategories.values.expand((v) => v).toList();
    expect(all.length, all.toSet().length);
    expect(kTrackerDomains.toSet().intersection(kAdultContentDomains.toSet()), isEmpty);
    expect(all.toSet(), {...kTrackerDomains, ...kAdultContentDomains});
    expect(kTrackerRuleCategories['advertising'], contains('doubleclick.net'));
    expect(kTrackerRuleCategories['analytics'], contains('google-analytics.com'));
    expect(kTrackerRuleCategories['social'], contains('facebook.net'));
    expect(kTrackerRuleCategories['attribution'], contains('appsflyer.com'));
    expect(kAdultContentDomains, contains('pornhub.com'));
    expect(kAdultContentDomains.length, greaterThanOrEqualTo(20));
    expect(SecurityShield.isAdultContentHost('www.pornhub.com'), isTrue);
    expect(SecurityShield.isAdultContentHost('notpornhub.com'), isFalse);
    expect(SecurityShield.isAdultContentHost('example.com'), isFalse);
  });
  test('baseDomain handles multi-label suffixes', () {
    expect(SecurityShield.baseDomain('www.bbc.co.uk'), 'bbc.co.uk');
    expect(SecurityShield.baseDomain('a.b.example.com'), 'example.com');
    expect(SecurityShield.baseDomain('evil.co.uk'), isNot(SecurityShield.baseDomain('bbc.co.uk')));
  });
  group('evaluateNavigation', () {
    NavigationDecision eval(String u, {String? lock = 'example.com', bool gesture = false}) =>
        SecurityShield.evaluateNavigation(
            targetUri: Uri.parse(u), lockedBaseDomain: lock, domainLockEnabled: true, hasUserGesture: gesture);
    test('blocks http, javascript, file, intent', () {
      for (final u in ['http://example.com', 'javascript:alert(1)', 'file:///etc/passwd', 'intent://x#Intent;end']) {
        expect(eval(u).allow, isFalse, reason: u);
      }
    });
    test('blocks known adult domains and their subdomains', () {
      expect(eval('https://pornhub.com/').allow, isFalse);
      expect(eval('https://www.xvideos.com/').allow, isFalse);
      expect(eval('https://notpornhub.com/', gesture: true).allow, isTrue);
    });
    test('blocks credentials in URL', () => expect(eval('https://example.com@evil.com/').allow, isFalse));
    test('lock blocks automatic cross-site redirect only', () {
      expect(eval('https://other.org/').allow, isFalse);
      expect(eval('https://other.org/', gesture: true).allow, isTrue);
      expect(eval('https://sub.example.com/').allow, isTrue);
    });
    test('QR redirect from qrfy.io to youtu.be requires explicit approval', () {
      expect(eval('https://youtu.be/P_58qzW25Ww', lock: 'qrfy.io').allow, isFalse);
      expect(eval('https://youtu.be/P_58qzW25Ww', lock: 'qrfy.io', gesture: true).allow, isTrue);
    });
  });
  group('normalizeUserInput', () {
    test('upgrades http, case-insensitively', () {
      expect(SecurityShield.normalizeUserInput('http://example.com'), 'https://example.com');
      expect(SecurityShield.normalizeUserInput('HTTP://Example.com/a'), 'https://Example.com/a');
    });
    test('domains vs searches', () {
      expect(SecurityShield.normalizeUserInput('example.com/x?y=1'), 'https://example.com/x?y=1');
      expect(SecurityShield.normalizeUserInput('node.js tutorial'), startsWith('https://duckduckgo.com/?q='));
      expect(SecurityShield.normalizeUserInput('e.g.'), startsWith('https://duckduckgo.com/?q='));
      expect(SecurityShield.normalizeUserInput('javascript:alert(document.domain)'), startsWith('https://duckduckgo.com/?q='));
    });
    test('empty goes home', () => expect(SecurityShield.normalizeUserInput('  '), SecurityShield.homeUrl));
    test('other engines', () {
      expect(SecurityShield.normalizeUserInput('hello world', engine: SearchEngine.brave),
          startsWith('https://search.brave.com/search?q='));
      expect(SecurityShield.normalizeUserInput('hi', engine: SearchEngine.startpage),
          startsWith('https://www.startpage.com/sp/search?query='));
      expect(SecurityShield.normalizeUserInput('hi', engine: SearchEngine.searxng, searxBase: 'searx.example.org'),
          'https://searx.example.org/search?q=hi');
      expect(SecurityShield.normalizeUserInput('hi', engine: SearchEngine.searxng), startsWith('https://duckduckgo.com/'));
    });
    test('searx base must be public https', () {
      expect(SecurityShield.parseSearxBase('http://x.example.org'), isNull);
      expect(SecurityShield.parseSearxBase('192.168.1.5'), isNull);
      expect(SecurityShield.parseSearxBase(''), isNull);
    });
  });
  group('stripTrackingParams', () {
    String clean(String u) => SecurityShield.stripTrackingParams(Uri.parse(u)).toString();
    test('removes only tracking parameters', () {
      expect(clean('https://amazon.com/item?utm_source=facebook'), 'https://amazon.com/item');
      expect(clean('https://a.com/x?id=3&utm_medium=x&fbclid=1#f'), 'https://a.com/x?id=3#f');
      expect(clean('https://a.com/?GCLID=1&q=a%20b'), 'https://a.com/?q=a%20b');
    });
    test('leaves clean URLs untouched', () {
      final u = Uri.parse('https://a.com/?q=1&page=2');
      expect(identical(SecurityShield.stripTrackingParams(u), u), isTrue);
    });
  });
}
GHOSTLEAF_EOF
mkdir -p "$(dirname test/services_test.dart)"
cat > test/services_test.dart <<'GHOSTLEAF_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/security/threat_heuristics.dart';
import 'package:ghostleaf/services/download_utils.dart';
void main() {
  group('FileNamer', () {
    test('RFC 5987 filename*', () {
      final n = FileNamer.fromHeaders(
          url: Uri.parse('https://x.com/d'), contentDisposition: "attachment; filename*=UTF-8''na%C3%AFve%20file.txt");
      expect(n, 'naïve file.txt');
    });
    test('quoted filename', () {
      expect(FileNamer.fromHeaders(url: Uri.parse('https://x.com/d'), contentDisposition: 'attachment; filename="a b.pdf"'),
          'a b.pdf');
    });
    test('falls back to URL path and MIME', () {
      expect(FileNamer.fromHeaders(url: Uri.parse('https://x.com/files/report%20final.pdf?x=1')), 'report final.pdf');
      expect(FileNamer.fromHeaders(url: Uri.parse('https://x.com/download'), mime: 'application/pdf; charset=binary'),
          'download.pdf');
    });
    test('sanitize blocks path tricks and bidi overrides', () {
      final s = FileNamer.sanitize('../../etc/passwd');
      expect(s.contains('/'), isFalse);
      expect(s.startsWith('.'), isFalse);
      expect(FileNamer.sanitize('photo${String.fromCharCode(0x202E)}gpj.exe'), 'photogpj.exe');
      expect(FileNamer.sanitize('   '), 'download');
    });
    test('long names keep their extension', () {
      final s = FileNamer.sanitize('${'a' * 300}.pdf');
      expect(s.length, 120);
      expect(s.endsWith('.pdf'), isTrue);
    });
  });
  group('RiskAnalyzer', () {
    test('by extension', () {
      expect(RiskAnalyzer.assess('setup.apk', null).level, RiskLevel.high);
      expect(RiskAnalyzer.assess('photo.jpg', null).level, RiskLevel.low);
      expect(RiskAnalyzer.assess('a.zip', null).level, RiskLevel.medium);
      expect(RiskAnalyzer.assess('invoice.pdf.exe', null).level, RiskLevel.high);
    });
    test('by content', () {
      expect(RiskAnalyzer.assess('photo.jpg', null, head: [0x4D, 0x5A, 0, 0]).level, RiskLevel.high);
      expect(RiskAnalyzer.assess('notes.txt', null, head: [0x68, 0x65, 0x6C, 0x6C]).level, RiskLevel.low);
    });
  });
  test('formatBytes', () {
    expect(formatBytes(0), '0 B');
    expect(formatBytes(1536), '1.5 KB');
    expect(formatBytes(5 * 1024 * 1024), '5.0 MB');
  });
  group('ThreatHeuristics', () {
    for (final h in ['paypa1.com', 'secure-paypal-login.xyz', 'paypal.com.evil.xyz', 'xn--pypal-4ve.com', 'amazon.zip']) {
      test('flags $h', () => expect(ThreatHeuristics.assess(h).suspicious, isTrue));
    }
    for (final h in [
      'duckduckgo.com', 'github.com', 'accounts.google.com', 'bbc.co.uk', 'en.wikipedia.org', 'amazon.in',
      'mail.yahoo.com', 'example.com', '8.8.8.8',
    ]) {
      test('allows $h', () => expect(ThreatHeuristics.assess(h).suspicious, isFalse));
    }
    test('banking hosts', () {
      expect(ThreatHeuristics.isBankingHost('netbanking.hdfcbank.com'), isTrue);
      expect(ThreatHeuristics.isBankingHost('example.com'), isFalse);
    });
  });
}
GHOSTLEAF_EOF
mkdir -p "$(dirname test/bookmarks_screen_test.dart)"
cat > test/bookmarks_screen_test.dart <<'GHOSTLEAF_EOF'
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/ui/vault_screens.dart';

const _browser = MethodChannel('ghostleaf/browser');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_browser, null);
  });

  testWidgets('Bookmarks shows the identity-specific empty state', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_browser, (call) async {
      expect(call.method, 'bookmarks');
      expect(call.arguments['identityId'], 'work');
      return <String, Object?>{'ok': true, 'data': <Object?>[]};
    });

    await tester.pumpWidget(const MaterialApp(
      home: BookmarksScreen(identityId: 'work', title: 'Work bookmarks'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Work bookmarks'), findsOneWidget);
    expect(find.textContaining('No bookmarks in this identity'), findsOneWidget);
  });

  testWidgets('Selecting a bookmark returns its URL to the caller', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_browser, (call) async {
      if (call.method == 'bookmarks') {
        return <String, Object?>{
          'ok': true,
          'data': <Object?>[
            <Object?, Object?>{'id': 7, 'title': 'Example page', 'url': 'https://example.com/saved'},
          ],
        };
      }
      return null;
    });

    String? selectedUrl;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () async {
            selectedUrl = await Navigator.of(context).push<String>(
              MaterialPageRoute<String>(
                builder: (_) => const BookmarksScreen(identityId: 'work', title: 'Bookmarks'),
              ),
            );
          },
          child: const Text('Open bookmarks'),
        ),
      )),
    ));
    await tester.tap(find.text('Open bookmarks'));
    await tester.pumpAndSettle();
    expect(find.text('Example page'), findsOneWidget);

    await tester.tap(find.text('Example page'));
    await tester.pumpAndSettle();
    expect(selectedUrl, 'https://example.com/saved');
  });

  testWidgets('Removing a bookmark calls native storage and refreshes the list', (tester) async {
    var listCalls = 0;
    Object? removedArguments;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_browser, (call) async {
      if (call.method == 'bookmarks') {
        listCalls++;
        if (listCalls == 1) {
          return <String, Object?>{
            'ok': true,
            'data': <Object?>[
              <Object?, Object?>{'id': 19, 'title': 'Remove me', 'url': 'https://example.com/remove'},
            ],
          };
        }
        return <String, Object?>{'ok': true, 'data': <Object?>[]};
      }
      if (call.method == 'removeBookmark') {
        removedArguments = call.arguments;
        return <String, Object?>{'ok': true, 'data': null};
      }
      throw MissingPluginException('Unexpected browser method: ${call.method}');
    });

    await tester.pumpWidget(const MaterialApp(
      home: BookmarksScreen(identityId: 'private-test', title: 'Bookmarks'),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Remove me'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    expect(removedArguments, isA<Map<Object?, Object?>>());
    expect((removedArguments as Map)['identityId'], 'private-test');
    expect((removedArguments as Map)['rowId'], 19);
    expect(listCalls, 2);
    expect(find.textContaining('No bookmarks in this identity'), findsOneWidget);
  });
}
GHOSTLEAF_EOF
cat >> android/build.gradle.kts <<'GHOSTLEAF_EOF'
allprojects {
    repositories {
        maven { url = uri("https://maven.mozilla.org/maven2/") }
    }
}
GHOSTLEAF_EOF
cat >> android/app/build.gradle.kts <<'GHOSTLEAF_EOF'
android {
    compileSdk {
        version = release(37) { minorApiLevel = 2 }
    }
    defaultConfig {
        minSdk = 29
    }
    androidResources {
        // Keep underscore-prefixed asset directories available to app-owned resources.
        // Keep the other default exclusions but deliberately allow underscore directories.
        ignoreAssetsPattern = "!.svn:!.git:!.ds_store:!*.scc:.*:!CVS:!thumbs.db:!picasa.ini:!*~"
    }
    packaging {
        jniLibs { useLegacyPackaging = true }
    }
    buildTypes {
        release {
            isDebuggable = false
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}
dependencies {
    implementation("org.mozilla.geckoview:geckoview-omni:162.0.20261214154921")
    implementation("androidx.appcompat:appcompat:1.7.0")
    implementation("androidx.biometric:biometric:1.1.0")
    implementation("androidx.fragment:fragment:1.8.5")
    testImplementation("junit:junit:4.13.2")
}
GHOSTLEAF_EOF
mkdir -p android/app/src/test/java/com/ghostleaf/ghostleaf
cat > android/app/src/test/java/com/ghostleaf/ghostleaf/NetworkAddressPolicyTest.kt <<'GHOSTLEAF_EOF'
package com.ghostleaf.ghostleaf
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
class NetworkAddressPolicyTest {
    @Test fun strictDohUsesKnownResolverWhenCustomUrlIsInvalid() {
        val result = GeckoHost.resolveDns(2, 3, "not-a-resolver")
        assertEquals("https://mozilla.cloudflare-dns.com/dns-query", result.uri)
        assertTrue(result.usedStrictFallback)
    }
    @Test fun opportunisticDohMayFallBackToSystemWhenCustomUrlIsInvalid() {
        val result = GeckoHost.resolveDns(1, 3, "not-a-resolver")
        assertNull(result.uri)
        assertFalse(result.usedStrictFallback)
    }
    @Test fun strictDohAcceptsValidCustomHttpsResolver() {
        val result = GeckoHost.resolveDns(2, 3, "https://resolver.example/dns-query")
        assertEquals("https://resolver.example/dns-query", result.uri)
        assertFalse(result.usedStrictFallback)
    }
    @Test fun dohOffDoesNotConfigureResolver() {
        assertNull(GeckoHost.resolveDns(0, 0, "").uri)
    }
    @Test fun blocksPrivateAndLoopbackIpv4() {
        listOf("127.0.0.1", "10.1.2.3", "192.168.1.1", "172.16.0.1", "169.254.1.2",
            "100.64.0.1", "0.0.0.0", "224.0.0.1", "192.0.2.1", "198.51.100.1", "203.0.113.1").forEach {
            assertTrue("$it must be blocked", GhostleafNetworkPolicy.isPrivateHost(it))
        }
    }
    @Test fun blocksLegacyIpv4Representations() {
        listOf("127.1", "2130706433", "0x7f000001", "0177.0.0.1").forEach {
            assertTrue("$it must be blocked", GhostleafNetworkPolicy.isPrivateHost(it))
        }
    }
    @Test fun blocksLocalNamesAndPrivateIpv6() {
        listOf("localhost", "printer.local", "router.lan", "::1", "fc00::1", "fe80::1",
            "::8.8.8.8", "2002:c0a8:101::1", "2001:0:4136:e378:8000:63bf:3fff:fdd2",
            "64:ff9b:1::1", "fec0::1", "fe80::1%wlan0").forEach {
            assertTrue("$it must be blocked", GhostleafNetworkPolicy.isPrivateHost(it))
        }
    }
    @Test fun permitsOrdinaryPublicHostsAndAddresses() {
        listOf("example.com", "8.8.8.8", "1.1.1.1", "2606:4700:4700::1111").forEach {
            assertFalse("$it should be allowed by the private-host check", GhostleafNetworkPolicy.isPrivateHost(it))
        }
    }
    @Test fun detectsHighConfidenceBrandLookalikes() {
        assertTrue(GhostleafNetworkPolicy.phishingReasons("paypa1-login.xyz").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("amazon.zip").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("xn--pypal-4ve.com").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("example.com").isEmpty())
    }
    @Test fun detectsBrandNamesHiddenInDeceptiveSubdomainsAndBaseLabels() {
        assertTrue(GhostleafNetworkPolicy.phishingReasons("paypal.com.attacker.example").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("hdfcbank.com.evil.in").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("paypal-shop.example").isNotEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("login.paypal.com").isEmpty())
        assertTrue(GhostleafNetworkPolicy.phishingReasons("secure.hdfcbank.com").isEmpty())
    }
}
GHOSTLEAF_EOF


mkdir -p test
cat > test/password_store_test.dart <<'GHOSTLEAF_EOF'
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import '../lib/services/secure_stores.dart';

PasswordEntry entry() => const PasswordEntry(
  id: 'p1', site: 'example.com', user: 'alice', password: 'secret', note: '',
);

void main() {
  test('malformed vault data is not treated as an empty password list', () async {
    var writes = 0;
    final store = PasswordStore(
      readBlob: () async => '{broken',
      writeBlob: (json) async { writes++; },
    );
    await store.ensureLoaded();
    expect(store.ready, isFalse);
    expect(store.loadError, isNotNull);
    await expectLater(store.upsert(entry()), throwsA(isA<StateError>()));
    expect(writes, 0);
    expect(store.items, isEmpty);
  });

  test('failed save does not change the in-memory password list', () async {
    final store = PasswordStore(
      readBlob: () async => '[]',
      writeBlob: (json) async => throw StateError('storage full'),
    );
    await store.ensureLoaded();
    await expectLater(store.upsert(entry()), throwsA(isA<StateError>()));
    expect(store.items, isEmpty);
  });

  test('failed delete preserves the in-memory entry', () async {
    final store = PasswordStore(
      readBlob: () async => jsonEncode([{
        'id': 'p1', 'site': 'example.com', 'user': 'alice',
        'password': 'secret', 'note': '',
      }]),
      writeBlob: (json) async => throw StateError('storage full'),
    );
    await store.ensureLoaded();
    expect(store.items, hasLength(1));
    await expectLater(store.remove(store.items.single), throwsA(isA<StateError>()));
    expect(store.items, hasLength(1));
  });

  test('successful save commits memory only after the encrypted blob write returns', () async {
    String? written;
    final store = PasswordStore(
      readBlob: () async => '[]',
      writeBlob: (json) async { written = json; },
    );
    await store.ensureLoaded();
    await store.upsert(entry());
    expect(store.items.single.password, 'secret');
    expect(jsonDecode(written!) as List<dynamic>, hasLength(1));
  });
}
GHOSTLEAF_EOF


# CVE-2026-102554 dependency pin and persistent app dependency locking.
cat >> android/app/build.gradle.kts <<'GHOSTLEAF_DEPENDENCY_HARDENING'
dependencies {
    constraints {
        implementation("com.google.guava:guava:33.7.2-android") {
            version { strictly("33.7.2-android") }
            because("CVE-2026-102554: require the patched Guava Android artifact")
        }
    }
}

dependencyLocking {
    lockAllConfigurations()
}
GHOSTLEAF_DEPENDENCY_HARDENING

cat >> android/app/build.gradle.kts <<'GHOSTLEAF_LINT_TOOLCHAIN_HARDENING'
// Keep Android lint's build-only dependency graph patched as well as the shipped app runtime.
configurations.matching { it.name == "androidLintTool" }.configureEach {
    resolutionStrategy.eachDependency {
        when (requested.group + ":" + requested.name) {
            "com.google.guava:guava" -> useVersion("33.7.2-android")
            "org.bouncycastle:bcprov-jdk18on" -> useVersion("1.85")
            "org.bouncycastle:bcpkix-jdk18on" -> useVersion("1.85")
            "org.apache.commons:commons-lang3" -> useVersion("3.18.0")
            "org.apache.httpcomponents:httpclient" -> useVersion("4.5.13")
        }
    }
}
GHOSTLEAF_LINT_TOOLCHAIN_HARDENING

# Authorized media resolution selection. This UI only consumes direct, HTTPS media
# variants supplied by an authorized source adapter; it does not extract protected
# streams or discover YouTube playback URLs.
mkdir -p lib/services test
cat > lib/services/media_resolution.dart <<'GHOSTLEAF_MEDIA_RESOLUTION_EOF'
import 'package:flutter/material.dart';

import 'download_manager.dart';

/// A direct media rendition supplied by a source the user is authorized to download.
@immutable
class MediaVariant {
  const MediaVariant({
    required this.uri,
    required this.width,
    required this.height,
    required this.mimeType,
    this.contentLength = -1,
    this.userAgent,
  });

  final Uri uri;
  final int width;
  final int height;
  final String mimeType;
  final int contentLength;
  final String? userAgent;

  String get resolutionLabel => '${height}p';

  bool get isDownloadable {
    final mime = mimeType.split(';').first.trim().toLowerCase();
    return uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty &&
        width > 0 &&
        height > 0 &&
        mime.startsWith('video/') &&
        (contentLength >= -1);
  }
}

/// Normalizes provider results and rejects unsafe or non-video candidates.
class MediaVariantCatalog {
  const MediaVariantCatalog();

  List<MediaVariant> normalize(Iterable<MediaVariant> input) {
    final unique = <String, MediaVariant>{};
    for (final variant in input) {
      if (!variant.isDownloadable) continue;
      final key = '${variant.width}x${variant.height}|${variant.uri}';
      unique.putIfAbsent(key, () => variant);
    }
    final result = unique.values.toList()
      ..sort((a, b) {
        final byHeight = b.height.compareTo(a.height);
        return byHeight != 0 ? byHeight : b.width.compareTo(a.width);
      });
    return List<MediaVariant>.unmodifiable(result);
  }
}

/// Resolution-only picker backed by GhostLeaf's existing encrypted download queue.
///
/// The caller must obtain [variants] from an authorized source adapter. The picker
/// intentionally performs no page scraping, stream extraction, or host bypass.
class MediaResolutionPicker {
  const MediaResolutionPicker._();

  static Future<DownloadTask?> show({
    required BuildContext context,
    required DownloadManager manager,
    required Iterable<MediaVariant> variants,
    required String fileName,
    String? title,
  }) async {
    final available = const MediaVariantCatalog().normalize(variants);
    if (available.isEmpty) {
      throw StateError('No authorized downloadable video resolutions are available.');
    }

    final selected = await showModalBottomSheet<MediaVariant>(
      context: context,
      backgroundColor: const Color(0xFF141A1C),
      isScrollControlled: false,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                title == null || title.trim().isEmpty
                    ? 'Choose video resolution'
                    : title.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Text(
                'Select an available resolution',
                style: TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ),
            for (final variant in available)
              ListTile(
                key: ValueKey('media-resolution-${variant.width}x${variant.height}'),
                leading: const Icon(Icons.video_file_outlined, color: Color(0xFF5EEAD4)),
                title: Text(
                  variant.resolutionLabel,
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  '${variant.width} × ${variant.height}'
                  '${variant.contentLength > 0 ? '  •  ${_formatSize(variant.contentLength)}' : ''}',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                trailing: const Icon(Icons.download, color: Color(0xFF5EEAD4)),
                onTap: () => Navigator.of(sheetContext).pop(variant),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (selected == null) return null;
    if (!selected.isDownloadable) {
      throw StateError('The selected media source is no longer valid.');
    }

    final mime = selected.mimeType.split(';').first.trim().toLowerCase();
    final extension = switch (mime) {
      'video/mp4' => 'mp4',
      'video/webm' => 'webm',
      'video/x-matroska' => 'mkv',
      _ => 'video',
    };
    final safeBase = fileName
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_')
        .trim()
        .replaceAll(RegExp(r'\.+$'), '');
    final base = safeBase.isEmpty ? 'video' : safeBase;
    final outputName = base.toLowerCase().endsWith('.$extension')
        ? base
        : '$base.$extension';

    // DownloadManager enforces Tor-mode, risky-file, queue and vault policies.
    return manager.enqueue(
      url: selected.uri,
      fileName: outputName,
      mime: mime,
      userAgent: selected.userAgent,
    );
  }

  static String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).ceil()} KB';
  }
}
GHOSTLEAF_MEDIA_RESOLUTION_EOF

cat > test/media_resolution_test.dart <<'GHOSTLEAF_MEDIA_RESOLUTION_TEST_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/services/media_resolution.dart';

MediaVariant variant({
  String url = 'https://cdn.example.test/video-720.mp4',
  int width = 1280,
  int height = 720,
  String mime = 'video/mp4',
  int size = -1,
}) => MediaVariant(
  uri: Uri.parse(url),
  width: width,
  height: height,
  mimeType: mime,
  contentLength: size,
);

void main() {
  const catalog = MediaVariantCatalog();

  test('orders available variants from highest resolution to lowest', () {
    final result = catalog.normalize([
      variant(width: 640, height: 360, url: 'https://cdn.example.test/360.mp4'),
      variant(width: 1920, height: 1080, url: 'https://cdn.example.test/1080.mp4'),
      variant(width: 1280, height: 720),
    ]);

    expect(result.map((item) => item.resolutionLabel), ['1080p', '720p', '360p']);
  });

  test('rejects insecure, credential-bearing and non-video sources', () {
    final result = catalog.normalize([
      variant(url: 'http://cdn.example.test/video.mp4'),
      variant(url: 'https://user:pass@cdn.example.test/video.mp4'),
      variant(mime: 'text/html'),
      variant(width: 0),
      variant(height: -1),
    ]);

    expect(result, isEmpty);
  });

  test('deduplicates identical rendition URLs and dimensions', () {
    final item = variant();
    final result = catalog.normalize([item, item]);

    expect(result, hasLength(1));
  });

  test('does not mutate provider-owned input collections', () {
    final input = [
      variant(width: 640, height: 360, url: 'https://cdn.example.test/360.mp4'),
      variant(width: 1280, height: 720),
    ];
    catalog.normalize(input);

    expect(input.first.height, 360);
    expect(input, hasLength(2));
  });

  test('returns an immutable normalized list', () {
    final result = catalog.normalize([variant()]);

    expect(() => result.add(variant()), throwsUnsupportedError);
  });
}
GHOSTLEAF_MEDIA_RESOLUTION_TEST_EOF
), '');
    final base = safeBase.isEmpty ? 'video' : safeBase;
    final outputName = base.toLowerCase().endsWith('.$extension')
        ? base
        : '$base.$extension';

    // DownloadManager enforces Tor-mode, risky-file, queue and vault policies.
    return manager.enqueue(
      url: selected.uri,
      fileName: outputName,
      mime: mime,
      userAgent: selected.userAgent,
    );
  }

  static String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).ceil()} KB';
  }
}
GHOSTLEAF_MEDIA_RESOLUTION_EOF

cat > test/media_resolution_test.dart <<'GHOSTLEAF_MEDIA_RESOLUTION_TEST_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostleaf/services/media_resolution.dart';

MediaVariant variant({
  String url = 'https://cdn.example.test/video-720.mp4',
  int width = 1280,
  int height = 720,
  String mime = 'video/mp4',
  int size = -1,
}) => MediaVariant(
  uri: Uri.parse(url),
  width: width,
  height: height,
  mimeType: mime,
  contentLength: size,
);

void main() {
  const catalog = MediaVariantCatalog();

  test('orders available variants from highest resolution to lowest', () {
    final result = catalog.normalize([
      variant(width: 640, height: 360, url: 'https://cdn.example.test/360.mp4'),
      variant(width: 1920, height: 1080, url: 'https://cdn.example.test/1080.mp4'),
      variant(width: 1280, height: 720),
    ]);

    expect(result.map((item) => item.resolutionLabel), ['1080p', '720p', '360p']);
  });

  test('rejects insecure, credential-bearing and non-video sources', () {
    final result = catalog.normalize([
      variant(url: 'http://cdn.example.test/video.mp4'),
      variant(url: 'https://user:pass@cdn.example.test/video.mp4'),
      variant(mime: 'text/html'),
      variant(width: 0),
      variant(height: -1),
    ]);

    expect(result, isEmpty);
  });

  test('deduplicates identical rendition URLs and dimensions', () {
    final item = variant();
    final result = catalog.normalize([item, item]);

    expect(result, hasLength(1));
  });

  test('does not mutate provider-owned input collections', () {
    final input = [
      variant(width: 640, height: 360, url: 'https://cdn.example.test/360.mp4'),
      variant(width: 1280, height: 720),
    ];
    catalog.normalize(input);

    expect(input.first.height, 360);
    expect(input, hasLength(2));
  });

  test('returns an immutable normalized list', () {
    final result = catalog.normalize([variant()]);

    expect(() => result.add(variant()), throwsUnsupportedError);
  });
}
GHOSTLEAF_MEDIA_RESOLUTION_TEST_EOF
