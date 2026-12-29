import { readFile } from 'node:fs/promises';
import vm from 'node:vm';
import {accountName,matchName} from '../protocol.mjs';
import test from 'node:test';
import assert from 'node:assert/strict';

const script = await readFile(new URL('../src/outpost-bridge.js', import.meta.url), 'utf8');

function setup(embedded = true) {
  const messages = [];
  const origin = 'https://outpost.example';
  let handle;
  const parent = { postMessage(data, target) {
    assert.equal(target, origin);
    messages.push(data);
  } };
  const window = { parent, addEventListener(type, listener) {
    if (type === 'message') handle = listener;
  } };
  vm.runInNewContext(script, { window, URLSearchParams, location: { origin, search: embedded ? '?embed=1' : '' } });
  const start = (options = {}) => handle({ source: parent, origin,
    data: { type: 'topdownflag:start', version: 1, runId: 'trial', mapId: 'outpost' }, ...options });
  return { page: window.OutpostPage, messages, start };
}

test('direct play keeps the original Godot menu', () => {
  assert.equal(setup(false).page, undefined);
});

test('names support Vietnamese, reject markup and keep the HUD limit', () => {
  assert.equal(matchName(' Thắng   UIT '.normalize('NFD')), 'Thắng UIT');
  assert.equal(accountName('0123456789ABCDEFG'), '0123456789ABCDEF');
  for(const value of ['x','<b>X</b>','___','abc\nabc','0123456789ABCDEFG',null,{}])
    assert.equal(matchName(value),'');
});

test('the local player name reaches Godot before startup, PvP uses the server roster', () => {
  for(const ticket of [undefined,'online']) {
    const {page,start}=setup();
    let received;
    page.ready(()=>{received=page.playerName;});
    start({data:{type:'topdownflag:start',version:1,runId:'trial',mapId:'outpost',playerName:'Đội Xanh',ticket}});
    assert.equal(received,ticket?'':'Đội Xanh');
  }
});

test('a round starts once and publishes one final score to its own page', () => {
  const { page, messages, start } = setup();
  let starts = 0;
  page.ready(() => starts++);
  start({ source: {} });
  start({ origin: 'https://example.org' });
  page.finish(1, 1, 100);
  assert.equal(starts, 0);
  start();
  start();
  assert.equal(starts, 1);
  page.finish(5, 3, 431);
  page.finish(0, 0, 0);
  page.leave();
  assert.deepEqual(messages.map(m => m.type), ['topdownflag:ready', 'topdownflag:started', 'topdownflag:finished']);
  assert.deepEqual({ ...messages[2] }, {
    type: 'topdownflag:finished', runId: 'trial', version: 1, blueScore: 5, redScore: 3, durationSeconds: 431,
  });
});

test('leaving early never publishes a score', () => {
  const { page, messages, start } = setup();
  page.ready(() => {});
  start();
  page.leave();
  page.finish(5, 0, 600);
  assert.equal(messages.at(-1).type, 'topdownflag:left');
});
