import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { once } from 'node:events';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createInterface } from 'node:readline';
import test from 'node:test';

async function startServer(database) {
  const child = spawn(process.execPath, ['server.mjs'], {
    cwd: new URL('../', import.meta.url),
    env: { ...process.env, NODE_ENV: 'test', PORT: '0', TOPDOWNFLAG_DB: database, TOPDOWNFLAG_ORIGIN: '' },
    stdio: ['ignore', 'pipe', 'inherit'],
  });
  const lines = createInterface({ input: child.stdout });
  const url = await new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      child.kill();
      reject(new Error('Express did not start in time.'));
    }, 5000);
    child.once('error', error => {
      clearTimeout(timer);
      reject(error);
    });
    child.once('exit', code => {
      clearTimeout(timer);
      reject(new Error(`Express exited during startup (${code}).`));
    });
    lines.on('line', line => {
      const port = /listening on port (\d+)$/.exec(line)?.[1];
      if (port) {
        clearTimeout(timer);
        resolve(`http://127.0.0.1:${port}`);
      }
    });
  });
  return {
    url,
    async stop() {
      if (child.exitCode !== null || child.signalCode !== null) return;
      const exited = once(child, 'exit');
      child.kill();
      await exited;
    },
  };
}

function client(server) {
  let cookie;
  return async (route, { method = 'GET', body, origin } = {}) => {
    const headers = {};
    if (cookie) headers.Cookie = cookie;
    if (origin) headers.Origin = origin;
    if (body !== undefined) headers['Content-Type'] = 'application/json';
    const response = await fetch(server.url + '/api' + route, {
      method, headers, body: body === undefined ? undefined : JSON.stringify(body),
    });
    const setCookie = response.headers.get('set-cookie');
    if (setCookie) cookie = setCookie.split(';')[0];
    const data = response.status === 204 ? null : await response.json();
    return { status: response.status, data, setCookie };
  };
}

test('accounts can save and reopen their own match history', { timeout: 30000 }, async t => {
  const directory = await mkdtemp(join(tmpdir(), 'topdownflag-test-'));
  const database = join(directory, 'game.sqlite');
  let server;
  t.after(async () => {
    await server?.stop();
    await rm(directory, { recursive: true, force: true });
  });
  server = await startServer(database);
  const owner = client(server);
  const other = client(server);
  const password = 'test-password-for-ci';
  const registration = { email: 'owner@example.test', displayName: 'Người chơi', password };
  const attempt = { attemptId: randomUUID(), mapId: 'outpost', source: 'game' };
  const score = { blueScore: 2, redScore: 1, durationSeconds: 184 };

  assert.equal((await owner('/auth/session')).data, null);
  const first = (await owner('/game')).data;
  assert.ok(first.runId);
  assert.notEqual((await owner('/game')).data.runId, first.runId);
  assert.equal((await owner('/matches')).status, 401);
  assert.equal((await owner('/auth/register', { method: 'POST', body: registration, origin: 'https://example.test' })).status, 403);
  const created = await owner('/auth/register', { method: 'POST', body: registration, origin: server.url });
  assert.equal(created.status, 201);
  assert.match(created.setCookie, /HttpOnly/);
  assert.match(created.setCookie, /SameSite=Lax/);
  assert.deepEqual((await owner('/auth/me')).data, created.data);
  assert.equal((await other('/auth/register', {
    method: 'POST', body: { ...registration, email: ' OWNER@EXAMPLE.TEST ' },
  })).status, 409);
  assert.equal((await other('/auth/register', {
    method: 'POST', body: { ...registration, email: 'other@example.test' },
  })).status, 201);

  const requests = await Promise.all([
    owner('/matches', { method: 'POST', body: attempt }),
    owner('/matches', { method: 'POST', body: attempt }),
  ]);
  assert.deepEqual(requests.map(response => response.status).sort(), [200, 201]);
  const { id } = requests[0].data;
  assert.equal(requests[1].data.id, id);
  assert.equal((await owner('/matches')).data.total, 0);
  assert.equal((await other(`/matches/${id}/result`, { method: 'PUT', body: score })).status, 404);
  assert.equal((await owner(`/matches/${id}/result`, { method: 'PUT', body: { ...score, blueScore: -1 } })).status, 400);

  const demo = await owner('/matches', { method: 'POST', body: { ...attempt, attemptId: randomUUID(), source: 'sample' } });
  await owner('/matches/' + demo.data.id + '/result', { method: 'PUT', body: score });
  assert.equal((await owner('/profile/summary')).data.totalMatches, 0);
  assert.equal((await owner('/matches')).data.total, 0);
  for (const invalid of [{ blueScore: 6 }, { redScore: 6 }, { durationSeconds: 601 }]) {
    assert.equal((await owner('/matches/' + id + '/result', { method: 'PUT', body: { ...score, ...invalid } })).status, 400);
  }
  const saved = await owner(`/matches/${id}/result`, { method: 'PUT', body: score });
  const repeated = await owner(`/matches/${id}/result`, { method: 'PUT', body: score });
  assert.equal(saved.status, 200);
  assert.equal(saved.data.outcome, 'win');
  assert.deepEqual(repeated, saved);
  assert.equal((await owner(`/matches/${id}/result`, { method: 'PUT', body: { ...score, redScore: 4 } })).status, 409);
  assert.equal((await other(`/matches/${id}`)).status, 404);
  assert.deepEqual((await owner('/profile/summary')).data, { totalMatches: 1, wins: 1, losses: 0, draws: 0 });
  assert.deepEqual((await owner('/matches?page=2&limit=1')).data, { items: [], page: 2, limit: 1, total: 1 });
  assert.equal((await owner('/matches?limit=51')).status, 400);

  assert.equal((await owner('/auth/logout', { method: 'POST' })).status, 204);
  assert.equal((await owner('/auth/me')).status, 401);
  await server.stop();
  server = await startServer(database);
  const returning = client(server);
  assert.equal((await returning('/auth/login', {
    method: 'POST', body: { email: registration.email, password: 'wrong-password' },
  })).status, 401);
  assert.equal((await returning('/auth/login', { method: 'POST', body: registration })).status, 200);
  assert.deepEqual((await returning(`/matches/${id}`)).data, saved.data);
  assert.equal((await returning('/matches')).data.items.length, 1);
});
