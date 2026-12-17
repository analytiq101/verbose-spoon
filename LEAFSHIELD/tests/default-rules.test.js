'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const engine = require('../src/ghostleaf-filter-engine.js');
const defaults = require('../src/leafshield-default-rules.js');
const repository = require('../src/leafshield-rule-repository.js');
const storage = require('../src/ghostleaf-list-storage.js');
const webRequest = require('../src/ghostleaf-webrequest-adapter.js');
const youtube = require('../src/ghostleaf-youtube-policy.js');
const cosmetic = require('../src/ghostleaf-cosmetic-runtime.js');
const runtimeModule = require('../src/ghostleaf-filter-runtime.js');
const requestContract = require('../src/leafshield-request-contract.js');

test('owned starter pack is small, versioned, and not an imported list', () => {
  assert.equal(defaults.VERSION, '0.1.0');
  assert.equal(defaults.getLists().length, 1);
  assert.equal(defaults.getLists()[0].enabled, true);
  assert.equal(defaults.getLists()[0].source.split('\n').length, 5);
  assert.ok(defaults.SOURCE_EVIDENCE.every(url => url.startsWith('https://')));
});

test('owned starter rules block documented Google ad tag and ad-server paths', () => {
  const manager = engine.createRuleManager();
  for (const list of defaults.getLists()) {
    manager.replaceList(list.id, list.source, { name: list.name, enabled: list.enabled });
  }
  const cases = [
    ['https://securepubads.g.doubleclick.net/tag/js/gpt.js', 'script'],
    ['https://securepubads.g.doubleclick.net/gampad/ads?iu=/123/home', 'xmlhttprequest'],
    ['https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js', 'script'],
    ['https://pagead2.googlesyndication.com/pagead/show_ads.js', 'script'],
    ['https://www.googletagservices.com/tag/js/gpt.js', 'script']
  ];
  for (const [url, type] of cases) {
    assert.equal(manager.decide(url, type).action, 'block', url);
  }
});

test('owned starter rules preserve unrelated paths, hosts, and resource types', () => {
  const manager = engine.createRuleManager();
  for (const list of defaults.getLists()) {
    manager.replaceList(list.id, list.source, { name: list.name, enabled: list.enabled });
  }
  assert.equal(manager.decide('https://securepubads.g.doubleclick.net/pagead/fpm', 'xmlhttprequest').action, 'allow');
  assert.equal(manager.decide('https://example.com/tag/js/gpt.js', 'script').action, 'allow');
  assert.equal(manager.decide('https://securepubads.g.doubleclick.net/tag/js/gpt.js', 'image').action, 'allow');
});

test('runtime defaults persist and load the owned starter pack', async () => {
  let stored;
  const repo = repository.createRuleRepository({
    async read() { return stored; },
    async write(value) { stored = value; }
  }, engine);
  const state = await repo.load(defaults.getLists());
  assert.equal(state.loaded, true);
  assert.equal(state.listCount, 1);
  assert.equal(state.lists[0].id, 'leafshield-owned-starter-ads');
  assert.equal(repo.getManagerFacade().decide(
    'https://securepubads.g.doubleclick.net/gampad/ads', 'xmlhttprequest'
  ).action, 'block');
  assert.equal(stored.schemaVersion, 1);
});


test('GeckoView production manifest loads owned defaults before the background bootstrap', () => {
  const extensionRoot = path.join(__dirname, '..', 'geckoview-extension');
  const manifest = JSON.parse(fs.readFileSync(path.join(extensionRoot, 'manifest.json'), 'utf8'));
  const scripts = manifest.background.scripts;
  assert.ok(scripts.includes('src/leafshield-default-rules.js'));
  assert.ok(scripts.includes('background.js'));
  assert.ok(scripts.indexOf('src/leafshield-default-rules.js') < scripts.indexOf('background.js'));
  assert.ok(fs.existsSync(path.join(extensionRoot, 'src/leafshield-default-rules.js')));
  const background = fs.readFileSync(path.join(extensionRoot, 'background.js'), 'utf8');
  assert.match(background, /globalThis\.LeafShieldDefaultRules\.getLists\(\)/);
  assert.match(background, /globalThis\.GhostLeafFilterRuntime\.createRuntime\(/);
});


test('production runtime loads owned defaults and cancels only matching requests in host dispatch', async () => {
  const listeners = new Set();
  const onBeforeRequest = {
    addListener(listener) { listeners.add(listener); },
    removeListener(listener) { listeners.delete(listener); },
    emit(details) { return [...listeners].map(listener => listener(details)); }
  };
  let persisted;
  const browserApi = {
    storage: { local: {
      async get() { return persisted === undefined ? {} : { 'leafshield.ruleLists.v1': persisted }; },
      async set(values) { persisted = values['leafshield.ruleLists.v1']; }
    } },
    webRequest: { onBeforeRequest }
  };
  const runtime = runtimeModule.createRuntime(browserApi, {
    engine, storage, webRequest, youtube, cosmetic, requestContract
  }, defaults.getLists(), { storage: { key: 'leafshield.ruleLists.v1' } });

  const state = await runtime.start();
  assert.equal(state.started, true);
  assert.equal(state.storageLoaded, true);
  assert.equal(state.requestListenerInstalled, true);
  assert.equal(listeners.size, 1);
  assert.equal(persisted.lists[0].id, 'leafshield-owned-starter-ads');

  const blocked = onBeforeRequest.emit({
    url: 'https://securepubads.g.doubleclick.net/tag/js/gpt.js',
    method: 'GET',
    type: 'script'
  });
  assert.deepEqual(blocked, [{ cancel: true }]);

  const allowed = onBeforeRequest.emit({
    url: 'https://securepubads.g.doubleclick.net/content.js',
    method: 'GET',
    type: 'script'
  });
  assert.deepEqual(allowed, [{}]);
  assert.equal(runtime.snapshot().request.blocked, 1);
  assert.equal(runtime.stop(), true);
  assert.equal(listeners.size, 0);
});
