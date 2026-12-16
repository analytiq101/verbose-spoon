/*
 * GhostLeaf Offline Rule-List Storage — 0.7.0
 * Transactional wrapper for browser.storage.local; no network or cloud APIs.
 */
(function (root, factory) {
  'use strict';
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  if (root) root.GhostLeafListStorage = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  const VERSION = '0.7.0';
  const DEFAULT_KEY = 'ghostleaf.originalFilterLists.v1';

  function invalid(message) {
    const error = new Error(message);
    error.name = 'GhostLeafStorageError';
    throw error;
  }

  function validateDefinition(item) {
    if (!item || typeof item !== 'object' || Array.isArray(item)) invalid('Rule-list entry must be an object');
    if (typeof item.id !== 'string' || !/^[a-z0-9][a-z0-9._-]{0,63}$/.test(item.id)) invalid('Invalid rule-list id');
    if (typeof item.source !== 'string') invalid(`Rule-list ${item.id} source must be text`);
    if (typeof item.enabled !== 'boolean') invalid(`Rule-list ${item.id} enabled must be boolean`);
    if (typeof item.name !== 'string' || !item.name.trim() || item.name.length > 100) invalid(`Invalid rule-list name: ${item.id}`);
    return Object.freeze({ id: item.id, name: item.name, enabled: item.enabled, source: item.source });
  }

  function createStorageAdapter(storageArea, engineApi, options) {
    if (!storageArea || typeof storageArea.get !== 'function' || typeof storageArea.set !== 'function') {
      throw new TypeError('A browser.storage.local-compatible area is required');
    }
    if (!engineApi || typeof engineApi.createRuleManager !== 'function') throw new TypeError('GhostLeaf engine API is required');

    const key = options && options.key || DEFAULT_KEY;
    const maxLists = options && options.maxLists || 64;
    const maxTotalSourceChars = options && options.maxTotalSourceChars || 8 * 1024 * 1024;
    const maxRules = options && options.maxRules || 100000;
    let definitions = new Map();
    let manager = engineApi.createRuleManager({ maxLists, maxRules });
    let loaded = false;
    let revision = 0;

    function build(candidate) {
      if (candidate.size > maxLists) invalid(`List count exceeds ${maxLists}`);
      let chars = 0;
      const nextManager = engineApi.createRuleManager({ maxLists, maxRules });
      for (const item of candidate.values()) {
        chars += item.source.length;
        if (chars > maxTotalSourceChars) invalid('Combined rule-list source limit exceeded');
        nextManager.replaceList(item.id, item.source, { name: item.name, enabled: item.enabled });
      }
      return nextManager;
    }

    async function persist(candidate) {
      const payload = {
        schemaVersion: 1,
        engineVersion: engineApi.VERSION,
        lists: Array.from(candidate.values(), (item) => ({ ...item }))
      };
      await storageArea.set({ [key]: payload });
    }

    async function load(defaultLists) {
      const stored = await storageArea.get(key);
      const payload = stored && stored[key];
      const candidate = new Map();
      if (payload !== undefined) {
        if (!payload || typeof payload !== 'object' || payload.schemaVersion !== 1 || !Array.isArray(payload.lists)) {
          invalid('Stored rule-list data has an unsupported or malformed schema');
        }
        for (const raw of payload.lists) {
          const item = validateDefinition(raw);
          if (candidate.has(item.id)) invalid(`Duplicate stored rule-list id: ${item.id}`);
          candidate.set(item.id, item);
        }
      } else if (Array.isArray(defaultLists)) {
        for (const raw of defaultLists) {
          const item = validateDefinition(raw);
          if (candidate.has(item.id)) invalid(`Duplicate default rule-list id: ${item.id}`);
          candidate.set(item.id, item);
        }
      }
      const nextManager = build(candidate);
      if (payload === undefined && candidate.size) await persist(candidate);
      definitions = candidate;
      manager = nextManager;
      loaded = true;
      revision++;
      return snapshot();
    }

    async function commit(candidate) {
      if (!loaded) invalid('Rule-list storage must be loaded before mutation');
      const nextManager = build(candidate);
      // Persist first. If storage rejects, the in-memory active manager remains unchanged.
      await persist(candidate);
      definitions = candidate;
      manager = nextManager;
      revision++;
      return snapshot();
    }

    async function replaceList(raw) {
      const item = validateDefinition(raw);
      const candidate = new Map(definitions);
      candidate.set(item.id, item);
      return commit(candidate);
    }

    async function setListEnabled(id, enabled) {
      if (!definitions.has(id)) invalid(`Unknown rule-list id: ${id}`);
      if (typeof enabled !== 'boolean') invalid('enabled must be boolean');
      const current = definitions.get(id);
      const candidate = new Map(definitions);
      candidate.set(id, Object.freeze({ ...current, enabled }));
      return commit(candidate);
    }

    async function removeList(id) {
      if (!definitions.has(id)) return snapshot();
      const candidate = new Map(definitions);
      candidate.delete(id);
      return commit(candidate);
    }

    function snapshot() {
      return Object.freeze({
        version: VERSION,
        loaded,
        revision,
        listCount: definitions.size,
        lists: Object.freeze(Array.from(definitions.values(), (item) => Object.freeze({
          id: item.id, name: item.name, enabled: item.enabled, sourceChars: item.source.length
        }))),
        engine: manager.snapshot()
      });
    }

    return Object.freeze({
      load,
      replaceList,
      setListEnabled,
      removeList,
      getManager: () => manager,
      getManagerFacade: () => Object.freeze({
        decide: (url, type, context) => manager.decide(url, type, context),
        cosmeticSelectors: (url) => manager.cosmeticSelectors(url),
        snapshot: () => manager.snapshot()
      }),
      getDefinitions: () => Object.freeze(Array.from(definitions.values(), (item) => Object.freeze({ ...item }))),
      snapshot
    });
  }

  return Object.freeze({ VERSION, DEFAULT_KEY, createStorageAdapter });
});
