import { createHash, verify } from "node:crypto";
import { normalizeHostname } from "./index.mjs";

const MAX_PAYLOAD_BYTES = 2 * 1024 * 1024;
const SEMVER = /^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$/;

function compareVersions(a, b) {
  const aa = a.match(SEMVER);
  const bb = b.match(SEMVER);
  if (!aa || !bb) throw new Error("invalid-version");
  for (let i = 1; i <= 3; i++) {
    const x = Number(aa[i]);
    const y = Number(bb[i]);
    if (x !== y) return x < y ? -1 : 1;
  }
  return 0;
}

function decodeBase64(value, label) {
  if (typeof value !== "string" || value.length === 0 || !/^(?:[A-Za-z0-9+/]{4})*(?:[A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?$/.test(value)) {
    throw new Error(`invalid-${label}`);
  }
  return Buffer.from(value, "base64");
}

/** Verify the signature over the exact UTF-8 payload bytes before activation. */
export function verifyUpdateEnvelope(envelope, {
  publicKeyPem,
  currentVersion = "0.0.0",
  now = new Date()
} = {}) {
  if (!publicKeyPem || typeof publicKeyPem !== "string") throw new Error("missing-pinned-public-key");
  if (!envelope || typeof envelope !== "object") throw new Error("invalid-envelope");

  const payloadBytes = decodeBase64(envelope.payload, "payload");
  const signature = decodeBase64(envelope.signature, "signature");
  if (payloadBytes.length === 0 || payloadBytes.length > MAX_PAYLOAD_BYTES) throw new Error("payload-size-out-of-range");

  let signatureValid = false;
  try {
    signatureValid = verify(null, payloadBytes, publicKeyPem, signature);
  } catch {
    throw new Error("signature-verification-error");
  }
  if (!signatureValid) throw new Error("invalid-signature");

  let payload;
  try {
    payload = JSON.parse(payloadBytes.toString("utf8"));
  } catch {
    throw new Error("invalid-payload-json");
  }

  if (payload?.list_id !== "leafshield-nsfw-core") throw new Error("wrong-list-id");
  if (typeof payload.version !== "string" || !SEMVER.test(payload.version)) throw new Error("invalid-version");
  if (compareVersions(payload.version, currentVersion) <= 0) throw new Error("version-not-newer");

  const expiresAt = Date.parse(payload.expires_at);
  if (!Number.isFinite(expiresAt)) throw new Error("invalid-expiry");
  if (expiresAt <= now.getTime()) throw new Error("update-expired");

  if (!Array.isArray(payload.domains) || payload.domains.length === 0 || payload.domains.length > 100000) {
    throw new Error("invalid-domain-count");
  }

  const normalized = [];
  const seen = new Set();
  for (const domain of payload.domains) {
    const host = normalizeHostname(domain);
    if (!host || host !== domain || seen.has(host)) throw new Error("invalid-domain-entry");
    seen.add(host);
    normalized.push(host);
  }

  return Object.freeze({
    listId: payload.list_id,
    version: payload.version,
    expiresAt: new Date(expiresAt).toISOString(),
    domains: Object.freeze(normalized.sort()),
    payloadSha256: createHash("sha256").update(payloadBytes).digest("hex")
  });
}
