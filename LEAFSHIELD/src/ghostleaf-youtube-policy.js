/*
 * GhostLeaf YouTube Compatibility Policy — 0.7.0
 * Original safety guard for independently authored YouTube filtering rules.
 * No endpoint blocklist, remote data, DOM scriptlets, or third-party rules.
 *
 * The guard intentionally preserves critical navigation, player API, and media
 * requests. It is a compatibility boundary, not an ad detector.
 */
(function (root, factory) {
  'use strict';
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  if (root) root.GhostLeafYouTubePolicy = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  const VERSION = '0.7.0';
  const YOUTUBE_PAGE_HOSTS = Object.freeze([
    'youtube.com',
    'youtube-nocookie.com',
    'youtube.googleapis.com',
    'youtubei.googleapis.com',
    'ytimg.com'
  ]);
  const VIDEO_HOSTS = Object.freeze(['googlevideo.com']);
  const PLAYER_API_PREFIX = '/youtubei/v1/';

  function hostOf(value) {
    if (typeof value !== 'string' || value.length > 8192) return null;
    try {
      const url = new URL(value);
      if (url.protocol !== 'http:' && url.protocol !== 'https:' && url.protocol !== 'ws:' && url.protocol !== 'wss:') return null;
      return { host: url.hostname.toLowerCase().replace(/\.$/, ''), path: url.pathname };
    } catch (_) { return null; }
  }

  function matchesHost(host, base) {
    return host === base || host.endsWith(`.${base}`);
  }

  function isYoutubeHost(host) {
    return YOUTUBE_PAGE_HOSTS.some((base) => matchesHost(host, base));
  }

  function isVideoHost(host) {
    return VIDEO_HOSTS.some((base) => matchesHost(host, base));
  }

  function createPolicy(options) {
    const enabled = !(options && options.enabled === false);
    let preserved = 0;
    let inspected = 0;

    function evaluate(details) {
      inspected++;
      if (!enabled || !details || typeof details.url !== 'string') return null;
      const target = hostOf(details.url);
      if (!target) return null;
      const type = String(details.type || 'other').toLowerCase();
      const page = hostOf(details.documentUrl || details.originUrl || '');
      const youtubePage = !!page && isYoutubeHost(page.host);

      // Never cancel top-level or embedded YouTube navigation.
      if (isYoutubeHost(target.host) && (type === 'main_frame' || type === 'sub_frame')) {
        preserved++;
        return Object.freeze({ action: 'allow', reason: 'youtube-navigation' });
      }

      // Preserve YouTube's player-control API requests. They may contain both
      // playback state and ad metadata; filtering them wholesale risks breaking playback.
      if (youtubePage && target.host === 'youtubei.googleapis.com' &&
          target.path.startsWith(PLAYER_API_PREFIX) && type === 'xmlhttprequest') {
        preserved++;
        return Object.freeze({ action: 'allow', reason: 'youtube-player-api' });
      }

      // Preserve media streams served from Google's video CDN. This is a
      // deliberate player-safety rule; it means this engine does not claim to
      // remove in-stream ads delivered inside the same media pipeline.
      if (isVideoHost(target.host) && type === 'media') {
        preserved++;
        return Object.freeze({ action: 'allow', reason: 'video-media-stream' });
      }

      return null;
    }

    return Object.freeze({
      version: VERSION,
      enabled,
      evaluate,
      stats: () => Object.freeze({ inspected, preserved })
    });
  }

  return Object.freeze({ VERSION, createPolicy, isYoutubeHost, isVideoHost });
});
