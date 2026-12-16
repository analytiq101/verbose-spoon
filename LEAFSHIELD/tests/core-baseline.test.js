/* Browser-independent baseline tests for LeafShield's extracted 0.7.0 modules. */
'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');

const src = path.join(__dirname, '..', 'src');
const engine = require(path.join(src, 'ghostleaf-filter-engine.js'));
const storageModule = require(path.join(src, 'ghostleaf-list-storage.js'));
const webRequest = require(path.join(src, 'ghostleaf-webrequest-adapter.js'));
const cosmetic = require(path.join(src, 'ghostleaf-cosmetic-runtime.js'));
const youtube = require(path.join(src, 'ghostleaf-youtube-policy.js'));
const runtimeModule = require(path.join(src, 'ghostleaf-filter-runtime.js'));

function eventHook() {
  const listeners = new Set();
  return {
    addListener(fn) { listeners.add(fn); },
    removeListener(fn) { listeners.delete(fn); },
    emit(...args) { return [...listeners].map(fn => fn(...args)); },
    get size() { return listeners.size; }
  };
}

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
    engine, storage: storageModule, webRequest, youtube, cosmetic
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
    engine, storage: storageModule, webRequest, youtube
  }, []), /browser.storage.local is required/);
});
