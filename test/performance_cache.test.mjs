import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import vm from 'node:vm';

const worker = readFileSync(new URL('../web/sw.js', import.meta.url), 'utf8');
const scope = 'https://example.org/ReadCon/app/';
const prefix = 'readcon-pwa-' + encodeURIComponent(scope) + ':';

async function install(status) {
  const events = {}, requests = [], stored = [], progress = [];
  const entries = ['main.dart.abcdef123456.js', 'loader.js', 'assets/font.12345678.ttf'];
  const previous = {
    match: async url => ({
      status, type: 'basic', url: url.href, redirected: false, reused: true, ok: true,
    }),
  };
  const current = {
    addAll: async () => {},
    put: async (url, response) => stored.push([url.pathname, !!response.reused]),
  };
  vm.runInNewContext(worker, {
    URL, Request,
    self: {
      registration: {scope}, location: new URL(scope),
      addEventListener: (name, fn) => { events[name] = fn; },
      clients: {matchAll: async () => [{id:'reader', postMessage: p => progress.push(p.completed)}]},
    },
    caches: {
      keys: async () => ['unrelated', prefix + 'old'],
      open: async name => {
        assert.ok(name.startsWith(prefix));
        return name === prefix + 'old' ? previous : current;
      },
    },
    fetch: async url => {
      if (typeof url === 'string' && url.endsWith('precache_manifest.json')) {
        return {ok:true, json: async () => entries.map(url => ({url}))};
      }
      requests.push(url.pathname);
      return {ok:true};
    },
  });
  let done;
  events.install({waitUntil: promise => { done = promise; }});
  await done;
  assert.deepEqual(progress, [0,1,2,3]);
  assert.equal(stored.length, 3);
  return requests.sort();
}

test('upgrade copies only hashed assets and reports all progress', async () => {
  assert.deepEqual(await install(200), ['/ReadCon/app/loader.js']);
});

test('invalid previous response falls back to network', async () => {
  assert.equal((await install(404)).length, 3);
});
