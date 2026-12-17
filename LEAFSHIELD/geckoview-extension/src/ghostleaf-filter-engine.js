/*
 * LeafShield Original Filter Engine — 0.8.0
 * Independently authored, dependency-free parser, indexed matcher and list manager.
 * No third-party filter syntax, filter lists, network calls, eval, or dynamic code.
 * Copyright (c) 2026 GhostLeaf contributors. All rights reserved unless a separate
 * project licence is supplied by the project owner.
 */
(function (root, factory) {
  'use strict';
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  if (root) root.GhostLeafFilterEngine = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  const VERSION = '0.8.0';
  const RESOURCE_TYPES = new Set([
    'main_frame', 'sub_frame', 'stylesheet', 'script', 'image', 'imageset', 'object',
    'object_subrequest', 'xmlhttprequest', 'websocket', 'ping', 'beacon', 'csp_report',
    'media', 'font', 'web_manifest', 'xml_dtd', 'xslt', 'xbl', 'json', 'speculative', 'other'
  ]);
  const RULE_KINDS = new Set([
    'BLOCK_DOMAIN', 'ALLOW_DOMAIN', 'BLOCK_REQUEST', 'ALLOW_REQUEST',
    'HIDE_ELEMENT', 'ALLOW_ELEMENT'
  ]);
  const DEFAULT_LIMITS = Object.freeze({ maxSourceChars: 4 * 1024 * 1024, maxRules: 100000, maxLists: 64 });
  const MAX_LIMITS = Object.freeze({ maxSourceChars: 32 * 1024 * 1024, maxRules: 1000000, maxLists: 1024 });

  function configuredLimit(options, key) {
    const value = options && options[key] !== undefined ? options[key] : DEFAULT_LIMITS[key];
    if (!Number.isSafeInteger(value) || value < 1 || value > MAX_LIMITS[key]) {
      fail(`${key} must be a positive safe integer no greater than ${MAX_LIMITS[key]}`);
    }
    return value;
  }

  function fail(message, line) {
    const error = new Error(line ? `Line ${line}: ${message}` : message);
    error.name = 'GhostLeafRuleError';
    error.line = line || null;
    throw error;
  }

  function canonicalHost(value, line) {
    if (typeof value !== 'string' || !value || value.length > 253 || /[\s\/\\?#@: *\[\]]/.test(value)) fail('Invalid host', line);
    let host;
    try { host = new URL(`https://${value}`).hostname.toLowerCase().replace(/\.$/, ''); }
    catch (_) { fail(`Invalid host: ${value}`, line); }
    if (!host || host.includes(':') || host.startsWith('[') || host.endsWith('..')) fail(`Unsupported host: ${value}`, line);
    if (!/^[a-z0-9.-]+$/.test(host) || host.split('.').some((part) => !part || part.length > 63 || part.startsWith('-') || part.endsWith('-'))) {
      fail(`Invalid host: ${value}`, line);
    }
    return host;
  }

  function tokenize(source, line) {
    const tokens = [];
    let token = '';
    let quote = null;
    let escaped = false;
    let active = false;
    for (let i = 0; i < source.length; i++) {
      const ch = source[i];
      if (escaped) { token += ch; escaped = false; active = true; continue; }
      if (quote && ch === '\\') { escaped = true; continue; }
      if (quote) {
        if (ch === quote) quote = null;
        else token += ch;
        active = true;
        continue;
      }
      if (ch === '"' || ch === "'") { quote = ch; active = true; continue; }
      if (/\s/.test(ch)) {
        if (active) { tokens.push(token); token = ''; active = false; }
      } else { token += ch; active = true; }
    }
    if (escaped || quote) fail('Unterminated quoted value', line);
    if (active) tokens.push(token);
    return tokens;
  }

  function parseOptions(tokens, line) {
    const options = Object.create(null);
    for (const token of tokens) {
      const at = token.indexOf('=');
      if (at < 1) fail(`Expected key=value, got ${token}`, line);
      const key = token.slice(0, at).toLowerCase();
      const value = token.slice(at + 1);
      if (!value) fail(`Empty value for ${key}`, line);
      if (Object.prototype.hasOwnProperty.call(options, key)) fail(`Duplicate option: ${key}`, line);
      options[key] = value;
    }
    return options;
  }

  function validateSelector(selector, line) {
    if (!selector || selector.length > 512) fail('Selector must be 1–512 characters', line);
    if (/[{}<>;@\\\u0000-\u001f]/.test(selector) || /[^a-zA-Z0-9_\s.#*\[\]\"'():,>+~|^$\/-]/.test(selector)) fail('Unsafe or invalid selector characters', line);
    return selector;
  }

  function parseRules(source, limits) {
    if (typeof source !== 'string') fail('Rule source must be text');
    const maxBytes = limits && limits.maxSourceChars || DEFAULT_LIMITS.maxSourceChars;
    if (source.length > maxBytes) fail(`Rule source exceeds ${maxBytes} character limit`);
    const rules = [];
    const lines = source.replace(/^\uFEFF/, '').split(/\r?\n/);
    for (let index = 0; index < lines.length; index++) {
      const raw = lines[index].trim();
      if (!raw || raw.startsWith('#') || raw.startsWith('//')) continue;
      const tokens = tokenize(raw, index + 1);
      const kind = (tokens.shift() || '').toUpperCase();
      if (!RULE_KINDS.has(kind)) fail(`Unknown rule: ${kind || '(empty)'}`, index + 1);
      if (kind === 'BLOCK_DOMAIN' || kind === 'ALLOW_DOMAIN') {
        if (tokens.length !== 1) fail(`${kind} requires exactly one host`, index + 1);
        rules.push(Object.freeze({ kind, host: canonicalHost(tokens[0], index + 1), line: index + 1 }));
      } else {
        const opts = parseOptions(tokens, index + 1);
        const isElement = kind.endsWith('_ELEMENT');
        const allowedKeys = isElement ? new Set(['host', 'selector']) : new Set(['host', 'path-prefix', 'path-contains', 'types', 'party']);
        for (const key of Object.keys(opts)) if (!allowedKeys.has(key)) fail(`Unknown option: ${key}`, index + 1);
        if (!opts.host) fail(`${kind} requires host=`, index + 1);
        const rule = { kind, host: canonicalHost(opts.host, index + 1), line: index + 1 };
        if (isElement) {
          if (!opts.selector) fail(`${kind} requires selector=`, index + 1);
          rule.selector = validateSelector(opts.selector, index + 1);
        } else {
          if (opts['path-prefix']) {
            if (!opts['path-prefix'].startsWith('/') || opts['path-prefix'].length > 512) fail('path-prefix must start with / and be at most 512 characters', index + 1);
            rule.pathPrefix = opts['path-prefix'];
          }
          if (opts['path-contains']) {
            if (opts['path-contains'].length > 256) fail('path-contains is too long', index + 1);
            rule.pathContains = opts['path-contains'];
          }
          if (opts.types) {
            rule.types = opts.types.split(',').map((v) => v.trim().toLowerCase());
            if (!rule.types.length || rule.types.some((v) => !RESOURCE_TYPES.has(v))) fail('Unknown resource type', index + 1);
          }
          if (opts.party) {
            rule.party = opts.party.toLowerCase();
            if (rule.party !== 'first' && rule.party !== 'third') fail('party must be first or third', index + 1);
          }
          if (!rule.pathPrefix && !rule.pathContains && !rule.types && !rule.party) fail(`${kind} needs path-prefix=, path-contains= or types=`, index + 1);
        }
        rules.push(Object.freeze(rule));
      }
      if (rules.length > (limits && limits.maxRules || DEFAULT_LIMITS.maxRules)) fail('Rule count limit exceeded', index + 1);
    }
    return Object.freeze(rules);
  }

  function hostMatches(requestHost, ruleHost) {
    return requestHost === ruleHost || requestHost.endsWith(`.${ruleHost}`);
  }

  function parseRequest(rawUrl) {
    try {
      const url = new URL(rawUrl);
      if (url.protocol !== 'http:' && url.protocol !== 'https:' && url.protocol !== 'ws:' && url.protocol !== 'wss:') return null;
      return { url, host: url.hostname.toLowerCase().replace(/\.$/, ''), path: url.pathname + url.search };
    } catch (_) { return null; }
  }

  function suffixes(host) {
    const labels = host.split('.');
    const result = [];
    for (let i = 0; i < labels.length; i++) result.push(labels.slice(i).join('.'));
    return result;
  }

  function addBucket(index, host, rule) {
    let bucket = index.get(host);
    if (!bucket) { bucket = []; index.set(host, bucket); }
    bucket.push(rule);
  }

  function gather(index, host) {
    const found = [];
    for (const suffix of suffixes(host)) {
      const bucket = index.get(suffix);
      if (bucket) for (const rule of bucket) found.push(rule);
    }
    return found;
  }

  function requestRuleMatches(rule, request, requestType, context) {
    if (rule.party) {
      if (!context || typeof context.thirdParty !== 'boolean') return false;
      if (rule.party === 'third' && context.thirdParty !== true) return false;
      if (rule.party === 'first' && context.thirdParty !== false) return false;
    }
    if (rule.pathPrefix && !request.path.startsWith(rule.pathPrefix)) return false;
    if (rule.pathContains && !request.path.includes(rule.pathContains)) return false;
    if (rule.types && !rule.types.includes(String(requestType || 'other').toLowerCase())) return false;
    return true;
  }

  function compileRules(rules) {
    const domainBlocks = new Map();
    const domainAllows = new Map();
    const requestBlocks = new Map();
    const requestAllows = new Map();
    const hides = new Map();
    const elementAllows = new Map();

    for (const rule of rules) {
      if (rule.kind === 'BLOCK_DOMAIN') addBucket(domainBlocks, rule.host, rule);
      else if (rule.kind === 'ALLOW_DOMAIN') addBucket(domainAllows, rule.host, rule);
      else if (rule.kind === 'BLOCK_REQUEST') addBucket(requestBlocks, rule.host, rule);
      else if (rule.kind === 'ALLOW_REQUEST') addBucket(requestAllows, rule.host, rule);
      else if (rule.kind === 'HIDE_ELEMENT') addBucket(hides, rule.host, rule);
      else if (rule.kind === 'ALLOW_ELEMENT') addBucket(elementAllows, rule.host, rule);
    }

    function decide(rawUrl, requestType, context) {
      const request = parseRequest(rawUrl);
      if (!request) return Object.freeze({ action: 'allow', reason: 'unsupported-or-invalid-url' });
      const applicableDomainAllows = gather(domainAllows, request.host);
      if (applicableDomainAllows.length) return Object.freeze({ action: 'allow', reason: 'domain-exception', ruleLine: applicableDomainAllows[0].line });
      const matchingAllows = gather(requestAllows, request.host).filter((r) => requestRuleMatches(r, request, requestType, context));
      if (matchingAllows.length) return Object.freeze({ action: 'allow', reason: 'request-exception', ruleLine: matchingAllows[0].line });
      const matchingDomains = gather(domainBlocks, request.host);
      if (matchingDomains.length) return Object.freeze({ action: 'block', reason: 'blocked-domain', ruleLine: matchingDomains[0].line });
      const matchingBlocks = gather(requestBlocks, request.host).filter((r) => requestRuleMatches(r, request, requestType, context));
      if (matchingBlocks.length) return Object.freeze({ action: 'block', reason: 'blocked-request', ruleLine: matchingBlocks[0].line });
      return Object.freeze({ action: 'allow', reason: 'no-matching-rule' });
    }

    function cosmeticSelectors(pageUrl) {
      const page = parseRequest(pageUrl);
      if (!page) return Object.freeze([]);
      const allowed = new Set(gather(elementAllows, page.host).map((r) => r.selector));
      const selected = [];
      const seen = new Set();
      for (const rule of gather(hides, page.host)) {
        if (!allowed.has(rule.selector) && !seen.has(rule.selector)) {
          seen.add(rule.selector);
          selected.push(rule.selector);
        }
      }
      return Object.freeze(selected);
    }

    let maxHostBucket = 0;
    for (const index of [domainBlocks, domainAllows, requestBlocks, requestAllows, hides, elementAllows]) {
      for (const bucket of index.values()) maxHostBucket = Math.max(maxHostBucket, bucket.length);
    }
    const stats = Object.freeze({
      ruleCount: rules.length,
      indexedHostCount: new Set([...domainBlocks.keys(), ...domainAllows.keys(), ...requestBlocks.keys(), ...requestAllows.keys(), ...hides.keys(), ...elementAllows.keys()]).size,
      maxHostBucket
    });
    return Object.freeze({ version: VERSION, ruleCount: rules.length, stats, decide, cosmeticSelectors, getRules: () => rules });
  }

  function createEngine(source) {
    if (typeof source !== 'string') fail('Rule engine input must be rule-source text');
    return compileRules(parseRules(source));
  }

  function createRuleManager(options) {
    const limits = Object.freeze({
      maxSourceChars: configuredLimit(options, 'maxSourceChars'),
      maxRules: configuredLimit(options, 'maxRules'),
      maxLists: configuredLimit(options, 'maxLists')
    });
    let lists = new Map();
    let compiled = compileRules([]);
    let revision = 0;

    function compileCandidate(candidate) {
      if (candidate.size > limits.maxLists) fail(`List count exceeds ${limits.maxLists}`);
      let totalRules = 0;
      const merged = [];
      for (const entry of candidate.values()) {
        if (!entry.enabled) continue;
        totalRules += entry.rules.length;
        if (totalRules > limits.maxRules) fail(`Combined rule count exceeds ${limits.maxRules}`);
        merged.push(...entry.rules);
      }
      return compileRules(merged);
    }

    function replaceList(id, source, metadata) {
      if (typeof id !== 'string' || !/^[a-z0-9][a-z0-9._-]{0,63}$/.test(id)) fail('List id must be 1–64 lowercase letters, digits, dots, underscores or hyphens');
      const parsed = parseRules(source, limits);
      const next = new Map(lists);
      next.set(id, Object.freeze({ id, name: metadata && metadata.name ? String(metadata.name).slice(0, 100) : id, enabled: metadata && typeof metadata.enabled === 'boolean' ? metadata.enabled : (lists.get(id) ? lists.get(id).enabled : true), rules: parsed }));
      const nextEngine = compileCandidate(next);
      lists = next;
      compiled = nextEngine;
      revision++;
      return snapshot();
    }

    function setListEnabled(id, enabled) {
      if (!lists.has(id)) fail(`Unknown list: ${id}`);
      if (typeof enabled !== 'boolean') fail('enabled must be boolean');
      const next = new Map(lists);
      const current = next.get(id);
      next.set(id, Object.freeze({ ...current, enabled }));
      const nextEngine = compileCandidate(next);
      lists = next;
      compiled = nextEngine;
      revision++;
      return snapshot();
    }

    function removeList(id) {
      if (!lists.has(id)) return snapshot();
      const next = new Map(lists);
      next.delete(id);
      const nextEngine = compileCandidate(next);
      lists = next;
      compiled = nextEngine;
      revision++;
      return snapshot();
    }

    function snapshot() {
      return Object.freeze({
        version: VERSION,
        revision,
        listCount: lists.size,
        activeRuleCount: compiled.ruleCount,
        lists: Object.freeze(Array.from(lists.values(), (entry) => Object.freeze({ id: entry.id, name: entry.name, enabled: entry.enabled, ruleCount: entry.rules.length }))),
        stats: compiled.stats
      });
    }

    return Object.freeze({
      replaceList,
      setListEnabled,
      removeList,
      decide: (url, type, context) => compiled.decide(url, type, context),
      cosmeticSelectors: (url) => compiled.cosmeticSelectors(url),
      snapshot
    });
  }

  return Object.freeze({ VERSION, RESOURCE_TYPES: Object.freeze(Array.from(RESOURCE_TYPES)), parseRules, createEngine, createRuleManager, hostMatches });
});
