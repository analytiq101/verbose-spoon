import { mkdir, open, readFile, rename, rm } from "node:fs/promises";
import { dirname, join } from "node:path";
import { randomUUID } from "node:crypto";
import { compareVersions } from "./update.mjs";

const LIST_ID = "leafshield-nsfw-core";
const EMPTY_VERSION = "0.0.0";

function validateRecord(record) {
  if (!record || record.listId !== LIST_ID ||
      typeof record.version !== "string" ||
      !Number.isSafeInteger(record.expiresAt) ||
      !Array.isArray(record.domains) || record.domains.length < 1 ||
      typeof record.sha256 !== "string" || !/^[a-f0-9]{64}$/.test(record.sha256)) {
    throw new Error("Stored LeafShield update state is invalid; refusing activation");
  }
  compareVersions(record.version, EMPTY_VERSION);
  if (record.domains.some((domain) => typeof domain !== "string" || !domain ||
      domain !== domain.toLowerCase())) {
    throw new Error("Stored LeafShield domain data is invalid");
  }
  if (new Set(record.domains).size !== record.domains.length) {
    throw new Error("Stored LeafShield domain data contains duplicates");
  }
  return Object.freeze({
    listId: record.listId,
    version: record.version,
    expiresAt: record.expiresAt,
    domains: Object.freeze([...record.domains]),
    sha256: record.sha256
  });
}

async function readState(filePath) {
  try {
    const raw = await readFile(filePath, "utf8");
    return validateRecord(JSON.parse(raw));
  } catch (error) {
    if (error?.code === "ENOENT") return null;
    throw error;
  }
}

/**
 * Atomically persist an already signature-verified update as one state record.
 * The directory must be app-private and excluded from backup/restore where the
 * host platform supports that policy. This Node implementation is a reference
 * adapter; Android must use an equivalent app-private atomic storage adapter.
 */
export async function activateVerifiedUpdate({ directory, update, now = Date.now() }) {
  if (typeof directory !== "string" || !directory.trim()) {
    throw new TypeError("A private storage directory is required");
  }
  const next = validateRecord(update);
  if (next.expiresAt <= now) throw new Error("Expired update cannot be activated");

  const filePath = join(directory, "nsfw-active.json");
  const previous = await readState(filePath);
  const previousVersion = previous?.version ?? EMPTY_VERSION;
  if (compareVersions(next.version, previousVersion) <= 0) {
    throw new Error("Stored version prevents rollback or duplicate activation");
  }

  await mkdir(directory, { recursive: true, mode: 0o700 });
  const tempPath = join(directory, `.nsfw-active.${randomUUID()}.tmp`);
  let handle;
  try {
    handle = await open(tempPath, "wx", 0o600);
    await handle.writeFile(JSON.stringify(next), "utf8");
    await handle.sync();
    await handle.close();
    handle = undefined;
    await rename(tempPath, filePath);
    const directoryHandle = await open(dirname(filePath), "r");
    try {
      await directoryHandle.sync();
    } finally {
      await directoryHandle.close();
    }
  } catch (error) {
    if (handle) await handle.close().catch(() => {});
    await rm(tempPath, { force: true }).catch(() => {});
    throw error;
  }
  return next;
}

export async function readActiveUpdate({ directory }) {
  if (typeof directory !== "string" || !directory.trim()) {
    throw new TypeError("A private storage directory is required");
  }
  return readState(join(directory, "nsfw-active.json"));
}

export async function getStoredVersion({ directory }) {
  const current = await readActiveUpdate({ directory });
  return current?.version ?? EMPTY_VERSION;
}
