import test from "node:test";
import assert from "node:assert/strict";
import {
  ADULT_DOMAINS,
  evaluateUrl,
  getManifestSummary,
  isAdultDomain,
  normalizeHostname
} from "../index.mjs";

test("manifest is unique and contains valid normalized domains", () => {
  assert.equal(ADULT_DOMAINS.length, 28);
  assert.equal(new Set(ADULT_DOMAINS).size, ADULT_DOMAINS.length);
  for (const domain of ADULT_DOMAINS) {
    assert.equal(normalizeHostname(domain), domain);
  }
});

test("matches exact adult domains and subdomains", () => {
  assert.equal(isAdultDomain("pornhub.com"), true);
  assert.equal(isAdultDomain("www.pornhub.com"), true);
  assert.equal(isAdultDomain("cdn.livejasmin.com"), true);
});

test("does not use unsafe substring matching", () => {
  assert.equal(isAdultDomain("notpornhub.com"), false);
  assert.equal(isAdultDomain("pornhub.com.example.org"), false);
  assert.equal(isAdultDomain("example-pornhub.com"), false);
});

test("normalizes case and trailing dot", () => {
  assert.equal(normalizeHostname("WWW.PORNHUB.COM."), "www.pornhub.com");
  assert.equal(isAdultDomain("HTTPS://WWW.XVIDEOS.COM/watch"), true);
});

test("rejects malformed, unsupported and credential-bearing URLs", () => {
  assert.equal(normalizeHostname(""), null);
  assert.equal(normalizeHostname("javascript:alert(1)"), null);
  assert.equal(normalizeHostname("https://user:pass@pornhub.com"), null);
  assert.equal(normalizeHostname("https://bad host.example"), null);
  assert.equal(normalizeHostname("127.0.0.1"), null);
});

test("allows explicit domain exceptions without weakening default matching", () => {
  const result = evaluateUrl("www.pornhub.com", { allowDomains: ["pornhub.com"] });
  assert.equal(result.blocked, false);
  assert.equal(result.reason, "explicit-exception");
  assert.equal(evaluateUrl("xvideos.com").blocked, true);
});

test("only evaluates HTTP and HTTPS URLs", () => {
  assert.equal(evaluateUrl("ftp://pornhub.com").blocked, false);
  assert.equal(evaluateUrl("https://example.org").blocked, false);
});

test("reports stable list metadata", () => {
  assert.deepEqual(getManifestSummary(), {
    listId: "leafshield-nsfw-core",
    version: "1.0.0",
    domainCount: 28
  });
});
