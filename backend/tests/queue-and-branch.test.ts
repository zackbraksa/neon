import test from 'node:test';
import assert from 'node:assert/strict';
import { randomBytes, randomUUID } from 'node:crypto';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { Store } from '../src/db.js';
import { buildServer } from '../src/server.js';

const token = 'test-only-owner-token-with-32-characters';
async function fixture(title = 'Trip planning') {
  const dir = mkdtempSync(join(tmpdir(), 'neon-queue-'));
  const path = join(dir, 'db.sqlite'); const key = randomBytes(32);
  const store = new Store(path, key); store.setKey(store.serverID, 'private-test-provider-key');
  const workspace = store.serverID;
  const thread = randomUUID(); store.createThread(workspace, thread, title);
  const app = await buildServer({ store, token, startWorker: false });
  const headers = { authorization: `Bearer ${token}` };
  const enqueue = (prompt: string) => store.enqueue(workspace, thread, randomUUID(), prompt, 'test/model');
  const prompts = async (url = `/v1/threads/${thread}`) =>
    (await app.inject({ url, headers })).json().jobs.map((job: { prompt: string }) => job.prompt);
  return { store, workspace, thread, path, key, app, headers, enqueue, prompts,
    cleanup: async () => { await app.close(); store.close(); rmSync(dir, { recursive: true, force: true }); } };
}

test('a removed queued turn leaves every snapshot but its ID can never run again', async () => {
  const f = await fixture();
  try {
    const first = f.enqueue('First'); f.store.claim();
    const removed = f.enqueue('Removed');
    f.enqueue('Last');
    const before = f.store.thread(f.workspace, f.thread).revision as number;
    assert.equal((await f.app.inject({ method: 'DELETE', url: `/v1/jobs/${removed.id}`, headers: f.headers })).statusCode, 200);
    assert.ok((f.store.thread(f.workspace, f.thread).revision as number) > before);
    assert.deepEqual(await f.prompts(), ['First', 'Last']);

    const retry = f.store.enqueue(f.workspace, f.thread, removed.id, 'Removed', 'test/model');
    assert.equal(retry.status, 'stopped');
    f.store.finish(first.id, 'complete');
    assert.equal(f.store.claim()!.prompt, 'Last');

    f.store.archive(f.workspace, f.thread);
    assert.deepEqual(await f.prompts(`/v1/threads/${f.thread}?includeArchived=true`), ['First', 'Last']);
    const restored = await f.app.inject({ method: 'POST', url: `/v1/threads/${f.thread}/restore`, headers: f.headers });
    assert.deepEqual(restored.json().jobs.map((job: { prompt: string }) => job.prompt), ['First', 'Last']);

    const reopened = new Store(f.path, f.key);
    try { assert.deepEqual(reopened.transcript(f.workspace, f.thread).map(job => job.prompt), ['First', 'Last']); }
    finally { reopened.close(); }

    f.store.deleteThread(f.workspace, f.thread);
    assert.equal(f.store.db.prepare('SELECT COUNT(*) AS n FROM removed_jobs').get()!.n, 0);
  } finally { await f.cleanup(); }
});

test('a turn stopped while running stays visible even without any output', async () => {
  const f = await fixture();
  try {
    f.enqueue('Stopped early'); f.store.claim();
    f.store.stop(f.workspace, f.thread);
    assert.deepEqual(await f.prompts(), ['Stopped early']);
  } finally { await f.cleanup(); }
});

test('an edited branch is named after its source within the title limit', async () => {
  // The emoji straddles the cut so shortening must drop the whole surrogate pair.
  for (const [source, expected] of [
    ['Trip planning', 'Trip planning · edited'],
    ['a'.repeat(200), `${'a'.repeat(191)} · edited`],
    [`${'a'.repeat(190)}🙂tail`, `${'a'.repeat(190)} · edited`],
  ]) {
    const f = await fixture(source);
    try {
      const target = f.enqueue('Original');
      const branch = randomUUID();
      const response = await f.app.inject({ method: 'POST', url: `/v1/threads/${f.thread}/fork`, headers: f.headers,
        payload: { targetJobId: target.id, threadId: branch, jobId: randomUUID(), prompt: 'Edited' } });
      assert.equal(response.statusCode, 202);
      assert.equal(f.store.thread(f.workspace, branch).title, expected);
      assert.equal(f.store.thread(f.workspace, f.thread).title, source);
    } finally { await f.cleanup(); }
  }
});
