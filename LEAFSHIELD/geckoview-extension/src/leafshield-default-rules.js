/* LeafShield original, narrowly scoped starter rules. No imported filter lists. */
(function (root, factory) {
  'use strict';
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  if (root) root.LeafShieldDefaultRules = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  const VERSION = '0.1.0';
  const SOURCE_EVIDENCE = Object.freeze([
    'https://developers.google.com/publisher-tag/guides/general-best-practices',
    'https://support.google.com/admanager/answer/10358597',
    'https://developers.google.com/publisher-ads-audits/reference/audits/loads-ad-tag-over-https'
  ]);

  // These rules target documented Google ad-tag/ad-server endpoints only.
  // They are authored in LeafShield's own rule language, not imported from a list.
  // The narrow paths/types intentionally avoid broad domain-wide blocking.
  const SOURCE = [
    'BLOCK_REQUEST host=securepubads.g.doubleclick.net path-prefix=/tag/js/gpt.js types=script',
    'BLOCK_REQUEST host=securepubads.g.doubleclick.net path-prefix=/gampad/ types=xmlhttprequest,script',
    'BLOCK_REQUEST host=pagead2.googlesyndication.com path-prefix=/pagead/js/adsbygoogle.js types=script',
    'BLOCK_REQUEST host=pagead2.googlesyndication.com path-prefix=/pagead/show_ads.js types=script',
    'BLOCK_REQUEST host=www.googletagservices.com path-prefix=/tag/js/gpt.js types=script'
  ].join('\n');

  function getLists() {
    return Object.freeze([Object.freeze({
      id: 'leafshield-owned-starter-ads',
      name: 'LeafShield Owned Starter Rules',
      enabled: true,
      source: SOURCE
    })]);
  }

  return Object.freeze({ VERSION, SOURCE_EVIDENCE, SOURCE, getLists });
});
