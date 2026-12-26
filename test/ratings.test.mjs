import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import worker from '../cloudflare/drive-worker/worker.mjs';

const origin = 'https://danihmorais.github.io';
const url = 'https://example.org/ratings';
const token = 'a'.repeat(64);

function setup(t) {
  const db = new DatabaseSync(':memory:');
  t.after(() => db.close());
  const schema = readFileSync('cloudflare/drive-worker/schema.sql', 'utf8');
  db.exec(schema);
  db.exec(schema);
  const env = {
    APP_URL: origin + '/ReadCon/app/',
    RATING_LIMIT: {limit: ({key}) => ({success: key === '192.0.2.1'})},
    DB: {
      prepare(sql) {
        const statement = db.prepare(sql);
        return {
          first: () => statement.get(),
          all: () => statement.all(),
          bind: (...values) => ({all: () => statement.all(...values)}),
        };
      },
      batch: statements => statements.map(statement => ({results: statement.all()})),
    },
  };
  const send = (data, headers = {}, method = data ? 'POST' : 'GET') => {
    const body = JSON.stringify(data);
    return worker.fetch(new Request(url, {method, body, headers: {
      Origin: origin, 'CF-Connecting-IP': '192.0.2.1', 'Content-Type': 'application/json',
      'Content-Length': String(body?.length || 0), ...headers,
    }}), env);
  };
  return {db, send};
}

test('Uma nota por chave, edição e exclusão sem interferir nas demais', async t => {
  const {db, send} = setup(t);
  const result = async data => (await send(data)).json();
  assert.deepEqual(await result(), {count: 0, average: null});
  assert.deepEqual(await result({token, stars: 1}), {count: 1, average: 1});
  assert.notEqual(db.prepare('SELECT voter FROM ratings').get().voter, token);
  assert.deepEqual(await result({token, stars: 5}), {count: 1, average: 5});
  assert.deepEqual(await result({token: 'b'.repeat(64), stars: 2}), {count: 2, average: 3.5});
  assert.deepEqual(await result({token, stars: null}), {count: 1, average: 2});
  assert.deepEqual(await result(), {count: 1, average: 2});
});

test('Valida origem, limite de frequência, formato e intervalo', async t => {
  const {send} = setup(t);
  const valid = {token, stars: 4};
  assert.equal((await send(undefined, {}, 'OPTIONS')).headers.get('Access-Control-Allow-Methods'), 'GET, POST');
  assert.equal((await send(valid, {Origin: 'https://other.example'})).status, 403);
  assert.equal((await send(valid, {'CF-Connecting-IP': '192.0.2.2'})).status, 429);
  assert.equal((await send(valid, {'Content-Type': 'text/plain'})).status, 400);
  assert.equal((await send({...valid, token: 'x'})).status, 400);
  for (const stars of [0, 6, '5', 2.5, undefined, true]) {
    assert.equal((await send({token, stars})).status, 400);
  }
  assert.deepEqual(await (await send()).json(), {count: 0, average: null});
});
