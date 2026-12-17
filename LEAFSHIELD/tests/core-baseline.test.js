/* Browser-independent baseline tests for LeafShield's extracted 0.7.0 modules. */
'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const fs = require('node:fs');

const src = path.join(__dirname, '..', 'src');
const engine = require(path.join(src, 'ghostleaf-filter-engine.js'));
const storageModule = require(path.join(src, 'ghostleaf-list-storage.js'));
const webRequest = require(path.join(src, 'ghostleaf-webrequest-adapter.js'));
const cosmetic = require(path.join(src, 'ghostleaf-cosmetic-runtime.js'));
const youtube = require(path.join(src, 'ghostleaf-youtube-policy.js'));
const runtimeModule = require(path.join(src, 'ghostleaf-filter-runtime.js'));
const repositoryModule = require(path.join(src, 'leafshield-rule-repository.js'));
const requestContract = require(path.join(src, 'leafshield-request-contract.js'));

function eventHook() {
  const listeners = new Set();
  return {
    addListener(fn) { listeners.add(fn); },
    removeListener(fn) { listeners.delete(fn); },
    emit(...args) { return [...listeners].map(fn => fn(...args)); },
    get size() { return listeners.size; }
  };
}

test('normalized request contract exposes the current additive schema version', () => {
  assert.equal(requestContract.VERSION, '1.1.0');
});

test('normalized request contract preserves explicit request fields and tri-state party context', () => {
  const request = requestContract.normalize({
    url: 'https://cdn.example.test/a.js?x=1',
    method: 'get',
    type: 'SCRIPT',
    initiator: 'https://publisher.example.test/page',
    documentUrl: 'https://publisher.example.test/frame',
    thirdParty: true
  });
  assert.equal(request.valid, true);
  assert.equal(request.url, 'https://cdn.example.test/a.js?x=1');
  assert.equal(request.method, 'GET');
  assert.equal(request.resourceType, 'script');
  assert.equal(request.initiatorUrl, 'https://publisher.example.test/page');
  assert.equal(request.originUrl, null);
  assert.equal(request.documentUrl, 'https://publisher.example.test/frame');
  assert.equal(request.thirdParty, true);
  assert.equal(request.contextStatus, 'known-third-party');
  assert.equal(Object.isFrozen(request), true);
});

test('normalized request contract preserves Firefox originUrl without aliasing initiator or documentUrl', () => {
  const request = requestContract.normalize({
    url: 'https://cdn.example.test/a.js',
    method: 'GET',
    type: 'script',
    originUrl: 'https://publisher.example.test/iframe-page',
    documentUrl: 'https://publisher.example.test/parent-page'
  });
  assert.equal(request.originUrl, 'https://publisher.example.test/iframe-page');
  assert.equal(request.initiatorUrl, null);
  assert.equal(request.documentUrl, 'https://publisher.example.test/parent-page');
});

test('normalized request contract does not infer missing method, type or party context', () => {
  const request = requestContract.normalize({ url: 'https://cdn.example.test/a.js' });
  assert.equal(request.valid, true);
  assert.equal(request.method, null);
  assert.equal(request.resourceType, null);
  assert.equal(request.initiatorUrl, null);
  assert.equal(request.originUrl, null);
  assert.equal(request.documentUrl, null);
  assert.equal(request.thirdParty, null);
  assert.equal(request.contextStatus, 'unknown');
});

test('normalized request contract rejects unsafe URLs and malformed request details', () => {
  assert.equal(requestContract.normalize(null).reason, 'invalid-request-details');
  assert.equal(requestContract.normalize({ url: 'file:///etc/passwd' }).valid, false);
  assert.equal(requestContract.normalize({ url: 'https://user:pass@example.test/a' }).valid, false);
  assert.equal(requestContract.normalize({ url: 'not a URL' }).valid, false);
});

test('engine rejects unsafe or nonsensical configured resource limits', () => {
  for (const options of [
    { maxSourceChars: 0 }, { maxRules: -1 }, { maxLists: 1.5 },
    { maxRules: Number.POSITIVE_INFINITY }, { maxLists: 1025 },
    { maxSourceChars: 32 * 1024 * 1024 + 1 }
  ]) assert.throws(() => engine.createRuleManager(options), /positive safe integer/);
  assert.doesNotThrow(() => engine.createRuleManager({ maxRules: 1, maxLists: 1, maxSourceChars: 1 }));
});

test('engine public compiler rejects caller-supplied parsed objects', () => {
  assert.throws(() => engine.createEngine([{ kind: 'BLOCK_DOMAIN', host: 'example.test', line: 1 }]), /input must be rule-source text/);
  assert.throws(() => engine.createEngine([{ kind: 'BLOCK_DOMAIN', host: 'example.test;evil.test', line: 1 }]), /input must be rule-source text/);
  assert.equal(engine.createEngine('BLOCK_DOMAIN example.test').decide('https://example.test/', 'script').action, 'block');
});

test('engine parses, indexes and matches exact and subdomain hosts', () => {
  const rules = [
    'BLOCK_DOMAIN ads.example.test',
    'ALLOW_DOMAIN safe.ads.example.test',
    'BLOCK_REQUEST host=cdn.example.test path-prefix=/track types=script,image'
  ].join('\n');
  const compiled = engine.createEngine(rules);
  assert.equal(compiled.decide('https://x.ads.example.test/a', 'script').action, 'block');
  assert.equal(compiled.decide('https://safe.ads.example.test/a', 'script').reason, 'domain-exception');
  assert.equal(compiled.decide('https://cdn.example.test/track?id=1', 'script').action, 'block');
  assert.equal(compiled.decide('https://cdn.example.test/content', 'script').action, 'allow');
  assert.equal(compiled.decide('https://cdn.example.test/track', 'stylesheet').action, 'allow');
});

test('engine applies request exceptions before request blocks', () => {
  const compiled = engine.createEngine([
    'BLOCK_REQUEST host=assets.example.test path-prefix=/ads types=image',
    'ALLOW_REQUEST host=assets.example.test path-prefix=/ads/logo types=image'
  ].join('\n'));
  assert.equal(compiled.decide('https://assets.example.test/ads/logo.png', 'image').reason, 'request-exception');
  assert.equal(compiled.decide('https://assets.example.test/ads/banner.png', 'image').action, 'block');
});

test('engine requires explicit third-party context for party-scoped rules', () => {
  const compiled = engine.createEngine('BLOCK_REQUEST host=tracker.example.test types=script party=third');
  assert.equal(compiled.decide('https://tracker.example.test/a.js', 'script').action, 'allow');
  assert.equal(compiled.decide('https://tracker.example.test/a.js', 'script', { thirdParty: false }).action, 'allow');
  assert.equal(compiled.decide('https://tracker.example.test/a.js', 'script', { thirdParty: true }).action, 'block');
});

test('engine rejects unknown directives, malformed hosts and unsafe selectors', () => {
  assert.throws(() => engine.parseRules('BLOCK_ALL example.test'), /Unknown rule/);
  assert.throws(() => engine.parseRules('BLOCK_DOMAIN https://example.test'), /Invalid host/);
  assert.throws(() => engine.parseRules('HIDE_ELEMENT host=example.test selector=body{display:none}'), /Unsafe or invalid selector/);
});

test('engine fails open for invalid or unsupported request URLs', () => {
  const compiled = engine.createEngine('BLOCK_DOMAIN example.test');
  assert.equal(compiled.decide('file:///etc/passwd', 'other').reason, 'unsupported-or-invalid-url');
  assert.equal(compiled.decide('not a url', 'script').action, 'allow');
});

test('rule repository rejects unsafe configured resource limits', () => {
  const persistence = { async read() { return undefined; }, async write() {} };
  for (const options of [
    { maxLists: 0 }, { maxTotalSourceChars: -1 }, { maxRules: 1.25 },
    { maxRules: Number.POSITIVE_INFINITY }, { maxLists: 1025 },
    { maxTotalSourceChars: 32 * 1024 * 1024 + 1 }
  ]) assert.throws(() => repositoryModule.createRuleRepository(persistence, engine, options), /positive safe integer/);
  assert.doesNotThrow(() => repositoryModule.createRuleRepository(persistence, engine, {
    maxLists: 1, maxRules: 1, maxTotalSourceChars: 1
  }));
});

test('storage loads defaults and commits only after persistence succeeds', async () => {
  let persisted;
  let failWrites = false;
  const area = {
    async get(key) { return persisted === undefined ? {} : { [key]: persisted }; },
    async set(value) {
      if (failWrites) throw new Error('simulated storage failure');
      persisted = value[storageModule.DEFAULT_KEY];
    }
  };
  const store = storageModule.createStorageAdapter(area, engine);
  await store.load([{ id: 'baseline', name: 'Baseline', enabled: true, source: 'BLOCK_DOMAIN ads.example.test' }]);
  assert.equal(store.getManagerFacade().decide('https://ads.example.test/a', 'script').action, 'block');
  failWrites = true;
  await assert.rejects(store.replaceList({
    id: 'baseline', name: 'Baseline', enabled: true, source: 'ALLOW_DOMAIN ads.example.test'
  }), /simulated storage failure/);
  assert.equal(store.getManagerFacade().decide('https://ads.example.test/a', 'script').action, 'block');
});

test('webRequest adapter installs, filters safe GET subresources and disposes', () => {
  const onBeforeRequest = eventHook();
  const api = { webRequest: { onBeforeRequest } };
  const manager = engine.createRuleManager();
  manager.replaceList('test', 'BLOCK_DOMAIN ads.example.test');
  const adapter = webRequest.createAdapter(api, engine, [], { manager });
  assert.equal(adapter.install(), true);
  assert.equal(onBeforeRequest.size, 1);
  const listener = adapter.handleRequest;
  assert.deepEqual(listener({ url: 'https://ads.example.test/a.js', type: 'script', method: 'GET', thirdParty: true }), { cancel: true });
  assert.deepEqual(listener({ url: 'https://ads.example.test/a.js', type: 'main_frame', method: 'GET' }), {});
  assert.deepEqual(listener({ url: 'https://ads.example.test/a.js', type: 'script', method: 'POST' }), {});
  assert.equal(adapter.dispose(), true);
  assert.equal(onBeforeRequest.size, 0);
});

test('webRequest adapter uses normalized fields and skips missing method or resource type', () => {
  const onBeforeRequest = eventHook();
  const manager = engine.createRuleManager();
  manager.replaceList('normalized', 'BLOCK_DOMAIN ads.example.test');
  const adapter = webRequest.createAdapter(
    { webRequest: { onBeforeRequest } }, engine, [], {
      manager,
      requestContract
    }
  );
  assert.deepEqual(adapter.handleRequest({
    url: 'https://ads.example.test/ad.js', method: 'get', type: 'SCRIPT'
  }), { cancel: true });
  assert.deepEqual(adapter.handleRequest({
    url: 'https://ads.example.test/ad.js', type: 'script'
  }), {});
  assert.equal(adapter.stats().lastSkipCategory, 'unknown-request-method');
  assert.deepEqual(adapter.handleRequest({
    url: 'https://ads.example.test/ad.js', method: 'GET'
  }), {});
  assert.equal(adapter.stats().lastSkipCategory, 'unknown-resource-type');
  assert.equal(adapter.stats().blocked, 1);
});

test('webRequest adapter records presence of host provenance fields without trusting their values', () => {
  const onBeforeRequest = eventHook();
  const adapter = webRequest.createAdapter(
    { webRequest: { onBeforeRequest } }, engine, [], { manager: engine.createRuleManager() }
  );
  adapter.handleRequest({
    url: 'https://assets.example.test/a.js', method: 'GET', type: 'script',
    originUrl: 'https://page.example.test/', documentUrl: 'https://frame.example.test/',
    frameId: 2, parentFrameId: 0, frameType: 'sub_frame', frameAncestors: [],
    documentId: 'doc-1', parentDocumentId: 'doc-0', tabId: 3,
    requestId: 'req-1', cookieStoreId: 'firefox-default', incognito: false
  });
  const fields = adapter.stats().observedRequestFields;
  for (const field of ['originUrl', 'documentUrl', 'frameId', 'parentFrameId', 'frameType',
    'frameAncestors', 'documentId', 'parentDocumentId', 'cookieStoreId', 'incognito']) {
    assert.equal(fields[field], 1, field);
  }
});

test('webRequest adapter fails open if manager evaluation throws', () => {
  const onBeforeRequest = eventHook();
  const manager = { decide() { throw new Error('bad rule state'); } };
  const adapter = webRequest.createAdapter(
    { webRequest: { onBeforeRequest } }, engine, [], { manager }
  );
  assert.deepEqual(adapter.handleRequest({
    url: 'https://tracker.example.test/a.js', type: 'script', method: 'GET'
  }), {});
});

test('cosmetic adapter scopes selectors to matching host and inserts user CSS', async () => {
  const onUpdated = eventHook();
  const inserted = [];
  const api = { tabs: {
    onUpdated,
    insertCSS: async (tabId, details) => inserted.push({ tabId, details })
  } };
  const manager = engine.createRuleManager();
  manager.replaceList('cosmetic', 'HIDE_ELEMENT host=example.test selector=.sponsored');
  const adapter = cosmetic.createAdapter(api, engine, [], { manager });
  assert.match(adapter.cssForUrl('https://www.example.test/page'), /\.sponsored/);
  assert.equal(adapter.cssForUrl('https://other.test/page'), '');
  adapter.install();
  await onUpdated.emit(4, { status: 'loading' }, { url: 'https://www.example.test/' })[0];
  assert.equal(inserted.length, 1);
  assert.equal(inserted[0].details.cssOrigin, 'user');
  adapter.dispose();
});

test('YouTube compatibility guard preserves navigation, player API and video media', () => {
  const policy = youtube.createPolicy();
  assert.equal(policy.evaluate({
    url: 'https://www.youtube.com/watch?v=x', type: 'main_frame'
  }).reason, 'youtube-navigation');
  assert.equal(policy.evaluate({
    url: 'https://youtubei.googleapis.com/youtubei/v1/player',
    documentUrl: 'https://www.youtube.com/watch?v=x', type: 'xmlhttprequest'
  }).reason, 'youtube-player-api');
  assert.equal(policy.evaluate({
    url: 'https://r.googlevideo.com/videoplayback', type: 'media'
  }).reason, 'video-media-stream');
  assert.equal(policy.stats().preserved, 3);
});

test('runtime starts with required request interception and reports cosmetic as optional', async () => {
  const onBeforeRequest = eventHook();
  const browserApi = {
    storage: { local: {
      async get() { return {}; },
      async set() {}
    } },
    webRequest: { onBeforeRequest }
  };
  const runtime = runtimeModule.createRuntime(browserApi, {
    engine, storage: storageModule, webRequest, youtube, cosmetic, requestContract
  }, [{ id: 'default', name: 'Default', enabled: true, source: 'BLOCK_DOMAIN ads.example.test' }]);
  const state = await runtime.start();
  assert.equal(state.started, true);
  assert.equal(runtime.isStarted, true);
  assert.equal(onBeforeRequest.size, 1);
  assert.equal(runtime.snapshot().request !== null, true);
  assert.equal(runtime.snapshot().cosmetic, null);
  assert.equal(runtime.stop(), true);
  assert.equal(onBeforeRequest.size, 0);
});

test('runtime refuses to start when required browser storage is missing', () => {
  assert.throws(() => runtimeModule.createRuntime({}, {
    engine, storage: storageModule, webRequest, youtube, requestContract
  }, []), /browser.storage.local is required/);
});


test('request diagnostics account for blocked, allowed, skipped and guarded requests', () => {
  const onBeforeRequest = eventHook();
  const manager = engine.createRuleManager();
  manager.replaceList('diagnostics', 'BLOCK_DOMAIN ads.example.test');
  const adapter = webRequest.createAdapter(
    { webRequest: { onBeforeRequest } }, engine, [], {
      manager,
      requestGuard: details => details.url.includes('safe.example.test') ? { action: 'allow' } : { action: 'continue' }
    }
  );
  adapter.install();
  assert.deepEqual(adapter.handleRequest({
    url: 'https://ads.example.test/ad.js', type: 'script', method: 'GET'
  }), { cancel: true });
  assert.deepEqual(adapter.handleRequest({
    url: 'https://safe.example.test/player.js', type: 'script', method: 'GET'
  }), {});
  assert.deepEqual(adapter.handleRequest({
    url: 'https://ads.example.test/watch', type: 'main_frame', method: 'GET'
  }), {});
  const state = adapter.stats();
  assert.equal(state.listenerInstalled, true);
  assert.equal(state.callbackObserved, true);
  assert.equal(state.totalRequests, 3);
  assert.equal(state.evaluated, 1);
  assert.equal(state.blocked, 1);
  assert.equal(state.allowed, 1);
  assert.equal(state.skipped, 1);
  assert.equal(state.guarded, 1);
  assert.equal(state.errors, 0);
  assert.equal(state.interceptionVerified, false);
});

test('request diagnostics classify rule and guard errors without exposing URLs', () => {
  const onBeforeRequest = eventHook();
  const failingManager = { decide() { throw new Error('sensitive URL must not be reported'); } };
  const adapter = webRequest.createAdapter(
    { webRequest: { onBeforeRequest } }, engine, [], { manager: failingManager }
  );
  adapter.handleRequest({ url: 'https://private.example/path?token=secret', type: 'script', method: 'GET' });
  assert.equal(adapter.stats().errors, 1);
  assert.equal(adapter.stats().lastErrorCategory, 'rule-evaluation-error');
  assert.equal(JSON.stringify(adapter.stats()).includes('private.example'), false);
  assert.equal(JSON.stringify(adapter.stats()).includes('secret'), false);

  const guardAdapter = webRequest.createAdapter(
    { webRequest: { onBeforeRequest } }, engine, [], {
      manager: engine.createRuleManager(),
      requestGuard() { throw new Error('guard failure'); }
    }
  );
  guardAdapter.handleRequest({ url: 'https://tracker.example/a.js', type: 'script', method: 'GET' });
  assert.equal(guardAdapter.stats().errors, 1);
  assert.equal(guardAdapter.stats().lastErrorCategory, 'request-guard-error');
  assert.equal(guardAdapter.stats().evaluated, 0);
});

test('runtime health separates listener registration from observed callbacks and verified interception', async () => {
  const onBeforeRequest = eventHook();
  const browserApi = {
    storage: { local: { async get() { return {}; }, async set() {} } },
    webRequest: { onBeforeRequest }
  };
  const runtime = runtimeModule.createRuntime(browserApi, {
    engine, storage: storageModule, webRequest, youtube, cosmetic, requestContract
  }, [{ id: 'health', name: 'Health', enabled: true, source: 'BLOCK_DOMAIN ads.example.test' }]);
  const initial = await runtime.start();
  assert.equal(initial.started, true);
  assert.equal(initial.storageLoaded, true);
  assert.equal(initial.requestListenerInstalled, true);
  assert.equal(initial.requestCallbackObserved, false);
  assert.equal(initial.interceptionVerified, false);
  assert.equal(initial.interceptionVerification, 'host-runtime-probe-required');
  assert.equal(initial.cosmeticStatus, 'unavailable');
  onBeforeRequest.emit({ url: 'https://ads.example.test/ad.js', type: 'script', method: 'GET' });
  const observed = runtime.snapshot();
  assert.equal(observed.requestCallbackObserved, true);
  assert.equal(observed.request.blocked, 1);
  assert.equal(observed.interceptionVerified, false);
  runtime.stop();
});

test('runtime records optional cosmetic installation failure without failing request startup', async () => {
  const onBeforeRequest = eventHook();
  const onUpdated = eventHook();
  const browserApi = {
    storage: { local: { async get() { return {}; }, async set() {} } },
    webRequest: { onBeforeRequest },
    tabs: { onUpdated, insertCSS: async () => { throw new Error('css unavailable'); } }
  };
  const cosmeticFailure = {
    createAdapter() {
      return {
        install() { throw new Error('cosmetic install failed'); },
        dispose() {},
        stats() { return {}; }
      };
    }
  };
  const runtime = runtimeModule.createRuntime(browserApi, {
    engine, storage: storageModule, webRequest, youtube, cosmetic: cosmeticFailure, requestContract
  }, []);
  const state = await runtime.start();
  assert.equal(state.started, true);
  assert.equal(state.requestListenerInstalled, true);
  assert.equal(state.cosmeticStatus, 'failed');
  assert.equal(state.cosmeticFailureCategory, 'cosmetic-install-error');
  assert.equal(state.cosmetic, null);
  runtime.stop();
});


test('portable rule repository uses only generic read/write persistence methods', async () => {
  const repositoryModule = require(path.join(src, 'leafshield-rule-repository.js'));
  let persisted;
  const repository = repositoryModule.createRuleRepository({
    async read() { return persisted; },
    async write(payload) { persisted = payload; }
  }, engine);
  const state = await repository.load([
    { id: 'portable', name: 'Portable', enabled: true, source: 'BLOCK_DOMAIN ads.example.test' }
  ]);
  assert.equal(state.loaded, true);
  assert.equal(state.listCount, 1);
  assert.equal(persisted.schemaVersion, 1);
  assert.equal(repository.getManagerFacade().decide('https://ads.example.test/a.js', 'script').action, 'block');
  await assert.rejects(repository.replaceList({
    id: 'portable', name: 'Portable', enabled: true, source: 'UNKNOWN_RULE x'
  }), /Unknown rule/);
  assert.equal(repository.getManagerFacade().decide('https://ads.example.test/a.js', 'script').action, 'block');
});


test('host adapter requires an explicit third-party resolver and never guesses', () => {
  const onBeforeRequest = eventHook();
  const manager = engine.createRuleManager();
  manager.replaceList('party', 'BLOCK_REQUEST host=tracker.example.test types=script party=third');
  const adapter = webRequest.createAdapter({ webRequest: { onBeforeRequest } }, engine, [], { manager });
  assert.deepEqual(adapter.handleRequest({
    url: 'https://tracker.example.test/a.js', type: 'script', method: 'GET',
    documentUrl: 'https://publisher.example.test/'
  }), {});
  assert.equal(adapter.stats().unknownThirdPartyContext, 1);
  assert.equal(adapter.stats().blocked, 0);

  const resolved = webRequest.createAdapter({ webRequest: { onBeforeRequest } }, engine, [], {
    manager,
    thirdPartyResolver(details) {
      assert.equal(details.documentUrl, 'https://publisher.example.test/');
      return true;
    }
  });
  assert.deepEqual(resolved.handleRequest({
    url: 'https://tracker.example.test/a.js', type: 'script', method: 'GET',
    documentUrl: 'https://publisher.example.test/'
  }), { cancel: true });
  assert.equal(resolved.stats().unknownThirdPartyContext, 0);
});

test('host adapter uses explicit normalized party context when resolver returns unknown', () => {
  const onBeforeRequest = eventHook();
  const manager = engine.createRuleManager();
  manager.replaceList('party-fallback', 'BLOCK_REQUEST host=tracker.example.test types=script party=third');
  const adapter = webRequest.createAdapter({ webRequest: { onBeforeRequest } }, engine, [], {
    manager,
    requestContract,
    thirdPartyResolver() { return undefined; }
  });
  assert.deepEqual(adapter.handleRequest({
    url: 'https://tracker.example.test/a.js', method: 'GET', type: 'script',
    thirdParty: true
  }), { cancel: true });
  assert.equal(adapter.stats().unknownThirdPartyContext, 0);
});

test('host adapter records third-party resolver failures and fails open', () => {
  const onBeforeRequest = eventHook();
  const adapter = webRequest.createAdapter({ webRequest: { onBeforeRequest } }, engine, [], {
    manager: engine.createRuleManager(),
    thirdPartyResolver() { throw new Error('resolver detail must not leak'); }
  });
  assert.deepEqual(adapter.handleRequest({
    url: 'https://tracker.example.test/a.js', type: 'script', method: 'GET'
  }), {});
  assert.equal(adapter.stats().errors, 1);
  assert.equal(adapter.stats().lastErrorCategory, 'third-party-context-error');
});


test('portable repository serializes concurrent mutations without losing updates', async () => {
  let persisted;
  let releaseFirstWrite;
  let firstWriteStarted;
  const firstStarted = new Promise(resolve => { firstWriteStarted = resolve; });
  const gate = new Promise(resolve => { releaseFirstWrite = resolve; });
  let writes = 0;
  const repository = repositoryModule.createRuleRepository({
    async read() { return persisted; },
    async write(payload) {
      writes++;
      if (writes === 1) {
        firstWriteStarted();
        await gate;
      }
      persisted = payload;
    }
  }, engine);
  await repository.load([]);
  const first = repository.replaceList({
    id: 'first', name: 'First', enabled: true, source: 'BLOCK_DOMAIN first.example.test'
  });
  await firstStarted;
  const second = repository.replaceList({
    id: 'second', name: 'Second', enabled: true, source: 'BLOCK_DOMAIN second.example.test'
  });
  releaseFirstWrite();
  await Promise.all([first, second]);
  assert.equal(repository.snapshot().listCount, 2);
  assert.deepEqual(repository.getDefinitions().map(item => item.id).sort(), ['first', 'second']);
  assert.deepEqual(persisted.lists.map(item => item.id).sort(), ['first', 'second']);
  assert.equal(repository.getManagerFacade().decide('https://first.example.test/a', 'script').action, 'block');
  assert.equal(repository.getManagerFacade().decide('https://second.example.test/a', 'script').action, 'block');
});

test('GeckoView host package manifest is self-contained and declares blocking request permissions', () => {
  const extensionRoot = path.join(__dirname, '..', 'geckoview-extension');
  const manifest = JSON.parse(fs.readFileSync(path.join(extensionRoot, 'manifest.json'), 'utf8'));
  assert.equal(manifest.manifest_version, 2);
  assert.ok(manifest.permissions.includes('webRequest'));
  assert.ok(manifest.permissions.includes('webRequestBlocking'));
  assert.ok(manifest.permissions.includes('storage'));
  assert.ok(manifest.permissions.includes('<all_urls>'));
  assert.equal(manifest.background.persistent, true);
  for (const script of manifest.background.scripts) {
    assert.equal(script.startsWith('../'), false, 'manifest script must stay inside extension package');
    assert.equal(fs.existsSync(path.join(extensionRoot, script)), true, 'missing extension script: ' + script);
  }
});

test('GeckoView package source copies exactly match canonical LeafShield modules', () => {
  const extensionRoot = path.join(__dirname, '..', 'geckoview-extension');
  for (const file of [
    'leafshield-request-contract.js',
    'ghostleaf-filter-engine.js',
    'leafshield-rule-repository.js',
    'ghostleaf-list-storage.js',
    'ghostleaf-youtube-policy.js',
    'ghostleaf-webrequest-adapter.js',
    'ghostleaf-cosmetic-runtime.js',
    'ghostleaf-filter-runtime.js'
  ]) {
    const canonical = fs.readFileSync(path.join(src, file), 'utf8');
    const packaged = fs.readFileSync(path.join(extensionRoot, 'src', file), 'utf8');
    assert.equal(packaged, canonical, 'GeckoView package copy is stale: ' + file);
  }
});


test('request diagnostics record only presence counts for host request fields', () => {
  const onBeforeRequest = eventHook();
  const adapter = webRequest.createAdapter(
    { webRequest: { onBeforeRequest } }, engine, [], {
      manager: engine.createRuleManager(),
      requestContract
    }
  );
  adapter.handleRequest({
    url: 'https://cdn.example.test/a.js',
    method: 'GET',
    type: 'script',
    initiator: 'https://publisher.example.test/',
    documentUrl: 'https://publisher.example.test/frame',
    frameId: 4,
    parentFrameId: 0,
    tabId: 2,
    requestId: 'private-request-id'
  });
  const fields = adapter.stats().observedRequestFields;
  assert.equal(fields.url, 1);
  assert.equal(fields.method, 1);
  assert.equal(fields.type, 1);
  assert.equal(fields.initiator, 1);
  assert.equal(fields.documentUrl, 1);
  assert.equal(fields.frameId, 1);
  assert.equal(fields.parentFrameId, 1);
  assert.equal(fields.tabId, 1);
  assert.equal(fields.requestId, 1);
  assert.equal(fields.thirdParty, undefined);
  assert.equal(JSON.stringify(fields).includes('private-request-id'), false);
});

test('isolated GeckoView probe rule and request-contract wiring are valid', () => {
  const probeRule = engine.createEngine(
    'BLOCK_REQUEST host=127.0.0.1 path-prefix=/blocked.js types=script'
  );
  assert.equal(probeRule.decide('http://127.0.0.1/blocked.js', 'script').action, 'block');
  assert.equal(probeRule.decide('http://127.0.0.1/allowed.js', 'script').action, 'allow');

  const probeRoot = path.join(__dirname, '..', 'geckoview-probe-extension');
  const manifest = JSON.parse(fs.readFileSync(path.join(probeRoot, 'manifest.json'), 'utf8'));
  const scripts = manifest.background.scripts;
  assert.ok(scripts.indexOf('src/leafshield-request-contract.js') >= 0);
  assert.ok(scripts.indexOf('src/leafshield-request-contract.js') <
    scripts.indexOf('src/ghostleaf-filter-runtime.js'));
  const background = fs.readFileSync(path.join(probeRoot, 'background.js'), 'utf8');
  assert.match(background, /requestContract:\s*globalThis\.LeafShieldRequestContract/);
  assert.equal(manifest.version, '0.3.0');

  const activityPath = path.join(__dirname, '..', 'android-host-probe', 'src', 'main', 'java', 'com', 'minibrowser', 'app', 'LeafShieldRuntimeProbeActivity.kt');
  const activity = fs.readFileSync(activityPath, 'utf8');
  assert.match(activity, /report\('blocked','cancelled'\)/);
  assert.match(activity, /report\('allowed','loaded'\)/);
  assert.match(activity, /blockedReport==='cancelled'/);
  assert.match(activity, /allowedReport==='loaded'/);
});
