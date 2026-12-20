import { createHash, verify as verifySignature } from "node:crypto";

const SEMVER = /^(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)$/;
const DOMAIN = /^(?=.{1,253}$)(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\\.)+[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$/;
const MAX_PAYLOAD_BYTES = 8_000_000;
const BASE64 = /^(?:[A-Za-z0-9+/]{4})*(?:[A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?$/;

function parseVersion(value) {
  if (typeof value !== "string" || !SEMVER.test(value)) return null;
  return value.split(".").map(Number);
}

function compareVersions(left, right) {
  const a = parseVersion(left);
  const b = parseVersion(right);
  if (!a || !b) throw new TypeError("Invalid semantic version");
  for (let i = 0; i < 3; i += 1) {
    if (a[i] !== b[i]) return a[i] < b[i] ? -1 : 1;
  }
  return 0;
}

function normalizeDomains(domains) {
  if (!Array.isArray(domains) || domains.length < 1 || domains.length > 100000) {
    throw new TypeError("Invalid domain list size");
  }
  const normalized = domains.map((item) => {
    if (typeof item !== "string") throw new TypeError("Domain entries must be strings");
    const domain = item.trim().toLowerCase().replace(/\\.$/, "");
    if (!DOMAIN.test(domain)) throw new TypeError("Invalid domain entry");
    return domain;
  });
  if (new Set(normalized).size !== normalized.length) {
    throw new TypeError("Duplicate domain entry");
  }
  return normalized.sort();
}

/**
 * Verify an Ed25519-signed JSON update. The signature covers the exact UTF-8
 * payload string; callers must not parse/re-serialize it before verification.
 */
export function verifySignedUpdate({
  payload,
  signature,
  publicKeyPem,
  currentVersion,
  now = Date.now()
}) {
  if (typeof payload !== "string" || !payload.length ||
      Buffer.byteLength(payload, "utf8") > MAX_PAYLOAD_BYTES) {
    throw new TypeError("Invalid update payload");
  }
  if (typeof signature !== "string" || !signature.length) {
    throw new TypeError("Missing update signature");
  }
  if (typeof publicKeyPem !== "string" || !publicKeyPem.includes("BEGIN PUBLIC KEY")) {
    throw new TypeError("A pinned public key is required");
  }
  if (!BASE64.test(signature)) throw new TypeError("Invalid signature encoding");

  const signatureBytes = Buffer.from(signature, "base64");
  if (signatureBytes.toString("base64") !== signature) {
    throw new TypeError("Non-canonical signature encoding");
  }
  if (signatureBytes.length !== 64) throw new TypeError("Invalid Ed25519 signature length");
  if (!verifySignature(null, Buffer.from(payload, "utf8"), publicKeyPem, signatureBytes)) {
    throw new Error("Update signature verification failed");
  }

  let document;
  try {
    document = JSON.parse(payload);
  } catch {
    throw new TypeError("Update payload is not valid JSON");
  }

  if (document?.listId !== "leafshield-nsfw-core") throw new TypeError("Unexpected list ID");
  if (!parseVersion(document.version)) throw new TypeError("Invalid update version");
  if (!parseVersion(currentVersion)) throw new TypeError("Invalid current version");
  if (compareVersions(document.version, currentVersion) <= 0) {
    throw new Error("Update rollback or duplicate version rejected");
  }
  if (!Number.isSafeInteger(document.expiresAt) || document.expiresAt <= now) {
    throw new Error("Update is expired or has an invalid expiry");
  }

  const domains = normalizeDomains(document.domains);
  return Object.freeze({
    listId: document.listId,
    version: document.version,
    expiresAt: document.expiresAt,
    domains: Object.freeze(domains),
    sha256: createHash("sha256").update(payload, "utf8").digest("hex")
  });
}

export { compareVersions };
