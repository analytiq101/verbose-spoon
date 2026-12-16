/*
 * GhostLeaf Cosmetic Runtime — 0.7.0
 * Injects host-scoped CSS through the WebExtensions Tabs API as a user stylesheet.
 * Rule text is never executed as JavaScript or inserted into page-owned style tags.
 */
(function (root, factory) {
  'use strict';
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  if (root) root.GhostLeafCosmeticRuntime = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  function createAdapter(webExtensionApi, engineApi, listDefinitions, options) {
    if (!webExtensionApi || !webExtensionApi.tabs || typeof webExtensionApi.tabs.insertCSS !== 'function' || !webExtensionApi.tabs.onUpdated) {
      throw new TypeError('tabs.insertCSS and tabs.onUpdated are required');
    }
    if (!engineApi || typeof engineApi.createRuleManager !== 'function') {
      throw new TypeError('GhostLeaf filter engine is unavailable');
    }
    if (!Array.isArray(listDefinitions)) throw new TypeError('Rule lists must be an array');

    const manager = options && options.manager ? options.manager : engineApi.createRuleManager();
    if (!manager || typeof manager.cosmeticSelectors !== 'function') throw new TypeError('A compatible shared rule manager is required');
    const seen = new Set();
    for (const list of listDefinitions) {
      if (!list || typeof list.id !== 'string' || typeof list.source !== 'string') throw new TypeError('Each rule list needs string id and source fields');
      if (seen.has(list.id)) throw new TypeError(`Duplicate rule list: ${list.id}`);
      seen.add(list.id);
      manager.replaceList(list.id, list.source, {
        name: typeof list.name === 'string' ? list.name : list.id,
        enabled: typeof list.enabled === 'boolean' ? list.enabled : true
      });
    }

    let installed = false;
    let inserted = 0;
    let rejected = 0;
    let truncated = 0;
    const maxSelectors = options && options.maxSelectors || 512;
    const maxCssChars = options && options.maxCssChars || 128 * 1024;

    function cssForUrl(url) {
      const selectors = manager.cosmeticSelectors(url);
      const output = [];
      let chars = 0;
      for (const selector of selectors) {
        if (output.length >= maxSelectors) break;
        const rule = `${selector} { display: none !important; }`;
        const extra = rule.length + (output.length ? 1 : 0);
        if (chars + extra > maxCssChars) break;
        output.push(rule);
        chars += extra;
      }
      truncated += Math.max(0, selectors.length - output.length);
      return output.join('\n');
    }

    function onUpdated(tabId, changeInfo, tab) {
      if (!changeInfo || changeInfo.status !== 'loading' || !tab || typeof tab.url !== 'string') return Promise.resolve(false);
      if (!/^https?:\/\//i.test(tab.url)) return Promise.resolve(false);
      const css = cssForUrl(tab.url);
      if (!css) return Promise.resolve(false);
      // User-origin CSS prevents ordinary site styles from overriding cosmetic hiding.
      return Promise.resolve(webExtensionApi.tabs.insertCSS(tabId, {
        code: css,
        cssOrigin: 'user',
        runAt: 'document_start'
      })).then(() => {
        inserted++;
        return true;
      }).catch(() => {
        rejected++;
        return false;
      });
    }

    function onRemoved() { /* Per-tab CSS is discarded with the document; no persistent state. */ }

    function install() {
      if (installed) return false;
      webExtensionApi.tabs.onUpdated.addListener(onUpdated);
      if (webExtensionApi.tabs.onRemoved && typeof webExtensionApi.tabs.onRemoved.addListener === 'function') {
        webExtensionApi.tabs.onRemoved.addListener(onRemoved);
      }
      installed = true;
      return true;
    }

    function dispose() {
      if (!installed) return false;
      webExtensionApi.tabs.onUpdated.removeListener(onUpdated);
      if (webExtensionApi.tabs.onRemoved && typeof webExtensionApi.tabs.onRemoved.removeListener === 'function') {
        webExtensionApi.tabs.onRemoved.removeListener(onRemoved);
      }
      installed = false;
      return true;
    }

    return Object.freeze({
      manager,
      install,
      dispose,
      onUpdated,
      cssForUrl,
      isInstalled: () => installed,
      stats: () => Object.freeze({ inserted, rejected, truncated })
    });
  }

  return Object.freeze({ createAdapter });
});
