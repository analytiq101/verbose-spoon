/* Isolated real-runtime probe. Never package this test rule in production. */
(function () {
  'use strict';
  const modules = {
    requestContract: globalThis.LeafShieldRequestContract,
    engine: globalThis.GhostLeafFilterEngine,
    storage: globalThis.GhostLeafListStorage,
    youtube: globalThis.GhostLeafYouTubePolicy,
    webRequest: globalThis.GhostLeafWebRequestAdapter,
    cosmetic: globalThis.GhostLeafCosmeticRuntime
  };
  const runtime = globalThis.GhostLeafFilterRuntime.createRuntime(
    browser,
    modules,
    [{
      id: 'runtime-probe',
      name: 'Temporary local interception probe',
      enabled: true,
      source: 'BLOCK_REQUEST host=127.0.0.1 path-prefix=/blocked.js types=script'
    }],
    {
      storage: { key: 'leafshield.runtimeProbe.v1' },
      youtubeProtection: true,
      thirdPartyResolver: function () { return undefined; }
    }
  );
  runtime.start().catch(function () {
    // The controlled network probe will fail if startup/listener registration fails.
  });
})();
