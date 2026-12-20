import test from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import {
  activateVerifiedUpdate, getStoredVersion, readActiveUpdate
} from "../store.mjs";

const now = 1_800_000_000_000;

function update(version, overrides = {}) {
  return {
    listId: "leafshield-nsfw-core",
    version,
    expiresAt: now + 60_000,
    domains: ["adult.example", "media.adult.example"],
    sha256: "a".repeat(64),
    ...overrides
  };
}

async function withDirectory(run) {
  const directory = await mkdtemp(join(tmpdir(), "leafshield-store-"));
  try {
    await run(directory);
  } finally {
    await rm(directory, { recursive: true, force: true });
  }
}

test("starts at baseline and atomically activates a valid verified record", async () => {
  await withDirectory(async (directory) => {
    assert.equal(await getStoredVersion({ directory }), "0.0.0");
    const saved = await activateVerifiedUpdate({ directory, update: update("1.0.1"), now });
    assert.equal(saved.version, "1.0.1");
    assert.equal((await readActiveUpdate({ directory })).version, "1.0.1");
    assert.equal(await getStoredVersion({ directory }), "1.0.1");
  });
});

test("rejects rollback, duplicate versions and expired records", async () => {
  await withDirectory(async (directory) => {
    await activateVerifiedUpdate({ directory, update: update("1.0.2"), now });
    await assert.rejects(
      activateVerifiedUpdate({ directory, update: update("1.0.1"), now }),
      /rollback or duplicate/i
    );
    await assert.rejects(
      activateVerifiedUpdate({ directory, update: update("1.0.2"), now }),
      /rollback or duplicate/i
    );
    await assert.rejects(
      activateVerifiedUpdate({ directory, update: update("1.0.3", { expiresAt: now }), now }),
      /expired/i
    );
    assert.equal(await getStoredVersion({ directory }), "1.0.2");
  });
});

test("rejects malformed state and fails closed instead of resetting version", async () => {
  await withDirectory(async (directory) => {
    const path = join(directory, "nsfw-active.json");
    await writeFile(path, "{broken", "utf8");
    await assert.rejects(readActiveUpdate({ directory }));
    await assert.rejects(
      activateVerifiedUpdate({ directory, update: update("1.0.1"), now })
    );
  });
});

test("does not replace the prior active record when the candidate is invalid", async () => {
  await withDirectory(async (directory) => {
    await activateVerifiedUpdate({ directory, update: update("1.0.1"), now });
    const path = join(directory, "nsfw-active.json");
    const before = await readFile(path, "utf8");
    await assert.rejects(
      activateVerifiedUpdate({
        directory,
        update: update("1.0.2", { domains: ["Bad Domain"] }),
        now
      })
    );
    assert.equal(await readFile(path, "utf8"), before);
  });
});
