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

import { generateKeyPairSync, sign } from "node:crypto";
import { verifyUpdateEnvelope } from "../update.mjs";

function signedEnvelope(payload, privateKey) {
  const bytes = Buffer.from(JSON.stringify(payload), "utf8");
  return {
    payload: bytes.toString("base64"),
    signature: sign(null, bytes, privateKey).toString("base64")
  };
}

const { publicKey, privateKey } = generateKeyPairSync("ed25519");
const publicKeyPem = publicKey.export({ type: "spki", format: "pem" });
const validPayload = {
  list_id: "leafshield-nsfw-core",
  version: "1.0.1",
  expires_at: "2099-01-01T00:00:00.000Z",
  domains: ["example-adult.test", "adult.example.test"]
};

test("accepts a valid signed newer update", () => {
  const result = verifyUpdateEnvelope(signedEnvelope(validPayload, privateKey), {
    publicKeyPem,
    currentVersion: "1.0.0",
    now: new Date("2026-12-20T00:00:00.000Z")
  });
  assert.equal(result.version, "1.0.1");
  assert.deepEqual(result.domains, ["adult.example.test", "example-adult.test"]);
  assert.match(result.payloadSha256, /^[a-f0-9]{64}$/);
});

test("rejects tampered payloads and signatures", () => {
  const envelope = signedEnvelope(validPayload, privateKey);
  envelope.payload = Buffer.from(JSON.stringify({ ...validPayload, version: "9.9.9" })).toString("base64");
  assert.throws(() => verifyUpdateEnvelope(envelope, { publicKeyPem }), /invalid-signature/);
});

test("rejects rollback and duplicate versions", () => {
  const envelope = signedEnvelope(validPayload, privateKey);
  assert.throws(() => verifyUpdateEnvelope(envelope, { publicKeyPem, currentVersion: "1.0.1" }), /version-not-newer/);
});

test("rejects expired signed updates", () => {
  const envelope = signedEnvelope({ ...validPayload, expires_at: "2020-01-01T00:00:00.000Z" }, privateKey);
  assert.throws(() => verifyUpdateEnvelope(envelope, { publicKeyPem }), /update-expired/);
});

test("rejects invalid domains and duplicate entries", () => {
  const envelope = signedEnvelope({ ...validPayload, domains: ["example.com", "example.com"] }, privateKey);
  assert.throws(() => verifyUpdateEnvelope(envelope, { publicKeyPem }), /invalid-domain-entry/);
});

test("requires an application-pinned public key", () => {
  const envelope = signedEnvelope(validPayload, privateKey);
  assert.throws(() => verifyUpdateEnvelope(envelope), /missing-pinned-public-key/);
});
