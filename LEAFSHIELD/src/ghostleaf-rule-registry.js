/*
 * GhostLeaf Rule Registry Validator — 0.7.0
 * Enforces provenance records and positive/negative tests for original filter rules.
 */
(function (root, factory) {
  'use strict';
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  if (root) root.GhostLeafRuleRegistry = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  function invalid(message) {
    const error = new Error(message);
    error.name = 'GhostLeafRegistryError';
    throw error;
  }

  function isIsoDate(value) {
    if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
    const date = new Date(`${value}T00:00:00Z`);
    return Number.isFinite(date.getTime()) && date.toISOString().slice(0, 10) === value;
  }

  function validHttpsUrl(value) {
    try { return new URL(value).protocol === 'https:'; }
    catch (_) { return false; }
  }

  function validateRegistry(registry, engineApi) {
    if (!engineApi || typeof engineApi.parseRules !== 'function' || typeof engineApi.createEngine !== 'function') invalid('GhostLeaf engine API is required');
    if (!registry || typeof registry !== 'object' || Array.isArray(registry)) invalid('Registry must be an object');
    if (registry.schemaVersion !== 1) invalid('schemaVersion must be 1');
    if (typeof registry.listId !== 'string' || !/^[a-z0-9][a-z0-9._-]{0,63}$/.test(registry.listId)) invalid('Invalid listId');
    if (typeof registry.name !== 'string' || !registry.name.trim() || registry.name.length > 100) invalid('Invalid list name');
    if (!Array.isArray(registry.rules) || registry.rules.length === 0) invalid('Registry must contain at least one rule');

    const ids = new Set();
    const lines = [];
    const parsedKinds = [];
    for (const item of registry.rules) {
      if (!item || typeof item !== 'object' || Array.isArray(item)) invalid('Each rule record must be an object');
      if (typeof item.id !== 'string' || !/^[A-Z0-9][A-Z0-9._-]{2,63}$/.test(item.id)) invalid('Invalid rule id');
      if (ids.has(item.id)) invalid(`Duplicate rule id: ${item.id}`);
      ids.add(item.id);
      if (typeof item.rule !== 'string' || !item.rule.trim() || item.rule.includes('\n')) invalid(`Rule ${item.id} must contain exactly one directive line`);
      if (typeof item.category !== 'string' || !['ads', 'privacy', 'annoyances', 'youtube', 'exception'].includes(item.category)) invalid(`Invalid category for ${item.id}`);
      if (typeof item.reason !== 'string' || item.reason.trim().length < 12 || item.reason.length > 500) invalid(`Rule ${item.id} needs a concise reason`);
      if (!['independent-observation', 'manual-authorship'].includes(item.provenanceType)) invalid(`Rule ${item.id} has invalid provenanceType`);
      if (!isIsoDate(item.observedAt)) invalid(`Rule ${item.id} needs an ISO observedAt date`);
      if (!validHttpsUrl(item.observedOn)) invalid(`Rule ${item.id} needs an HTTPS observedOn URL`);
      if (typeof item.evidence !== 'string' || item.evidence.trim().length < 8 || item.evidence.length > 1000) invalid(`Rule ${item.id} needs evidence notes`);

      const parsed = engineApi.parseRules(item.rule);
      if (parsed.length !== 1) invalid(`Rule ${item.id} must parse to exactly one rule`);
      const kind = parsed[0].kind;
      parsedKinds.push(kind);
      lines.push(item.rule);

      if (kind.endsWith('_ELEMENT')) {
        if (!Array.isArray(item.cosmeticTests) || item.cosmeticTests.length < 2 || !item.cosmeticTests.some((t) => t && t.expectRuleMatch === true) || !item.cosmeticTests.some((t) => t && t.expectRuleMatch === false)) invalid(`Cosmetic rule ${item.id} needs matching and non-matching cosmeticTests`);
      } else {
        if (!Array.isArray(item.networkTests) || item.networkTests.length < 2 || !item.networkTests.some((t) => t && t.expectRuleMatch === true) || !item.networkTests.some((t) => t && t.expectRuleMatch === false)) invalid(`Network rule ${item.id} needs matching and non-matching networkTests`);
      }
    }

    const engine = engineApi.createEngine(lines.join('\n'));
    let networkTests = 0;
    let cosmeticTests = 0;
    for (let i = 0; i < registry.rules.length; i++) {
      const item = registry.rules[i];
      const kind = parsedKinds[i];
      if (kind.endsWith('_ELEMENT')) {
        for (const check of item.cosmeticTests) {
          if (!check || typeof check.pageUrl !== 'string' || typeof check.expectRuleMatch !== 'boolean' || !Array.isArray(check.mustInclude) || !Array.isArray(check.mustExclude)) invalid(`Malformed cosmetic test in ${item.id}`);
          const actual = engine.cosmeticSelectors(check.pageUrl);
          for (const selector of check.mustInclude) if (!actual.includes(selector)) invalid(`Cosmetic test failed for ${item.id}: expected selector ${selector}`);
          for (const selector of check.mustExclude) if (actual.includes(selector)) invalid(`Cosmetic test failed for ${item.id}: unexpected selector ${selector}`);
          const ruleSelector = engineApi.parseRules(item.rule)[0].selector;
          if (check.expectRuleMatch && kind === 'HIDE_ELEMENT' && !actual.includes(ruleSelector)) invalid(`Cosmetic rule ${item.id} was not applied in its positive test`);
          if (!check.expectRuleMatch && kind === 'HIDE_ELEMENT' && actual.includes(ruleSelector)) invalid(`Cosmetic rule ${item.id} unexpectedly matched its negative test`);
          if (check.expectRuleMatch && kind === 'ALLOW_ELEMENT' && actual.includes(ruleSelector)) invalid(`Cosmetic exception ${item.id} failed to suppress its selector`);
          if (!check.expectRuleMatch && kind === 'ALLOW_ELEMENT' && !actual.includes(ruleSelector)) invalid(`Cosmetic exception ${item.id} unexpectedly suppressed its selector`);
          cosmeticTests++;
        }
      } else {
        for (const check of item.networkTests) {
          if (!check || typeof check.url !== 'string' || !['block', 'allow'].includes(check.expectedAction) || typeof check.expectRuleMatch !== 'boolean') invalid(`Malformed network test in ${item.id}`);
          const context = typeof check.thirdParty === 'boolean' ? { thirdParty: check.thirdParty } : undefined;
          const result = engine.decide(check.url, check.type || 'other', context);
          if (result.action !== check.expectedAction) invalid(`Network test failed for ${item.id}: ${check.url} expected ${check.expectedAction}, got ${result.action}`);
          const expectedLine = i + 1;
          if (check.expectRuleMatch && result.ruleLine !== expectedLine) invalid(`Network test did not exercise rule ${item.id}`);
          if (!check.expectRuleMatch && result.ruleLine === expectedLine) invalid(`Network negative test unexpectedly exercised rule ${item.id}`);
          networkTests++;
        }
      }
    }

    return Object.freeze({
      listId: registry.listId,
      name: registry.name,
      ruleCount: registry.rules.length,
      networkTests,
      cosmeticTests,
      compiledSource: lines.join('\n'),
      engineStats: engine.stats
    });
  }

  return Object.freeze({ validateRegistry });
});
