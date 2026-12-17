/*
 * LeafShield Rule Repository — browser-independent persistence boundary.
 * The persistence provider supplies async read() and write(payload) methods.
 * This module contains no browser APIs, DOM, network access, or UI dependencies.
 */
(function (root, factory) {
  'use strict';
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  if (root) root.LeafShieldRuleRepository = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  const VERSION = '0.2.0';
  const LIMITS = Object.freeze({
    maxLists: Object.freeze({ fallback: 64, ceiling: 1024 }),
    maxTotalSourceChars: Object.freeze({ fallback: 8 * 1024 * 1024, ceiling: 32 * 1024 * 1024 }),
    maxRules: Object.freeze({ fallback: 100000, ceiling: 1000000 })
  });

  function configuredLimit(options, key) {
    const policy = LIMITS[key];
    const value = options && options[key] !== undefined ? options[key] : policy.fallback;
    if (!Number.isSafeInteger(value) || value < 1 || value > policy.ceiling) {
      const error = new Error(`${key} must be a positive safe integer no greater than ${policy.ceiling}`);
      error.name = 'LeafShieldRepositoryError';
      throw error;
    }
    return value;
  }

  function invalid(message) {
    const error = new Error(message);
    error.name = 'LeafShieldRepositoryError';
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

  function createRuleRepository(persistence, engineApi, options) {
    if (!persistence || typeof persistence.read !== 'function' || typeof persistence.write !== 'function') {
      throw new TypeError('Persistence provider must implement async read() and write(payload)');
    }
    if (!engineApi || typeof engineApi.createRuleManager !== 'function') throw new TypeError('LeafShield engine API is required');

    const maxLists = configuredLimit(options, 'maxLists');
    const maxTotalSourceChars = configuredLimit(options, 'maxTotalSourceChars');
    const maxRules = configuredLimit(options, 'maxRules');
    let definitions = new Map();
    let manager = engineApi.createRuleManager({ maxLists, maxRules });
    let loaded = false;
    let revision = 0;
    // Serialize the full read/modify/persist/activate cycle. Without this queue,
    // overlapping mutations can each build from the same old Map and lose updates.
    let operationTail = Promise.resolve();

    function serialize(operation) {
      const result = operationTail.then(operation, operation);
      operationTail = result.then(() => undefined, () => undefined);
      return result;
    }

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

    function payloadFor(candidate) {
      return {
        schemaVersion: 1,
        engineVersion: engineApi.VERSION,
        lists: Array.from(candidate.values(), (item) => ({ ...item }))
      };
    }

    function load(defaultLists) {
      return serialize(async () => {
      const payload = await persistence.read();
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
      if (payload === undefined && candidate.size) await persistence.write(payloadFor(candidate));
      definitions = candidate;
      manager = nextManager;
      loaded = true;
      revision++;
      return snapshot();
      });
    }

    async function commit(candidate) {
      if (!loaded) invalid('Rule repository must be loaded before mutation');
      const nextManager = build(candidate);
      // Persist first. A failed write leaves active definitions and engine untouched.
      await persistence.write(payloadFor(candidate));
      definitions = candidate;
      manager = nextManager;
      revision++;
      return snapshot();
    }

    function replaceList(raw) {
      return serialize(async () => {
        const item = validateDefinition(raw);
        const candidate = new Map(definitions);
        candidate.set(item.id, item);
        return commit(candidate);
      });
    }

    function setListEnabled(id, enabled) {
      return serialize(async () => {
        if (!definitions.has(id)) invalid(`Unknown rule-list id: ${id}`);
        if (typeof enabled !== 'boolean') invalid('enabled must be boolean');
        const current = definitions.get(id);
        const candidate = new Map(definitions);
        candidate.set(id, Object.freeze({ ...current, enabled }));
        return commit(candidate);
      });
    }

    function removeList(id) {
      return serialize(async () => {
        if (!definitions.has(id)) return snapshot();
        const candidate = new Map(definitions);
        candidate.delete(id);
        return commit(candidate);
      });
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

  return Object.freeze({ VERSION, createRuleRepository });
});
