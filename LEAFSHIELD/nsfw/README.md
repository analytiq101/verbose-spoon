# LeafShield NSFW Core List

Version: 1.0.0  
List ID: `leafshield-nsfw-core`

This folder contains LeafShield's first independently maintained adult-domain seed and a browser-independent matcher.

## Scope

- Blocks 28 manually curated adult/pornographic website domains.
- Matches exact domains and subdomains.
- Does not use substring matching.
- Supports explicit domain exceptions through the evaluator options.
- Rejects unsupported URL schemes, malformed hosts, IP literals and credential-bearing URLs.
- Contains no downloaded or copied third-party filter-list text.

## Important limitations

This is an initial seed, not a comprehensive catalogue and not a content classifier. It will not reliably detect adult pages hosted on otherwise general-purpose platforms, newly created domains, URL shorteners, or content embedded from unrelated hosts. Domain ownership and site content can change. Entries must be reviewed before production release.

The list is not a substitute for SafeSearch, platform-level parental controls, or a broader network policy.

## Signed update verification

`update.mjs` verifies an Ed25519-signed JSON payload before an update is accepted. The signature covers the exact UTF-8 payload bytes; do not parse and re-serialize the payload before verification. The verifier enforces the list ID, strictly increasing semantic version, future expiry, domain syntax, uniqueness, and a maximum payload/domain count.

The caller must supply the public key pinned by the application. No production key is embedded in this repository yet. `store.mjs` adds a Node reference adapter that atomically replaces one active-state record, rejects stale versions, and fails closed on corrupt state. It is not the Android production storage adapter. The host must pass only the verifier's result to activation, use app-private storage excluded from backup where possible, and preserve the active list if verification or persistence fails. Local-file state alone cannot prevent rollback by a rooted attacker or restoration of an older device image. Production Android integration still needs a platform-specific adapter and a reviewed key-pinning/rotation design.

Run all Node tests with:

```sh
node --test LEAFSHIELD/nsfw/tests/*.test.mjs
```

## Integration

Import `evaluateUrl` from `index.mjs` and call it before allowing a navigation/request. A blocked result has `blocked: true` and reason `adult-domain-match`.

Do not treat this module's return value as a complete request-security policy. Callers must retain their existing scheme, local-network, identity, and navigation checks.

## Data and licensing

The domain entries are a small manually curated factual seed, not copied filter rules or prose from an external list. This does not imply ownership of the listed domain names or any associated websites. Keep this provenance note with redistributed builds and review any future external feed separately for licence and attribution requirements.
