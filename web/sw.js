if (typeof importScripts === 'function') importScripts('messages.js');
const CACHE_PREFIX = 'readcon-pwa-' + encodeURIComponent(self.registration?.scope ?? self.location.origin) + ':';
const CACHE_NAME = CACHE_PREFIX + '__READCON_BUILD_VERSION__';
const SHELL = ['./', './index.html', './manifest.json', './manifest.en.json', './messages.js', './flutter_bootstrap.js'];

// Tabs may open after the initial client snapshot, while assets are downloading.
const progressClients = new Map();
let completed = 0;
let total = 0;
const progress = () => ({type: 'READCON_PROGRESS', completed, total});

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    // Revalidate the unversioned shell even inside the HTTP cache lifetime.
    await cache.addAll(SHELL.map(path =>
      new Request(new URL(path, self.registration.scope), {cache: 'no-cache'})
    ));

    const manifestResponse = await fetch('./precache_manifest.json', {
      cache: 'no-store',
    });
    if (!manifestResponse.ok) {
      throw new Error(globalThis.readconText('bridgeMissingManifest'));
    }
    const manifest = await manifestResponse.json();
    const entries = Array.isArray(manifest) ? manifest : (manifest.entries || []);
    const urls = entries.filter(entry => entry.url)
      .map(entry => new URL(entry.url, self.registration.scope))
      .filter(url => url.origin === self.location.origin);
    const shellUrls = new Set(SHELL.map(path => new URL(path, self.registration.scope).href));
    const queue = urls.filter(url => !shellUrls.has(url.href));
    total = queue.length;
    const clients = await self.clients.matchAll({type: 'window', includeUncontrolled: true});
    for (const client of clients) progressClients.set(client.id, client);
    const notify = () => progressClients.forEach(client => client.postMessage(progress()));
    notify();
    // Keep connections available for Flutter and user-initiated requests.
    // Only immutable, content-addressed URLs are safe across releases.
    // Never search other installations, consent storage or unrelated apps.
    const previous = [];
    try {
      for (const name of (await caches.keys()).reverse()) {
        if (name.startsWith(CACHE_PREFIX) && name !== CACHE_NAME) {
          previous.push(await caches.open(name));
        }
      }
    } catch (_) { /* cache enumeration is optional */ }

    async function reusable(url) {
      for (const old of previous) {
        try {
          const hit = await old.match(url);
          if (hit?.status === 200 && hit.type === 'basic' && !hit.redirected &&
              hit.url === url.href) return hit;
        } catch (_) { /* evicted during install */ }
      }
      return null;
    }

    let next = 0;
    async function download() {
      while (next < queue.length) {
        const url = queue[next++];
        const path = url.href.slice(self.registration.scope.length);
        const versioned = /^(?:main\.dart|bridges)\.[a-f0-9]{8,}\.js$/.test(path) ||
          /^assets\/.+\.[a-f0-9]{8,}\.[a-z0-9]+$/.test(path);
        const reused = versioned ? await reusable(url) : null;
        let asset = reused ?? await fetch(url, {
          cache: versioned ? 'force-cache' : 'no-cache',
          priority: 'low',
        });
        // A cached 404 during deployment should not poison later installs.
        if (versioned && !asset.ok) {
          asset = await fetch(url, {cache: 'no-cache', priority: 'low'});
        }
        if (!asset.ok) throw new Error(globalThis.readconText('bridgeMissingAsset') + url.pathname);
        await cache.put(url, asset);
        completed++;
        notify();
      }
    }
    try {
      await Promise.all(Array.from({length: Math.min(6, total)}, download));
    } finally {
      progressClients.clear();
    }
  })());
});

self.addEventListener('message', (event) => {
  if (event.data?.type === 'READCON_STATUS' && event.source) {
    if (event.source.id && completed < total) progressClients.set(event.source.id, event.source);
    event.source.postMessage(progress());
  }
  if (event.data?.type === 'SKIP_WAITING') event.waitUntil(self.skipWaiting());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(
      keys
        .filter((key) => key.startsWith(CACHE_PREFIX) && key !== CACHE_NAME)
        .map((key) => caches.delete(key)),
    );
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  if (url.pathname.endsWith('/drive-callback.html') ||
      url.pathname.endsWith('/onedrive-callback.html')) return;

  const scope = new URL(self.registration.scope);
  if (!url.pathname.startsWith(scope.pathname)) return;
  const shell = request.mode === 'navigate' &&
    (url.pathname === scope.pathname || url.pathname === scope.pathname + 'index.html');
  const icon = url.pathname.startsWith(scope.pathname + 'icons/') && url.search === '?v=2';
  const key = shell ? './index.html' : icon ? url.pathname : request;
  event.respondWith((async () => {
    const cache = await caches.open(CACHE_NAME).catch(() => null);
    // Keep index, bridges and Flutter bootstrap on the same release until
    // the next worker has installed its complete cache and taken control.
    const hit = await cache?.match(key).catch(() => null);
    if (hit) return hit;
    let response;
    try {
      response = await fetch(request);
    } catch (_) {
      return Response.error();
    }
    if (cache && response.ok && response.type === 'basic' && !response.redirected) {
      try {
        await cache.put(key, response.clone());
      } catch (_) {
        // A full cache must not invalidate a successful network response.
      }
    }
    return response;
  })());
});

self.addEventListener('notificationclick', event => {
  if (!['readcon-study', 'readcon-bulletin'].includes(event.notification.tag)) return;
  event.notification.close();
  event.waitUntil((async () => {
    const tabs = await self.clients.matchAll({type: 'window', includeUncontrolled: true});
    const scope = new URL(self.registration.scope);
    const app = tabs.find(tab => {
      const url = new URL(tab.url);
      return url.origin === scope.origin &&
        (url.pathname === scope.pathname || url.pathname === scope.pathname + 'index.html');
    });
    return app ? app.focus() : self.clients.openWindow(self.registration.scope);
  })());
});

self.addEventListener('push', event => {
  event.waitUntil((async () => {
    const scope = self.registration.scope;
    const storage = await caches.open('readcon-consent-' + scope);
    let data;
    try {
      data = event.data?.json()?.data;
    } catch {
      return;
    }
    if (typeof data?.body !== 'string' || !data.body.trim()) return;
    if (data.type === 'study') {
      const consent = await storage.match(new URL('study-consent', scope).href);
      if (!consent || !data.version || await consent.text() !== data.version ||
          !(Number(data.expiry) > Date.now() / 1000)) return;
    } else if (data.type !== 'bulletin' || !await storage.match(new URL('push-consent', scope).href)) return;
    await self.registration.showNotification('ReadCon', {
      body: data.body.trim().slice(0, 240),
      tag: data.type === 'study' ? 'readcon-study' : 'readcon-bulletin',
      icon: new URL('icons/readcon-192.png', scope).href
    });
  })());
});
