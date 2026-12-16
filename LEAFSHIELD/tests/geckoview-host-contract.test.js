/*
 * Simulated GeckoView WebRequest contract probe.
 *
 * This verifies LeafShield's expected WebExtension listener contract with a
 * deterministic event double. It is NOT a GeckoView/device/network test.
 */
'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const engine = require('../src/ghostleaf-filter-engine.js');
const webRequest = require('../src/ghostleaf-webrequest-adapter.js');

function fakeWebRequestEvent(options = {}) {
  let listener = null;
  let filter = null;
  let extraInfoSpec = null;
  return {
    event: {
      addListener(fn, requestFilter, specs) {
        if (options.rejectBlocking && specs.includes('blocking')) {
          throw new Error('blocking listeners are unsupported by this host');
        }
        listener = fn;
        filter = requestFilter;
        extraInfoSpec = specs;
      },
      removeListener(fn) {
        if (listener === fn) listener = null;
      }
    },
    dispatch(details) {
      assert.equal(typeof listener, 'function', 'listener must be registered before dispatch');
      return listener(details);
    },
    registration() {
      return { installed: !!listener, filter, extraInfoSpec };
    }
  };
}

test('simulated host dispatch reaches LeafShield and returns cancel only for the test rule', () => {
  const event = fakeWebRequestEvent();
  const manager = engine.createRuleManager();
  manager.replaceList(
    'probe',
    'BLOCK_REQUEST host=probe.leafshield.test path-prefix=/blocked.js types=script'
  );
  const adapter = webRequest.createAdapter(
    { webRequest: { onBeforeRequest: event.event } },
    engine,
    [],
    { manager }
  );

  assert.equal(adapter.install(), true);
  assert.deepEqual(event.registration(), {
    installed: true,
    filter: { urls: ['<all_urls>'] },
    extraInfoSpec: ['blocking']
  });

  const blocked = event.dispatch({
    url: 'https://probe.leafshield.test/blocked.js',
    type: 'script',
    method: 'GET'
  });
  const allowed = event.dispatch({
    url: 'https://probe.leafshield.test/allowed.js',
    type: 'script',
    method: 'GET'
  });

  assert.deepEqual(blocked, { cancel: true });
  assert.deepEqual(allowed, {});
  assert.equal(adapter.stats().callbackObserved, true);
  assert.equal(adapter.stats().totalRequests, 2);
  assert.equal(adapter.stats().blocked, 1);
  assert.equal(adapter.stats().allowed, 1);
  assert.equal(adapter.stats().errors, 0);
  assert.equal(adapter.stats().interceptionVerified, false);
  assert.equal(adapter.dispose(), true);
});

test('host rejection of the blocking listener is surfaced instead of claiming installation', () => {
  const event = fakeWebRequestEvent({ rejectBlocking: true });
  const adapter = webRequest.createAdapter(
    { webRequest: { onBeforeRequest: event.event } },
    engine,
    [],
    { manager: engine.createRuleManager() }
  );

  assert.throws(() => adapter.install(), /blocking listeners are unsupported/);
  assert.equal(adapter.isInstalled(), false);
  assert.equal(event.registration().installed, false);
  assert.equal(adapter.stats().listenerInstalled, false);
});
