/*
 * LeafShield Host Runtime — diagnostics revision.
 * Composes storage, request interception, YouTube compatibility and optional cosmetics.
 * This is a WebExtensions bootstrap, not the browser-independent filtering core.
 */
(function (root, factory) {
  'use strict';
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  if (root) root.GhostLeafFilterRuntime = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  const VERSION = '0.8.0';

  function createRuntime(browserApi, modules, defaultLists, options) {
    if (!browserApi || !browserApi.storage || !browserApi.storage.local) throw new TypeError('browser.storage.local is required');
    if (!modules || !modules.engine || !modules.storage || !modules.webRequest || !modules.youtube || !modules.requestContract) {
      throw new TypeError('Core GhostLeaf filtering modules are required');
    }

    const storage = modules.storage.createStorageAdapter(browserApi.storage.local, modules.engine, options && options.storage);
    let requestAdapter = null;
    let cosmeticAdapter = null;
    let youtubePolicy = null;
    let started = false;
    let storageLoaded = false;
    let cosmeticStatus = 'not-started';
    let cosmeticFailureCategory = null;

    async function start() {
      if (started) return snapshot();
      await storage.load(defaultLists || []);
      storageLoaded = true;
      youtubePolicy = modules.youtube.createPolicy({ enabled: !(options && options.youtubeProtection === false) });
      const sharedManager = storage.getManagerFacade();
      requestAdapter = modules.webRequest.createAdapter(browserApi, modules.engine, [], {
        requestGuard: youtubePolicy.evaluate,
        thirdPartyResolver: options && options.thirdPartyResolver,
        manager: sharedManager,
        requestContract: modules.requestContract
      });
      try {
        requestAdapter.install();
      } catch (error) {
        requestAdapter = null;
        youtubePolicy = null;
        throw error;
      }

      // Cosmetic filtering is optional and must not disable network filtering.
      if (modules.cosmetic && browserApi.tabs && typeof browserApi.tabs.insertCSS === 'function' && browserApi.tabs.onUpdated) {
        try {
          cosmeticAdapter = modules.cosmetic.createAdapter(browserApi, modules.engine, [], {
            ...(options && options.cosmetic || {}), manager: sharedManager
          });
          cosmeticAdapter.install();
          cosmeticStatus = 'active';
          cosmeticFailureCategory = null;
        } catch (_) {
          try { if (cosmeticAdapter) cosmeticAdapter.dispose(); } catch (_) {}
          cosmeticAdapter = null;
          cosmeticStatus = 'failed';
          cosmeticFailureCategory = 'cosmetic-install-error';
        }
      } else {
        cosmeticStatus = 'unavailable';
      }
      started = true;
      return snapshot();
    }

    function stop() {
      if (!started) return false;
      if (cosmeticAdapter) cosmeticAdapter.dispose();
      if (requestAdapter) requestAdapter.dispose();
      started = false;
      if (cosmeticStatus === 'active') cosmeticStatus = 'stopped';
      return true;
    }

    function snapshot() {
      const requestStats = requestAdapter ? requestAdapter.stats() : null;
      return Object.freeze({
        version: VERSION,
        started,
        storageLoaded,
        requestListenerInstalled: !!(requestStats && requestStats.listenerInstalled),
        requestCallbackObserved: !!(requestStats && requestStats.callbackObserved),
        // Listener registration/callback observation alone cannot prove live network interception.
        interceptionVerified: false,
        interceptionVerification: 'host-runtime-probe-required',
        storage: storage.snapshot(),
        request: requestStats,
        cosmetic: cosmeticAdapter ? cosmeticAdapter.stats() : null,
        cosmeticStatus,
        cosmeticFailureCategory,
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
