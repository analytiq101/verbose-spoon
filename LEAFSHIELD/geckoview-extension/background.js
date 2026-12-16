/*
 * LeafShield GeckoView WebExtension entry point.
 * This runs inside Gecko's extension environment, not in the Android Activity.
 */
(function () {
  'use strict';

  const state = {
    startup: 'starting',
    failureCategory: null,
    runtime: null
  };

  function modules() {
    return {
      requestContract: globalThis.LeafShieldRequestContract,
      engine: globalThis.GhostLeafFilterEngine,
      storage: globalThis.GhostLeafListStorage,
      youtube: globalThis.GhostLeafYouTubePolicy,
      webRequest: globalThis.GhostLeafWebRequestAdapter,
      cosmetic: globalThis.GhostLeafCosmeticRuntime
    };
  }

  function healthSnapshot() {
    return Object.freeze({
      host: 'geckoview-webextension',
      startup: state.startup,
      failureCategory: state.failureCategory,
      runtime: state.runtime ? state.runtime.snapshot() : null
    });
  }

  // GeckoView WebRequest details do not provide a universally reliable
  // third-party boolean contract. Do not infer registrable domains here.
  // Party-scoped rules remain non-matching until a reviewed resolver is supplied.
  const runtime = globalThis.GhostLeafFilterRuntime.createRuntime(
    browser,
    modules(),
    [],
    {
      storage: { key: 'leafshield.ruleLists.v1' },
      youtubeProtection: true,
      thirdPartyResolver: function () { return undefined; }
    }
  );

  state.runtime = runtime;

  browser.runtime.onMessage.addListener(function (message) {
    if (!message || message.type !== 'leafshield.health') return undefined;
    return healthSnapshot();
  });

  runtime.start().then(function () {
    state.startup = 'started';
  }).catch(function () {
    state.startup = 'failed';
    state.failureCategory = 'required-runtime-start-failed';
  });

  // Expose only a local diagnostic accessor for extension debugging.
  globalThis.LeafShieldGeckoViewHost = Object.freeze({
    health: healthSnapshot,
    stop: function () {
      const stopped = runtime.stop();
      state.startup = stopped ? 'stopped' : state.startup;
      return stopped;
    }
  });
})();
