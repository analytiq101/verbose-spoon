/*
 * GhostLeaf Original Filter Runtime — 0.7.0
 * Composes offline storage, the request engine, YouTube safety guard and cosmetic adapter.
 * This is an integration bootstrap for a bundled WebExtension, not Android native code.
 */
(function (root, factory) {
  'use strict';
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  if (root) root.GhostLeafFilterRuntime = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  const VERSION = '0.7.0';

  function createRuntime(browserApi, modules, defaultLists, options) {
    if (!browserApi || !browserApi.storage || !browserApi.storage.local) throw new TypeError('browser.storage.local is required');
    if (!modules || !modules.engine || !modules.storage || !modules.webRequest || !modules.youtube) {
      throw new TypeError('Core GhostLeaf filtering modules are required');
    }

    const storage = modules.storage.createStorageAdapter(browserApi.storage.local, modules.engine, options && options.storage);
    let requestAdapter = null;
    let cosmeticAdapter = null;
    let youtubePolicy = null;
    let started = false;

    async function start() {
      if (started) return snapshot();
      await storage.load(defaultLists || []);
      const definitions = storage.getDefinitions();
      youtubePolicy = modules.youtube.createPolicy({ enabled: !(options && options.youtubeProtection === false) });
      const sharedManager = storage.getManagerFacade();
      requestAdapter = modules.webRequest.createAdapter(browserApi, modules.engine, [], {
        requestGuard: youtubePolicy.evaluate,
        manager: sharedManager
      });
      try {
        requestAdapter.install();
      } catch (error) {
        requestAdapter = null;
        youtubePolicy = null;
        throw error;
      }
      // Cosmetic filtering is an optional adapter capability. A GeckoView build
      // without tabs.insertCSS must not disable network request filtering.
      if (modules.cosmetic && browserApi.tabs && typeof browserApi.tabs.insertCSS === 'function' && browserApi.tabs.onUpdated) {
        try {
          cosmeticAdapter = modules.cosmetic.createAdapter(browserApi, modules.engine, [], {
            ...(options && options.cosmetic || {}), manager: sharedManager
          });
          cosmeticAdapter.install();
        } catch (_) {
          try { if (cosmeticAdapter) cosmeticAdapter.dispose(); } catch (_) {}
          cosmeticAdapter = null;
        }
      }
      started = true;
      return snapshot();
    }

    function stop() {
      if (!started) return false;
      if (cosmeticAdapter) cosmeticAdapter.dispose();
      if (requestAdapter) requestAdapter.dispose();
      started = false;
      return true;
    }

    function snapshot() {
      return Object.freeze({
        version: VERSION,
        started,
        storage: storage.snapshot(),
        request: requestAdapter ? requestAdapter.stats() : null,
        cosmetic: cosmeticAdapter ? cosmeticAdapter.stats() : null,
        youtube: youtubePolicy ? youtubePolicy.stats() : null
      });
    }

    return Object.freeze({
      start,
      stop,
      snapshot,
      storage,
      get isStarted() { return started; }
    });
  }

  return Object.freeze({ VERSION, createRuntime });
});
