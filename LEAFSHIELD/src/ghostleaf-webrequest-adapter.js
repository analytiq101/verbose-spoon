/*
 * LeafShield WebRequest Host Adapter — diagnostics revision.
 * Browser-specific bridge; the rule engine remains browser-independent.
 * Fail-open behavior is intentional and is measured rather than hidden.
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
    let callbackObserved = false;
    let totalRequests = 0;
    let evaluated = 0;
    let blocked = 0;
    let allowed = 0;
    let skipped = 0;
    let errors = 0;
    let guarded = 0;
    let lastErrorCategory = null;
    let lastSkipCategory = null;
    const requestGuard = options && typeof options.requestGuard === 'function' ? options.requestGuard : null;
    const thirdPartyResolver = options && typeof options.thirdPartyResolver === 'function' ? options.thirdPartyResolver : null;
    let unknownThirdPartyContext = 0;
    const observedRequestFields = Object.create(null);
    const requestFieldNames = [
      'url', 'method', 'type', 'initiator', 'documentUrl', 'originUrl',
      'frameId', 'parentFrameId', 'frameType', 'frameAncestors',
      'documentId', 'parentDocumentId', 'tabId', 'requestId',
      'cookieStoreId', 'incognito', 'thirdParty'
    ];
    function observeRequestFields(details) {
      if (!details || typeof details !== 'object') return;
      for (const name of requestFieldNames) {
        if (Object.prototype.hasOwnProperty.call(details, name)) {
          observedRequestFields[name] = (observedRequestFields[name] || 0) + 1;
        }
      }
    }

    const listener = function (details) {
      callbackObserved = true;
      totalRequests++;
      observeRequestFields(details);
      try {
        if (!details || typeof details.url !== 'string' || !details.url) {
          skipped++;
          lastSkipCategory = 'invalid-request-details';
          return {};
        }

        const requestContract = options && options.requestContract;
        const normalized = requestContract && typeof requestContract.normalize === 'function'
          ? requestContract.normalize(details)
          : null;
        if (requestContract && (!normalized || !normalized.valid)) {
          skipped++;
          lastSkipCategory = normalized && normalized.reason ? normalized.reason : 'invalid-normalized-request';
          return {};
        }

        const requestType = normalized
          ? normalized.resourceType
          : (typeof details.type === 'string' ? details.type.toLowerCase() : null);
        const method = normalized ? normalized.method
          : (typeof details.method === 'string' ? details.method.toUpperCase() : null);
        if (!method || !requestType) {
          skipped++;
          lastSkipCategory = !method ? 'unknown-request-method' : 'unknown-resource-type';
          return {};
        }

        // Preserve navigations, frames, media, WebSockets, objects, pings,
        // CSP reports and state-changing/non-GET requests.
        const protectedTypes = new Set(['main_frame', 'sub_frame', 'media', 'object', 'object_subrequest', 'websocket', 'ping', 'csp_report']);
        if (method !== 'GET' || protectedTypes.has(requestType)) {
          skipped++;
          lastSkipCategory = method !== 'GET' ? 'non-get-method' : 'protected-request-type';
          return {};
        }

        if (requestGuard) {
          let guardedDecision;
          try {
            guardedDecision = requestGuard(details);
          } catch (_) {
            errors++;
            lastErrorCategory = 'request-guard-error';
            return {};
          }
          if (guardedDecision && guardedDecision.action === 'allow') {
            guarded++;
            allowed++;
            return {};
          }
        }

        let thirdParty;
        try {
          if (thirdPartyResolver) thirdParty = thirdPartyResolver(details);
          if (typeof thirdParty !== 'boolean' && normalized) thirdParty = normalized.thirdParty;
          if (typeof thirdParty !== 'boolean' && typeof details.thirdParty === 'boolean') thirdParty = details.thirdParty;
          if (typeof thirdParty !== 'boolean') {
            thirdParty = undefined;
            unknownThirdPartyContext++;
          }
        } catch (_) {
          errors++;
          lastErrorCategory = 'third-party-context-error';
          return {};
        }

        let decision;
        try {
          evaluated++;
          decision = manager.decide(normalized ? normalized.url : details.url, requestType, { thirdParty });
        } catch (_) {
          errors++;
          lastErrorCategory = 'rule-evaluation-error';
          return {};
        }

        if (decision && decision.action === 'block') {
          blocked++;
          return { cancel: true };
        }
        allowed++;
        return {};
      } catch (_) {
        errors++;
        lastErrorCategory = 'adapter-error';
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

    function stats() {
      return Object.freeze({
        listenerInstalled: installed,
        callbackObserved,
        totalRequests,
        evaluated,
        blocked,
        allowed,
        skipped,
        errors,
        guarded,
        unknownThirdPartyContext,
        observedRequestFields: Object.freeze({ ...observedRequestFields }),
        lastErrorCategory,
        lastSkipCategory,
        // A host-level live-network probe is required for this stronger claim.
        interceptionVerified: false
      });
    }

    return Object.freeze({
      manager,
      install,
      dispose,
      isInstalled: () => installed,
      stats,
      handleRequest: listener
    });
  }

  return Object.freeze({ createAdapter });
});
