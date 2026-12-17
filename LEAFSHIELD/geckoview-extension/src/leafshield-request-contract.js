/*
 * LeafShield Normalized Request Contract — 1.1.0
 * Browser-independent input normalization. No browser globals or network access.
 * Unknown host context stays unknown; this module never guesses registrable domains.
 */
(function (root, factory) {
  'use strict';
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  if (root) root.LeafShieldRequestContract = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  const REQUEST_SCHEMES = new Set(['http:', 'https:', 'ws:', 'wss:']);
  const INITIATOR_SCHEMES = new Set(['http:', 'https:']);

  function parseUrl(value, schemes) {
    if (typeof value !== 'string' || value.length === 0 || value.length > 16384) return null;
    try {
      const parsed = new URL(value);
      if (!schemes.has(parsed.protocol) || !parsed.hostname || parsed.username || parsed.password) return null;
      return parsed.href;
    } catch (_) {
      return null;
    }
  }

  function normalize(raw) {
    if (!raw || typeof raw !== 'object' || Array.isArray(raw)) {
      return Object.freeze({ valid: false, reason: 'invalid-request-details' });
    }

    const url = parseUrl(raw.url, REQUEST_SCHEMES);
    if (!url) return Object.freeze({ valid: false, reason: 'invalid-or-unsupported-request-url' });

    let method = null;
    if (typeof raw.method === 'string' && raw.method.length > 0 && raw.method.length <= 32 &&
        /^[!#$%&'*+.^_`|~0-9A-Za-z-]+$/.test(raw.method)) {
      method = raw.method.toUpperCase();
    }

    let resourceType = null;
    const rawType = typeof raw.type === 'string' ? raw.type :
      (typeof raw.resourceType === 'string' ? raw.resourceType : null);
    if (rawType !== null && rawType.length > 0 && rawType.length <= 64 &&
        /^[a-zA-Z0-9_-]+$/.test(rawType)) {
      resourceType = rawType.toLowerCase();
    }

    // Firefox WebRequest exposes originUrl; Chromium-style hosts may expose initiator.
    // Keep both signals distinct instead of silently treating them as interchangeable.
    const initiatorUrl = parseUrl(raw.initiator, INITIATOR_SCHEMES);
    const originUrl = parseUrl(raw.originUrl, INITIATOR_SCHEMES);
    const documentUrl = parseUrl(raw.documentUrl, INITIATOR_SCHEMES);
    const thirdParty = typeof raw.thirdParty === 'boolean' ? raw.thirdParty : null;

    return Object.freeze({
      valid: true,
      url,
      method,
      resourceType,
      initiatorUrl,
      originUrl,
      documentUrl,
      thirdParty,
      contextStatus: thirdParty === true ? 'known-third-party' :
        (thirdParty === false ? 'known-first-party' : 'unknown')
    });
  }

  return Object.freeze({ VERSION: '1.1.0', normalize });
});
