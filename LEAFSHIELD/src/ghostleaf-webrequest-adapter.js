/*
 * GhostLeaf WebRequest Adapter — 0.7.0
 * Connects the independent rule manager to a WebExtensions webRequest API.
 * It deliberately does not replace GhostLeaf's separate local-network policy.
 */
(function (root, factory) {
  'use strict';
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  if (root) root.GhostLeafWebRequestAdapter = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  function createAdapter(webExtensionApi, engineApi, listDefinitions, options) {
    if (!webExtensionApi || !webExtensionApi.webRequest || !webExtensionApi.webRequest.onBeforeRequest) {
      throw new TypeError('webRequest.onBeforeRequest is unavailable');
    }
    if (!engineApi || typeof engineApi.createRuleManager !== 'function') {
      throw new TypeError('GhostLeaf filter engine is unavailable');
    }
    if (!Array.isArray(listDefinitions)) throw new TypeError('Rule lists must be an array');

    const manager = options && options.manager ? options.manager : engineApi.createRuleManager();
    if (!manager || typeof manager.decide !== 'function') throw new TypeError('A compatible shared rule manager is required');
    const seen = new Set();
    for (const list of listDefinitions) {
      if (!list || typeof list.id !== 'string' || typeof list.source !== 'string') {
        throw new TypeError('Each rule list needs string id and source fields');
      }
      if (seen.has(list.id)) throw new TypeError(`Duplicate rule list: ${list.id}`);
      seen.add(list.id);
      manager.replaceList(list.id, list.source, {
        name: typeof list.name === 'string' ? list.name : list.id,
        enabled: typeof list.enabled === 'boolean' ? list.enabled : true
      });
    }

    let installed = false;
    let guarded = 0;
    const requestGuard = options && typeof options.requestGuard === 'function' ? options.requestGuard : null;
    const listener = function (details) {
      try {
        if (!details || typeof details.url !== 'string') return {};
        const requestType = String(details.type || 'other').toLowerCase();
        const method = String(details.method || 'GET').toUpperCase();
        // Never let ad rules cancel navigations, frames, media, WebSockets, objects,
        // pings, CSP reports, or state-changing/non-GET requests.
        const protectedTypes = new Set(['main_frame', 'sub_frame', 'media', 'object', 'object_subrequest', 'websocket', 'ping', 'csp_report']);
        if (method !== 'GET' || protectedTypes.has(requestType)) return {};
        if (requestGuard) {
          const guardedDecision = requestGuard(details);
          if (guardedDecision && guardedDecision.action === 'allow') {
            guarded++;
            return {};
          }
        }
        const decision = manager.decide(details.url, requestType, { thirdParty: details.thirdParty });
        return decision.action === 'block' ? { cancel: true } : {};
      } catch (_) {
        // A filtering error must not crash the browser's request pipeline.
        return {};
      }
    };

    function install() {
      if (installed) return false;
      webExtensionApi.webRequest.onBeforeRequest.addListener(
        listener,
        { urls: ['<all_urls>'] },
        ['blocking']
      );
      installed = true;
      return true;
    }

    function dispose() {
      if (!installed) return false;
      if (typeof webExtensionApi.webRequest.onBeforeRequest.removeListener !== 'function') {
        throw new Error('webRequest.removeListener is unavailable');
      }
      webExtensionApi.webRequest.onBeforeRequest.removeListener(listener);
      installed = false;
      return true;
    }

    return Object.freeze({
      manager,
      install,
      dispose,
      isInstalled: () => installed,
      stats: () => Object.freeze({ guarded }),
      handleRequest: listener
    });
  }

  return Object.freeze({ createAdapter });
});
