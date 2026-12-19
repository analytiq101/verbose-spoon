# Third-party notices

## uBlock Origin

- Project: uBlock Origin by Raymond Hill and contributors
- Version packaged by GhostLeaf: 1.77.4
- License: GNU General Public License, version 3 only (GPL-3.0-only)
- Upstream source: https://github.com/gorhill/uBlock/tree/1.77.4
- Upstream release: https://github.com/gorhill/uBlock/releases/tag/1.77.4
- Packaged Firefox XPI SHA-256: `5ffd52b863d5a02a639423e90252f7a7f8866c5599e360970f4d1f69dfc4b74a`
- The original upstream GPL license text is included at `android/app/src/main/assets/ublock/LICENSE.txt`.
- GhostLeaf's build-time GeckoView adaptation is implemented in `tooling/prepare-ublock-origin.py`. It removes unsupported desktop-only manifest declarations and optional APIs; it does not rewrite uBO's filtering engine, filter parser, scriptlets, or list data.
- Corresponding upstream source is available from the exact tag above. GhostLeaf's adaptation script is included in this repository.

## Filter lists

uBlock Origin's default subscriptions include independently maintained filter lists. Their terms are not automatically the same as uBO's license.

- EasyList: https://easylist.to/
- EasyPrivacy: https://easylist.to/
- Filter-list license and attribution index maintained by uBlock Origin: https://github.com/gorhill/uBlock/wiki/Filter-list-licenses

EasyList repository content is dual-licensed under GPL-3.0-or-later or CC BY-SA 3.0-or-later, subject to the terms and attribution requirements described by its maintainers. The actual license for each subscription must be checked against the list's own published terms before redistributing its contents.

## GhostLeaf integration boundary

The Probe/Rules master switch controls only GhostLeaf's own Probe collection and GhostLeaf custom rules. It does not disable uBlock Origin. The uBlock Origin extension is installed as a separate built-in GeckoView extension.
