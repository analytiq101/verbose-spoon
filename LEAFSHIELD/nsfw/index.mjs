import manifest from "./domains.json" with { type: "json" };

const DOMAIN_RE = /^(?=.{1,253}$)(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)(?:\.(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?))+$/;

export const NSFW_LIST_ID = manifest.list_id;
export const NSFW_LIST_VERSION = manifest.list_version;
export const ADULT_DOMAINS = Object.freeze([...new Set(
  manifest.domains.map((value) => String(value).trim().toLowerCase().replace(/\.$/, ""))
)].sort());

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

export function isAdultDomain(value, domains = ADULT_DOMAINS) {
  const host = normalizeHostname(value);
  if (!host) return false;
  for (const entry of domains) {
    const domain = normalizeHostname(entry);
    if (domain && (host === domain || host.endsWith(`.${domain}`))) return true;
  }
  return false;
}

export function evaluateUrl(value, options = {}) {
  const host = normalizeHostname(value);
  if (!host) return Object.freeze({ blocked: false, reason: "invalid-or-unsupported-url", host: null });
  const allowDomains = options.allowDomains ?? [];
  if (isAdultDomain(host, allowDomains)) {
    return Object.freeze({ blocked: false, reason: "explicit-exception", host });
  }
  const blocked = isAdultDomain(host, options.blockDomains ?? ADULT_DOMAINS);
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
