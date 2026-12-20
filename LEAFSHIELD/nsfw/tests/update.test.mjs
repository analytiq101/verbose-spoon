import test from "node:test";
import assert from "node:assert/strict";
import { generateKeyPairSync, sign } from "node:crypto";
import { compareVersions, verifySignedUpdate } from "../update.mjs";

const { publicKey, privateKey } = generateKeyPairSync("ed25519");
const publicKeyPem = publicKey.export({ type: "spki", format: "pem" });
const now = 1_800_000_000_000;

function makePayload(overrides = {}) {
  return JSON.stringify({
    listId: "leafshield-nsfw-core",
    version: "1.0.1",
    expiresAt: now + 60_000,
    domains: ["exampleadult.test", "media.exampleadult.test"],
    ...overrides
  });
}

function signed(payload) {
  return sign(null, Buffer.from(payload, "utf8"), privateKey).toString("base64");
}

function verify(payload, options = {}) {
  return verifySignedUpdate({
    payload,
    signature: signed(payload),
    publicKeyPem,
    currentVersion: "1.0.0",
    now,
    ...options
  });
}

test("accepts a valid signed update and returns normalized immutable data", () => {
  const result = verify(makePayload({ domains: ["ExampleAdult.Test.", "media.exampleadult.test"] }));
  assert.equal(result.listId, "leafshield-nsfw-core");
  assert.equal(result.version, "1.0.1");
  assert.deepEqual(result.domains, ["exampleadult.test", "media.exampleadult.test"]);
  assert.match(result.sha256, /^[a-f0-9]{64}$/);
  assert.equal(Object.isFrozen(result), true);
  assert.equal(Object.isFrozen(result.domains), true);
});

test("rejects payload tampering after signing", () => {
  const payload = makePayload();
  assert.throws(
    () => verifySignedUpdate({
      payload: payload.replace("1.0.1", "1.0.2"),
      signature: signed(payload),
      publicKeyPem,
      currentVersion: "1.0.0",
      now
    }),
    /signature verification failed/i
  );
});

test("rejects a wrong signing key", () => {
  const other = generateKeyPairSync("ed25519");
  const payload = makePayload();
  assert.throws(() => verifySignedUpdate({
    payload,
    signature: signed(payload),
    publicKeyPem: other.publicKey.export({ type: "spki", format: "pem" }),
    currentVersion: "1.0.0",
    now
  }), /signature verification failed/i);
});

test("rejects missing or malformed pinned public keys", () => {
  const payload = makePayload();
  assert.throws(() => verifySignedUpdate({
    payload, signature: signed(payload), currentVersion: "1.0.0", now
  }), /pinned public key/i);
  assert.throws(() => verifySignedUpdate({
    payload, signature: signed(payload), publicKeyPem: "not a key",
    currentVersion: "1.0.0", now
  }), /pinned public key/i);
});

test("rejects rollback and duplicate versions", () => {
  assert.throws(() => verify(makePayload({ version: "1.0.0" })), /rollback or duplicate/i);
  assert.throws(() => verify(makePayload({ version: "0.9.9" })), /rollback or duplicate/i);
});

test("rejects expired and malformed expiry values", () => {
  assert.throws(() => verify(makePayload({ expiresAt: now })), /expired/i);
  assert.throws(() => verify(makePayload({ expiresAt: "later" })), /expired/i);
});

test("rejects unexpected list IDs and malformed JSON", () => {
  assert.throws(() => verify(makePayload({ listId: "other-list" })), /unexpected list ID/i);
  const payload = "{broken";
  assert.throws(() => verifySignedUpdate({
    payload, signature: signed(payload), publicKeyPem, currentVersion: "1.0.0", now
  }), /valid JSON/i);
});

test("rejects duplicate, invalid and oversized domain lists", () => {
  assert.throws(() => verify(makePayload({ domains: ["dup.example", "dup.example"] })), /duplicate/i);
  assert.throws(() => verify(makePayload({ domains: ["not a domain"] })), /invalid domain/i);
  assert.throws(() => verify(makePayload({ domains: [] })), /domain list size/i);
});

test("rejects malformed signatures and oversized UTF-8 payloads", () => {
  const payload = makePayload();
  const validSignature = signed(payload);
  assert.throws(() => verifySignedUpdate({
    payload, signature: "!" + validSignature, publicKeyPem, currentVersion: "1.0.0", now
  }), /signature encoding/i);
  assert.throws(() => verifySignedUpdate({
    payload: "é".repeat(4_000_001), signature: validSignature, publicKeyPem,
    currentVersion: "1.0.0", now
  }), /invalid update payload/i);
});

test("compares semantic versions numerically", () => {
  assert.equal(compareVersions("1.10.0", "1.9.9"), 1);
  assert.equal(compareVersions("2.0.0", "2.0.0"), 0);
  assert.equal(compareVersions("0.9.9", "1.0.0"), -1);
  assert.throws(() => compareVersions("v1.0.0", "1.0.0"), /invalid semantic version/i);
});
