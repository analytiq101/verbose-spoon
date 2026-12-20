import manifest from "./domains.json" with { type: "json" };

const DOMAIN_RE = /^(?=.{1,253}$)(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)(?:\.(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?))+$/;

function parseCandidate(value) {
  if (typeof value !== "string" || value.trim() === "") return null;
  const raw = value.trim();
  try {
    const url = /^[a-z][a-z0-9+.-]*:\/\//i.test(raw)
      ? new URL(raw)
      : new URL(`https://${raw}`);
    if (url.protocol !== "https:" && url.protocol !== "http:") return null;
    if (url.username || url.password) return null;
    return url.hostname.toLowerCase().replace(/^\[|\]$/g, "").replace(/\.$/, "");
  } catch {
    return null;
  }
}

export function normalizeHostname(value) {
  const host = parseCandidate(value);
  if (!host || host.includes(":") || /^\d+(?:\.\d+){3}$/.test(host)) return null;
  const ascii = new URL(`https://${host}`).hostname.toLowerCase().replace(/\.$/, "");
  return DOMAIN_RE.test(ascii) ? ascii : null;
}

/** Strictly validate a list of bare DNS hostnames; URLs and ports are not entries. */
export function normalizeDomainList(domains) {
  if (!Array.isArray(domains) || domains.length < 1 || domains.length > 100000) {
    throw new TypeError("Domain list must contain between 1 and 100000 entries");
  }
  const normalized = domains.map((entry) => {
    if (typeof entry !== "string" || /[\/:@?#]/.test(entry)) {
      throw new TypeError("Domain entries must be bare hostnames");
    }
    const host = normalizeHostname(entry);
    if (!host) throw new TypeError(`Invalid domain entry: ${entry}`);
    return host;
  });
  if (new Set(normalized).size !== normalized.length) {
    throw new TypeError("Domain list contains duplicate entries");
  }
  return Object.freeze(normalized.sort());
}

export const NSFW_LIST_ID = manifest.list_id;
export const NSFW_LIST_VERSION = manifest.list_version;
export const ADULT_DOMAINS = normalizeDomainList(manifest.domains);

export function isAdultDomain(value, domains = ADULT_DOMAINS) {
  const host = normalizeHostname(value);
  if (!host) return false;
  const entries = normalizeDomainList(domains);
  for (const domain of entries) {
    if (host === domain || host.endsWith(`.${domain}`)) return true;
  }
  return false;
}

export function evaluateUrl(value, options = {}) {
  const host = normalizeHostname(value);
  if (!host) return Object.freeze({ blocked: false, reason: "invalid-or-unsupported-url", host: null });
  const allowDomains = options.allowDomains ?? [];
  const blockDomains = options.blockDomains ?? ADULT_DOMAINS;
  if (!Array.isArray(allowDomains) || !Array.isArray(blockDomains)) {
    throw new TypeError("allowDomains and blockDomains must be arrays");
  }
  if (allowDomains.length && isAdultDomain(host, allowDomains)) {
    return Object.freeze({ blocked: false, reason: "explicit-exception", host });
  }
  const blocked = isAdultDomain(host, blockDomains);
  return Object.freeze({
    blocked,
    reason: blocked ? "adult-domain-match" : "no-match",
    host
  });
}

export function getManifestSummary() {
  return Object.freeze({
    listId: NSFW_LIST_ID,
    version: NSFW_LIST_VERSION,
    domainCount: ADULT_DOMAINS.length
  });
}
