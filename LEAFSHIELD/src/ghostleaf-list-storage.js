/*
 * Legacy WebExtensions storage bridge for LeafShield's portable rule repository.
 * Browser storage details are isolated here; repository logic lives in
 * leafshield-rule-repository.js and accepts only read()/write() persistence methods.
 */
(function (root, factory) {
  'use strict';
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  if (root) root.GhostLeafListStorage = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  const VERSION = '0.8.0';
  const DEFAULT_KEY = 'ghostleaf.originalFilterLists.v1';

  function createStorageAdapter(storageArea, engineApi, options) {
    if (!storageArea || typeof storageArea.get !== 'function' || typeof storageArea.set !== 'function') {
      throw new TypeError('A browser.storage.local-compatible area is required');
    }
    const repositoryApi = (options && options.repositoryApi) ||
      (typeof globalThis !== 'undefined' ? globalThis.LeafShieldRuleRepository : null);
    if (!repositoryApi || typeof repositoryApi.createRuleRepository !== 'function') {
      throw new TypeError('LeafShield rule repository module is required');
    }
    const key = options && options.key || DEFAULT_KEY;
    const repository = repositoryApi.createRuleRepository({
      async read() {
        const stored = await storageArea.get(key);
        return stored && stored[key];
      },
      async write(payload) {
        await storageArea.set({ [key]: payload });
      }
    }, engineApi, options);
    return repository;
  }

  return Object.freeze({ VERSION, DEFAULT_KEY, createStorageAdapter });
});
